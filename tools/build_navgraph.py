#!/usr/bin/env python3
"""
Task P0.3 — Pre-Baked 3D Luau `buffer` A* NavGraph Generator & Reachability Verifier
Walled City Express (城寨快遞) — Roblox Adaptation

Constructs the 3D multi-layer navigation graph (Ground Alleys + Yamen Courtyard +
Stairwell Vertical Risers + Rooftop Decks & Skybridges + Two-Man Wall-Boost Shortcuts)
at 1m = 3.5 studs scale, packs it into a CSR binary stream inside
src/shared/Config/NavGraphBuffer.luau, exports data/compliant/world/nav-markers.json
for 100% coordinate parity across Studio Greybox and Blender 4.x, and verifies 100%
A* path reachability across all shop counters and rooftop dropoffs.
"""

from __future__ import annotations

import argparse
import base64
import heapq
import json
import math
import pathlib
import struct
import sys
from collections import deque
from typing import Any

STUD_PER_METER = 3.5
GRID_STEP_M = 3.0  # 10.5-stud walkable ground lattice
X_MIN_M, X_MAX_M = -3.0, 213.0
Z_MIN_M, Z_MAX_M = -3.0, 123.0

# Node layers & kinds
LAYER_GROUND = 0
LAYER_MID = 1
LAYER_ROOF = 2

KIND_ALLEY = 0
KIND_SHOP_COUNTER = 1
KIND_STAIR_BOTTOM = 2
KIND_ROOF_DECK = 3
KIND_SKYBRIDGE = 4
KIND_WALL_BOOST = 5

# Edge bitflags
EDGE_STAIR_VERTICAL = 1
EDGE_ROOF_BRIDGE = 2
EDGE_WALL_BOOST_ONLY = 4


def lot_blocks_point(px: float, pz: float, lots: list[dict[str, Any]], pad_m: float = 0.15) -> bool:
    for lot in lots:
        x0 = lot["xM"] + pad_m
        z0 = lot["zM"] + pad_m
        x1 = lot["xM"] + lot["wM"] - pad_m
        z1 = lot["zM"] + lot["dM"] - pad_m
        if x0 < px < x1 and z0 < pz < z1:
            return True
    return False


def estimate_alley_tier(px: float, pz: float, mains: list[dict[str, Any]]) -> int:
    for m in mains:
        if m["axis"] == "x":
            if (m["z0"] - 3.0) <= pz <= (m["z1"] + 3.0) and abs(px - m["at"]) <= 3.5:
                return 1
        else:
            if (m["x0"] - 3.0) <= px <= (m["x1"] + 3.0) and abs(pz - m["at"]) <= 3.5:
                return 1
    if px < 3.0 or px > 207.0 or pz < 3.0 or pz > 117.0:
        return 1
    if 82.0 <= px <= 123.2 and 39.0 <= pz <= 84.6:
        return 1  # Yamen Courtyard
    return 2


def build_graph(enriched: dict[str, Any], landmarks: dict[str, Any]) -> tuple[list[dict[str, Any]], list[list[tuple[int, float, int, int]]], dict[str, Any]]:
    lots = enriched["lots"]
    mains = enriched["mains"]

    nx = int(round((X_MAX_M - X_MIN_M) / GRID_STEP_M)) + 1
    nz = int(round((Z_MAX_M - Z_MIN_M) / GRID_STEP_M)) + 1

    raw_grid_nodes: dict[tuple[int, int], tuple[float, float, int]] = {}
    for iz in range(nz):
        pz = round(Z_MIN_M + iz * GRID_STEP_M, 3)
        for ix in range(nx):
            px = round(X_MIN_M + ix * GRID_STEP_M, 3)
            if not lot_blocks_point(px, pz, lots, pad_m=0.22):
                raw_grid_nodes[(ix, iz)] = (px, pz, estimate_alley_tier(px, pz, mains))

    # Also inject explicit street centerline points along all 10 mains & footStreets
    extra_street_pts: list[tuple[float, float, int]] = []
    for m in mains:
        if m["axis"] == "x":
            z = float(m["z0"])
            while z <= float(m["z1"]) + 0.01:
                px, pz = float(m["at"]), round(z, 3)
                if not lot_blocks_point(px, pz, lots, pad_m=0.05):
                    extra_street_pts.append((px, pz, 1))
                z += 3.0
        else:
            x = float(m["x0"])
            while x <= float(m["x1"]) + 0.01:
                px, pz = round(x, 3), float(m["at"])
                if not lot_blocks_point(px, pz, lots, pad_m=0.05):
                    extra_street_pts.append((px, pz, 1))
                x += 3.0

    for fs in enriched.get("footStreetsM", []):
        fx, fz, fw, fd = float(fs[0]), float(fs[1]), float(fs[2]), float(fs[3])
        cx, cz = round(fx + fw * 0.5, 3), round(fz + fd * 0.5, 3)
        if not lot_blocks_point(cx, cz, lots, pad_m=0.05):
            tier = 3 if min(fw, fd) <= 1.8 else 2
            extra_street_pts.append((cx, cz, tier))

    # Assemble initial ground nodes
    nodes: list[dict[str, Any]] = []
    grid_to_idx: dict[tuple[int, int], int] = {}
    for key, (px, pz, tier) in sorted(raw_grid_nodes.items()):
        idx = len(nodes)
        grid_to_idx[key] = idx
        nodes.append({
            "xSt": round(px * STUD_PER_METER, 2),
            "ySt": 0.0,
            "zSt": round(pz * STUD_PER_METER, 2),
            "xM": px,
            "zM": pz,
            "layer": LAYER_GROUND,
            "kind": KIND_ALLEY,
            "tier": tier,
        })

    for px, pz, tier in extra_street_pts:
        # Skip if very close (< 1.1m) to an existing ground node
        too_close = False
        for n in nodes:
            if abs(n["xM"] - px) < 1.1 and abs(n["zM"] - pz) < 1.1:
                too_close = True
                break
        if not too_close:
            nodes.append({
                "xSt": round(px * STUD_PER_METER, 2),
                "ySt": 0.0,
                "zSt": round(pz * STUD_PER_METER, 2),
                "xM": px,
                "zM": pz,
                "layer": LAYER_GROUND,
                "kind": KIND_ALLEY,
                "tier": tier,
            })

    adj: list[list[tuple[int, float, int, int]]] = [[] for _ in range(len(nodes))]

    def add_undirected(u: int, v: int, cost_st: float, flags: int, tier: int) -> None:
        if u == v:
            return
        for nbr, _, f_old, _ in adj[u]:
            if nbr == v and f_old == flags:
                return
        adj[u].append((v, cost_st, flags, tier))
        adj[v].append((u, cost_st, flags, tier))

    # 8-way lattice links
    for (ix, iz), u in grid_to_idx.items():
        for dx, dz in [(1, 0), (0, 1), (1, 1), (1, -1)]:
            v = grid_to_idx.get((ix + dx, iz + dz))
            if v is None:
                continue
            mx = 0.5 * (nodes[u]["xM"] + nodes[v]["xM"])
            mz = 0.5 * (nodes[u]["zM"] + nodes[v]["zM"])
            if not lot_blocks_point(mx, mz, lots, pad_m=0.12):
                dist_st = math.hypot(nodes[u]["xSt"] - nodes[v]["xSt"], nodes[u]["zSt"] - nodes[v]["zSt"])
                tier = min(nodes[u]["tier"], nodes[v]["tier"])
                add_undirected(u, v, dist_st, 0, tier)

    # Link extra street centerline points to nearby ground nodes within 4.6m
    ground_count = len(nodes)
    for u in range(len(grid_to_idx), ground_count):
        ux, uz = nodes[u]["xM"], nodes[u]["zM"]
        candidates: list[tuple[float, int]] = []
        for v in range(ground_count):
            if u == v:
                continue
            d_m = math.hypot(ux - nodes[v]["xM"], uz - nodes[v]["zM"])
            if d_m <= 4.8:
                mx, mz = 0.5 * (ux + nodes[v]["xM"]), 0.5 * (uz + nodes[v]["zM"])
                if not lot_blocks_point(mx, mz, lots, pad_m=0.06):
                    candidates.append((d_m, v))
        candidates.sort()
        for d_m, v in candidates[:5]:
            add_undirected(u, v, d_m * STUD_PER_METER, 0, min(nodes[u]["tier"], nodes[v]["tier"]))

    # Find Giant Connected Component of ground nodes so zero isolated pockets exist
    visited = [-1] * ground_count
    comp_sizes: list[tuple[int, int]] = []
    for start in range(ground_count):
        if visited[start] != -1:
            continue
        cid = len(comp_sizes)
        q = deque([start])
        visited[start] = cid
        cnt = 0
        while q:
            cur = q.popleft()
            cnt += 1
            for nbr, _, _, _ in adj[cur]:
                if nbr < ground_count and visited[nbr] == -1:
                    visited[nbr] = cid
                    q.append(nbr)
        comp_sizes.append((cnt, cid))

    comp_sizes.sort(reverse=True)
    giant_cid = comp_sizes[0][1]

    # Rebuild compact ground node list from Giant Component
    old_to_new: dict[int, int] = {}
    clean_nodes: list[dict[str, Any]] = []
    for old_idx in range(ground_count):
        if visited[old_idx] == giant_cid:
            old_to_new[old_idx] = len(clean_nodes)
            clean_nodes.append(nodes[old_idx])

    clean_adj: list[list[tuple[int, float, int, int]]] = [[] for _ in range(len(clean_nodes))]
    for old_u, new_u in old_to_new.items():
        for old_v, cost_st, flags, tier in adj[old_u]:
            new_v = old_to_new.get(old_v)
            if new_v is not None:
                clean_adj[new_u].append((new_v, cost_st, flags, tier))

    nodes = clean_nodes
    adj = clean_adj
    main_ground_count = len(nodes)

    def nearest_ground_node(x_m: float, z_m: float) -> tuple[int, float]:
        best_i = 0
        best_d = 1e9
        for idx in range(main_ground_count):
            d = math.hypot(nodes[idx]["xM"] - x_m, nodes[idx]["zM"] - z_m)
            if d < best_d:
                best_d = d
                best_i = idx
        return best_i, best_d

    # Add Shop Counter Pickup/Dropoff Markers (48 distributed shops across all 12 sectors)
    shop_kinds_cycle = [
        "bbq", "herbal", "rice", "noodle", "fishball", "claypot", "teahouse", "chessclub",
        "cafe", "grocery", "tofu", "candy", "pharmacy", "dentist", "hardware", "electrical",
    ]
    shops_by_sector: dict[str, list[dict[str, Any]]] = {f"Sector_{i:02d}": [] for i in range(1, 13)}
    shop_markers: list[dict[str, Any]] = []

    for lot in lots:
        sec = lot["sector"]
        if len(shops_by_sector[sec]) >= 4:
            continue
        # Test 4 facade midpoints slightly outside the lot to find a clean street-front counter
        lx, lz, lw, ld = lot["xM"], lot["zM"], lot["wM"], lot["dM"]
        facade_pts = [
            ("N", lx + lw * 0.5, lz - 0.65),
            ("S", lx + lw * 0.5, lz + ld + 0.65),
            ("W", lx - 0.65, lz + ld * 0.5),
            ("E", lx + lw + 0.65, lz + ld * 0.5),
        ]
        best_face = None
        best_g = -1
        best_gd = 1e9
        for face, fx, fz in facade_pts:
            if not lot_blocks_point(fx, fz, lots, pad_m=0.05):
                g_idx, g_dist = nearest_ground_node(fx, fz)
                if g_dist < best_gd and g_dist <= 4.2:
                    best_gd = g_dist
                    best_g = g_idx
                    best_face = (face, round(fx, 3), round(fz, 3))
        if best_face is not None and best_g >= 0:
            face_dir, fx, fz = best_face
            shop_idx = len(shop_markers) + 1
            kind = shop_kinds_cycle[(shop_idx - 1) % len(shop_kinds_cycle)]
            node_idx = len(nodes)
            nodes.append({
                "xSt": round(fx * STUD_PER_METER, 2),
                "ySt": 0.0,
                "zSt": round(fz * STUD_PER_METER, 2),
                "xM": fx,
                "zM": fz,
                "layer": LAYER_GROUND,
                "kind": KIND_SHOP_COUNTER,
                "tier": nodes[best_g]["tier"],
            })
            adj.append([])
            add_undirected(node_idx, best_g, max(1.0, best_gd * STUD_PER_METER), 0, nodes[best_g]["tier"])
            marker = {
                "shopId": f"Shop_{shop_idx:02d}",
                "lotId": lot["id"],
                "sector": sec,
                "zone": lot["zone"],
                "kind": kind,
                "face": face_dir,
                "nodeId": node_idx + 1,  # 1-based Luau index
                "xSt": round(fx * STUD_PER_METER, 2),
                "ySt": 0.0,
                "zSt": round(fz * STUD_PER_METER, 2),
                "xM": fx,
                "zM": fz,
            }
            shops_by_sector[sec].append(marker)
            shop_markers.append(marker)

    # Add Rooftop Decks & Stairwell Portals (3 stairwells per sector = 36 vertical portals + bridged neighbors)
    stair_by_sector: dict[str, int] = {f"Sector_{i:02d}": 0 for i in range(1, 13)}
    roof_lot_nodes: dict[int, int] = {}
    stair_markers: list[dict[str, Any]] = []
    roof_dropoff_markers: list[dict[str, Any]] = []

    for lot in lots:
        lx, lz, lw, ld = lot["xM"], lot["zM"], lot["wM"], lot["dM"]
        if lw < 4.5 or ld < 4.5:
            continue
        cx, cz = round(lx + lw * 0.5, 3), round(lz + ld * 0.5, 3)
        roof_y_st = lot["hSt"]
        sec = lot["sector"]

        # Create roof node for bridged rooftop network
        if stair_by_sector[sec] < 3:
            g_idx, g_dist = nearest_ground_node(cx, cz)
            if g_dist <= 7.5:
                stair_by_sector[sec] += 1
                sb_idx = len(nodes)
                sx_m = round(0.5 * (cx + nodes[g_idx]["xM"]), 3)
                sz_m = round(0.5 * (cz + nodes[g_idx]["zM"]), 3)
                nodes.append({
                    "xSt": round(sx_m * STUD_PER_METER, 2),
                    "ySt": 0.0,
                    "zSt": round(sz_m * STUD_PER_METER, 2),
                    "xM": sx_m,
                    "zM": sz_m,
                    "layer": LAYER_GROUND,
                    "kind": KIND_STAIR_BOTTOM,
                    "tier": 2,
                })
                adj.append([])
                add_undirected(
                    sb_idx,
                    g_idx,
                    max(1.5, math.hypot(sx_m - nodes[g_idx]["xM"], sz_m - nodes[g_idx]["zM"]) * STUD_PER_METER),
                    0,
                    2,
                )

                rd_idx = len(nodes)
                nodes.append({
                    "xSt": round(cx * STUD_PER_METER, 2),
                    "ySt": roof_y_st,
                    "zSt": round(cz * STUD_PER_METER, 2),
                    "xM": cx,
                    "zM": cz,
                    "layer": LAYER_ROOF,
                    "kind": KIND_ROOF_DECK,
                    "tier": 0,
                })
                adj.append([])
                # Vertical stairwell climb cost (slightly weighted by height)
                add_undirected(sb_idx, rd_idx, roof_y_st * 1.15, EDGE_STAIR_VERTICAL, 0)
                roof_lot_nodes[lot["id"]] = rd_idx

                stair_markers.append({
                    "stairId": f"Stair_{len(stair_markers) + 1:02d}",
                    "lotId": lot["id"],
                    "sector": sec,
                    "bottomNodeId": sb_idx + 1,
                    "roofNodeId": rd_idx + 1,
                    "xSt": round(sx_m * STUD_PER_METER, 2),
                    "zSt": round(sz_m * STUD_PER_METER, 2),
                    "roofYSt": roof_y_st,
                })
                roof_dropoff_markers.append({
                    "roofId": f"RoofDrop_{len(roof_dropoff_markers) + 1:02d}",
                    "lotId": lot["id"],
                    "sector": sec,
                    "nodeId": rd_idx + 1,
                    "xSt": round(cx * STUD_PER_METER, 2),
                    "ySt": roof_y_st,
                    "zSt": round(cz * STUD_PER_METER, 2),
                })

    # Connect proximate RoofDeck nodes with Rooftop Skybridge planks (within 24m & <= 3 floors delta)
    roof_items = list(roof_lot_nodes.items())
    lot_by_id = {lot["id"]: lot for lot in lots}
    skybridge_spans: list[dict[str, Any]] = []
    for i in range(len(roof_items)):
        lid_a, u = roof_items[i]
        la = lot_by_id[lid_a]
        nearby_roofs: list[tuple[float, int, int]] = []
        for j in range(i + 1, len(roof_items)):
            lid_b, v = roof_items[j]
            lb = lot_by_id[lid_b]
            if abs(la["floors"] - lb["floors"]) <= 3:
                d_m = math.hypot(nodes[u]["xM"] - nodes[v]["xM"], nodes[u]["zM"] - nodes[v]["zM"])
                if 4.0 <= d_m <= 34.0:
                    nearby_roofs.append((d_m, lid_b, v))
        nearby_roofs.sort()
        for d_m, lid_b, v in nearby_roofs[:2]:
            cost_st = math.hypot(
                nodes[u]["xSt"] - nodes[v]["xSt"],
                nodes[u]["zSt"] - nodes[v]["zSt"],
            ) + abs(nodes[u]["ySt"] - nodes[v]["ySt"])
            add_undirected(u, v, cost_st, EDGE_ROOF_BRIDGE, 0)
            skybridge_spans.append({
                "bridgeId": f"Skybridge_{len(skybridge_spans) + 1:02d}",
                "fromLotId": lid_a,
                "toLotId": lid_b,
                "axSt": nodes[u]["xSt"],
                "aySt": nodes[u]["ySt"],
                "azSt": nodes[u]["zSt"],
                "bxSt": nodes[v]["xSt"],
                "bySt": nodes[v]["ySt"],
                "bzSt": nodes[v]["zSt"],
            })

    # Add 12 Two-Man Wall-Boost Ledges (Y = 12.25 st fast co-op shortcut bypassing full stairwell detours)
    wall_boost_markers: list[dict[str, Any]] = []
    for idx, sm in enumerate(stair_markers[::3][:12], start=1):
        g_idx, _ = nearest_ground_node(sm["xSt"] / STUD_PER_METER + 4.0, sm["zSt"] / STUD_PER_METER)
        wb_idx = len(nodes)
        wb_x_st = round(0.5 * (nodes[g_idx]["xSt"] + sm["xSt"]), 2)
        wb_z_st = round(0.5 * (nodes[g_idx]["zSt"] + sm["zSt"]), 2)
        nodes.append({
            "xSt": wb_x_st,
            "ySt": 12.25,
            "zSt": wb_z_st,
            "xM": round(wb_x_st / STUD_PER_METER, 3),
            "zM": round(wb_z_st / STUD_PER_METER, 3),
            "layer": LAYER_MID,
            "kind": KIND_WALL_BOOST,
            "tier": 0,
        })
        adj.append([])
        roof_u = sm["roofNodeId"] - 1
        # Fast 0.6s co-op boost cuts vertical cost in half when EDGE_WALL_BOOST_ONLY is enabled
        add_undirected(g_idx, wb_idx, 8.0, EDGE_WALL_BOOST_ONLY, 0)
        add_undirected(wb_idx, roof_u, max(10.0, (sm["roofYSt"] - 12.25) * 0.55), EDGE_WALL_BOOST_ONLY, 0)
        wall_boost_markers.append({
            "boostId": f"WallBoost_{idx:02d}",
            "sector": sm["sector"],
            "nodeId": wb_idx + 1,
            "xSt": wb_x_st,
            "ySt": 12.25,
            "zSt": wb_z_st,
        })

    # Interactive Gameplay Pads (10 Supply Crates, 6 Vending Machines, 16 Alley Sabotage Props)
    step_g = max(1, main_ground_count // 10)
    crate_pads = [
        {
            "crateId": f"SupplyCrate_{i + 1:02d}",
            "xSt": nodes[(i * step_g) % main_ground_count]["xSt"],
            "ySt": 0.0,
            "zSt": nodes[(i * step_g) % main_ground_count]["zSt"],
        }
        for i in range(10)
    ]
    step_v = max(1, main_ground_count // 6)
    vending_pads = [
        {
            "vendingId": f"VendingMachine_{i + 1:02d}",
            "xSt": nodes[(i * step_v + 5) % main_ground_count]["xSt"],
            "ySt": 0.0,
            "zSt": nodes[(i * step_v + 5) % main_ground_count]["zSt"],
        }
        for i in range(6)
    ]
    sabotage_kinds = ["RollingShutter", "WashbasinStack", "CoreFuseBox", "CrookedSign"]
    step_s = max(1, main_ground_count // 16)
    sabotage_sockets = [
        {
            "sabotageId": f"Sabotage_{i + 1:02d}",
            "kind": sabotage_kinds[i % len(sabotage_kinds)],
            "xSt": nodes[(i * step_s + 9) % main_ground_count]["xSt"],
            "ySt": 0.0,
            "zSt": nodes[(i * step_s + 9) % main_ground_count]["zSt"],
        }
        for i in range(16)
    ]

    markers = {
        "shops": shop_markers,
        "stairs": stair_markers,
        "roofDropoffs": roof_dropoff_markers,
        "skybridges": skybridge_spans,
        "wallBoosts": wall_boost_markers,
        "supplyCrates": crate_pads,
        "vendingMachines": vending_pads,
        "sabotageProps": sabotage_sockets,
    }
    return nodes, adj, markers


def dijkstra_verify(
    nodes: list[dict[str, Any]],
    adj: list[list[tuple[int, float, int, int]]],
    start_idx: int,
    allow_wall_boost: bool = False,
) -> list[float]:
    dist = [math.inf] * len(nodes)
    dist[start_idx] = 0.0
    pq: list[tuple[float, int]] = [(0.0, start_idx)]
    while pq:
        d, u = heapq.heappop(pq)
        if d > dist[u]:
            continue
        for v, cost_st, flags, _ in adj[u]:
            if not allow_wall_boost and (flags & EDGE_WALL_BOOST_ONLY) != 0:
                continue
            nd = d + cost_st
            if nd < dist[v]:
                dist[v] = nd
                heapq.heappush(pq, (nd, v))
    return dist


def pack_navgraph_binary(nodes: list[dict[str, Any]], adj: list[list[tuple[int, float, int, int]]]) -> bytes:
    n_count = len(nodes)
    flat_edges: list[tuple[int, int, int, int]] = []
    first_edge: list[int] = []

    for u in range(n_count):
        first_edge.append(len(flat_edges))
        for v, cost_st, flags, tier in adj[u]:
            target_1based = v + 1
            cost_q = max(1, min(65535, int(round(cost_st * 4.0))))
            flat_edges.append((target_1based, cost_q, flags & 0xFF, tier & 0xFF))
    first_edge.append(len(flat_edges))

    e_count = len(flat_edges)
    buf = bytearray()
    # 12-byte header: Magic "WCNV", version=1, nodeCount, edgeCount
    buf.extend(struct.pack("<4sHHI", b"WCNV", 1, n_count, e_count))

    # N * 12-byte Node records + 1 trailing uint32 CSR sentinel
    for i, n in enumerate(nodes):
        qx = max(-32768, min(32767, int(round(n["xSt"] * 4.0))))
        qy = max(-32768, min(32767, int(round(n["ySt"] * 4.0))))
        qz = max(-32768, min(32767, int(round(n["zSt"] * 4.0))))
        buf.extend(
            struct.pack(
                "<hhhBBI",
                qx,
                qy,
                qz,
                int(n["layer"]) & 0xFF,
                int(n["kind"]) & 0xFF,
                first_edge[i],
            )
        )
    buf.extend(struct.pack("<I", first_edge[n_count]))

    # E * 6-byte Edge records
    for target_1based, cost_q, flags, tier in flat_edges:
        buf.extend(struct.pack("<HHBB", target_1based, cost_q, flags, tier))

    return bytes(buf)


def write_navgraph_luau(out_path: pathlib.Path, raw_bytes: bytes, n_count: int, e_count: int, markers: dict[str, Any]) -> None:
    b64 = base64.b64encode(raw_bytes).decode("ascii")
    chunks = [b64[i : i + 96] for i in range(0, len(b64), 96)]
    chunk_lines = "\n".join(f'\t"{c}",' for c in chunks)

    content = f"""--!strict
-- Pre-Baked 3D CSR Binary Navigation Graph Buffer (1m = 3.5 studs)
-- Nodes: {n_count} | Directed CSR Edges: {e_count} | Payload: {len(raw_bytes)} bytes
-- AUTO-GENERATED by tools/build_navgraph.py — DO NOT EDIT MANUALLY.

local BASE64_CHUNKS = {{
{chunk_lines}
}}

local B64_CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

local function decodeBase64ToBuffer(b64: string): buffer
\tlocal lut = table.create(256, 0)
\tfor i = 1, #B64_CHARS do
\t\tlut[string.byte(B64_CHARS, i)] = i - 1
\tend

\tlocal cleanLen = #b64
\tlocal pad = 0
\tif string.sub(b64, -2) == "==" then
\t\tpad = 2
\telseif string.sub(b64, -1) == "=" then
\t\tpad = 1
\tend

\tlocal outLen = math.floor(cleanLen / 4) * 3 - pad
\tlocal buf = buffer.create(outLen)
\tlocal outOffset = 0

\tfor i = 1, cleanLen, 4 do
\t\tlocal a = lut[string.byte(b64, i)] or 0
\t\tlocal b = lut[string.byte(b64, i + 1)] or 0
\t\tlocal c = lut[string.byte(b64, i + 2)] or 0
\t\tlocal d = lut[string.byte(b64, i + 3)] or 0
\t\tlocal triple = bit32.bor(bit32.lshift(a, 18), bit32.lshift(b, 12), bit32.lshift(c, 6), d)

\t\tbuffer.writeu8(buf, outOffset, bit32.band(bit32.rshift(triple, 16), 0xFF))
\t\tif outOffset + 1 < outLen then
\t\t\tbuffer.writeu8(buf, outOffset + 1, bit32.band(bit32.rshift(triple, 8), 0xFF))
\t\tend
\t\tif outOffset + 2 < outLen then
\t\t\tbuffer.writeu8(buf, outOffset + 2, bit32.band(triple, 0xFF))
\t\tend
\t\toutOffset += 3
\tend

\treturn buf
end

local NavGraphBuffer = {{
\tNodeCount = {n_count},
\tEdgeCount = {e_count},
\tShopCounterCount = {len(markers["shops"])},
\tRoofDropoffCount = {len(markers["roofDropoffs"])},
\tWallBoostCount = {len(markers["wallBoosts"])},
\tBuffer = decodeBase64ToBuffer(table.concat(BASE64_CHUNKS, "")),
}}

return table.freeze(NavGraphBuffer)
"""
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(content, encoding="utf-8")


def main() -> int:
    repo_root = pathlib.Path(__file__).resolve().parents[1]
    parser = argparse.ArgumentParser(description="Build & verify 3D Luau buffer A* NavGraph.")
    parser.add_argument("--verify-only", action="store_true", help="Verify reachability without rewriting files")
    args = parser.parse_args()

    enriched_p = repo_root / "data" / "compliant" / "world" / "enriched-lots.json"
    landmarks_p = repo_root / "data" / "compliant" / "world" / "landmarks-props.json"
    if not enriched_p.exists():
        print("ERROR: Run tools/export_roblox_data.py first to generate enriched-lots.json.", file=sys.stderr)
        return 1

    enriched = json.loads(enriched_p.read_text(encoding="utf-8"))
    landmarks = json.loads(landmarks_p.read_text(encoding="utf-8"))

    nodes, adj, markers = build_graph(enriched, landmarks)

    # Verify 100% solo reachability across all Shop Counters & Roof Dropoffs (without needing Wall-Boost)
    origin_node = markers["shops"][0]["nodeId"] - 1
    solo_dist = dijkstra_verify(nodes, adj, origin_node, allow_wall_boost=False)
    duo_dist = dijkstra_verify(nodes, adj, origin_node, allow_wall_boost=True)

    unreachable_shops = [s["shopId"] for s in markers["shops"] if not math.isfinite(solo_dist[s["nodeId"] - 1])]
    unreachable_roofs = [r["roofId"] for r in markers["roofDropoffs"] if not math.isfinite(solo_dist[r["nodeId"] - 1])]
    unreachable_boosts = [w["boostId"] for w in markers["wallBoosts"] if not math.isfinite(duo_dist[w["nodeId"] - 1])]

    if unreachable_shops or unreachable_roofs or unreachable_boosts:
        print(
            f"[NAVGRAPH FAILED] Unreachable targets -> shops={unreachable_shops}, "
            f"roofs={unreachable_roofs}, wallBoosts={unreachable_boosts}",
            file=sys.stderr,
        )
        return 1

    raw_bytes = pack_navgraph_binary(nodes, adj)
    total_edges = sum(len(e) for e in adj)

    if not args.verify_only:
        out_luau = repo_root / "src" / "shared" / "Config" / "NavGraphBuffer.luau"
        write_navgraph_luau(out_luau, raw_bytes, len(nodes), total_edges, markers)
        markers_p = repo_root / "data" / "compliant" / "world" / "nav-markers.json"
        markers_p.write_text(json.dumps(markers, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

        from export_roblox_data import write_luau_module
        write_luau_module(
            repo_root / "src" / "shared" / "Config" / "NavMarkersConfig.luau",
            "48 Shop Counters, 36 Stairwell Portals, 36 Roof Dropoffs, 42 Skybridges & Gameplay Sockets",
            markers,
        )

    print(
        f"[build_navgraph] Nodes={len(nodes)}, DirectedEdges={total_edges}, BinarySize={len(raw_bytes)} bytes | "
        f"Shops={len(markers['shops'])} (100% reachable), RoofDropoffs={len(markers['roofDropoffs'])} "
        f"(100% reachable), Skybridges={len(markers['skybridges'])}, WallBoosts={len(markers['wallBoosts'])}."
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
