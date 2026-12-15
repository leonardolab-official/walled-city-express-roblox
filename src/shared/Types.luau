--!strict
-- Shared Strict Luau Domain Types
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

export type OrderSlip = {
	orderId: string,
	itemKey: string,
	tier: OrderTier,
	slotsRequired: number,
	pickupShopId: string,
	dropoffTargetId: string,
	pickupPos: Vector3,
	dropoffPos: Vector3,
	baseFare: number,
	remainingSecs: number,
	maxWindowSecs: number,
	rainSensitive: boolean,
	spillOnFumble: boolean,
	relayContributors: { number }, -- UserIds for 85% Win-Win Brotherhood Split / Crew Relay
	fumbledAtServerTime: number?,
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
