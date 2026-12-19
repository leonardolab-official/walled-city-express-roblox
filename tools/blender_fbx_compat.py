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


def _safe_rna_props(op: Any) -> set[str] | None:
    if op is None:
        return None
    try:
        return set(op.get_rna_type().properties.keys())
    except Exception:
        return None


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

    candidates = [
        ("export_scene.fbx", getattr(bpy.ops.export_scene, "fbx", None)),
        ("wm.fbx_export", getattr(bpy.ops.wm, "fbx_export", None)),
    ]

    diag: list[str] = []
    for label, op in candidates:
        valid_props = _safe_rna_props(op)
        if valid_props is None:
            diag.append(f"{label}=unregistered")
            continue
        diag.append(f"{label}={sorted(valid_props)}")

        kwargs: dict[str, Any] = {"filepath": str(out_fbx)}
        sel_applied = False
        for sel_key in (
            "use_selection",
            "export_selected_objects",
            "export_selected",
            "use_selected",
            "use_selected_objects",
            "selected_only",
        ):
            if sel_key in valid_props:
                kwargs[sel_key] = True
                sel_applied = True
                break

        if not sel_applied and collection_name and "collection" in valid_props:
            kwargs["collection"] = collection_name
            sel_applied = True

        for k, v in optional_map.items():
            if k in valid_props:
                kwargs[k] = v

        if sel_applied:
            op(**kwargs)
            return

        if "use_visible" in valid_props:
            target_set = set(objs)
            saved_hide = {o: o.hide_viewport for o in bpy.data.objects}
            try:
                for o in bpy.data.objects:
                    o.hide_viewport = o not in target_set
                bpy.context.view_layer.update()
                kwargs["use_visible"] = True
                op(**kwargs)
                return
            finally:
                for o, was_hidden in saved_hide.items():
                    o.hide_viewport = was_hidden
                bpy.context.view_layer.update()

        # Minimal Blender 5.x operator fallback (no use_selection / use_visible): export via isolated scene
        if "filepath" in valid_props:
            orig_scene = bpy.context.window.scene if bpy.context.window else bpy.context.scene
            tmp_scene = bpy.data.scenes.new("__KWC_TMP_FBX_SCENE")
            for o in objs:
                tmp_scene.collection.objects.link(o)
            try:
                with bpy.context.temp_override(scene=tmp_scene):
                    op(**kwargs)
                return
            finally:
                for o in list(tmp_scene.collection.objects):
                    tmp_scene.collection.objects.unlink(o)
                if bpy.context.window and orig_scene:
                    bpy.context.window.scene = orig_scene
                bpy.data.scenes.remove(tmp_scene)

    raise RuntimeError(f"Unsupported Blender FBX operator on Blender {bpy.app.version_string}: {' ; '.join(diag)}")
