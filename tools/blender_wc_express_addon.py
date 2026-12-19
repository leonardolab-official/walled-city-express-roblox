"""
Walled City Express (城寨快遞) — Blender 4.x 1-Click Sidebar N-Panel Add-on

HOW TO INSTALL IN LOCAL BLENDER 4.x:
  1. Open Blender 4.x -> Edit -> Preferences -> Add-ons -> Install... (or Install from Disk...)
  2. Select `tools/blender_wc_express_addon.py` and enable "Walled City Express: Roblox Pipeline".
  3. Press `N` in the 3D Viewport -> Open the `Walled City 87` tab -> Set Repo Root (auto-detected if
     `places/WalledCity_Blockout.blend` is open) -> Click any individual stage or "Run Full 4-Stage Build".
"""

from __future__ import annotations

import pathlib
import sys

bl_info = {
    "name": "Walled City Express: Roblox 12-Sector Pipeline",
    "author": "Walled City Express Team",
    "version": (1, 0, 0),
    "blender": (4, 0, 0),
    "location": "View3D > Sidebar (N) > Walled City 87",
    "description": "1-Click Generator for 289-Lot Layout, 14 Trim Sheets, Kits/Parcels & 12-Sector Roblox FBXs",
    "category": "Import-Export",
}

try:
    import bpy
    from bpy.props import StringProperty
    from bpy.types import Operator, Panel
except ImportError:
    sys.exit(0)


def _resolve_repo_root(context: bpy.types.Context) -> pathlib.Path:
    custom = getattr(context.scene, "kwc_repo_root", "").strip()
    if custom:
        p = pathlib.Path(custom).expanduser().resolve()
        if (p / "tools" / "blender_generate_all.py").exists():
            return p
    if bpy.data.filepath:
        blend_dir = pathlib.Path(bpy.data.filepath).resolve().parent
        for candidate in (blend_dir, blend_dir.parent):
            if (candidate / "tools" / "blender_generate_all.py").exists():
                return candidate
    here = pathlib.Path(__file__).resolve().parent.parent
    if (here / "tools" / "blender_generate_all.py").exists():
        return here
    raise FileNotFoundError("Could not locate Walled City Express repo root; set 'Repo Root' in the N-Panel.")


def _load_tools(repo_root: pathlib.Path) -> None:
    tdir = str(repo_root / "tools")
    if tdir not in sys.path:
        sys.path.insert(0, tdir)


class KWC_OT_BuildLayout(Operator):
    bl_idname = "kwc.build_city_layout"
    bl_label = "1. Generate 289-Lot Layout & Shaders"
    bl_description = "Builds 289 lots across Sector_01..12, 7 Landmarks, 42 Skybridges & NG_CityOfDarkness_PBR"

    def execute(self, context: bpy.types.Context) -> set[str]:
        root = _resolve_repo_root(context)
        _load_tools(root)
        import blender_build_city_layout  # type: ignore

        blender_build_city_layout.build_scene(root)
        self.report({"INFO"}, "Built 289-Lot Walled City layout, 42 skybridges & NG_CityOfDarkness_PBR.")
        return {"FINISHED"}


class KWC_OT_BakeAllTrims(Operator):
    bl_idname = "kwc.bake_all_trims"
    bl_label = "2. Bake All 14 Trim Sheets (42 PNGs)"
    bl_description = "Cycles-bakes Color, Roughness & Normal 1024x1024 PNGs for TRIM_01..TRIM_14 into bakes_1024/"

    def execute(self, context: bpy.types.Context) -> set[str]:
        root = _resolve_repo_root(context)
        _load_tools(root)
        import blender_modular_kits_and_props  # type: ignore
        import blender_vertical_slice_setup  # type: ignore

        t1 = blender_vertical_slice_setup.ensure_eight_trim_materials()
        blender_vertical_slice_setup.setup_kwong_ming_vertical_slice()
        t2_dict, _ = blender_modular_kits_and_props.ensure_remaining_trims_and_rim_mat()
        count = blender_vertical_slice_setup.bake_trim_sheets_preview(
            root / "bakes_1024", list(t1) + list(t2_dict.values()), bake_res=1024, samples=8
        )
        self.report({"INFO"}, f"Baked {count} 1024x1024 trim PNGs to bakes_1024/.")
        return {"FINISHED"}


class KWC_OT_BuildAndExportKits(Operator):
    bl_idname = "kwc.export_kits_and_parcels"
    bl_label = "3. Build & Export Kits, Fleet & 22 Parcels FBX"
    bl_description = "Builds ModularKits_Library, KCB Fleet/747 & 22 Micro-Rimmed Parcels and exports FBXs"

    def execute(self, context: bpy.types.Context) -> set[str]:
        root = _resolve_repo_root(context)
        _load_tools(root)
        import blender_modular_kits_and_props  # type: ignore

        trims, rim = blender_modular_kits_and_props.ensure_remaining_trims_and_rim_mat()
        blender_modular_kits_and_props.build_modular_kits_and_fleet(root, trims, rim)
        exp = blender_modular_kits_and_props.export_props_fbx(root / "blender_exports" / "props")
        self.report({"INFO"}, f"Exported {exp} kit, fleet & parcel meshes to blender_exports/props/.")
        return {"FINISHED"}


class KWC_OT_Export12Sectors(Operator):
    bl_idname = "kwc.export_12_sectors"
    bl_label = "4. Sync Clearances & Export 12-Sector FBX"
    bl_description = "Assigns TRIM_01..14, builds CollisionShell & exports Sector_01..12 + Landmarks + Skybridges FBXs"

    def execute(self, context: bpy.types.Context) -> set[str]:
        root = _resolve_repo_root(context)
        _load_tools(root)
        import blender_sync_clearances_and_bake  # type: ignore

        blender_sync_clearances_and_bake.sync_blender_scene_and_bake(root, export_fbx=True)
        self.report({"INFO"}, "Exported 12-Sector Super-Mesh FBXs + CollisionShell.fbx to blender_exports/.")
        return {"FINISHED"}


class KWC_OT_RunFullBuild(Operator):
    bl_idname = "kwc.run_full_build"
    bl_label = "Run Full 4-Stage Build (.blend + 42 PNG + 18 FBX)"
    bl_description = "Executes Layout, 14 Trim Bakes, 40 Kits/Parcels FBX & 12-Sector Super-Mesh FBX end-to-end"

    def execute(self, context: bpy.types.Context) -> set[str]:
        root = _resolve_repo_root(context)
        _load_tools(root)
        import blender_generate_all  # type: ignore

        blender_generate_all.run_full_pipeline(root, bake_samples=6)
        self.report({"INFO"}, "Completed all 4 stages -> places/WalledCity_Blockout.blend, bakes_1024/, blender_exports/.")
        return {"FINISHED"}


class KWC_PT_SidebarPanel(Panel):
    bl_label = "Walled City Express (1987)"
    bl_idname = "KWC_PT_sidebar_panel"
    bl_space_type = "VIEW_3D"
    bl_region_type = "UI"
    bl_category = "Walled City 87"

    def draw(self, context: bpy.types.Context) -> None:
        layout = self.layout
        layout.prop(context.scene, "kwc_repo_root", text="Repo")
        layout.separator()
        col = layout.column(align=True)
        col.operator("kwc.build_city_layout", icon="MOD_BUILD")
        col.operator("kwc.bake_all_trims", icon="RENDER_STILL")
        col.operator("kwc.export_kits_and_parcels", icon="PACKAGE")
        col.operator("kwc.export_12_sectors", icon="EXPORT")
        layout.separator()
        box = layout.box()
        box.operator("kwc.run_full_build", icon="PLAY")


CLASSES = (
    KWC_OT_BuildLayout,
    KWC_OT_BakeAllTrims,
    KWC_OT_BuildAndExportKits,
    KWC_OT_Export12Sectors,
    KWC_OT_RunFullBuild,
    KWC_PT_SidebarPanel,
)


def register() -> None:
    bpy.types.Scene.kwc_repo_root = StringProperty(
        name="Repo Root",
        description="Path to walled-city-express-roblox repository",
        subtype="DIR_PATH",
        default="",
    )
    for cls in CLASSES:
        bpy.utils.register_class(cls)


def unregister() -> None:
    for cls in reversed(CLASSES):
        bpy.utils.unregister_class(cls)
    del bpy.types.Scene.kwc_repo_root


if __name__ == "__main__":
    register()
