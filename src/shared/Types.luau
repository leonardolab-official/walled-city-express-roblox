--!strict
-- Shared Strict Luau Domain & Network DTO Types (Phase 2 Competitive Rivals, Modes & AI Fallback)
-- Walled City Express (城寨快遞)

export type MatchMode = "TurfScrambleFFA" | "SyndicateRelay4v4" | "CoOpKaiTakRush"

export type MatchPhase = "VOTING" | "ACTIVE_SHIFT" | "POST_SHIFT"

export type OrderTier = "green" | "yellow" | "red" | "vip" | "tandem"

export type SabotageKind = "RollingShutter" | "WashbasinStack" | "CoreFuseBox" | "CrookedSign"

export type GadgetId =
	"BambooSawhorse"
	| "SoapyMopBucket"
	| "FirecrackerString"
	| "RoastDuckDecoy"
	| "HawkerMegaphone"
	| "MonsoonUmbrellaGust"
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
}

export type ShiftReceiptRowDTO = {
	titleZh: string,
	titleEn: string,
	tier: OrderTier,
	cashDelta: number,
	status: "DONE" | "EXPIRED" | "STARTER",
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
}

export type OrderFeedbackDTO = {
	kind: "CLAIMED"
		| "DELIVERED"
		| "EXPIRED"
		| "SLOTS_FULL"
		| "PORTAL_ROOF"
		| "PORTAL_GROUND"
		| "DIBS_CALLED"
		| "SHOWDOWN_WIN"
		| "SHOWDOWN_CONSOLATION"
		| "LATE_JOIN_PACK",
	cashDelta: number,
	titleZh: string,
	titleEn: string,
	multiplier: number,
	tier: OrderTier?,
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
