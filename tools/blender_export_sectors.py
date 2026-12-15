"""
Task P0.5b — 1-Click Blender 4.x -> Roblox 12-Sector x Material Super-Mesh FBX Exporter
Walled City Express (城寨快遞) — Roblox Adaptation

HOW TO RUN IN BLENDER 4.x:
  Open your modeled Walled City .blend -> Scripting tab -> Open & Run `tools/blender_export_sectors.py`
  (or via CLI: `blender WalledCity.blend --background --python tools/blender_export_sectors.py`)

Implements Master Plan Section 3.2:
  - Non-destructively duplicates `Sector_01..Sector_12` meshes into a temp working buffer.
  - Applies modifiers (1.5 cm Bevel + Weighted Normals) and transforms.
  - Scales from Blender Meters to Roblox Studs (`1 m = 3.5 studs`, `0.01` FBX unit factor).
  - Merges static geometry by `(Sector_ID, Primary_Material)` so the entire 289-lot city exports
    as `< 180` static `MeshPart`s (well below the `< 1,200` mobile Workspace part ceiling!).
  - Outputs `blender_exports/Sector_01.fbx` .. `Sector_12.fbx` + `HeroLandmarks.fbx` ready for
    Roblox Studio 3D Bulk Importer (`Import As Single Mesh = Off`, `Insert Using Scene Position = On`).
"""

from __future__ import annotations

import pathlib
import sys

try:
    import bpy
except ImportError:
    print("NOTE: Run this script inside Blender 4.x (`import bpy`).")
    sys.exit(0)

STUD_PER_METER = 3.5


def export_collection_as_supermeshes(src_col: bpy.types.Collection, out_fbx: pathlib.Path) -> int:
    mesh_objs = [o for o in src_col.all_objects if o.type == "MESH" and not o.hide_render]
    if not mesh_objs:
        return 0

    tmp_col = bpy.data.collections.new(f"__TMP_EXPORT_{src_col.name}")
    bpy.context.scene.collection.children.link(tmp_col)

    by_mat: dict[str, list[bpy.types.Object]] = {}
    bpy.ops.object.select_all(action="DESELECT")

    for src_obj in mesh_objs:
        dup = src_obj.copy()
        dup.data = src_obj.data.copy()
        tmp_col.objects.link(dup)

        bpy.context.view_layer.objects.active = dup
        dup.select_set(True)
        for mod in list(dup.modifiers):
            try:
                bpy.ops.object.modifier_apply(modifier=mod.name)
            except RuntimeError:
                pass
        # Scale meters -> Roblox studs (1 m = 3.5 studs)
        dup.location *= STUD_PER_METER
        dup.scale *= STUD_PER_METER
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        dup.select_set(False)

        mat_key = dup.data.materials[0].name if dup.data.materials else "MAT_Default"
        by_mat.setdefault(mat_key, []).append(dup)

    merged_objs: list[bpy.types.Object] = []
    for mat_key, group in by_mat.items():
        bpy.ops.object.select_all(action="DESELECT")
        for o in group:
            o.select_set(True)
        bpy.context.view_layer.objects.active = group[0]
        if len(group) > 1:
            bpy.ops.object.join()
        merged = bpy.context.view_layer.objects.active
        merged.name = f"{src_col.name}__{mat_key}"
        merged_objs.append(merged)

    bpy.ops.object.select_all(action="DESELECT")
    for o in merged_objs:
        o.select_set(True)

    out_fbx.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.fbx(
        filepath=str(out_fbx),
        use_selection=True,
        global_scale=0.01,  # Roblox Studio Bulk Importer 1-unit = 1-stud convention
        apply_unit_scale=True,
        apply_scale_options="FBX_SCALE_ALL",
        axis_forward="-Y",
        axis_up="Z",
        object_types={"MESH"},
        use_mesh_modifiers=True,
        mesh_smooth_type="FACE",
        path_mode="COPY",
    )

    # Clean up temporary merged duplicates
    for o in merged_objs:
        mesh_data = o.data
        bpy.data.objects.remove(o, do_unlink=True)
        if mesh_data and mesh_data.users == 0:
            bpy.data.meshes.remove(mesh_data)
    bpy.data.collections.remove(tmp_col)
    return len(merged_objs)


def main() -> None:
    repo_root = pathlib.Path(__file__).resolve().parents[1]
    out_dir = repo_root / "blender_exports"

    sectors_parent = bpy.data.collections.get("CitySectors")
    total_supermeshes = 0
    if sectors_parent:
        for sec_col in sorted(sectors_parent.children, key=lambda c: c.name):
            count = export_collection_as_supermeshes(sec_col, out_dir / f"{sec_col.name}.fbx")
            total_supermeshes += count
            print(f"[blender_export_sectors] Exported {sec_col.name}.fbx ({count} merged Super-Meshes)")

    landmarks_col = bpy.data.collections.get("HeroLandmarks")
    if landmarks_col:
        l_count = export_collection_as_supermeshes(landmarks_col, out_dir / "HeroLandmarks.fbx")
        total_supermeshes += l_count
        print(f"[blender_export_sectors] Exported HeroLandmarks.fbx ({l_count} merged Super-Meshes)")

    print(f"[blender_export_sectors] COMPLETE -> Total Workspace Static Super-Meshes: {total_supermeshes} (Budget < 1,200).")


if __name__ == "__main__":
    main()
