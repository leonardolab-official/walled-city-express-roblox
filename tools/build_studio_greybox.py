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

    # Workspace with locked Section 3.4 Streaming properties + Studio Edit Camera aimed at Yamen Courtyard
    ws_ref = b.next_ref()
    cam_ref = b.next_ref()
    out.append(
        f'\t<Item class="Workspace" referent="{ws_ref}"><Properties>'
        f'<string name="Name">Workspace</string>'
        f'<Ref name="CurrentCamera">{cam_ref}</Ref>'
        f'<bool name="StreamingEnabled">true</bool>'
        f'<int name="StreamingMinRadius">384</int>'
        f'<int name="StreamingTargetRadius">1024</int>'
        f'<token name="StreamOutBehavior">2</token>'
        f'<token name="StreamingIntegrityMode">3</token>'
        f'</Properties>'
        f'<Item class="Camera" referent="{cam_ref}"><Properties>'
        f'<string name="Name">Camera</string>'
        f'<token name="CameraType">0</token>'
        f'<float name="FieldOfView">70.0</float>'
        f'<CoordinateFrame name="CFrame">'
        f'<X>355.000</X><Y>48.000</Y><Z>362.000</Z>'
        f'<R00>1.00000</R00><R01>0.00000</R01><R02>0.00000</R02>'
        f'<R10>0.00000</R10><R11>0.91037</R11><R12>0.41380</R12>'
        f'<R20>0.00000</R20><R21>-0.41380</R21><R22>0.91037</R22>'
        f'</CoordinateFrame>'
        f'<CoordinateFrame name="Focus">'
        f'<X>355.000</X><Y>16.000</Y><Z>291.600</Z>'
        f'<R00>1.00000</R00><R01>0.00000</R01><R02>0.00000</R02>'
        f'<R10>0.00000</R10><R11>1.00000</R11><R12>0.00000</R12>'
        f'<R20>0.00000</R20><R21>0.00000</R21><R22>1.00000</R22>'
        f'</CoordinateFrame>'
        f'</Properties></Item>'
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

    # 8. Phase 1 Look-Dev Rig: StreetLampAnchors, +0.05st MirrorPuddleOverlays & Kwong Ming Neon Blade Signs
    out.append(b.make_folder("VerticalSliceLookDev"))

    out.append(b.make_folder("StreetLampAnchors"))
    lamp_idx = 0
    for m in enriched.get("mains", []):
        if m["axis"] == "x":
            span_0, span_1 = float(m["z0"]), float(m["z1"])
            step = max(10.0, (span_1 - span_0) / 3.0)
            z_cur = span_0 + 2.0
            while z_cur <= span_1 + 0.1 and lamp_idx < 40:
                lamp_idx += 1
                tone = "#ffe2b8" if (lamp_idx % 2 == 0) else "#d8fff0"
                out.append(
                    b.make_part(
                        f"Lamp_{lamp_idx:02d}_{m['id']}",
                        pos=(float(m["at"]) * STUD_PER_METER, 13.5, z_cur * STUD_PER_METER),
                        size=(3.2, 0.35, 0.45),
                        hex_color=tone,
                        can_collide=False,
                        can_query=False,
                        cast_shadow=False,
                        material_enum=288,
                    )
                )
                z_cur += step
        else:
            span_0, span_1 = float(m["x0"]), float(m["x1"])
            step = max(12.0, (span_1 - span_0) / 3.0)
            x_cur = span_0 + 2.0
            while x_cur <= span_1 + 0.1 and lamp_idx < 40:
                lamp_idx += 1
                tone = "#ffe2b8" if (lamp_idx % 2 == 0) else "#d8fff0"
                out.append(
                    b.make_part(
                        f"Lamp_{lamp_idx:02d}_{m['id']}",
                        pos=(x_cur * STUD_PER_METER, 13.5, float(m["at"]) * STUD_PER_METER),
                        size=(0.45, 0.35, 3.2),
                        hex_color=tone,
                        can_collide=False,
                        can_query=False,
                        cast_shadow=False,
                        material_enum=288,
                    )
                )
                x_cur += step
    out.append(b.close_item())

    out.append(b.make_folder("MirrorPuddleOverlays"))
    puddle_coords_m = [
        (138.75, 28.0, 3.1, 5.4),
        (138.75, 39.5, 2.8, 6.2),
        (138.75, 52.0, 3.2, 5.8),
        (138.75, 65.0, 2.9, 5.2),
        (138.75, 8.5, 3.4, 5.0),
        (102.5, 86.0, 6.5, 5.5),
        (96.0, 81.5, 5.0, 4.5),
        (57.75, 72.0, 2.8, 5.0),
        (9.75, 44.0, 2.8, 5.4),
        (92.0, 95.25, 5.8, 2.9),
        (124.0, 95.25, 6.0, 3.0),
        (64.0, 108.75, 5.5, 3.0),
    ]
    for p_idx, (px_m, pz_m, pw_m, pd_m) in enumerate(puddle_coords_m, start=1):
        out.append(
            b.make_part(
                f"MirrorPuddle_{p_idx:02d}",
                pos=(px_m * STUD_PER_METER, 0.05, pz_m * STUD_PER_METER),
                size=(pw_m * STUD_PER_METER, 0.04, pd_m * STUD_PER_METER),
                hex_color="#121518",
                transparency=0.08,
                can_collide=False,
                can_query=False,
                cast_shadow=False,
                material_enum=256,
                extra_props='<float name="Reflectance">0.58</float>',
            )
        )
    out.append(b.close_item())

    out.append(b.make_folder("KwongMingNeonSigns"))
    kwong_signs = [
        ("燒味", "#ff4a38", 136.6, 29.0, 4.6),
        ("煲仔飯", "#ffc56a", 140.9, 34.5, 5.2),
        ("茶樓", "#3dff88", 136.6, 41.0, 6.0),
        ("魚蛋", "#ff4a38", 140.9, 47.5, 4.8),
        ("涼茶", "#3dff88", 136.6, 54.0, 5.0),
        ("棋社", "#ffc56a", 140.9, 60.5, 5.6),
        ("米舖", "#ffc56a", 136.6, 67.0, 4.5),
        ("牙科", "#ff4a38", 140.9, 24.5, 5.8),
        ("冰室", "#3dff88", 132.0, 2.2, 5.4),
        ("跌打", "#ff4a38", 144.0, 2.2, 5.0),
        ("士多", "#ffc56a", 102.0, 93.2, 4.8),
        ("五金", "#3dff88", 118.0, 93.2, 5.0),
    ]
    for s_idx, (word, hex_col, sx_m, sz_m, sy_m) in enumerate(kwong_signs, start=1):
        out.append(
            b.make_part(
                f"NeonSign_{s_idx:02d}_{word}",
                pos=(sx_m * STUD_PER_METER, sy_m * STUD_PER_METER, sz_m * STUD_PER_METER),
                size=(5.2, 2.4, 0.45),
                hex_color=hex_col,
                transparency=0.05,
                can_collide=False,
                can_query=False,
                cast_shadow=False,
                material_enum=256,
            )
        )
    out.append(b.close_item())

    out.append(b.close_item())  # Close VerticalSliceLookDev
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

    # Pre-bake all 44 Luau scripts (`ReplicatedStorage.Shared`, `ServerScriptService.Server`,
    # `StarterPlayer.StarterPlayerScripts.Client`) matching `default.project.json` 1:1 so the
    # place runs standalone via F5 in Studio even without `rojo serve` AND reconciles cleanly when Rojo connects!
    repo_root = pathlib.Path(__file__).resolve().parents[1]
    src_root = repo_root / "src"

    def cdata_source(luau_path: pathlib.Path) -> str:
        raw = luau_path.read_text(encoding="utf-8")
        safe = raw.replace("]]>", "]]]]><![CDATA[>")
        return f'<ProtectedString name="Source"><![CDATA[{safe}]]></ProtectedString>'

    def emit_rojo_dir(dir_path: pathlib.Path, node_name: str) -> list[str]:
        chunks: list[str] = []
        init_server = dir_path / "init.server.luau"
        init_client = dir_path / "init.client.luau"
        init_mod = dir_path / "init.luau"

        ref = b.next_ref()
        if init_server.is_file():
            chunks.append(
                f'<Item class="Script" referent="{ref}"><Properties>'
                f'<string name="Name">{node_name}</string>'
                f'<bool name="Disabled">false</bool>'
                f'<token name="RunContext">0</token>'
                f"{cdata_source(init_server)}"
                f"</Properties>"
            )
        elif init_client.is_file():
            chunks.append(
                f'<Item class="LocalScript" referent="{ref}"><Properties>'
                f'<string name="Name">{node_name}</string>'
                f'<bool name="Disabled">false</bool>'
                f"{cdata_source(init_client)}"
                f"</Properties>"
            )
        elif init_mod.is_file():
            chunks.append(
                f'<Item class="ModuleScript" referent="{ref}"><Properties>'
                f'<string name="Name">{node_name}</string>'
                f"{cdata_source(init_mod)}"
                f"</Properties>"
            )
        else:
            chunks.append(
                f'<Item class="Folder" referent="{ref}"><Properties>'
                f'<string name="Name">{node_name}</string>'
                f"</Properties>"
            )

        for child in sorted(dir_path.iterdir(), key=lambda p: p.name):
            if child.is_dir():
                chunks.extend(emit_rojo_dir(child, child.name))
            elif child.suffix == ".luau" and child.name not in (
                "init.server.luau",
                "init.client.luau",
                "init.luau",
            ):
                if child.name.endswith(".spec.luau") or child.name.endswith(".story.luau"):
                    continue
                c_ref = b.next_ref()
                if child.name.endswith(".server.luau"):
                    stem = child.name[: -len(".server.luau")]
                    chunks.append(
                        f'<Item class="Script" referent="{c_ref}"><Properties>'
                        f'<string name="Name">{stem}</string>'
                        f'<bool name="Disabled">false</bool>'
                        f'<token name="RunContext">0</token>'
                        f"{cdata_source(child)}"
                        f"</Properties></Item>"
                    )
                elif child.name.endswith(".client.luau"):
                    stem = child.name[: -len(".client.luau")]
                    chunks.append(
                        f'<Item class="LocalScript" referent="{c_ref}"><Properties>'
                        f'<string name="Name">{stem}</string>'
                        f'<bool name="Disabled">false</bool>'
                        f"{cdata_source(child)}"
                        f"</Properties></Item>"
                    )
                else:
                    chunks.append(
                        f'<Item class="ModuleScript" referent="{c_ref}"><Properties>'
                        f'<string name="Name">{child.stem}</string>'
                        f"{cdata_source(child)}"
                        f"</Properties></Item>"
                    )

        chunks.append("</Item>")
        return chunks

    rs_ref = b.next_ref()
    out.append(
        f'\t<Item class="ReplicatedStorage" referent="{rs_ref}">'
        f'<Properties><string name="Name">ReplicatedStorage</string></Properties>'
    )
    out.extend(emit_rojo_dir(src_root / "shared", "Shared"))
    out.append("\t</Item>")

    sss_ref = b.next_ref()
    out.append(
        f'\t<Item class="ServerScriptService" referent="{sss_ref}">'
        f'<Properties><string name="Name">ServerScriptService</string></Properties>'
    )
    out.extend(emit_rojo_dir(src_root / "server", "Server"))
    out.append("\t</Item>")

    sp_ref = b.next_ref()
    sps_ref = b.next_ref()
    out.append(
        f'\t<Item class="StarterPlayer" referent="{sp_ref}">'
        f'<Properties><string name="Name">StarterPlayer</string></Properties>'
        f'<Item class="StarterPlayerScripts" referent="{sps_ref}">'
        f'<Properties><string name="Name">StarterPlayerScripts</string></Properties>'
    )
    out.extend(emit_rojo_dir(src_root / "client", "Client"))
    out.append("\t</Item></Item>")

    out.append("</roblox>\n")
    return "\n".join(out)


ROJO_WORLD_TARGETS = (
    ("Workspace", "KowloonGroundSlab"),
    ("Workspace", "YamenCourtyardSpawn"),
    ("Workspace", "CitySectors"),
    ("Workspace", "CollisionShell"),
    ("Workspace", "HeroLandmarks"),
    ("Workspace", "RooftopSkybridges"),
    ("Workspace", "GameplayMarkers"),
    ("Workspace", "VerticalSliceLookDev"),
    ("Lighting", "KowloonHumidityHaze"),
    ("Lighting", "CityOfDarknessGrade"),
)


def _item_name(item_el: ET.Element) -> str:
    props = item_el.find("./Properties")
    if props is None:
        return ""
    for child in props:
        if child.tag == "string" and child.attrib.get("name") == "Name":
            return (child.text or "").strip()
    return ""


def export_rojo_world_models(place_root: ET.Element, rojo_world_dir: pathlib.Path) -> None:
    rojo_world_dir.mkdir(parents=True, exist_ok=True)
    for svc_class, target_name in ROJO_WORLD_TARGETS:
        svc_el = place_root.find(f"./Item[@class='{svc_class}']")
        if svc_el is None:
            raise RuntimeError(f"Missing service {svc_class} in place XML")
        matched = None
        for child_item in svc_el.findall("./Item"):
            if _item_name(child_item) == target_name:
                matched = child_item
                break
        if matched is None:
            raise RuntimeError(f"Missing {svc_class}.{target_name} in place XML")

        wrapper = ET.Element("roblox", {"version": "4"})
        meta = ET.SubElement(wrapper, "Meta", {"name": "ExplicitAutoJoints"})
        meta.text = "true"
        wrapper.append(matched)
        out_file = rojo_world_dir / f"{target_name}.rbxmx"
        xml_bytes = ET.tostring(wrapper, encoding="utf-8", xml_declaration=False)
        out_file.write_bytes(xml_bytes + b"\n")


def main() -> int:
    repo_root = pathlib.Path(__file__).resolve().parents[1]
    parser = argparse.ArgumentParser(description="Build Studio 289-Lot Greybox .rbxlx & Rojo world .rbxmx models.")
    parser.add_argument("--verify-only", action="store_true", help="Validate existing .rbxlx & .rbxmx XML integrity")
    args = parser.parse_args()

    out_rbxlx = repo_root / "places" / "WalledCity_Greybox.rbxlx"
    rojo_world_dir = repo_root / "places" / "rojo_world"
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
        export_rojo_world_models(ET.fromstring(xml_text), rojo_world_dir)

    if not out_rbxlx.exists():
        print(f"ERROR: Missing {out_rbxlx}", file=sys.stderr)
        return 1

    # Strict XML parse & entity count verification
    root = ET.parse(out_rbxlx).getroot()
    parts = root.findall(".//Item[@class='Part']")
    folders = root.findall(".//Item[@class='Folder']")
    spawns = root.findall(".//Item[@class='SpawnLocation']")
    scripts = (
        root.findall(".//Item[@class='Script']")
        + root.findall(".//Item[@class='LocalScript']")
        + root.findall(".//Item[@class='ModuleScript']")
    )
    expected_luau_count = len(list((repo_root / "src").rglob("*.luau")))
    if len(parts) < 600 or len(spawns) < 1:
        print(f"ERROR: Unexpectedly low part count ({len(parts)}) in {out_rbxlx}", file=sys.stderr)
        return 1
    if len(scripts) != expected_luau_count:
        print(
            f"ERROR: Embedded script count ({len(scripts)}) != src/*.luau count ({expected_luau_count})",
            file=sys.stderr,
        )
        return 1

    for _svc_class, target_name in ROJO_WORLD_TARGETS:
        model_path = rojo_world_dir / f"{target_name}.rbxmx"
        if not model_path.is_file():
            print(f"ERROR: Missing Rojo world model {model_path}", file=sys.stderr)
            return 1
        m_root = ET.parse(model_path).getroot()
        top_items = m_root.findall("./Item")
        if len(top_items) != 1:
            print(f"ERROR: Rojo model {model_path} must have exactly 1 root Item (got {len(top_items)})", file=sys.stderr)
            return 1

    print(
        f"[build_studio_greybox] Validated {out_rbxlx.relative_to(repo_root)} + {len(ROJO_WORLD_TARGETS)} Rojo .rbxmx models -> "
        f"Parts={len(parts)} (289 Visual Lots + 289 CollisionShells + Landmarks/Bridges/Markers), "
        f"EmbeddedScripts={len(scripts)}/{expected_luau_count}, Folders={len(folders)}, Spawns={len(spawns)}."
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
