--!strict
-- Shared Strict Luau Domain & Network DTO Types (Phase 5 Closed Beta, FTUE, Podium Superlatives & Meta Shop)
-- Walled City Express (城寨快遞)

export type MatchMode = "TurfScrambleFFA" | "SyndicateRelay4v4" | "CoOpKaiTakRush"

export type MatchPhase = "VOTING" | "ACTIVE_SHIFT" | "POST_SHIFT"

export type OrderTier = "green" | "yellow" | "red" | "vip" | "tandem"

export type SabotageKind = "RollingShutter" | "WashbasinStack" | "CoreFuseBox" | "CrookedSign"

export type GadgetId =
	"BambooSawhorse"
	| "SoapyMopBucket"
	| "HawkerMegaphone"
	| "CrowdClearerBell"
	| "GripGloves"
	| "WaxedRainPoncho"
	| "ThermosHotTea"

export type SuperlativeId = "TYCOON" | "MENACE" | "RELAY_DUO" | "BUTTERFINGERS" | "PARKOUR_KING"

export type CosmeticCategory = "Hat" | "Umbrella" | "Backpack" | "BellSkin"

export type WorldSlipDTO = {
	orderId: string,
	itemKey: string,
	titleZh: string,
	titleEn: string,
	tier: OrderTier,
	slotsRequired: number,
	pickupShopId: string,
	pickupSector: string,
	pickupZone: string,
	dropoffId: string,
	dropoffSector: string,
	dropoffIsRoof: boolean,
	pickupPos: Vector3,
	dropoffPos: Vector3,
	baseFare: number,
	routeBonus: number,
	windowSecs: number,
	rainSensitive: boolean,
	itemCost: number,
	spawnedAt: number,
	dibsOwnerName: string?,
	dibsExpiresAt: number?,
	isRushBoosted: boolean,
}

export type ActiveOrderDTO = {
	orderId: string,
	itemKey: string,
	titleZh: string,
	titleEn: string,
	tier: OrderTier,
	slotsRequired: number,
	dropoffId: string,
	dropoffSector: string,
	dropoffIsRoof: boolean,
	dropoffPos: Vector3,
	baseFare: number,
	routeBonus: number,
	remainingSecs: number,
	maxWindowSecs: number,
	rainSensitive: boolean,
	isRainBleeding: boolean,
	itemCost: number,
	relayPasses: number,
	contributors: { number }, -- UserIds for 85% Win-Win FFA Brotherhood Split
	isTandem: boolean?,
	tandemPartnerUserId: number?,
}

export type AirborneOrDroppedParcelDTO = {
	parcelId: string,
	order: ActiveOrderDTO,
	ownerUserId: number,
	ownerName: string,
	state: "RELAY_LOB" | "FUMBLE_AIR" | "GROUND_DROPPED",
	originPos: Vector3,
	landingPos: Vector3,
	currentPos: Vector3,
	spawnedAtServer: number,
	landsAtServer: number,
	vipStealableAtServer: number,
}

export type SabotageStateDTO = {
	sabotageId: string,
	kind: SabotageKind,
	position: Vector3,
	cooldownUntilServer: number,
	activeUntilServer: number,
	triggeredByUserId: number?,
}

export type VendingItemSpecDTO = {
	slotNum: number,
	gadgetId: GadgetId,
	titleZh: string,
	titleEn: string,
	price: number,
	isCoOpSafe: boolean,
}

export type ShiftReceiptRowDTO = {
	titleZh: string,
	titleEn: string,
	tier: OrderTier,
	cashDelta: number,
	status: "DONE" | "EXPIRED" | "STARTER" | "RELAY_SPLIT",
}

export type RivalLeaderboardEntryDTO = {
	id: string,
	displayName: string,
	isAI: boolean,
	teamName: string?,
	cash: number,
	deliveries: number,
	streakMult: number,
	onTeaBreak: boolean,
	hasLeaderHeat: boolean?,
	worldPos: Vector3?,
}

export type ShowdownStateDTO = {
	showdownId: string,
	orderId: string,
	titleZh: string,
	tier: OrderTier,
	baseFare: number,
	opponentName: string,
	myTaps: number,
	oppTaps: number,
	remainingSecs: number,
	resolvedWinnerName: string?,
	didWin: boolean?,
}

export type MatchStateDTO = {
	phase: MatchPhase,
	selectedMode: MatchMode,
	phaseRemainingSecs: number,
	voteCounts: {
		TurfScrambleFFA: number,
		SyndicateRelay4v4: number,
		CoOpKaiTakRush: number,
	},
	rushZoneId: string,
	rushSectorId: string,
	rushBannerText: string,
	coopEarnedCash: number,
	coopTargetQuota: number,
	aiRivalCount: number,
	teamScores: {
		DragonRed: number,
		JadeGreen: number,
	},
}

export type SuperlativeAwardDTO = {
	id: SuperlativeId,
	icon: string,
	titleZh: string,
	titleEn: string,
	winnerName: string,
	statText: string,
	metaCoinBonus: number,
}

export type ShiftSummaryDTO = {
	mode: MatchMode,
	winnerHeadlineZh: string,
	winnerHeadlineEn: string,
	coopCleared: boolean,
	coopEarned: number,
	coopQuota: number,
	myDeliveries: number,
	myPeakStreak: number,
	myTotalCash: number,
	standings: { RivalLeaderboardEntryDTO },
	myReceipts: { ShiftReceiptRowDTO },
	superlatives: { SuperlativeAwardDTO }?,
	metaCoinsEarned: number?,
	friendBonusPct: number?,
	vipMultiplierApplied: boolean?,
}

export type CosmeticItemSpecDTO = {
	id: string,
	category: CosmeticCategory,
	tier: number,
	priceCoins: number,
	titleZh: string,
	titleEn: string,
	accentHex: string,
	descZh: string,
	descEn: string,
}

export type GamepassSpecDTO = {
	id: string,
	gamepassId: number,
	titleZh: string,
	titleEn: string,
	descZh: string,
	descEn: string,
	isCosmeticOrMetaOnly: boolean,
}

export type BadgeMilestoneSpecDTO = {
	id: string,
	badgeId: number,
	icon: string,
	titleZh: string,
	titleEn: string,
	descZh: string,
}

export type EquippedCosmeticsDTO = {
	Hat: string?,
	Umbrella: string?,
	Backpack: string?,
	BellSkin: string?,
}

export type PlayerProfileDTO = {
	metaCoins: number,
	lifetimeCash: number,
	lifetimeDeliveries: number,
	shiftsPlayed: number,
	ftueCompleted: boolean,
	vipPassOwned: boolean,
	partyHostPassOwned: boolean,
	paidRandomRestricted: boolean,
	ownedCosmetics: { string },
	equipped: EquippedCosmeticsDTO,
	unlockedBadges: { string },
	inServerFriendCount: number,
}

export type OrderFeedbackDTO = {
	kind: "CLAIMED"
		| "DELIVERED"
		| "RELAY_SPLIT_BONUS"
		| "EXPIRED"
		| "SLOTS_FULL"
		| "PORTAL_ROOF"
		| "PORTAL_GROUND"
		| "DIBS_CALLED"
		| "SHOWDOWN_WIN"
		| "SHOWDOWN_CONSOLATION"
		| "LATE_JOIN_PACK"
		| "PRANK_SKID"
		| "CLUTCH_SAVE"
		| "RELAY_CATCH"
		| "VIP_INTERCEPT"
		| "WALL_BOOST"
		| "GADGET_ACQUIRED"
		| "BLACKOUT_HIT"
		| "NAV_SCRAMBLED"
		| "ROOKIE_FTUE_BONUS",
	cashDelta: number,
	titleZh: string,
	titleEn: string,
	multiplier: number,
	tier: OrderTier?,
}

export type WeatherKind = "ClearNeon" | "HumidHaze" | "LightRain" | "MonsoonStorm"

export type CalloutId = "PASS_HERE" | "HELP_CARRY" | "ON_ROOF" | "WATCH_OUT" | "NICE_CATCH" | "HAHA_SORRY"

export type CalloutBroadcastDTO = {
	senderId: string,
	senderName: string,
	calloutId: CalloutId,
	textZh: string,
	textEn: string,
	textJa: string,
	worldPos: Vector3,
}

export type NavNode = {
	id: number,
	position: Vector3,
	layer: number,
	kind: number,
}

export type PathResult = {
	reachable: boolean,
	totalCostStuds: number,
	waypoints: { Vector3 },
	nextDirection: Vector3,
	targetElevationDelta: number,
}

return {}
