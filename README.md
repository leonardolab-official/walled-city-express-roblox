# 城寨快遞 — Walled City Express (Roblox Edition)

![Walled City Express — Polished 1987 HK Bent-Glass Neon HUD & 70/30 City of Darkness Gameplay](./docs/assets/04_hk_neon_hud_gameplay.jpg)

A **1–8 player Roblox multiplayer social delivery race, street-sabotage & vertical-relay game** set inside a 100% layout-accurate **1987 Kowloon Walled City** (`1 m = 3.5 studs`), pairing a **70% Gritty Kowloon PBR / 30% Andy Seto *City of Darkness (`司徒劍僑《九龍城寨》`)* Painterly Manhua** 3D pipeline with a **Polished 1987 Hong Kong Hand-Bent Glass Neon & Wrought-Iron Signbox UI**.

- **Master Design, 3D Pipeline & 7-Phase PM Blueprint (`v1.5` — All 7 Phases / Gates `M0–M6` Complete):** [`docs/MASTER_PLAN.md`](./docs/MASTER_PLAN.md)

---

## Local Quickstart (Roblox Studio + Rojo 7 + Blender 4.x)

### 1. Clone & Install Roblox CLI Tools
```bash
git clone https://github.com/leonardolab-official/walled-city-express-roblox.git
cd walled-city-express-roblox
rokit install   # Installs Rojo 7.8.1 (MessagePack protocol v5), Selene 0.27.1, StyLua 2.0.2
rojo --version  # Verify output is "Rojo 7.8.1" to match the Roblox Creator Store Studio plugin!
```

### 2. Instant Playtest in Roblox Studio (289-Lot Greybox — Standalone or Live Rojo Sync)
1. Double-click **[`places/WalledCity_Greybox.rbxlx`](./places/WalledCity_Greybox.rbxlx)** to open the turnkey 289-lot Walled City Greybox (`12` Streaming Sectors, beveled `CollisionShell`, Hero Landmarks, `42` Rooftop Skybridges, `48` Shop Counters, Crates, Vending Machines, Sabotage Props, `12` Two-Man Wall-Boost Ledges, **and all `44` `Shared`/`Server`/`Client` Luau scripts pre-baked inside** — you can press **`F5` Play** immediately even without starting Rojo!).
2. *(Optional — for live code hot-reloading while editing `src/*.luau`):* Start the Rojo `7.8.1` sync server in your local terminal:
   ```bash
   rojo serve
   ```
3. In Roblox Studio, open the **Rojo** plugin panel → click **Connect** (`localhost:34872`) → press **Play (`F5`)** (or start a **2–4 Player Local Server** under the *Test* tab)!
4. **Live Gameplay & Controls Ready (`Phases 0–6 — Gate M6 Global Launch Ready`):**
   - **30-Second Non-Blocking FTUE ("Rookie First Run" — `FTUEController`):** First-time couriers (`LifetimeDeliveries == 0`) get a live Amber-Gold `#ffc56a` Floor Guide Ribbon (`Beam`) leading straight to a guaranteed nearby Green errand (`<= 95 studs`, `+$50` Rookie Bonus + `新丁開張` Badge) with zero blocking text popups.
   - **15s 3-Mode HK Neon Ballot & 20s Rooftop Podium Ceremony (`MatchModalsUI`):** Vote between **街頭爭霸 Turf Scramble (FFA)**, **4v4 街坊接力 Syndicate Relay** (`好友同隊 Keep Friends Together`), and **啟德趕貨 Co-Op Kai Tak Rush** (`35 s` `"On Tea Break" 🍵` dynamic quota scaling), followed by the **20s 3D Rooftop Podium Ceremony (`Y = 128 studs`)**, **5 Glowing Superlative Neon Plaques (`+🪙50` each)**, and **Red→Amber→Jade Tri-Tube Shift Ledger (`收工結算單`)** + `#crt` Wet-Glass Noir Vignette toggle (`🎞️暗角`).
   - **100% Deterministic Kowloon Cosmetic Stall (`[B]`) & Session-Locked Meta (`ProfileAndShopService` + `CosmeticShopUI`):**
     - Press **`[B]`** (`👕 士多`) to browse **12 direct-buy 1987 HK outfits, umbrellas, brass bells & parcel wraps** (`$400–$4,900`, `0%` RNG / `0%` paid lootboxes, `PolicyService`-verified) on a live 3D `ViewportFrame` courier mannequin turntable, plus **2 Zero-P2W Gamepasses** (`VIPCourierPack`, `PrivateServerPartyHost`).
     - Atomic `ProfileStore`-pattern session locking (`UpdateAsync` + `ActiveSessionJobId` + `game:BindToClose`), **`SocialService` `+10%..+30%` Friend Squad Meta-Coin Bonus**, physical 3D **Yamen Courtyard `OrderedDataStore` Split-Flap Boards**, **10 Milestone Badges**, **211-row `EN`/`ZH`/`JA` `LocalizationTable`**, and **9 `AnalyticsService` telemetry funnels**.
   - **1-Player Cold-Start AI Courier Rivals (`AICourierController`):** Solo servers automatically spawn **細郭 Little Kwok**, **梅姐 Auntie May**, and **阿標 Ah Piu** navigating real streets & rooftop skybridges via 3D A* and hot-swapping out when real players join.
   - **Competitive Order-Snatching (`[Q]` Dibs Bell + `1.6 s` Counter Showdowns):**
     - `60 s` rotating **Hot-Street Rush Waves (`🔥`)** concentrate `60%` of high-tier spawns and highlight the active Rush Sector on the 3D Radar.
     - **`45-Stud` Rival Convergence Alert (`對手迫近`)** lights up in Cinnabar Vermilion when a rival closes in on your target counter.
     - Press **`[Q]`** (`🔔` on mobile) within `25 studs` to **Call Dibs (`2.5 s`)** — or contest a rival's Dibs to trigger a **`1.6 s` Dual-Tube Bell-Mash Counter Showdown (`"搶!"`)** (`+15%` winner burst; `+$10` + `+20%` rebound sprint consolation for runner-up; `+0.25 s` `250 ms`-ping settlement fairness!).
   - **Social Mischief, Hybrid Crates/Vending & Alley Sabotage (`GadgetAndPrankService`):**
     - Run through **`10` Supply Crates** for free mode-filtered gadgets or walk within `11.5 studs` of **`6` Cash Vending Machines** to auto-slide the Amber `#ffc56a` **`[1]..[4]` Quick-Buy Strip** (`-20%` Underdog Discount in 4v4).
     - Press **`[R]`** (`⚡` on mobile) to deploy 19-group `PhysicsService` pranks (**Bamboo Sawhorse**, **Soapy Mop Bucket** `1.4 s` skid + `6.0 s` Cyan Immunity Shield, **Hawker Megaphone** `3 s` nav scramble) or Co-Op utilities (**Crowd-Clearer Bell**, **Grip Gloves**, **Waxed Rain Poncho**, **Hot Milk-Tea Thermos**).
     - Tap **`[E]`** in stride on **`16` Free Alley Sabotage Props** (`20 s` cooldown: **Rolling Shutters**, **Washbasin Stacks**, **Core Fuse Boxes** `7 s` streetlamp blackout keeping `SurfaceGui` neon signs lit, and **Crooked Signs** `+110°` nav scramble).
     - **`★` Golden VIP Intercepts (`"截!"`) & `👑` Tall-Poppy Leader Heat:** Fumbled `★` VIP parcels become publicly stealable after `1.5 s` on concrete; stacked couriers pulse Gold on the 3D Radar.
   - **Brotherhood Relays, Clutch Saves, Wall Boosts, Shared Umbrella & Tandems (`RelayAndTandemService`):**
     - Hold/release **`[G]`** (`📦` on mobile) to lob your top parcel up to **`28 studs`** along a wall-safe parabolic arc (**Win-Win `85%` FFA Brotherhood Split** + `1.3×..2.0×` Relay Multiplier + `250 ms` lag-compensated catch rewind!).
     - Tap **`[E]`** (Priority 1) during a teammate's **`0.9 s` Mid-Air Fumble Arc** (`+0.30 s` post-landing lag-comp grace) for a **Clutch Save (`"救!"`)** or at **`12` Wall-Boost Ledges** (`"托!"`) to vault onto `Y = 12.25 st` shortcuts.
     - Tap **`[U]`** (`☂️`) during Monsoon Rain to project a **`6-Stud` Shared Umbrella Cone** (`100%` rain-bleed immunity + `+8%` draft speed for nearby allies).
     - Claim **`👥` Heavy Tandem Crates (`$155`)**: Front Pioneer steers (`[Q]`), Rear Anchor latches (`[E]`), deploys rearward tail-guard gadgets (`[R]`), and triggers **`+20%` Sync Sprint (`[T]`)** (ping-smoothed `14-stud` elastic break with zero physics fling).
   - **Alpha Living Kowloon World, Atmosphere, Crowds & New Audio API (`Phase 4 / Gate M4`):**
     - **Synced `24h` Diurnal Clock & 4-Weather Monsoon Choreography (`DiurnalAndWeatherService` + `AtmosphereController`):** Smoothly transitions through `clear / haze / rain / market`, `SHOP_HOURS` corrugated shutters & 2-layer Beigwei `SurfaceGui` shop signs (`WorldSectorAndShopController`), `0.03`-roughness Mirror Puddle evaporation tweens, `LightInfluence = 0.80` rain curtains, 7 dai-pai-dong wok-steam vents, and synchronized `+0.22` contrast chiaroscuro lightning flashes.
     - **Single-Call `workspace:BulkMoveTo()` Crowds, `KCB` Fleet & Kai Tak 747 (`BulkCrowdAndTrafficController`):** `32` zero-Humanoid compliant citizens (plus `13:00–18:00` dry-weather rooftop kids), `10` perimeter `KCB` `5C` / `KOWLOON` `14` / Red Taxi / Freight vehicles, and a `60 s` banking **Kai Tak Runway 13 `747` Flyover**.
     - **Roblox New Audio API & 6-Slice Spatial Callout Wheel (`AudioAndVoiceController` + `CalloutWheelUI`):** Shelter-muffled `AudioFilter (Lowpass)` monsoon rain (`18 kHz` open sky → `950 Hz` covered alley), Doppler `747` roar, bamboo/wet-concrete footsteps, `85-stud` proximity voice rolloff, and **`[V]`** (`📣`) 6-phrase trilingual (`ZH`/`EN`/`JA`) Callout Wheel.
   - **High-Ping (`250 ms`) Lag-Comp, Live-Ops Tuner & Diagnostics HUD (`[F3]` — `Phase 6 / Gate M6`):**
     - Press **`[F3]`** (`📊診斷`) to inspect live **FPS**, **RTT Ping (`ms`)**, **Client RAM (`< 400 MB`)**, **Workspace Parts (`< 1,200`)**, **Server Heartbeat P95 (`< 3.0 ms`)**, active **`LiveOps_*`** soft-launch economy attributes, and **Private Server Party Host** weather/Rush-Wave controls (`LiveOpsConfigService` + `DiagnosticsOverlayUI`).

### 3. Pre-Baked Blender 4.x Master `.blend`, 14 Trim Sheets (`42` PNGs), Kits & 12-Sector FBXs
All 4 Blender 4.x deliverables are **pre-generated and tracked directly in the repository** (and can be re-baked anytime via local Blender 4.x or `.github/workflows/blender-bake.yml`):
1. **Ready-to-Import Deliverables Included in Repo:**
   - **Master Blender 4.x Scene:** [`places/WalledCity_Blockout.blend`](./places/WalledCity_Blockout.blend) (`289` lots across `Sector_01..12`, `7` Hero Landmarks, `42` Rooftop Skybridges, `CollisionShell`, `VerticalSlice_KwongMing` + `4` mirror puddles, `40` Kits/Fleet/Parcels, and all `14` `NG_CityOfDarkness_PBR` materials).
   - **14 Baked *City of Darkness* Trim Sheets (`42` × `1024×1024` PNGs):** [`bakes_1024/`](./bakes_1024) (`TRIM_01..14_{Color,Normal,Roughness}_1024.png`) ready for Roblox `SurfaceAppearance`.
   - **Modular Kits, `KCB` Fleet & 22 Micro-Rimmed Parcels (`3` FBX Packs / `40` Meshes):** [`blender_exports/props/`](./blender_exports/props) (`ModularKits_Library.fbx`, `Landmarks_And_KCB_Fleet.fbx`, `DeliveryParcels_22.fbx`).
   - **12-Sector Merged Super-Mesh World FBXs (`15` FBXs + Manifest):** [`blender_exports/`](./blender_exports) (`Sector_01.fbx` .. `Sector_12.fbx`, `HeroLandmarks.fbx`, `RooftopSkybridges.fbx`, `CollisionShell.fbx`, and `sector_manifest.template.json` in exact Roblox Y-up world studs `1 m = 3.5 studs`).
2. **Option A — 1-Click Blender 4.x Sidebar (`N`-Panel) Add-on:**
   - In local Blender 4.x: **Edit → Preferences → Add-ons → Install...** → select [`tools/blender_wc_express_addon.py`](./tools/blender_wc_express_addon.py) → press **`N`** in the 3D Viewport → open **`Walled City 87`** → click **Run Full 4-Stage Build** (or run Stages `1..4` individually).
3. **Option B — 1-Command Headless CLI Rebuild:**
   ```bash
   blender --background --python tools/blender_generate_all.py
   ```
4. **Importing 12-Sector Super-Meshes & Trim Sheets into Roblox Studio:**
   - In Roblox Studio (**File → Import 3D**), import `blender_exports/Sector_01.fbx` .. `Sector_12.fbx` with **`Insert Using Scene Position = ON`** and **`Scale Unit = Stud`**, then paste [`tools/studio_apply_trim_textures.luau`](./tools/studio_apply_trim_textures.luau) into the Studio Command Bar (or run `python3 tools/verify_alpha_world_streaming.py --swap-supermeshes blender_exports/sector_manifest.template.json --output places/WalledCity_Alpha.rbxlx`).

---

## Repository Structure (`All 7 Phases 0–6 — Gates M0–M6 Global Release Complete`)

| Path | Purpose |
| :--- | :--- |
| [`docs/MASTER_PLAN.md`](./docs/MASTER_PLAN.md) | Complete `v1.5` Master Game Design, *City of Darkness* 3D Spec, HK Neon UI Spec & 16-Week PM Build Plan + `docs/assets/*.jpg` concept art. |
| [`default.project.json`](./default.project.json) | Rojo `7.8.1` project mapping `src/shared`, `src/server`, `src/client`, and all `10` 3D world/lighting `.rbxmx` models in `places/rojo_world/`. |
| [`places/WalledCity_Greybox.rbxlx`](./places/WalledCity_Greybox.rbxlx) | Turnkey 289-Lot Roblox Studio place file (`807` static parts + all `44` Luau scripts pre-baked, Kwong Ming neon signs & mirror puddles, `Future` `ShadowSoftness = 0.18`, `StreamingTargetRadius = 1024`). |
| [`places/WalledCity_Blockout.blend`](./places/WalledCity_Blockout.blend) | Compressed Blender 4.x master scene with all 289 lots, 7 landmarks, 42 skybridges, `CollisionShell`, 40 kits/fleet/parcels, and 14 `NG_CityOfDarkness_PBR` procedural trim materials. |
| [`bakes_1024/`](./bakes_1024) | All `42` Cycles-baked `1024×1024` lossless PNG textures (`TRIM_01..14` × `{Color, Normal, Roughness}`) for Roblox `SurfaceAppearance`. |
| [`blender_exports/`](./blender_exports) | `Sector_01..12.fbx`, `HeroLandmarks.fbx`, `RooftopSkybridges.fbx`, `CollisionShell.fbx`, `props/{ModularKits_Library,Landmarks_And_KCB_Fleet,DeliveryParcels_22}.fbx`, and `sector_manifest.template.json`. |
| [`src/shared/`](./src/shared) | `--!strict` Luau `Constants`, `Types`, `RemoteSanitizer` (`NaN`/`±Inf`/zero-vector/control-char exploit guards), `LiveOpsTuningConfig` (`10` clamped `LiveOps_*` attributes), `CosmeticCatalogConfig`, `NavGraphPathfinder` (`< 0.2 ms` bounds-clamped binary `buffer` 3D A*), and auto-generated compliant `Config/*.luau` modules. |
| [`src/server/`](./src/server) | `LiveOpsConfigService` (`MessagingService` cross-server tuner, `ServerHealth_HeartbeatP95Ms` & Private Party Host controls), `ProfileAndShopService`, `LocalizationSetupService`, `MatchManager`, `DiurnalAndWeatherService`, `OrderManager`, `GadgetAndPrankService`, `RelayAndTandemService`, `AICourierController`, & `CollisionGroupService`. |
| [`src/client/`](./src/client) | `DiagnosticsOverlayUI` (`[F3]` Ping/RAM/P95 & Party Host HUD), `FTUEController` (30s Amber Guide Ribbon), `CosmeticShopUI` (`[B]` 3D `ViewportFrame` stall), `MatchModalsUI` (20s Rooftop Podium + 5 Superlative Plaques + Tri-Tube Shift Ledger), `HKNeonTheme`, `WorldSectorAndShopController`, `AtmosphereController`, `BulkCrowdAndTrafficController`, `AudioAndVoiceController`, `CalloutWheelUI` (`[V]`), `ShowdownAndDibsUI`, `GadgetAndVendingUI`, `RelayAndTandemUI`, `PromptArbiter`, `ArchitecturalRadar`, `GuidanceController`, `FutureLightPooler`, `SmartAlleyCam`. |
| [`data/compliant/`](./data/compliant) | Sanitized standalone JSON data snapshot + `Localization_EN_ZH_JA.csv` (`211` trilingual `EN`/`ZH`/`JA` rows hydrated into `LocalizationService`). |
| [`tools/`](./tools) | `blender_generate_all.py`, `blender_wc_express_addon.py`, `studio_apply_trim_textures.luau`, `verify_luau_syntax_and_exceptions.py`, `export_roblox_data.py`, `build_navgraph.py`, `build_studio_greybox.py`, `blender_build_city_layout.py`, `blender_vertical_slice_setup.py`, `blender_modular_kits_and_props.py`, `blender_export_sectors.py`, `blender_sync_clearances_and_bake.py`, `verify_alpha_world_streaming.py`, `verify_phase5_beta_gate.py`, `verify_phase6_launch_gate.py`. |
| [`tests/`](./tests) | [`test_full_regression_suite.py`](./tests/test_full_regression_suite.py) — `40`-test `pytest` static syntax, exception-fuzzing, `WCNV` binary CSR bounds, Blender `.blend`/PNG/FBX binary deliverable checks, and Gates `M0–M6` regression suite. |

---

## Re-Running All Audit, Exception & Regression Tests (`M0–M6`) Locally
```bash
python3 tools/verify_luau_syntax_and_exceptions.py
pytest -v
python3 tools/export_roblox_data.py --from-compliant --check
python3 tools/build_navgraph.py --verify-only
python3 tools/build_studio_greybox.py --verify-only
python3 tools/blender_sync_clearances_and_bake.py --verify-only
python3 tools/verify_alpha_world_streaming.py --verify-only
python3 tools/verify_phase5_beta_gate.py
python3 tools/verify_phase6_launch_gate.py
```
