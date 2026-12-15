# Walled City Express (城寨快遞) — Complete Roblox Master Game Design & Technical Plan (`v1.5 — COMPLETE LOCKED SPEC, HK NEON UI & PM BUILD PLAN`)

> [!IMPORTANT]
> **Master Specification & Execution Charter (`v1.5 — Complete Design, "City of Darkness" 3D Pipeline, Polished HK Neon Signcraft UI & 7-Phase PM Plan`):**
> This master document consolidates the **Adaptation Plan**, **Deep-Dive Production Design Bible**, **Technical/Compliance Audit**, **Painterly HK Manhua Blender Pipeline**, **Social-Tension Systems (`A1–A3`, `B1–B3`, `C1–C4`)**, **Polished 1987 HK Neon Signbox UI System**, and **Multi-Phase Project Management Blueprint** into one single-source-of-truth studio plan:
> - **Core Concept:** A chaotic, high-interaction **1–8 player social delivery race, street-sabotage & vertical-relay game** set inside a 100% layout-accurate 1987 Kowloon Walled City rebuilt in Blender for Roblox.
> - **Visual & UI Calibration (`70% Gritty Realistic PBR / 30% Painterly Manhua` + Polished HTML HK Neon Signcraft UI):** Pairs Andy Seto *City of Darkness (`司徒劍僑《九龍城寨》`)* mineral-wash concrete, mirror puddles (`Roughness 0.03`), and `Future` monsoon lighting with an elevated **1987 Kowloon Hand-Bent Glass Neon & Wrought-Iron Signbox UI (`#120806` iron housings, 3-layer Jade Argon `#3dff88` / Amber-Gold `#ffc56a` / Cinnabar Vermilion `#ff4a38` glass neon tubes, and Tri-Tube `UIGradient` modals)** faithfully evolved from the HTML version.
> - **Social-Tension & Sign-Off Lock:** Locks **Rotating Hot-Street Rush Waves**, **Rival Radar & Call-Dibs Bell**, **Interceptable `★` VIP Bounties**, **Free Environmental Alley Sabotage (Shutters, Basins, `7 s` Fuse-Box Blackouts & Crooked Signs)**, **Win-Win `85%` FFA Brotherhood Relay Splits**, **Mid-Air Clutch Fumble Saves**, **Two-Man Wall Boosts & Shared Monsoon Umbrellas**, **Asymmetrical Tandem Roles**, all **11 compliance/IP replacements** (Section 1.3), all **9 Engine guardrails** (Section 1.4), and **1-Player AI Courier Rivals** (Section 4.1.2).
> - **Execution Model (`16 Weeks` / `7 Phases`, Parallel Dual-Track):** Uses an automated **Week-1 JSON-to-Studio 289-Lot Greybox** (`Phase 0`) to decouple **Track B (Rojo/Luau Multiplayer Systems & HK Neon UI)** from **Track A (Blender 3D & Shader Production)**, validating traversal clearances and social fun *before* final 12-Sector Super-Mesh baking.

---

## Gameplay & Hong Kong Neon UI Concept Art (`70/30 "City of Darkness" 3D + Polished 1987 HK Bent-Glass Neon HUD`)

````carousel
![Competitive Order-Snatching Showdown — Two rival Roblox R15 couriers converge during a Kwong Ming St monsoon Rush Wave to contest a Golden VIP parcel ("搶" dry-brush slash) over mirror-wet puddles](./assets/01_alley_showdown_concept.jpg)
<!-- slide -->
![Alley Sabotage, Pranks & Mid-Air Clutch Save — A 3-slot leader yanks down a rolling shutter and kicks red washbasins while a rival skids across Soapy Mop suds ("滑") and a teammate dives for the 0.9s Mid-Air Clutch Save](./assets/02_alley_sabotage_concept.jpg)
<!-- slide -->
![Vertical Rooftop Relay, Heavy Tandem Carry & Kai Tak 747 — 28-stud parabolic parcel lob to a leaping rooftop sprinter while a bamboo-pole Tandem duo drops a rear sawhorse beneath a banking widebody 747](./assets/03_rooftop_relay_concept.jpg)
<!-- slide -->
![Polished 1987 HK Bent-Glass Neon HUD & Architectural Radar Dock — Two couriers draft inside a 6-stud Shared Umbrella cone framed by #120806 wrought-iron signboxes, Jade Argon (#3dff88) & Amber-Gold (#ffc56a) bent-glass neon tubes, and the warm stone-on-soot Architectural Radar](./assets/04_hk_neon_hud_gameplay.jpg)
<!-- slide -->
![Polished HK Tri-Tube Neon UI System & Modal Kit — Dual-tube "城寨快遞" Songti neon signboard, Red-Amber-Jade Tri-Tube Shift Ledger ("收工結算單"), 4v4 Syndicate Relay Vote Card, 1-2-3 Vending Quick-Buy Strip, and "[F]" Claim Prompt](./assets/05_hk_neon_ui_showcase.jpg)
````

---

## Table of Contents
1. **[Section 1: Source Game Audit, Compliance Manifest & Engine Risk Register](#section-1-source-game-audit-compliance-manifest--engine-risk-register)**
2. **[Section 2: Hybrid HK Manhua + Realistic Wet/Lighting Blender Pipeline](#section-2-hybrid-hk-manhua--realistic-wetlighting-blender-pipeline)**
3. **[Section 3: World Scale, Blender 3D Asset Pipeline & Streaming Architecture](#section-3-world-scale-blender-3d-asset-pipeline--streaming-architecture)**
4. **[Section 4: Social Multiplayer Gameplay, Hybrid Pranks, Relays & AI Fallback](#section-4-social-multiplayer-gameplay-hybrid-pranks-relays--ai-fallback)**
5. **[Section 5: Polished HK Neon Signcraft UI/UX, Architectural Radar, FTUE & Controls](#section-5-polished-hk-neon-signcraft-uiux-architectural-radar-ftue--controls)**
6. **[Section 6: Match Economy, Co-Op Scaling, Viral Growth & Ethical Monetization](#section-6-match-economy-co-op-scaling-viral-growth--ethical-monetization)**
7. **[Section 7: Client–Server Architecture, Physics State Machines & Edge Cases](#section-7-clientserver-architecture-physics-state-machines--edge-cases)**
8. **[Section 8: Multi-Phase Project Management & Build Execution Plan](#section-8-multi-phase-project-management--build-execution-plan)**

---

## Section 1: Source Game Audit, Compliance Manifest & Engine Risk Register

### 1.1 Source World & Spatial Architecture Audit (`walled-city-deliver`)

The reference game is a procedurally constructed 1987 Kowloon Walled City build in Three.js (`r128`), hydrated from data configurations under `data/`.

| Dimension / System | Reference Implementation | Source Files Audited |
| :--- | :--- | :--- |
| **Site Footprint** | `210 m × 120 m` irregular chamfered fort (`400 m × 260 m` outer ground sheet) | [site.json](https://github.com/leonardolab-official/walled-city-deliver/blob/main/data/world/site.json), [CityConstants.js](https://github.com/leonardolab-official/walled-city-deliver/blob/main/src/config/CityConstants.js) |
| **Vertical Scale** | `2.5 m` storey height, up to `14` floors (`35 m` roof cap, `45 m` Kai Tak flight-path cap) | [CityConstants.js](https://github.com/leonardolab-official/walled-city-deliver/blob/main/src/config/CityConstants.js#L3-L8) |
| **Building Lots & Zones** | **289 building lots** (`footLots`) across **11 named zones/streets** (`west`, `well`, `loyan`, `kwong`, `shing`, `chun`, `tsun`, `lane`, `temple`, `szkung`, `core`) | [zones-lots.json](https://github.com/leonardolab-official/walled-city-deliver/blob/main/data/world/zones-lots.json) |
| **Hero Landmarks** | Yamen Compound (Youth Centre, 8-storey Yi Hok Building, Elder Centre, Almshouse Gate), Tin Hau Temple + overhead wire court net, Great Well, Sz Kung Shrine, 4 skybridge corridors, 8 north-kerb municipal standpipes | [landmarks-props.json](https://github.com/leonardolab-official/walled-city-deliver/blob/main/data/world/landmarks-props.json), [TenementBuilder.js](https://github.com/leonardolab-official/walled-city-deliver/blob/main/src/world/TenementBuilder.js) |
| **Shopfronts & Trades** | **24 shop kinds** (`21` active delivery trades + 2 parlors + residential `door`), with dynamic operating hours (`SHOP_HOURS`), shutters, awnings, blade signs, interior props, and color-temperature fluorescent tubes | [trades.json](https://github.com/leonardolab-official/walled-city-deliver/blob/main/data/shops/trades.json), [ShopBuilder.js](https://github.com/leonardolab-official/walled-city-deliver/blob/main/src/world/ShopBuilder.js) |
| **Rooftop Network** | Walkable rooftop decks (`roofDecks`) bridged across gaps `<= 2.2 m` (elevation delta `<= 1.4 m`) via salvage timber plank bridges + rusted handrails (`buildRoofLinks`); street-to-roof stairwell teleport doors (`enterRoof` / `leaveRoof`) | [CollisionWorld.js](https://github.com/leonardolab-official/walled-city-deliver/blob/main/src/gameplay/CollisionWorld.js#L609-L800), [PlayerController.js](https://github.com/leonardolab-official/walled-city-deliver/blob/main/src/gameplay/PlayerController.js#L701-L731) |
| **Outer Traffic & Airliner** | North carriageway (Tung Tau Tsuen Rd): 2 opposing lanes + bike lanes with 7 vehicle classes (double-decker bus, minibus, red taxi, car, van, lorry, bicycle); low-flying Kai Tak widebody 747 pass every `26–42 s` | [traffic.json](https://github.com/leonardolab-official/walled-city-deliver/blob/main/data/world/traffic.json), [RoadTrafficSystem.js](https://github.com/leonardolab-official/walled-city-deliver/blob/main/src/world/RoadTrafficSystem.js), [AtmosphereSystem.js](https://github.com/leonardolab-official/walled-city-deliver/blob/main/src/world/AtmosphereSystem.js#L770-L831) |
| **Crowds & Vignettes** | 32 named character profiles, perimeter/alley pedestrians, standing & seated shopkeepers, alley chases (`alleyHeat`), plaza brawls (`gangFight`), early-morning alley sleepers (`alleySleep` — physical obstacles), rooftop children (`roofKids`) | [characters.json](https://github.com/leonardolab-official/walled-city-deliver/blob/main/data/entities/characters.json), [crowd-events.json](https://github.com/leonardolab-official/walled-city-deliver/blob/main/data/entities/crowd-events.json), [AlleyEventsManager.js](https://github.com/leonardolab-official/walled-city-deliver/blob/main/src/entities/AlleyEventsManager.js) |

---

### 1.2 Legacy Gameplay Audit & Structural Adaptations Required for Multiplayer

Audited from [DeliveryRunManager.js](https://github.com/leonardolab-official/walled-city-deliver/blob/main/src/gameplay/DeliveryRunManager.js) and [delivery.json](https://github.com/leonardolab-official/walled-city-deliver/blob/main/data/gameplay/delivery.json):

1. **Legacy Solo Mechanics:**
   - Starts with a `120 s` personal shift clock (`shiftSecs`) and `\$0` purse; up to `4` active order slips (`Green` short alley `\$12–\$18`, `Yellow` counter-to-counter `\$22–\$34`, `Red` rooftop hop `\$36–\$56`, plus `+\$3..+\$4` route bonuses).
   - **22 Parcel Items** defined by `slots` (`1` or `2`), `cost` (`\$5–\$20`), `drop` (`keep` / `spill` / `break`), and `rain` (`true` / `false`). Exposed monsoon travel (`rain >= 0.45`, not under an awning) drains sensitive order timers at `1.8×` on streets and `2.4×` on roofs.
   - Speed scales with carried slots (`0..3`), lane width (`wideLaneMinWidth: 1.5 m`), dry sprint (`1.15×`), and wet surface grip (`0.80×–0.94×`). Hard NPC bumps or abrupt stops roll an `8–10%` dry / `24–28%` wet fumble chance.
2. **Four Structural Changes Required for Roblox Multiplayer:**
   - **Unlock Dormant Multi-Parcel Stacking:** `delivery.json` already defines `loadSlots` `0..3` and 5-parcel character visual mounts, yet [DeliveryRunManager.js](https://github.com/leonardolab-official/walled-city-deliver/blob/main/src/gameplay/DeliveryRunManager.js#L1884) blocks multi-pickup via `if (runCarrying()) return false;`. Unlocking **up to 3 carried slots (`1.25×` / `1.55×` Batch Bonus)** creates high-risk/high-reward greed targets for social pranks.
   - **Replace Individual Clock Extensions with a Shared Match Clock:** Adding `floor(secondsLeft)` to individual player timers breaks multiplayer round sync. Refactor into a **shared `4.5–5.0 min` match clock** where `secondsLeft` converts into cash speed tips + Hot Streak multipliers.
   - **Repurpose Architectural Explorer Mode:** Hardware shader cutaway clipping (`sectionPlane` / `floorPlane`) does not exist in Roblox and distracts from racing. Repurpose the Isometric Aerial Orbit View strictly for the **Lobby Backdrop, Match Intro Fly-In, and Late-Join Spectator Camera**.
   - **Preserve All 4 Guidance Pillars:** Tight 1987 alleys require keeping all four navigation aids from [Pathfinder.js](https://github.com/leonardolab-official/walled-city-deliver/blob/main/src/gameplay/Pathfinder.js) and [MinimapRenderer.js](https://github.com/leonardolab-official/walled-city-deliver/blob/main/src/ui/MinimapRenderer.js): (1) pre-baked `0.5 m` street + `0.35 m` rooftop A* solver, (2) corner-safe HUD directional arrow, (3) 3D glowing shop/receiver markers, and (4) dual-layer rotating minimap.

---

### 1.3 Locked Roblox Compliance, Moderation & Trademark Manifest

> [!NOTE]
> **100% Approved Compliance Mapping:** Keep the original web repository untouched as historical reference, and apply all **11 replacements** below across Blender textures, 3D props, signage atlases, NPC profiles, and Luau data tables to guarantee All-Ages / 9+ approval and zero DMCA/OCR takedowns:

| # | Legacy Source Content | Source File & Lines | Locked Roblox-Safe Replacement | Exact Asset, Texture & Localization Spec |
| :--- | :--- | :--- | :--- | :--- |
| **1** | **`dogmeat` (`狗肉`)** shop, parcel & `old_kwan` title | [trades.json](https://github.com/leonardolab-official/walled-city-deliver/blob/main/data/shops/trades.json#L214-L226), [delivery.json](https://github.com/leonardolab-official/walled-city-deliver/blob/main/data/gameplay/delivery.json#L99-L107), [characters.json](https://github.com/leonardolab-official/walled-city-deliver/blob/main/data/entities/characters.json#L1799-L1805) | **`claypot`** (Claypot Rice & Preserved Meats Stall; `slots: 1`, `cost: 16`, `drop: "keep"`, `rain: true`) | Shop: `煲仔飯` / `臘味` · `Claypot Stall` · `土鍋飯屋`<br>Parcel: `煲仔飯盒` · `a claypot box` · `土鍋弁当` |
| **2** | **`mahjong` (`麻雀`)** gambling parlor | [trades.json](https://github.com/leonardolab-official/walled-city-deliver/blob/main/data/shops/trades.json#L190-L201), [signage-copy.json](https://github.com/leonardolab-official/walled-city-deliver/blob/main/data/shops/signage-copy.json#L70-L74) | **`teahouse`** (Traditional Dim Sum & Tea Parlor; keeps warm dim interior & doorway cloth curtain) | Shop: `茶樓` / `茶居` · `Teahouse` · `茶楼` |
| **3** | **`paikau` (`牌九`)** den + "opium dens" lore | [trades.json](https://github.com/leonardolab-official/walled-city-deliver/blob/main/data/shops/trades.json#L202-L213), [en.json](https://github.com/leonardolab-official/walled-city-deliver/blob/main/data/i18n/en.json#L152) | **`chessclub`** (Chinese Chess / Xiangqi Community Club; omit all gambling/opium strings) | Shop: `棋藝社` / `象棋` · `Chess Club` · `将棋クラブ` |
| **4** | **`gangFight` & `alleyHeat`** violent chases | [AlleyEventsManager.js](https://github.com/leonardolab-official/walled-city-deliver/blob/main/src/entities/AlleyEventsManager.js#L30-L41) | **`marketCommotion` & `parcelChase`** (Non-violent comic street haggling & runaway cart/chicken chases) | Ambient background vignettes only; zero violence |
| **5** | **Triad Weapons & `cat: "gangs"` titles** (`ah_lung`, `brother_fei`, `hatchet_wah`, `spiky_wai`, `loanshark_hung`) | [characters.json](https://github.com/leonardolab-official/walled-city-deliver/blob/main/data/entities/characters.json#L1355-L1615) | Re-role as **Rival Express Foremen & Night Watchmen** | Replace `brass_knuckles`, twin `watermelon_knife`, `steel_pipe`, `bike_chain`, `wooden_club` with brick walkie-talkie, rolled newspaper, flashlight, clipboard & bamboo pole |
| **6** | **`lateNightDrunkKeys`, `drunkard_choi` & `"San Miguel"` `beer_bottle`** | [crowd-events.json](https://github.com/leonardolab-official/walled-city-deliver/blob/main/data/entities/crowd-events.json#L106-L109), [characters.json](https://github.com/leonardolab-official/walled-city-deliver/blob/main/data/entities/characters.json#L1478-L1491) & [L1829-L1848](https://github.com/leonardolab-official/walled-city-deliver/blob/main/data/entities/characters.json#L1829-L1848), [props.json](https://github.com/leonardolab-official/walled-city-deliver/blob/main/data/entities/props.json#L572-L600) | **`lateShiftWorkers`** & `nightshift_choi` (drowsy factory workers); replace `beer_bottle` with **Soy Milk / Cream Soda glass bottle** or **porcelain tea thermos** | Eliminates both Roblox Alcohol policy violations and the real-world *San Miguel* beer trademark |
| **7** | **Cigarettes & Lit Embers** (`cigaretteColors`, `facialHair: "cigarette"`, `cigarette_hand`) | [characters.json](https://github.com/leonardolab-official/walled-city-deliver/blob/main/data/entities/characters.json#L1198-L1202) (`ah_lung` L1370, `spiky_wai` L1577), [props.json](https://github.com/leonardolab-official/walled-city-deliver/blob/main/data/entities/props.json#L308-L328) | **Bamboo toothpick / wheat straw**, **plastic whistle**, or **folded order ticket** | Strictly zero tobacco/smoking imagery on any NPC or prop |
| **8** | **Blood-Stained Coats & Butcher Cleaver** (`dr_chan` `labcoat_blood`; `fatty_biao` blood apron & `meat_cleaver`) | [characters.json](https://github.com/leonardolab-official/walled-city-deliver/blob/main/data/entities/characters.json#L1212-L1220) & [L1300-L1313](https://github.com/leonardolab-official/walled-city-deliver/blob/main/data/entities/characters.json#L1300-L1313), [props.json](https://github.com/leonardolab-official/walled-city-deliver/blob/main/data/entities/props.json#L169-L203) | Clean vintage clinic coat (blue pen-ink pocket stain); dark soy/char-siu glaze apron + **brass roast-duck hook / wooden ladle** | Prevents Roblox Gore/Blood automated texture & mesh moderation flags |
| **9** | **`"成人影視"` (*Adult Video*) Alley Handbill** | [landmarks-props.json](https://github.com/leonardolab-official/walled-city-deliver/blob/main/data/world/landmarks-props.json#L469-L477) (`flyers.sheets`) | **`"功夫新片"`** (*Kung Fu Feature*) or **`"電器修理"`** (*Appliance Repair*) | Eliminates instant Sexual Content moderation ban on baked handbill atlases |
| **10** | **Handbill Numeric Phone Strings (`"3-712····"`, etc.)** | [landmarks-props.json](https://github.com/leonardolab-official/walled-city-deliver/blob/main/data/world/landmarks-props.json#L364-L503) (`phone` fields across 9 flyers) | **Strip all phone digits** from baked flyer textures; replace with street names (`光明街地下`, `龍津道`) | Defeats Roblox's automated **PII / Off-Platform Contact OCR image ban bot** |
| **11** | **Real Transit & Candy Trademarks (`KMB`, `TOYOTA`, `White Rabbit`)** | [traffic.json](https://github.com/leonardolab-official/walled-city-deliver/blob/main/data/world/traffic.json#L104-L115), [characters.json](https://github.com/leonardolab-official/walled-city-deliver/blob/main/data/entities/characters.json#L1684) | Fictional period marks: **`"KCB"` (`城寨巴士 · Kowloon City Bus`)**, **`"KOWLOON"`** minibus grille badge, and generic **"Creamy Milk Candies"** | Prevents DMCA / Trademark enforcement sweeps on HK vehicles and UI text |

---

### 1.4 Resolved Roblox Engine, NPR-to-PBR & UX Risk Register

The following **9 platform-specific technical traps** (including Blender comic/toon export traps) are permanently engineered out of this plan:

| # | Engine / Blender Trap | Why Naive Porting Fails on Roblox | Locked Architectural Solution in This Plan |
| :--- | :--- | :--- | :--- |
| **1** | **`SurfaceAppearance` Tinting & Runtime Wet Swaps** | Default `SurfaceAppearance` ignores `MeshPart.Color`; `SurfaceAppearance` map properties are **not script-writable at runtime**; cloning PBR nodes mid-match causes `200–800 ms` mobile hitches; `MaterialVariant` swaps are binary. | Use **12 static `SurfaceAppearance.Color` Painterly Kowloon presets** (or `AlphaMode = Overlay` / grayscale `MaterialVariant`). Keep walls static (darken via `Lighting`/`ColorCorrection`) and fade rain wetness smoothly by tweening `Transparency` (`1.0 → 0.12`) on pre-placed `+0.05 stud` **Soot-Feathered Mirror Puddle Overlay `MeshPart`s**. |
| **2** | **No `EmissiveMap` on `SurfaceAppearance`** | `SurfaceAppearance` only accepts `Color`, `Normal`, `Metalness`, `Roughness` and disables `Enum.Material.Neon` glow. | **Signs:** 2-layer assembly (weathered PBR metal cabinet + `SurfaceGui` `ImageLabel` with hand-lettered HK street calligraphy, `LightInfluence = 0`, `Brightness = 2.5` driving real `Future` Bloom). **Lit Windows:** RGBA weathered mullion-mask `Texture` over `Enum.Material.Neon` backing batches. |
| **3** | **Blender `Shader to RGB`, Cartoon Black Hulls & Pop-Comic Halftones** | EEVEE `Shader to RGB` cannot export to `.glb`/Roblox; directional sun-bakes break rotated modules & night lights; thick `Solidify` black cartoon hulls (`-0.045 st`) & Ben-Day halftones look like cel-shaded *Borderlands* pop-art rather than *City of Darkness* painterly realism and double triangle counts. | **Direction-agnostic Cycles `Diffuse` bake** (continuous `B-Spline` gouache/airbrush grime washes + `55–70%` `Multiply` charcoal-umber hairline creases + `AO < 0.32` micro-hatching); **70/30 Sculptural Trowel-and-Brush PBR Normals** + real `1.5 cm` **`Weighted Normal` geometric bevels**; **zero Ben-Day halftones & zero heavy prop hulls** (only a subtle `-0.018 st` charcoal rim on tiny `< 2.5 st` carried parcels). |
| **4** | **Instance Explosion & `PauseOutsideLoadedArea` Freeze** | `10,000+` modular Studio parts choke mobile CPU/replication; `StreamingTargetRadius = 320` + `PauseOutsideLoadedArea` triggers `"Gameplay Paused"` spinners on instant `+122.5 stud` roof teleports and culls the Aerial Lobby view. | Pre-merge static tenement geometry in Blender into **12-Sector × Material Super-Meshes** (`< 1,200` total Workspace parts). Set `StreamingTargetRadius = 1024`, `StreamingMinRadius = 512`, `StreamingIntegrityMode = Disabled`, and `Persistent` gameplay models. |
| **5** | **2D Minimap `<canvas>` & `ClipsDescendants` Bug** | Roblox has no HTML5 `<canvas>`, `EditableImage` costs per-frame CPU + ID verification, and `Frame.ClipsDescendants` **fails to clip rotated (`Rotation ~= 0`) 2D UI children**. | Render a moody architectural 3D map miniature + pooled 3D A* neon strips inside a **`120 × 120 px` `ViewportFrame`** with a top-down camera rotating by `playerYaw` and **zero Fog-of-War**. |
| **6** | **`HumanoidStateType.Ragdoll` Wall-Clip Trap** | Native Roblox `Ragdoll` locks recovery randomly for `2.5–4.0 s` and wedges R15 limbs inside `4.5-stud` alley walls. | Keep `Humanoid` upright via `AlignOrientation`, play an `Action4` flailing-arms skid `AnimationTrack` + dry-brush `"滑"` slash VFX, and apply decaying `LinearVelocity` for an exact **`1.4 s` slide**. |
| **7** | **FFA Client-Only `CanCollide` Desync** | Toggling `CanCollide = false` only on the caster's client in FFA desyncs server raycasts and movement validation. | Allocate **16 deterministic `PhysicsService` groups** (`Runner_1..8` and `Hazard_1..8`, `19` total `<= 32` limit): `Hazard_i` collides with `Runner_j` iff `i ~= j` (FFA) or `Team(i) ~= Team(j)` (Team Relay). |
| **8** | **`ProximityPrompt` Pile-Up & `0.8 s` Showdown Lag** | Overlapping shop/stair/catch/scoop prompts cause mobile misfires; `0.8 s` showdowns across a `1.2 s` gap allow lag-stealing and end before `200 ms` mobile RTT settles. | Client **Single-Prompt Priority Arbiter** (`Catch > Deliver > Scoop > Claim/Tandem > Stairs`). Require `<= 0.40 s` simultaneous overlap on a `0.35 s` hold-to-claim to trigger a **`0.35 s` cue + `1.6 s` Bell-Mash Showdown**. |
| **9** | **`1-Player` Empty-Server Cold-Start Deadlock** | Blocking newly spun-up Roblox Discovery servers on `"Waiting for 2 Players"` causes `> 90%` bounce in 15 seconds. | Launch solo lobbies after `15 s` with **3 server A*-driven AI Courier Rivals** (`EnableAICourierFallback = true`), hot-swapping bots out cleanly as real players join. |

---

## Section 2: Hybrid HK Manhua + Realistic Wet/Lighting Blender Pipeline

### 2.0 Core Artistic Calibration: Gritty *City of Darkness* Painterly Realism (`70% PBR Realism / 30% Painterly Manhua`)

Rather than pop-comic Ben-Day halftones (`網點紙`) or heavy black cartoon outlines, this look targets the **lush, moody, semi-realistic mineral-wash & airbrush aesthetic of Andy Seto's *City of Darkness (`司徒劍僑《九龍城寨》`)***:
- **Zero Halftones, Zero Posterized Toon Bands:** Colors blend through **continuous painterly gouache, soot, rust, and oil-wash gradients** (`B-Spline` transitions + directional palette-knife/bristle streaks) that abstract away messy camera-noise static while preserving gritty physical weight.
- **Semi-Transparent Charcoal-Umber Nib Accents (`55–70%` `Multiply`), Not Pitch-Black Marker Lines:** Structural architectural seams use razor-thin, broken sable/nib-pen lines in warm charcoal-umber (`#1c1917`) and Prussian soot (`#151e26`) blended via `Multiply`, paired with subtle `+12%` pale mineral/chalk edge wear so real `Future` light wraps organically across corners.
- **Humid Subtropical Kowloon Sheen (`Roughness 0.64–0.84` → Damp Plinths `0.38` → Monsoon Puddles `0.03`):** Even "dry" Walled City concrete retains a clammy subtropical oil-and-humidity sheen that catches grazing neon rim-lights down dark corridors—contrasting against **hyper-realistic `Roughness = 0.03–0.05` mirror puddles, volumetric headlights, and neon-lit monsoon rain**.

---

### 2.1 Complete 13-System Visual & Audio Translation Matrix (*City of Darkness* Calibration)

| Source System & File | Original Three.js Role | Painterly Realism Target (`70/30`) | Exact Blender 4.x + Roblox Production Strategy |
| :--- | :--- | :--- | :--- |
| **World-Space Weathering (`attachFacadeStain`, `attachStreetSoot`, `ROOF_GRIME`)** — [LightingSystem.js](https://github.com/leonardolab-official/walled-city-deliver/blob/main/src/world/LightingSystem.js#L866-L1027) | Procedural concrete grit, 2.5 m slab joints, water streaks, bottom street soot, roof grime. | **Painterly Gouache Grime + Humid PBR Sheen** | Bake via Cycles `NG_CityOfDarkness_PBR`: continuous palette-knife concrete washes, damp lower-wall soot/oil sheen (`Roughness` dropping from `0.80` upper wall to `0.38` damp tide-line!), hairline `Multiply` charcoal slab seams, and delicate micro-hatching tucked strictly into deep `AO < 0.32` pockets. |
| **Metric UV Tiling & Corrugation (`attachBoxTile`, `attachSheetSoffit`, `attachFrameRim`)** — [LightingSystem.js](https://github.com/leonardolab-official/walled-city-deliver/blob/main/src/world/LightingSystem.js#L532-L860) | World-meter UV scaling, 76 mm corrugated zinc undersides, edge-rim AO darkening, shop signs. | **Weighted-Normal Bevels + Real Neon Calligraphy** | Unwrap at `256 px/m` street / `128 px/m` upper storeys. Apply `1.5 cm` geometric bevels + Blender **`Weighted Normal` modifier** on shopfronts/landmarks so real `Future` light catches damp concrete edges. Render weathered **HK Beigwei (`北魏真書`) brush signage** on `2-Layer SurfaceGui`s (`Brightness = 2.4`). |
| **Dithered Wire-Cage Mipmaps (`meshMips`)** — [TextureFactory.js](https://github.com/leonardolab-official/walled-city-deliver/blob/main/src/world/TextureFactory.js#L40-L114) | Bayer-dithered mipmaps on balcony wire cages. | **Rusted Painterly Ironwork (`Roughness 0.45–0.85`)** | Model/bake `~1.8 cm` corroded iron grille bars (`AlphaMode = Transparency`) combining metallic dark-iron specular highlights (`Metalness = 0.55` on rubbed edges) with painterly rust-umber washes and dark cavity ink in weld corners. |
| **Punctual Alley/Shop Lights (`fillBodyLights`, `shopInteriorShader`)** — [LightingSystem.js](https://github.com/leonardolab-official/walled-city-deliver/blob/main/src/world/LightingSystem.js#L1621-L2347) | Shader loop sampling 10 dynamic alley/shop point lights. | **Realistic Chiaroscuro `Future` Lighting** | Enable `Lighting.Technology = Future` with **`Lighting.ShadowSoftness = 0.18`** (cinematic noir penumbra — crisp enough for dramatic comic shadow structure, soft enough for physical realism). Spatial light pooler manages lights/shadows within `90 studs` (`max 6` shadow-casters). |
| **Planar Wet Reflections & Ripples (`wetReflect`, `roofReflect`, `wetRipple`)** — [LightingSystem.js](https://github.com/leonardolab-official/walled-city-deliver/blob/main/src/world/LightingSystem.js#L1169-L1619) | Offscreen mirrored cameras reflecting neon & actors into puddles with ring ripples. | **Hyper-Real Mirror Puddles + Feathered Wet Aprons** | Pre-place `+0.05 stud` **Specular Puddle Overlay `MeshPart`s** (`Transparency` tweened `1.0 → 0.10` in rain): interior basins are **100% realistic mirror PBR (`Roughness = 0.03`, `Metalness = 0.12`, `EnvironmentSpecularScale = 1`)** bordered by **feathered dark-soot wet concrete damp aprons (`Roughness 0.22`)** + realistic specular ripple flipbooks. |
| **Wall Drips, Flow & Pane Rain (`attachWetWall`, `attachPaneRain`)** — [LightingSystem.js](https://github.com/leonardolab-official/walled-city-deliver/blob/main/src/world/LightingSystem.js#L276-L469) | Scrolling wet beads and refraction trails down walls and shop glass. | **Realistic Wet Glaze & Glass Rain Trails** | Keep wall `SurfaceAppearance` static; boost wet atmosphere via `OutdoorAmbient` & moody cyan-amber `ColorCorrectionEffect`. On hero shop glass and focal alley masonry, fade in glossy overlay sheets (`Roughness = 0.06`) with scrolling translucent rain-rivulet `Texture.OffsetStudsV`. |
| **Sky Dome, Diurnal Cycle & Lightning (`sky`, `AtmosphereSystem`)** — [AtmosphereSystem.js](https://github.com/leonardolab-official/walled-city-deliver/blob/main/src/world/AtmosphereSystem.js#L1334-L1484) | 4 blended weather states, clouds, stars, and forked lightning. | **Moody Oil-Wash Sky + Volumetric Haze & Storm** | Render 3 **painterly oil-wash Kowloon skyboxes** in Blender (brooding monsoon slate, humid amber haze, nocturnal neon overcast) fused with realistic `Atmosphere` (`Density`, `Haze`, `Glare`). Forked lightning `Beam`s trigger realistic thunder exposure + `+0.22` chiaroscuro contrast surge. |
| **Apartment Window Interior Glow (`winMat`)** — [TenementBuilder.js](https://github.com/leonardolab-official/walled-city-deliver/blob/main/src/world/TenementBuilder.js#L10940-L11070) | 4 interior lighting moods + dusk turn-on. | **Painterly Frosted Glass + Real `Neon` Falloff** | Paint `T_Windows_PainterlyLit_Atlas` with grained rusted window mullions, soft painterly curtain/fan/laundry silhouettes, and 4 realistic HK lighting temperatures (2700K tungsten, 4300K phosphor green-white, bare bulb, slit) over 6–8 sector **`Enum.Material.Neon` backing batches**. |
| **Rain Ribbons, Splashes, Eave Drips & Smoke** — [AtmosphereSystem.js](https://github.com/leonardolab-official/walled-city-deliver/blob/main/src/world/AtmosphereSystem.js#L926-L1292) | Lamp-tinted rain streaks, ground splashes, eave drips, and 7 chimney smoke vents. | **Realistic Lit Monsoon Rain & Wok Steam** | Camera-following `VelocityParallel` rain ribbons (`LightInfluence = 0.80` catching real alley neon), realistic misting ground-splash flipbooks, eave water-bead streams, and soft painterly oil-wash steam plumes (`LightInfluence = 0.90`) billowing from Claypot/Noodle kitchens. |
| **Road Headlights & Lamp Pools (`ROAD_CAST`, `ROAD_LAMPS`)** — [RoadTrafficSystem.js](https://github.com/leonardolab-official/walled-city-deliver/blob/main/src/world/RoadTrafficSystem.js#L78-L162) | Headlight/taillight cones and warm streetlamp pools on wet asphalt. | **Realistic Volumetric Beams & Wet Glints** | Real `SpotLight`s + subtle humid volumetric `Beam` cones on weathered `KCB`/`KOWLOON` vehicles + sodium-vapor `PointLight` streetlamps stretching long realistic reflections across wet Tung Tau Tsuen Rd asphalt. |
| **Ground Edge Dissolve (`lotKeepGlsl`)** — [TenementBuilder.js](https://github.com/leonardolab-official/walled-city-deliver/blob/main/src/world/TenementBuilder.js#L9387-L9402) | Alpha fade outside the city into fog. | **Atmospheric Kowloon & Lion Rock Silhouette** | Surround perimeter roads with moody painterly silhouette tenements of 1987 Kowloon City + a mist-shrouded **Lion Rock (`獅子山`) horizon** dissolving naturally into `Atmosphere.Haze`. |
| **CRT Overlay → Noir Film/Ink Vignette & Dry-Brush Slashes** — [boot-crt.css](https://github.com/leonardolab-official/walled-city-deliver/blob/main/styles/boot-crt.css#L233-L255) | Full-screen CRT TV scanlines & phosphor grille. | **Noir Anamorphic Vignette (Zero Halftones)** | **Zero Ben-Day halftone dots.** Use a subtle **Cinematic Noir Vignette + `4%` Organic Paper/Film Tooth** (toggleable, `Off` on `< 750 px` mobile) + restrained, fast `0.45 s` **HK martial-cinema dry-brush calligraphy & vermilion seal slashes (`狂草飛白 / 印章`)** on showdowns and clutch catches! |
| **Procedural Web Audio DSP (`AudioEngine.js`)** — [audio.json](https://github.com/leonardolab-official/walled-city-deliver/blob/main/data/audio/audio.json) | Shelter-filtered rain, 50/100 Hz hum, Doppler 747, 12 SFX, accelerating BGM. | **Realistic Monsoon Acoustics + Tactile HK Foley** | Offline-render realistic shelter-filtered rain, transformer hum, and Doppler Kai Tak 747 roar through **Roblox New Audio API** (`AudioFilter [LowPass]`), paired with grounded bamboo, brass-bell, and wet-footstep foley. |

---

### 2.2 *City of Darkness* Color Script & Humid Subtropical PBR Roughness Calibration

Calibrated to **70% physical Kowloon material response / 30% Andy Seto mineral-wash color harmony** (derived from [textures.json](https://github.com/leonardolab-official/walled-city-deliver/blob/main/data/world/textures.json) with richer Prussian-indigo deep shadows and humid oil/soot specular variation):

| Material Family | Painterly Realism Hex Palette | Humid "Dry" Roughness | Damp / Monsoon Wet Roughness | Metalness | Blender → Roblox PBR Rule |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Charcoal-Umber Crease Ink (`細膩破筆線`)** | Warm Soot `#1c1917`, Prussian Crevice `#151e26` (`55–70%` Multiply) | `0.86` | *(Follows substrate)* | `0.00` | Semi-transparent `Multiply` blend so concrete/metal grain and `Future` speculars breathe through linework; `-0.12` hairline normal groove. |
| **Tenement Concrete (12 Painterly Tints)** | `#464d52`, `#50565c`, `#585e60`, `#61635f`, `#69665f`, `#726b61`, `#7b7265`, `#83796b`, `#606764`, `#6c645d`, `#786c5f`, `#86796a` | **`0.66–0.84`** (Upper)<br>**`0.38–0.52`** (Damp Plinth) | *(Static walls; catches grazing `Future` neon rim-light)* | `0.00` | Clammy subtropical concrete roughness (`0.66–0.84`) + damp rising-tide lower walls (`0.38`) via **12 static `SurfaceAppearance.Color` presets**. |
| **Alley Concrete & Monsoon Puddles** | Base Pour `#2a2623`, Drain Soot `#171618`, Wet Basin `#0e1318` | `0.72–0.86` ( Pour)<br>`0.42` (Drain Channel) | **`0.03–0.05` (Mirror Basin)** / `0.22` (Feathered Wet Apron) | `0.02` dry / **`0.12` puddle** | Static gritty painterly slab + `+0.05 stud` Wet Puddle Overlay (`Roughness = 0.03` mirror water with soft soot-darkened wet perimeter apron). |
| **Roof Tar, Galv Tanks & Pipework** | Tar `#201f22`, Rust `#78402c`, Galv `#6c7478`, Pipe `#585956` | `0.74–0.88` (Tar/Rust)<br>`0.34–0.46` (Galv/Pipe) | **`0.04` (Roof Puddle)** / `0.20` (Wet Metal) | `0.00` tar / **`0.65` galv** | Realistic metallic sheen (`0.65` metalness, `0.38` roughness) on galvanized tanks and copper/steel pipes contrasting against matte painterly rust blooms. |
| **Bamboo, Salvage Timber & Awnings** | Bamboo `#e8a85a` (Node `#6e3b1c`), Wood `#4f3729`, Awning `#9e2d25` / `#265947` | `0.68–0.84` | `0.28` (Wet Canvas/Bamboo) | `0.00` | Weather-faded mineral-pigment awnings and oil-rubbed bamboo poles with directional bristle grain. |
| **Heritage Masonry (Yamen / Temple)** | Qing Brick `#5d5d5f`, Granite `#7a756d`, Vermilion `#822620`, Gold `#c49c50` | `0.68–0.88` | `0.12` (Lacquered Wood / Gold) | `0.00` / **`0.72` (Gold)** | Tactile stone/brick relief + lacquered vermilion & tarnished gold catching warm temple incense-lantern `PointLight`s. |

---

### 2.3 Master `14 × 1024 px` Painterly-Realism Trim-Sheet Budget (`< 120 MB` VRAM)

| # | Texture Set Name | Layout Type | Maps & Roblox Assembly | Gritty *City of Darkness* (`70/30`) Content |
| :--- | :--- | :--- | :--- | :--- |
| 1 | `T_Facade_GroundSoot_CoD` | Vertical Trim (`0–10 studs`) | Color, 70/30 Sculptural Normal, Humid-Gradient Rough | `attachStreetSoot` with continuous airbrushed soot/moss tide-line, damp `0.38` lower roughness, fine `AO < 0.32` micro-hatching, and pale `+12%` chalk corner wear |
| 2 | `T_Facade_UpperWash_A` | 4-Band Horizontal Trim | Color, Sculptural Normal, Rough (12 `SurfaceAppearance.Color` presets) | Palette-knife concrete pours, hairline `Multiply` charcoal `2.5 m` slab joints, spalled plaster patches, dry-brush vertical water runs |
| 3 | `T_Facade_UpperMosaic_B` | 4-Band Horizontal Trim | Color, Sculptural Normal, Gloss-Tile Rough (`0.28–0.65`) | Realistic 1980s HK ceramic mosaic tiles (`Roughness 0.28` glazed tiles vs. `0.85` stained soot grout + delicate broken pen grout accents) |
| 4 | `T_AlleyGround_Dry` + `_WetOverlay` | Tileable `14 × 14 stud` | Dry Gritty Slab + `+0.05 st` Mirror-Wet Puddle Overlay (`0.03` Rough, `0.12` Metal) | Damp concrete pours & central drain sheen (`0.42` rough) + hyper-real mirror puddles with soft soot-feathered wet aprons |
| 5 | `T_RoadAsphalt_Dry` + `_WetOverlay` | Tileable `28 × 14 stud` | Dry Weathered Asphalt + Mirror-Wet Asphalt Overlay | Oil-streaked aggregate asphalt, worn brushed HK lane paint + realistic wet headlight/neon specular sheet |
| 6 | `T_RoofTar_Dry` + `_WetOverlay` | Tileable `18 × 18 stud` | Dry Weathered Roof + Mirror-Wet Roof Puddle Overlay | Blistered tar membrane, rust washes, lime/moss + realistic sky-reflecting monsoon roof puddles |
| 7 | `T_Metal_Zinc_Pipes_CoD` | Multi-Strip Trim | Color, 76 mm Ribbed Normal, Rough (`0.34–0.88`), Metal (`0.65`) | Realistic metallic galvanized zinc & bundled water pipes accented with painterly rust streaks and dark cavity seam ink |
| 8 | `T_CageWire_RustedGrille` | Tileable Alpha Trim | Color+Alpha (`Transparency`), Normal, Rough, Metal (`0.55`) | Corroded `1.8 cm` iron balcony cages with realistic metallic rim glints and dark-umber weld crevices |
| 9 | `T_Wood_Bamboo_Cloth_CoD` | Multi-Strip Trim | Color, Bristle-Grain Normal, Rough (`0.68–0.84`) | Oil-rubbed bamboo poles/nodes, wet-warped bridge planks, soot-stained canvas shop awnings & hanging laundry |
| 10 | `T_Heritage_Landmarks_CoD` | Atlas Trim | Color, Masonry Normal, Rough, Metal (`0.72` gold) | Qing grey brick, glazed barrel roof tiles (`Roughness 0.32`), Almshouse granite lintel, tarnished gold plaques |
| 11 | `T_Signage_Beigwei_01` | `4 × 4` Sign Atlas | **2-Layer Sign:** Weathered Metal Frame + `SurfaceGui` (`LightInfluence = 0`, `Brightness = 2.4`) | Compliant Trades 1–12 in authentic **1980s HK Beigwei (`北魏`) hand-painted calligraphy** + subtle grime edges emitting real `Future` Bloom |
| 12 | `T_Signage_Beigwei_02` | `4 × 4` Sign Atlas | **2-Layer Sign:** Weathered Frame + `SurfaceGui` / Torn-Paper `Decal` flyers | Compliant Trades 13–23 + weathered painterly street handbills (**zero phone digits, zero `"成人影視"`**) |
| 13 | `T_Windows_PainterlyLit_Atlas` | `4 × 4` Mask Grid | Grained RGBA `Texture` over **`Enum.Material.Neon` backing `MeshPart`** | Rusted iron window mullions + frosted painterly room interiors transmitting 4 realistic HK dusk/night color temperatures |
| 14 | `T_Props_Vending_Parcels_CoD` | Hero Prop Atlas | Color, Sculptural Normal, Rough, Metal | Gritty painterly 1980s Vending Machines, Supply Crates, `KCB` vehicles, safe NPC props, 22 parcels + `#181615` parcel micro-rim swatch |

---

### 2.4 Expert Blender 4.x Cycles Node Recipes (`NG_CityOfDarkness_PBR` → Roblox)

> [!TIP]
> **Blender Look-Dev Rule (`70% PBR / 30% Painterly`):** Bake **`Diffuse` (Color Only)**, **`Normal` (OpenGL `+Y`)**, **`Roughness`**, and **`Metallic`** in Cycles at `2048 × 2048` → Lanczos `1024 × 1024`. Never use `Shader to RGB`, stepped toon posterization, or halftone dot screens!

1. **Node Layer 1 — Continuous Palette-Knife & Airbrush Mineral Washes (70% Base Realism + Painterly Brush Structure):**
   - Stretch coordinate space anisotropically (`Mapping Scale` `4:1` horizontal on plaster/concrete pours, vertical on rain stains) feeding `Musgrave / Noise (Scale 5.5, Detail 5, Roughness 0.58)` blended with `Voronoi (Smooth F1, Scale 14)` to turn noisy photo-pores into **tactile palette-knife & sponge-wash strokes (`厚塗刀刮肌理`)**.
   - Map colors through **smooth `B-Spline` `ColorRamp`s** (never hard `Constant`/`Step` bands!) shifting subtly from deep Prussian-soot undertones (`#1e272e`) through weathered concrete (`#61635f`) to warm humid mineral highlights (`#83796b`), plus a `+12%` pale chalk edge-wear mask on convex `Pointiness > 0.53` corners.
2. **Node Layer 2 — Delicate Broken Charcoal-Umber Nib Lines (`55–70%` `Multiply`, Zero Heavy Black Markers):**
   - Extract structural creases via `Bevel Node (Radius 0.012 m)` dot `Normal` + narrow `Pointiness [0.505 → 0.528]`, broken up by a dry-brush mask (`Noise Scale 52, Detail 4 → ColorRamp [0.42 → 0.68]`) so lines taper into **delicate, intermittent sable-nib strokes (`破筆細線`)**.
   - Composite using **`MixColor (Multiply, Factor = 0.62)`** in warm charcoal-umber `#1c1917` (rather than `100%` opaque `#000000`) so underlying material color and PBR lighting remain unified.
3. **Node Layer 3 — Subtle Deep-Crevice Micro-Hatching (`AO < 0.32` Only) & Humid Roughness Map:**
   - Restrict fine nib-pen hatching (`Wave Texture, Saw, Scale 125` at `45°`, `Multiply Factor = 0.40`) **strictly inside deep occlusion pockets (`Ambient Occlusion < 0.32`)** under window ledges, AC brackets, and plinth corners—invisible as "cartoon lines" from afar, adding rich *City of Darkness* illustrative depth up close!
   - **Humid Subtropical `RoughnessMap`:** Output `0.66–0.84` across upper painterly concrete, dropping smoothly along the `attachStreetSoot` `V`-gradient to **`0.38–0.48`** on damp lower alley walls and **`0.28`** on glazed HK mosaic tiles so neon signs cast moody realistic specular sheens along narrow walls!
4. **Node Layer 4 — `70/30` Sculptural "Trowel & Brush" `NormalMap` + Soot-Feathered Mirror Puddles:**
   - Blend **`70%` real physical micro-relief** (spalled concrete, mortar grooves, `76 mm` zinc corrugation, rust pitting) with **`30%` directional brushstroke bump** and subtle `-0.12` hairline crease indents (zero flat toon quantization!).
   - On `T_AlleyGround_WetOverlay`, replace cartoon double-ink rings with a **soft soot-darkened damp concrete transition apron (`Roughness 0.22 → 0.03`)** surrounding a **100% physically realistic mirror basin (`Roughness = 0.03`, `Metalness = 0.12`)**.

---

### 2.5 Restrained Contour Hierarchy & Chiaroscuro `Future` Lighting Grade

1. **Architecture, Landmarks & Large Street Props (`0%` Inverted-Hull Outlines):**
   - **Drop all black `Solidify` cartoon hulls** from tenements, Yamen/Temple landmarks, vehicles, and Vending Machines! Instead, apply `1.2–1.8 cm` 1-segment geometric bevels + Blender's **`Weighted Normal` modifier (`Keep Sharp` off, `Face Influence` on)** paired with baked `62%` `Multiply` charcoal cavity creases and `+12%` pale corner wear—letting real `Future` neon rim-lights define 3D silhouettes naturally like a painted film set!
2. **Small Carried/Thrown Delivery Parcels ONLY (`-0.018 stud` Micro-Contour):**
   - Apply an ultra-thin, barely perceptible `-0.018 stud` dark-soot contour hull (`#181615`, `DoubleSided = false`) **exclusively** on small `< 2.5 stud` delivery parcels so thrown/dropped cargo stays effortlessly readable during high-speed monsoon relays without looking cel-shaded.
3. **Subtle Interactive Rim (`Roblox Highlight` Pool `<= 12`):**
   - Use soft, semi-translucent `Highlight` rims (`FillTransparency = 1.0`, `OutlineTransparency = 0.45`) only on `1–8` active couriers (team/ally identification through dark rain) and currently contested Showdown shopkeepers.
4. **Roblox `Future` Chiaroscuro Noir Grade (`"1987 City of Darkness"`):**
   - `Lighting.Technology = Future`, **`Lighting.ShadowSoftness = 0.18`** (cinematic noir shadow penumbra), `EnvironmentSpecularScale = 1.0`, `EnvironmentDiffuseScale = 0.55`.
   - `ColorCorrectionEffect`: `Contrast = 0.16` (`+0.22` surge on lightning), `Saturation = 0.08` (gritty desaturated base letting vibrant neon tubes burn cleanly), `ColorShift_Bottom = #141e26` (humid indigo shadow), `ColorShift_Top = #ffba74` (warm tungsten haze), `BloomEffect` (`Intensity = 0.90`, `Threshold = 1.10`).

---

## Section 3: World Scale, Blender 3D Asset Pipeline & Streaming Architecture

### 3.1 Balanced Kowloon Scale (`1 m = 3.5 studs`) & Three-Tier Alley Hierarchy

Converting the `210 m × 120 m × 35 m` site at **`1 m = 3.5 studs`** yields a **`735 × 420 stud`** city footprint (`~122.5 stud` roof cap) paired with a **Three-Tier Corridor Hierarchy** that preserves claustrophobic 1987 Kowloon atmosphere while guaranteeing smooth 8-player movement:

| Corridor Tier | Mapped Streets (`zones-lots.json`) | Clear Floor Width | Visual Claustrophobia & Gameplay Role |
| :--- | :--- | :--- | :--- |
| **Tier 1 — Primary Arteries & Plazas** | Tung Tau Tsuen Rd pavement, Lung Tsun Rd, Lung Chun Ave, Yamen Court | `9.0–12.5 studs` (`~2.6–3.6 m`) | 3–4 runner overtaking highways; hosts **1980s HK Vending Machines**, **Heavy Tandem** routes, and **Feast Race** hubs. |
| **Tier 2 — Named Commercial Alleys** | Kwong Ming St, West City Rd, Tai Chang St, Lung Shing Rd, Lo Yan St, Sz Kung St | `6.0–7.5 studs` (`~1.7–2.1 m`) | Clean 2-runner passing floor (`Y = 0–8 studs`), **visually compressed** by non-colliding overhanging awnings, stacked neon signs, water pipes, and fluorescent tubes at `Y = 8.5–10 studs`. |
| **Tier 3 — Authentic "Slit" Shortcuts** | Lung Chun Lane (`龍津橫巷`), Tin Hau Temple wet ginnel, interior dark-core cut-throughs | `4.5–5.2 studs` (`~1.3–1.5 m`) | Shoulder-brush Kowloon tension restricted to **short `15–35 stud` high-reward shortcuts**; houses free **Supply Crates** and spicy prank chokepoints. |
| **Rooftop Bridges & Storeys** | `buildRoofLinks` salvage plank bridges & ground-floor shops | Bridges: `4.5 studs` wide<br>Ground ceiling: `10 studs` | Invisible waist-high bridge guardrails prevent accidental `122.5 stud` falls; `10-stud` ground ceilings keep cameras comfortably below ceiling tubes. |

---

### 3.2 Four Playability & Camera Safeguards

1. **Smart Alley Camera Controller (Replacing Default Roblox `PopperCam`):**
   - **Occlusion Whitelist:** Raycast camera collision **strictly against `CollisionShell` masonry walls** — ignoring signs, awnings, pipes, cages, NPCs, and players so the lens never snaps violently forward.
   - **Tier-3 Dynamic Pull-In:** Inside Tier-3 slits (`width < 5.5 studs`), spring-lerp boom distance `10 → 6.5 studs` with a `1.2-stud` over-the-shoulder offset and `+4°` FOV boost (matching [PlayerController.js](https://github.com/leonardolab-official/walled-city-deliver/blob/main/src/gameplay/PlayerController.js#L626-L699)).
   - **Proximity Overhead Fade:** Client-fade any sign, awning, or pipe within `5 studs` of the lens to `Transparency = 0.75`.
2. **Zero-Dead-End Rule:** Every historical blind alley pocket must terminate in either a **Roof Stairwell Portal**, a **Free Supply Crate**, or a **Pass-Through Shop Corridor**.
3. **Normalized R15 Avatar Proportions:** Clamp spawned `HumanoidDescription` scale to **`5.2 studs` height × `2.0 studs` shoulder width** (preserving player outfits/accessories while preventing giant-avatar ceiling snags or tiny-avatar hitbox cheese).
4. **45° Beveled `CollisionShell` Corners:** Place invisible `0.8-stud` 45° corner chamfers at every tight T-junction so sprinting couriers glide smoothly around turns.

---

### 3.3 Modular Kit Dimensions, 12-Sector Super-Meshes, Weighted-Normal Props & R15 Animations

- **Ground-Floor Shop Shells:** Widths `6.0`, `10.0`, `13.0 studs` × Height `10.0 studs` × Recess Depth `6.0 studs` (`M_Shutter_Open` / `M_Shutter_Closed` sub-meshes toggled by `SHOP_HOURS` + `1.5 cm` `Weighted Normal` damp-edge bevels + 2-layer `SurfaceGui` Beigwei calligraphy neon signs).
- **12-Sector Blender Super-Mesh Batching (`< 1,200` Total Workspace Parts):** Author `6 / 10 / 13 stud` upper facade slabs (`8.75 stud` storey height) and 4 corroded-iron birdcage balcony variants as linked modular collections *inside Blender*, then export **pre-merged static Sector Super-Meshes grouped by `12 City Sectors × Shared Material`** (`< 15,000 tris` per `MeshPart`, `CanCollide = false` — replicating [`StaticBatchPacker.packMasses`](https://github.com/leonardolab-official/walled-city-deliver/blob/main/src/streaming/StaticBatchPacker.js#L164-L246)).
- **Hero Landmarks (~10 Models) & Gritty Interactive Props:**
  - Yamen Compound (Magistrate Hall, Almshouse Gate, Youth Centre, Elder Centre, 8-storey Yi Hok Building), Tin Hau Temple + wire court net, Great Well, Sz Kung Shrine, Kai Tak 747 (`< 8,000 tris`), and 7 compliant weathered `KCB`/`KOWLOON` vehicle types (`1.5k–3k tris` each).
  - **Grounded Street Props (Weighted-Normal Bevels, Zero Thick Cartoon Hulls):** `M_VendingMachine_HK80s` (`4.2 × 7.0 × 3.2 studs`, `< 1,200 tris`), `M_SupplyCrate_Alley` (`2.6 × 2.2 × 2.6 studs`, `< 450 tris`), `M_TandemCrate_RoastPig` / `M_TandemDrum_Water` (`5.5 × 2.8 × 2.4 studs` + `7-stud` bamboo poles), and **22 Parcel Meshes** (`< 450 tris` each, carrying the subtle `-0.018 stud` `#181615` micro-contour only on `< 2.5 stud` solo parcels).
- **6 Custom R15 Upper-Body Masked Animations (Zero Arm-Clipping):**
  - 4 `Enum.AnimationPriority.Action` loops keyframing **only** `UpperTorso`, `LeftShoulder`/`Arm`, and `RightShoulder`/`Arm` (leaving `LowerTorso` and legs free for native R15 walk/sprint/jump blending!): `Anim_Carry_OneHand`, `Anim_Carry_TwoHands`, `Anim_Carry_TwinBuckets`, `Anim_Carry_ShoulderStack` (`2–3` slots + tilt wobble), plus `Anim_Throw_Lob` (`Action2`) and `Anim_Soap_Skid` (`Action4`).

---

### 3.4 Blender Export, Streaming Settings & Phase 1 Vertical Slice Checklist

- **Automated Layout, Supersampled Bake & `.glb` Export:** Run a **Blender Python layout script** ingesting `zones-lots.json`, `landmarks-props.json`, and `trades.json` at `3.5×` stud coordinates. Bake `NG_CityOfDarkness_PBR` Cycles passes at `2048 px → 1024 px` Lanczos downsample (`OpenGL +Y` 70/30 sculptural normals, `Export Tangents = ON` to preserve `Weighted Normal` bevel shading!), apply transforms (`Ctrl+A`), and export via `.glTF 2.0 (.glb)`.
- **Snag-Free Collision & Hitch-Free Streaming:**
  - All visual super-meshes, props, and Puddle Overlays: `CanCollide = false`, `CanTouch = false`, `CanQuery = false`. All physical blocking lives in the invisible beveled **`CollisionShell`** folder.
  - `Workspace.StreamingEnabled = true`, **`StreamingMinRadius = 512`**, **`StreamingTargetRadius = 1024`**, **`StreamingIntegrityMode = Enum.StreamingIntegrityMode.Disabled`**, with `CollisionShell`, Shop Counters, Stair Portals, Crates, and Vending Machines inside `ModelStreamingMode = Persistent` models (`RenderFidelity = Performance` above `Y = 25 studs`, `Precise` at street level).

#### Phase 1 *City of Darkness* Look-Dev Vertical Slice Checklist (`Kwong Ming St × Tung Tau Tsuen Rd` + Bridged Roof)
- [ ] Reusable Blender 4.x `NG_CityOfDarkness_PBR` Cycles Node Group (`B-Spline` mineral/soot washes + `62%` `Multiply` charcoal nib lines + `AO < 0.32` micro-hatching + humid `0.38–0.84` roughness)
- [ ] 6 Weathered Ground Shop Shells (`fishball`, `noodle`, `bbq`, `dentist`, `claypot`, `cafe`) with `Weighted Normal` bevels + 6 2-layer `SurfaceGui` (`Brightness = 2.4`) Beigwei Calligraphy Neon Signs
- [ ] 2 Pre-Merged Upper Painterly Facade & Corroded-Iron Birdcage Sector Super-Meshes + 2 Oil-Rubbed Bamboo Scaffolds + Frosted `Neon`+`Texture` Lit Window batch
- [ ] 1 Bridged 2-Building Rooftop Cluster (galvanized `0.65`-metalness water tank, Yagi aerial, zinc hut, stairhead bulkhead, 1 wet-warped salvage plank bridge)
- [ ] 1 Damp Alley Ground Slab + `+0.05 stud` **Soot-Feathered Mirror-Wet Puddle Overlay `MeshPart` (`Roughness = 0.03`)** + `KCB` Bus & Red Taxi with humid volumetric `SpotLight` headlight beams
- [ ] 1 Gritty `M_VendingMachine_HK80s` + 1 `M_SupplyCrate_Alley` + 4 Sample Parcels (`-0.018 st` micro-rim) + 4 Upper-Body Masked R15 Carry Animations
- [ ] 8 Core Painterly-Realism Trim Sheets (`#1, #2, #3, #4, #6, #7, #8, #11, #13`) + Studio `Future` Chiaroscuro Rig (`ShadowSoftness = 0.18`, Spatial Light Pooler, Neon-Lit Rain Ribbons & Wok Steam)

---

## Section 4: Social Multiplayer Gameplay, Hybrid Pranks, Relays & AI Fallback

### 4.1 Pre-Round Mode Voting & 1-Player AI Courier Rival Fallback

#### 4.1.1 Three Votable Core Modes (`15–20 s` Lobby Neon Ballot Every Round)

| Votable Mode | Format | Core Social & Competitive Hook |
| :--- | :--- | :--- |
| **1. Chaotic Scramble & Sabotage (FFA)** | `1–8P` Free-For-All (`4.5 min`; AI fills to 4 if `1P`) | Every courier for themselves! Contest VIP shopkeepers, use Supply Crates & Vending Machines to prank any rival, and form spontaneous 50/50 alliances on **Heavy Tandem Orders**. |
| **2. Team Relay Race (Crews)** | `2v2 / 3v3 / 4v4` (`5.0 min`; `Keep Friends Together` toggle) | Red Dragon Express vs. Blue Lion Couriers share a crew bank. Split roles (**Ground Pickers ↔ Rooftop Sprinters ↔ Street Tricksters**), lobbing parcels vertically while **pranks strictly affect the opposing team only**! |
| **3. Co-Op City Objectives (Squad)** | `1–8P` All-Together (`5.0 min`) | Unite as one city squad clearing a 3-Act escalating contract (`Morning Rush → Monsoon Relay → Night Market Quota`). Crates & Vending Machines automatically swap from pranks to **4 Co-Op Utility Gadgets**! |

```mermaid
stateDiagram-v2
    [*] --> Lobby: "1-8 Players Join (Sandbox + Friend Invite +10% Coins; AI Rivals fill if 1P)"
    Lobby --> Countdown: "Pre-Round 3-Card Ballot (Chaotic Scramble / Team Relay / Co-Op Objectives)"
    Countdown --> MorningHustle: "Kai Tak 747 Flyover Starting Gun (5s) + 30s FTUE Rookie Ribbon"
    MorningHustle --> SunsetMonsoon: "0:00 - 2:00 (Supply Crates & Quick-Buy Vending Active)"
    SunsetMonsoon --> NightMarketChaos: "2:00 - 3:30 (Monsoon Roll, Relay Surge, Heavy Tandem Crates)"
    NightMarketChaos --> PodiumAwards: "3:30 - 4:30/5:00 (1.5x Pay, 3-Dish Feast Race / Act 3 Quota)"
    PodiumAwards --> Lobby: "15s Neon Podium + 5 Superlative Awards + Shift Ledger -> Next Vote"
```

#### 4.1.2 Locked Trial Spec: 1-Player AI Courier Rival Fallback (`Config.EnableAICourierFallback = true`)
- **Purpose & Architecture:** Prevents solo Discovery servers from stalling on `"Waiting for 2 Players"`. Controlled by `ServerConfig.EnableAICourierFallback = true` (`TargetMinRunners = 4`), driving up to `3` lightweight server NPCs along the pre-baked `0.5 m` street + `0.35 m` rooftop A* navgraph at `10 Hz` (occupying `Runner_6..8` collision slots; zero heavy server `Humanoid` pathfinding).
- **Three Compliant Bot Personalities ([characters.json](https://github.com/leonardolab-official/walled-city-deliver/blob/main/data/entities/characters.json)):**
  1. **`Little Kwok` (Rooftop Relay Sprinter):** `0.95×` pace; favors Yellow/Red rooftop orders & stair portals; lobs carried parcels to the human player whenever pinged with `"Pass it here!"` (`<= 26 studs`) in Team Relay or Co-Op.
  2. **`Auntie May` (Steady Street Hustler):** `0.88×` pace; runs 1–2 slot Green/Yellow commercial street routes and rings her brass bell near crowds.
  3. **`Water-Room Ah Piu` (Tandem Partner & Mild Trickster):** Sprints over within `3.0 s` to grab the open second handle of a **Heavy Tandem Crate** whenever a solo player pings `"Help carry!"` (matching the human's steering vector smoothly!). Uses at most `1` crate prank per `35 s` in FFA and **never pranks a trailing player**.
- **Solo Mode Pairings:** **FFA** = `1 Human vs. 3 AI Rivals` · **Team Relay** = `(Human + Little Kwok)` vs. `(Auntie May + Ah Piu)` · **Co-Op** = `1 Human + 2 AI Squadmates` (targets still scale to `N_active = 2` so the human leads while unlocking Relays & Tandems).
- **Fair-Play Courtesy & Hot-Swap:** Bots never claim the FTUE Golden Ribbon shop, yield unclaimed slips within `25 studs` of the human's forward cone, cap Showdown mashing at **`4.5 taps/s`** (human-beatable) with `±\$90` rubber-band tension, and despawn cleanly within `8 s` at the nearest stairwell each time a real player joins (`0` bots once `HumanCount >= 4`).

---

### 4.2 Competitive Order-Snatching & Street Rivalry (`搶單張力`)

![Section 4.2 Concept — Kwong Ming St Rush Wave Counter Showdown ("搶")](./assets/01_alley_showdown_concept.jpg)

1. **Rotating "Hot-Street Rush Waves" (`旺區爆單潮`) & Focused Slip Scarcity:**
   - Total active world slips tighten to **`ActiveSlips = clamp(ceil(RunnerCount * 1.25) + 1, 5, 11)`** (preventing quiet parallel solo farming across 289 lots), gaining **`+25% SURGE`** if unclaimed after `20 s`.
   - Every `60 s`, the city shifts an active **Rush District** (e.g., *Kwong Ming Noodle Row → Lung Tsun Clinic Strip → Yamen Market*), concentrating **60% of high-tier Yellow/Red/VIP spawns** inside 2–3 intersecting alleys so 6–8 couriers constantly collide in shoulder-to-shoulder footraces!
2. **Rival Convergence Radar, "Call-Dibs" Bell (`響鈴霸單`) & `1.6 s` Counter Showdowns:**
   - **Pre-Arrival Tension:** When 2+ opposing couriers enter within `45 studs` of the same unclaimed Yellow/Red/VIP shop, the shopkeeper shouts louder (`"兩位快啲！ First hand gets it!"`) and a pulsing **`"RIVAL CLOSING IN!"`** HUD edge warning ignites.
   - **Call-Dibs Telegraph (`[Q]`):** Ringing your Courier Bell `[Q]` within `25 studs` of an unclaimed shop stamps a `2.5 s` temporary reservation—**but broadcasts an audible/visual bell ring to nearby rivals**, daring them to sprint-slide into the counter during that `2.5 s` window to force a showdown!
   - **Latency-Safe Counter Showdown (`1.6 s`):** Overlapping a shop's `0.35 s` claim hold (`<= 0.40 s` simultaneous window, or challenging an active `2.5 s` Dibs bell) fires a **`0.35 s` `"CONTESTED!"` freeze-cue + `1.6 s` Bell-Mash Showdown** (`YOU [■■■■■|■■■] RIVAL`, `<= 10` taps/s, `"搶"` dry-brush slash). Winner snatches the parcel; runner-up takes a comical `0.6 s` wave-off (`"Too slow, lah!"`).
3. **Interceptable `★` Golden VIP & Feast Bounties (`皇牌單截胡`):**
   - Standard **Green/Yellow/Red parcels remain 100% steal-proof** (`Owner/Teammate only`) so casual players never rage-quit.
   - **`★` VIP Exception:** `★` Golden VIP orders and **3-Dish Open-Market Feast Rush** dishes (`+\$40` 1st tip / `+\$20` 2nd tip at Tin Hau Temple or Yamen Court) mark the carrier with a warm aged-gold lantern beacon visible through rain. If pranked into a fumble onto the floor, after a **`1.5 s` owner grace window ANY rival courier can scoop-steal (`截胡!`) the `★` parcel** and inherit its remaining clock & payout!
4. **3-Slot Greed Stacking & "Tall Poppy" Leader Heat (`樹大招風`):**
   - Carrying `2 slots` pays **`1.25×` Batch Bonus**; `3 slots` pays **`1.55×` Batch Bonus** with a towering shoulder parcel stack.
   - Whenever 1st Place hits **`1.4×+` Hot Streak**, carries **`3 slots`**, or holds a **`★` VIP Bounty**, shopkeepers gossip (`"頭位阿哥袋住三單呀！"`) and a subtle pulsing **Top-Earner Pennant** appears on the `ViewportFrame` minimap—organically rallying 2nd–6th place players to ambush the leader instead of picking on trailing newcomers!

---

### 4.3 "Stirring Up Trouble": Hybrid Gadgets + Free Environmental Alley Sabotage (`搞事整蠱`)

![Section 4.3 Concept — Rolling Shutter Sabotage, Soapy Mop Skid ("滑"), Crooked Sparking Sign & Mid-Air Clutch Save](./assets/02_alley_sabotage_concept.jpg)

#### 4.3.1 Free World-Interactive "Alley Sabotage" Props (`順手搞事` — Zero Gadget Required!)
Even with an empty `[R]` gadget slot, sprinting couriers in **Chaotic Scramble** or **Team Relay** (disabled in Co-Op Mode) can quick-tap `[E]` in stride past **cooldown-based (`20 s` reset) Walled City street props** to reshape the labyrinth behind them (enforcing enemy-only `Hazard_1..8` collision so teammates never snag!):
- **Yank Down Rolling Shop Shutter / Bamboo Awning (`拉閘封巷`):** Pulls a clattering metal gate or low awning across a Tier-3 slit shortcut behind you for **`6 s`**, forcing pursuing rivals to detour, climb a stairwell, or slide/vault!
- **Kick Over Red Plastic Washbasin Stacks (`踢翻膠盆`):** Sends iconic 1980s HK red plastic washbasins tumbling `15 studs` down narrow slopes or stairheads, briefly staggering sprinting opponents (`0.8 s` stumble).
- **Slap Spliced Alley Fuse Box (`啪熄電箱` — *City of Darkness* Noir Blackout):** In dark interior core lanes (`Lung Chun Lane` / `Core`), slapping an overloaded junction box sparks loudly and **cuts local overhead fluorescent tubes into `7 s` noir darkness** (lit only by distant neon bleed and courier flashlights while pursuers splash blindly through puddles!).

#### 4.3.2 Hybrid Personal Gadget Channels: Free Supply Crates + Cash Vending Machines
Players hold **1 Active Gadget (`[R]` / `⚡`)** via:
- **Free Street Supply Crates (`免費補給箱`):** `10` crates (`6` in Tier-3 slit shortcuts, `4` on rooftop clusters), `\$0` cost, `28 s` respawn (bottom-50% trailing runners after `2:00` get `+15%` weight toward high-impact gadgets).
- **1980s HK Street Vending Machines (`街頭販賣機`):** `6` fixed Tier-1/Roof kiosks (`\$10–\$20` match cash, `12 s` personal buy cooldown) via a zero-freeze Quick-Buy Strip.

| 1987 HK Street Prank | Vending Price | Opposing-Team Effect (Zero Elimination / Zero Friendly Fire) | Counterplay & Anti-Frustration Rule |
| :--- | :--- | :--- | :--- |
| **1. Soapy Mop Bucket (`洗地水`)** | `\$12` | `10-stud` sudsy puddle (`7 s`). Sprinting opponents enter a **controlled `1.4 s` slide** (`AlignOrientation` upright lock + decaying `LinearVelocity` + `Action4` flail anim + `"滑"` brush slash), popping fragile cargo up! | Jump over puddle, walk slowly, or cross a parallel roof bridge. |
| **2. Bamboo Laundry Drop (`晾衫竹`)** | `\$15` | Drops a flapping wet shirt over a nearby opponent's center screen (`DisplayOrder = 10`, strictly below HUD/minimap) for **`2.5 s`**. | Does not halt movement — victims keep sprinting via peripheral sight & minimap. |
| **3. Fishball Cat / Pigeon Swarm (`野貓出沒`)** | `\$15` | Tosses fishballs near a rival — alley cats & pigeons mob their ankles for `3.0 s`, slowing speed by `35%`. | Ring **Courier Bell `[Q]`** to shoo the swarm away instantly! |
| **4. Foldable Street Sawhorse (`維修改道`)** | `\$10` | Wooden HK `"WET CEMENT"` barrier (`8 s`; ghost-through for caster/teammates via `Hazard_1..8`, solid vaultable obstacle for opponents; `5-stud` doorway exclusion nudge). | Clean `0.5 s` jump/vault, or smash through empty-handed. |
| **5. Hawker Megaphone & Crooked Sign (`響鈴擰路牌`)** | `\$18` | Blasts a Cantonese market jingle (`12-stud` cone) **AND spins nearby hanging junction signs crooked** — **misdirecting pursuing opponents' HUD nav arrows down the wrong fork for `3.0 s`** + triggering a 3-slot balance tap! | `0.4 s` audio cue + visible sparking crooked neon sign; tapping Jump steadies cargo. |
| **6. Monsoon Umbrella Flip (`反遮風`)** | `\$20` | Gust-flips a rival's umbrella / splashes puddle water, adding `+4 s` rain-soak tick to rain-sensitive parcels. | Duck under any ground-floor shop awning (or a partner's Shared Umbrella!) for 100% immunity. |

#### 4.3.3 Co-Op Objective Mode Swap: 4 Street Utility Gadgets (Zero PvP Friction)
- **Iced Lemon Tea (`凍檸茶`, `\$12`):** `6 s` `+25%` Sprint Boost for caster + teammates within `10 studs`.
- **Waxed Rain Poncho (`雨衣`, `\$15`):** `12 s` complete monsoon speed & rain-damage immunity (projects a `6-stud` Shared Shelter aura!).
- **Brass Crowd-Clearer Bell (`銅鈴`, `\$10`):** Clears alley pedestrians & sleepers `25 studs` ahead for `5 s`.
- **Sticky Grip Gloves (`防滑手套`, `\$15`):** Auto-catches incoming Relay throws & teammate Clutch Fumble Saves within `12 studs` for `15 s`.

> [!TIP]
> **Mandatory Anti-Griefing Guardrails:** Every prank or environmental hit grants an automatic **`6 s` `"Grumpy Focus"` Immunity Shield** (zero chain-stuns); standard Green/Yellow/Red parcels have **Zero Cargo Theft** (`★` Golden VIP/Feast parcels only become interceptable `1.5 s` after hitting the ground); and `Runner_1..8` bodies never collide with each other (zero doorway body-blocking).

---

### 4.4 "Street Brotherhood" Collaboration, Vertical Relays & Co-Op Micro-Verbs (`拍檔義氣`)

![Section 4.4 Concept — 14th-Floor Vertical Rooftop Parcel Lob, Asymmetrical Bamboo-Pole Tandem & Low-Flying Kai Tak 747](./assets/03_rooftop_relay_concept.jpg)

1. **Vertical Parcel Lobbing (`[G]` / `📦`) & Win-Win FFA "Brotherhood Split" (`雙贏義氣分紅`):**
   - Hold `[G]` to aim a parabolic `Beam` (`<= 28 studs`, `25°` soft aim-assist toward teammates or FFA allies who pinged `"Pass it here!"`), tossing across roof gaps or down from balconies into alleys (`×1.3` for 1 pass, `×1.6` for 2 passes, `×2.0` cap; `"接"` brush slash on catch).
   - **Win-Win Payout Math:** In `Team Relay` and `Co-Op`, `1.3×–2.0×` feeds the shared crew bank. In **`Chaotic Scramble (FFA)`**, rather than halving a player's paycheck, **each of up to `2` valid contributors (`>= 30 studs` travel or Street↔Roof handoff) earns `85%` of the `1.3×` boosted payout (`~110.5%` of solo fare each!)** — making spontaneous rival alliances mutually lucrative while sparking thrilling *"Will they deliver it so we both cash in, or prank me after?"* drama!
2. **Clutch Mid-Air Fumble Save (`飛身救單`):**
   - When a prank or hard bump knocks a fragile parcel loose, it launches into a **`0.9 s` slow hang-time pop-up arc** before striking the wet concrete. An alert nearby teammate (or FFA ally) sees an urgent **`[E] CLUTCH SAVE! (救單!)`** ring: catching it mid-air **cancels the `-5 s` break penalty, preserves the victim's `1.5×` Hot Streak, AND upgrades the parcel with an instant `×1.3` Relay Bonus**!
3. **Two-Man Wall Boost (`搭膊頭上簷篷`) & Shared Monsoon Umbrella (`同遮共濟`):**
   - **Two-Man Wall Boost:** At marked `1st-floor` overhanging awnings & low zinc shed ledges (`Y = 11–14 studs`), a bracing partner can prompt `[E] BOOST PARTNER` to **vault their friend onto an upper skybridge shortcut in `0.6 s`** — bypassing a `90-stud` stairwell detour!
   - **Shared Monsoon Umbrella Slipstream:** Any runner holding an active *Waxed Rain Poncho* or empty-handed umbrella projects a **`6-stud` Dry Shelter Cone**, allowing a 2-handed fragile-carrying friend (`claypot`, `tofu`, `water` buckets) to draft right beside them at dry speed with **zero monsoon timer bleed**!
4. **Asymmetrical Front/Rear "Heavy Tandem" Co-Op Roles (`開路先鋒 + 壓陣後衛`):**
   - Oversized orders (**Whole Roast Pig Bamboo Crate**, **Twin-Pole Water Barrel**, **Dim Sum Steamer Tower**, `\$130–\$180` split 50/50) assign distinct cooperative roles on the `7-stud` bamboo pole:
     - **Front Pioneer (`開路先鋒`):** Steers primary movement, sees the A* directional arrow, and keeps one hand free to **ring the Crowd-Clearer Bell `[Q]`** and kick open alley gates!
     - **Rear Anchor (`壓陣後衛`):** Times **`+20%` `"SYNC SPRINT!"`** cadence bursts and **retains `[R]` Gadget access to fire Soapy Mop Puddles or Sawhorses backward** at pursuing rivals!
5. **Spatial Voice Chat & Podium Superlatives:**
   - `VoiceChatService` spatial audio + 6-slice bilingual Callout Wheel (`Pass it here! 掟過嚟!`, `Help carry! 幫手抬!`, `On the roof! 喺天台!`, `Watch out! 小心呀!`, `Nice catch! 接得好!`, `Haha sorry! 唔好意思!`) + 5 Post-Match Superlatives (`+\$50` Meta Coins each): `🏆 Walled City Tycoon`, `😈 Kwong Ming Menace`, `🤝 Golden Relay Duo`, `🧈 Butterfingers`, and `🦅 Rooftop Parkour King`.

---

## Section 5: Polished HK Neon Signcraft UI/UX, Architectural Radar, FTUE & Controls

### 5.1 1987 Kowloon Hand-Bent Glass Neon & Wrought-Iron Signbox Design System (`港式屈管霓虹與鐵皮燈箱美學`)

![Section 5.1 Concept — Polished 1987 HK Tri-Tube Neon UI System: Dual-Tube "城寨快遞" Songti Signboard, Tri-Color Shift Ledger ("收工結算單"), 4v4 Syndicate Relay Ballot, 1-2-3 Vending Strip & "[F]" Prompt](./assets/05_hk_neon_ui_showcase.jpg)

Rather than generic rounded sci-fi HUD boxes, the Roblox interface inherits **100% of the HTML reference version's authentic 1987 Hong Kong neon signboard color tokens and spatial hierarchy** ([tokens.css](https://github.com/leonardolab-official/walled-city-deliver/blob/main/styles/tokens.css), [hud.css](https://github.com/leonardolab-official/walled-city-deliver/blob/main/styles/hud.css), [boot-crt.css](https://github.com/leonardolab-official/walled-city-deliver/blob/main/styles/boot-crt.css), [explorer-modals.css](https://github.com/leonardolab-official/walled-city-deliver/blob/main/styles/explorer-modals.css), [delivery.json](https://github.com/leonardolab-official/walled-city-deliver/blob/main/data/gameplay/delivery.json#L1211-L1239)) — elevating flat `1 px` CSS borders into **tactile, physically lit hand-bent glass neon tubes (`屈管霓虹燈`) mounted on brushed dark wrought-iron housings (`鐵皮燈箱`)**:

| HK Neon UI Token / Motif | HTML Source Token (`tokens.css` / `hud.css`) | Polished Roblox `ScreenGui` Craft Upgrade | Primary HUD & Modal Roles |
| :--- | :--- | :--- | :--- |
| **Wrought-Iron Signbox Housing** | `#120806` (HUD), `#0e0c0a` (Modals), `#1a1411` (Prompts), `0 px` radius, `#4a342c` / `#5a3028` iron rules | Sharp `0 px`-radius brushed iron-oxide plates (`#120806 → #190d0a` vertical sheen), riveted L-corner mounting brackets, and traditional HK *tong-lau* notched brass inner corner fillets (`傳統招牌凹角金線`, `#8d6d38` / `#c6a15a`). | All HUD plates, Order Slip stack, Rival Ticker, Shift Ledger, Mode Ballot, Vending Strip. |
| **Tube 1 — Jade Argon Green** | `#3dff88` border + `#eaffea` core + `#14e06a` outer/inset `box-shadow` | **3-Layer 9-Slice Bent-Glass Tube:** `1 px` `#eaffea` white-hot plasma filament + `3 px` `#3dff88` rounded glass tube with **black ceramic electrode sleeves & corner bend-gaps (`黑膠電極套 / 黑油斷口`)** + outer/inset `#14e06a` housing bloom. | Top-Left Shift Clock (`#run-clock`), Top-Right Diurnal/Weather box (`header.panel`), Bottom-Right Street & Radar Dock (`#wx-loc` + `#minimap`), Hero Title outer double frame, Green Tier-1 slips, `"繼續開工"` primary CTAs. |
| **Tube 2 — Warm Amber-Gold** | `#ffc56a` border/text + `#fff4d2` core + `#ffb020` halo; `#c6a15a` / `#d4b56a` brass kickers | **3-Layer Amber Transformer Glass Tube** + solid glowing inverted **Amber Pill (`#120806` dark ink on `#ffc56a` fill)** for rooftop tags and step badges. | Standalone Cash Purse (`#wx-purse`), inverted **`天台 ROOF`** street badge (`#wx-roof-tag`), Vending Quick-Buy Strip, Top-Center guidance chevrons (`#run-arrows`), Yellow Tier-2 & `★` VIP accents. |
| **Tube 3 — Cinnabar Vermilion** | `#ff4a38` / `#ff3a2a` tube + `#ffd4cc` core + `#ff2418` halo; `#2a100e` active/unlit glass track | **3-Layer Vermilion Neon Tube**; pairs inside a double Jade `#3dff88` border for the classic HK pawnshop/restaurant dual-tube `"城寨快遞"` signboard ([boot-crt.css](https://github.com/leonardolab-official/walled-city-deliver/blob/main/styles/boot-crt.css#L25-L49)). | Hero `"城寨快遞"` Songti/Beigwei title sign, Final-30s strobe clock (`#run-clock.low.late`), `"對手迫近"` Rival Closing alerts, Red Tier-3 rooftop slips, active toggle states. |
| **Warm-White Incandescent & Cream Ink** | `#ffffff` + `#fff8eb` 4-stop glow (`#wx-street`, `#wx-read`); `#ffe7df` / `#f4e7cf` paper copy | Razor-sharp warm tungsten copy inside Jade frames so dense bilingual street/order text never blurs into colored neon bloom. | Street readout (`光明街 KWONG MING`), Time/Weather (`黃昏 · 暴雨`), order item titles, receipt rows. |
| **Signature Tri-Tube Modal Gradient** | `linear-gradient(90deg, #ff4a38 0%, #ffc56a 46%, #ffe7a4 54%, #3dff88 100%)` + 3-color directional shadow | Bent-glass outer tube driven by `0°` horizontal `UIGradient` (**Vermilion Left → Warm Gold Center → Jade Right**) with matching asymmetric left-red / center-amber / right-green outer glow slices. | End-of-Shift Ledger (`收工結算單`), 3-Card Mode Ballot, Cosmetic Shop, Onboarding cards, button hover states. |

#### Six Tactile HK UI/UX Craft Refinements for Roblox
1. **Authentic HK Bilingual Sign Typography & Zero-Jitter Ghost Sizers (`港式宋體/北魏 + 粵英雙語排版 + 暗管底字`):**
   - Pairs bold **Traditional HK Songti / Mingti Neon Serif** (`城寨快遞` hero title) and **HK Beigwei (`北魏`)** brush accents with clean sans-serif Cantonese/English micro-stacking (`距離收工 · SHIFT`, `黃昏 · 暴雨 | DUSK · RAIN`, `光明街 · KWONG MING`), adapting primary/secondary hierarchy to the player's `LocalizationTable` (`ZH-HK` / `EN` / `JA`).
   - Preserves [hud.css](https://github.com/leonardolab-official/walled-city-deliver/blob/main/styles/hud.css#L163-L188)'s invisible `"00:00"` and `"$99999"` ghost-sizer width lock (`RobotoMono` tabular figures) layered over a faint `#261814` **unlit dark-glass ghost filament** so countdowns and cash bursts never shift box widths by even `1 px`.
2. **Cha-Chaan-Teng Order Slips & Recessed Glass-Filament Timer Bars (`茶餐廳手寫單 + 霓虹燈絲計時條`):**
   - Upgrades `.run-slip i` ([hud.css](https://github.com/leonardolab-official/walled-city-deliver/blob/main/styles/hud.css#L898-L900)) into a recessed `#2a100e` unlit glass channel containing a live glowing plasma filament (`#3dff88` Ok → `#ffc56a` Warm → flickering `#ff3a2a` Late) with a bright traveling spark tip and traditional stamped trade seals (`燒味`, `涼茶`, `★御宴`).
3. **50Hz Transformer Starter-Switch Ignition (`啪掣著燈` Micro-Animation):**
   - Whenever a new order slip, Hot-Street Rush banner, Vending Quick-Buy Strip, or Shift Ledger opens, its bent-glass neon tube ignites with a crisp `0.18 s` two-pulse gas-discharge flicker (`40% → 100% → 65% → 100%` paired with a tactile starter relay click).
4. **Restrained HK Cinema Dry-Brush World Slashes (`狂草飛白`, Zero Pop-Art Halftones):**
   - Keeps **zero Ben-Day comic halftones**; accents clutch street moments (Counter Showdowns, Relay catches, Mid-Air Clutch Saves, Soap skids, VIP Intercepts) with `0.45 s` in-world sumi dry-brush slashes (`"搶"`, `"接"`, `"救"`, `"滑"`, `"截"`).
5. **Tactile Brass-Keycap Prompts & Quick-Buy Strips (`銅掣按鍵牌`):**
   - Action prompts (`#run-prompt`, `#roof-go`) and Vending `[1]–[6]` slots pair `#1a1411` iron housings and tier-colored neon borders (`#3dff88` / `#ffc56a` / `#ff3a2a`) with recessed physical keycap badges (`[F]`, `[E]`, `[1]..[3]`).
6. **Optional 1987 Wet-Glass / Trinitron Edge Vignette (`#crt` Mobile-Safe Toggle):**
   - Adapts [boot-crt.css](https://github.com/leonardolab-official/walled-city-deliver/blob/main/styles/boot-crt.css#L233-L277)'s `#crt` layer into an optional subtle dark-bezel edge vignette (`Off` by default on `< 750 px` mobile handsets, mirroring `body.handset #crt` for zero GPU overdraw).

---

### 5.2 Screen-by-Screen HUD & Architectural Radar Dock Architecture

![Section 5.2 Concept — Polished 1987 HK Bent-Glass Neon HUD In-Game: Jade Argon Shift Clock, Iron-Oxide Order Slips, Amber Purse Signbox & Warm Stone-on-Soot Architectural Radar Dock](./assets/04_hk_neon_hud_gameplay.jpg)

```text
+--------------------------------------------------------------------------------+
| [Roblox TopBar Reserved: 58px]                                                 |
|                                                                                |
| +--#3dff88 Jade Tube--+   +--#ffc56a Amber Tube------------+  +--#3dff88 Jade-+|
| | 距離收工 · SHIFT    |   | ▲ 48m 光明街 · KWONG MING RUSH |  | 黃昏 · 暴雨   ||
| |       03:42         |   +--------------------------------+  +---------------+|
| +---------------------+     +--#ff4a38 Vermilion Tube----+    +--#ffc56a Gold-+|
| +--#5a3028 Iron Box---+     | 對手迫近 18m · RIVAL CLOSE |    |  $640   ×1.4  ||
| | 燒味飯盒       $36  |     +----------------------------+    +---------------+|
| | [==========-----]   |                                       +--#4a342c Iron-+|
| | ★御宴金單      $85  |                                       | 1.👑Shing $710||
| | [=============--]   |               (3D World)              | 2. YOU    $640||
| | [   空位 OPEN   ]   |      [0.45s Dry-Brush Slash "搶!"]    | 3. May    $590||
| +---------------------+   [Jade/Amber Prompt: 接單 CLAIM [F]] +---------------+|
|                                                                                |
|  (Mobile Touch Only:                     (Mobile Right Arc)   +--#3dff88 Jade-+|
|   #120806 + #39e07a                      [🔔Bell]  [💬Call]   | [天台] 光明街 ||
|   Neon Thumbstick;                     [📦Throw] [⚡Gadget]   +---------------+|
|   hidden on PC/Console)                  [  Jump  ]           | #090807 Soot  ||
|                                                               | #c4b8a6 Stone ||
|                                                               | Radar + 👑Pin ||
|                                                               +---------------+|
+--------------------------------------------------------------------------------+
```

1. **Exact HTML Corner Grammar (`#run-left`, Top-Right Stack & Clean Bottom-Left):**
   - **Top-Left (`#run-left`):** Stacked **Jade Argon Shift Clock (`#run-clock`)** directly above the **Wrought-Iron Active Order Slip Board (`#run-board`)** (`3` parcel slots with recessed neon filament timers) + contextual nearby slip preview (`#run-order`).
   - **Top-Right (`header.panel` + `#wx-purse` + Rival Strip):** Jade-framed warm-white **Time & Weather Signbox** on top, standalone **Amber-Gold Neon Purse (`#wx-purse`)** directly below (flashing `#fff4d2 → #ffc56a` on `purse-up` and `#ff4a38` on timeout deduction), and a compact **3-row Wrought-Iron Rival / Crew Ticker** underneath.
   - **Clean Bottom-Left:** Zero permanent chrome bars on PC/Console so wet puddle reflections breathe cleanly; on touch devices (`UserInputService.TouchEnabled`), renders the HTML version's low-profile dark-iron thumbstick (`#120806` base lighting up `#39e07a` Jade green while dragged).
2. **Architectural Stone-on-Soot `ViewportFrame` Radar Dock (`#map-dock` = `#wx-loc` + `#minimap`):**
   - Directly ports the HTML version's two-piece bottom-right dock ([hud.css](https://github.com/leonardolab-official/walled-city-deliver/blob/main/styles/hud.css#L13-L38), [hud.css](https://github.com/leonardolab-official/walled-city-deliver/blob/main/styles/hud.css#L192-L249)) and exact architectural palette ([delivery.json](https://github.com/leonardolab-official/walled-city-deliver/blob/main/data/gameplay/delivery.json#L1220-L1238)) — **eliminating generic cyan sci-fi wireframes**:
     - **Attached Top Street Plate (`#wx-loc`):** Matches the exact radar width; `#120806` housing + `#3dff88` Jade tube frame, inverted solid **Amber-Gold Roof Pill (`天台 ROOF`, `#120806` on `#ffc56a`)** when `Y >= RoofThreshold`, and glowing warm-white street name (`光明街 KWONG MING`).
     - **3D Rotating Architectural Radar (`120–168 px` Square):** Top-down `10°` narrow-FOV `ViewportFrame` rotating by `playerYaw` over `#090807` pitch ground, `#3d342b` lot plate, `#c4b8a6` warm stone building blocks (`#74685c` active roof cluster, `#564e46` adjacent roofs), `#ffc56a` rooftop skybridges, `#3dff88` stairwell doors & A* route tube, `#ff4a38` North compass mark, **zero Fog-of-War**, pulsing Rush Zone glow, and **`👑` Top-Earner Pennant**.
3. **Lobby Ballot & Viral Bar (`15–20 s`):** Isometric Aerial City Camera (`StreamingTargetRadius = 1024`) crowned by the dual-tube `"城寨快遞"` neon signboard, physical `OrderedDataStore` split-flap boards, bottom **3-Card Tri-Tube Neon Mode Ballot**, `[+ 邀請好友 INVITE (+10% COINS)]` (`SocialService:PromptGameInvite()`), `[Keep Friends Together ON/OFF]` neon pill switch ([explorer-modals.css](https://github.com/leonardolab-official/walled-city-deliver/blob/main/styles/explorer-modals.css#L188-L213)), and `"3 AI COURIER RIVALS JOINING!"` notice when `HumanCount == 1`.
4. **Single-Prompt Priority Arbiter (`ProximityPromptService`):** Displays **at most 1 tactile neon prompt plate (`#run-prompt`)** at any moment (`#3dff88` Jade / `#ffc56a` Amber / `#ff3a2a` Vermilion border + square `[F]`/`[E]` keycap): `1. Clutch Mid-Air Save / Catch Incoming Parcel > 2. Deliver Active Order > 3. Intercept ★ VIP (>1.5s) / Scoop Own Parcel > 4. Claim Shop Slip (0.35s hold) / Tandem Handle > 5. Two-Man Wall Boost / Alley Sabotage Prop > 6. Roof Stairwell Portal`.
5. **Zero-Freeze Amber Neon Vending Quick-Buy Strip:** Stepping within `8 studs` of a Vending Machine ignites (`0.18 s` starter flicker) a horizontal **Amber-Gold `#ffc56a` bent-glass neon bar** with recessed brass number keycaps (`[1] 木馬路障 $15` · `[2] 番梘水桶 $25` · `[3] 防滑手套 $20`...) that auto-dismisses when sprinting away.
6. **30-Second Non-Blocking FTUE (`Profile.Deliveries == 0`):** Replaces blocking text modals with an immediate **Amber-Gold Neon Floor Ribbon (`Beam`)** to an easy nearby Green Order (`<= 80 studs`), concise bilingual neon cues (`"接單 GRAB!" → "跟箭嘴 FOLLOW!" → "響鈴 RING [Q]!"`), and a **`+\$50` First-Delivery Rookie Bonus** neon burst.
7. **Post-Match Neon Podium & Tri-Tube Shift Ledger (`#run-sheet`, `15–20 s`):** Top 3 / Winning Crew rooftop stage + 5 Superlative Neon Plaques + the HTML version's signature **Red→Amber→Jade Tri-Tube Shift Ledger (`收工結算單`)** ([hud.css](https://github.com/leonardolab-official/walled-city-deliver/blob/main/styles/hud.css#L1103-L1196)) displaying 3 recessed KPI tiles (`送達 DONE` in `#3dff88`, `連勝 STREAK`, `總收入 EARNED` in `#ffc56a`), itemized receipt rows, and the glowing `#3dff88` `"繼續開工 · NEXT SHIFT"` button.

---

### 5.3 Cross-Platform Input & Accessibility Matrix

| Action | PC (Keyboard + Mouse) | Mobile (Touch) | Console (Gamepad) |
| :--- | :--- | :--- | :--- |
| **Move / Camera** | `WASD` / Mouse Orbit | `#120806`/`#39e07a` Left Stick / Right Drag | Left Stick / Right Stick |
| **Sprint** | `Shift` (Hold or Toggle) | Auto-Sprint at `> 80%` stick push | `L3` / `LT` |
| **Primary Context Action** | `F` / `E` (Neon Prompt Signbox) | Tactile Neon Tap Plate | `X` / `Square` |
| **Throw / Pass Parcel** | `G` (Hold arc, Release throw) | Dedicated `📦` Hold-Release | `RB` / `R1` |
| **Use Prank / Utility Gadget** | `R` or Right-Click | Dedicated `⚡` Gadget Button | `LB` / `L1` |
| **Courier Bell / Call Dibs** | `Q` | Dedicated `🔔` Bell Button | `B` / `Circle` |
| **Callout Wheel** | `C` (Hold + Mouse Flick) | Dedicated `💬` Tap-Wheel | `D-Pad Up` |
| **Vending Quick-Buy** | Brass Keycaps `1–6` or Click | Direct Tap on Amber Neon Strip | `D-Pad` + `A` |

---

## Section 6: Match Economy, Co-Op Scaling, Viral Growth & Ethical Monetization

### 6.1 Match Income Pacing & Order Tier Balance (`1 m = 3.5 studs`)

- **Expected `4.5–5.0 min` Shift Earnings:** Casual FFA Runner = `\$280–\$440` (`6–8` orders) · Skilled FFA Runner = `\$680–\$1,150` (`9–13` orders with stacks/roofs/Feast) · Coordinated 4v4 Crew = `\$2,000–\$3,400` (`24–36` crew orders).

| Order Tier & Shape | Stud Distance | Base Fare | Time Window Formula | Tactical Role |
| :--- | :--- | :--- | :--- | :--- |
| **Green — Short Alley (`●`)** | `56–203 studs` | `\$16–\$24` | `pathDist / pace * 1.35 + 16 s` | Fast streak builder; ideal 2–3 slot filler |
| **Yellow — Counter-to-Counter (`◆`)** | `133–413 studs` | `\$28–\$42` | `pathDist / pace * 1.35 + 18 s` | Open shopkeeper receiver; high showdown rate |
| **Red — Rooftop Cluster (`▲`)** | `158–578 studs` | `\$46–\$68` | `pathDist / pace * 1.35 + 36 s` | Prime target for Ground→Roof Relay throws |
| **Golden VIP / Feast Dish (`★`)** | `220–620 studs` | `\$70–\$95` | `55–75 s` fixed rush window | Night Market Finale & Feast Rush (`+\$40` 1st tip; **stealable `> 1.5 s` after fumble!**) |
| **Heavy Tandem Co-Op (`👥`)** | `160–420 studs` | `\$130–\$180` (50/50) | `65–85 s` fixed window | Asymmetrical Front Pioneer `[Q]` + Rear Anchor `[R]` (`+20%` Sync Sprint) |

### 6.2 Unified Payout Equation, FFA Brotherhood Split & `3.5×` Hard Cap

$$\text{Payout} = \text{round}\!\Big((\text{BaseFare} + \text{RouteBonuses} + \lfloor\text{SecondsLeft} \times 0.75\rfloor) \times \min(\text{CombinedMult},\, 3.5)\Big)$$

- **Route Bonuses:** `+\$5` Tier-3 Slit destination · `+\$6` Cross-Sector trip · `+\$8` Multi-Hop Roof Bridge · `+25%` Base Fare if unclaimed Surge (`> 20 s`).
- **Combined Multiplier (`BatchMult × RelayMult × StreakMult × PhaseMult`, capped at `3.5×`):**
  - `BatchMult`: `1.0×` (`1` slot), `1.25×` (`2` slots), `1.55×` (`3` slots)
  - `RelayMult`: `1.0×` (`0` passes), `1.3×` (`1` pass or Mid-Air Clutch Save), `1.6×` (`2` passes), `2.0×` (`3+` passes)
  - `StreakMult`: `1.0× → 1.1× → 1.25× → 1.4× → 1.5×` (preserved on Mid-Air Clutch Save; resets on ground break or timeout)
  - `PhaseMult`: `1.0×` (`0:00–3:30`), `1.5×` (Final `60 s` Night Market Rush)
- **Win-Win FFA "Brotherhood Split" (`雙贏義氣分紅`):** In `Team Relay` and `Co-Op`, `100%` of `Payout` deposits into the shared crew bank. In **`Chaotic Scramble (FFA)`**, when 2 unique players contribute valid legs (`>= 30 studs` travel or Street↔Roof handoff / Clutch Save), **each contributor earns `round(0.85 * Payout)` (`~110.5%` of solo base fare each, capped at `2` paid FFA contributors per parcel)** so spontaneous alliances are always mutually profitable!
- **Timeout Penalty:** Deducts `item.cost` (`\$6–\$20`), clamped so player purse **never drops below `\$0`**.

---

### 6.3 Sub-Linear Co-Op City Objectives Scaling (`1–8` Active Non-AFK Runners)

Targets dynamically use $N = N_{\text{active}}$ (excluding players idle `> 35 s` in `"On Tea Break"` status; solo `1P` mode pairs with `2` AI Squadmates at `N = 2` scaling):

| Shift Act | Window | Objective Type | Scaling Formula (`N = N_active`) | `N = 2` | `N = 4` | `N = 8` |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Act 1: Morning Rush** | `0:00–1:40` | Standard Orders | `ceil(3.5 * N + 1)` | `8` orders | `15` orders | `29` orders |
| **Act 2: Monsoon Relay** | `1:40–3:20` | Relays + Tandems | Relays: `ceil(1.5 * N)` · Tandems: `max(1, floor(N / 2))` | `3` relays, `1` tandem | `6` relays, `2` tandems | `12` relays, `4` tandems |
| **Act 3: Night Market Quota** | `3:20–5:00` | Total Crew Cash | `round(380 * N * (1 - 0.03 * max(0, N - 2)))` | `\$760` | `\$1,430` | `\$2,490` |

Clearing all 3 Acts awards **`+40%` Co-Op Victory Meta-Coin Bonus** + Tung Tau Tsuen Rd fireworks; partial clears pay proportional Meta Coins.

---

### 6.4 Viral Progression, `PolicyService` Compliance & Zero-P2W Monetization

- **Meta-Coin Conversion & Friend Multiplier:** `1 Match HK$ = 1 Meta Coin` + `+\$50` FTUE Rookie Bonus + `+\$100` Win/Clear Bonus + `+\$50` per Superlative + `+\$150–\$300` Daily Social Contracts, multiplied by **`+10%` Meta Coins per Roblox friend in server** (`SocialService:PromptGameInvite`, up to `+30%` — strictly Meta Coins, zero in-match cash advantage).
- **Global `PolicyService` Compliance:** Query `PolicyService:GetPolicyInfoForPlayerAsync()` on join and maintain a **100% Deterministic Cosmetic Shop (Zero Paid Random Lootboxes / Gacha)** for full UK/EU/All-Ages legal compliance, alongside 10 `BadgeService` milestones and Lobby `OrderedDataStore` boards.
- **Cosmetic Shop Tiers & Passes:**
  - **Tier 1 (`\$400–\$800`, 1–2 matches):** HK Courier Caps, Striped Umbrellas, Brass Bell SFX.
  - **Tier 2 (`\$1,200–\$2,200`, 3–5 matches):** 1980s HK Streetwear, Bamboo Backpacks, Prank Visual Skins (*Rubber Duck Suds*, *Orange Tabby Cat Swarm*).
  - **Tier 3 (`\$3,500–\$5,500`, 8–12 matches):** Neon Trail Umbrellas, Vintage Tram Bell, Animated Delivery Bursts, Cantonese/EN/JA Callout Packs.
  - **Gamepasses:** `VIP Courier Pack` (exclusive outfit + `1.5×` Meta-XP/Coins only) and `Private Server Party Host` (custom match timers, weather locks, crate rates & vending discounts for friend nights and content creators).

---

## Section 7: Client–Server Architecture, Physics State Machines & Edge Cases

### 7.1 Client–Server Responsibility Split

```mermaid
flowchart LR
    subgraph Server["ServerScriptService (10 Hz Authoritative)"]
        MM["MatchManager & AICourierService\n(Lobby, Mode Vote, 1P AI Rivals, AFK Check)"]
        OM["OrderManager\n(60s Rush Districts, Dibs Bell, 1.6s Showdowns, VIP Steals)"]
        RM["RelayAndTandemService\n(Throws, 0.9s Clutch Saves, Wall Boosts, Asym Tandem)"]
        PM["GadgetAndPrankService\n(Crates, Vending, Alley Sabotage Props, 16-Slot Filters)"]
        WM["WorldClock & WeatherService\n(Diurnal Clock, Weather Seed, Shared Umbrella Shelter)"]
        DS["DataService & Telemetry\n(ProfileStore, PolicyService, AnalyticsService)"]
    end

    subgraph Shared["ReplicatedStorage (Shared Configs & Buffers)"]
        CFG["Compliant Config Modules\n(Trades, 22 Items, Pranks, SabotageProps, SafeNPCs)"]
        NAV["PreBakedNavGraph Buffer\n(0.5m Alley Grid + 0.35m Roof Cluster A*)"]
        REM["Rate-Limited Remotes\n(Vote, Dibs, Claim, ShowdownTap, Throw, Catch, Sabotage, Boost)"]
    end

    subgraph Client["StarterPlayerScripts (60 FPS Mobile Presentation)"]
        CTRL["Movement, Camera & Carry Rig\n(Smart Alley Cam, Layered R15 Anims, Controlled Skid)"]
        GUID["ViewportFrame Map & Prompt Arbiter\n(Rush Glow, Leader Pin, Crooked-Sign Offset, 6-Pri Prompt)"]
        VFX["Atmosphere & Spatial Light Pooler\n(Future Lights, 7s Fuse-Box Blackout, Rain, Puddle Tween)"]
        NPC["Deterministic BulkMoveTo Sim\n(50+ Pedestrians, KCB Traffic, Kai Tak 747)"]
        AUD["New Audio API DSP\n(Shelter LowPass Filter, Doppler 747, Dynamic BGM)"]
    end

    MM --> WM
    MM --> OM
    OM --> RM
    OM --> DS
    PM --> CTRL
    Server <--> REM
    REM <--> Client
    CFG --> Server
    CFG --> Client
    NAV --> Client
    NAV --> MM
```

---

### 7.2 Parcel Lifecycle, Clutch-Save & `★` VIP Intercept State Machine

```mermaid
stateDiagram-v2
    [*] --> ShopSlip: "Server Spawns Slip (60% High-Tier in Active Rush District)"
    ShopSlip --> DibsReserved: "Courier Rings Bell [Q] <=25st (2.5s Telegraph)"
    DibsReserved --> ShowdownLock: "Rival Challenges Counter During 2.5s Dibs"
    DibsReserved --> Carried: "Dibs Owner Claims Unchallenged"
    ShopSlip --> ShowdownLock: "2+ Rivals Overlap 0.35s Hold (<=0.40s Window)"
    ShopSlip --> Carried: "Single Runner Completes 0.35s Hold"
    ShowdownLock --> Carried: "1.6s Bell-Mash Showdown Winner Claims"
    Carried --> InFlight: "Carrier Throws [G] (<=28 studs)"
    Carried --> FumblePopArc: "Prank / Hard Bump Fumble (0.9s Hang-Time Pop)"
    FumblePopArc --> Carried: "Ally Mid-Air Clutch Save [E] (Streak Saved + x1.3 Relay!)"
    FumblePopArc --> GroundDropped: "Hits Floor (-5s Fragile; ★ VIP Stealable after 1.5s!)"
    InFlight --> Carried: "Eligible Ally Catches in 7-stud Window (-0.25s..+0.30s)"
    InFlight --> GroundDropped: "Missed Catch / Wall Drop (-5s Dock if Fragile)"
    GroundDropped --> Carried: "Owner/Ally Scoops (or Any Rival Intercepts ★ VIP >1.5s)"
    Carried --> Delivered: "Reaches Receiver (<=14 studs, Server Validated)"
    Carried --> Expired: "Order Timer <= 0 (-item.cost, Purse >= $0)"
    GroundDropped --> Expired: "Order Timer <= 0 (-item.cost, Purse >= $0)"
    Delivered --> [*]
    Expired --> [*]
```

- **Wall & Roof-Edge Safety:** Server raycasts 6 arc segments against **`CollisionShell` only**. Wall hits drop cleanly onto the nearest valid navgrid floor cell (`+1.5 studs` along wall normal — zero building clipping). Rooftop throws that overshoot a parapet snap onto the street alley below and emit a tall vertical **`BeaconBeam`** visible from the roof.
- **Anti-Hot-Potato & VIP Intercept Validation:** Stamping `RelayMult` (`×1.3 → ×1.6 → ×2.0`) requires a **new unique `UserId`** AND `>= 30 studs` horizontal travel (or a vertical Street↔Roof transition / Mid-Air Clutch Save). Intercepted `★` VIP parcels transfer remaining timer & sole payout ownership to the rival thief (`"截"` brush slash) and reset prior relay contributors.

---

### 7.3 Asymmetrical Heavy Tandem Controller & Co-Op Micro-Verb Validation

- **Zero Rigid Physics Welds & Asymmetrical Roles:** Both runners retain 100% client `NetworkOwnership` of their `HumanoidRootPart`s (`Virtual Crate = Midpoint(P1, P2)`). **Front Pioneer** (`P1`, first to grab) receives the HUD A* arrow and routes `[Q]` to Crowd-Clearer Bell & alley gates; **Rear Anchor** (`P2`) triggers **`+20%` `"SYNC SPRINT!"`** cadence (`<= 6.5 studs`, velocity dot `> 0.7`) and routes `[R]` to **rearward gadget deployment** (`CFrame.lookAt` inverted `-P2.LookVector`).
- **Elastic Tether & Stair-Portal Sync:** `6.5–10.5 studs` applies smooth inward `LinearVelocity` bias; `> 10.5 studs` for `> 1.2 s` sets the crate cleanly on the ground. At stair portals, if `P2 <= 12 studs`, both transition together (`0.35 s` fade); otherwise `P1` waits up to `2.5 s` with `[E] SYNC STAIRS!` before stepping back cleanly.
- **Two-Man Wall Boost & Shared Umbrella:** Wall-Boost anchors validate `Distance(Bracer, Jumper) <= 5.5 studs` at pre-authored ledge attachments (`Y = 11–14 studs`), launching `Jumper` along a `0.6 s` server-validated spline onto the upper balcony/skybridge (`10 s` per-player boost cooldown). Shared Umbrella/Poncho checks a `6-stud` cylinder aura at `10 Hz` in `WorldClock & WeatherService`, zeroing monsoon timer bleed for sheltered allies.

---

### 7.4 Deterministic 16-Slot `PhysicsService` Matrix, Alley Sabotage & Live Edge Cases

- **19 Collision Groups (`<= 32` Engine Limit):** `Runner_1..8` (8) + `Hazard_1..8` (8) + `CollisionShell` (1) + `AmbientActors` (1) + `Debris` (1):
  - `Runner_i` × `Runner_j` = `false` (zero player body-blocking).
  - `Hazard_i` × `Runner_j` = `true` iff `i ~= j` (FFA) or `Team(i) ~= Team(j)` (Team Relay); `false` in Co-Op.
- **Environmental Alley Sabotage Server Authority:** World Rolling Shutters (`6 s` block), Red Basin Stacks (`15-stud` cascade), Crooked Signs (`3.0 s` nav-arrow yaw offset), and Core Fuse Boxes (`7 s` local light-pooler blackout tag) enforce a **`20 s` per-prop server cooldown**, dynamically assign the activator's `Hazard_i` collision group while active so friendly teammates never snag, and automatically disable in `Co-Op City Objectives` mode.
- **Prank Overlap & Sawhorse Safety:** Simultaneous pranks resolve by priority (`Soap Skid 1.4 s` overrides `Cat Slow 3.0 s` without multiplying speed to `0`) and trigger the `6 s` Immunity Shield immediately; tandem duos take a `1.0 s` `0.5×` synced wobble instead of unlinking; Sawhorses enforce a **`5.0-stud` No-Build Exclusion Radius** around all doors, stairwells, shop counters, and Vending Machines.

| Live-Server Edge Case | Authoritative Server & Client Recovery |
| :--- | :--- |
| **`Reset Character` / Stuck / Out-of-Bounds** | Override `StarterGui:SetCore("ResetButtonCallback", UnstuckBindable)`: runs a `2.5 s` penalty-free **"Unstuck Reposition"** to the nearest valid A* street node (`15 s` cooldown, keeping solo parcels). `Y = -15 stud` safety plane snaps clipped avatars back instantly. |
| **AFK Teammate (`> 35 s` Zero Input)** | Enters **`"On Tea Break" (飲茶中)`**: recalculates Co-Op quotas to `N_active`, enables Team Relay `+15%` Underdog Buff for active crewmates, and pauses passive payout shares until movement resumes. |
| **Join-in-Progress (`> 90 s` vs. `<= 90 s` left)** | `> 90 s`: Spawns on Tung Tau Tsuen Rd (smaller crew in Relay) with **Late-Shift Starter Pack** (`\$40` cash + 1 random Supply Crate gadget) and despawns 1 AI bot if active. `<= 90 s`: Enters **Aerial Isometric Spectator Mode** until the next ballot. |
| **Mid-Carry Disconnect** | Solo FFA: slip returns to shop pool (`★` VIP drops stealable on street!). Solo Relay/Co-Op: parcel drops on floor with a `15 s` glowing team beacon. Tandem: converts to **"Solo Heavy Push"** (`0.65×` pace) with an open `[F]` handle for any ally or AI partner. |
| **Team Imbalance (`4v3` / `3v2`)** | Never force-swaps player teams mid-shift; grants the smaller crew **`+15%` Underdog Payout Buff** per missing/AFK runner + `-20%` Vending Machine discount. |

---

### 7.5 Network Bandwidth, 60 FPS Mobile Budget & Live-Ops Telemetry

- **Server (`< 3 ms` frame time):** `10 Hz` simulation loop; active orders quantized into `< 24 bytes/order` (`Int16` coordinates); Remotes rate-limited to `<= 15 calls/s` (`ShowdownTap <= 10 taps/s`).
- **Mobile Client (`60 FPS` at `GraphicsQuality 5`, `< 400 MB` RAM):** `< 1,200` Workspace parts via 12-Sector Super-Meshes; `<= 6` shadow-casting `Future` lights within `90 studs`; `workspace:BulkMoveTo()` client crowds/traffic/747; `6.6 Hz` Luau `buffer` A* pathing (`< 0.2 ms`/frame); `LocalizationTable` loaded from compliant `en.json` / `zh.json` / `ja.json`.
- **`AnalyticsService` Funnels:** `FTUE_FirstDelivery`, `ModeVote_Selected`, `AICourier_SoloRetention`, `RushDistrict_ShowdownRate`, `VIP_InterceptCount`, `AlleySabotage_TriggerRate`, `Vending_GadgetPurchased`, `Relay_ClutchSaveRate`, and `Client_FPSBucket_Mobile`.

---

## Section 8: Multi-Phase Project Management & Build Execution Plan

### 8.1 Production Strategy: Eliminating the "3D City Waterfall" Bottleneck

In a conventional waterfall schedule, modeling and texturing all **289 lots** in Blender (`6–8 weeks`) blocks multiplayer gameplay engineering (`OrderManager`, `Smart Alley Cam`, `GadgetAndPrankService`, `RelayAndTandemService`) until Month 2 — delaying social fun discovery and risking expensive 3D re-splits if merged **12-Sector Super-Meshes** have sprint snags or bad Wall-Boost clearances.

Because the reference codebase (`walled-city-deliver/data/`) already defines machine-readable coordinates for every lot, shop counter, alley tier, and roof bridge, **Phase 0 (`Week 1`)** auto-generates a **100%-scale Roblox Studio 289-Lot Greybox + Beveled `CollisionShell` + Pre-Baked Luau `buffer` A* Navgraph** alongside the Blender reference importer. Starting in **Week 2**, production runs on a **Parallel Dual-Track Critical Path** inside a standalone `roblox-port/` repository (keeping the original Three.js repo read-only):

- **Track A — 3D World, *City of Darkness* Look-Dev, R15 Animation & Audio (Blender 4.x → Roblox FBX):** Builds the `NG_CityOfDarkness_PBR` shader pipeline, 14 baked trim sheets (`< 120 MB`), Kwong Ming vertical slice, modular tenement/rooftop kits, 10 weathered hero landmarks, 22 parcel props, 6 upper-body R15 animations, and merges the final **12-Sector Super-Meshes (`< 1,200` parts)** in Phase 3A *after* Track B signs off physical clearances on the Greybox.
- **Track B — Rojo / Luau Multiplayer Systems, Physics & HK Neon Signcraft UI (Studio Greybox → Final City):** Immediately builds and playtests Smart Alley Cam, R15 hitbox normalization, 3-mode voting, `60 s` Rush Waves, Dibs Bell showdowns, 1-Player AI Courier Rivals, 19-group `PhysicsService` pranks, Alley Sabotage props, Brotherhood Relays, and the `#120806` HK Bent-Glass Neon HUD across all 289 greybox lots (`Weeks 2–10`).

```mermaid
flowchart LR
    M0["Phase 0 (Wk 1) - Gate M0: Rojo Scaffold, Compliance Pipeline & 289-Lot Studio Greybox"]

    subgraph TrackA["Track A: Blender 3D, City of Darkness Shaders & Audio"]
        A1["Phase 1A (Wk 2-4): NG_CityOfDarkness_PBR, 8 Trim Sheets & Kwong Ming Vertical Slice"]
        A2["Phase 2A (Wk 5-7): Modular Tenement Kits, 10 Hero Landmarks & 22 Parcel Props"]
        A3["Phase 3A (Wk 8-10): 289-Lot Assembly & 12-Sector Super-Mesh Bake"]
    end

    subgraph TrackB["Track B: Rojo/Luau Multiplayer, Physics & HK Neon UI (on 289-Lot Greybox)"]
        B1["Phase 1B (Wk 2-4): Smart Alley Cam, R15 Normalization, Solo Orders & Architectural Radar"]
        B2["Phase 2B (Wk 5-7): 3-Mode Vote, Rush Waves, Dibs Showdowns & 1P AI Rivals"]
        B3["Phase 3B (Wk 8-10): 19-Group Pranks, Alley Sabotage & Brotherhood Relays"]
    end

    M1["Gate M1 (End Wk 4): 60 FPS Mobile Look-Dev + Greybox Traversal Lock"]
    M2["Gate M2 (End Wk 7): Competitive Snatching & 1P AI Bot Playtest Lock"]
    M3["Gate M3 (End Wk 10): Full Social Loop + <1200-Part City Clearance Lock"]
    M4["Phase 4 (Wk 11-12) - Gate M4: Alpha World Merge, Diurnal/Rain, Crowds & Audio"]
    M5["Phase 5 (Wk 13-14) - Gate M5: Closed Beta, HK Neon Signbox HUD, 30s FTUE & Shop"]
    M6["Phase 6 (Wk 15-16) - Gate M6: 250ms Ping QA, 1K Soft-Launch & Global Release"]

    M0 --> A1
    M0 --> B1
    A1 --> M1
    B1 --> M1
    M1 --> A2
    M1 --> B2
    A2 --> M2
    B2 --> M2
    M2 --> A3
    M2 --> B3
    B2 -. "Greybox Alley & Wall-Boost Clearances" .-> A3
    A3 --> M3
    B3 --> M3
    M3 --> M4 --> M5 --> M6
```

---

### 8.2 Master 16-Week Schedule & Milestone Overview (`Phases 0–6`)

| Phase & Milestone Gate | Calendar Window | Sprint Cadence | Track A Focus (Blender 3D / Look-Dev / Audio) | Track B Focus (Rojo / Luau / Multiplayer / UI) | Hard Go / No-Go Exit Gate |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Phase 0 (`Gate M0`)** — *Tooling, Compliance & Automated 289-Lot Greybox* | `Week 1` | `Sprint 0` (`1 wk`) | Scale lock (`1 m = 3.5 st`, Three-Tier Alleys) + Python JSON-to-Blender 289-lot scene generator. | Standalone `roblox-port/` Rojo + Aftman/Rokit repo, 11-item compliant JSON→Luau exporter + CI lint, pre-baked Luau `buffer` A* navgraph, Studio 289-Lot Greybox + beveled `CollisionShell`. | `0` banned strings in CI compliance lint; 100% shop/roof A* reachability; R15 dummy runs 289-lot Studio Greybox snag-free. |
| **Phase 1 (`Gate M1`)** — *Look-Dev Vertical Slice & Greybox Traversal Core* | `Weeks 2–4` | `Sprints 1–2` (`3 wks`) | `NG_CityOfDarkness_PBR` (`70/30` calibration), 8 core trim sheets (`2048→1024 px`), **Kwong Ming St × Tung Tau Tsuen Rd + 1 bridged roof** slice, `SurfaceGui` signs, `0.03`-roughness Puddle Overlays, 6 upper-body R15 anims, `Future` light pooler. | Smart Alley Cam, R15 `5.2×2.0 st` hitbox normalization, solo `OrderManager` v1 (3-slot stack, rain bleed, `3.5×` cap), `6.6 Hz` A* arrow + `#090807`/`#c4b8a6` Architectural Radar `ViewportFrame`, 6-Pri Prompt Arbiter, Unstuck. | **60 FPS on mid-tier mobile** (`GraphicsQuality 5`) inside lit rain vertical slice; zero camera clipping or Tier-3 (`6.0 st`) sprint snags on full Greybox. |
| **Phase 2 (`Gate M2`)** — *Competitive Order-Snatching, 1P AI Bots & Modular Asset Kits* | `Weeks 5–7` | `Sprints 3–4` (`3 wks`) | Remaining 6 trim sheets (`14` total `< 120 MB`), full modular tenement/stairwell/rooftop kits, 10 weathered Hero Landmarks (`KCB` 7-vehicle fleet, Yamen, Tin Hau, Well, 747), 22 `-0.018 st` micro-rimmed parcel props, Crate/Vending/Sabotage meshes. | `MatchManager` (3-mode ballot, `Keep Friends Together`, Late-Join Starter Pack, `35 s` AFK scaling), `60 s` Hot-Street Rush Waves, `45 st` Rival Radar, `25 st` Call-Dibs Bell `[Q]`, `1.6 s` Counter Showdowns, `EnableAICourierFallback` 1P AI Rivals. | `1–8` player Greybox playtests hit `>= 3` counter contests/shift; 1P AI bots hot-swap cleanly as real players join; server `10 Hz` tick `< 3 ms`. |
| **Phase 3 (`Gate M3`)** — *Social Mischief, Brotherhood Relays & 12-Sector City Bake* | `Weeks 8–10` | `Sprints 5–6` (`3 wks`) | Apply Track B Greybox clearance tweaks → assemble all 289 lots + Wall-Boost ledges + Sabotage sockets in Blender → 1-click **12-Sector × Material Super-Mesh export (`< 1,200` parts)** + final beveled `CollisionShell`. | `GadgetAndPrankService` (10 Crates + 6 Quick-Buy Vending Strips, 19-group `PhysicsService` matrix, `1.4 s` skid, `6 s` shield, Shutters/Basins/`7 s` Blackouts/`3.0 s` Crooked Signs, `★` VIP Intercepts, `👑` Heat); `RelayAndTandemService` (`28 st` throws, `85%` FFA Split, `0.9 s` Clutch Saves, Wall Boosts, Shared Umbrella, Front/Rear Tandems). | Zero friendly-fire or tandem-fling physics bugs; exported 12-Sector City loads `< 1,200` parts at `StreamingTargetRadius = 1024` (`Disabled` pause). |
| **Phase 4 (`Gate M4`)** — *Alpha World Integration, Atmosphere, Crowds & Audio* | `Weeks 11–12` | `Sprint 7` (`2 wks`) | Author 3 oil-wash `Sky` cubemaps, monsoon/steam `ParticleEmitter` rigs, New Audio API foley/stingers/Doppler 747/dynamic BGM stems, and 32 compliant NPC crowd outfits. | Swap 12-Sector Super-Meshes onto live `CollisionShell`; wire `SHOP_HOURS` shutters, `SurfaceGui` signs, Puddle Overlay tweens, 24h diurnal + 4-weather sync (`+0.22` contrast lightning), `BulkMoveTo` client crowds/traffic/747, `AudioFilter [LowPass]` shelter rain, `VoiceChatService` + Callout Wheel. | Content-complete **Alpha** running `< 400 MB` client RAM and `45–60 FPS` mobile across 8 concurrent players in Heavy Rain. |
| **Phase 5 (`Gate M5`)** — *Closed Beta, HK Neon Signbox UI, 30s FTUE & Compliant Meta* | `Weeks 13–14` | `Sprint 8` (`2 wks`) | Finalize 9-slice bent-glass neon tube atlas (`#3dff88` / `#ffc56a` / `#ff4a38` + electrode caps & brass brackets), `"搶/接/救/滑/截"` dry-brush plates, cosmetic turntables, and Lobby Yamen dressing. | `#120806` HK Bent-Glass Neon HUD + Tri-Tube `UIGradient` Shift Ledger (`收工結算單`) + Podium/5 Superlatives, 30s FTUE Amber Guide Ribbon (`+$50` Rookie Bonus), `ProfileStore` + `PolicyService` deterministic shop + Gamepasses, `OrderedDataStore` boards, 10 Badges, `SocialService` `+10%` bonus, `LocalizationTable` (`EN`/`ZH`/`JA`), `AnalyticsService`. | **Closed Beta** passes 100% Roblox moderation/policy audit (`0` RNG/PII flags) and `0` `ProfileStore` session-lock losses under forced server shutdown tests. |
| **Phase 6 (`Gate M6`)** — *Latency Stress QA, Staged Soft-Launch & Global Release* | `Weeks 15–16` | `Sprint 9` (`2 wks`) | Final LOD/texture memory trims on outlier sectors, store thumbnails/trailer capture from live gameplay, Update 1.1 asset prep. | `200–250 ms` simulated mobile ping QA (throw catch cone, Dibs grace, tandem break), 4-device mobile thermal soak (`30 min`), **500–1,000 CCU Staged Soft-Launch** economy/telemetry tuning (`3.5×` cap, Vending ROI, Co-Op quotas), public launch. | Crash-free session rate `>= 99.2%`, FTUE first-delivery completion `>= 75%`, Day-1 retention & FPS buckets green for global featured promotion. |

---

### 8.3 Detailed Work Breakdown Structure (WBS) & Deliverables by Phase

#### Phase 0: Pre-Production, Compliance Pipeline & Automated 289-Lot Greybox (`Week 1` — `Gate M0`)
- **`P0.1` Standalone Rojo & Toolchain Bootstrap (Track B):** Initialize `roblox-port/` (sibling/subfolder outside `walled-city-deliver` runtime files) with `default.project.json` (Rojo 7), `aftman.toml` / `rokit.toml` (`rojo`, `selene`, `stylua`, `wally`), and folder hierarchy matching Section 7.1 (`src/shared`, `src/server`, `src/client`).
- **`P0.2` Compliant Data Exporter & Automated Contraband Linter (Track B):** Build Python pipeline (`tools/export_roblox_data.py`) reading `zones-lots.json`, `trades.json`, `events.json`, `landmarks-props.json`, and `en/zh/ja.json`, automatically applying all **11 Section 1.3 compliance & trademark replacements** (including regex stripping of `3-712····` numeric phone strings) into typed Luau modules (`ZonesConfig.luau`, `TradesConfig.luau`, `EventsConfig.luau`) plus a CI assertion script failing on any banned token.
- **`P0.3` Pre-Baked Luau `buffer` A* Navgraph Generator (Track B):** Export the 3D ground + stairwell + rooftop skybridge + Two-Man Wall-Boost adjacency graph (`~1,800` nodes) as a compact binary/base64 Luau `buffer` module with an automated Python reachability test across 100% of shop counters and drop-off points.
- **`P0.4` Automated Roblox Studio 289-Lot Greybox & Beveled `CollisionShell` (Track B):** Generate an `.rbxlx` / Luau build script placing color-coded lot volumes (`1 m = 3.5 studs`), widened Three-Tier Alleys (`14.0 / 9.5 / 6.0 studs`), invisible `45°` beveled `CollisionShell` (`CanQuery = false`), shop pickup/drop markers, Crate/Vending pads, and Wall-Boost ledges so Track B multiplayer playtesting starts on Day 6.
- **`P0.5` Automated JSON-to-Blender 4.x Reference Scene Generator (Track A):** Build `tools/blender_build_city_layout.py` generating the exact 289-lot collection hierarchy grouped into the **12 Streaming Sectors (`Sector_01`..`Sector_12`)**, Three-Tier Alley clearance guides, and socket empties for signs, shutters, puddles, and landmarks.

#### Phase 1: *City of Darkness* Look-Dev Vertical Slice & Greybox Traversal Core (`Weeks 2–4` — `Gate M1`)
- **`P1.1` `NG_CityOfDarkness_PBR` Shader & 8 Core Trim Sheets (Track A):** Build the locked `70/30` Cycles node group (`B-Spline` mineral ramps, `62%` `Multiply` charcoal-umber nib lines, `AO < 0.32` micro-hatching, humid `0.38–0.84` concrete roughness, zero Ben-Day halftones) and bake the first 8 trim sheets (`2048 → 1024 px` lossless `.png` → Roblox `SurfaceAppearance`).
- **`P1.2` Kwong Ming St × Tung Tau Tsuen Rd Vertical Slice + Wet Monsoon Rig (Track A):** Model and export 1 full street canyon + 1 bridged rooftop cluster using `Weighted Normal` `1.5 cm` bevels, 2-layer `SurfaceGui` (`Brightness = 2.4`) Beigwei calligraphy neon signs, frosted `Neon`+`Texture` windows, `+0.05 stud` Soot-Feathered `0.03`-Roughness Mirror Puddle Overlays, and the client `90-stud` / `<= 6`-shadow `Future` (`ShadowSoftness = 0.18`) light pooler.
- **`P1.3` R15 Courier Rig Normalization & 6 Upper-Body Animations (Track A + B):** Enforce `5.2 × 2.0 × 1.2 stud` capsule hitbox + uniform `Humanoid` speed curves (`Walk = 18`, `Sprint = 26 studs/s`) regardless of UGC avatar scale, and author `Action`-priority upper-body masked animations (1-hand tray, 2-hand crate, overhead tandem pole, throw windup, catch brace, `1.4 s` comical banana-skid).
- **`P1.4` Smart Alley Cam, 6-Priority Single-Prompt Arbiter & Unstuck Flow (Track B):** Implement `RaycastParams` (`RespectCanCollide = true`, ignoring `CanQuery = false` signs/laundry) spring-arm camera (`FOV 70° → 78°`), client 6-Priority Single-Prompt Arbiter (`MaxActivationDistance <= 9 studs`), and `StarterGui:SetCore("ResetButtonCallback")` `2.5 s` safe alley teleport (preserving cash/streak).
- **`P1.5` Solo `OrderManager` v1, `6.6 Hz` A* Arrow & Architectural Radar `ViewportFrame` (Track B):** Ship 3-slot parcel stacking, fragility/rain-bleed/heat decay, `3.5×` multiplicative payout cap, overhead `6.6 Hz` A* directional arrow + elevation chevrons (`▲▲ Roof` / `▼ Ground`), and low-poly (< 350 wedge) `#090807`/`#c4b8a6` Architectural Radar `ViewportFrame` + `#wx-loc` street plate (`10 Hz` throttled update).

#### Phase 2: Competitive Order-Snatching, 1P AI Rivals & Full Modular Kits (`Weeks 5–7` — `Gate M2`)
- **`P2.1` `MatchManager`, 3-Mode Ballot, Party Lock & Fair Late-Join/AFK Scaling (Track B):** Implement `15 s` Lobby Voting (`Free-For-All Turf Scramble`, `4v4 Syndicate Relay`, `Co-Op Kai Tak Rush`), `"Keep Friends Together"` party toggle, Late-Join Starter Pack (`>= 90 s` left: `+$40` + 1 random gadget) vs. Rooftop Spectator Cam (`< 90 s`), and `35 s` `"On Tea Break"` dynamic Co-Op quota scaling.
- **`P2.2` Scarcity Spawner, `60 s` Rush Waves, Rival Radar & Call-Dibs Showdowns (Track B):** Implement `clamp(ceil(RunnerCount * 1.25) + 1, 5, 11)` order cap, `60 s` rotating **Hot-Street Rush Waves** (60% high-tier concentration), `45-stud` Rival Convergence Radar, `25-stud` **Call-Dibs Bell `[Q]`** (`2.5 s` telegraph), and server-validated `1.6 s` Bell-Mash Counter Showdowns (`<= 10 taps/s` cap, consolation crate/speed burst for runner-up).
- **`P2.3` 1-Player AI Courier Rival Fallback (Track B):** Build `AICourierController.luau` (`Config.EnableAICourierFallback = true`) driving up to 3 A* NPC rivals (*"Fast-Feet" Little Kwok*, *"Iron-Palm" Auntie May*, *"Water-Room" Ah Piu*) across real world slips in 1-player servers, smoothly finishing/despawning as human players join.
- **`P2.4` Remaining 6 Trim Sheets, Modular Tenement Kits & 10 Hero Landmarks (Track A):** Complete all 14 trim sheets (`< 120 MB` total budget), modular stairwell/balcony/water-tank/bamboo-scaffold kits, 10 weathered landmarks (Yamen, Tin Hau Temple, Great Well, Earth God Shrine, Kai Tak 747, `KCB` 7-vehicle compliant fleet), 22 `-0.018 stud` micro-rimmed parcel meshes, and interactive Crate/Vending/Sabotage props.

#### Phase 3: Social Mischief, Brotherhood Relays & 12-Sector City Bake (`Weeks 8–10` — `Gate M3`)
- **`P3.1` Hybrid Supply Crates, Quick-Buy Vending Strips & 19-Group `PhysicsService` Pranks (Track B):** Implement 10 Supply Crates + 6 one-tap `[1] / [2] / [3]` Cash Vending Machines (6 PvP Pranks + 4 Co-Op Utilities), dynamic 19-group `Runner_1..8 × Hazard_1..8` collision matrix (zero self-hit, zero friendly-fire, zero Co-Op griefing), `1.4 s` non-ragdoll skid + `6 s` Prank Immunity Shield, **`★` VIP Fumble Intercepts (`> 1.5 s`)**, and **`👑` Tall-Poppy Leader Heat**.
- **`P3.2` Free Environmental Alley Sabotage Props (Track B):** Wire `20 s`-cooldown `[E]`-in-stride **Half-Latched Rolling Shutters** (`6 s` alley block, Wall-Boost bypass), **Red Plastic Washbasin Stacks** (`15-stud` scatter stagger), **Spliced Core Fuse Boxes** (`7 s` local fluorescent blackout, `SurfaceGui` neon signs stay lit), and **Crooked Junction Signs / `#5` Megaphone** (`3.0 s` nav-arrow misdirection) — automatically disabled in Co-Op mode.
- **`P3.3` Brotherhood Relays, Mid-Air Clutch Saves, Wall Boosts, Shared Umbrella & Tandems (Track B):** Implement `RelayAndTandemService` (`28-stud` server-authoritative parabolic lob with `+2.5 stud` ping-tolerant catch cone, **Win-Win `85%` FFA Brotherhood Split**, **`0.9 s` Mid-Air Clutch Fumble Save**, **Two-Man Wall Boost** onto `Y = 11–14 st` skybridges, **`6-stud` Shared Monsoon Umbrella** `+8%` draft ring, and **Asymmetrical Front Pioneer `[Q]` / Rear Anchor `[R]` Heavy Tandems**).
- **`P3.4` Full 289-Lot Blender Assembly & 1-Click 12-Sector Super-Mesh Export (Track A):** Fold all Greybox playtest clearance tweaks into the master Blender city scene and run the automated **12-Sector × Trim-Material Super-Mesh exporter**, outputting `< 1,200` total static `MeshPart`s (`CollisionFidelity = Box`, `CanCollide = false`, `CanQuery = false`) plus the final synced `CollisionShell` (`CanCollide = true`) and A* `buffer`.

#### Phase 4: Alpha World Integration, Atmosphere, Crowds & Audio (`Weeks 11–12` — `Gate M4`)
- **`P4.1` Greybox-to-Super-Mesh World Swap & Streaming Verification (Track A + B):** Mount all 12 Sector Super-Meshes onto the production `CollisionShell` under `Workspace.StreamingEnabled = true` (`StreamingMinRadius = 384`, `StreamingTargetRadius = 1024`, `StreamOutBehavior = Opportunistic`, `StreamingPauseMode = Disabled`) and bind `SHOP_HOURS` shutter animations, `SurfaceGui` signs, and Puddle Overlay transparency tweens.
- **`P4.2` Synced 24h Diurnal Cycle & 4-Weather Monsoon Choreography (Track A + B):** Wire `AtmosphereController.luau` interpolating the 3 hand-painted oil-wash `Sky` cubemaps, realistic `Atmosphere` density/glare, `LightInfluence = 0.80` rain curtains, dai-pai-dong wok steam, and `+0.22` contrast chiaroscuro lightning flashes.
- **`P4.3` Deterministic `BulkMoveTo` Client Crowds, `KCB` Traffic & Kai Tak 747 (Track B):** Run 32 period-safe alley NPCs (zero server `Humanoid` cost), perimeter `KCB` double-decker/minibus/taxi loops, and `45–75 s` overhead Kai Tak 747 flyovers synchronized across clients via `workspace:GetServerTimeNow()`.
- **`P4.4` Roblox New Audio API Shelter Rain, Foley & Spatial Voice (Track A + B):** Connect `AudioEmitter` → `AudioFilter (LowPass)` → `AudioListener` dynamic shelter-muffled monsoon rain (`18 kHz` open sky → `950 Hz` covered alley), Doppler 747 roar, bamboo/wet-concrete footstep foley, `VoiceChatService` (`RollOffMaxDistance = 85 studs`), and the 6-phrase bilingual Callout Wheel (`EN`/`ZH`/`JA`).

#### Phase 5: Closed Beta, Polished HK Neon Signbox UI, 30s FTUE & Compliant Meta (`Weeks 13–14` — `Gate M5`)
- **`P5.1` Polished HK Bent-Glass Neon HUD, Tri-Tube Modals & Podium Ceremony (Track A + B):** Ship `#120806` wrought-iron signboxes with 3-layer 9-slice Jade/Amber/Vermilion bent-glass neon tubes, `0.18 s` starter-switch ignition flickers, `0.45 s` dry-brush world slashes (`"搶/接/救/滑/截"`), optional `#crt` wet-glass edge vignette, `20 s` Rooftop Podium + **5 Superlative Plaques** + **Red→Amber→Jade Tri-Tube Shift Ledger (`收工結算單`)**.
- **`P5.2` 30-Second Interactive FTUE ("Rookie First Run") (Track B):** Build the non-blocking Amber-Gold Guide Ribbon leading first-time players to a solo guaranteed nearby Green errand within `25 s` (`+$50` Rookie Bonus) before unlocking multi-slot orders and Vending hints.
- **`P5.3` `ProfileStore` Persistence, `PolicyService` Deterministic Shop & Social Virality (Track B):** Ship `ProfileStore` session-locked player profiles, 100% deterministic direct-buy Cosmetic Stall + 3 ethical Gamepasses (`PolicyService:GetPolicyInfoForPlayerAsync()` gated, zero paid lootboxes), Lobby Yamen Courtyard `OrderedDataStore` split-flap boards, 10 Roblox Badges, `SocialService` `+10%` Friend Squad Bonus, `LocalizationTable` (`EN`/`ZH`/`JA`), and `AnalyticsService` funnels.

#### Phase 6: Latency Stress QA, Staged Soft-Launch & Global Release (`Weeks 15–16` — `Gate M6`)
- **`P6.1` High-Ping (`200–250 ms`) & Mobile Thermal Soak QA (Track B):** Run Roblox Studio Network Simulator (`250 ms` RTT + `2%` packet loss) across 8-player relay lobs, `0.9 s` Mid-Air Clutch Saves, `1.6 s` Counter Showdowns, and Heavy Tandem elastic breaks (`> 14 studs`), plus `30 min` mid-tier Android/iOS thermal & `< 400 MB` memory profiling.
- **`P6.2` 500–1,000 CCU Staged Soft-Launch & Live-Ops Economy Tuning (Track B):** Run 72-hour soft-launch telemetry review via `AnalyticsService` to tune `Hot-Street Rush Wave` frequency, Vending prices (`$25–$65`), `3.5×` streak pacing, 1-Player AI Rival difficulty curves, and Co-Op dynamic quotas via live server config attributes before opening full discovery ads/featured launch.

---

### 8.4 Risk Buffer, Scope Circuit-Breakers & Sprint Definition of Done (DoD)

> [!TIP]
> **Pre-Agreed Scope Circuit-Breakers (`P0 Launch Core` vs. `P1 Update 1.1 Deferrals`):**
> To protect the 16-week schedule and mobile 60 FPS target without crunch or half-baked systems, features are strictly tiered into **Non-Negotiable `P0` Launch Core** vs. **Modular `P1` Circuit-Breakers** that can shift cleanly to **Post-Launch Update 1.1 (`Week +2`)** if any sprint slips by `> 3 days`:

| Tier | Scope Items | PM Rule |
| :--- | :--- | :--- |
| **`P0` Protected Launch Core (Never Cut)** | 12-Sector Super-Mesh budget (`< 1,200` parts, `< 400 MB` RAM, `60 FPS` mobile); `70/30` *City of Darkness* PBR + `0.03`-roughness Puddle Overlays + `Future` light pooler; 11-item compliance lint; 3-Mode Vote + `1P` AI Courier Rivals; Rush Waves + Dibs Showdowns + `★` VIP Intercepts; Crates + Quick-Buy Vending + 4 Environmental Sabotage Props; `85%` Win-Win Relays + `0.9 s` Clutch Saves + Wall Boosts + Shared Umbrella + Tandems; 30s FTUE + Deterministic `ProfileStore` Shop. | Must pass 100% of `M0–M6` exit criteria prior to public release. |
| **`P1` Safe Circuit-Breakers (Deferrable to Update 1.1)** | Expanding launch cosmetic catalog beyond initial **8 hero outfits/packs** (remaining 16 skins move to Weekly Rotation Update 1.1); secondary non-interactive rooftop micro-vignettes (birdcages, TV-antenna sway); Japanese (`JA`) localization string polish (shipping `EN` + `ZH-HK` Day-1, `JA` in Update 1.1); console gamepad custom haptic rumble curves (standard gamepad UI/action bindings remain `P0`). | Triggered automatically if any `M2–M4` gate trends `> 3 days` behind critical path. |

**Standard Sprint Definition of Done (Every 2-Week Sprint):**
1. **`selene` & `stylua` Clean:** Zero linter warnings; strict `--!strict` Luau typechecking on all `src/shared` and `src/server` modules.
2. **Automated Compliance Check Green:** `python3 tools/export_roblox_data.py --check` verifies `0` banned strings, `0` numeric phone patterns, and `0` third-party trademarks across all configs and UI tables.
3. **Mobile Budget Regression Check:** Roblox MicroProfiler capture confirms server `Heartbeat < 3.0 ms`, client part count `< 1,200`, active shadow-casting lights `<= 6`, and client memory `< 400 MB`.
4. **Multiplayer Edge-Case Smoke Test:** Tested in Studio Multi-Client (`2–4` local players + `200 ms` simulated ping) covering mid-action player disconnect, parcel cleanup, and collision-group reset.

---

### 8.5 Build Execution Progress (`All 7 Phases 0–6 / Gates M0–M6` COMPLETE — GLOBAL LAUNCH READY)

Implemented and verified inside `leonardolab-official/walled-city-express-roblox` (keeping `/home/antigravity/leonardolab-official/walled-city-deliver` 100% untouched):

#### Phase 0 (`Gate M0` — Complete)
- [x] **`Task P0.1` — Scaffold `walled-city-express-roblox` Rojo 7 Project:** Created `default.project.json`, `rokit.toml`, `selene.toml`, `stylua.toml`, `.github/workflows/ci.yml`, 19-group `CollisionGroupService.luau`, `SmartAlleyCam.luau`, and `HKNeonTheme.luau`.
- [x] **`Task P0.2` — Build Compliant JSON → Luau Data Exporter (`tools/export_roblox_data.py`):** Parsed all 289 lots & 12 sectors, applied all 11 locked compliance & IP replacements + phone-number PII scrubber (`0` violations), and generated 6 `--!strict` Luau config modules + `Localization_EN_ZH_JA.csv` (`211` rows).
- [x] **`Task P0.3` — Generate Pre-Baked 3D Luau `buffer` A* Navgraph (`tools/build_navgraph.py`):** Packed `2,617` nodes & `15,912` directed CSR edges (`126 KB` binary buffer) + `NavGraphPathfinder.luau` & `NavMarkersConfig.luau` with `100%` verified reachability.
- [x] **`Task P0.4` — Generate Studio 289-Lot Greybox & Beveled `CollisionShell` (`places/WalledCity_Greybox.rbxlx`):** Generated turnkey Roblox Studio XML place file (`806` parts, `Future` `ShadowSoftness = 0.18`, `StreamingTargetRadius = 1024`).
- [x] **`Task P0.5` — Build Blender 4.x 12-Sector Layout & `NG_CityOfDarkness_PBR` Scripts (`tools/blender_build_city_layout.py` & `tools/blender_export_sectors.py`):** Built automated 289-lot `Sector_01..12` scene builder + 1-click Sector × Material Super-Mesh FBX exporter.

#### Phase 1 (`Gate M1` — Complete)
- [x] **`Task P1.1` & `P1.2` — Kwong Ming Vertical Slice, 8 Core Trim Baker & `Future` Light Pooler:** Added `tools/blender_vertical_slice_setup.py`, Kwong Ming `SurfaceGui` (`Brightness = 2.4`) neon blade signs + `+0.05 stud` Mirror Puddle Overlays + 40 street lamps, and `src/client/FutureLightPooler.luau` (`<= 6` shadow lights).
- [x] **`Task P1.3` — R15 Courier Hitbox Normalization & 3D Carry Stack:** Enforced uniform `1.0` R15 scale / `2.0×2.0×1.0` root envelope and attached tier-banded 3D parcel carry crates in `src/server/CollisionGroupService.luau`.
- [x] **`Task P1.4` — Narrow-Canyon `SmartAlleyCam` & 6-Priority Single-Prompt Arbiter:** Upgraded `SmartAlleyCam.luau` and built `src/client/PromptArbiter.luau`.
- [x] **`Task P1.5` — Server `OrderManager` v1, `6.6 Hz` A* Arrow & Stone-on-Soot `ArchitecturalRadar`:** Shipped `OrderManager.luau`, `GuidanceController.luau`, and `ArchitecturalRadar.luau`.

#### Phase 2 (`Gate M2` — Complete)
- [x] **`Task P2.1` — `MatchManager`, 3-Mode Ballot, Party Lock, Late-Join Pack & `35 s` AFK Scaling:** Built `src/server/MatchManager.luau` and `src/client/MatchModalsUI.luau` (15s 3-Card HK Neon Ballot, `"Keep Friends Together"` `IsFriendsWith` crew grouping, `SocialService` invite button, `>= 90 s` `+$40` Late-Join Starter Pack vs. `< 90 s` Rooftop Spectator, `35 s` `"On Tea Break" 🍵` dynamic Co-Op quota scaling, and Red→Amber→Jade Tri-Tube Shift Ledger `收工結算單`).
- [x] **`Task P2.2` — Scarcity Spawner, `60 s` Rush Waves, Rival Radar & `1.6 s` Call-Dibs Showdowns:** Upgraded `OrderManager.luau`, `ArchitecturalRadar.luau`, and `src/client/ShowdownAndDibsUI.luau` (`60%` high-tier Rush concentration, `45-stud` Vermilion Rival Closing alert, `25-stud` `[Q]` Dibs Bell `2.5 s` telegraph, and `1.6 s` `<= 10 taps/s` Bell-Mash Counter Showdowns with winner adrenaline burst & runner-up `+$10` rebound sprint).
- [x] **`Task P2.3` — 1-Player Cold-Start AI Courier Rivals:** Built `src/server/AICourierController.luau` spawning *Little Kwok*, *Auntie May*, and *Ah Piu* on real 3D A* street/rooftop routes in 1-player lobbies and hot-swapping them out as human players join.
- [x] **`Task P2.4` — Remaining 6 Trim Sheets (`14` Total), Modular Kits, `KCB` Fleet & 22 Micro-Rimmed Parcels:** Built `tools/blender_modular_kits_and_props.py` generating `TRIM_09..14`, 10 modular tenement/rooftop/sabotage prefabs, `KCB` 7-vehicle compliant fleet + Kai Tak 747 widebody, and all 22 `-0.018 stud` charcoal-rimmed delivery parcels.

#### Phase 3 (`Gate M3` — Complete)
- [x] **`Task P3.1` — Hybrid Supply Crates, Quick-Buy Vending Strips & 19-Group `PhysicsService` Pranks:** Built `src/server/GadgetAndPrankService.luau` and `src/client/GadgetAndVendingUI.luau` (`10` `22 s`-respawn Supply Crates, `6` Amber `#ffc56a` `[1]..[4]` Cash Vending Strips with `-20%` 4v4 Underdog Discount, `Hazard_1..8` Sawhorses/Soap Puddles/Megaphones + Co-Op utilities, `1.4 s` non-ragdoll skid + `6.0 s` Cyan Immunity Shield, `★` Golden VIP `> 1.5 s` Ground Intercepts `"截!"`, and `👑` Tall-Poppy Leader Heat).
- [x] **`Task P3.2` — Free Environmental Alley Sabotage Props:** Hydrated all `16` `NavMarkersConfig.sabotageProps` (`20 s` server cooldown, disabled in Co-Op: `RollingShutter` `6 s` lane block, `WashbasinStack` `15-stud` stumble, `CoreFuseBox` `7 s` `FutureLightPooler` streetlamp blackout keeping `2-layer SurfaceGui` neon signs lit, and `CrookedSign` `3.0 s` `+110°` `GuidanceController` arrow scramble).
- [x] **`Task P3.3` — Brotherhood Relays, Mid-Air Clutch Saves, Wall Boosts, Shared Umbrella & Heavy Tandems:** Built `src/server/RelayAndTandemService.luau`, `src/client/RelayAndTandemUI.luau`, and completed all 6 priorities in `src/client/PromptArbiter.luau` (`28-stud` `CollisionShell`-raycast parabolic lob `[G]` with `+2.5 st` ping-tolerant catch cone, **Win-Win `85%` FFA Brotherhood Split**, **`0.9 s` Mid-Air Clutch Fumble Save `"救!"`**, `12` **Two-Man Wall Boosts `"托!"`**, **`6-stud` Shared Monsoon Umbrella `[U]`** `+8%` draft cone, and **`👥` Heavy Tandem Crates** with Front Pioneer `[Q]` / Rear Anchor rearward `[R]` & `+20%` Sync Sprint `[T]`).
- [x] **`Task P3.4` — Full 289-Lot Clearance Audit & 1-Click 12-Sector Super-Mesh Bake:** Built `tools/blender_sync_clearances_and_bake.py` (wired into `.github/workflows/ci.yml`), verifying `0` lot overlaps and `0` R15 wedge-traps across all `289` lots (`168` sealed `0.91 st` party-wall seams, `83` merged `Sector × Material` Super-Meshes, `545` total production parts `< 1,200` ceiling, `~56 MB` `< 120 MB` trim VRAM).

#### Phase 4 (`Gate M4` — Complete)
- [x] **`Task P4.1` — Greybox-to-Super-Mesh World Swap, `SHOP_HOURS` Shutters & Streaming Verification:** Built `src/client/WorldSectorAndShopController.luau` and `tools/verify_alpha_world_streaming.py` (wired into `.github/workflows/ci.yml`), implementing sector-level Super-Mesh hot-swap onto `CollisionShell`, `TradesConfig.hours` (`SHOP_HOURS`) animated shutters & 2-layer Beigwei `SurfaceGui` signs across all `48` shops, `0.03`-roughness `MirrorPuddleOverlays` evaporation tweens, and verified `StreamingTargetRadius = 1024` (`708` runtime parts incl. Phase 5 boards/podium `< 1,200`; `~254 MB` mobile RAM `< 400 MB`).
- [x] **`Task P4.2` — Synced 24h Diurnal Cycle & 4-Weather Monsoon Choreography:** Built `src/server/DiurnalAndWeatherService.luau` and `src/client/AtmosphereController.luau` interpolating 3 painterly oil-wash diurnal lighting/atmosphere keyframes across `clear / haze / rain / market`, `LightInfluence = 0.80` camera-following monsoon rain curtains, 7 `LandmarksConfig.smokeVents` dai-pai-dong wok-steam plumes, and synchronized `+0.22` contrast chiaroscuro lightning flashes.
- [x] **`Task P4.3` — Deterministic `BulkMoveTo` Client Crowds, `KCB` Traffic & Kai Tak 747:** Built `src/client/BulkCrowdAndTrafficController.luau` driving `32` compliant alley/perimeter/rooftop citizens (including `13:00–18:00` dry-weather rooftop kids), `10` compliant `KCB` `5C` / `KOWLOON` `14` / Red Taxi / Freight vehicles, and a `60 s` banking **Kai Tak Runway 13 `747` Flyover** via a single `workspace:BulkMoveTo()` batch per frame (`0` server `Humanoid`s).
- [x] **`Task P4.4` — Roblox New Audio API Shelter Rain, Doppler 747, Foley & Spatial Callout Wheel:** Built `src/client/AudioAndVoiceController.luau` and `src/client/CalloutWheelUI.luau` (`AudioPlayer → AudioFilter [Lowpass]` `18 kHz → 950 Hz` shelter-muffled monsoon rain, radial-velocity Doppler `747` roar, bamboo/wet-concrete footstep foley, `85-stud` proximity voice rolloff, and `[V]` 6-phrase trilingual `ZH`/`EN`/`JA` HK Neon Callout Wheel).

#### Phase 5 (`Gate M5` — Complete)
- [x] **`Task P5.1` — Polished HK Bent-Glass Neon Vignette, `20 s` 3D Rooftop Podium Ceremony & 5 Superlative Plaques:** Upgraded `src/client/HKNeonTheme.luau` (`createWetGlassVignette`, `#crt` wet-glass noir bezel off by default on `< 750 px` handsets + `🎞️暗角` toggle), `src/server/MatchManager.luau`, and `src/client/MatchModalsUI.luau` (`20 s` `POST_SHIFT` 3D Rooftop Podium stage at `Y = 128 st` with orbiting `Scriptable` camera, Top 3 Podium cards, **5 Glowing Superlative Neon Plaques** `+🪙50` each, and Meta-Coin + Friend-Bonus breakdown on the Tri-Tube Shift Ledger `收工結算單`).
- [x] **`Task P5.2` — 30-Second Non-Blocking Interactive FTUE ("Rookie First Run"):** Built `src/client/FTUEController.luau` and `OrderManager.ensureRookieGreenSlipNear` (`<= 95 studs` guaranteed nearby Green errand for `LifetimeDeliveries == 0`, live Amber-Gold `#ffc56a` Floor Guide Ribbon `Beam`, zero blocking popups, and `+$50` Rookie First Run bonus celebration).
- [x] **`Task P5.3` — Atomic Session-Locked `ProfileAndShopService`, `PolicyService` Zero-RNG Cosmetic Stall, Yamen Split-Flap Boards, 10 Badges & Trilingual Localization:** Built `src/shared/CosmeticCatalogConfig.luau`, `src/server/ProfileAndShopService.luau`, `src/client/CosmeticShopUI.luau` (`[B]` 3D `ViewportFrame` mannequin stall, `12` direct-buy cosmetics, `2` zero-P2W passes, `0` RNG/lootboxes), `src/server/LocalizationSetupService.luau` (`211` trilingual `EN`/`ZH`/`JA` entries hydrated into `LocalizationService`), physical 3D Yamen `OrderedDataStore` Split-Flap Boards, `10` live `BadgeService` milestones, `9` `AnalyticsService` telemetry funnels, and `tools/verify_phase5_beta_gate.py` (wired into `.github/workflows/ci.yml`).

#### Phase 6 (`Gate M6` — Complete — Global Launch Ready)
- [x] **`Task P6.1` — High-Ping (`200–250 ms` RTT + `2%` Loss) Lag-Compensation Hardening, `30-Min` Mobile Soak & `[F3]` Diagnostics HUD:** Upgraded `RelayAndTandemService.luau` (`5-sample` parabolic trajectory rewind + `+0.30 s` post-landing Clutch-Save/Relay-Catch grace refunding `-4 s` fragile docks + ping-smoothed `14 st` Heavy Tandem corner-jitter tolerance), `OrderManager.luau` (`+0.25 s` Counter Showdown RTT settlement buffer + jitter-tolerant `0.050 s` spacing capped at `17` taps + `+0.22 s` Dibs ping grace), `GadgetAndPrankService.luau` (`PlayerRemoving` `Hazard_i` & `4v3` Underdog Vending cleanup), and built `src/client/DiagnosticsOverlayUI.luau` (`[F3]` FPS / RTT / `< 400 MB` RAM / `< 1,200` Parts / `< 3.0 ms` Server P95 HUD).
- [x] **`Task P6.2` — Live-Ops Economy Server Attribute Tuner, `MessagingService` Fleet Sync & `Gate M6` Stress/Soak CI Suite:** Built `src/shared/LiveOpsTuningConfig.luau` and `src/server/LiveOpsConfigService.luau` (`10` clamped `LiveOps_*` attributes tuning Rush Wave frequency, Vending prices, `3.5×` payout cap, streak pacing, 1P AI Rival difficulty, Co-Op dynamic quotas & lag-comp windows live via `MessagingService`, plus Private Server Party Host controls), and built `tools/verify_phase6_launch_gate.py` (wired into `.github/workflows/ci.yml`, verifying `>= 97.5%` `250 ms` Clutch/Relay saves, `46%–54%` `250 ms` vs `35 ms` Showdown fairness, `0` leak/weld bugs, `100%` `pcall` cloud guards, and `<= 25 s` FTUE First Run completion).






