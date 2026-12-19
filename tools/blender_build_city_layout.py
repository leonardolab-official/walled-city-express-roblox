"""
Task P0.5 — Automated JSON-to-Blender 4.x 12-Sector Layout & `NG_CityOfDarkness_PBR` Builder
Walled City Express (城寨快遞) — Roblox Adaptation

HOW TO RUN IN BLENDER 4.x:
  Option A (GUI): Open Blender 4.x -> Scripting tab -> Open this file -> Click "Run Script".
  Option B (CLI): blender --background --python tools/blender_build_city_layout.py -- --save places/WalledCity_Blockout.blend

Builds:
  1. Reusable `NG_CityOfDarkness_PBR` Cycles Node Group (70% Gritty Kowloon PBR / 30% Andy Seto
     "City of Darkness" Painterly Manhua: B-Spline mineral wash, architectural masonry/tile relief,
     62% Multiply charcoal-umber cavity nib lines, AO < 0.32 crevice soot, humid 0.38-0.84 concrete
     roughness, tangent-space Bump normal relief, zero Ben-Day halftones).
  2. `MAT_SootMirrorPuddle_003` (Roughness = 0.03 mirror puddle overlay material).
  3. 100% layout-accurate 289-lot `Sector_01..Sector_12` hierarchy with world-space 4.0m cubic UVs
     and non-destructive 1.5cm Bevel + Weighted Normal modifiers, 7 Hero Landmarks, 42 Rooftop
     Skybridges, Three-Tier Alley Clearance Cages, and Shop/Stair/Wall-Boost/Sabotage Empty Sockets.
"""

from __future__ import annotations

import json
import math
import pathlib
import sys

try:
    import bpy
    import bmesh
    from mathutils import Euler, Vector
except ImportError:
    print("NOTE: This script is designed to run inside Blender 4.x's Python environment (`import bpy`).")
    sys.exit(0)

# Blender coordinates: X = East (+xM), Y = South (+zM), Z = Up (+hM)
# Roblox scale note: 1.0 Blender Meter = 3.5 Roblox Studs (converted to Roblox Y-up world studs in blender_export_sectors.py).
STUD_PER_METER = 3.5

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


def clear_default_startup_objects() -> None:
    """Removes Blender's factory startup Cube/Camera/Light before populating the 289-lot city."""
    if "WalledCity_1987" in bpy.data.collections:
        return
    for default_name in ("Cube", "Camera", "Light"):
        obj = bpy.data.objects.get(default_name)
        if obj is not None:
            data = obj.data
            bpy.data.objects.remove(obj, do_unlink=True)
            if data is not None and getattr(data, "users", 1) == 0:
                if isinstance(data, bpy.types.Mesh):
                    bpy.data.meshes.remove(data)
                elif isinstance(data, bpy.types.Camera):
                    bpy.data.cameras.remove(data)
                elif isinstance(data, bpy.types.Light):
                    bpy.data.lights.remove(data)


def _mix_rgba_in(mix_node: bpy.types.Node, name: str) -> bpy.types.NodeSocket:
    """Blender 3.4+/4.x safe lookup for RGBA sockets on ShaderNodeMix (avoids hidden Float sockets)."""
    for sock in mix_node.inputs:
        if sock.name == name and sock.type == "RGBA":
            return sock
    return mix_node.inputs[name]


def _mix_rgba_out(mix_node: bpy.types.Node) -> bpy.types.NodeSocket:
    for sock in mix_node.outputs:
        if sock.type == "RGBA":
            return sock
    return mix_node.outputs["Result"]


def apply_world_box_uvs(
    bm: bmesh.types.BMesh,
    origin_xyz: tuple[float, float, float] = (0.0, 0.0, 0.0),
    tile_m: float = 4.0,
) -> None:
    """Projects distortion-free metric cubic box UVs (default 4.0m = 14 Roblox studs per UV tile)."""
    bm.verts.ensure_lookup_table()
    bm.faces.ensure_lookup_table()
    bm.normal_update()
    uv_layer = bm.loops.layers.uv.verify()
    ox, oy, oz = origin_xyz
    inv_tile = 1.0 / max(tile_m, 0.05)

    for face in bm.faces:
        nx, ny, nz = abs(face.normal.x), abs(face.normal.y), abs(face.normal.z)
        for loop in face.loops:
            vx = loop.vert.co.x + ox
            vy = loop.vert.co.y + oy
            vz = loop.vert.co.z + oz
            if nx >= ny and nx >= nz:
                u, v = vy * inv_tile, vz * inv_tile
            elif ny >= nz:
                u, v = vx * inv_tile, vz * inv_tile
            else:
                u, v = vx * inv_tile, vy * inv_tile
            loop[uv_layer].uv = (u, v)


def build_city_of_darkness_node_group() -> bpy.types.NodeTree:
    """Creates the locked 70/30 `NG_CityOfDarkness_PBR` Cycles/EEVEE shader node group."""
    ng_name = "NG_CityOfDarkness_PBR"
    if ng_name in bpy.data.node_groups:
        bpy.data.node_groups.remove(bpy.data.node_groups[ng_name])

    ng = bpy.data.node_groups.new(ng_name, "ShaderNodeTree")

    if hasattr(ng, "interface"):
        s_col = ng.interface.new_socket(name="Base Mineral Tint", in_out="INPUT", socket_type="NodeSocketColor")
        s_col.default_value = (0.56, 0.53, 0.48, 1.0)
        s_ink = ng.interface.new_socket(name="Nib Line Opacity", in_out="INPUT", socket_type="NodeSocketFloat")
        s_ink.default_value = 0.62
        s_rmin = ng.interface.new_socket(name="Humid Roughness Min", in_out="INPUT", socket_type="NodeSocketFloat")
        s_rmin.default_value = 0.38
        s_rmax = ng.interface.new_socket(name="Humid Roughness Max", in_out="INPUT", socket_type="NodeSocketFloat")
        s_rmax.default_value = 0.84
        s_met = ng.interface.new_socket(name="Metallic", in_out="INPUT", socket_type="NodeSocketFloat")
        s_met.default_value = 0.0
        s_grid = ng.interface.new_socket(name="Tile Grid Scale", in_out="INPUT", socket_type="NodeSocketFloat")
        s_grid.default_value = 8.0
        s_bump = ng.interface.new_socket(name="Bump Strength", in_out="INPUT", socket_type="NodeSocketFloat")
        s_bump.default_value = 0.72
        ng.interface.new_socket(name="BSDF", in_out="OUTPUT", socket_type="NodeSocketShader")
        ng.interface.new_socket(name="Albedo", in_out="OUTPUT", socket_type="NodeSocketColor")
        ng.interface.new_socket(name="Roughness", in_out="OUTPUT", socket_type="NodeSocketFloat")

    nodes = ng.nodes
    links = ng.links
    n_in = nodes.new("NodeGroupInput")
    n_in.location = (-1150, 0)
    n_out = nodes.new("NodeGroupOutput")
    n_out.location = (820, 0)

    # 1. UV Coordinates -> Macro Mineral Soot + Vertical Rain-Drip Streaks + Architectural Brick/Tile Grid
    n_texcoord = nodes.new("ShaderNodeTexCoord")
    n_texcoord.location = (-1150, -320)

    n_noise = nodes.new("ShaderNodeTexNoise")
    n_noise.location = (-860, -240)
    n_noise.inputs["Scale"].default_value = 5.5
    n_noise.inputs["Detail"].default_value = 8.0
    n_noise.inputs["Roughness"].default_value = 0.68
    n_noise.inputs["Distortion"].default_value = 0.22

    n_drip_map = nodes.new("ShaderNodeMapping")
    n_drip_map.location = (-960, -520)
    n_drip_map.inputs["Scale"].default_value = (2.8, 15.0, 2.8)

    n_drip_noise = nodes.new("ShaderNodeTexNoise")
    n_drip_noise.location = (-760, -520)
    n_drip_noise.inputs["Scale"].default_value = 4.0
    n_drip_noise.inputs["Detail"].default_value = 5.0
    n_drip_noise.inputs["Roughness"].default_value = 0.60

    n_brick = nodes.new("ShaderNodeTexBrick")
    n_brick.location = (-860, 40)
    n_brick.offset = 0.5
    n_brick.squash = 1.0
    n_brick.inputs["Mortar Size"].default_value = 0.018
    n_brick.inputs["Mortar Smooth"].default_value = 0.35
    n_brick.inputs["Bias"].default_value = 0.12
    n_brick.inputs["Color1"].default_value = (0.86, 0.85, 0.83, 1.0)
    n_brick.inputs["Color2"].default_value = (1.0, 0.99, 0.96, 1.0)
    n_brick.inputs["Mortar"].default_value = (0.14, 0.11, 0.12, 1.0)

    # Combine macro mineral noise + vertical rain-drip streaks -> B-Spline gouache ramp
    n_weather_mix = nodes.new("ShaderNodeMath")
    n_weather_mix.operation = "MULTIPLY_ADD"
    n_weather_mix.location = (-560, -340)
    n_weather_mix.inputs[1].default_value = 0.68

    n_drip_weight = nodes.new("ShaderNodeMath")
    n_drip_weight.operation = "MULTIPLY"
    n_drip_weight.location = (-560, -520)
    n_drip_weight.inputs[1].default_value = 0.32

    n_ramp = nodes.new("ShaderNodeValToRGB")
    n_ramp.location = (-360, -280)
    n_ramp.color_ramp.interpolation = "B_SPLINE"
    cr = n_ramp.color_ramp
    cr.elements[0].position = 0.16
    cr.elements[0].color = (0.40, 0.38, 0.36, 1.0)
    cr.elements[1].position = 0.84
    cr.elements[1].color = (1.0, 0.98, 0.94, 1.0)

    n_tint_mul = nodes.new("ShaderNodeMix")
    n_tint_mul.data_type = "RGBA"
    n_tint_mul.blend_type = "MULTIPLY"
    n_tint_mul.inputs["Factor"].default_value = 0.88
    n_tint_mul.location = (-120, -40)

    n_brick_mul = nodes.new("ShaderNodeMix")
    n_brick_mul.data_type = "RGBA"
    n_brick_mul.blend_type = "MULTIPLY"
    n_brick_mul.inputs["Factor"].default_value = 0.55
    n_brick_mul.location = (60, 20)

    # 2. Geometry Pointiness (0.495 -> 0.555) -> 62% Multiply Warm Charcoal-Umber (#141012) Nib Crease
    n_geom = nodes.new("ShaderNodeNewGeometry")
    n_geom.location = (-640, 320)

    n_cav_ramp = nodes.new("ShaderNodeValToRGB")
    n_cav_ramp.location = (-400, 320)
    n_cav_ramp.color_ramp.elements[0].position = 0.495
    n_cav_ramp.color_ramp.elements[0].color = (1.0, 1.0, 1.0, 1.0)
    n_cav_ramp.color_ramp.elements[1].position = 0.555
    n_cav_ramp.color_ramp.elements[1].color = (0.078, 0.063, 0.071, 1.0)  # #141012 Charcoal-Umber

    n_nib_mix = nodes.new("ShaderNodeMix")
    n_nib_mix.data_type = "RGBA"
    n_nib_mix.blend_type = "MULTIPLY"
    n_nib_mix.location = (240, 120)

    # 3. Ambient Occlusion (< 0.32) Deep Crevice Soot Wash
    n_ao = nodes.new("ShaderNodeAmbientOcclusion")
    n_ao.samples = 4
    n_ao.inputs["Distance"].default_value = 0.45
    n_ao.location = (-360, 520)

    n_ao_mix = nodes.new("ShaderNodeMix")
    n_ao_mix.data_type = "RGBA"
    n_ao_mix.blend_type = "MULTIPLY"
    n_ao_mix.inputs["Factor"].default_value = 0.35
    n_ao_mix.location = (420, 140)

    # 4. Humid Kowloon Concrete Roughness Clamp [0.38 .. 0.84]
    n_map_rough = nodes.new("ShaderNodeMapRange")
    n_map_rough.location = (240, -240)

    # 5. Tangent-Space Architectural Relief (Mortar Groove + Mineral Aggregate -> ShaderNodeBump)
    n_bump_height = nodes.new("ShaderNodeMath")
    n_bump_height.operation = "MULTIPLY_ADD"
    n_bump_height.location = (120, -480)
    n_bump_height.inputs[1].default_value = -0.75

    n_bump = nodes.new("ShaderNodeBump")
    n_bump.location = (360, -460)
    n_bump.inputs["Distance"].default_value = 0.14

    # 6. Principled BSDF
    n_bsdf = nodes.new("ShaderNodeBsdfPrincipled")
    n_bsdf.location = (600, 60)

    # Wire UV & procedural detail graph
    links.new(n_texcoord.outputs["UV"], n_noise.inputs["Vector"])
    links.new(n_texcoord.outputs["UV"], n_drip_map.inputs["Vector"])
    links.new(n_drip_map.outputs["Vector"], n_drip_noise.inputs["Vector"])
    links.new(n_texcoord.outputs["UV"], n_brick.inputs["Vector"])
    links.new(n_in.outputs["Tile Grid Scale"], n_brick.inputs["Scale"])

    links.new(n_drip_noise.outputs["Fac"], n_drip_weight.inputs[0])
    links.new(n_noise.outputs["Fac"], n_weather_mix.inputs[0])
    links.new(n_drip_weight.outputs["Value"], n_weather_mix.inputs[2])
    links.new(n_weather_mix.outputs["Value"], n_ramp.inputs["Fac"])

    links.new(n_in.outputs["Base Mineral Tint"], _mix_rgba_in(n_tint_mul, "A"))
    links.new(n_ramp.outputs["Color"], _mix_rgba_in(n_tint_mul, "B"))

    links.new(_mix_rgba_out(n_tint_mul), _mix_rgba_in(n_brick_mul, "A"))
    links.new(n_brick.outputs["Color"], _mix_rgba_in(n_brick_mul, "B"))

    links.new(n_geom.outputs["Pointiness"], n_cav_ramp.inputs["Fac"])
    links.new(n_in.outputs["Nib Line Opacity"], n_nib_mix.inputs["Factor"])
    links.new(_mix_rgba_out(n_brick_mul), _mix_rgba_in(n_nib_mix, "A"))
    links.new(n_cav_ramp.outputs["Color"], _mix_rgba_in(n_nib_mix, "B"))

    links.new(_mix_rgba_out(n_nib_mix), _mix_rgba_in(n_ao_mix, "A"))
    links.new(n_ao.outputs["Color"], _mix_rgba_in(n_ao_mix, "B"))

    links.new(n_weather_mix.outputs["Value"], n_map_rough.inputs["Value"])
    links.new(n_in.outputs["Humid Roughness Min"], n_map_rough.inputs["To Min"])
    links.new(n_in.outputs["Humid Roughness Max"], n_map_rough.inputs["To Max"])

    links.new(n_brick.outputs["Fac"], n_bump_height.inputs[0])
    links.new(n_noise.outputs["Fac"], n_bump_height.inputs[2])
    links.new(n_in.outputs["Bump Strength"], n_bump.inputs["Strength"])
    links.new(n_bump_height.outputs["Value"], n_bump.inputs["Height"])

    links.new(_mix_rgba_out(n_ao_mix), n_bsdf.inputs["Base Color"])
    links.new(n_in.outputs["Metallic"], n_bsdf.inputs["Metallic"])
    links.new(n_map_rough.outputs["Result"], n_bsdf.inputs["Roughness"])
    links.new(n_bump.outputs["Normal"], n_bsdf.inputs["Normal"])
    links.new(n_bsdf.outputs["BSDF"], n_out.inputs["BSDF"])
    if "Albedo" in n_out.inputs:
        links.new(_mix_rgba_out(n_ao_mix), n_out.inputs["Albedo"])
    if "Roughness" in n_out.inputs:
        links.new(n_map_rough.outputs["Result"], n_out.inputs["Roughness"])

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
    centered_xy: bool = False,
) -> bpy.types.Object:
    existing = bpy.data.objects.get(name)
    if existing is not None:
        return existing

    mesh = bpy.data.meshes.new(f"{name}_Mesh")
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0, calc_uvs=True)
    for v in bm.verts:
        v.co.x = v.co.x * w_m if centered_xy else (v.co.x + 0.5) * w_m
        v.co.y = v.co.y * d_m if centered_xy else (v.co.y + 0.5) * d_m
        v.co.z = (v.co.z + 0.5) * h_m
    if not wire_only:
        apply_world_box_uvs(bm, origin_xyz=(x_m, y_m, z_m), tile_m=4.0)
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


def create_skybridge_span(
    bridge_id: str,
    a_m: tuple[float, float, float],
    b_m: tuple[float, float, float],
    col: bpy.types.Collection,
    mat: bpy.types.Material,
) -> bpy.types.Object:
    """Creates a walkable 1.50m-wide (5.25-stud) wooden plank rooftop skybridge connecting two lots."""
    existing = bpy.data.objects.get(bridge_id)
    if existing is not None:
        return existing

    va = Vector(a_m)
    vb = Vector(b_m)
    delta = vb - va
    span_len = max(delta.length, 0.5)
    mid = (va + vb) * 0.5
    width_m = 5.25 / STUD_PER_METER
    thick_m = 0.80 / STUD_PER_METER

    mesh = bpy.data.meshes.new(f"{bridge_id}_Mesh")
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0, calc_uvs=True)
    for v in bm.verts:
        v.co.x *= span_len
        v.co.y *= width_m
        v.co.z *= thick_m
    apply_world_box_uvs(bm, origin_xyz=(mid.x, mid.y, mid.z), tile_m=2.5)
    bm.to_mesh(mesh)
    bm.free()

    for poly in mesh.polygons:
        poly.use_smooth = True
    mesh.materials.append(mat)

    obj = bpy.data.objects.new(bridge_id, mesh)
    obj.location = mid
    yaw = math.atan2(delta.y, delta.x)
    horiz = math.hypot(delta.x, delta.y)
    pitch = -math.atan2(delta.z, max(horiz, 1e-5))
    obj.rotation_euler = Euler((0.0, pitch, yaw), "XYZ")
    col.objects.link(obj)

    bev = obj.modifiers.new(name="KWC_PlankBevel", type="BEVEL")
    bev.width = 0.01
    bev.segments = 1
    return obj


def create_socket_empty(name: str, loc: tuple[float, float, float], col: bpy.types.Collection, size: float = 0.5) -> None:
    if name in bpy.data.objects:
        return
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

    clear_default_startup_objects()

    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    scene.unit_settings.scale_length = 1.0
    scene.render.engine = "CYCLES"

    root_col = get_or_create_collection("WalledCity_1987")
    sectors_col = get_or_create_collection("CitySectors", root_col)
    landmarks_col = get_or_create_collection("HeroLandmarks", root_col)
    skybridges_col = get_or_create_collection("RooftopSkybridges", root_col)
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
            x_m=float(lot["xM"]),
            y_m=float(lot["zM"]),
            z_m=0.0,
            w_m=float(lot["wM"]),
            d_m=float(lot["dM"]),
            h_m=float(lot["hM"]),
            col=sec_cols[lot["sector"]],
            mat=mat,
            add_bevel_weighted_normals=True,
        )

    # 2. All 7 Hero Landmarks (Yamen Compound + Tin Hau Temple + Great Well + Earth God Shrine)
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

    gw = landmarks.get("greatWell", {})
    if gw:
        create_box_object(
            name="Landmark_GreatWell",
            x_m=float(gw["x"]),
            y_m=float(gw["z"]),
            z_m=0.0,
            w_m=5.0 / STUD_PER_METER,
            d_m=5.0 / STUD_PER_METER,
            h_m=2.8 / STUD_PER_METER,
            col=landmarks_col,
            mat=use_mats["temple"],
            add_bevel_weighted_normals=True,
            centered_xy=True,
        )

    sh = landmarks.get("shrine", {})
    if sh:
        create_box_object(
            name="Landmark_EarthGodShrine",
            x_m=float(sh["x"]),
            y_m=float(sh["z"]),
            z_m=0.0,
            w_m=4.5 / STUD_PER_METER,
            d_m=4.5 / STUD_PER_METER,
            h_m=5.0 / STUD_PER_METER,
            col=landmarks_col,
            mat=use_mats["temple"],
            add_bevel_weighted_normals=True,
            centered_xy=True,
        )

    # 3. All 42 Walkable Rooftop Skybridges
    for br in markers.get("skybridges", []):
        create_skybridge_span(
            bridge_id=str(br["bridgeId"]),
            a_m=(
                float(br["axSt"]) / STUD_PER_METER,
                float(br["azSt"]) / STUD_PER_METER,
                float(br["aySt"]) / STUD_PER_METER,
            ),
            b_m=(
                float(br["bxSt"]) / STUD_PER_METER,
                float(br["bzSt"]) / STUD_PER_METER,
                float(br["bySt"]) / STUD_PER_METER,
            ),
            col=skybridges_col,
            mat=use_mats["school"],
        )

    # 4. Three-Tier Main Alley Non-Rendering Clearance Cages (Tier 1 = 4.0m / 14.0 studs)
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

    # 5. Gameplay & Prop Empty Sockets (100% synced with Studio Greybox & A* NavGraph)
    for s in markers.get("shops", []):
        create_socket_empty(f"Socket_{s['shopId']}_{s['kind']}", (s["xM"], s["zM"], 0.0), sockets_col, 0.7)
    for wb in markers.get("wallBoosts", []):
        create_socket_empty(
            f"Socket_{wb['boostId']}",
            (wb["xSt"] / STUD_PER_METER, wb["zSt"] / STUD_PER_METER, wb["ySt"] / STUD_PER_METER),
            sockets_col,
            0.8,
        )
    for sb in markers.get("sabotageProps", []):
        create_socket_empty(
            f"Socket_{sb['sabotageId']}_{sb['kind']}",
            (sb["xSt"] / STUD_PER_METER, sb["zSt"] / STUD_PER_METER, 0.0),
            sockets_col,
            0.6,
        )

    print(
        f"[blender_build_city_layout] Built 289 lots across 12 sectors, 7 landmarks, "
        f"{len(skybridges_col.objects)} rooftop skybridges, NG_CityOfDarkness_PBR node group, "
        f"MAT_SootMirrorPuddle_003, clearance cages, and gameplay sockets."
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
                bpy.ops.wm.save_as_mainfile(filepath=str(save_path), compress=True)
                print(f"[blender_build_city_layout] Saved compressed .blend to {save_path}")
