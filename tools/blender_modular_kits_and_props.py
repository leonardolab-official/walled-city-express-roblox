"""
Task P2.4 — Blender 4.x Remaining 6 Trim Sheets (14 Total), Modular Kits, Landmarks/Fleet & 22 Micro-Rimmed Parcels
Walled City Express (城寨快遞) — Roblox Adaptation

HOW TO RUN IN BLENDER 4.x:
  1. Run `tools/blender_build_city_layout.py` and `tools/blender_vertical_slice_setup.py`.
  2. Run `tools/blender_modular_kits_and_props.py` (optional `-- --bake-trims --export-props`).

Completes Phase 2A 3D Asset Library:
  - Remaining 6 `NG_CityOfDarkness_PBR` Trim Sheets (`TRIM_09`..`TRIM_14`, 14 total < 120 MB budget).
  - Modular Tenement/Rooftop & Interactive Gameplay Props (`CantileverFlowerCage`, `StairGate`,
    `RooftopWaterTank`, `FishboneTVAerial`, `BambooScaffold`, `VendingMachine`, `SupplyCrate`,
    `RollingShutter`, `RedWashbasinStack`, `CoreFuseBox`).
  - Hero Landmarks & Compliant `KCB` 7-Vehicle Fleet + `KaiTak747_Approach` widebody blockouts.
  - All 22 Compliant Delivery Parcel Meshes (`claypot` 臘味煲仔飯, `bbq`, `rice`, `herbal`, etc.)
    with a locked `-0.005 m` (`-0.018 stud`) Inverted-Hull Charcoal-Umber Micro-Rim modifier.
"""

from __future__ import annotations

import json
import pathlib
import sys

try:
    import bpy
    import bmesh
    from mathutils import Vector
except ImportError:
    print("NOTE: Run this script inside Blender 4.x (`import bpy`).")
    sys.exit(0)

STUD_PER_METER = 3.5

REMAINING_SIX_TRIM_SPECS: list[tuple[str, tuple[float, float, float, float], float, float, float, float, float]] = [
    # (Name, BaseMineralTintRGBA, RoughMin, RoughMax, Metallic, GridScale, BumpStrength)
    ("TRIM_09_QingMasonryGranite", (0.42, 0.41, 0.40, 1.0), 0.66, 0.86, 0.00, 6.0, 0.95),
    ("TRIM_10_LacqueredTempleWoodGold", (0.55, 0.17, 0.14, 1.0), 0.24, 0.48, 0.72, 8.0, 0.62),
    ("TRIM_11_CanvasAwningStripes", (0.20, 0.34, 0.28, 1.0), 0.62, 0.84, 0.00, 9.0, 0.58),
    ("TRIM_12_KCBVehicleLiveries", (0.76, 0.22, 0.18, 1.0), 0.32, 0.56, 0.00, 5.0, 0.55),
    ("TRIM_13_ParcelCardboardWicker", (0.62, 0.48, 0.33, 1.0), 0.58, 0.84, 0.00, 16.0, 0.76),
    ("TRIM_14_VendingSabotageMetal", (0.68, 0.24, 0.20, 1.0), 0.36, 0.68, 0.85, 6.0, 0.72),
]


def get_or_create_collection(name: str, parent: bpy.types.Collection | None = None) -> bpy.types.Collection:
    col = bpy.data.collections.get(name)
    if col is None:
        col = bpy.data.collections.new(name)
    target = parent or bpy.context.scene.collection
    if col.name not in target.children:
        target.children.link(col)
    return col


def _apply_local_box_uvs(bm: bmesh.types.BMesh, tile_m: float = 1.5) -> None:
    bm.verts.ensure_lookup_table()
    bm.faces.ensure_lookup_table()
    bm.normal_update()
    uv_layer = bm.loops.layers.uv.verify()
    inv = 1.0 / max(tile_m, 0.05)
    for face in bm.faces:
        nx, ny, nz = abs(face.normal.x), abs(face.normal.y), abs(face.normal.z)
        for loop in face.loops:
            vx, vy, vz = loop.vert.co.x, loop.vert.co.y, loop.vert.co.z
            if nx >= ny and nx >= nz:
                u, v = vy * inv, vz * inv
            elif ny >= nz:
                u, v = vx * inv, vz * inv
            else:
                u, v = vx * inv, vy * inv
            loop[uv_layer].uv = (u, v)


def ensure_remaining_trims_and_rim_mat() -> tuple[dict[str, bpy.types.Material], bpy.types.Material]:
    ng = bpy.data.node_groups.get("NG_CityOfDarkness_PBR")
    if ng is None:
        raise RuntimeError("NG_CityOfDarkness_PBR missing — run tools/blender_build_city_layout.py first.")

    mats: dict[str, bpy.types.Material] = {}
    for name, rgba, r_min, r_max, metallic, grid_scale, bump_str in REMAINING_SIX_TRIM_SPECS:
        mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
        mat.use_nodes = True
        nt = mat.node_tree
        nt.nodes.clear()
        n_grp = nt.nodes.new("ShaderNodeGroup")
        n_grp.node_tree = ng
        n_grp.inputs["Base Mineral Tint"].default_value = rgba
        n_grp.inputs["Nib Line Opacity"].default_value = 0.62
        n_grp.inputs["Humid Roughness Min"].default_value = r_min
        n_grp.inputs["Humid Roughness Max"].default_value = r_max
        if "Metallic" in n_grp.inputs:
            n_grp.inputs["Metallic"].default_value = metallic
        if "Tile Grid Scale" in n_grp.inputs:
            n_grp.inputs["Tile Grid Scale"].default_value = grid_scale
        if "Bump Strength" in n_grp.inputs:
            n_grp.inputs["Bump Strength"].default_value = bump_str
        n_out = nt.nodes.new("ShaderNodeOutputMaterial")
        n_out.location = (300, 0)
        nt.links.new(n_grp.outputs["BSDF"], n_out.inputs["Surface"])
        mat["kwc_metallic"] = metallic
        mats[name] = mat

    # Backface-culled Charcoal-Umber (#141012) Micro-Rim material ONLY for -0.018st parcel silhouettes
    rim_name = "MAT_ParcelCharcoalRim_141012"
    rim = bpy.data.materials.get(rim_name) or bpy.data.materials.new(rim_name)
    rim.use_nodes = True
    rim.use_backface_culling = True
    rnt = rim.node_tree
    rnt.nodes.clear()
    em = rnt.nodes.new("ShaderNodeBsdfPrincipled")
    em.inputs["Base Color"].default_value = (0.078, 0.063, 0.071, 1.0)
    em.inputs["Roughness"].default_value = 0.92
    rout = rnt.nodes.new("ShaderNodeOutputMaterial")
    rout.location = (260, 0)
    rnt.links.new(em.outputs["BSDF"], rout.inputs["Surface"])

    return mats, rim


def add_box_prefab(
    name: str,
    dims: tuple[float, float, float],
    loc: tuple[float, float, float],
    col: bpy.types.Collection,
    mat: bpy.types.Material | None,
    micro_rim_mat: bpy.types.Material | None = None,
) -> bpy.types.Object:
    if name in bpy.data.objects:
        return bpy.data.objects[name]

    mesh = bpy.data.meshes.new(f"{name}_Mesh")
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0, calc_uvs=True)
    for v in bm.verts:
        v.co.x *= dims[0]
        v.co.y *= dims[1]
        v.co.z = (v.co.z + 0.5) * dims[2]
    _apply_local_box_uvs(bm, tile_m=1.5)
    bm.to_mesh(mesh)
    bm.free()

    for p in mesh.polygons:
        p.use_smooth = True

    if mat:
        mesh.materials.append(mat)

    obj = bpy.data.objects.new(name, mesh)
    obj.location = Vector(loc)
    col.objects.link(obj)

    bev = obj.modifiers.new("Bevel_1cm", "BEVEL")
    bev.width = 0.01
    bev.segments = 1

    if micro_rim_mat is not None:
        mesh.materials.append(micro_rim_mat)
        sol = obj.modifiers.new("MicroRim_018stud", "SOLIDIFY")
        sol.thickness = -0.0051  # -0.018 Roblox studs (crisp handheld parcel silhouette)
        sol.use_flip_normals = True
        sol.material_offset = 1

    return obj


def build_modular_kits_and_fleet(
    repo_root: pathlib.Path,
    mats: dict[str, bpy.types.Material],
    rim_mat: bpy.types.Material,
) -> tuple[int, int, int]:
    kits_col = get_or_create_collection("ModularKits_Library")
    fleet_col = get_or_create_collection("Landmarks_And_KCB_Fleet")
    parcels_col = get_or_create_collection("DeliveryParcels_22")

    mat_iron = bpy.data.materials.get("TRIM_03_RustedIronCagesShutters") or mats["TRIM_14_VendingSabotageMetal"]
    mat_zinc = bpy.data.materials.get("TRIM_05_CorrugatedZincRooftop") or mat_iron
    mat_wood = bpy.data.materials.get("TRIM_06_TimberPlankBamboo") or mats["TRIM_13_ParcelCardboardWicker"]

    # 1. Modular Tenement, Rooftop & Sabotage Props (parked in staging row Y = -18m)
    kit_specs = [
        ("Kit_CantileverFlowerCage_3m", (3.0, 0.75, 1.35), mat_iron),
        ("Kit_CollapsibleStairGate_1m4", (1.38, 0.35, 2.35), mat_iron),
        ("Kit_RooftopWaterTank_Galv", (1.65, 1.65, 1.85), mat_zinc),
        ("Kit_FishboneTVAerial", (0.95, 1.45, 2.60), mat_iron),
        ("Kit_BambooScaffoldBay", (3.20, 0.65, 5.00), mat_wood),
        ("Prop_VendingMachine_HK87", (1.08, 0.74, 2.00), mats["TRIM_14_VendingSabotageMetal"]),
        ("Prop_SupplyCrate_HK87", (0.95, 0.95, 0.95), mat_wood),
        ("Sabotage_RollingShutter", (2.60, 0.18, 2.50), mat_iron),
        ("Sabotage_RedWashbasinStack", (0.68, 0.68, 0.82), mats["TRIM_14_VendingSabotageMetal"]),
        ("Sabotage_CoreFuseBox", (0.52, 0.24, 0.72), mat_iron),
    ]
    for i, (kname, dims, kmat) in enumerate(kit_specs):
        add_box_prefab(kname, dims, (i * 4.5, -18.0, 0.0), kits_col, kmat)

    # 2. Compliant KCB 7-Vehicle Fleet + Kai Tak 747 Widebody Approach Prefab (parked Y = -32m)
    fleet_specs = [
        ("Fleet_01_KCB_DoubleDecker", (2.50, 9.80, 4.35)),
        ("Fleet_02_PublicLightMinibus14", (2.05, 5.40, 2.25)),
        ("Fleet_03_KowloonCrownTaxi", (1.72, 4.65, 1.45)),
        ("Fleet_04_GoodsLorry_Kowloon", (2.30, 6.80, 3.10)),
        ("Fleet_05_DeliveryVan", (1.82, 4.50, 1.95)),
        ("Fleet_06_FlatbedHardwareTruck", (2.25, 6.40, 2.65)),
        ("Fleet_07_CompactSedan87", (1.68, 4.30, 1.40)),
        ("Landmark_KaiTak747_Widebody", (19.5, 22.0, 6.20)),
    ]
    for i, (fname, dims) in enumerate(fleet_specs):
        add_box_prefab(fname, dims, (i * 22.0, -32.0, 0.0), fleet_col, mats["TRIM_12_KCBVehicleLiveries"])

    # 3. All 22 Compliant Delivery Parcels from data/compliant/gameplay/delivery.json
    delivery_p = repo_root / "data" / "compliant" / "gameplay" / "delivery.json"
    delivery_data = json.loads(delivery_p.read_text(encoding="utf-8"))
    run_items = delivery_data.get("runItem", {})

    for idx, (item_key, meta) in enumerate(sorted(run_items.items())):
        slots = int(meta.get("slots", 1))
        dims = (0.46, 0.38, 0.36) if slots == 1 else (0.64, 0.52, 0.50)
        add_box_prefab(
            f"Parcel_{idx + 1:02d}_{item_key}",
            dims,
            (idx * 1.25, -10.0, 0.0),
            parcels_col,
            mats["TRIM_13_ParcelCardboardWicker"],
            micro_rim_mat=rim_mat,
        )

    return len(kit_specs), len(fleet_specs), len(run_items)


def export_props_fbx(out_dir: pathlib.Path) -> int:
    out_dir.mkdir(parents=True, exist_ok=True)
    exported = 0
    for col_name in ["ModularKits_Library", "Landmarks_And_KCB_Fleet", "DeliveryParcels_22"]:
        col = bpy.data.collections.get(col_name)
        if not col or len(col.objects) == 0:
            continue
        bpy.context.view_layer.update()
        for _o in bpy.context.view_layer.objects:
            _o.select_set(False)
        for o in col.objects:
            o.select_set(True)
        bpy.context.view_layer.objects.active = col.objects[0]
        fbx_p = out_dir / f"{col_name}.fbx"
        bpy.ops.export_scene.fbx(
            filepath=str(fbx_p),
            use_selection=True,
            global_scale=0.01 * STUD_PER_METER,
            apply_unit_scale=True,
            apply_scale_options="FBX_SCALE_ALL",
            axis_forward="-Z",
            axis_up="Y",
            object_types={"MESH"},
            use_mesh_modifiers=True,
            mesh_smooth_type="FACE",
        )
        exported += len(col.objects)
    return exported


if __name__ == "__main__":
    repo_root = pathlib.Path(__file__).resolve().parents[1]
    trims, rim_mat = ensure_remaining_trims_and_rim_mat()
    n_kits, n_fleet, n_parcels = build_modular_kits_and_fleet(repo_root, trims, rim_mat)
    print(
        f"[blender_modular_kits_and_props] Complete -> +6 Trim Sheets (14 Total), "
        f"ModularKits={n_kits}, Fleet/747={n_fleet}, Micro-Rimmed Parcels={n_parcels}."
    )
    extra = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    if "--bake-trims" in extra:
        sys.path.insert(0, str(repo_root / "tools"))
        import blender_vertical_slice_setup  # type: ignore

        blender_vertical_slice_setup.bake_trim_sheets_preview(repo_root / "bakes_1024", list(trims.values()))
    if "--export-props" in extra:
        total_exp = export_props_fbx(repo_root / "blender_exports" / "props")
        print(f"[blender_modular_kits_and_props] Exported {total_exp} prop meshes to blender_exports/props/")
    if bpy.data.filepath:
        bpy.ops.wm.save_mainfile(compress=True)
        print(f"[blender_modular_kits_and_props] Updated {bpy.data.filepath}")
