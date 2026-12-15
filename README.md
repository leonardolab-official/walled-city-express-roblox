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
4. **Live Gameplay & Controls Ready (`Phases 0–4 — Gate M4 Alpha`):**
   - **15s 3-Mode HK Neon Ballot (`MatchModalsUI`):** Vote between **街頭爭霸 Turf Scramble (FFA)**, **4v4 街坊接力 Syndicate Relay** (with `好友同隊 Keep Friends Together`), and **啟德趕貨 Co-Op Kai Tak Rush** (with `35 s` `"On Tea Break" 🍵` AFK detection & dynamic Co-Op quota scaling), followed by the **15s Red→Amber→Jade Tri-Tube Shift Ledger (`收工結算單`)**.
   - **1-Player Cold-Start AI Courier Rivals (`AICourierController`):** Solo servers automatically spawn **細郭 Little Kwok**, **梅姐 Auntie May**, and **阿標 Ah Piu** navigating real streets & rooftop skybridges via 3D A*, responding to `[C]` Callout Wheel handoff/tandem requests, and hot-swapping out when real players join.
   - **Competitive Order-Snatching (`[Q]` Dibs Bell + `1.6 s` Counter Showdowns):**
     - `60 s` rotating **Hot-Street Rush Waves (`🔥`)** concentrate `60%` of high-tier spawns and highlight the active Rush Sector on the 3D Radar.
     - **`45-Stud` Rival Convergence Alert (`對手迫近`)** lights up in Cinnabar Vermilion when a rival closes in on your target counter.
     - Press **`[Q]`** (`🔔` on mobile) within `25 studs` to **Call Dibs (`2.5 s`)** (also parting nearby alley pedestrians!) — or contest a rival's Dibs to trigger a **`1.6 s` Dual-Tube Bell-Mash Counter Showdown (`"搶!"`)**.
   - **Social Mischief, Hybrid Crates/Vending & Alley Sabotage (`GadgetAndPrankService`):**
     - Run through **`10` Supply Crates** for free mode-filtered gadgets or walk within `11.5 studs` of **`6` Cash Vending Machines** to auto-slide the Amber `#ffc56a` **`[1]..[4]` Quick-Buy Strip** (`-20%` Underdog Discount in 4v4).
     - Press **`[R]`** (`⚡`) to deploy 19-group `PhysicsService` pranks (**Bamboo Sawhorse**, **Soapy Mop Bucket** `1.4 s` skid + `6.0 s` Cyan Immunity Shield, **Hawker Megaphone** `3 s` nav scramble) or Co-Op utilities (**Crowd-Clearer Bell**, **Grip Gloves**, **Waxed Rain Poncho**, **Hot Milk-Tea Thermos**).
     - Tap **`[E]`** in stride on **`16` Free Alley Sabotage Props** (`20 s` cooldown: **Rolling Shutters**, **Washbasin Stacks**, **Core Fuse Boxes** `7 s` streetlamp blackout keeping `SurfaceGui` neon signs lit, and **Crooked Signs** `+110°` nav scramble), plus **`★` Golden VIP Intercepts (`"截!"`)** & **`👑` Tall-Poppy Leader Heat**.
   - **Brotherhood Relays, Clutch Saves, Wall Boosts, Shared Umbrella & Tandems (`RelayAndTandemService`):**
     - Hold/release **`[G]`** (`📦`) for **`28-stud` parabolic parcel lobs** (**Win-Win `85%` FFA Brotherhood Split** + `1.3×..2.0×` Relay Multiplier), tap **`[E]`** for **`0.9 s` Mid-Air Clutch Saves (`"救!"`)** or **`12` Wall-Boost Ledges (`"托!"`)**, tap **`[U]`** (`☂️`) for the **`6-Stud` Shared Monsoon Umbrella** (`+8%` draft), and team up on **`👥` Heavy Tandem Crates (`$155`)** (`[T]` `+20%` Sync Sprint).
   - **Living 1987 Kowloon Atmosphere, `BulkMoveTo` Crowds/`KCB` Fleet & New Audio API (`Phase 4 Alpha`):**
     - **24h Diurnal & 4-Weather Monsoon Sync (`WorldClockService` + `AtmosphereController`):** Smoothly sweeps `07:30 Morning Hustle → 18:15 Sunset Neon Ignition → 23:15 Deep Noir Night` across `ClearNeon`, `HumidHaze`, `LightRain`, and `MonsoonStorm` (`LightInfluence = 0.80` rain ribbons, `+0.22` contrast chiaroscuro lightning flashes, animated `SHOP_HOURS` shopfront shutters & wok steam, and wet-to-dry `0.03`-roughness `MirrorPuddleOverlays`).
     - **Zero-Humanoid `workspace:BulkMoveTo()` World Sim (`AmbientTrafficAndCrowdSim`):** Synchronizes `32` compliant citizens (including dry-afternoon `rooftopKids`), the `7`-vehicle `KCB` Route 5C / `KOWLOON` Route 14 / Red Taxi perimeter fleet, and `56 s` banking **Kai Tak Runway 13 Boeing 747** flyovers.
     - **Roblox New Audio API & 6-Slice Bilingual Callout Wheel (`AudioAndVoiceController` + `CalloutWheelUI`):** Dynamic upward raycast sweeps `AudioFilter (Lowpass)` rain muffling (`18 kHz` open sky → `950 Hz` covered alley), 3D Doppler 747 roar, material footsteps, `VoiceChatService` roll-off, and **`[C]`** (`💬`) **6-Phrase Callout Wheel (`EN`/`ZH-HK`/`JA`)**.

### 3. Open, Bake & Mount the 289-Lot City & Props in Blender 4.x / Studio
1. Open **Blender 4.x** → *Scripting* workspace → run [`tools/blender_build_city_layout.py`](./tools/blender_build_city_layout.py):
   ```bash
   blender --background --python tools/blender_build_city_layout.py -- --save places/WalledCity_Blockout.blend
   ```
2. **Phase 1A Kwong Ming Vertical Slice & 8 Core Trim Sheets:** Run [`tools/blender_vertical_slice_setup.py`](./tools/blender_vertical_slice_setup.py) (`TRIM_01..08` + `-- --bake-trims`).
3. **Phase 2A Remaining 6 Trim Sheets (`14` Total), Modular Kits, `KCB` Fleet & 22 Micro-Rimmed Parcels:** Run [`tools/blender_modular_kits_and_props.py`](./tools/blender_modular_kits_and_props.py) (`-- --export-props`).
4. **Phase 3A/4A Clearance Sync, 12-Sector Super-Mesh Bake & Live World Swap:** Run [`tools/blender_sync_clearances_and_bake.py`](./tools/blender_sync_clearances_and_bake.py) (`-- --export-fbx`) and drop exported `Sector_01..12` FBX meshes into `Workspace.ProductionSuperMeshes` (`SectorAndShopWorldController` automatically hides Greybox blocks per sector while preserving `CollisionShell`; verified via [`tools/mount_supermeshes_to_place.py`](./tools/mount_supermeshes_to_place.py)).

---

## Repository Structure (`Phases 0–4 — Gate M4 Alpha Complete`)

| Path | Purpose |
| :--- | :--- |
| [`docs/MASTER_PLAN.md`](./docs/MASTER_PLAN.md) | Complete `v1.5` Master Game Design, *City of Darkness* 3D Spec, HK Neon UI Spec & 16-Week PM Build Plan + `docs/assets/*.jpg` concept art. |
| [`default.project.json`](./default.project.json) | Rojo 7 project mapping `src/shared`, `src/server`, and `src/client`. |
| [`places/WalledCity_Greybox.rbxlx`](./places/WalledCity_Greybox.rbxlx) | Turnkey 289-Lot Roblox Studio place file (`806` greybox / `687` full Alpha runtime parts, `Future` `ShadowSoftness = 0.18`, `StreamingTargetRadius = 1024`). |
| [`src/shared/`](./src/shared) | `--!strict` Luau `Constants`, `Types`, `NavGraphPathfinder` (`< 0.2 ms` binary `buffer` 3D A*), and auto-generated compliant `Config/*.luau` modules. |
| [`src/server/`](./src/server) | `WorldClockService` (24h diurnal, 4-weather monsoon, spatial callout relay), `MatchManager`, `OrderManager`, `GadgetAndPrankService`, `RelayAndTandemService`, `AICourierController`, & `CollisionGroupService`. |
| [`src/client/`](./src/client) | `SectorAndShopWorldController` (Super-Mesh swap, `SHOP_HOURS` shutters/steam, puddle tweens), `AtmosphereController` (oil-wash sky, rain curtain, `+0.22` lightning), `AmbientTrafficAndCrowdSim` (`BulkMoveTo` 32 citizens, `KCB` fleet, Kai Tak 747), `AudioAndVoiceController` (New Audio API `LowPass` shelter rain & Doppler 747), `CalloutWheelUI` (`[C]` 6-phrase `EN`/`ZH`/`JA` wheel), `MatchModalsUI`, `ShowdownAndDibsUI`, `GadgetAndVendingUI`, `RelayAndTandemUI`, `PromptArbiter`, `ArchitecturalRadar`, `GuidanceController`, `FutureLightPooler`, `SmartAlleyCam`, `HKNeonTheme`. |
| [`data/compliant/`](./data/compliant) | Sanitized standalone JSON data snapshot + `Localization_EN_ZH_JA.csv` (`202` rows ready for Roblox `LocalizationTable` import). |
| [`tools/`](./tools) | `export_roblox_data.py`, `build_navgraph.py`, `build_studio_greybox.py`, `blender_build_city_layout.py`, `blender_vertical_slice_setup.py`, `blender_modular_kits_and_props.py`, `blender_export_sectors.py`, `blender_sync_clearances_and_bake.py`, `mount_supermeshes_to_place.py`. |

---

## Re-Running Pipeline & Compliance Checks Locally
```bash
python3 tools/export_roblox_data.py --from-compliant --check
python3 tools/build_navgraph.py --verify-only
python3 tools/build_studio_greybox.py --verify-only
python3 tools/blender_sync_clearances_and_bake.py --verify-only
python3 tools/mount_supermeshes_to_place.py --verify-only
```
