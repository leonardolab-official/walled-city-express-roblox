# 城寨快遞 — Walled City Express (Roblox Edition)

![Walled City Express — Polished 1987 HK Bent-Glass Neon HUD & 70/30 City of Darkness Gameplay](./docs/assets/04_hk_neon_hud_gameplay.jpg)

A **1–8 player Roblox multiplayer social delivery race, street-sabotage & vertical-relay game** set inside a 100% layout-accurate **1987 Kowloon Walled City** (`1 m = 3.5 studs`), pairing a **70% Gritty Kowloon PBR / 30% Andy Seto *City of Darkness (`司徒劍僑《九龍城寨》`)* Painterly Manhua** 3D pipeline with a **Polished 1987 Hong Kong Hand-Bent Glass Neon & Wrought-Iron Signbox UI**.

- **Master Design, 3D Pipeline & 7-Phase PM Blueprint (`v1.5`):** [`docs/MASTER_PLAN.md`](./docs/MASTER_PLAN.md)

---

## Local Quickstart (Roblox Studio + Rojo 7 + Blender 4.x)

### 1. Clone & Install Roblox CLI Tools
```bash
git clone https://github.com/leonardolab-official/walled-city-express-roblox.git
cd walled-city-express-roblox
rokit install   # Installs Rojo 7.4.4, Selene 0.27.1, StyLua 2.0.2
```

### 2. Instant Playtest in Roblox Studio (289-Lot Greybox)
1. Double-click **[`places/WalledCity_Greybox.rbxlx`](./places/WalledCity_Greybox.rbxlx)** to open the turnkey 289-lot Walled City Greybox (`12` Streaming Sectors, beveled `CollisionShell`, Hero Landmarks, `42` Rooftop Skybridges, `48` Shop Counters, Crates, Vending Machines, Sabotage Props, and `12` Two-Man Wall-Boost Ledges).
2. Start the Rojo sync server in your local terminal:
   ```bash
   rojo serve
   ```
3. In Roblox Studio, open the **Rojo** plugin panel → click **Connect** (`localhost:34872`) → press **Play (`F5`)** (or start a **2–4 Player Local Server** under the *Test* tab)!
4. **Live Gameplay & Controls Ready (`Phases 0–2 — Gate M2`):**
   - **15s 3-Mode HK Neon Ballot (`MatchModalsUI`):** Vote between **街頭爭霸 Turf Scramble (FFA)**, **4v4 街坊接力 Syndicate Relay** (with `好友同隊 Keep Friends Together`), and **啟德趕貨 Co-Op Kai Tak Rush** (with `35 s` `"On Tea Break" 🍵` AFK detection & dynamic Co-Op quota scaling), followed by the **15s Red→Amber→Jade Tri-Tube Shift Ledger (`收工結算單`)**.
   - **1-Player Cold-Start AI Courier Rivals (`AICourierController`):** Solo servers automatically spawn **細郭 Little Kwok**, **梅姐 Auntie May**, and **阿標 Ah Piu** navigating real streets & rooftop skybridges via 3D A* and hot-swapping out when real players join.
   - **Competitive Order-Snatching (`[Q]` Dibs Bell + `1.6 s` Counter Showdowns):**
     - `60 s` rotating **Hot-Street Rush Waves (`🔥`)** concentrate `60%` of high-tier spawns and highlight the active Rush Sector on the 3D Radar.
     - **`45-Stud` Rival Convergence Alert (`對手迫近`)** lights up in Cinnabar Vermilion when a rival closes in on your target counter.
     - Press **`[Q]`** (`🔔` on mobile) within `25 studs` to **Call Dibs (`2.5 s`)** — or contest a rival's Dibs to trigger a **`1.6 s` Dual-Tube Bell-Mash Counter Showdown (`"搶!"`)** (`+15%` winner burst; `+$10` + `+20%` rebound sprint consolation for runner-up!).
   - **Core Traversal & 3-Slot Loop:** `WASD` + `Left Shift` Sprint (`18 → 26 studs/s`), `[F]` `0.35 s` hold Claim, `[F]` tap Deliver, `[E]` Stairwell Rooftop Portals, `6.6 Hz` A* chevron, `10 Hz` Stone-on-Soot 3D `ViewportFrame` Radar (with Rival & `👑` Leader Pips), and `<= 6`-shadow `FutureLightPooler`.

### 3. Open, Bake & Export the 289-Lot City & Props in Blender 4.x
1. Open **Blender 4.x** → *Scripting* workspace → run [`tools/blender_build_city_layout.py`](./tools/blender_build_city_layout.py):
   ```bash
   blender --background --python tools/blender_build_city_layout.py -- --save places/WalledCity_Blockout.blend
   ```
2. **Phase 1A Kwong Ming Vertical Slice & 8 Core Trim Sheets:** Run [`tools/blender_vertical_slice_setup.py`](./tools/blender_vertical_slice_setup.py) (`TRIM_01..08` + `-- --bake-trims`).
3. **Phase 2A Remaining 6 Trim Sheets (`14` Total), Modular Kits, `KCB` Fleet & 22 Micro-Rimmed Parcels:** Run [`tools/blender_modular_kits_and_props.py`](./tools/blender_modular_kits_and_props.py) (add `-- --export-props` to batch-export FBX kits/fleet/parcels).
4. **12-Sector Super-Mesh Export:** Run [`tools/blender_export_sectors.py`](./tools/blender_export_sectors.py) to merge static meshes by `(Sector_ID, Material)` into `blender_exports/Sector_01..12.fbx` (`< 180` total static `MeshPart`s).

---

## Repository Structure (`Phases 0–2 — Gate M2 Complete`)

| Path | Purpose |
| :--- | :--- |
| [`docs/MASTER_PLAN.md`](./docs/MASTER_PLAN.md) | Complete `v1.5` Master Game Design, *City of Darkness* 3D Spec, HK Neon UI Spec & 16-Week PM Build Plan + `docs/assets/*.jpg` concept art. |
| [`default.project.json`](./default.project.json) | Rojo 7 project mapping `src/shared`, `src/server`, and `src/client`. |
| [`places/WalledCity_Greybox.rbxlx`](./places/WalledCity_Greybox.rbxlx) | Turnkey 289-Lot Roblox Studio place file (`806` parts, Kwong Ming neon signs & mirror puddles, `Future` `ShadowSoftness = 0.18`, `StreamingTargetRadius = 1024`). |
| [`src/shared/`](./src/shared) | `--!strict` Luau `Constants`, `Types`, `NavGraphPathfinder` (`< 0.2 ms` binary `buffer` 3D A*), and auto-generated compliant `Config/*.luau` modules. |
| [`src/server/`](./src/server) | `MatchManager` (3-Mode Ballot, Rush Waves, AFK Quota Scaling, Late-Join Pack), `OrderManager` (Dibs & `1.6 s` Showdowns), `AICourierController` (3 A* NPC Rivals), & 19-group `CollisionGroupService`. |
| [`src/client/`](./src/client) | `MatchModalsUI` (Mode Ballot + Tri-Tube Shift Ledger), `ShowdownAndDibsUI` (`[Q]` Bell, Rival Alert, Showdown Bar), `ArchitecturalRadar`, `PromptArbiter`, `GuidanceController`, `FutureLightPooler`, `SmartAlleyCam`, `HKNeonTheme`. |
| [`data/compliant/`](./data/compliant) | Sanitized standalone JSON data snapshot + `Localization_EN_ZH_JA.csv` (`202` rows ready for Roblox `LocalizationTable` import). |
| [`tools/`](./tools) | `export_roblox_data.py`, `build_navgraph.py`, `build_studio_greybox.py`, `blender_build_city_layout.py`, `blender_vertical_slice_setup.py`, `blender_modular_kits_and_props.py`, `blender_export_sectors.py`. |

---

## Re-Running Pipeline & Compliance Checks Locally
```bash
python3 tools/export_roblox_data.py --from-compliant --check
python3 tools/build_navgraph.py --verify-only
python3 tools/build_studio_greybox.py --verify-only
```
