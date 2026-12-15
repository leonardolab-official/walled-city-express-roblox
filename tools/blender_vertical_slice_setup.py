"""
Tasks P1.1 & P1.2 — Blender 4.x Kwong Ming St Vertical Slice & 8 Core Trim-Sheet Cycles Baker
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
  - Optional `--bake-trims` CLI flag bakes `2048x2048` Cycles maps and downsamples to `1024x1024`
    lossless `.png` (`_Color.png`, `_Roughness.png`, `_Normal.png`) for Roblox `SurfaceAppearance`.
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

EIGHT_CORE_TRIM_SPECS: list[tuple[str, tuple[float, float, float, float], float, float, float]] = [
    # (Name, BaseMineralTintRGBA, RoughMin, RoughMax, Metallic)
    ("TRIM_01_WeatheredPlasterSoot", (0.56, 0.53, 0.48, 1.0), 0.52, 0.84, 0.00),
    ("TRIM_02_MosaicTileShopfront", (0.44, 0.52, 0.50, 1.0), 0.38, 0.62, 0.00),
    ("TRIM_03_RustedIronCagesShutters", (0.30, 0.25, 0.23, 1.0), 0.46, 0.78, 0.85),
    ("TRIM_04_WetAlleyConcreteDrain", (0.34, 0.33, 0.31, 1.0), 0.38, 0.74, 0.00),
    ("TRIM_05_CorrugatedZincRooftop", (0.39, 0.38, 0.36, 1.0), 0.44, 0.76, 0.85),
    ("TRIM_06_TimberPlankBamboo", (0.46, 0.36, 0.25, 1.0), 0.58, 0.84, 0.00),
    ("TRIM_07_SplicedPipesConduits", (0.35, 0.37, 0.39, 1.0), 0.40, 0.68, 0.85),
    ("TRIM_08_CompliantHandbillCollage", (0.72, 0.67, 0.58, 1.0), 0.64, 0.84, 0.00),
]


def ensure_eight_trim_materials() -> list[bpy.types.Material]:
    ng = bpy.data.node_groups.get("NG_CityOfDarkness_PBR")
    if ng is None:
        raise RuntimeError("NG_CityOfDarkness_PBR missing — run tools/blender_build_city_layout.py first.")

    created: list[bpy.types.Material] = []
    for name, rgba, r_min, r_max, metallic in EIGHT_CORE_TRIM_SPECS:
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
        n_grp.location = (0, 0)

        n_out = nt.nodes.new("ShaderNodeOutputMaterial")
        n_out.location = (300, 0)
        nt.links.new(n_grp.outputs["BSDF"], n_out.inputs["Surface"])

        # Tag custom property for binary metalness export verification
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
        bmesh.ops.create_grid(bm, x_segments=2, y_segments=2, size=0.5)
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


def bake_trim_sheets_preview(out_dir: pathlib.Path, trims: list[bpy.types.Material]) -> None:
    """Bakes 2048px Cycles Albedo & Roughness maps per trim sheet and scales to 1024px PNG."""
    out_dir.mkdir(parents=True, exist_ok=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 32

    bpy.ops.mesh.primitive_plane_add(size=2.0, location=(0, 0, -50.0))
    bake_plane = bpy.context.active_object

    for mat in trims:
        bake_plane.data.materials.clear()
        bake_plane.data.materials.append(mat)
        nt = mat.node_tree

        for bake_type, suffix in [("DIFFUSE", "Color"), ("ROUGHNESS", "Roughness"), ("NORMAL", "Normal")]:
            img = bpy.data.images.new(f"{mat.name}_{suffix}", width=2048, height=2048, alpha=False)
            if suffix != "Color":
                img.colorspace_settings.name = "Non-Color"

            tex_node = nt.nodes.new("ShaderNodeTexImage")
            tex_node.image = img
            for n in nt.nodes:
                n.select = False
            tex_node.select = True
            nt.nodes.active = tex_node

            if bake_type == "DIFFUSE":
                scene.render.bake.use_pass_direct = False
                scene.render.bake.use_pass_indirect = False
                scene.render.bake.use_pass_color = True

            bpy.ops.object.bake(type=bake_type)
            img.scale(1024, 1024)
            img.filepath_raw = str(out_dir / f"{mat.name}_{suffix}_1024.png")
            img.file_format = "PNG"
            img.save()

            nt.nodes.remove(tex_node)
            bpy.data.images.remove(img)

    bpy.data.objects.remove(bake_plane, do_unlink=True)
    print(f"[blender_vertical_slice_setup] Baked {len(trims)} trim sheets (1024px PNG) to {out_dir}")


if __name__ == "__main__":
    repo_root = pathlib.Path(__file__).resolve().parents[1]
    trims = ensure_eight_trim_materials()
    count = setup_kwong_ming_vertical_slice()
    print(
        f"[blender_vertical_slice_setup] Created {len(trims)} core trim materials and isolated "
        f"{count} lots + 4 mirror puddles in `VerticalSlice_KwongMing`."
    )
    if "--" in sys.argv and "--bake-trims" in sys.argv[sys.argv.index("--") + 1 :]:
        bake_trim_sheets_preview(repo_root / "bakes_1024", trims)
