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
4. **Live Gameplay & Controls Ready (`Phase 1 — Gate M1`):**
   - `WASD` + `Left Shift` Sprint (`18 → 26 studs/s`, `70° → 78°` Smart Alley Cam FOV, narrow-alley shoulder offset framing & mobile auto-sprint).
   - **6-Priority Single-Prompt Arbiter (`[F]` / `[E]` or Mobile Tap Plate):**
     - Hold `[F]` (`0.35 s` neon filament bar) at glowing shop counters to **Claim Orders** (`●` Green, `◆` Yellow, `▲天台` Red Rooftop, `★御宴` Golden VIP) into your **3-Slot Order Board** (`1.0× / 1.25× / 1.55×` stack multiplier, `☔` Monsoon Rain Bleed when unsheltered, `3.5×` hard payout cap, `+$50` Rookie First-Delivery Bonus).
     - Tap `[F]` at your highlighted destination pillar to **Deliver** (`"送!"` dry-brush slash + `+HK$` Amber Purse burst & live leaderboard update).
     - Tap `[E]` at Amber **Stairwell Portals (`Stair_01..36`)** to shortcut between Ground Alleys and the `10–14F` **Rooftop Skybridges**.
   - **`6.6 Hz` Overhead Neon A\* Chevron & Architectural Stone-on-Soot `ViewportFrame` Radar (`#map-dock`):** Real-time 3D rotating `#090807` / `#c4b8a6` architectural radar with pooled `#3dff88` A* route tubes and zero Fog-of-War.
   - **Client `Future` Shadow-Light Pooler (`<= 6` shadows within `90 studs`)** + `+0.05 stud` Mirror Puddle Overlays & 2-layer `SurfaceGui` (`Brightness = 2.4`) HK Neon Shop Signs along **Kwong Ming St × Tung Tau Tsuen Rd**.

### 3. Open, Bake & Export the 289-Lot City in Blender 4.x
1. Open **Blender 4.x** → *Scripting* workspace → run [`tools/blender_build_city_layout.py`](./tools/blender_build_city_layout.py) (or via CLI):
   ```bash
   blender --background --python tools/blender_build_city_layout.py -- --save places/WalledCity_Blockout.blend
   ```
2. **Phase 1A Kwong Ming Vertical Slice & 8 Core Trim Sheets:** Run [`tools/blender_vertical_slice_setup.py`](./tools/blender_vertical_slice_setup.py) to generate `TRIM_01..TRIM_08`, isolate the **Kwong Ming St × Tung Tau Tsuen Rd** vertical slice + mirror puddles, and optionally bake `2048 → 1024 px` lossless `.png` PBR maps (`-- --bake-trims`).
3. When ready to export modeled geometry to Roblox Studio, run [`tools/blender_export_sectors.py`](./tools/blender_export_sectors.py) to merge static meshes by `(Sector_ID, Material)` into `blender_exports/Sector_01..12.fbx` (`< 180` total static `MeshPart`s, well under the `< 1,200` mobile part budget).

---

## Repository Structure (`Phase 0 + Phase 1 Core Complete`)

| Path | Purpose |
| :--- | :--- |
| [`docs/MASTER_PLAN.md`](./docs/MASTER_PLAN.md) | Complete `v1.5` Master Game Design, *City of Darkness* 3D Spec, HK Neon UI Spec & 16-Week PM Build Plan + `docs/assets/*.jpg` concept art. |
| [`default.project.json`](./default.project.json) | Rojo 7 project mapping `src/shared`, `src/server`, and `src/client`. |
| [`places/WalledCity_Greybox.rbxlx`](./places/WalledCity_Greybox.rbxlx) | Turnkey 289-Lot Roblox Studio place file (`806` parts, Kwong Ming neon signs & mirror puddles, `Future` `ShadowSoftness = 0.18`, `StreamingTargetRadius = 1024`). |
| [`src/shared/`](./src/shared) | `--!strict` Luau `Constants`, `Types`, `NavGraphPathfinder` (`< 0.2 ms` binary `buffer` 3D A*), and auto-generated compliant `Config/*.luau` modules (`NavMarkersConfig.luau`). |
| [`src/server/`](./src/server) | `OrderManager` (`10 Hz` 3-slot delivery engine, rain bleed, `3.5×` cap, stairwell portals) & 19-group `CollisionGroupService` + 3D visual parcel carry stack. |
| [`src/client/`](./src/client) | `SmartAlleyCam`, `FutureLightPooler` (`<= 6` shadows), `PromptArbiter` (6-priority single prompt), `GuidanceController` (`6.6 Hz` A* arrow), `ArchitecturalRadar` (`10 Hz` 3D `ViewportFrame`), and `HKNeonTheme` HUD. |
| [`data/compliant/`](./data/compliant) | Sanitized standalone JSON data snapshot + `Localization_EN_ZH_JA.csv` (`202` rows ready for Roblox `LocalizationTable` import). |
| [`tools/`](./tools) | `export_roblox_data.py`, `build_navgraph.py`, `build_studio_greybox.py`, `blender_build_city_layout.py`, `blender_vertical_slice_setup.py`, `blender_export_sectors.py`. |

---

## Re-Running Pipeline & Compliance Checks Locally
```bash
python3 tools/export_roblox_data.py --from-compliant --check
python3 tools/build_navgraph.py --verify-only
python3 tools/build_studio_greybox.py --verify-only
```
