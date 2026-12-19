"""
Cross-Version Blender 4.0 / 4.2 / 4.5 / 5.x Compatible Binary FBX Export Helper
Walled City Express (城寨快遞) — Roblox Adaptation

Automatically inspects `bpy.ops.export_scene.fbx.get_rna_type().properties` so our 1-click
Super-Mesh & Props exporters work identically across Blender 4.0, 4.2 LTS, 4.5 LTS, and 5.x.
"""

from __future__ import annotations

import pathlib
from typing import Any

import bpy


def ensure_fbx_addon_enabled() -> None:
    """Enables built-in io_scene_fbx when running under Blender 4.x/5.x factory headless mode."""
    try:
        import addon_utils  # type: ignore

        for mod_name in ("io_scene_fbx", "bl_ext.blender_org.io_scene_fbx"):
            try:
                addon_utils.enable(mod_name, default_set=True, persistent=False)
            except Exception:
                pass
    except Exception:
        pass
    for mod_name in ("io_scene_fbx", "bl_ext.blender_org.io_scene_fbx"):
        try:
            bpy.ops.preferences.addon_enable(module=mod_name)
        except Exception:
            pass


def _select_only(objs: list[bpy.types.Object]) -> None:
    bpy.context.view_layer.update()
    for o in bpy.context.view_layer.objects:
        try:
            o.select_set(False)
        except RuntimeError:
            pass
    for o in objs:
        try:
            o.select_set(True)
        except RuntimeError:
            pass
    if objs:
        bpy.context.view_layer.objects.active = objs[0]


def export_objects_to_fbx(
    out_fbx: pathlib.Path,
    objs: list[bpy.types.Object],
    *,
    collection_name: str | None = None,
    global_scale: float = 0.01,
    axis_forward: str = "Z",
    axis_up: str = "Y",
    path_mode: str = "COPY",
) -> None:
    """Exports the given objects to binary FBX, adapting kwargs cleanly to the installed Blender version."""
    ensure_fbx_addon_enabled()
    out_fbx.parent.mkdir(parents=True, exist_ok=True)
    _select_only(objs)

    op = bpy.ops.export_scene.fbx
    valid_props = set(op.get_rna_type().properties.keys())

    # If the built-in operator doesn't expose selection/collection props (e.g. future/minimal build),
    # fall back cleanly to hiding unselected mesh objects or matching renamed selection properties.
    kwargs: dict[str, Any] = {"filepath": str(out_fbx)}

    sel_applied = False
    for sel_key in ("use_selection", "export_selected_objects", "use_selected", "selected_only"):
        if sel_key in valid_props:
            kwargs[sel_key] = True
            sel_applied = True
            break

    if not sel_applied and collection_name and "collection" in valid_props:
        kwargs["collection"] = collection_name
        sel_applied = True

    optional_map: dict[str, Any] = {
        "global_scale": global_scale,
        "apply_unit_scale": True,
        "apply_scale_options": "FBX_SCALE_ALL",
        "axis_forward": axis_forward,
        "axis_up": axis_up,
        "object_types": {"MESH"},
        "use_mesh_modifiers": True,
        "mesh_smooth_type": "FACE",
        "path_mode": path_mode,
    }
    for k, v in optional_map.items():
        if k in valid_props:
            kwargs[k] = v

    # Fallback if a Blender build only has wm.fbx_export or lacks selection kwargs
    if not sel_applied:
        # Check if Blender 5.x moved FBX to bpy.ops.wm.fbx_export
        wm_op = getattr(bpy.ops.wm, "fbx_export", None)
        if wm_op is not None:
            wm_props = set(wm_op.get_rna_type().properties.keys())
            wm_kwargs: dict[str, Any] = {"filepath": str(out_fbx)}
            for sel_key in ("export_selected_objects", "use_selection", "use_selected"):
                if sel_key in wm_props:
                    wm_kwargs[sel_key] = True
                    sel_applied = True
                    break
            if not sel_applied and collection_name and "collection" in wm_props:
                wm_kwargs["collection"] = collection_name
                sel_applied = True
            for k, v in optional_map.items():
                if k in wm_props:
                    wm_kwargs[k] = v
            if sel_applied:
                wm_op(**wm_kwargs)
                return

        raise RuntimeError(
            f"Unsupported Blender FBX operator on Blender {bpy.app.version_string}. "
            f"export_scene.fbx props={sorted(valid_props)}"
        )

    op(**kwargs)
