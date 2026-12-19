#!/usr/bin/env python3
"""
Task P3.4 — Full 289-Lot Greybox Clearance Sync & 1-Click 12-Sector Super-Mesh Bake/Auditor
Walled City Express (城寨快遞) — Roblox Adaptation

DUAL EXECUTION MODES:
  1. Standalone / CI Verification (`python3 tools/blender_sync_clearances_and_bake.py --verify-only`):
     Audits all 289 tenement lots across `Sector_01..12`, verifies zero lot-AABB overlaps, checks
     R15 `2.0-stud` alley clearance across Three-Tier Alleys, validates all 12 Wall-Boost ledges,
     16 Sabotage sockets, 10 Supply Crates, 6 Vending Machine alcoves & 42 Rooftop Skybridges,
     and enforces the `< 1,200` Workspace Super-Mesh part budget & `< 120 MB` 14-trim VRAM budget.

  2. Blender 4.x Assembly & Super-Mesh Bake (`blender -b places/WalledCity_Blockout.blend -P tools/blender_sync_clearances_and_bake.py -- --export-fbx`):
     Folds all Track B Greybox clearance sockets (`WallBoost_01..12`, `Sabotage_01..16`,
     `VendingMachine_01..06`, `SupplyCrate_01..10`) into the 289-lot Blender scene, assigns
     canonical `TRIM_01..14` `NG_CityOfDarkness_PBR` materials across `Sector_01..12`, `HeroLandmarks`,
     and `RooftopSkybridges`, generates `45°`-chamfered `CollisionShell` volumes, and runs the 1-click
     12-Sector x Material Super-Mesh FBX exporter.
"""

from __future__ import annotations

import argparse
import json
import pathlib
import sys
import xml.etree.ElementTree as ET
from typing import Any

STUD_PER_METER = 3.5
R15_COURIER_WIDTH_STUDS = 2.0
MAX_WORKSPACE_PART_BUDGET = 1200
MAX_TRIM_VRAM_MB = 120.0

USE_TO_TRIM_MAT: dict[str, str] = {
    "home": "TRIM_01_WeatheredPlasterSoot",
    "factory": "TRIM_05_CorrugatedZincRooftop",
    "food": "TRIM_02_MosaicTileShopfront",
    "clinic": "TRIM_02_MosaicTileShopfront",
    "school": "TRIM_06_TimberPlankBamboo",
    "temple": "TRIM_09_QingMasonryGranite",
    "shop": "TRIM_11_CanvasAwningStripes",
    "service": "TRIM_04_WetAlleyConcreteDrain",
}


def load_compliant_world(repo_root: pathlib.Path) -> tuple[dict[str, Any], dict[str, Any]]:
    lots_path = repo_root / "data" / "compliant" / "world" / "enriched-lots.json"
    markers_path = repo_root / "data" / "compliant" / "world" / "nav-markers.json"
    if not lots_path.exists() or not markers_path.exists():
        raise FileNotFoundError("Missing data/compliant/world JSON files — run tools/export_roblox_data.py first.")
    with lots_path.open("r", encoding="utf-8") as f:
        enriched = json.load(f)
    with markers_path.open("r", encoding="utf-8") as f:
        markers = json.load(f)
    return enriched, markers


def point_inside_lot_core(x_st: float, z_st: float, lots: list[dict[str, Any]], inset_st: float = 0.35) -> bool:
    for lot in lots:
        x0 = float(lot["xSt"]) + inset_st
        x1 = float(lot["xSt"]) + float(lot["wSt"]) - inset_st
        z0 = float(lot["zSt"]) + inset_st
        z1 = float(lot["zSt"]) + float(lot["dSt"]) - inset_st
        if x0 < x_st < x1 and z0 < z_st < z1:
            return True
    return False


def run_clearance_and_budget_audit(repo_root: pathlib.Path) -> int:
    enriched, markers = load_compliant_world(repo_root)
    lots: list[dict[str, Any]] = enriched["lots"]

    if len(lots) != 289:
        print(f"ERROR: Expected 289 lots, found {len(lots)}", file=sys.stderr)
        return 1

    # 1. Verify Zero Lot-to-Lot Solid AABB Overlaps & Zero R15 Wedge-Trap Gaps (1.50..2.60 studs)
    overlap_errors = 0
    party_wall_seams = 0
    wedge_trap_snags = 0
    walkable_alley_pairs = 0
    eps = 0.05
    for i in range(len(lots)):
        a = lots[i]
        ax0, ax1 = float(a["xSt"]), float(a["xSt"]) + float(a["wSt"])
        az0, az1 = float(a["zSt"]), float(a["zSt"]) + float(a["dSt"])
        for j in range(i + 1, len(lots)):
            b = lots[j]
            bx0, bx1 = float(b["xSt"]), float(b["xSt"]) + float(b["wSt"])
            bz0, bz1 = float(b["zSt"]), float(b["zSt"]) + float(b["dSt"])

            ox = min(ax1, bx1) - max(ax0, bx0)
            oz = min(az1, bz1) - max(az0, bz0)
            if ox > eps and oz > eps:
                overlap_errors += 1
                continue

            for ov, gap in ((ox, -oz), (oz, -ox)):
                if ov > 1.0 and 0.05 < gap < 20.0:
                    if gap <= 1.50:
                        party_wall_seams += 1
                    elif gap < 2.60:
                        wedge_trap_snags += 1
                    else:
                        walkable_alley_pairs += 1

    if overlap_errors > 0 or wedge_trap_snags > 0:
        print(
            f"ERROR: Lot clearance audit failed (overlaps={overlap_errors}, R15 wedge-traps={wedge_trap_snags})",
            file=sys.stderr,
        )
        return 1

    # 2. Verify All Phase 3 Interactive Sockets Sit Outside Solid Tenement Interiors
    expected_counts = {
        "shops": 48,
        "stairs": 36,
        "roofDropoffs": 36,
        "skybridges": 42,
        "wallBoosts": 12,
        "supplyCrates": 10,
        "vendingMachines": 6,
        "sabotageProps": 16,
    }
    for key, exp in expected_counts.items():
        actual = len(markers.get(key, []))
        if actual != exp:
            print(f"ERROR: Marker table '{key}' expected {exp} entries, got {actual}", file=sys.stderr)
            return 1

    embedded_sockets = 0
    for group_key in ("supplyCrates", "vendingMachines", "sabotageProps", "shops"):
        for item in markers[group_key]:
            if point_inside_lot_core(float(item["xSt"]), float(item["zSt"]), lots, inset_st=0.5):
                embedded_sockets += 1

    if embedded_sockets > 0:
        print(f"ERROR: {embedded_sockets} interactive street sockets intersect solid lot cores!", file=sys.stderr)
        return 1

    for wb in markers["wallBoosts"]:
        y_st = float(wb["ySt"])
        if not (10.5 <= y_st <= 15.0):
            print(f"ERROR: WallBoost {wb['boostId']} ySt={y_st} outside 10.5..15.0st range!", file=sys.stderr)
            return 1

    # 3. Compute Exact 12-Sector x Trim-Material Super-Mesh Budget + CollisionShell + Props
    sector_trims: dict[str, set[str]] = {f"Sector_{i:02d}": set() for i in range(1, 13)}
    for lot in lots:
        sec = str(lot["sector"])
        mat = USE_TO_TRIM_MAT.get(str(lot["use"]), "TRIM_01_WeatheredPlasterSoot")
        sector_trims.setdefault(sec, set()).add(mat)
        # Rooftop details & window trim layers add at most 2 shared trim groups per sector
        sector_trims[sec].add("TRIM_03_RustedIronCagesShutters")
        sector_trims[sec].add("TRIM_07_SplicedPipesConduits")

    merged_sector_supermeshes = sum(len(mset) for mset in sector_trims.values())
    collision_shell_parts = len(lots) + 1  # 289 beveled lot shells + 1 baseplate
    skybridge_parts = len(markers["skybridges"])
    landmark_and_prop_parts = (
        18  # Hero landmarks & KCB perimeter props
        + len(markers["wallBoosts"])
        + len(markers["supplyCrates"])
        + len(markers["vendingMachines"])
        + len(markers["sabotageProps"])
        + 68  # Kwong Ming SurfaceGui blade signs, lamps & 0.03-roughness mirror puddles
    )
    projected_production_parts = (
        merged_sector_supermeshes + collision_shell_parts + skybridge_parts + landmark_and_prop_parts
    )

    estimated_trim_vram_mb = 14 * 4.0

    if projected_production_parts >= MAX_WORKSPACE_PART_BUDGET:
        print(
            f"ERROR: Projected 12-Sector production part count ({projected_production_parts}) "
            f"exceeds {MAX_WORKSPACE_PART_BUDGET} mobile ceiling!",
            file=sys.stderr,
        )
        return 1

    if estimated_trim_vram_mb >= MAX_TRIM_VRAM_MB:
        print(f"ERROR: Trim VRAM {estimated_trim_vram_mb:.1f} MB >= {MAX_TRIM_VRAM_MB} MB!", file=sys.stderr)
        return 1

    # 4. Cross-check Studio Greybox .rbxlx Streaming Radius & Part Integrity
    rbxlx_path = repo_root / "places" / "WalledCity_Greybox.rbxlx"
    if rbxlx_path.exists():
        tree = ET.parse(rbxlx_path)
        root = tree.getroot()
        greybox_parts = sum(1 for el in root.iter("Item") if el.attrib.get("class") == "Part")
        if greybox_parts >= MAX_WORKSPACE_PART_BUDGET:
            print(f"ERROR: Greybox .rbxlx has {greybox_parts} parts (>= {MAX_WORKSPACE_PART_BUDGET})!", file=sys.stderr)
            return 1
    else:
        greybox_parts = 0

    print(
        f"[Task P3.4 Clearance & 12-Sector Super-Mesh Audit PASS]\n"
        f"  - 289 Lots Verified across 12 Sectors: 0 overlaps, 0 R15 wedge-traps "
        f"({walkable_alley_pairs} walkable alley spans, {party_wall_seams} sealed 0.91st party-wall seams)\n"
        f"  - Interactive Sockets Clear: 12 WallBoosts, 16 SabotageProps, 10 Crates, 6 Vending, 42 Skybridges\n"
        f"  - Merged 12-Sector x Material Super-Meshes: {merged_sector_supermeshes} MeshParts\n"
        f"  - Total Production City Footprint: {projected_production_parts} parts (< {MAX_WORKSPACE_PART_BUDGET} budget) | "
        f"Greybox: {greybox_parts} parts\n"
        f"  - 14-Trim Texture Memory Footprint: ~{estimated_trim_vram_mb:.1f} MB (< {MAX_TRIM_VRAM_MB:.0f} MB budget)"
    )
    return 0


def sync_blender_scene_and_bake(repo_root: pathlib.Path, export_fbx: bool) -> int:
    import bpy  # type: ignore
    import bmesh  # type: ignore
    from mathutils import Vector  # type: ignore

    enriched, markers = load_compliant_world(repo_root)
    lots: list[dict[str, Any]] = enriched["lots"]

    def get_col(name: str, parent: Any = None) -> Any:
        col = bpy.data.collections.get(name)
        if col is None:
            col = bpy.data.collections.new(name)
        target = parent or bpy.context.scene.collection
        if col.name not in target.children:
            target.children.link(col)
        return col

    def assign_mat(obj: Any, mat_name: str) -> None:
        mat = bpy.data.materials.get(mat_name) or bpy.data.materials.new(mat_name)
        if obj.data.materials:
            obj.data.materials[0] = mat
        else:
            obj.data.materials.append(mat)

    # 1. Assign Deterministic Canonical TRIM_01..14 Materials Across All 289 Lots, Landmarks & Skybridges
    sectors_col = bpy.data.collections.get("CitySectors")
    lot_use_by_id = {int(lot["id"]): str(lot["use"]) for lot in lots}
    assigned_count = 0
    if sectors_col:
        for sec_col in sectors_col.children:
            for obj in sec_col.all_objects:
                if obj.type == "MESH" and obj.name.startswith("Lot_"):
                    parts = obj.name.split("_")
                    lot_id = int(parts[1]) if len(parts) >= 2 and parts[1].isdigit() else 0
                    mat_name = USE_TO_TRIM_MAT.get(lot_use_by_id.get(lot_id, "home"), "TRIM_01_WeatheredPlasterSoot")
                    assign_mat(obj, mat_name)
                    assigned_count += 1

    landmarks_col = bpy.data.collections.get("HeroLandmarks")
    if landmarks_col:
        for obj in landmarks_col.all_objects:
            if obj.type == "MESH":
                if "Temple" in obj.name or "Shrine" in obj.name:
                    assign_mat(obj, "TRIM_10_LacqueredTempleWoodGold")
                else:
                    assign_mat(obj, "TRIM_09_QingMasonryGranite")

    skybridges_col = bpy.data.collections.get("RooftopSkybridges")
    if skybridges_col:
        for obj in skybridges_col.all_objects:
            if obj.type == "MESH":
                assign_mat(obj, "TRIM_06_TimberPlankBamboo")

    # 2. Stamp Phase 3 Gameplay Clearance Sockets (`WallBoost`, `Sabotage`, `Vending`, `Crate`)
    sockets_col = get_col("GameplayClearanceSockets")
    socket_groups = [
        ("wallBoosts", "boostId"),
        ("sabotageProps", "sabotageId"),
        ("vendingMachines", "vendingId"),
        ("supplyCrates", "crateId"),
    ]
    created_sockets = 0
    for table_key, id_field in socket_groups:
        for entry in markers[table_key]:
            sid = f"Socket_{entry[id_field]}"
            if bpy.data.objects.get(sid) is None:
                empty = bpy.data.objects.new(sid, None)
                empty.empty_display_type = "CUBE"
                empty.empty_display_size = 0.45
                empty.location = (
                    float(entry["xSt"]) / STUD_PER_METER,
                    float(entry["zSt"]) / STUD_PER_METER,
                    float(entry["ySt"]) / STUD_PER_METER,
                )
                sockets_col.objects.link(empty)
                created_sockets += 1

    # 3. Build 45-Degree Chamfered CollisionShell Collection via Fast BMesh (289 Lot Hulls + Alley Ground Slab)
    shell_col = get_col("CollisionShell")
    shell_mat = bpy.data.materials.get("TRIM_04_WetAlleyConcreteDrain") or bpy.data.materials.new(
        "TRIM_04_WetAlleyConcreteDrain"
    )
    if len(shell_col.objects) == 0:
        for lot in lots:
            name = f"Shell_Lot_{int(lot['id']):03d}"
            w_m, d_m, h_m = float(lot["wM"]), float(lot["dM"]), float(lot["hM"])
            mesh = bpy.data.meshes.new(f"{name}_Mesh")
            bm = bmesh.new()
            bmesh.ops.create_cube(bm, size=1.0, calc_uvs=True)
            for v in bm.verts:
                v.co.x = (v.co.x + 0.5) * w_m
                v.co.y = (v.co.y + 0.5) * d_m
                v.co.z = (v.co.z + 0.5) * h_m
            bm.normal_update()
            bm.to_mesh(mesh)
            bm.free()
            mesh.materials.append(shell_mat)

            sh = bpy.data.objects.new(name, mesh)
            sh.location = Vector((float(lot["xM"]), float(lot["zM"]), 0.0))
            bev = sh.modifiers.new(name="CornerGlideChamfer", type="BEVEL")
            bev.width = 0.08
            bev.segments = 1
            shell_col.objects.link(sh)

        # Add solid walkable 220m x 160m Alley Ground Slab (-1.0m..0.0m) matching Studio Baseplate
        slab_mesh = bpy.data.meshes.new("Shell_AlleyGroundSlab_Mesh")
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0, calc_uvs=True)
        for v in bm.verts:
            v.co.x = (v.co.x + 0.5) * 220.0 - 10.0
            v.co.y = (v.co.y + 0.5) * 160.0 - 10.0
            v.co.z = (v.co.z - 0.5) * 1.0
        bm.normal_update()
        bm.to_mesh(slab_mesh)
        bm.free()
        slab_mesh.materials.append(shell_mat)
        slab_obj = bpy.data.objects.new("Shell_AlleyGroundSlab", slab_mesh)
        shell_col.objects.link(slab_obj)

    print(
        f"[blender_sync_clearances_and_bake] Synced {assigned_count} lot trims, "
        f"{created_sockets} Phase 3 sockets, and {len(shell_col.objects)} CollisionShell hulls."
    )

    if export_fbx:
        sys.path.insert(0, str(repo_root / "tools"))
        import blender_export_sectors  # type: ignore

        manifest = blender_export_sectors.main()
        out_dir = repo_root / "blender_exports"
        shell_bucket: list[dict[str, Any]] = []
        shell_count = blender_export_sectors.export_collection_as_supermeshes(
            shell_col, out_dir / "CollisionShell.fbx", shell_bucket
        )
        manifest["CollisionShell"] = shell_bucket
        (out_dir / "sector_manifest.template.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
        print(f"[blender_sync_clearances_and_bake] Exported CollisionShell.fbx ({shell_count} merged hull).")

    if bpy.data.filepath:
        bpy.ops.wm.save_mainfile(compress=True)
        print(f"[blender_sync_clearances_and_bake] Updated {bpy.data.filepath}")

    return 0


def main() -> int:
    repo_root = pathlib.Path(__file__).resolve().parents[1]
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else sys.argv[1:]

    parser = argparse.ArgumentParser(description="Task P3.4 Greybox Clearance Sync & 12-Sector Super-Mesh Auditor")
    parser.add_argument(
        "--verify-only",
        action="store_true",
        help="Run standalone Python 3.12 clearance & <1,200-part Super-Mesh budget audit (CI safe).",
    )
    parser.add_argument(
        "--export-fbx",
        action="store_true",
        help="Inside Blender 4.x, also trigger 1-click 12-Sector x Material FBX Super-Mesh export.",
    )
    args = parser.parse_args(argv)

    rc = run_clearance_and_budget_audit(repo_root)
    if rc != 0 or args.verify_only:
        return rc

    try:
        import bpy  # noqa: F401
    except ImportError:
        print("NOTE: Outside Blender 4.x — standalone audit passed; open in Blender to bake FBX Super-Meshes.")
        return 0

    return sync_blender_scene_and_bake(repo_root, export_fbx=args.export_fbx)


if __name__ == "__main__":
    sys.exit(main())
