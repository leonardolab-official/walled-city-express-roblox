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
4. **Controls Ready in Phase 0:**
   - `WASD` + `Left Shift` Sprint (`18 → 26 studs/s` with `70° → 78°` Smart Alley Cam FOV & mobile auto-sprint)
   - Live **1987 HK Bent-Glass Neon HUD Shell** (`#120806` iron signboxes, `#3dff88` Jade Argon Shift Clock, `#ffc56a` Amber Purse, `50Hz` starter-switch ignition flicker, and live `天台` / street readout)
   - **Reset Character** overridden to a safe **Alley Unstuck Teleport** (snaps to nearest pre-baked A* node without losing cash/streaks).

### 3. Open & Export the 289-Lot City in Blender 4.x
1. Open **Blender 4.x** → switch to the **Scripting** workspace → open [`tools/blender_build_city_layout.py`](./tools/blender_build_city_layout.py) → click **Run Script** (or via CLI):
   ```bash
   blender --background --python tools/blender_build_city_layout.py -- --save places/WalledCity_Blockout.blend
   ```
   This automatically creates:
   - The **`NG_CityOfDarkness_PBR`** Cycles shader node group (`70/30` mineral gouache wash, `62%` `Multiply` charcoal-umber cavity nib lines, `AO < 0.32` micro-hatching, humid `0.38–0.84` concrete roughness, zero pop-art halftones).
   - **`MAT_SootMirrorPuddle_003`** (`Roughness = 0.03` mirror puddle overlay shader).
   - All **289 lots** organized into `CitySectors/Sector_01..Sector_12` with non-destructive `1.5 cm` `Bevel` + `Weighted Normal` modifiers, `HeroLandmarks`, non-rendering `AlleyClearanceCages_NoExport`, and `GameplaySockets_NoExport`.
2. When ready to export modeled geometry to Roblox Studio, run [`tools/blender_export_sectors.py`](./tools/blender_export_sectors.py) to merge static meshes by `(Sector_ID, Material)` into `blender_exports/Sector_01..12.fbx` (`< 180` total static `MeshPart`s, well under the `< 1,200` mobile part budget).

---

## Repository Structure (`Phase 0 — Gate M0 Complete`)

| Path | Purpose |
| :--- | :--- |
| [`docs/MASTER_PLAN.md`](./docs/MASTER_PLAN.md) | Complete `v1.5` Master Game Design, *City of Darkness* 3D Spec, HK Neon UI Spec & 16-Week PM Build Plan + `docs/assets/*.jpg` concept art. |
| [`default.project.json`](./default.project.json) | Rojo 7 project mapping `src/shared`, `src/server`, and `src/client`. |
| [`places/WalledCity_Greybox.rbxlx`](./places/WalledCity_Greybox.rbxlx) | Turnkey 289-Lot Roblox Studio place file (`756` parts, `Future` `ShadowSoftness = 0.18` lighting, `StreamingTargetRadius = 1024`). |
| [`src/shared/`](./src/shared) | `--!strict` Luau `Constants`, `Types`, `NavGraphPathfinder` (`< 0.2 ms` binary `buffer` 3D A*), and auto-generated compliant `Config/*.luau` modules. |
| [`src/server/`](./src/server) | Server bootstrap & 19-group `PhysicsService` collision matrix (`Runner_1..8 × Hazard_1..8`, zero friendly-fire / zero doorway blocking). |
| [`src/client/`](./src/client) | Client bootstrap, `SmartAlleyCam` (`FOV 70°→78°` + safe Unstuck), and `HKNeonTheme` (`#120806` wrought-iron & 3-layer bent-glass neon UI). |
| [`data/compliant/`](./data/compliant) | Sanitized standalone JSON data snapshot + `Localization_EN_ZH_JA.csv` (`202` rows ready for Roblox `LocalizationTable` import). |
| [`tools/`](./tools) | `export_roblox_data.py` (11-item compliance & zero-PII linter), `build_navgraph.py` (`2,617` nodes / `15,912` edges, `100%` reachability), `build_studio_greybox.py`, `blender_build_city_layout.py`, `blender_export_sectors.py`. |

---

## Re-Running Pipeline & Compliance Checks Locally
```bash
python3 tools/export_roblox_data.py --from-compliant --check
python3 tools/build_navgraph.py --verify-only
python3 tools/build_studio_greybox.py --verify-only
```
