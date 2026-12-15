--!strict
-- Shared Strict Luau Domain & Network DTO Types (Phase 3 Social Mischief, Sabotage & Brotherhood Relays)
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

export type PodiumWinnerDTO = {
	rank: number,
	displayName: string,
	cash: number,
	deliveries: number,
	isAI: boolean,
	teamName: string?,
}

export type SuperlativeAwardDTO = {
	awardId: string,
	icon: string,
	titleZh: string,
	titleEn: string,
	winnerName: string,
	statLabel: string,
	metaCoinBonus: number,
	didWin: boolean,
	tubeStyle: "Amber" | "Jade" | "Vermilion",
}

export type PlayerProfileSnapshotDTO = {
	metaCoins: number,
	lifetimeDeliveries: number,
	lifetimeCashEarned: number,
	shiftsPlayed: number,
	ownedCosmetics: { string },
	equippedByCategory: { [string]: string },
	unlockedBadges: { string },
	ownsVIPPass: boolean,
	ownsPartyHostPass: boolean,
	policyNoRandomPaid: boolean,
	friendCountInServer: number,
	friendBonusPct: number,
}

export type LeaderboardRowDTO = {
	rank: number,
	displayName: string,
	scoreValue: number,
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
	podiumTop3: { PodiumWinnerDTO },
	superlatives: { SuperlativeAwardDTO },
	metaCoinsEarned: number,
	friendCountInServer: number,
	friendBonusPct: number,
	newMetaCoinBalance: number,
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
		| "NAV_SCRAMBLED",
	cashDelta: number,
	titleZh: string,
	titleEn: string,
	multiplier: number,
	tier: OrderTier?,
}

export type WeatherKind = "clear" | "haze" | "rain" | "market"

export type CalloutBroadcastDTO = {
	senderUserId: number,
	senderName: string,
	calloutId: number,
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
