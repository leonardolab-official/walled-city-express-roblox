--!strict
-- Shared Strict Luau Domain & Network DTO Types (Phase 1 Core Loop)
-- Walled City Express (城寨快遞)

export type MatchMode = "TurfScrambleFFA" | "SyndicateRelay4v4" | "CoOpKaiTakRush"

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

export type OrderFeedbackDTO = {
	kind: "CLAIMED" | "DELIVERED" | "EXPIRED" | "SLOTS_FULL" | "PORTAL_ROOF" | "PORTAL_GROUND" | "UNSTUCK",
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
