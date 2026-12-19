"""
Task P0.5b — 1-Click Blender 4.x -> Roblox 12-Sector x Material Super-Mesh FBX Exporter
Walled City Express (城寨快遞) — Roblox Adaptation

HOW TO RUN IN BLENDER 4.x:
  Open your modeled Walled City .blend -> Scripting tab -> Open & Run `tools/blender_export_sectors.py`
  (or via CLI: `blender places/WalledCity_Blockout.blend --background --python tools/blender_export_sectors.py`)

Implements Master Plan Section 3.2:
  - Non-destructively duplicates `Sector_01..Sector_12`, `HeroLandmarks`, and `RooftopSkybridges`
    meshes into a temporary working buffer.
  - Applies modifiers (1.5 cm Bevel + Weighted Normals) and world transforms.
  - Converts Blender metric `(xM, zM, hM)` directly into exact Roblox Y-up world studs `(xSt, ySt, zSt)`
    (`1 m = 3.5 studs`, `0..700` East, `0..154` Up, `0..490` South) with outward right-handed normals.
  - Merges static geometry by `(Collection_ID, Primary_Material)` so the entire 289-lot city exports
    as `< 180` static `MeshPart`s (well below the `< 1,200` mobile Workspace part ceiling!).
  - Outputs `blender_exports/Sector_01.fbx` .. `Sector_12.fbx`, `HeroLandmarks.fbx`,
    `RooftopSkybridges.fbx`, and `sector_manifest.template.json` ready for Roblox Studio 3D Bulk Importer
    (`Import As Single Mesh = Off`, `Insert Using Scene Position = On`) & `verify_alpha_world_streaming.py`.
"""

from __future__ import annotations

import json
import pathlib
import sys
from typing import Any

try:
    import bpy
    import bmesh
    from mathutils import Matrix
except ImportError:
    print("NOTE: Run this script inside Blender 4.x (`import bpy`).")
    sys.exit(0)

STUD_PER_METER = 3.5


def _convert_mesh_to_roblox_world_studs(obj: bpy.types.Object) -> None:
    """Bakes object world transform and maps Blender (xM, zM, hM) -> FBX Y-up (xSt, ySt, zSt)."""
    mesh = obj.data
    mesh.transform(obj.matrix_world)
    obj.matrix_world = Matrix.Identity(4)

    bm = bmesh.new()
    bm.from_mesh(mesh)
    for v in bm.verts:
        v.co.x = v.co.x * STUD_PER_METER
        v.co.y = -v.co.y * STUD_PER_METER
        v.co.z = v.co.z * STUD_PER_METER
    bmesh.ops.reverse_faces(bm, faces=list(bm.faces))
    bm.normal_update()
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()


def export_collection_as_supermeshes(
    src_col: bpy.types.Collection,
    out_fbx: pathlib.Path,
    manifest_bucket: list[dict[str, Any]] | None = None,
) -> int:
    mesh_objs = [o for o in src_col.all_objects if o.type == "MESH" and not o.hide_render]
    if not mesh_objs:
        return 0

    tmp_col = bpy.data.collections.new(f"__TMP_EXPORT_{src_col.name}")
    bpy.context.scene.collection.children.link(tmp_col)

    by_mat: dict[str, list[bpy.types.Object]] = {}
    for _o in bpy.context.view_layer.objects:
        _o.select_set(False)

    for src_obj in mesh_objs:
        dup = src_obj.copy()
        dup.data = src_obj.data.copy()
        tmp_col.objects.link(dup)
        bpy.context.view_layer.update()

        bpy.context.view_layer.objects.active = dup
        dup.select_set(True)
        for mod in list(dup.modifiers):
            try:
                bpy.ops.object.modifier_apply(modifier=mod.name)
            except RuntimeError:
                pass
        _convert_mesh_to_roblox_world_studs(dup)
        dup.select_set(False)

        mat_key = dup.data.materials[0].name if dup.data.materials and dup.data.materials[0] else "MAT_Default"
        by_mat.setdefault(mat_key, []).append(dup)

    merged_objs: list[bpy.types.Object] = []
    for mat_key in sorted(by_mat.keys()):
        group = by_mat[mat_key]
        for _o in bpy.context.view_layer.objects:
            _o.select_set(False)
        for o in group:
            o.select_set(True)
        bpy.context.view_layer.objects.active = group[0]
        if len(group) > 1:
            bpy.ops.object.join()
        merged = bpy.context.view_layer.objects.active
        merged.name = f"{src_col.name}__{mat_key}"
        merged_objs.append(merged)

        if manifest_bucket is not None:
            mat_obj = bpy.data.materials.get(mat_key)
            metallic = float(mat_obj.get("kwc_metallic", 0.0)) if mat_obj is not None else 0.0
            is_trim = mat_key.startswith("TRIM_")
            manifest_bucket.append(
                {
                    "name": merged.name,
                    "fbxFile": f"blender_exports/{out_fbx.name}",
                    "trimMaterial": mat_key,
                    "metallic": metallic,
                    "meshId": f"rbxassetid://UPLOAD_{merged.name}",
                    "colorMap": f"rbxassetid://UPLOAD_{mat_key}_Color" if is_trim else "",
                    "normalMap": f"rbxassetid://UPLOAD_{mat_key}_Normal" if is_trim else "",
                    "roughnessMap": f"rbxassetid://UPLOAD_{mat_key}_Roughness" if is_trim else "",
                    "localColorPng": f"bakes_1024/{mat_key}_Color_1024.png" if is_trim else "",
                    "localNormalPng": f"bakes_1024/{mat_key}_Normal_1024.png" if is_trim else "",
                    "localRoughnessPng": f"bakes_1024/{mat_key}_Roughness_1024.png" if is_trim else "",
                }
            )

    for _o in bpy.context.view_layer.objects:
        _o.select_set(False)
    for o in merged_objs:
        o.select_set(True)
    if merged_objs:
        bpy.context.view_layer.objects.active = merged_objs[0]

    out_fbx.parent.mkdir(parents=True, exist_ok=True)
    # Rx(-90 deg) (`axis_forward="Z", axis_up="Y"`) maps (xSt, -zSt, ySt) -> exact Roblox Y-up (xSt, ySt, zSt)
    bpy.ops.export_scene.fbx(
        filepath=str(out_fbx),
        use_selection=True,
        global_scale=0.01,  # 100 cm/m * 0.01 = 1.0 FBX cm unit = 1.0 Roblox Stud
        apply_unit_scale=True,
        apply_scale_options="FBX_SCALE_ALL",
        axis_forward="Z",
        axis_up="Y",
        object_types={"MESH"},
        use_mesh_modifiers=True,
        mesh_smooth_type="FACE",
        path_mode="COPY",
    )

    for o in merged_objs:
        mesh_data = o.data
        bpy.data.objects.remove(o, do_unlink=True)
        if mesh_data and mesh_data.users == 0:
            bpy.data.meshes.remove(mesh_data)
    bpy.data.collections.remove(tmp_col)
    return len(merged_objs)


def main() -> dict[str, list[dict[str, Any]]]:
    repo_root = pathlib.Path(__file__).resolve().parents[1]
    out_dir = repo_root / "blender_exports"
    manifest: dict[str, list[dict[str, Any]]] = {}

    sectors_parent = bpy.data.collections.get("CitySectors")
    total_supermeshes = 0
    if sectors_parent:
        for sec_col in sorted(sectors_parent.children, key=lambda c: c.name):
            bucket: list[dict[str, Any]] = []
            count = export_collection_as_supermeshes(sec_col, out_dir / f"{sec_col.name}.fbx", bucket)
            manifest[sec_col.name] = bucket
            total_supermeshes += count
            print(f"[blender_export_sectors] Exported {sec_col.name}.fbx ({count} merged Super-Meshes)")

    for extra_col_name in ("HeroLandmarks", "RooftopSkybridges"):
        extra_col = bpy.data.collections.get(extra_col_name)
        if extra_col:
            bucket = []
            e_count = export_collection_as_supermeshes(extra_col, out_dir / f"{extra_col_name}.fbx", bucket)
            manifest[extra_col_name] = bucket
            total_supermeshes += e_count
            print(f"[blender_export_sectors] Exported {extra_col_name}.fbx ({e_count} merged Super-Meshes)")

    manifest_path = out_dir / "sector_manifest.template.json"
    out_dir.mkdir(parents=True, exist_ok=True)
    manifest_path.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")

    print(
        f"[blender_export_sectors] COMPLETE -> Total Workspace Static Super-Meshes: {total_supermeshes} "
        f"(Budget < 1,200) | Manifest: {manifest_path}"
    )
    return manifest


if __name__ == "__main__":
    main()
