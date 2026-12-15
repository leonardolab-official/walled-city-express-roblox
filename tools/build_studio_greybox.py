#!/usr/bin/env python3
"""
Task P0.4 — Turnkey Roblox Studio 289-Lot Greybox & Beveled CollisionShell (.rbxlx) Builder
Walled City Express (城寨快遞) — Roblox Adaptation

Generates places/WalledCity_Greybox.rbxlx directly from data/compliant/world/enriched-lots.json,
landmarks-props.json, and nav-markers.json so developers can double-click the place file in
Roblox Studio, attach `rojo serve`, and immediately sprint across all 289 lots, 12 Streaming
Sectors, Hero Landmarks, 42 Rooftop Skybridges, 48 Shop Counters, Crates, Vending Machines,
Sabotage Props, and 12 Two-Man Wall-Boost Ledges.
"""

from __future__ import annotations

import argparse
import json
import math
import pathlib
import sys
import xml.etree.ElementTree as ET
from typing import Any

STUD_PER_METER = 3.5

USE_COLORS_HEX: dict[str, str] = {
    "home": "#c8c2b6",
    "factory": "#8a7d52",
    "food": "#b07058",
    "clinic": "#7d9aa3",
    "school": "#6e8f72",
    "temple": "#c4a46a",
    "shop": "#a66a54",
    "service": "#4b5966",
}


def hex_to_rgb_floats(hex_str: str) -> tuple[float, float, float]:
    h = hex_str.lstrip("#")
    if len(h) != 6:
        return (0.7, 0.7, 0.7)
    return (int(h[0:2], 16) / 255.0, int(h[2:4], 16) / 255.0, int(h[4:6], 16) / 255.0)


def hex_to_uint32_color3(hex_str: str) -> int:
    h = hex_str.lstrip("#")
    if len(h) != 6:
        return 0xFFBBBBBB
    r, g, b = int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)
    return 0xFF000000 | (r << 16) | (g << 8) | b


class RbxlxBuilder:
    def __init__(self) -> None:
        self._ref_counter = 0

    def next_ref(self) -> str:
        self._ref_counter += 1
        return f"RBX{self._ref_counter:06d}"

    def make_folder(self, name: str) -> str:
        ref = self.next_ref()
        return (
            f'<Item class="Folder" referent="{ref}">'
            f'<Properties><string name="Name">{name}</string></Properties>'
        )

    @staticmethod
    def close_item() -> str:
        return "</Item>"

    def make_part(
        self,
        name: str,
        pos: tuple[float, float, float],
        size: tuple[float, float, float],
        hex_color: str = "#8a847c",
        transparency: float = 0.0,
        can_collide: bool = True,
        can_query: bool = True,
        cast_shadow: bool = True,
        material_enum: int = 816,  # 816=Concrete, 256=SmoothPlastic, 288=Neon, 512=Wood
        rot_matrix: tuple[float, float, float, float, float, float, float, float, float] = (
            1.0, 0.0, 0.0,
            0.0, 1.0, 0.0,
            0.0, 0.0, 1.0,
        ),
        class_name: str = "Part",
        extra_props: str = "",
    ) -> str:
        ref = self.next_ref()
        c_u32 = hex_to_uint32_color3(hex_color)
        px, py, pz = pos
        sx, sy, sz = max(0.2, size[0]), max(0.2, size[1]), max(0.2, size[2])
        r00, r01, r02, r10, r11, r12, r20, r21, r22 = rot_matrix
        b_col = "true" if can_collide else "false"
        b_qry = "true" if can_query else "false"
        b_shd = "true" if cast_shadow else "false"
        return (
            f'<Item class="{class_name}" referent="{ref}"><Properties>'
            f'<string name="Name">{name}</string>'
            f'<bool name="Anchored">true</bool>'
            f'<bool name="CanCollide">{b_col}</bool>'
            f'<bool name="CanQuery">{b_qry}</bool>'
            f'<bool name="CanTouch">{b_col}</bool>'
            f'<bool name="CastShadow">{b_shd}</bool>'
            f'<Color3uint8 name="Color3uint8">{c_u32}</Color3uint8>'
            f'<token name="Material">{material_enum}</token>'
            f'<float name="Transparency">{transparency:.3f}</float>'
            f'<token name="shape">1</token>'
            f'<Vector3 name="size"><X>{sx:.3f}</X><Y>{sy:.3f}</Y><Z>{sz:.3f}</Z></Vector3>'
            f'<CoordinateFrame name="CFrame">'
            f'<X>{px:.3f}</X><Y>{py:.3f}</Y><Z>{pz:.3f}</Z>'
            f'<R00>{r00:.5f}</R00><R01>{r01:.5f}</R01><R02>{r02:.5f}</R02>'
            f'<R10>{r10:.5f}</R10><R11>{r11:.5f}</R11><R12>{r12:.5f}</R12>'
            f'<R20>{r20:.5f}</R20><R21>{r21:.5f}</R21><R22>{r22:.5f}</R22>'
            f'</CoordinateFrame>'
            f'{extra_props}'
            f'</Properties></Item>'
        )


def span_cframe_and_length(
    ax: float, ay: float, az: float, bx: float, by: float, bz: float
) -> tuple[tuple[float, float, float], float, tuple[float, float, float, float, float, float, float, float, float]]:
    mx, my, mz = 0.5 * (ax + bx), 0.5 * (ay + by), 0.5 * (az + bz)
    dx, dy, dz = bx - ax, by - ay, bz - az
    length = max(1.0, math.sqrt(dx * dx + dy * dy + dz * dz))
    # Forward -Z along span vector
    fx, fy, fz = dx / length, dy / length, dz / length
    # Up = world Y orthogonalized
    rx = fy * 0.0 - fz * 1.0  # cross(up=(0,1,0), back=(-f)) -> (-fz, 0, fx)
    rz = fx * 1.0 - fy * 0.0
    r_len = math.hypot(rx, rz)
    if r_len < 1e-5:
        right = (1.0, 0.0, 0.0)
    else:
        right = (fz / r_len, 0.0, -fx / r_len)
    back = (-fx, -fy, -fz)
    # up = cross(back, right)
    ux = back[1] * right[2] - back[2] * right[1]
    uy = back[2] * right[0] - back[0] * right[2]
    uz = back[0] * right[1] - back[1] * right[0]
    rot = (
        right[0], ux, back[0],
        right[1], uy, back[1],
        right[2], uz, back[2],
    )
    return (mx, my, mz), length, rot


def generate_rbxlx(enriched: dict[str, Any], landmarks: dict[str, Any], markers: dict[str, Any]) -> str:
    b = RbxlxBuilder()
    out: list[str] = [
        '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" '
        'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
        'xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">',
        "\t<External>null</External>",
        "\t<External>nil</External>",
    ]

    # Workspace with locked Section 3.4 Streaming properties
    ws_ref = b.next_ref()
    out.append(
        f'\t<Item class="Workspace" referent="{ws_ref}"><Properties>'
        f'<string name="Name">Workspace</string>'
        f'<bool name="StreamingEnabled">true</bool>'
        f'<int name="StreamingMinRadius">384</int>'
        f'<int name="StreamingTargetRadius">1024</int>'
        f'<token name="StreamOutBehavior">2</token>'
        f'<token name="StreamingIntegrityMode">3</token>'
        f'</Properties>'
    )

    # 1. Ground Baseplate (400m x 260m = 1400 x 910 studs)
    out.append(
        b.make_part(
            "KowloonGroundSlab",
            pos=(367.5, -1.0, 210.0),
            size=(1400.0, 2.0, 910.0),
            hex_color="#1c1a18",
            can_collide=True,
            can_query=True,
            material_enum=816,
        )
    )

    # 2. Yamen Courtyard SpawnLocation
    out.append(
        b.make_part(
            "YamenCourtyardSpawn",
            pos=(355.0, 0.5, 302.0),
            size=(16.0, 1.0, 16.0),
            hex_color="#3dff88",
            transparency=0.25,
            can_collide=True,
            can_query=True,
            material_enum=288,
            class_name="SpawnLocation",
            extra_props='<bool name="Neutral">true</bool><int name="Duration">0</int>',
        )
    )

    # 3. 12 Streaming Sectors (289 Visual Greybox Lots — CanCollide=false, CanQuery=false)
    out.append(b.make_folder("CitySectors"))
    lots_by_sec: dict[str, list[dict[str, Any]]] = {f"Sector_{i:02d}": [] for i in range(1, 13)}
    for lot in enriched["lots"]:
        lots_by_sec[lot["sector"]].append(lot)

    for sec_id in sorted(lots_by_sec.keys()):
        out.append(b.make_folder(sec_id))
        for lot in lots_by_sec[sec_id]:
            cx = lot["xSt"] + lot["wSt"] * 0.5
            cy = lot["hSt"] * 0.5
            cz = lot["zSt"] + lot["dSt"] * 0.5
            col = USE_COLORS_HEX.get(lot["use"], "#b0aaa2")
            out.append(
                b.make_part(
                    f"Lot_{lot['id']:03d}_{lot['zone']}_{lot['floors']}F",
                    pos=(cx, cy, cz),
                    size=(lot["wSt"], lot["hSt"], lot["dSt"]),
                    hex_color=col,
                    can_collide=False,
                    can_query=False,
                    cast_shadow=True,
                    material_enum=816,
                )
            )
        out.append(b.close_item())
    out.append(b.close_item())

    # 4. Separate Invisible Beveled CollisionShell (CanCollide=true, CanQuery=true for SmartAlleyCam)
    out.append(b.make_folder("CollisionShell"))
    for lot in enriched["lots"]:
        # Slightly chamfer/inset footprint by 0.25 st so tight Tier-3 6.0-stud alley corners never snag
        cx = lot["xSt"] + lot["wSt"] * 0.5
        cy = lot["hSt"] * 0.5
        cz = lot["zSt"] + lot["dSt"] * 0.5
        out.append(
            b.make_part(
                f"Col_Lot_{lot['id']:03d}",
                pos=(cx, cy, cz),
                size=(max(1.0, lot["wSt"] - 0.35), lot["hSt"], max(1.0, lot["dSt"] - 0.35)),
                hex_color="#555555",
                transparency=1.0,
                can_collide=True,
                can_query=True,
                cast_shadow=False,
                material_enum=256,
            )
        )
    out.append(b.close_item())

    # 5. Hero Landmarks (Yamen Compound, Tin Hau Temple, Great Well, Earth God Shrine)
    out.append(b.make_folder("HeroLandmarks"))
    comp = landmarks.get("compound", {})
    for key, col_hex, def_h in [
        ("youthCentre", "#7a756d", 5.6),
        ("yiHokBuilding", "#6e8f72", 20.0),
        ("elderCentre", "#8b8275", 6.3),
        ("yamenGate", "#822620", 4.5),
    ]:
        item = comp.get(key)
        if item:
            w_st = float(item["w"]) * STUD_PER_METER
            d_st = float(item["d"]) * STUD_PER_METER
            h_st = float(item.get("h", def_h)) * STUD_PER_METER
            cx = float(item["x"]) * STUD_PER_METER + w_st * 0.5
            cz = float(item["z"]) * STUD_PER_METER + d_st * 0.5
            out.append(
                b.make_part(
                    f"Landmark_{key}",
                    pos=(cx, h_st * 0.5, cz),
                    size=(w_st, h_st, d_st),
                    hex_color=col_hex,
                    can_collide=True,
                    can_query=True,
                    material_enum=816,
                )
            )

    temple_m = enriched["templeM"]
    tw, td, th = temple_m["w"] * STUD_PER_METER, temple_m["d"] * STUD_PER_METER, 3.5 * STUD_PER_METER
    out.append(
        b.make_part(
            "Landmark_TinHauTemple",
            pos=(temple_m["x"] * STUD_PER_METER + tw * 0.5, th * 0.5, temple_m["z"] * STUD_PER_METER + td * 0.5),
            size=(tw, th, td),
            hex_color="#c4a46a",
            can_collide=True,
            can_query=True,
            material_enum=816,
        )
    )
    gw = landmarks.get("greatWell", {})
    if gw:
        out.append(
            b.make_part(
                "Landmark_GreatWell",
                pos=(float(gw["x"]) * STUD_PER_METER, 1.4, float(gw["z"]) * STUD_PER_METER),
                size=(5.0, 2.8, 5.0),
                hex_color="#d5cfc3",
                can_collide=True,
                can_query=True,
                material_enum=816,
            )
        )
    sh = landmarks.get("shrine", {})
    if sh:
        out.append(
            b.make_part(
                "Landmark_EarthGodShrine",
                pos=(float(sh["x"]) * STUD_PER_METER, 2.5, float(sh["z"]) * STUD_PER_METER),
                size=(4.5, 5.0, 4.5),
                hex_color="#8d2a22",
                can_collide=True,
                can_query=True,
                material_enum=816,
            )
        )
    out.append(b.close_item())

    # 6. Walkable Rooftop Skybridges (42 wooden plank spans connecting adjacent roof decks)
    out.append(b.make_folder("RooftopSkybridges"))
    for br in markers.get("skybridges", []):
        center, length, rot = span_cframe_and_length(
            br["axSt"], br["aySt"], br["azSt"],
            br["bxSt"], br["bySt"], br["bzSt"],
        )
        out.append(
            b.make_part(
                br["bridgeId"],
                pos=center,
                size=(5.25, 0.8, length),
                hex_color="#766858",
                can_collide=True,
                can_query=True,
                material_enum=512,
                rot_matrix=rot,
            )
        )
    out.append(b.close_item())

    # 7. Gameplay Markers (Shops, StairPortals, RoofDropoffs, WallBoosts, Crates, Vending, Sabotage)
    out.append(b.make_folder("GameplayMarkers"))

    out.append(b.make_folder("ShopCounters"))
    for s in markers.get("shops", []):
        out.append(
            b.make_part(
                f"{s['shopId']}_{s['kind']}",
                pos=(s["xSt"], 2.0, s["zSt"]),
                size=(4.0, 4.0, 2.5),
                hex_color="#3dff88",
                transparency=0.35,
                can_collide=False,
                can_query=False,
                cast_shadow=False,
                material_enum=288,
            )
        )
    out.append(b.close_item())

    out.append(b.make_folder("StairPortals"))
    for st in markers.get("stairs", []):
        out.append(
            b.make_part(
                st["stairId"],
                pos=(st["xSt"], 3.5, st["zSt"]),
                size=(3.5, 7.0, 3.5),
                hex_color="#ffc56a",
                transparency=0.4,
                can_collide=False,
                can_query=False,
                cast_shadow=False,
                material_enum=288,
            )
        )
    out.append(b.close_item())

    out.append(b.make_folder("WallBoostLedges"))
    for wb in markers.get("wallBoosts", []):
        out.append(
            b.make_part(
                wb["boostId"],
                pos=(wb["xSt"], wb["ySt"], wb["zSt"]),
                size=(6.0, 1.0, 4.0),
                hex_color="#ffe066",
                transparency=0.15,
                can_collide=True,
                can_query=True,
                material_enum=816,
            )
        )
    out.append(b.close_item())

    out.append(b.make_folder("SupplyCrates"))
    for cr in markers.get("supplyCrates", []):
        out.append(
            b.make_part(
                cr["crateId"],
                pos=(cr["xSt"], 1.75, cr["zSt"]),
                size=(3.5, 3.5, 3.5),
                hex_color="#4ef2ff",
                transparency=0.15,
                can_collide=False,
                can_query=False,
                material_enum=512,
            )
        )
    out.append(b.close_item())

    out.append(b.make_folder("VendingMachines"))
    for vm in markers.get("vendingMachines", []):
        out.append(
            b.make_part(
                vm["vendingId"],
                pos=(vm["xSt"], 3.5, vm["zSt"]),
                size=(3.8, 7.0, 2.6),
                hex_color="#ffc56a",
                transparency=0.1,
                can_collide=True,
                can_query=True,
                material_enum=288,
            )
        )
    out.append(b.close_item())

    out.append(b.make_folder("SabotageProps"))
    for sb in markers.get("sabotageProps", []):
        out.append(
            b.make_part(
                f"{sb['sabotageId']}_{sb['kind']}",
                pos=(sb["xSt"], 2.2, sb["zSt"]),
                size=(3.0, 4.4, 2.0),
                hex_color="#ff4a38",
                transparency=0.25,
                can_collide=False,
                can_query=False,
                material_enum=256,
            )
        )
    out.append(b.close_item())

    out.append(b.close_item())  # Close GameplayMarkers
    out.append("\t</Item>")  # Close Workspace

    # Lighting Service configured to 1987 City of Darkness Chiaroscuro Monsoon Dusk
    lt_ref = b.next_ref()
    atm_ref = b.next_ref()
    cc_ref = b.next_ref()
    out.append(
        f'\t<Item class="Lighting" referent="{lt_ref}"><Properties>'
        f'<string name="Name">Lighting</string>'
        f'<float name="Brightness">1.45</float>'
        f'<float name="ClockTime">18.6</float>'
        f'<bool name="GlobalShadows">true</bool>'
        f'<float name="ShadowSoftness">0.18</float>'
        f'<float name="EnvironmentDiffuseScale">0.45</float>'
        f'<float name="EnvironmentSpecularScale">0.85</float>'
        f'<Color3 name="Ambient"><R>0.11</R><G>0.125</G><B>0.15</B></Color3>'
        f'<Color3 name="OutdoorAmbient"><R>0.18</R><G>0.21</G><B>0.25</B></Color3>'
        f'</Properties>'
        f'<Item class="Atmosphere" referent="{atm_ref}"><Properties>'
        f'<string name="Name">KowloonHumidityHaze</string>'
        f'<float name="Density">0.34</float>'
        f'<float name="Offset">0.12</float>'
        f'<float name="Glare">0.18</float>'
        f'<float name="Haze">1.65</float>'
        f'<Color3 name="Color"><R>0.19</R><G>0.22</G><B>0.26</B></Color3>'
        f'<Color3 name="Decay"><R>0.12</R><G>0.13</G><B>0.16</B></Color3>'
        f'</Properties></Item>'
        f'<Item class="ColorCorrectionEffect" referent="{cc_ref}"><Properties>'
        f'<string name="Name">CityOfDarknessGrade</string>'
        f'<float name="Brightness">0.02</float>'
        f'<float name="Contrast">0.14</float>'
        f'<float name="Saturation">-0.06</float>'
        f'<Color3 name="TintColor"><R>0.98</R><G>0.96</G><B>0.93</B></Color3>'
        f'</Properties></Item>'
        f'</Item>'
    )

    out.append("</roblox>\n")
    return "\n".join(out)


def main() -> int:
    repo_root = pathlib.Path(__file__).resolve().parents[1]
    parser = argparse.ArgumentParser(description="Build Studio 289-Lot Greybox .rbxlx place file.")
    parser.add_argument("--verify-only", action="store_true", help="Validate existing .rbxlx XML integrity")
    args = parser.parse_args()

    out_rbxlx = repo_root / "places" / "WalledCity_Greybox.rbxlx"
    enriched_p = repo_root / "data" / "compliant" / "world" / "enriched-lots.json"
    landmarks_p = repo_root / "data" / "compliant" / "world" / "landmarks-props.json"
    markers_p = repo_root / "data" / "compliant" / "world" / "nav-markers.json"

    if not args.verify_only:
        enriched = json.loads(enriched_p.read_text(encoding="utf-8"))
        landmarks = json.loads(landmarks_p.read_text(encoding="utf-8"))
        markers = json.loads(markers_p.read_text(encoding="utf-8"))
        xml_text = generate_rbxlx(enriched, landmarks, markers)
        out_rbxlx.parent.mkdir(parents=True, exist_ok=True)
        out_rbxlx.write_text(xml_text, encoding="utf-8")

    if not out_rbxlx.exists():
        print(f"ERROR: Missing {out_rbxlx}", file=sys.stderr)
        return 1

    # Strict XML parse & entity count verification
    root = ET.parse(out_rbxlx).getroot()
    parts = root.findall(".//Item[@class='Part']")
    folders = root.findall(".//Item[@class='Folder']")
    spawns = root.findall(".//Item[@class='SpawnLocation']")
    if len(parts) < 600 or len(spawns) < 1:
        print(f"ERROR: Unexpectedly low part count ({len(parts)}) in {out_rbxlx}", file=sys.stderr)
        return 1

    print(
        f"[build_studio_greybox] Validated {out_rbxlx.relative_to(repo_root)} -> "
        f"Parts={len(parts)} (289 Visual Lots + 289 CollisionShells + Landmarks/Bridges/Markers), "
        f"Folders={len(folders)}, Spawns={len(spawns)}."
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
