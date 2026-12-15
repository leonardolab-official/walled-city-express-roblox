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
4. **Live Gameplay & Controls Ready (`Phases 0–5 — Gate M5 Closed Beta`):**
   - **30-Second Non-Blocking Rookie FTUE (`FTUEController`):** First-time couriers (`FTUECompleted == false`) get an immediate **Amber-Gold `#ffc56a` Neon Floor Guide Ribbon (`Beam`)** leading straight to a nearby Green alley slip and its dropoff counter, culminating in the **`+$50` Rookie First-Delivery Bonus (`"利是!"`)** and `"FirstDelivery"` Badge!
   - **15s 3-Mode HK Neon Ballot & 20s Rooftop Podium + 5 Superlative Plaques (`MatchModalsUI` + `PodiumAndCosmeticShopUI`):**
     - Vote between **街頭爭霸 Turf Scramble (FFA)**, **4v4 街坊接力 Syndicate Relay** (`好友同隊 Keep Friends Together`), and **啟德趕貨 Co-Op Kai Tak Rush** (`35 s` `"On Tea Break" 🍵` AFK scaling).
     - Shift end triggers a **20s Rooftop Podium Stage** (`1st / 2nd / 3rd` plinths above Yamen), **5 Superlative Neon Plaques (`+50 🪙` each: `🏆 城寨送貨王`, `😈 光明街整蠱王`, `🤝 黃金義氣拍檔`, `🧈 滑手蝦碌王`, `🦅 天台飛躍王`)**, and the **Red→Amber→Jade Tri-Tube Shift Ledger (`收工結算單`)** settling `🪙 Meta Coins` (`+10%..+30%` Friend Squad Bonus).
   - **`PolicyService` 100% Deterministic HK Neon Cosmetic Stall (`[B]` / `🛍️ 百貨`) & `ProfileStore` Session-Locked Persistence (`MetaProgressionService`):**
     - Press **`[B]`** (`🛍️`) anytime to browse `12` direct-buy 1987 HK cosmetics (`Tiers 1–3`, **zero RNG / zero lootboxes / zero P2W stat boosts**), `3` ethical Gamepasses, and **`10` `BadgeService` Milestones** (`🏅 成就解鎖` neon toasts), plus 2 physical **Yamen Courtyard Split-Flap `OrderedDataStore` Leaderboards** and `212`-entry **`EN`/`ZH-HK`/`JA` `LocalizationTable`** (`[V]` toggles the `#crt` wet-glass edge vignette).
   - **1-Player Cold-Start AI Courier Rivals (`AICourierController`):** Solo servers spawn **細郭 Little Kwok**, **梅姐 Auntie May**, and **阿標 Ah Piu** navigating real streets & rooftop skybridges via 3D A* and responding to `[C]` Callout Wheel handoffs.
   - **Competitive Order-Snatching (`[Q]` Dibs Bell + `1.6 s` Counter Showdowns):** `60 s` **Hot-Street Rush Waves (`🔥`)**, `45-Stud` Vermilion Rival Closing alert, and `[Q]` (`🔔`) `25-stud` Dibs / `1.6 s` Dual-Tube Bell-Mash Showdowns (`"搶!"`).
   - **Social Mischief & Alley Sabotage (`GadgetAndPrankService`):** `10` Supply Crates, `6` `[1]..[4]` Cash Vending Strips, `[R]` (`⚡`) 19-group pranks/utilities, `16` `[E]` Alley Sabotage Props, `★` Golden VIP Intercepts (`"截!"`), and `👑` Leader Heat.
   - **Brotherhood Relays, Clutch Saves, Wall Boosts, Shared Umbrella & Tandems (`RelayAndTandemService`):** `[G]` (`📦`) `28-stud` parabolic lobs (**Win-Win `85%` FFA Split**), `0.9 s` `[E]` Mid-Air Clutch Saves (`"救!"`), `12` Wall-Boost Ledges (`"托!"`), `[U]` (`☂️`) `6-Stud` Shared Monsoon Umbrella, and `👥` Heavy Tandem Crates (`[T]` `+20%` Sync Sprint).
   - **Living 1987 Kowloon Atmosphere, `BulkMoveTo` Crowds/`KCB` Fleet & New Audio API (`Phase 4 Alpha`):** 24h diurnal & 4-weather monsoon sync, `SHOP_HOURS` animated shutters/steam, `32` `BulkMoveTo` citizens + `KCB` fleet + Kai Tak 747 flyovers, `LowPass` shelter-muffled rain, and `[C]` 6-phrase trilingual Callout Wheel.

### 3. Open, Bake & Mount the 289-Lot City & Props in Blender 4.x / Studio
1. Open **Blender 4.x** → *Scripting* workspace → run [`tools/blender_build_city_layout.py`](./tools/blender_build_city_layout.py):
   ```bash
   blender --background --python tools/blender_build_city_layout.py -- --save places/WalledCity_Blockout.blend
   ```
2. **Phase 1A Kwong Ming Vertical Slice & 8 Core Trim Sheets:** Run [`tools/blender_vertical_slice_setup.py`](./tools/blender_vertical_slice_setup.py) (`TRIM_01..08` + `-- --bake-trims`).
3. **Phase 2A Remaining 6 Trim Sheets (`14` Total), Modular Kits, `KCB` Fleet & 22 Micro-Rimmed Parcels:** Run [`tools/blender_modular_kits_and_props.py`](./tools/blender_modular_kits_and_props.py) (`-- --export-props`).
4. **Phase 3A/4A Clearance Sync, 12-Sector Super-Mesh Bake & Live World Swap:** Run [`tools/blender_sync_clearances_and_bake.py`](./tools/blender_sync_clearances_and_bake.py) (`-- --export-fbx`) and drop exported `Sector_01..12` FBX meshes into `Workspace.ProductionSuperMeshes` (`SectorAndShopWorldController` automatically hides Greybox blocks per sector while preserving `CollisionShell`; verified via [`tools/mount_supermeshes_to_place.py`](./tools/mount_supermeshes_to_place.py)).

---

## Repository Structure (`Phases 0–5 — Gate M5 Closed Beta Complete`)

| Path | Purpose |
| :--- | :--- |
| [`docs/MASTER_PLAN.md`](./docs/MASTER_PLAN.md) | Complete `v1.5` Master Game Design, *City of Darkness* 3D Spec, HK Neon UI Spec & 16-Week PM Build Plan + `docs/assets/*.jpg` concept art. |
| [`default.project.json`](./default.project.json) | Rojo 7 project mapping `src/shared`, `src/server`, and `src/client`. |
| [`places/WalledCity_Greybox.rbxlx`](./places/WalledCity_Greybox.rbxlx) | Turnkey 289-Lot Roblox Studio place file (`806` greybox / `687` full Alpha runtime parts, `Future` `ShadowSoftness = 0.18`, `StreamingTargetRadius = 1024`). |
| [`src/shared/`](./src/shared) | `--!strict` Luau `Constants`, `Types`, `CosmeticCatalogConfig` (`12` direct-buy cosmetics, `3` zero-P2W passes, `10` badges), `NavGraphPathfinder`, and `6` auto-generated `Config/*.luau` modules (including `212`-entry `LocalizationConfig`). |
| [`src/server/`](./src/server) | `MetaProgressionService` (`ProfileStore` session locks, `PolicyService` direct shop, `OrderedDataStore` split-flap boards, `10` badges, `+10%..+30%` Friend Bonus), `TelemetryAndLocalizationService` (`LocalizationTable` + `9` `AnalyticsService` funnels), `WorldClockService`, `MatchManager`, `OrderManager`, `GadgetAndPrankService`, `RelayAndTandemService`, `AICourierController`, & `CollisionGroupService`. |
| [`src/client/`](./src/client) | `FTUEController` (30s Amber Guide Ribbon), `PodiumAndCosmeticShopUI` (Rooftop Podium, 5 Superlative Plaques, `[B]` Cosmetic Stall, Badge Toast, FPS Reporter), `HKNeonTheme` (3-layer neon tubes, brass fillets, ghost filaments, `[V]` `#crt` vignette), `SectorAndShopWorldController`, `AtmosphereController`, `AmbientTrafficAndCrowdSim`, `AudioAndVoiceController`, `CalloutWheelUI`, `MatchModalsUI`, `ShowdownAndDibsUI`, `GadgetAndVendingUI`, `RelayAndTandemUI`, `PromptArbiter`, `ArchitecturalRadar`, `GuidanceController`, `FutureLightPooler`, `SmartAlleyCam`. |
| [`data/compliant/`](./data/compliant) | Sanitized standalone JSON data snapshot + `Localization_EN_ZH_JA.csv` (`212` trilingual rows). |
| [`tools/`](./tools) | `export_roblox_data.py`, `build_navgraph.py`, `build_studio_greybox.py`, `blender_build_city_layout.py`, `blender_vertical_slice_setup.py`, `blender_modular_kits_and_props.py`, `blender_export_sectors.py`, `blender_sync_clearances_and_bake.py`, `mount_supermeshes_to_place.py`, `audit_phase5_compliance_and_persistence.py`. |

---

## Re-Running Pipeline & Compliance Checks Locally
```bash
python3 tools/export_roblox_data.py --from-compliant --check
python3 tools/build_navgraph.py --verify-only
python3 tools/build_studio_greybox.py --verify-only
python3 tools/blender_sync_clearances_and_bake.py --verify-only
python3 tools/mount_supermeshes_to_place.py --verify-only
python3 tools/audit_phase5_compliance_and_persistence.py --verify-only
```
