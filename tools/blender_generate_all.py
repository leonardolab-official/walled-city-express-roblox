"""
1-Command Master Blender 4.x Asset Generator — Layout, 14 Trim Sheets, Kits/Parcels & 12-Sector FBX
Walled City Express (城寨快遞) — Roblox Adaptation

USAGE:
  Headless CLI (1 Command):
    blender --background --python-exit-code 1 --python tools/blender_generate_all.py

  Blender 4.x GUI:
    Open Blender 4.x -> Scripting tab -> Open `tools/blender_generate_all.py` -> Run Script.

Generates all 4 production deliverables in one deterministic pass:
  1. `places/WalledCity_Blockout.blend` — Compressed Blender 4.x master scene (289 lots across
     `Sector_01..12`, 7 Hero Landmarks, 42 Rooftop Skybridges, `CollisionShell`, `ModularKits_Library`,
     `Landmarks_And_KCB_Fleet`, `DeliveryParcels_22`, and all 14 `NG_CityOfDarkness_PBR` materials).
  2. `bakes_1024/TRIM_01..14_{Color,Roughness,Normal}_1024.png` — All 42 Cycles-baked 1024x1024
     lossless PNG textures ready for Roblox `SurfaceAppearance`.
  3. `blender_exports/props/{ModularKits_Library,Landmarks_And_KCB_Fleet,DeliveryParcels_22}.fbx` —
     40 modular tenement/sabotage kits, KCB vehicles/Kai Tak 747, and -0.018-stud micro-rimmed parcels.
  4. `blender_exports/{Sector_01..12,HeroLandmarks,RooftopSkybridges,CollisionShell}.fbx` +
     `blender_exports/sector_manifest.template.json` — 15 merged Super-Mesh FBXs in exact Roblox
     Y-up world studs (`1 m = 3.5 studs`, `0..700` East, `0..154` Up, `0..490` South).
"""

from __future__ import annotations

import pathlib
import sys
import time
import traceback

try:
    import bpy
except ImportError:
    print(
        "ERROR: Run this script inside Blender 4.x "
        "(`blender --background --python-exit-code 1 --python tools/blender_generate_all.py`)."
    )
    sys.exit(1)


def run_full_pipeline(repo_root: pathlib.Path, bake_samples: int = 2) -> None:
    t0 = time.time()
    tools_dir = repo_root / "tools"
    if str(tools_dir) not in sys.path:
        sys.path.insert(0, str(tools_dir))

    # Ensure official FBX exporter add-on is enabled even under factory headless startup
    try:
        bpy.ops.preferences.addon_enable(module="io_scene_fbx")
    except Exception:
        pass

    import blender_build_city_layout  # type: ignore
    import blender_modular_kits_and_props  # type: ignore
    import blender_sync_clearances_and_bake  # type: ignore
    import blender_vertical_slice_setup  # type: ignore

    print("=== [Stage 1/4] Building 289-Lot 12-Sector Layout, 7 Landmarks, 42 Skybridges & NG_CityOfDarkness_PBR ===")
    blender_build_city_layout.build_scene(repo_root)

    print("=== [Stage 2/4] Building TRIM_01..08, Kwong Ming Vertical Slice & TRIM_09..14 + 40 Kits/Fleet/Parcels ===")
    trims_1_8 = blender_vertical_slice_setup.ensure_eight_trim_materials()
    vs_count = blender_vertical_slice_setup.setup_kwong_ming_vertical_slice()
    trims_9_14_dict, rim_mat = blender_modular_kits_and_props.ensure_remaining_trims_and_rim_mat()
    n_kits, n_fleet, n_parcels = blender_modular_kits_and_props.build_modular_kits_and_fleet(
        repo_root, trims_9_14_dict, rim_mat
    )
    all_14_trims = list(trims_1_8) + list(trims_9_14_dict.values())
    print(
        f"    VerticalSlice={vs_count} lots | Trims={len(all_14_trims)} | "
        f"Kits={n_kits}, Fleet={n_fleet}, Parcels={n_parcels}"
    )

    print("=== [Stage 3/4] Syncing Clearances, Building CollisionShell, Saving .blend & Exporting 18 FBXs ===")
    blend_path = repo_root / "places" / "WalledCity_Blockout.blend"
    blend_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(blend_path), compress=True)

    props_dir = repo_root / "blender_exports" / "props"
    exported_props = blender_modular_kits_and_props.export_props_fbx(props_dir)

    rc = blender_sync_clearances_and_bake.run_clearance_and_budget_audit(repo_root)
    if rc != 0:
        raise RuntimeError(f"Clearance and budget audit failed with exit code {rc}")
    rc = blender_sync_clearances_and_bake.sync_blender_scene_and_bake(repo_root, export_fbx=True)
    if rc != 0:
        raise RuntimeError(f"Scene sync and 12-Sector FBX export failed with exit code {rc}")

    print("=== [Stage 4/4] Cycles Baking All 14 Trim Sheets (42 x 1024x1024 PNGs) ===")
    bakes_dir = repo_root / "bakes_1024"
    baked_pngs = blender_vertical_slice_setup.bake_trim_sheets_preview(
        bakes_dir, all_14_trims, bake_res=1024, samples=bake_samples
    )

    # Final Verification of All 62 Generated Deliverables
    png_files = sorted(bakes_dir.glob("TRIM_*_1024.png"))
    prop_fbxs = sorted(props_dir.glob("*.fbx"))
    world_fbxs = sorted((repo_root / "blender_exports").glob("*.fbx"))
    manifest_p = repo_root / "blender_exports" / "sector_manifest.template.json"

    assert blend_path.exists() and blend_path.stat().st_size > 50_000, f"Invalid .blend file: {blend_path}"
    assert len(png_files) == 42, f"Expected 42 baked 1024px trim PNGs, found {len(png_files)}"
    assert len(prop_fbxs) == 3, f"Expected 3 prop pack FBXs, found {len(prop_fbxs)}"
    assert len(world_fbxs) == 15, f"Expected 15 world Super-Mesh FBXs, found {len(world_fbxs)}"
    assert manifest_p.exists(), f"Missing manifest {manifest_p}"

    elapsed = time.time() - t0
    print(
        f"\n[blender_generate_all] ALL 4 DELIVERABLES GENERATED SUCCESSFULLY in {elapsed:.1f}s!\n"
        f"  1. Master Blender Scene : {blend_path} ({blend_path.stat().st_size / 1024:.0f} KB)\n"
        f"  2. 14 Baked Trim Sheets : {len(png_files)} x 1024x1024 PNGs ({baked_pngs} maps in {bakes_dir})\n"
        f"  3. Kits, Fleet & Parcels: {len(prop_fbxs)} FBX packs ({exported_props} meshes in {props_dir})\n"
        f"  4. 12-Sector World FBXs : {len(world_fbxs)} Super-Mesh FBXs + {manifest_p.name}"
    )


if __name__ == "__main__":
    repo_root = pathlib.Path(__file__).resolve().parents[1]
    try:
        run_full_pipeline(repo_root)
    except Exception as exc:
        tb_lines = [line.strip() for line in traceback.format_exc().strip().splitlines() if line.strip()]
        flat_exc = " | ".join(line.strip() for line in str(exc).splitlines() if line.strip())
        summary = " | ".join(tb_lines[-10:])
        print(traceback.format_exc(), file=sys.stderr)
        print(f"::error::blender_generate_all failed: {type(exc).__name__}: {flat_exc} || TB: {summary}")
        sys.exit(1)
