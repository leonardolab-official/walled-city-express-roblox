"""
Tasks P1.1 & P1.2 — Blender 4.x Kwong Ming St Vertical Slice & Trim-Sheet Cycles Baker
Walled City Express (城寨快遞) — Roblox Adaptation

HOW TO RUN IN BLENDER 4.x:
  1. Run `tools/blender_build_city_layout.py` first (or open `WalledCity_Blockout.blend`).
  2. Run `tools/blender_vertical_slice_setup.py` in Blender's Scripting tab (or via CLI with `-- --bake-trims`).

Automates Phase 1A Look-Dev:
  - Builds the 8 Core `NG_CityOfDarkness_PBR` Trim-Sheet Materials (`TRIM_01`..`TRIM_08`) calibrated
    to 70% Gritty Kowloon PBR / 30% Andy Seto "City of Darkness" Painterly Manhua (humid 0.38-0.84
    roughness, 0.00/0.85 binary metalness discipline, zero Ben-Day halftones).
  - Isolates the **Kwong Ming St x Tung Tau Tsuen Rd + Bridged Rooftop** Vertical Slice
    (`125m <= X <= 154m`, `0m <= Y <= 68m`) for focused modeling and 60 FPS mobile export testing.
  - Places `+0.014 m` (`+0.05 stud`) `MAT_SootMirrorPuddle_003` (`Roughness = 0.03`) puddle planes.
  - Optional `--bake-trims` CLI flag bakes Cycles `1024x1024` lossless `.png` maps
    (`_Color_1024.png`, `_Roughness_1024.png`, `_Normal_1024.png`) for Roblox `SurfaceAppearance`.
"""

from __future__ import annotations

import pathlib
import sys

try:
    import bpy
    import bmesh
    from mathutils import Vector
except ImportError:
    print("NOTE: Run this script inside Blender 4.x (`import bpy`).")
    sys.exit(0)

EIGHT_CORE_TRIM_SPECS: list[tuple[str, tuple[float, float, float, float], float, float, float, float, float]] = [
    # (Name, BaseMineralTintRGBA, RoughMin, RoughMax, Metallic, GridScale, BumpStrength)
    ("TRIM_01_WeatheredPlasterSoot", (0.56, 0.53, 0.48, 1.0), 0.52, 0.84, 0.00, 3.5, 0.72),
    ("TRIM_02_MosaicTileShopfront", (0.44, 0.52, 0.50, 1.0), 0.38, 0.62, 0.00, 24.0, 0.85),
    ("TRIM_03_RustedIronCagesShutters", (0.36, 0.30, 0.27, 1.0), 0.46, 0.78, 0.85, 14.0, 0.92),
    ("TRIM_04_WetAlleyConcreteDrain", (0.34, 0.33, 0.31, 1.0), 0.38, 0.74, 0.00, 4.5, 0.78),
    ("TRIM_05_CorrugatedZincRooftop", (0.45, 0.44, 0.42, 1.0), 0.44, 0.76, 0.85, 18.0, 0.88),
    ("TRIM_06_TimberPlankBamboo", (0.46, 0.36, 0.25, 1.0), 0.58, 0.84, 0.00, 10.0, 0.76),
    ("TRIM_07_SplicedPipesConduits", (0.42, 0.44, 0.46, 1.0), 0.40, 0.68, 0.85, 12.0, 0.82),
    ("TRIM_08_CompliantHandbillCollage", (0.72, 0.67, 0.58, 1.0), 0.64, 0.84, 0.00, 7.0, 0.55),
]


def ensure_eight_trim_materials() -> list[bpy.types.Material]:
    ng = bpy.data.node_groups.get("NG_CityOfDarkness_PBR")
    if ng is None:
        raise RuntimeError("NG_CityOfDarkness_PBR missing — run tools/blender_build_city_layout.py first.")

    created: list[bpy.types.Material] = []
    for name, rgba, r_min, r_max, metallic, grid_scale, bump_str in EIGHT_CORE_TRIM_SPECS:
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
        n_grp.location = (0, 0)

        n_out = nt.nodes.new("ShaderNodeOutputMaterial")
        n_out.location = (300, 0)
        nt.links.new(n_grp.outputs["BSDF"], n_out.inputs["Surface"])

        mat["kwc_metallic"] = metallic
        created.append(mat)

    return created


def setup_kwong_ming_vertical_slice() -> int:
    """Tags & groups lots inside the Kwong Ming St x Tung Tau Tsuen Rd slice (125..154m, 0..68m)."""
    vs_col = bpy.data.collections.get("VerticalSlice_KwongMing")
    if vs_col is None:
        vs_col = bpy.data.collections.new("VerticalSlice_KwongMing")
        bpy.context.scene.collection.children.link(vs_col)

    sectors_col = bpy.data.collections.get("CitySectors")
    slice_count = 0
    if sectors_col:
        for obj in sectors_col.all_objects:
            if obj.type == "MESH":
                lx, ly = obj.location.x, obj.location.y
                if 125.0 <= lx <= 154.0 and 0.0 <= ly <= 68.0:
                    if obj.name not in vs_col.objects:
                        vs_col.objects.link(obj)
                    slice_count += 1

    # Add +0.014m (+0.05 stud) Soot-Feathered Mirror Puddle Overlays along Kwong Ming St
    pmat = bpy.data.materials.get("MAT_SootMirrorPuddle_003")
    puddle_spots = [
        ("VS_Puddle_KwongMing_North", 138.75, 8.5, 3.4, 5.0),
        ("VS_Puddle_KwongMing_Entry", 138.75, 28.0, 3.1, 5.4),
        ("VS_Puddle_KwongMing_Mid", 138.75, 39.5, 2.8, 6.2),
        ("VS_Puddle_KwongMing_South", 138.75, 52.0, 3.2, 5.8),
    ]
    for pname, px, py, pw, pd in puddle_spots:
        if pname in bpy.data.objects:
            continue
        mesh = bpy.data.meshes.new(f"{pname}_Mesh")
        bm = bmesh.new()
        bmesh.ops.create_grid(bm, x_segments=2, y_segments=2, size=0.5, calc_uvs=True)
        for v in bm.verts:
            v.co.x *= pw
            v.co.y *= pd
        bm.to_mesh(mesh)
        bm.free()
        if pmat:
            mesh.materials.append(pmat)
        pobj = bpy.data.objects.new(pname, mesh)
        pobj.location = Vector((px, py, 0.014))  # +0.05 stud anti-Z-fight offset
        vs_col.objects.link(pobj)

    return slice_count


def _create_isolated_uv_bake_plane() -> bpy.types.Object:
    """Creates an isolated [0..1]^2 UV-unwrapped plane at Z=-50m via standard primitive_plane_add."""
    bpy.ops.mesh.primitive_plane_add(size=2.0, enter_editmode=False, calc_uvs=True, location=(0.0, 0.0, -50.0))
    plane = bpy.context.active_object
    plane.name = "__KWC_BakePlane"
    mesh = plane.data
    if mesh.uv_layers:
        mesh.uv_layers.active_index = 0
        mesh.uv_layers[0].active = True
        mesh.uv_layers[0].active_render = True
    mesh.update()
    return plane


def bake_trim_sheets_preview(
    out_dir: pathlib.Path,
    trims: list[bpy.types.Material],
    bake_res: int = 1024,
    samples: int = 2,
) -> int:
    """Bakes Cycles Color, Roughness & Normal 1024x1024 PNG maps per trim sheet for Roblox SurfaceAppearance."""
    out_dir.mkdir(parents=True, exist_ok=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = False
    scene.render.bake.margin = 4
    scene.render.bake.use_clear = True
    scene.render.bake.use_selected_to_active = False
    if hasattr(scene.render.bake, "target"):
        scene.render.bake.target = "IMAGE_TEXTURES"
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.compression = 90

    bake_plane = _create_isolated_uv_bake_plane()
    bpy.context.view_layer.update()
    for _o in bpy.context.view_layer.objects:
        try:
            _o.select_set(False)
        except RuntimeError:
            pass
    bake_plane.select_set(True)
    bpy.context.view_layer.objects.active = bake_plane

    baked_files = 0
    for mat_idx, mat in enumerate(trims):
        bake_plane.data.materials.clear()
        bake_plane.data.materials.append(mat)
        bake_plane.data.update()
        nt = mat.node_tree
        grp_node = next((n for n in nt.nodes if n.type == "GROUP"), None)
        out_node = next((n for n in nt.nodes if n.type == "OUTPUT_MATERIAL"), None)
        if grp_node is None or out_node is None:
            raise RuntimeError(f"Trim material {mat.name} missing ShaderNodeGroup or OutputMaterial!")

        emit_node = nt.nodes.new("ShaderNodeEmission")
        emit_node.inputs["Strength"].default_value = 1.0
        emit_node.location = (180, -240)

        bake_passes = [
            ("Color", "EMIT", "Albedo"),
            ("Roughness", "EMIT", "Roughness"),
            ("Normal", "NORMAL", "BSDF"),
        ]

        for suffix, bake_type, grp_out_name in bake_passes:
            for lnk in list(out_node.inputs["Surface"].links):
                nt.links.remove(lnk)

            if bake_type == "EMIT" and grp_out_name in grp_node.outputs:
                nt.links.new(grp_node.outputs[grp_out_name], emit_node.inputs["Color"])
                nt.links.new(emit_node.outputs["Emission"], out_node.inputs["Surface"])
            else:
                nt.links.new(grp_node.outputs["BSDF"], out_node.inputs["Surface"])

            img = bpy.data.images.new(f"{mat.name}_{suffix}", width=bake_res, height=bake_res, alpha=False)
            if suffix != "Color":
                img.colorspace_settings.name = "Non-Color"

            tex_node = nt.nodes.new("ShaderNodeTexImage")
            tex_node.image = img
            for n in nt.nodes:
                n.select = False
            tex_node.select = True
            nt.nodes.active = tex_node

            scene.cycles.bake_type = bake_type
            bpy.context.view_layer.update()
            ret = bpy.ops.object.bake(type=bake_type)

            # Fail-fast sanity check on very first map so misconfigured Cycles/UV states abort immediately
            if mat_idx == 0 and suffix == "Color":
                sample_px = [img.pixels[i] for i in range(0, min(len(img.pixels), 65536), 64)]
                pmin, pmax = min(sample_px), max(sample_px)
                if pmax - pmin < 1e-4:
                    uvs_dbg = [tuple(round(c, 2) for c in d.uv) for d in bake_plane.data.uv_layers[0].data]
                    sel_dbg = [o.name for o in bpy.context.selected_objects]
                    grp_outs = [o.name for o in grp_node.outputs]
                    raise RuntimeError(
                        f"First bake {mat.name}_{suffix} produced flat pixels [{pmin:.4f}..{pmax:.4f}]! "
                        f"ret={ret} active={bpy.context.active_object.name if bpy.context.active_object else None} "
                        f"sel={sel_dbg} uvs={uvs_dbg} grp_outs={grp_outs} "
                        f"engine={scene.render.engine} hide_render={bake_plane.hide_render}"
                    )

            if bake_res != 1024:
                img.scale(1024, 1024)
            img.filepath_raw = str(out_dir / f"{mat.name}_{suffix}_1024.png")
            img.file_format = "PNG"
            img.save()
            baked_files += 1

            nt.nodes.remove(tex_node)
            bpy.data.images.remove(img)

        # Restore original Principled BSDF link for Blender viewport & .blend inspection
        for lnk in list(out_node.inputs["Surface"].links):
            nt.links.remove(lnk)
        nt.links.new(grp_node.outputs["BSDF"], out_node.inputs["Surface"])
        nt.nodes.remove(emit_node)

    plane_mesh = bake_plane.data
    bpy.data.objects.remove(bake_plane, do_unlink=True)
    if plane_mesh and plane_mesh.users == 0:
        bpy.data.meshes.remove(plane_mesh)

    print(f"[blender_vertical_slice_setup] Baked {len(trims)} trim sheets ({baked_files} 1024px PNGs) to {out_dir}")
    return baked_files


if __name__ == "__main__":
    repo_root = pathlib.Path(__file__).resolve().parents[1]
    trims = ensure_eight_trim_materials()
    count = setup_kwong_ming_vertical_slice()
    print(
        f"[blender_vertical_slice_setup] Created {len(trims)} core trim materials and isolated "
        f"{count} lots + 4 mirror puddles in `VerticalSlice_KwongMing`."
    )
    extra = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    if "--bake-trims" in extra:
        bake_trim_sheets_preview(repo_root / "bakes_1024", trims)
    if bpy.data.filepath:
        bpy.ops.wm.save_mainfile(compress=True)
        print(f"[blender_vertical_slice_setup] Updated {bpy.data.filepath}")
