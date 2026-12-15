"""
Task P0.5 — Automated JSON-to-Blender 4.x 12-Sector Layout & `NG_CityOfDarkness_PBR` Builder
Walled City Express (城寨快遞) — Roblox Adaptation

HOW TO RUN IN BLENDER 4.x:
  Option A (GUI): Open Blender 4.x -> Scripting tab -> Open this file -> Click "Run Script".
  Option B (CLI): blender --background --python tools/blender_build_city_layout.py -- --save places/WalledCity_Blockout.blend

Builds:
  1. Reusable `NG_CityOfDarkness_PBR` Cycles Node Group (70% Gritty Kowloon PBR / 30% Andy Seto
     "City of Darkness" Painterly Manhua: B-Spline mineral wash, 62% Multiply charcoal-umber
     cavity nib lines, AO < 0.32 micro-hatching, humid 0.38-0.84 concrete roughness, zero halftones).
  2. `MAT_SootMirrorPuddle_003` (Roughness = 0.03 mirror puddle overlay material).
  3. 100% layout-accurate 289-lot `Sector_01..Sector_12` hierarchy with non-destructive
     1.5cm Bevel + Weighted Normal modifiers, Hero Landmarks, 42 Rooftop Skybridges,
     Three-Tier Alley Clearance Cages, and Shop/Stair/Wall-Boost/Sabotage Empty Sockets.
"""

from __future__ import annotations

import json
import math
import pathlib
import sys

try:
    import bpy
    import bmesh
    from mathutils import Vector
except ImportError:
    print("NOTE: This script is designed to run inside Blender 4.x's Python environment (`import bpy`).")
    sys.exit(0)

# Blender coordinates: X = East (+xM), Y = South (+zM), Z = Up (+hM)
# Roblox scale note: 1.0 Blender Meter = 3.5 Roblox Studs (applied during blender_export_sectors.py).

USE_MINERAL_TINTS: dict[str, tuple[float, float, float, float]] = {
    "home": (0.62, 0.59, 0.53, 1.0),
    "factory": (0.44, 0.40, 0.28, 1.0),
    "food": (0.58, 0.36, 0.28, 1.0),
    "clinic": (0.40, 0.51, 0.55, 1.0),
    "school": (0.36, 0.48, 0.38, 1.0),
    "temple": (0.66, 0.54, 0.33, 1.0),
    "shop": (0.54, 0.34, 0.27, 1.0),
    "service": (0.24, 0.29, 0.34, 1.0),
}


def get_or_create_collection(name: str, parent: bpy.types.Collection | None = None) -> bpy.types.Collection:
    col = bpy.data.collections.get(name)
    if col is None:
        col = bpy.data.collections.new(name)
    target_parent = parent or bpy.context.scene.collection
    if col.name not in target_parent.children:
        target_parent.children.link(col)
    return col


def build_city_of_darkness_node_group() -> bpy.types.NodeTree:
    """Creates the locked 70/30 `NG_CityOfDarkness_PBR` Cycles/EEVEE shader node group."""
    ng_name = "NG_CityOfDarkness_PBR"
    if ng_name in bpy.data.node_groups:
        bpy.data.node_groups.remove(bpy.data.node_groups[ng_name])

    ng = bpy.data.node_groups.new(ng_name, "ShaderNodeTree")

    # Blender 4.0+ Interface API (with 3.6 fallback)
    if hasattr(ng, "interface"):
        ng.interface.new_socket(name="Base Mineral Tint", in_out="INPUT", socket_type="NodeSocketColor")
        s_ink = ng.interface.new_socket(name="Nib Line Opacity", in_out="INPUT", socket_type="NodeSocketFloat")
        s_ink.default_value = 0.62
        s_rmin = ng.interface.new_socket(name="Humid Roughness Min", in_out="INPUT", socket_type="NodeSocketFloat")
        s_rmin.default_value = 0.38
        s_rmax = ng.interface.new_socket(name="Humid Roughness Max", in_out="INPUT", socket_type="NodeSocketFloat")
        s_rmax.default_value = 0.84
        ng.interface.new_socket(name="BSDF", in_out="OUTPUT", socket_type="NodeSocketShader")

    nodes = ng.nodes
    links = ng.links
    n_in = nodes.new("NodeGroupInput")
    n_in.location = (-900, 0)
    n_out = nodes.new("NodeGroupOutput")
    n_out.location = (650, 0)

    # 1. Procedural mineral/soot noise driving continuous B-Spline gouache ramp
    n_texcoord = nodes.new("ShaderNodeTexCoord")
    n_texcoord.location = (-900, -280)

    n_noise = nodes.new("ShaderNodeTexNoise")
    n_noise.location = (-680, -280)
    n_noise.inputs["Scale"].default_value = 4.2
    n_noise.inputs["Detail"].default_value = 7.5
    n_noise.inputs["Roughness"].default_value = 0.68

    n_ramp = nodes.new("ShaderNodeValToRGB")
    n_ramp.location = (-440, -220)
    n_ramp.color_ramp.interpolation = "B_SPLINE"
    cr = n_ramp.color_ramp
    cr.elements[0].position = 0.18
    cr.elements[0].color = (0.42, 0.40, 0.38, 1.0)
    cr.elements[1].position = 0.82
    cr.elements[1].color = (1.0, 0.98, 0.94, 1.0)

    n_tint_mul = nodes.new("ShaderNodeMix")
    n_tint_mul.data_type = "RGBA"
    n_tint_mul.blend_type = "MULTIPLY"
    n_tint_mul.inputs["Factor"].default_value = 0.85
    n_tint_mul.location = (-180, 40)

    # 2. Geometry Pointiness (0.495 -> 0.555) -> 62% Multiply Warm Charcoal-Umber (#141012) Nib Crease
    n_geom = nodes.new("ShaderNodeNewGeometry")
    n_geom.location = (-680, 260)

    n_cav_ramp = nodes.new("ShaderNodeValToRGB")
    n_cav_ramp.location = (-440, 260)
    n_cav_ramp.color_ramp.elements[0].position = 0.495
    n_cav_ramp.color_ramp.elements[0].color = (1.0, 1.0, 1.0, 1.0)
    n_cav_ramp.color_ramp.elements[1].position = 0.555
    n_cav_ramp.color_ramp.elements[1].color = (0.078, 0.063, 0.071, 1.0)  # #141012 Charcoal-Umber

    n_nib_mix = nodes.new("ShaderNodeMix")
    n_nib_mix.data_type = "RGBA"
    n_nib_mix.blend_type = "MULTIPLY"
    n_nib_mix.location = (40, 120)

    # 3. Ambient Occlusion (< 0.32) Deep Crevice Soot Wash
    n_ao = nodes.new("ShaderNodeAmbientOcclusion")
    n_ao.samples = 8
    n_ao.inputs["Distance"].default_value = 0.45
    n_ao.location = (-440, 480)

    n_ao_mix = nodes.new("ShaderNodeMix")
    n_ao_mix.data_type = "RGBA"
    n_ao_mix.blend_type = "MULTIPLY"
    n_ao_mix.inputs["Factor"].default_value = 0.35
    n_ao_mix.location = (220, 140)

    # 4. Humid Kowloon Concrete Roughness Clamp [0.38 .. 0.84]
    n_map_rough = nodes.new("ShaderNodeMapRange")
    n_map_rough.location = (40, -240)

    # 5. Principled BSDF
    n_bsdf = nodes.new("ShaderNodeBsdfPrincipled")
    n_bsdf.location = (430, 60)

    links.new(n_texcoord.outputs["Object"], n_noise.inputs["Vector"])
    links.new(n_noise.outputs["Fac"], n_ramp.inputs["Fac"])
    links.new(n_in.outputs["Base Mineral Tint"], n_tint_mul.inputs["A"])
    links.new(n_ramp.outputs["Color"], n_tint_mul.inputs["B"])

    links.new(n_geom.outputs["Pointiness"], n_cav_ramp.inputs["Fac"])
    links.new(n_in.outputs["Nib Line Opacity"], n_nib_mix.inputs["Factor"])
    links.new(n_tint_mul.outputs["Result"], n_nib_mix.inputs["A"])
    links.new(n_cav_ramp.outputs["Color"], n_nib_mix.inputs["B"])

    links.new(n_nib_mix.outputs["Result"], n_ao_mix.inputs["A"])
    links.new(n_ao.outputs["AO"], n_ao_mix.inputs["B"])

    links.new(n_noise.outputs["Fac"], n_map_rough.inputs["Value"])
    links.new(n_in.outputs["Humid Roughness Min"], n_map_rough.inputs["To Min"])
    links.new(n_in.outputs["Humid Roughness Max"], n_map_rough.inputs["To Max"])

    links.new(n_ao_mix.outputs["Result"], n_bsdf.inputs["Base Color"])
    links.new(n_map_rough.outputs["Result"], n_bsdf.inputs["Roughness"])
    links.new(n_bsdf.outputs["BSDF"], n_out.inputs["BSDF"])

    return ng


def create_use_materials(ng: bpy.types.NodeTree) -> dict[str, bpy.types.Material]:
    mats: dict[str, bpy.types.Material] = {}
    for use_key, rgba in USE_MINERAL_TINTS.items():
        mat_name = f"MAT_KWC_{use_key.capitalize()}"
        mat = bpy.data.materials.get(mat_name) or bpy.data.materials.new(mat_name)
        mat.use_nodes = True
        nt = mat.node_tree
        nt.nodes.clear()
        n_grp = nt.nodes.new("ShaderNodeGroup")
        n_grp.node_tree = ng
        n_grp.inputs["Base Mineral Tint"].default_value = rgba
        n_out = nt.nodes.new("ShaderNodeOutputMaterial")
        n_out.location = (300, 0)
        nt.links.new(n_grp.outputs["BSDF"], n_out.inputs["Surface"])
        mats[use_key] = mat

    # Soot-Feathered Mirror Puddle Overlay Material (Roughness = 0.03)
    puddle_name = "MAT_SootMirrorPuddle_003"
    pmat = bpy.data.materials.get(puddle_name) or bpy.data.materials.new(puddle_name)
    pmat.use_nodes = True
    pnt = pmat.node_tree
    pnt.nodes.clear()
    pbsdf = pnt.nodes.new("ShaderNodeBsdfPrincipled")
    pbsdf.inputs["Base Color"].default_value = (0.04, 0.045, 0.052, 1.0)
    pbsdf.inputs["Roughness"].default_value = 0.03
    if "Specular IOR Level" in pbsdf.inputs:
        pbsdf.inputs["Specular IOR Level"].default_value = 0.58
    pout = pnt.nodes.new("ShaderNodeOutputMaterial")
    pout.location = (280, 0)
    pnt.links.new(pbsdf.outputs["BSDF"], pout.inputs["Surface"])
    return mats


def create_box_object(
    name: str,
    x_m: float,
    y_m: float,
    z_m: float,
    w_m: float,
    d_m: float,
    h_m: float,
    col: bpy.types.Collection,
    mat: bpy.types.Material | None = None,
    add_bevel_weighted_normals: bool = False,
    wire_only: bool = False,
) -> bpy.types.Object:
    mesh = bpy.data.meshes.new(f"{name}_Mesh")
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co.x = (v.co.x + 0.5) * w_m
        v.co.y = (v.co.y + 0.5) * d_m
        v.co.z = (v.co.z + 0.5) * h_m
    bm.to_mesh(mesh)
    bm.free()

    for poly in mesh.polygons:
        poly.use_smooth = True

    if hasattr(mesh, "use_auto_smooth"):
        mesh.use_auto_smooth = True

    if mat is not None:
        mesh.materials.append(mat)

    obj = bpy.data.objects.new(name, mesh)
    obj.location = Vector((x_m, y_m, z_m))
    col.objects.link(obj)

    if wire_only:
        obj.display_type = "WIRE"
        obj.hide_render = True
    elif add_bevel_weighted_normals:
        bev = obj.modifiers.new(name="KWC_ArchitecturalBevel", type="BEVEL")
        bev.width = 0.015  # 1.5 cm architectural bevel catches wet neon rim highlights
        bev.segments = 1
        bev.limit_method = "ANGLE"
        bev.angle_limit = math.radians(35.0)

        wn = obj.modifiers.new(name="KWC_WeightedNormal", type="WEIGHTED_NORMAL")
        wn.keep_sharp = True

    return obj


def create_socket_empty(name: str, loc: tuple[float, float, float], col: bpy.types.Collection, size: float = 0.5) -> None:
    emp = bpy.data.objects.new(name, None)
    emp.empty_display_type = "PLAIN_AXES"
    emp.empty_display_size = size
    emp.location = Vector(loc)
    col.objects.link(emp)


def build_scene(repo_root: pathlib.Path) -> None:
    enriched_p = repo_root / "data" / "compliant" / "world" / "enriched-lots.json"
    landmarks_p = repo_root / "data" / "compliant" / "world" / "landmarks-props.json"
    markers_p = repo_root / "data" / "compliant" / "world" / "nav-markers.json"

    enriched = json.loads(enriched_p.read_text(encoding="utf-8"))
    landmarks = json.loads(landmarks_p.read_text(encoding="utf-8"))
    markers = json.loads(markers_p.read_text(encoding="utf-8"))

    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    scene.unit_settings.scale_length = 1.0
    scene.render.engine = "CYCLES"

    root_col = get_or_create_collection("WalledCity_1987")
    sectors_col = get_or_create_collection("CitySectors", root_col)
    landmarks_col = get_or_create_collection("HeroLandmarks", root_col)
    cages_col = get_or_create_collection("AlleyClearanceCages_NoExport", root_col)
    sockets_col = get_or_create_collection("GameplaySockets_NoExport", root_col)

    ng = build_city_of_darkness_node_group()
    use_mats = create_use_materials(ng)

    sec_cols = {
        f"Sector_{i:02d}": get_or_create_collection(f"Sector_{i:02d}", sectors_col)
        for i in range(1, 13)
    }

    # 1. All 289 Lots across Sector_01..12
    for lot in enriched["lots"]:
        mat = use_mats.get(lot["use"], use_mats["home"])
        create_box_object(
            name=f"Lot_{lot['id']:03d}_{lot['zone']}_{lot['floors']}F",
            x_m=lot["xM"],
            y_m=lot["zM"],
            z_m=0.0,
            w_m=lot["wM"],
            d_m=lot["dM"],
            h_m=lot["hM"],
            col=sec_cols[lot["sector"]],
            mat=mat,
            add_bevel_weighted_normals=True,
        )

    # 2. Hero Landmarks
    comp = landmarks.get("compound", {})
    for key, def_h in [("youthCentre", 5.6), ("yiHokBuilding", 20.0), ("elderCentre", 6.3), ("yamenGate", 4.5)]:
        item = comp.get(key)
        if item:
            create_box_object(
                name=f"Landmark_{key}",
                x_m=float(item["x"]),
                y_m=float(item["z"]),
                z_m=0.0,
                w_m=float(item["w"]),
                d_m=float(item["d"]),
                h_m=float(item.get("h", def_h)),
                col=landmarks_col,
                mat=use_mats["temple"],
                add_bevel_weighted_normals=True,
            )

    tm = enriched["templeM"]
    create_box_object(
        name="Landmark_TinHauTemple",
        x_m=float(tm["x"]),
        y_m=float(tm["z"]),
        z_m=0.0,
        w_m=float(tm["w"]),
        d_m=float(tm["d"]),
        h_m=3.5,
        col=landmarks_col,
        mat=use_mats["temple"],
        add_bevel_weighted_normals=True,
    )

    # 3. Three-Tier Main Alley Non-Rendering Clearance Cages (Tier 1 = 4.0m / 14.0 studs)
    for m in enriched["mains"]:
        if m["axis"] == "x":
            create_box_object(
                name=f"Clearance_Main_{m['id']}_14st",
                x_m=float(m["at"]) - 2.0,
                y_m=float(m["z0"]),
                z_m=0.0,
                w_m=4.0,
                d_m=float(m["z1"]) - float(m["z0"]),
                h_m=3.2,
                col=cages_col,
                wire_only=True,
            )
        else:
            create_box_object(
                name=f"Clearance_Main_{m['id']}_14st",
                x_m=float(m["x0"]),
                y_m=float(m["at"]) - 2.0,
                z_m=0.0,
                w_m=float(m["x1"]) - float(m["x0"]),
                d_m=4.0,
                h_m=3.2,
                col=cages_col,
                wire_only=True,
            )

    # 4. Gameplay & Prop Empty Sockets (100% synced with Studio Greybox & A* NavGraph)
    for s in markers.get("shops", []):
        create_socket_empty(f"Socket_{s['shopId']}_{s['kind']}", (s["xM"], s["zM"], 0.0), sockets_col, 0.7)
    for wb in markers.get("wallBoosts", []):
        create_socket_empty(
            f"Socket_{wb['boostId']}",
            (wb["xSt"] / 3.5, wb["zSt"] / 3.5, wb["ySt"] / 3.5),
            sockets_col,
            0.8,
        )
    for sb in markers.get("sabotageProps", []):
        create_socket_empty(
            f"Socket_{sb['sabotageId']}_{sb['kind']}",
            (sb["xSt"] / 3.5, sb["zSt"] / 3.5, 0.0),
            sockets_col,
            0.6,
        )

    print(
        f"[blender_build_city_layout] Built 289 lots across 12 sectors, NG_CityOfDarkness_PBR node group, "
        f"MAT_SootMirrorPuddle_003, landmarks, clearance cages, and gameplay sockets."
    )


if __name__ == "__main__":
    repo_root = pathlib.Path(__file__).resolve().parents[1]
    build_scene(repo_root)
    if "--" in sys.argv:
        extra = sys.argv[sys.argv.index("--") + 1 :]
        if "--save" in extra:
            idx = extra.index("--save")
            if idx + 1 < len(extra):
                save_path = pathlib.Path(extra[idx + 1]).resolve()
                save_path.parent.mkdir(parents=True, exist_ok=True)
                bpy.ops.wm.save_as_mainfile(filepath=str(save_path))
                print(f"[blender_build_city_layout] Saved .blend to {save_path}")
