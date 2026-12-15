#!/usr/bin/env python3
"""
Task P0.2 — Compliant JSON -> Luau Data Exporter & Contraband/PII Linter
Walled City Express (城寨快遞) — Roblox Adaptation

Reads reference JSON configurations (or data/compliant/ when --from-compliant is set),
applies all 11 locked Roblox Community Standards & IP/Trademark replacements, computes
deterministic 10-14 storey lot heights + 12-Sector streaming assignments matching
TenementBuilder.js (mulberry32 PRNG), writes typed --!strict Luau config modules,
generates Localization_EN_ZH_JA.csv, and enforces a strict zero-contraband lint gate.
"""

from __future__ import annotations

import argparse
import copy
import csv
import json
import math
import pathlib
import re
import sys
from typing import Any

STUD_PER_METER = 3.5
FLOOR_H_METERS = 2.5
MAX_FLOORS = 14
SITE_W_METERS = 210.0
SITE_D_METERS = 120.0

# Exact key renames across dicts and string IDs (11 Locked Compliance & IP Items)
KEY_RENAMES: dict[str, str] = {
    "dogmeat": "claypot",
    "mahjong": "teahouse",
    "paikau": "chessclub",
    "gang": "marketCommotion",
    "gangs": "watchmen",
    "gangPhrase": "commotionPhrase",
    "gang_boss_fei": "foreman_fei",
    "gang_hatchet_wah": "foreman_wah",
    "gang_punk_keung": "runner_keung",
    "gang_collector_hung": "accountant_hung",
    "hatchet_wah": "foreman_wah",
    "loanshark_hung": "accountant_hung",
    "lateNightDrunkKeys": "lateShiftWorkerKeys",
    "drunkard_choi": "nightshift_choi",
    "sleeper_drunk_choi": "sleeper_worker_choi",
    "drunk_sway": "drowsy_sway",
    "drunk_sleep": "drowsy_rest",
    "drunk": "drowsy",
    "beer_bottle": "soy_milk_thermos",
    "cigaretteColors": "toothpickColors",
    "cigarette_hand": "delivery_slip_hand",
    "cigarette": "toothpick",
    "labcoat_blood": "labcoat_clean",
    "meat_cleaver": "roast_duck_hook",
    "kmbCream": "kcbCream",
    "kmbOrange": "kcbOrange",
}

# Ordered text replacements applied to all string values
STRING_REPLACEMENTS: list[tuple[str, str]] = [
    # 1. Dogmeat -> Claypot Rice & Preserved Meats
    ("Dog Meat & Winter Claypot Stalls (狗肉)", "Winter Claypot Rice & Preserved Meat Stalls (煲仔飯)"),
    ("Ground-floor dog-meat stall.", "Ground-floor claypot rice stall."),
    ("dog-meat stalls", "claypot rice stalls"),
    ("dog-meat", "claypot-rice"),
    ("Dog Meat", "Claypot Rice"),
    ("dogmeat", "claypot"),
    ("狗肉檔", "煲仔飯店"),
    ("狗肉の店", "土鍋飯の店"),
    ("狗肉", "煲仔飯"),
    # 2. Mahjong -> Cantonese Teahouse
    ("Shop / mahjong", "Shop / teahouse"),
    ("Shop, mahjong, eating house", "Shop, teahouse, eating house"),
    ("Ground-floor mahjong parlour.", "Ground-floor Cantonese teahouse."),
    ("mahjong parlour", "Cantonese teahouse"),
    ("mahjong parlor", "Cantonese teahouse"),
    ("mahjong gambler", "late-shift baker"),
    ("Mahjong", "Teahouse"),
    ("mahjong", "teahouse"),
    ("麻雀館", "粵式茶樓"),
    ("麻雀荘", "広東茶楼"),
    ("麻雀", "茶樓"),
    ("洗牌聲", "沖茶傾偈聲"),
    ("牌の音", "茶器の音"),
    # 3. Pai Kau / Opium / Gambling -> Chinese Chess & Radio Club
    ("Ground-floor pai kau.", "Ground-floor Chinese chess club."),
    ("Pai Gow & Teahouse dens", "Teahouse & Chess Club ledgers"),
    ("Pai Gow", "Chinese Chess"),
    ("Pai Kau", "Chess Club"),
    ("pai kau, fan-tan, claypot rice stalls and opium dens", "teahouses, Chinese chess clubs, claypot rice stalls and herbal halls"),
    ("pai kau", "chess club"),
    ("fan-tan", "radio club"),
    ("opium dens", "herbal tea halls"),
    ("opium", "herbal"),
    ("paikau", "chessclub"),
    ("牌九檔", "象棋社"),
    ("牌九", "棋社"),
    ("賭檔", "街坊棋社"),
    # 4 & 5. Triads / Gangs / Weapons -> Kaifong Watchmen & Market Foremen
    ("gang_boss_fei", "foreman_fei"),
    ("gang_hatchet_wah", "foreman_wah"),
    ("gang_punk_keung", "runner_keung"),
    ("gang_collector_hung", "accountant_hung"),
    ("hatchet_wah", "foreman_wah"),
    ("loanshark_hung", "accountant_hung"),
    ("Steel Pipe & Cigarette", "Bamboo Measuring Rod & Slip"),
    ("Steel Pipe", "Bamboo Rod"),
    ("steel pipe", "bamboo measuring rod"),
    ("weighted wooden club", "brass abacus"),
    ("red debt ledger", "red delivery ledger"),
    ("debt collector", " tally clerk"),
    ("blue dragon tattoo sleeve", "rolled canvas work vest"),
    # 6. Drunks / Alcohol / San Miguel -> Late-Shift Workers / Soy Milk Thermos
    ("sleeper_drunk_choi", "sleeper_worker_choi"),
    ("drunkard_choi", "nightshift_choi"),
    ("Drunkard Choi", "Night-Shift Choi"),
    ("Drunk Swaying", "Tired Nodding"),
    ("Drunk", "Drowsy"),
    ("drunk_sway", "drowsy_sway"),
    ("drunk_sleep", "drowsy_rest"),
    ("drunk", "drowsy"),
    ("green glass San Miguel bottle", "warm soy-milk thermos flask"),
    ("San Miguel bottle", "warm tea thermos"),
    ("San Miguel", "Kowloon Soy"),
    ("Twin Beer Bottles", "Twin Tea Thermoses"),
    ("Bamboo Birdcage & Beer", "Bamboo Birdcage & Tea Flask"),
    ("beer_bottle", "soy_milk_thermos"),
    # 7. Cigarettes / Tobacco -> Toothpick / Delivery Slip / Folding Fan
    ("cigarette_hand", "delivery_slip_hand"),
    ("cigarette", "toothpick"),
    # 8. Blood / Butcher Cleaver -> Clean Smock / Soy-Glaze Apron / Roast-Duck Hook
    ("labcoat_blood", "labcoat_clean"),
    ("Blood-stained lab coat", "Starch-pressed white clinic coat"),
    ("blood-streaked butcher apron", "soy-glazed canvas shop apron"),
    ("massive carbon-steel cleaver", "polished brass roast-duck hook"),
    ("Roast Meat & Cleaver Butcher", "Roast Meat Siu-Mei Master"),
    ("Heavy Cleaver & Roast", "Roast-Duck Hook & Platter"),
    ("meat_cleaver", "roast_duck_hook"),
    # 9. Adult Video Flyer -> Kung Fu Classics
    ("成人影視", "功夫新片"),
    # 11. Trademarks (KMB, TOYOTA, White Rabbit) -> Fictional 1987 Equivalents
    ("KMB", "KCB"),
    ("TOYOTA", "KOWLOON"),
    ("White Rabbit", "Creamy Milk"),
]

# Regex for 1980s HK numeric phone handbill strings (e.g. "3-712····", "3-891....")
PHONE_REGEX = re.compile(r"\b\d-\d{3}[·.\d]+\b")

# Strict Contraband Verification Patterns (CI fails if ANY match survives in output)
BANNED_PATTERNS: list[tuple[str, re.Pattern[str]]] = [
    ("dogmeat", re.compile(r"dogmeat|dog-meat|狗肉", re.IGNORECASE)),
    ("gambling_mahjong_paikau", re.compile(r"\bmahjong\b|\bpaikau\b|pai\s*kau|pai\s*gow|\bopium\b|麻雀|牌九|賭檔", re.IGNORECASE)),
    ("triad_gangs", re.compile(r"\bgang\b|\bgangs\b|gang_boss|hatchet_wah|loanshark", re.IGNORECASE)),
    ("alcohol_drunks", re.compile(r"drunk|beer_bottle|san\s*miguel|twin\s*beer", re.IGNORECASE)),
    ("tobacco_cigarette", re.compile(r"cigarette", re.IGNORECASE)),
    ("blood_gore_cleaver", re.compile(r"labcoat_blood|blood-stained|blood-streaked|meat_cleaver", re.IGNORECASE)),
    ("adult_flyer", re.compile(r"成人影視")),
    ("pii_phone_digits", PHONE_REGEX),
    ("trademark_kmb_toyota_rabbit", re.compile(r"\bKMB\b|\bTOYOTA\b|White\s+Rabbit")),
]


def js_imul(a: int, b: int) -> int:
    """Exact 32-bit signed Math.imul matching JavaScript PRNG in CityConstants.js."""
    res = ((a & 0xFFFFFFFF) * (b & 0xFFFFFFFF)) & 0xFFFFFFFF
    return res - 0x100000000 if res >= 0x80000000 else res


def mulberry32_first(seed: int) -> float:
    """Exact replica of PRNG.mulberry32(seed)() in src/config/CityConstants.js."""
    state = (seed + 0x6D2B79F5) & 0xFFFFFFFF
    if state >= 0x80000000:
        state -= 0x100000000
    a = state
    a_u = a & 0xFFFFFFFF
    t = js_imul(a ^ (a_u >> 15), 1 | a)
    t_u = t & 0xFFFFFFFF
    t = (t + js_imul(t ^ (t_u >> 7), 61 | t)) ^ t
    t_u2 = t & 0xFFFFFFFF
    return ((t ^ (t_u2 >> 14)) & 0xFFFFFFFF) / 4294967296.0


def storeys_at(x: float, z: float, w: float, d: float, court: dict[str, Any]) -> int:
    """Exact replica of storeysAt + nearCourt in TenementBuilder.js (lines 960-983)."""
    cx = x + w / 2.0
    cz = z + d / 2.0
    gx = math.floor(cx / 18.0)
    gz = math.floor(cz / 15.0)
    block = mulberry32_first((gx * 73856093) ^ (gz * 19349663))
    table = [10, 12, 14, 11, 13, 14, 10, 13, 11, 14, 12, 13]
    n = table[min(len(table) - 1, math.floor(block * len(table)))]
    lot = mulberry32_first((math.floor(cx * 2.0) * 83492791) ^ (math.floor(cz * 2.0) * 19349663))
    if lot < 0.16:
        n -= 1
    elif lot > 0.84:
        n += 1
    n = max(10, min(MAX_FLOORS, n))
    qx = max(float(court["x"]), min(cx, float(court["x2"])))
    qz = max(float(court["z"]), min(cz, float(court["z2"])))
    if math.hypot(cx - qx, cz - qz) < 3.5 and cz < 100.0:
        n = max(n, 11)
    return n


def zone_at(cx: float, cz: float, mains: list[dict[str, Any]]) -> str:
    """Assigns the nearest named street zone from zones-lots.json mains."""
    best = "core"
    best_d = 1e9
    for s in mains:
        if s["axis"] == "x":
            zc = max(float(s["z0"]), min(float(s["z1"]), cz))
            dist = math.hypot(cx - float(s["at"]), cz - zc)
        else:
            xc = max(float(s["x0"]), min(float(s["x1"]), cx))
            dist = math.hypot(cz - float(s["at"]), cx - xc)
        if dist < best_d:
            best_d = dist
            best = str(s["id"])
    return best if best_d <= 16.0 else "core"


def sector_id_at(cx: float, cz: float) -> str:
    """Maps (cx, cz) across the 210m x 120m footprint into 12 Streaming Sectors (4 cols x 3 rows)."""
    col = max(0, min(3, int(cx / (SITE_W_METERS / 4.0))))
    row = max(0, min(2, int(cz / (SITE_D_METERS / 3.0))))
    idx = row * 4 + col + 1
    return f"Sector_{idx:02d}"


def sanitize_string(val: str, parent_key: str = "") -> str:
    if parent_key == "phone":
        return ""
    if parent_key in ("act", "habit") and val == "smoke":
        return "stretch" if parent_key == "act" else "fan"
    out = KEY_RENAMES.get(val, val)
    out = PHONE_REGEX.sub("", out)
    for src, dst in STRING_REPLACEMENTS:
        if src in out:
            out = out.replace(src, dst)
    return out


def sanitize_node(node: Any, parent_key: str = "") -> Any:
    if isinstance(node, dict):
        cleaned: dict[str, Any] = {}
        for k, v in node.items():
            new_k = KEY_RENAMES.get(k, k)
            if new_k == "phone":
                # Strip numeric phone field completely for Roblox OCR PII compliance
                continue
            cleaned[new_k] = sanitize_node(v, parent_key=new_k)
        return cleaned
    if isinstance(node, list):
        return [sanitize_node(item, parent_key=parent_key) for item in node]
    if isinstance(node, str):
        return sanitize_string(node, parent_key=parent_key)
    return node


def apply_domain_upgrades(compliant: dict[str, Any]) -> None:
    """Refines specific renamed shop/item definitions so their colors, words, and labels shine in 1987 HK."""
    trades = compliant.get("shops/trades.json", {})
    kinds = trades.get("kinds", {})
    if "claypot" in kinds:
        kinds["claypot"]["words"] = ["煲仔飯", "臘味"]
        kinds["claypot"]["use"] = "food"
    if "teahouse" in kinds:
        kinds["teahouse"]["words"] = ["茶樓", "茗茶"]
        kinds["teahouse"]["use"] = "food"
    if "chessclub" in kinds:
        kinds["chessclub"]["words"] = ["棋社", "象棋"]
        kinds["chessclub"]["use"] = "shop"

    delivery = compliant.get("gameplay/delivery.json", {})
    run_items = delivery.get("runItem", {})
    if "claypot" in run_items:
        run_items["claypot"].update({
            "zh": "臘味煲仔飯",
            "en": "claypot rice",
            "ja": "土鍋ご飯",
        })

    for lang_key, shop_labels in [
        ("i18n/en.json", {"teahouse": "Teahouse", "chessclub": "Chess Club", "claypot": "Claypot Rice"}),
        ("i18n/zh.json", {"teahouse": "茶樓", "chessclub": "棋社", "claypot": "煲仔飯"}),
        ("i18n/ja.json", {"teahouse": "茶楼", "chessclub": "棋社", "claypot": "土鍋飯"}),
    ]:
        i18n = compliant.get(lang_key, {})
        if isinstance(i18n.get("runShopNames"), dict):
            i18n["runShopNames"].update(shop_labels)


def to_luau_literal(val: Any, indent: int = 0) -> str:
    pad = "\t" * indent
    inner_pad = "\t" * (indent + 1)
    if val is None:
        return "nil"
    if isinstance(val, bool):
        return "true" if val else "false"
    if isinstance(val, int):
        return str(val)
    if isinstance(val, float):
        if math.isfinite(val):
            s = f"{val:.4f}".rstrip("0").rstrip(".")
            return s if s and s != "-0" else "0"
        return "0"
    if isinstance(val, str):
        escaped = (
            val.replace("\\", "\\\\")
            .replace('"', '\\"')
            .replace("\n", "\\n")
            .replace("\r", "")
            .replace("\t", "\\t")
        )
        return f'"{escaped}"'
    if isinstance(val, list):
        if not val:
            return "{}"
        if all(isinstance(x, (int, float, str, bool)) for x in val) and len(val) <= 8:
            inline = ", ".join(to_luau_literal(x, 0) for x in val)
            if len(inline) <= 84:
                return "{ " + inline + " }"
        items = [f"{inner_pad}{to_luau_literal(x, indent + 1)}," for x in val]
        return "{\n" + "\n".join(items) + f"\n{pad}}}"
    if isinstance(val, dict):
        if not val:
            return "{}"
        lines: list[str] = []
        for k, v in val.items():
            key_str = str(k)
            if re.match(r"^[A-Za-z_][A-Za-z0-9_]*$", key_str) and key_str not in {
                "and", "break", "do", "else", "elseif", "end", "false", "for",
                "function", "if", "in", "local", "nil", "not", "or", "repeat",
                "return", "then", "true", "until", "while",
            }:
                lhs = key_str
            else:
                lhs = f"[{to_luau_literal(key_str, 0)}]"
            lines.append(f"{inner_pad}{lhs} = {to_luau_literal(v, indent + 1)},")
        return "{\n" + "\n".join(lines) + f"\n{pad}}}"
    return to_luau_literal(str(val), indent)


def write_luau_module(path: pathlib.Path, header_comment: str, payload: dict[str, Any]) -> None:
    content = (
        "--!strict\n"
        f"-- {header_comment}\n"
        "-- AUTO-GENERATED by tools/export_roblox_data.py — DO NOT EDIT MANUALLY.\n\n"
        f"local Config = {to_luau_literal(payload, 0)}\n\n"
        "return table.freeze(Config)\n"
    )
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content, encoding="utf-8")


def build_enriched_zones_payload(site: dict[str, Any], zl: dict[str, Any]) -> dict[str, Any]:
    court = zl["court"]
    mains = zl["mains"]
    zones = zl["zones"]
    enriched_lots: list[dict[str, Any]] = []
    sector_counts: dict[str, int] = {f"Sector_{i:02d}": 0 for i in range(1, 13)}

    for idx, lot in enumerate(zl["footLots"], start=1):
        x, z, w, d = float(lot[0]), float(lot[1]), float(lot[2]), float(lot[3])
        cx, cz = x + w * 0.5, z + d * 0.5
        floors = storeys_at(x, z, w, d, court)
        h_m = round(floors * FLOOR_H_METERS, 3)
        zid = zone_at(cx, cz, mains)
        z_meta = zones.get(zid, zones.get("core", {}))
        sec_id = sector_id_at(cx, cz)
        sector_counts[sec_id] += 1
        use_bias = z_meta.get("bias", ["home"])
        primary_use = use_bias[idx % len(use_bias)] if use_bias else "home"

        enriched_lots.append({
            "id": idx,
            "sector": sec_id,
            "zone": zid,
            "street": z_meta.get("street", ""),
            "use": primary_use,
            "floors": floors,
            # Meter coordinates (for Blender 1:1 parity)
            "xM": round(x, 3),
            "zM": round(z, 3),
            "wM": round(w, 3),
            "dM": round(d, 3),
            "hM": h_m,
            # Roblox Stud coordinates (1 m = 3.5 studs)
            "xSt": round(x * STUD_PER_METER, 2),
            "zSt": round(z * STUD_PER_METER, 2),
            "wSt": round(w * STUD_PER_METER, 2),
            "dSt": round(d * STUD_PER_METER, 2),
            "hSt": round(h_m * STUD_PER_METER, 2),
        })

    return {
        "studsPerMeter": STUD_PER_METER,
        "siteWidthM": SITE_W_METERS,
        "siteDepthM": SITE_D_METERS,
        "siteWidthStuds": SITE_W_METERS * STUD_PER_METER,
        "siteDepthStuds": SITE_D_METERS * STUD_PER_METER,
        "floorHeightM": FLOOR_H_METERS,
        "floorHeightStuds": FLOOR_H_METERS * STUD_PER_METER,
        "maxFloors": MAX_FLOORS,
        "alleyTiersStuds": {
            "tier1Main": 14.0,
            "tier2Side": 9.5,
            "tier3Slit": 6.0,
        },
        "cityEdgeM": zl["cityEdge"],
        "courtM": court,
        "templeM": zl["temple"],
        "mains": mains,
        "zones": zones,
        "uses": site.get("uses", {}),
        "sectorLotCounts": sector_counts,
        "lots": enriched_lots,
        "footStreetsM": zl["footStreets"],
    }


def export_localization_csv(compliant: dict[str, Any], out_csv: pathlib.Path) -> list[dict[str, str]]:
    en = compliant.get("i18n/en.json", {})
    zh = compliant.get("i18n/zh.json", {})
    ja = compliant.get("i18n/ja.json", {})

    rows: list[dict[str, str]] = []
    sections = ["boot", "ui", "when", "run", "runShopNames", "outerStreets", "runExtra"]
    for sec in sections:
        en_sec = en.get(sec, {})
        zh_sec = zh.get(sec, {})
        ja_sec = ja.get(sec, {})
        if not isinstance(en_sec, dict):
            continue
        all_keys = sorted(set(en_sec.keys()) | set(zh_sec.keys()) | set(ja_sec.keys()))
        for k in all_keys:
            en_v = en_sec.get(k, "")
            zh_v = zh_sec.get(k, "") or en_v
            ja_v = ja_sec.get(k, "") or en_v
            if isinstance(en_v, str) and isinstance(zh_v, str) and isinstance(ja_v, str):
                rows.append({
                    "Key": f"{sec}.{k}",
                    "Context": f"WalledCityExpress.{sec}",
                    "Example": en_v[:80],
                    "Source": en_v,
                    "zh-hant": zh_v,
                    "ja": ja_v,
                })

    # Add Roblox Multiplayer & HK Neon UI keys
    multiplayer_entries = [
        ("hud.shiftRemaining", "距離收工 · SHIFT", "距離收工 · SHIFT", "終業まで · SHIFT"),
        ("hud.roofBadge", "天台", "ROOF", "屋上"),
        ("hud.rivalClosing", "對手迫近 · RIVAL CLOSING", "RIVAL CLOSING IN", "ライバル接近中"),
        ("hud.rushWave", "搶單潮 · RUSH WAVE", "HOT-STREET RUSH!", "ラッシュ発生！"),
        ("hud.clutchSave", "飛身救單！", "CLUTCH SAVE!", "ナイスカバー！"),
        ("hud.shiftLedger", "收工結算單 · SHIFT LEDGER", "SHIFT LEDGER", "業務精算表"),
        ("hud.nextShift", "繼續開工 · NEXT SHIFT", "NEXT SHIFT", "次のシフトへ"),
        ("mode.ffa", "街頭爭霸 · TURF SCRAMBLE", "TURF SCRAMBLE (FFA)", "縄張り争奪戦"),
        ("mode.relay4v4", "4v4 街坊接力 · SYNDICATE RELAY", "4v4 SYNDICATE RELAY", "4v4 街坊リレー"),
        ("mode.coop", "啟德趕貨 · KAI TAK RUSH", "CO-OP KAI TAK RUSH", "啓徳ラッシュ協力"),
        ("ftue.grabFirst", "新手首單 · 跟琥珀光帶接綠單 [F]", "FOLLOW AMBER RIBBON & CLAIM [F]", "琥珀の案内線に沿って注文を受注 [F]"),
        ("ftue.deliverFirst", "響銅鈴 [Q] 開路，送去目標舖頭 [F]", "RING BELL [Q] & DELIVER [F]", "ベル [Q] を鳴らして配達先へ [F]"),
        ("ftue.rookieBonus", "開工大吉 +$50 新手利是！", "+$50 ROOKIE FIRST-RUN BONUS!", "+$50 新人配達ボーナス獲得！"),
        ("shop.header", "城寨百貨 · COSMETIC STALL", "WALLED CITY COSMETIC STALL", "九龍城砦百貨店"),
        ("shop.zeroRngNotice", "100% 透明直購 · 無隨機抽獎", "100% DIRECT BUY · ZERO LOOTBOXES", "100% 直接購入 · ガチャなし"),
        ("award.tycoon", "城寨送貨王", "Walled City Tycoon", "城砦配達王"),
        ("award.menace", "光明街整蠱王", "Kwong Ming Menace", "光明街イタズラ王"),
        ("award.relayDuo", "黃金義氣拍檔", "Golden Relay Duo", "黄金リレーコンビ"),
        ("award.butterfingers", "滑手蝦碌王", "Butterfingers", "うっかり滑り王"),
        ("award.parkourKing", "天台飛躍王", "Rooftop Parkour King", "屋上パルクール王"),
    ]
    for key, zh_v, en_v, ja_v in multiplayer_entries:
        rows.append({
            "Key": key,
            "Context": "WalledCityExpress.Multiplayer",
            "Example": en_v,
            "Source": en_v,
            "zh-hant": zh_v,
            "ja": ja_v,
        })

    out_csv.parent.mkdir(parents=True, exist_ok=True)
    with out_csv.open("w", encoding="utf-8", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=["Key", "Context", "Example", "Source", "zh-hant", "ja"])
        writer.writeheader()
        writer.writerows(rows)
    return rows


def run_compliance_audit(repo_root: pathlib.Path) -> list[str]:
    """Scans all generated data/compliant/* and src/**/* files for any banned compliance/IP tokens."""
    violations: list[str] = []
    scan_roots = [repo_root / "data" / "compliant", repo_root / "src"]
    for root in scan_roots:
        if not root.exists():
            continue
        for path in sorted(root.rglob("*")):
            if not path.is_file() or path.suffix not in {".json", ".luau", ".csv"}:
                continue
            text = path.read_text(encoding="utf-8")
            for rule_name, pattern in BANNED_PATTERNS:
                for m in pattern.finditer(text):
                    line_no = text.count("\n", 0, m.start()) + 1
                    rel = path.relative_to(repo_root)
                    violations.append(f"[{rule_name}] {rel}:{line_no} -> matched {m.group(0)!r}")
    return violations


def main() -> int:
    repo_root = pathlib.Path(__file__).resolve().parents[1]
    default_ref = repo_root.parent / "walled-city-deliver" / "data"

    parser = argparse.ArgumentParser(description="Export compliant Roblox Luau configs & run compliance lint.")
    parser.add_argument("--source-dir", type=pathlib.Path, default=default_ref, help="Path to reference data/ dir")
    parser.add_argument("--from-compliant", action="store_true", help="Read from data/compliant/ snapshot")
    parser.add_argument("--check", action="store_true", help="Fail with exit code 1 if any compliance violation exists")
    args = parser.parse_args()

    compliant_dir = repo_root / "data" / "compliant"
    src_dir = compliant_dir if args.from_compliant else args.source_dir

    rel_files = [
        "world/site.json",
        "world/zones-lots.json",
        "world/landmarks-props.json",
        "world/atmosphere.json",
        "world/traffic.json",
        "shops/trades.json",
        "shops/signage-copy.json",
        "gameplay/delivery.json",
        "entities/crowd-events.json",
        "entities/characters.json",
        "entities/props.json",
        "i18n/en.json",
        "i18n/zh.json",
        "i18n/ja.json",
    ]

    if not src_dir.exists():
        print(f"ERROR: Source directory {src_dir} not found.", file=sys.stderr)
        return 1

    compliant_data: dict[str, Any] = {}
    for rel in rel_files:
        p = src_dir / rel
        if not p.exists():
            print(f"ERROR: Missing expected data file {p}", file=sys.stderr)
            return 1
        raw = json.loads(p.read_text(encoding="utf-8"))
        compliant_data[rel] = sanitize_node(copy.deepcopy(raw))

    apply_domain_upgrades(compliant_data)

    # Save standalone compliant JSON snapshot
    for rel, data in compliant_data.items():
        out_p = compliant_dir / rel
        out_p.parent.mkdir(parents=True, exist_ok=True)
        out_p.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    # Build enriched 289-lot + 12-Sector ZonesConfig
    zones_payload = build_enriched_zones_payload(
        compliant_data["world/site.json"],
        compliant_data["world/zones-lots.json"],
    )
    # Persist enriched lots JSON for build_navgraph.py, build_studio_greybox.py & blender_build_city_layout.py
    (compliant_dir / "world" / "enriched-lots.json").write_text(
        json.dumps(zones_payload, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )

    cfg_out = repo_root / "src" / "shared" / "Config"
    write_luau_module(
        cfg_out / "ZonesConfig.luau",
        "289 Kowloon Walled City Lots, 12 Streaming Sectors, 11 Street Zones & Three-Tier Alleys (1m = 3.5 studs)",
        zones_payload,
    )
    write_luau_module(
        cfg_out / "TradesConfig.luau",
        "24 Period-Accurate Compliant 1987 Shop Kinds, Signage Colors & Operating Hours",
        {
            "kinds": compliant_data["shops/trades.json"]["kinds"],
            "hours": compliant_data["shops/trades.json"]["hours"],
            "finishColors": compliant_data["shops/trades.json"]["finishColors"],
            "awnings": compliant_data["shops/trades.json"]["awnings"],
            "shopCopy": compliant_data["shops/signage-copy.json"]["shopCopy"],
        },
    )
    write_luau_module(
        cfg_out / "DeliveryConfig.luau",
        "22 Compliant Delivery Cargo Items, Order Tiers, Payout Formulas & HK Neon Architectural Radar Palette",
        {
            "shiftSecs": 270,
            "fareBase": {
                "green": 20,
                "yellow": 35,
                "red": 56,
                "vip": 85,
                "tandem": 155,
            },
            "maxPayoutMultiplier": 3.5,
            "ffaBrotherhoodSplitRatio": 0.85,
            "runTiers": compliant_data["gameplay/delivery.json"]["runTiers"],
            "runItem": compliant_data["gameplay/delivery.json"]["runItem"],
            "runKindItem": compliant_data["gameplay/delivery.json"]["runKindItem"],
            "minimapPalette": compliant_data["gameplay/delivery.json"]["minimap"]["palette"],
        },
    )
    write_luau_module(
        cfg_out / "LandmarksConfig.luau",
        "Hero Landmarks (Yamen, Tin Hau Temple, Great Well, Shrine), Rooftop Skybridges & Compliant Atmosphere",
        {
            "compound": compliant_data["world/landmarks-props.json"]["compound"],
            "greatWell": compliant_data["world/landmarks-props.json"]["greatWell"],
            "tinHauTemple": compliant_data["world/landmarks-props.json"]["tinHauTemple"],
            "shrine": compliant_data["world/landmarks-props.json"]["shrine"],
            "southEntryThreshold": compliant_data["world/landmarks-props.json"]["southEntryThreshold"],
            "skybridges": compliant_data["world/landmarks-props.json"]["skybridges"],
            "wxNames": compliant_data["world/atmosphere.json"]["wxNames"],
            "smokeVents": compliant_data["world/atmosphere.json"]["smokeVents"],
        },
    )
    write_luau_module(
        cfg_out / "EventsAndCrowdConfig.luau",
        "Compliant Alley Commotions, 32 Safe Crowd Archetypes & KCB 7-Vehicle Perimeter Fleet",
        {
            "events": compliant_data["entities/crowd-events.json"]["events"],
            "crowd": compliant_data["entities/crowd-events.json"]["crowd"],
            "rosters": compliant_data["entities/characters.json"]["rosters"],
            "studioIdAlias": compliant_data["entities/characters.json"]["studioIdAlias"],
            "runCargoProps": compliant_data["entities/props.json"]["runCargo"],
            "vehicles": compliant_data["world/traffic.json"]["vehicles"],
            "vehiclePaints": compliant_data["world/traffic.json"]["paints"],
        },
    )

    loc_rows = export_localization_csv(compliant_data, compliant_dir / "Localization_EN_ZH_JA.csv")
    write_luau_module(
        cfg_out / "LocalizationConfig.luau",
        "Trilingual LocalizationTable Entries (EN / ZH-HK / JA) for LocalizationService",
        {
            "entries": [
                {
                    "Key": r["Key"],
                    "Context": r["Context"],
                    "Example": r["Example"],
                    "Source": r["Source"],
                    "Values": {
                        "en": r["Source"],
                        "zh-hant": r["zh-hant"],
                        "ja": r["ja"],
                    },
                }
                for r in loc_rows
            ],
        },
    )

    print(
        f"[export_roblox_data] Exported {len(zones_payload['lots'])} lots across "
        f"{len(zones_payload['sectorLotCounts'])} sectors, 6 Luau Config modules, "
        f"and {len(loc_rows)} LocalizationTable rows."
    )

    violations = run_compliance_audit(repo_root)
    if violations:
        print(f"\n[COMPLIANCE LINT FAILED] Found {len(violations)} violation(s):", file=sys.stderr)
        for v in violations[:30]:
            print(f"  - {v}", file=sys.stderr)
        return 1

    print("[COMPLIANCE LINT PASSED] 0 banned tokens, 0 numeric phone PII strings, 0 third-party trademarks.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
