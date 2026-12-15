--!strict
-- Master Constants & HK Neon Signcraft Tokens (v1.5 Locked Spec)
-- Walled City Express (城寨快遞)

local Constants = {
	-- Spatial Scale & Three-Tier Alley Standards
	STUDS_PER_METER = 3.5,
	FLOOR_HEIGHT_STUDS = 8.75,
	MAX_FLOORS = 14,
	ALLEY_WIDTH_TIER1_MAIN = 14.0,
	ALLEY_WIDTH_TIER2_SIDE = 9.5,
	ALLEY_WIDTH_TIER3_SLIT = 6.0,

	-- R15 Courier Normalization & Movement
	WALK_SPEED_STUDS = 18.0,
	SPRINT_SPEED_STUDS = 26.0,
	TANDEM_SYNC_SPRINT_MULT = 1.20,
	SHARED_UMBRELLA_RADIUS_STUDS = 6.0,
	SHARED_UMBRELLA_DRAFT_MULT = 1.08,
	PARCEL_THROW_MAX_STUDS = 28.0,
	PARCEL_CATCH_CONE_PADDING_STUDS = 2.5,

	-- Economy, Social Tension & Cold-Start AI Fallback
	ENABLE_AI_COURIER_FALLBACK = true,
	MAX_AI_COURIER_RIVALS = 3,
	MAX_PARCEL_SLOTS = 3,
	MAX_PAYOUT_MULTIPLIER = 3.5,
	FFA_BROTHERHOOD_SPLIT_RATIO = 0.85,
	VIP_FUMBLE_STEAL_GRACE_SECS = 1.5,
	CLUTCH_SAVE_AIR_TIME_SECS = 0.9,
	PRANK_SKID_DURATION_SECS = 1.4,
	PRANK_IMMUNITY_SHIELD_SECS = 6.0,
	ALLEY_SABOTAGE_COOLDOWN_SECS = 20.0,
	DIBS_TELEGRAPH_RADIUS_STUDS = 25.0,
	RIVAL_RADAR_RADIUS_STUDS = 45.0,
	SHOWDOWN_DURATION_SECS = 1.6,
	SHOWDOWN_MAX_TAPS_PER_SEC = 10,

	-- 19-Group PhysicsService Collision Matrix
	MAX_RUNNER_SLOTS = 8,
	COLLISION_GROUP_SHELL = "BeveledShell",
	COLLISION_GROUP_CROWD = "CrowdVisual",
	COLLISION_GROUP_PARCEL = "ParcelProjectile",

	-- Polished 1987 Hong Kong Bent-Glass Neon & Wrought-Iron Signbox Palette (from HTML reference)
	UI = {
		IronHousing = Color3.fromHex("#120806"),
		IronModal = Color3.fromHex("#0e0c0a"),
		IronPrompt = Color3.fromHex("#1a1411"),
		IronDivider = Color3.fromHex("#4a342c"),
		IronSlipBorder = Color3.fromHex("#5a3028"),
		UnlitGlassTrack = Color3.fromHex("#2a100e"),
		BrassKicker = Color3.fromHex("#c6a15a"),
		BrassOchre = Color3.fromHex("#d4b56a"),
		BrassFillet = Color3.fromHex("#8d6d38"),
		WarmCreamInk = Color3.fromHex("#ffe7df"),
		PaperModalInk = Color3.fromHex("#f4e7cf"),
		TungstenWhite = Color3.fromHex("#ffffff"),

		-- Tube 1: Jade Argon Green
		JadeCore = Color3.fromHex("#eaffea"),
		JadeTube = Color3.fromHex("#3dff88"),
		JadeHalo = Color3.fromHex("#14e06a"),

		-- Tube 2: Warm Amber-Gold Transformer
		AmberCore = Color3.fromHex("#fff4d2"),
		AmberTube = Color3.fromHex("#ffc56a"),
		AmberMid = Color3.fromHex("#ffe7a4"),
		AmberHalo = Color3.fromHex("#ffb020"),

		-- Tube 3: Cinnabar Vermilion Neon
		VermilionCore = Color3.fromHex("#ffd4cc"),
		VermilionTube = Color3.fromHex("#ff4a38"),
		VermilionAlert = Color3.fromHex("#ff3a2a"),
		VermilionHalo = Color3.fromHex("#ff2418"),

		-- Architectural Radar Dock Palette (delivery.json)
		RadarPitchBg = Color3.fromHex("#090807"),
		RadarLotPlate = Color3.fromHex("#3d342b"),
		RadarStoneMass = Color3.fromHex("#c4b8a6"),
		RadarRoofActive = Color3.fromHex("#74685c"),
		RadarRoofCluster = Color3.fromHex("#564e46"),
	},
}

return table.freeze(Constants)
