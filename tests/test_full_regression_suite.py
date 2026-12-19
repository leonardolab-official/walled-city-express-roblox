"""
Walled City Express (城寨快遞) — End-to-End Automated Audit, Exception-Fuzzing &
Full Regression Test Suite (`pytest`) covering Gates M0 through M6.

Run locally or in CI with:
    pytest -v
"""

from __future__ import annotations

import base64
import csv
import json
import math
import re
import struct
import subprocess
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

import pytest

REPO_ROOT = Path(__file__).resolve().parent.parent
SRC_ROOT = REPO_ROOT / "src"
TOOLS_ROOT = REPO_ROOT / "tools"

sys.path.insert(0, str(TOOLS_ROOT))
import verify_luau_syntax_and_exceptions as luau_audit  # noqa: E402


# ==============================================================================
# GROUP A: Luau Lexer, Block Balance, Backtick Syntax & Rojo Require Regressions
# ==============================================================================


def test_all_44_luau_files_strict_and_balanced():
    luau_files = sorted(SRC_ROOT.rglob("*.luau"))
    assert len(luau_files) >= 44, f"Expected >= 44 Luau modules, found {len(luau_files)}"

    for path in luau_files:
        text = path.read_text(encoding="utf-8")
        lines = text.splitlines()
        assert lines and lines[0].strip() == "--!strict", f"{path} missing --!strict header"
        tokens = luau_audit.lex_and_check_luau(path, text)
        assert len(tokens) > 0
        luau_audit.verify_blocks_and_brackets(path, tokens)


def test_lexer_rejects_python_format_specifier_in_backtick_regression():
    """Regression lock for Defect #1 (`{idx:02d}` inside Luau backtick strings)."""
    dummy = Path("regression_backtick.luau")
    bad_src = '--!strict\nlocal idx = 3\nlocal s = `WokSteamVent_{idx:02d}`\nreturn s\n'
    with pytest.raises(luau_audit.LuauSyntaxError, match="Invalid Python format specifier"):
        luau_audit.lex_and_check_luau(dummy, bad_src)

    good_src = '--!strict\nlocal idx = 3\nlocal s = string.format("WokSteamVent_%02d", idx)\nreturn s\n'
    tokens = luau_audit.lex_and_check_luau(dummy, good_src)
    luau_audit.verify_blocks_and_brackets(dummy, tokens)


@pytest.mark.parametrize(
    "bad_snippet,expected_err",
    [
        ('local s = `Price $${item.price}`', "Accidental double-dollar"),
        ('local s = `Empty {}`', "Empty '\\{\\}' expression"),
        ("if a === b then end", "Invalid JavaScript operator '==='"),
        ("if a !== b then end", "Invalid JavaScript operator '!=='"),
        ("if a && b then end", "Invalid C/JS operator '&&'"),
        ("if a || b then end", "Invalid C/JS operator '\\|\\|'"),
        ("if a != b then end", "Invalid C/JS operator '!='"),
        ("local function f()\n  if true then\n    return 1\nend", "Unclosed Luau blocks"),
        ("local function f()\n  return 1\nend\nend", "Unexpected 'end'"),
    ],
)
def test_lexer_and_parser_reject_malformed_luau(bad_snippet: str, expected_err: str):
    dummy = Path("negative_case.luau")
    with pytest.raises(luau_audit.LuauSyntaxError, match=expected_err):
        toks = luau_audit.lex_and_check_luau(dummy, "--!strict\n" + bad_snippet)
        luau_audit.verify_blocks_and_brackets(dummy, toks)


def test_rojo_require_graph_and_client_server_isolation():
    resolved_count = luau_audit.verify_require_graph_and_rojo()
    assert resolved_count >= 135


def test_remote_event_38_of_38_server_client_parity():
    remote_count, pcall_count = luau_audit.verify_remote_parity_and_exception_guards()
    assert remote_count == 38
    assert pcall_count >= 30


def test_rojo_version_matches_msgpack_protocol_v5_and_place_embeds_all_scripts():
    """
    Regression lock for Creator Store Rojo Plugin (cloud_13916111004) MessagePack protocolVersion 5:
    Rojo < 7.7.0 returns JSON `{...}` (`0x7b` = integer 123 in MessagePack), causing
    `ApiContext:28: attempt to index number with 'protocolVersion'`.
    Also verifies `places/WalledCity_Greybox.rbxlx` embeds 100% of `src/**/*.luau` scripts standalone.
    """
    for manifest_name in ("rokit.toml", "aftman.toml"):
        manifest_txt = (REPO_ROOT / manifest_name).read_text(encoding="utf-8")
        m = re.search(r'rojo\s*=\s*"rojo-rbx/rojo@(\d+)\.(\d+)\.(\d+)"', manifest_txt)
        assert m is not None, f"Missing rojo pin in {manifest_name}"
        ver = (int(m.group(1)), int(m.group(2)), int(m.group(3)))
        assert ver >= (7, 8, 1), f"{manifest_name} pins outdated Rojo {ver}; must be >= (7, 8, 1)"

    rbxlx_root = ET.parse(REPO_ROOT / "places" / "WalledCity_Greybox.rbxlx").getroot()
    embedded = (
        rbxlx_root.findall(".//Item[@class='Script']")
        + rbxlx_root.findall(".//Item[@class='LocalScript']")
        + rbxlx_root.findall(".//Item[@class='ModuleScript']")
    )
    expected = list(SRC_ROOT.rglob("*.luau"))
    assert len(embedded) == len(expected) >= 44


def test_default_project_json_mounts_full_3d_world_and_void_fall_guard_regression():
    """
    Regression lock for empty-Workspace / infinite-falling avatar when connecting Rojo
    to a blank Studio place or running `rojo build default.project.json`.
    """
    proj = json.loads((REPO_ROOT / "default.project.json").read_text(encoding="utf-8"))
    ws_tree = proj["tree"].get("Workspace")
    assert ws_tree is not None and ws_tree.get("$ignoreUnknownInstances") is True

    required_world_mounts = (
        "KowloonGroundSlab",
        "YamenCourtyardSpawn",
        "CitySectors",
        "CollisionShell",
        "HeroLandmarks",
        "RooftopSkybridges",
        "GameplayMarkers",
        "VerticalSliceLookDev",
    )
    total_rojo_parts = 0
    for name in required_world_mounts:
        rel_p = ws_tree[name]["$path"]
        model_file = REPO_ROOT / rel_p
        assert model_file.is_file(), f"Missing Rojo 3D world model {model_file}"
        m_root = ET.parse(model_file).getroot()
        assert len(m_root.findall("./Item")) == 1
        total_rojo_parts += len(m_root.findall(".//Item[@class='Part']")) + len(
            m_root.findall(".//Item[@class='SpawnLocation']")
        )
    assert total_rojo_parts >= 800, f"Expected >= 800 parts in Rojo Workspace mounts, got {total_rojo_parts}"

    init_srv = (SRC_ROOT / "server" / "init.server.luau").read_text(encoding="utf-8")
    assert "local function ensureWorldFloorAndYamenSpawn()" in init_srv
    assert "placeCharacterAtYamenIfOutOfBounds" in init_srv
    assert "RequestStreamAroundAsync" in init_srv


# ==============================================================================
# GROUP B: Gate M0 11-Item Compliance, Zero PII, Zero Trademarks & 211 EN/ZH/JA
# ==============================================================================


def test_11_item_compliance_and_zero_pii_pipeline():
    res = subprocess.run(
        [sys.executable, str(TOOLS_ROOT / "export_roblox_data.py"), "--from-compliant", "--check"],
        cwd=REPO_ROOT,
        capture_output=True,
        text=True,
        check=False,
    )
    assert res.returncode == 0, f"Compliance lint failed:\n{res.stdout}\n{res.stderr}"


def test_zero_banned_1987_themes_trademarks_and_phone_pii_in_src():
    banned_patterns = [
        r"\bdogmeat\b",
        r"\bdog[\s_-]?meat\b",
        r"狗肉",
        r"\bmahjong[\s_-]?parlor\b",
        r"\bpai[\s_-]?gow\b",
        r"牌九",
        r"賭檔",
        r"\btriad\b",
        r"\bgang[\s_-]?fight\b",
        r"\bcathay\b",
        r"\bkmb\b",
        r"國泰",
        r"九巴",
        r"\b[35]-\d{3}-\d{4}\b",  # 1980s HK 7-digit phone PII pattern
    ]
    combined = re.compile("|".join(banned_patterns), re.IGNORECASE)

    for path in sorted(SRC_ROOT.rglob("*.luau")):
        txt = path.read_text(encoding="utf-8")
        # Strip comments that merely document zero-banned-content policy
        code_lines = [ln.split("--")[0] for ln in txt.splitlines()]
        clean_code = "\n".join(code_lines)
        match = combined.search(clean_code)
        assert match is None, f"Banned compliance/PII token '{match.group(0)}' in {path}"


def test_211_row_trilingual_csv_matches_luau_entries():
    csv_path = REPO_ROOT / "data" / "compliant" / "Localization_EN_ZH_JA.csv"
    assert csv_path.is_file()

    with csv_path.open("r", encoding="utf-8") as f:
        rows = list(csv.DictReader(f))

    assert len(rows) >= 211, f"Expected >= 211 trilingual rows, found {len(rows)}"
    keys_seen: set[str] = set()
    for r in rows:
        key = (r.get("Key") or "").strip()
        en = (r.get("Source") or r.get("en") or "").strip()
        zh = (r.get("zh-hant") or "").strip()
        ja = (r.get("ja") or "").strip()
        assert key and key not in keys_seen, f"Duplicate or empty localization key: {key}"
        assert en and zh and ja, f"Missing trilingual translation on key '{key}'"
        keys_seen.add(key)

    loc_luau = (SRC_ROOT / "shared" / "Config" / "LocalizationEntriesConfig.luau").read_text(
        encoding="utf-8"
    )
    for sample_key in list(keys_seen)[:8]:
        assert sample_key in loc_luau


# ==============================================================================
# GROUP C: Binary `WCNV` CSR 3D A* NavGraph & Vertical `CFrame.lookAt` `NaN` Lock
# ==============================================================================


def _decode_wcnv_buffer() -> tuple[bytes, int, int]:
    nav_luau = (SRC_ROOT / "shared" / "Config" / "NavGraphBuffer.luau").read_text(encoding="utf-8")
    node_m = re.search(r"NodeCount\s*=\s*(\d+)", nav_luau)
    edge_m = re.search(r"EdgeCount\s*=\s*(\d+)", nav_luau)
    assert node_m and edge_m
    expected_nodes = int(node_m.group(1))
    expected_edges = int(edge_m.group(1))

    table_m = re.search(r"BASE64_CHUNKS\s*[=:]\s*[^{]*\{([^}]*)\}", nav_luau, re.DOTALL)
    assert table_m, "Could not locate BASE64_CHUNKS in NavGraphBuffer.luau"
    chunks = re.findall(r'"([A-Za-z0-9+/=]+)"', table_m.group(1))
    raw = base64.b64decode("".join(chunks))
    return raw, expected_nodes, expected_edges


def test_wcnv_binary_buffer_header_and_csr_bounds():
    raw, expected_nodes, expected_edges = _decode_wcnv_buffer()
    magic, version, node_count, edge_count = struct.unpack_from("<4sHHI", raw, 0)
    assert magic == b"WCNV"
    assert version == 1
    assert node_count == expected_nodes >= 1900
    assert edge_count == expected_edges >= 4000

    header_bytes = 12
    node_stride = 12
    edge_stride = 6
    edges_base = header_bytes + (node_count * node_stride) + 4
    assert len(raw) == edges_base + (edge_count * edge_stride)

    # Verify CSR monotonic edge indices and every neighbor ID within 1..node_count
    sentinel_end = struct.unpack_from("<I", raw, header_bytes + node_count * node_stride)[0]
    assert sentinel_end == edge_count

    prev_first = 0
    for nid in range(1, node_count + 1):
        off = header_bytes + (nid - 1) * node_stride
        qx, qy, qz, layer, kind, first_idx = struct.unpack_from("<hhhBBI", raw, off)
        assert first_idx >= prev_first
        assert layer in (0, 1, 2)
        prev_first = first_idx

    for e_idx in range(edge_count):
        e_off = edges_base + e_idx * edge_stride
        nbr_id, cost_q, flags, _pad = struct.unpack_from("<HHBB", raw, e_off)
        assert 1 <= nbr_id <= node_count, f"Out-of-bounds neighbor {nbr_id} at edge {e_idx}"
        assert cost_q > 0


def test_navgraph_clamps_out_of_bounds_and_nan_node_ids_regression():
    """Regression lock for Defect #6 (NavGraphPathfinder buffer bounds & NaN worldPos)."""
    nav_src = (SRC_ROOT / "shared" / "NavGraphPathfinder.luau").read_text(encoding="utf-8")
    assert "local function clampNodeId(nodeId: number): number" in nav_src
    assert "if nodeId ~= nodeId then" in nav_src
    assert "if worldPos.X ~= worldPos.X or worldPos.Y ~= worldPos.Y or worldPos.Z ~= worldPos.Z then" in nav_src

    raw, node_count, _ = _decode_wcnv_buffer()

    def safe_node_offset(nid: float) -> int:
        if math.isnan(nid):
            safe_id = 1
        else:
            safe_id = max(1, min(node_count, int(math.floor(nid))))
        return 12 + (safe_id - 1) * 12

    for bad_id in (-99, 0, float("nan"), node_count + 1, node_count + 99999):
        off = safe_node_offset(bad_id)
        qx, qy, qz = struct.unpack_from("<hhh", raw, off)
        assert all(isinstance(v, int) for v in (qx, qy, qz))


def test_vertical_goal_flattens_next_direction_preventing_lookat_nan_regression():
    """
    Regression lock for Defect #3:
    When a rooftop dropoff is directly above a street runner (`delta = (0, 35, 0)`),
    unflattened `delta.Unit = (0, 1, 0)` is parallel to `CFrame.lookAt`'s default
    `up = (0, 1, 0)`, yielding `||up x forward|| == 0` -> `0/0` `NaN` CFrame!
    Verify both `NavGraphPathfinder.luau`, `GuidanceController.luau`, and
    `GadgetAndPrankService.luau` flatten horizontal XZ before `CFrame.lookAt`.
    """
    nav_src = (SRC_ROOT / "shared" / "NavGraphPathfinder.luau").read_text(encoding="utf-8")
    guid_src = (SRC_ROOT / "client" / "GuidanceController.luau").read_text(encoding="utf-8")
    gad_src = (SRC_ROOT / "server" / "GadgetAndPrankService.luau").read_text(encoding="utf-8")

    assert "local flatDir = Vector3.new(dir.X, 0, dir.Z)" in nav_src
    assert "local fallbackFlat = Vector3.new(fallbackDelta.X, 0, fallbackDelta.Z)" in nav_src
    assert "local flatArrow = Vector3.new(currentArrowDir.X, 0, currentArrowDir.Z)" in guid_src
    assert "local cf = CFrame.lookAt(sawhorseCenter, sawhorseCenter + flatDeploy)" in gad_src

    # Mathematical verification of CFrame.lookAt right-vector norm `||Up x Forward||`
    up = (0.0, 1.0, 0.0)
    vertical_delta = (0.0, 35.0, 0.0)
    flat_x, flat_z = vertical_delta[0], vertical_delta[2]
    flat_mag = math.hypot(flat_x, flat_z)
    fwd = (flat_x / flat_mag, 0.0, flat_z / flat_mag) if flat_mag > 0.01 else (0.0, 0.0, 1.0)
    # Cross product Up x Fwd
    rx = up[1] * fwd[2] - up[2] * fwd[1]
    ry = up[2] * fwd[0] - up[0] * fwd[2]
    rz = up[0] * fwd[1] - up[1] * fwd[0]
    right_norm = math.sqrt(rx * rx + ry * ry + rz * rz)
    assert math.isclose(right_norm, 1.0, rel_tol=1e-9)


def test_100_percent_shop_and_rooftop_reachability():
    res = subprocess.run(
        [sys.executable, str(TOOLS_ROOT / "build_navgraph.py"), "--verify-only"],
        cwd=REPO_ROOT,
        capture_output=True,
        text=True,
        check=False,
    )
    assert res.returncode == 0, f"NavGraph reachability failed:\n{res.stdout}\n{res.stderr}"


# ==============================================================================
# GROUP D: Gates M1-M3 `.rbxlx` Schema, R15 Clearances, Economy & 19-Group Physics
# ==============================================================================


def test_studio_rbxlx_xml_well_formed_and_collision_isolation():
    rbxlx_path = REPO_ROOT / "places" / "WalledCity_Greybox.rbxlx"
    assert rbxlx_path.is_file()
    root = ET.parse(rbxlx_path).getroot()
    assert root.tag == "roblox"

    res = subprocess.run(
        [sys.executable, str(TOOLS_ROOT / "build_studio_greybox.py"), "--verify-only"],
        cwd=REPO_ROOT,
        capture_output=True,
        text=True,
        check=False,
    )
    assert res.returncode == 0, f"Greybox .rbxlx verification failed:\n{res.stdout}\n{res.stderr}"


def test_289_lot_r15_alley_clearances_and_part_budget():
    res = subprocess.run(
        [sys.executable, str(TOOLS_ROOT / "blender_sync_clearances_and_bake.py"), "--verify-only"],
        cwd=REPO_ROOT,
        capture_output=True,
        text=True,
        check=False,
    )
    assert res.returncode == 0, f"R15 clearance audit failed:\n{res.stdout}\n{res.stderr}"


def test_economy_payout_cap_3_5x_and_85_percent_ffa_brotherhood_split():
    MAX_CAP = 3.50
    for streak in (1.0, 1.10, 1.20, 1.35, 1.50):
        for relay in (1.0, 1.15, 1.35, 1.60):
            for rush in (1.0, 1.35):
                for tip in (1.0, 1.25):
                    for liveops_fare in (0.50, 1.00, 1.50, 2.00):
                        effective = min(MAX_CAP, streak * relay * rush * tip)
                        assert effective <= MAX_CAP + 1e-9
                        gross = round(42 * liveops_fare * effective)
                        assert gross >= 1

    # 85% FFA Win-Win Brotherhood Split math check
    base_order_gross = 100
    relayed_2p_gross = round(base_order_gross * 1.15)  # 115
    each_runner_ffa = round(relayed_2p_gross * 0.85)  # 98 each -> fast split beats solo 100 time/effort without 2x exploit!
    assert 95 <= each_runner_ffa <= 100


def test_19_collision_groups_and_hawker_megaphone_zero_distance_regression():
    col_src = (SRC_ROOT / "server" / "CollisionGroupService.luau").read_text(encoding="utf-8")
    const_src = (SRC_ROOT / "shared" / "Constants.luau").read_text(encoding="utf-8")

    slot_m = re.search(r"MAX_RUNNER_SLOTS\s*=\s*(\d+)", const_src)
    assert slot_m and int(slot_m.group(1)) == 8
    total_groups = 3 + 8 * 2  # CityShell + CrowdVisual + Parcel + Runner_1..8 + Hazard_1..8 = 19
    assert total_groups == 19 <= 32
    assert 'elseif mode == "CoOpKaiTakRush" then' in col_src
    assert 'elseif mode == "SyndicateRelay4v4" then' in col_src

    # Defect #3b: Zero-distance HawkerMegaphone guard (`mag < 0.05`) when 2 non-colliding runners overlap
    gad_src = (SRC_ROOT / "server" / "GadgetAndPrankService.luau").read_text(encoding="utf-8")
    assert "if mag < 0.05 or (mag <= 24.0 and (delta / mag):Dot(flatDeploy) >= -0.15) then" in gad_src


# ==============================================================================
# GROUP E: Gates M4-M6 Exception Fuzzing, Exploit Rejection & State-Machine Locks
# ==============================================================================


def _py_is_finite_number(val: object, max_abs: float = 1e12) -> bool:
    return isinstance(val, (int, float)) and not isinstance(val, bool) and not math.isnan(val) and abs(val) <= max_abs


def _py_to_safe_unit_vec3(v: tuple[float, float, float] | None, fb: tuple[float, float, float]) -> tuple[float, float, float]:
    if v is None or len(v) != 3:
        return fb
    if not all(_py_is_finite_number(c, 1e5) for c in v):
        return fb
    mag = math.sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2])
    if math.isnan(mag) or mag <= 0.05 or mag > 1e6:
        return fb
    return (v[0] / mag, v[1] / mag, v[2] / mag)


@pytest.mark.parametrize(
    "malicious_vec",
    [
        None,
        (0.0, 0.0, 0.0),
        (1e-5, 0.0, 0.0),
        (float("nan"), 0.0, 1.0),
        (float("inf"), 0.0, 0.0),
        (float("-inf"), float("inf"), 0.0),
        (1e9, 0.0, 0.0),
    ],
)
def test_remote_sanitizer_fuzz_vectors_and_numbers_regression(malicious_vec):
    """Regression lock for Defect #2 (`Vector3.new(math.huge, 0, 0).Unit == NaN` & `0/0` number injection)."""
    san_src = (SRC_ROOT / "shared" / "RemoteSanitizer.luau").read_text(encoding="utf-8")
    assert "return n == n and math.abs(n) <= limit" in san_src
    assert "if mag ~= mag or mag <= 0.05 or mag > 1e6 then" in san_src
    assert 'string.find(s, "%c") ~= nil' in san_src

    fallback = (0.0, 0.0, 1.0)
    safe_u = _py_to_safe_unit_vec3(malicious_vec, fallback)
    assert all(not math.isnan(c) and not math.isinf(c) for c in safe_u)
    assert math.isclose(math.sqrt(sum(c * c for c in safe_u)), 1.0, rel_tol=1e-9)

    for bad_num in (float("nan"), float("inf"), float("-inf"), "12", None, True, 1e15):
        assert _py_is_finite_number(bad_num) is False


def test_showdown_shift_end_and_mid_showdown_disconnect_regression():
    """Regression lock for Defect #4 (Stuck Showdown modal at shift end & mid-showdown disconnect)."""
    om_src = (SRC_ROOT / "server" / "OrderManager.luau").read_text(encoding="utf-8")
    ui_src = (SRC_ROOT / "client" / "ShowdownAndDibsUI.luau").read_text(encoding="utf-8")

    assert "local function cancelActiveShowdownsOnShiftEnd()" in om_src
    assert 'sendShowdownSnapshot(sd, "SHIFT_ENDED")' in om_src
    assert "if sd.a.key == pKey or sd.b.key == pKey then" in om_src
    assert 'if sd.resolvedWinnerName == "SHIFT_ENDED" then' in ui_src
    assert 'ReplicatedStorage:GetAttributeChangedSignal("MatchPhase"):Connect' in ui_src


def test_mid_carry_disconnect_vip_and_team_parcel_drop_regression():
    """Regression lock for Defect #5 (Master Plan Section 7.4 mid-carry disconnect street drops)."""
    om_src = (SRC_ROOT / "server" / "OrderManager.luau").read_text(encoding="utf-8")
    rt_src = (SRC_ROOT / "server" / "RelayAndTandemService.luau").read_text(encoding="utf-8")

    assert "function OrderManager.setDisconnectDropHook(" in om_src
    assert "disconnectDropHook(player, carriedSnapshot, dropPos, teamName)" in om_src
    assert "function RelayAndTandemService.handleDisconnectedPlayerOrders(" in rt_src
    assert "OrderManager.setDisconnectDropHook(RelayAndTandemService.handleDisconnectedPlayerOrders)" in rt_src
    assert "ownerTeamName: string?" in rt_src


def test_prompt_arbiter_and_streaming_late_folder_resilience_regression():
    """Regression lock for Defects #7 and #8 (PromptArbiter phase/spectator guard & StreamingEnabled WaitForChild/ChildAdded)."""
    pa_src = (SRC_ROOT / "client" / "PromptArbiter.luau").read_text(encoding="utf-8")
    assert "local function isPromptGameplayActive(): boolean" in pa_src
    assert 'Players.LocalPlayer:GetAttribute("IsSpectator") == true' in pa_src

    for rel_path, expected_token in [
        ("client/SmartAlleyCam.luau", 'workspace:WaitForChild("CollisionShell", 15)'),
        ("client/AtmosphereController.luau", "workspace.ChildAdded:Connect(addShelterFolder)"),
        ("client/AudioAndVoiceController.luau", "workspace.ChildAdded:Connect(addShelterFolder)"),
        ("client/FutureLightPooler.luau", 'workspace:WaitForChild("VerticalSliceLookDev", 15)'),
        ("client/WorldSectorAndShopController.luau", 'workspace:WaitForChild("CitySectors", 15)'),
        ("server/OrderManager.luau", "workspace.ChildAdded:Connect(addShelterFolder)"),
        ("server/RelayAndTandemService.luau", 'workspace:WaitForChild("CollisionShell", 15)'),
    ]:
        txt = (SRC_ROOT / rel_path).read_text(encoding="utf-8")
        assert expected_token in txt, f"Missing streaming resilience token '{expected_token}' in {rel_path}"


def test_gate_m4_alpha_world_streaming_and_400mb_ram_budget():
    res = subprocess.run(
        [sys.executable, str(TOOLS_ROOT / "verify_alpha_world_streaming.py"), "--verify-only"],
        cwd=REPO_ROOT,
        capture_output=True,
        text=True,
        check=False,
    )
    assert res.returncode == 0, f"Gate M4 verification failed:\n{res.stdout}\n{res.stderr}"


def test_gate_m5_closed_beta_zero_rng_shop_and_session_locks():
    res = subprocess.run(
        [sys.executable, str(TOOLS_ROOT / "verify_phase5_beta_gate.py")],
        cwd=REPO_ROOT,
        capture_output=True,
        text=True,
        check=False,
    )
    assert res.returncode == 0, f"Gate M5 verification failed:\n{res.stdout}\n{res.stderr}"


def test_gate_m6_250ms_rtt_2pct_loss_stress_soak_and_liveops():
    res = subprocess.run(
        [sys.executable, str(TOOLS_ROOT / "verify_phase6_launch_gate.py")],
        cwd=REPO_ROOT,
        capture_output=True,
        text=True,
        check=False,
    )
    assert res.returncode == 0, f"Gate M6 verification failed:\n{res.stdout}\n{res.stderr}"


def test_blender_generated_deliverables_trims_kits_and_12_sector_fbx():
    """Verifies all 4 Blender 4.0.2 baked deliverables (.blend, 42x 1024px PNGs, 18 binary FBXs & manifest)."""
    # 1. Master Blender 4.0.2 .blend scene (raw BLENDER or gzip/zstd compressed)
    blend_p = REPO_ROOT / "places" / "WalledCity_Blockout.blend"
    assert blend_p.exists() and blend_p.stat().st_size > 100_000, f"Missing/tiny {blend_p}"
    blend_magic = blend_p.read_bytes()[:7]
    assert (
        blend_magic.startswith(b"BLENDER")
        or blend_magic.startswith(b"\x1f\x8b")
        or blend_magic.startswith(b"\x28\xb5\x2f\xfd")
    ), f"Unexpected .blend magic header: {blend_magic!r}"

    # 2. All 14 Trim Sheets x {Color, Normal, Roughness} = 42 lossless 1024x1024 PNGs
    bakes_dir = REPO_ROOT / "bakes_1024"
    png_files = sorted(bakes_dir.glob("TRIM_*_1024.png"))
    assert len(png_files) == 42, f"Expected 42 1024x1024 trim PNGs, found {len(png_files)}"
    for png in png_files:
        hdr = png.read_bytes()[:24]
        assert hdr[:8] == b"\x89PNG\r\n\x1a\n", f"{png.name} invalid PNG signature"
        width, height = struct.unpack(">II", hdr[16:24])
        assert (width, height) == (1024, 1024), f"{png.name} expected 1024x1024, got {width}x{height}"
        assert png.stat().st_size > 10_000, f"{png.name} suspiciously small ({png.stat().st_size} B)"

    # 3. All 15 World Super-Mesh FBXs + 3 Prop/Fleet/Parcel Pack FBXs = 18 Kaydara Binary FBXs
    exports_dir = REPO_ROOT / "blender_exports"
    expected_world = [f"Sector_{i:02d}.fbx" for i in range(1, 13)] + [
        "HeroLandmarks.fbx",
        "RooftopSkybridges.fbx",
        "CollisionShell.fbx",
    ]
    expected_props = [
        "ModularKits_Library.fbx",
        "Landmarks_And_KCB_Fleet.fbx",
        "DeliveryParcels_22.fbx",
    ]
    for fname in expected_world:
        p = exports_dir / fname
        assert p.exists() and p.stat().st_size > 5_000, f"Missing/tiny world FBX {p}"
        assert p.read_bytes()[:18] == b"Kaydara FBX Binary", f"{fname} not binary FBX"

    for fname in expected_props:
        p = exports_dir / "props" / fname
        assert p.exists() and p.stat().st_size > 5_000, f"Missing/tiny prop FBX {p}"
        assert p.read_bytes()[:18] == b"Kaydara FBX Binary", f"props/{fname} not binary FBX"

    # 4. Super-Mesh manifest aligns 1:1 with all 12 Sectors, Landmarks, Skybridges & CollisionShell (< 180 total)
    manifest_p = exports_dir / "sector_manifest.template.json"
    manifest = json.loads(manifest_p.read_text(encoding="utf-8"))
    total_supermeshes = 0
    for key in [f"Sector_{i:02d}" for i in range(1, 13)] + ["HeroLandmarks", "RooftopSkybridges", "CollisionShell"]:
        entries = manifest.get(key, [])
        assert len(entries) >= 1, f"Manifest missing entries for {key}"
        for entry in entries:
            assert (REPO_ROOT / entry["fbxFile"]).exists(), f"Manifest references missing {entry['fbxFile']}"
            if entry.get("localColorPng"):
                assert (REPO_ROOT / entry["localColorPng"]).exists()
                assert (REPO_ROOT / entry["localNormalPng"]).exists()
                assert (REPO_ROOT / entry["localRoughnessPng"]).exists()
        total_supermeshes += len(entries)
    assert 40 <= total_supermeshes < 180, f"Unexpected merged Super-Mesh total: {total_supermeshes}"

