--!strict
-- Phase 2B Server-Authoritative OrderManager:
--   - Scarcity Spawner + 60s Hot-Street Rush Waves (60% high-tier concentration)
--   - 25-Stud Call-Dibs Bell [Q] (2.5s telegraph) & 1.6s Bell-Mash Counter Showdowns (<= 10 taps/s cap)
--   - Supports both Human Players and 1-Player AI Courier Rivals
--   - 3-Slot Stacking, Monsoon Rain Bleed, 3.5x Payout Cap, 4v4 / Co-Op Hooks & Shift Receipt Log

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))
local RemoteSanitizer = require(Shared:WaitForChild("RemoteSanitizer"))
local LiveOpsTuningConfig = require(Shared:WaitForChild("LiveOpsTuningConfig"))
local NavGraphPathfinder = require(Shared:WaitForChild("NavGraphPathfinder"))

local ConfigFolder = Shared:WaitForChild("Config")
local DeliveryConfig = require(ConfigFolder:WaitForChild("DeliveryConfig"))
local NavMarkersConfig = require(ConfigFolder:WaitForChild("NavMarkersConfig"))

local CollisionGroupService = require(script.Parent:WaitForChild("CollisionGroupService"))
local ProfileAndShopService = require(script.Parent:WaitForChild("ProfileAndShopService"))

local OrderManager = {}

type DisconnectDropHook = (
	player: Player,
	activeOrders: { Types.ActiveOrderDTO },
	dropPos: Vector3,
	teamName: string?
) -> ()
local disconnectDropHook: DisconnectDropHook? = nil

function OrderManager.setDisconnectDropHook(hook: DisconnectDropHook)
	disconnectDropHook = hook
end

type PlayerOrderState = {
	active: { Types.ActiveOrderDTO },
	receipts: { Types.ShiftReceiptRowDTO },
	streakIndex: number,
	peakStreakMult: number,
	deliveriesCompleted: number,
	lifetimeDeliveries: number,
	lastActionClock: number,
	lastPortalClock: number,
	speedBoostUntil: number,
	speedBoostMult: number,
	isSprinting: boolean,
	tandemDragSlow: boolean,
}

type ContenderRef = {
	key: string, -- "P_<userId>" or "AI_<botId>"
	displayName: string,
	player: Player?,
	isAI: boolean,
	aiTapRate: number,
	taps: number,
	lastTapClock: number,
	tapWindowStart: number,
	tapsInWindow: number,
}

type ActiveShowdown = {
	showdownId: string,
	slip: Types.WorldSlipDTO,
	endsAt: number,
	settleAt: number,
	maxTapsCap: number,
	a: ContenderRef,
	b: ContenderRef,
}

local STREAK_STEPS = { 1.0, 1.1, 1.25, 1.4, 1.5 }
local BATCH_MULTS = { [1] = 1.0, [2] = 1.25, [3] = 1.55 }

local TIER_COLORS: { [Types.OrderTier]: Color3 } = {
	green = Constants.UI.JadeTube,
	yellow = Constants.UI.AmberTube,
	red = Constants.UI.VermilionTube,
	vip = Color3.fromHex("#ffe066"),
	tandem = Color3.fromHex("#4ef2ff"),
}

local TIER_GLYPHS: { [Types.OrderTier]: string } = {
	green = "●",
	yellow = "◆",
	red = "▲天台",
	vip = "★御宴",
	tandem = "👥",
}

local worldSlips: { [string]: Types.WorldSlipDTO } = {}
local slipDibsInternal: {
	[string]: {
		ownerKey: string,
		ownerName: string,
		ownerPlayer: Player?,
		isAI: boolean,
		expiresAt: number,
	},
} = {}
local worldBeacons: { [string]: BasePart } = {}
local playerStates: { [number]: PlayerOrderState } = {}
local activeShowdowns: { [string]: ActiveShowdown } = {}

local matchActive = true
local currentMode: Types.MatchMode = "TurfScrambleFFA"
local currentRushZone = "kwong"
local currentRushSector = "Sector_03"
local activeRunnerCountOverride: (() -> number)? = nil
local onCashEarnedCallback: ((player: Player?, botId: string?, amount: number) -> ())? = nil

local nextOrderSeq = 0
local nextShowdownSeq = 0
local rng = Random.new()

local beaconsFolder: Folder
local syncWorldSlipsRemote: RemoteEvent
local syncActiveOrdersRemote: RemoteEvent
local orderFeedbackRemote: RemoteEvent
local claimOrderRemote: RemoteEvent
local deliverOrderRemote: RemoteEvent
local useStairPortalRemote: RemoteEvent
local callDibsRemote: RemoteEvent
local showdownTapRemote: RemoteEvent
local showdownStateRemote: RemoteEvent

local shelterRayParams = RaycastParams.new()
shelterRayParams.FilterType = Enum.RaycastFilterType.Include

function OrderManager.setHooks(
	runnerCountFn: () -> number,
	cashEarnedFn: (player: Player?, botId: string?, amount: number) -> ()
)
	activeRunnerCountOverride = runnerCountFn
	onCashEarnedCallback = cashEarnedFn
end

local function getTargetSlipCap(): number
	local runnerCount = if activeRunnerCountOverride
		then math.max(1, activeRunnerCountOverride())
		else math.max(1, #Players:GetPlayers())
	return math.clamp(math.ceil(runnerCount * 1.25) + 1, 5, 11)
end

local function getUsedSlots(active: { Types.ActiveOrderDTO }): number
	local total = 0
	for _, ord in active do
		total += ord.slotsRequired
	end
	return total
end

local function applyEffectiveWalkSpeed(player: Player)
	local st = playerStates[player.UserId]
	local char = player.Character
	local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
	if not st or not hum then
		return
	end
	local base = if st.isSprinting then Constants.SPRINT_SPEED_STUDS else Constants.WALK_SPEED_STUDS
	local boost = if os.clock() < st.speedBoostUntil then st.speedBoostMult else 1.0
	local drag = if st.tandemDragSlow then 0.72 else 1.0
	local draft = if player:GetAttribute("InDryUmbrellaCone") == true then Constants.SHARED_UMBRELLA_DRAFT_MULT else 1.0
	hum.WalkSpeed = base * boost * drag * draft
end

function OrderManager.setPlayerSprinting(player: Player, sprinting: boolean)
	local st = playerStates[player.UserId]
	if st then
		st.isSprinting = sprinting
		applyEffectiveWalkSpeed(player)
	end
end

local function grantTemporarySpeedBoost(player: Player?, mult: number, durationSecs: number)
	if not player then
		return
	end
	local st = playerStates[player.UserId]
	if st then
		st.speedBoostMult = mult
		st.speedBoostUntil = os.clock() + durationSecs
		applyEffectiveWalkSpeed(player)
	end
end

local function serializeWorldSlips(): { Types.WorldSlipDTO }
	local nowServer = workspace:GetServerTimeNow()
	local list: { Types.WorldSlipDTO } = {}
	for id, slip in worldSlips do
		local dibs = slipDibsInternal[id]
		if dibs and dibs.expiresAt > nowServer then
			slip.dibsOwnerName = dibs.ownerName
			slip.dibsExpiresAt = dibs.expiresAt
		else
			slip.dibsOwnerName = nil
			slip.dibsExpiresAt = nil
			slipDibsInternal[id] = nil
		end
		table.insert(list, slip)
	end
	return list
end

local function broadcastWorldSlips()
	syncWorldSlipsRemote:FireAllClients(serializeWorldSlips())
end

local function sendActiveOrders(player: Player)
	local st = playerStates[player.UserId]
	if st then
		syncActiveOrdersRemote:FireClient(player, st.active)
	end
end

local function createOrRefreshBeacon(slip: Types.WorldSlipDTO)
	local old = worldBeacons[slip.orderId]
	if old then
		old:Destroy()
	end

	local part = Instance.new("Part")
	part.Name = `Beacon_{slip.orderId}`
	part.Size = Vector3.new(2.2, 2.2, 2.2)
	part.Position = slip.pickupPos + Vector3.new(0, 3.6, 0)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = TIER_COLORS[slip.tier]
	part.Transparency = 0.22
	part.Parent = beaconsFolder

	local bbg = Instance.new("BillboardGui")
	bbg.Name = "HKSlipSign"
	bbg.Size = UDim2.fromOffset(162, 50)
	bbg.StudsOffset = Vector3.new(0, 2.9, 0)
	bbg.AlwaysOnTop = false
	bbg.MaxDistance = 145
	bbg.Parent = part

	local plate = Instance.new("Frame")
	plate.Size = UDim2.fromScale(1, 1)
	plate.BackgroundColor3 = Constants.UI.IronHousing
	plate.BackgroundTransparency = 0.05
	plate.BorderSizePixel = 0
	plate.Parent = bbg

	local stroke = Instance.new("UIStroke")
	stroke.Color = if slip.dibsOwnerName then Constants.UI.VermilionTube else TIER_COLORS[slip.tier]
	stroke.Thickness = if slip.isRushBoosted then 2.8 else 2.0
	stroke.Parent = plate

	local rushTag = if slip.isRushBoosted then "🔥" else ""
	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -10, 0, 23)
	title.Position = UDim2.fromOffset(5, 3)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBold
	title.TextSize = 13
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextColor3 = Constants.UI.WarmCreamInk
	title.Text = `{rushTag}{TIER_GLYPHS[slip.tier]} {slip.titleZh}`
	title.Parent = plate

	local sub = Instance.new("TextLabel")
	sub.Size = UDim2.new(1, -10, 0, 20)
	sub.Position = UDim2.fromOffset(5, 26)
	sub.BackgroundTransparency = 1
	sub.Font = Enum.Font.RobotoMono
	sub.TextSize = 12
	sub.TextXAlignment = Enum.TextXAlignment.Left
	sub.TextColor3 = if slip.dibsOwnerName then Constants.UI.VermilionTube else TIER_COLORS[slip.tier]
	local slotDots = string.rep("■", slip.slotsRequired)
	if slip.dibsOwnerName then
		sub.Text = `🔔DIBS: {string.sub(slip.dibsOwnerName, 1, 8)}`
	else
		sub.Text = `${slip.baseFare} · {slotDots} · {slip.windowSecs}s`
	end
	sub.Parent = plate

	worldBeacons[slip.orderId] = part
end

local function removeWorldSlip(orderId: string)
	worldSlips[orderId] = nil
	slipDibsInternal[orderId] = nil
	local beacon = worldBeacons[orderId]
	if beacon then
		beacon:Destroy()
		worldBeacons[orderId] = nil
	end
end

local function pickCargoForShopKind(shopKind: string): (string, any)
	local kindMap = DeliveryConfig.runKindItem :: any
	local itemsMap = DeliveryConfig.runItem :: any
	local candidates = kindMap[shopKind]
	if typeof(candidates) == "table" and #candidates > 0 then
		local chosenKey = candidates[rng:NextInteger(1, #candidates)]
		if itemsMap[chosenKey] then
			return chosenKey, itemsMap[chosenKey]
		end
	end
	return "bbq", itemsMap.bbq
end

local function spawnOneWorldSlip()
	if not matchActive then
		return
	end
	local shops = NavMarkersConfig.shops :: { any }
	local roofs = NavMarkersConfig.roofDropoffs :: { any }
	if #shops < 2 then
		return
	end

	local busyShops: { [string]: boolean } = {}
	for _, s in worldSlips do
		busyShops[s.pickupShopId] = true
	end
	for _, sd in activeShowdowns do
		busyShops[sd.slip.pickupShopId] = true
	end

	local shiftLeft = tonumber(ReplicatedStorage:GetAttribute("ShiftRemainingSecs")) or 270
	local roll = rng:NextNumber()
	local tier: Types.OrderTier
	if #Players:GetPlayers() >= 2 and shiftLeft > 45 and roll < 0.08 then
		tier = "tandem"
	elseif shiftLeft <= 60 and roll < 0.25 then
		tier = "vip"
	elseif roll < 0.14 then
		tier = "vip"
	elseif roll < 0.34 and #roofs > 0 then
		tier = "red"
	elseif roll < 0.65 then
		tier = "yellow"
	else
		tier = "green"
	end

	-- 60% of high-tier (Yellow/Red/VIP/Tandem) orders concentrate in the active 60s Hot-Street Rush District!
	local preferRush = (tier ~= "green") and (rng:NextNumber() < 0.60)
	local pickupShop: any = nil

	if preferRush then
		local rushCandidates: { any } = {}
		for _, cand in shops do
			if not busyShops[cand.shopId] and (cand.zone == currentRushZone or cand.sector == currentRushSector) then
				table.insert(rushCandidates, cand)
			end
		end
		if #rushCandidates > 0 then
			pickupShop = rushCandidates[rng:NextInteger(1, #rushCandidates)]
		end
	end

	if not pickupShop then
		for _ = 1, 18 do
			local cand = shops[rng:NextInteger(1, #shops)]
			if not busyShops[cand.shopId] then
				pickupShop = cand
				break
			end
		end
	end
	if not pickupShop then
		return
	end

	local isRushSpot = (pickupShop.zone == currentRushZone or pickupShop.sector == currentRushSector)
	local pickupPos = Vector3.new(pickupShop.xSt, pickupShop.ySt, pickupShop.zSt)
	local dropoffId = ""
	local dropoffSector = ""
	local dropoffPos = Vector3.zero
	local dropoffIsRoof = false

	if tier == "red" and #roofs > 0 then
		local roofTarget = roofs[rng:NextInteger(1, #roofs)]
		dropoffId = roofTarget.roofId
		dropoffSector = roofTarget.sector
		dropoffPos = Vector3.new(roofTarget.xSt, roofTarget.ySt, roofTarget.zSt)
		dropoffIsRoof = true
	else
		local minD = if tier == "green" then 45 elseif tier == "yellow" then 135 else 210
		local maxD = if tier == "green" then 215 elseif tier == "yellow" then 430 else 750
		local bestCand = shops[1]
		local bestErr = math.huge
		for _ = 1, 18 do
			local cand = shops[rng:NextInteger(1, #shops)]
			if cand.shopId ~= pickupShop.shopId then
				local cPos = Vector3.new(cand.xSt, cand.ySt, cand.zSt)
				local flatDist = (cPos - pickupPos).Magnitude
				if flatDist >= minD and flatDist <= maxD then
					bestCand = cand
					bestErr = 0
					break
				end
				local err = if flatDist < minD then (minD - flatDist) else (flatDist - maxD)
				if err < bestErr then
					bestErr = err
					bestCand = cand
				end
			end
		end
		dropoffId = bestCand.shopId
		dropoffSector = bestCand.sector
		dropoffPos = Vector3.new(bestCand.xSt, bestCand.ySt, bestCand.zSt)
		dropoffIsRoof = false
	end

	local pathRes = NavGraphPathfinder.findPath(pickupPos, dropoffPos, false)
	local pathDist = if pathRes.reachable then pathRes.totalCostStuds else (dropoffPos - pickupPos).Magnitude * 1.35

	local itemKey, itemMeta = pickCargoForShopKind(pickupShop.kind)
	if tier == "vip" then
		itemKey = "claypot"
		itemMeta = (DeliveryConfig.runItem :: any).claypot or itemMeta
	elseif tier == "tandem" then
		itemKey = "ice"
		itemMeta = (DeliveryConfig.runItem :: any).ice or itemMeta
	end

	local baseFare: number
	local bonusSecs: number
	if tier == "green" then
		baseFare = rng:NextInteger(16, 24)
		bonusSecs = 18
	elseif tier == "yellow" then
		baseFare = rng:NextInteger(28, 42)
		bonusSecs = 22
	elseif tier == "red" then
		baseFare = rng:NextInteger(46, 68)
		bonusSecs = 38
	elseif tier == "tandem" then
		baseFare = 155
		bonusSecs = 44
	else
		baseFare = rng:NextInteger(75, 95)
		bonusSecs = 34
	end

	if isRushSpot then
		baseFare = math.round(baseFare * 1.15)
	end

	local routeBonus = 0
	if pickupShop.sector ~= dropoffSector then
		routeBonus += 6
	end
	if dropoffIsRoof then
		routeBonus += 8
	end

	local windowSecs = math.clamp(math.floor((pathDist / 21.0) * 1.35 + bonusSecs), 24, 115)

	nextOrderSeq += 1
	local orderId = string.format("ORD_%04d", nextOrderSeq)

	local slipTitleZh = if tier == "vip"
		then `★御宴{itemMeta.zh}`
		elseif tier == "tandem" then "雙人擔挑大冰磚"
		else tostring(itemMeta.zh)
	local slipTitleEn = if tier == "vip"
		then `VIP {itemMeta.en}`
		elseif tier == "tandem" then "Heavy Tandem Ice Crate"
		else tostring(itemMeta.en)

	local slip: Types.WorldSlipDTO = {
		orderId = orderId,
		itemKey = itemKey,
		titleZh = slipTitleZh,
		titleEn = slipTitleEn,
		tier = tier,
		slotsRequired = if tier == "tandem" then 2 else math.clamp(tonumber(itemMeta.slots) or 1, 1, 2),
		pickupShopId = pickupShop.shopId,
		pickupSector = pickupShop.sector,
		pickupZone = tostring(pickupShop.zone),
		dropoffId = dropoffId,
		dropoffSector = dropoffSector,
		dropoffIsRoof = dropoffIsRoof,
		pickupPos = pickupPos,
		dropoffPos = dropoffPos,
		baseFare = baseFare,
		routeBonus = routeBonus,
		windowSecs = windowSecs,
		rainSensitive = itemMeta.rain == true,
		itemCost = tonumber(itemMeta.cost) or 10,
		spawnedAt = workspace:GetServerTimeNow(),
		dibsOwnerName = nil,
		dibsExpiresAt = nil,
		isRushBoosted = isRushSpot,
	}

	worldSlips[orderId] = slip
	createOrRefreshBeacon(slip)
end

local function replenishWorldSlips()
	if not matchActive then
		return
	end
	local target = getTargetSlipCap()
	local current = 0
	for _ in worldSlips do
		current += 1
	end
	local added = false
	while current < target do
		local before = current
		spawnOneWorldSlip()
		current = 0
		for _ in worldSlips do
			current += 1
		end
		if current == before then
			break
		end
		added = true
	end
	if added then
		broadcastWorldSlips()
	end
end

local function slipToActiveOrder(slip: Types.WorldSlipDTO, initialUserId: number?): Types.ActiveOrderDTO
	local age = workspace:GetServerTimeNow() - slip.spawnedAt
	local finalBase = if age >= 20.0 then math.round(slip.baseFare * 1.25) else slip.baseFare
	local contribs: { number } = {}
	if initialUserId then
		table.insert(contribs, initialUserId)
	end
	return {
		orderId = slip.orderId,
		itemKey = slip.itemKey,
		titleZh = slip.titleZh,
		titleEn = slip.titleEn,
		tier = slip.tier,
		slotsRequired = slip.slotsRequired,
		dropoffId = slip.dropoffId,
		dropoffSector = slip.dropoffSector,
		dropoffIsRoof = slip.dropoffIsRoof,
		dropoffPos = slip.dropoffPos,
		baseFare = finalBase,
		routeBonus = slip.routeBonus,
		remainingSecs = slip.windowSecs,
		maxWindowSecs = slip.windowSecs,
		rainSensitive = slip.rainSensitive,
		isRainBleeding = false,
		itemCost = slip.itemCost,
		relayPasses = 0,
		contributors = contribs,
		isTandem = slip.tier == "tandem",
		tandemPartnerUserId = nil,
	}
end

local function awardSlipToHuman(player: Player, slip: Types.WorldSlipDTO, fromShowdown: boolean)
	local st = playerStates[player.UserId]
	if not st then
		return
	end
	local activeOrd = slipToActiveOrder(slip, player.UserId)
	table.insert(st.active, activeOrd)
	CollisionGroupService.updateVisualCarryStack(player.Character, st.active)
	sendActiveOrders(player)

	if fromShowdown then
		grantTemporarySpeedBoost(player, 1.15, 3.0)
	end

	orderFeedbackRemote:FireClient(player, {
		kind = if fromShowdown then "SHOWDOWN_WIN" else "CLAIMED",
		cashDelta = 0,
		titleZh = activeOrd.titleZh,
		titleEn = activeOrd.titleEn,
		multiplier = LiveOpsTuningConfig.getStreakMultiplier(st.streakIndex),
		tier = activeOrd.tier,
	})
end

-- AI Showdown Result callback table so bots know when they won a contested slip
local aiWonSlipCallbacks: { [string]: (Types.ActiveOrderDTO) -> () } = {}

function OrderManager.registerAIShowdownCallback(botKey: string, cb: (Types.ActiveOrderDTO) -> ())
	aiWonSlipCallbacks[botKey] = cb
end

local function sendShowdownSnapshot(sd: ActiveShowdown, winnerName: string?)
	local rem = math.max(0, sd.endsAt - os.clock())
	if sd.a.player then
		showdownStateRemote:FireClient(sd.a.player, {
			showdownId = sd.showdownId,
			orderId = sd.slip.orderId,
			titleZh = sd.slip.titleZh,
			tier = sd.slip.tier,
			baseFare = sd.slip.baseFare,
			opponentName = sd.b.displayName,
			myTaps = sd.a.taps,
			oppTaps = sd.b.taps,
			remainingSecs = rem,
			resolvedWinnerName = winnerName,
			didWin = if winnerName then (winnerName == sd.a.displayName) else nil,
		})
	end
	if sd.b.player then
		showdownStateRemote:FireClient(sd.b.player, {
			showdownId = sd.showdownId,
			orderId = sd.slip.orderId,
			titleZh = sd.slip.titleZh,
			tier = sd.slip.tier,
			baseFare = sd.slip.baseFare,
			opponentName = sd.a.displayName,
			myTaps = sd.b.taps,
			oppTaps = sd.a.taps,
			remainingSecs = rem,
			resolvedWinnerName = winnerName,
			didWin = if winnerName then (winnerName == sd.b.displayName) else nil,
		})
	end
end

local function startCounterShowdown(
	slip: Types.WorldSlipDTO,
	ownerKey: string,
	ownerName: string,
	ownerPlayer: Player?,
	ownerIsAI: boolean,
	challengerKey: string,
	challengerName: string,
	challengerPlayer: Player?,
	challengerIsAI: boolean
)
	-- In Co-Op mode, runners cooperate — never lock teammates into a PvP counter showdown
	if currentMode == "CoOpKaiTakRush" then
		return false
	end
	if
		currentMode == "SyndicateRelay4v4"
		and ownerPlayer
		and challengerPlayer
		and ownerPlayer.Team ~= nil
		and ownerPlayer.Team == challengerPlayer.Team
	then
		return false
	end

	removeWorldSlip(slip.orderId)
	broadcastWorldSlips()

	nextShowdownSeq += 1
	local sid = string.format("SD_%04d", nextShowdownSeq)
	local now = os.clock()
	local aiDiff = LiveOpsTuningConfig.getAIRivalDifficultyMult()
	local settleGrace = LiveOpsTuningConfig.getShowdownSettleGraceSecs()
	local maxTapsCap = math.floor(Constants.SHOWDOWN_DURATION_SECS * Constants.SHOWDOWN_MAX_TAPS_PER_SEC) + 1

	local sd: ActiveShowdown = {
		showdownId = sid,
		slip = slip,
		endsAt = now + Constants.SHOWDOWN_DURATION_SECS,
		settleAt = now + Constants.SHOWDOWN_DURATION_SECS + settleGrace,
		maxTapsCap = maxTapsCap,
		a = {
			key = ownerKey,
			displayName = ownerName,
			player = ownerPlayer,
			isAI = ownerIsAI,
			aiTapRate = rng:NextNumber(4.4, 6.0) * aiDiff,
			taps = 1, -- Slight 1-tap head start for calling Dibs first!
			lastTapClock = now,
			tapWindowStart = now,
			tapsInWindow = 0,
		},
		b = {
			key = challengerKey,
			displayName = challengerName,
			player = challengerPlayer,
			isAI = challengerIsAI,
			aiTapRate = rng:NextNumber(4.4, 6.0) * aiDiff,
			taps = 1,
			lastTapClock = now,
			tapWindowStart = now,
			tapsInWindow = 0,
		},
	}

	activeShowdowns[sid] = sd
	sendShowdownSnapshot(sd, nil)
	return true
end

-- Public API used by both Human Remotes and AICourierController
function OrderManager.callDibsByRunner(
	runnerKey: string,
	displayName: string,
	position: Vector3,
	player: Player?,
	isAI: boolean
): boolean
	if not matchActive or player and player:GetAttribute("IsSpectator") == true then
		return false
	end

	-- Find closest unclaimed world slip within 25 studs
	local bestSlip: Types.WorldSlipDTO? = nil
	local bestDist = Constants.DIBS_TELEGRAPH_RADIUS_STUDS
	for _, slip in worldSlips do
		local d = (slip.pickupPos - position).Magnitude
		if d <= bestDist then
			bestDist = d
			bestSlip = slip
		end
	end
	if not bestSlip then
		return false
	end

	local nowServer = workspace:GetServerTimeNow()
	local dibsGrace = LiveOpsTuningConfig.getDibsPingGraceSecs()
	local existingDibs = slipDibsInternal[bestSlip.orderId]

	if existingDibs and (existingDibs.expiresAt + dibsGrace) > nowServer and existingDibs.ownerKey ~= runnerKey then
		-- Rival already called Dibs! If we're within 18.5 studs, trigger an immediate 1.6s Counter Showdown!
		if bestDist <= 18.5 then
			local started = startCounterShowdown(
				bestSlip,
				existingDibs.ownerKey,
				existingDibs.ownerName,
				existingDibs.ownerPlayer,
				existingDibs.isAI,
				runnerKey,
				displayName,
				player,
				isAI
			)
			if started then
				replenishWorldSlips()
				return true
			end
		end
		return false
	end

	slipDibsInternal[bestSlip.orderId] = {
		ownerKey = runnerKey,
		ownerName = displayName,
		ownerPlayer = player,
		isAI = isAI,
		expiresAt = nowServer + 2.5,
	}
	bestSlip.dibsOwnerName = displayName
	bestSlip.dibsExpiresAt = nowServer + 2.5
	createOrRefreshBeacon(bestSlip)
	broadcastWorldSlips()

	if player then
		orderFeedbackRemote:FireClient(player, {
			kind = "DIBS_CALLED",
			cashDelta = 0,
			titleZh = bestSlip.titleZh,
			titleEn = bestSlip.titleEn,
			multiplier = 1.0,
			tier = bestSlip.tier,
		})
	end
	return true
end

function OrderManager.attemptClaimByRunner(
	runnerKey: string,
	displayName: string,
	position: Vector3,
	orderId: string,
	usedSlots: number,
	player: Player?,
	isAI: boolean
): Types.ActiveOrderDTO?
	if not matchActive then
		return nil
	end
	if player and player:GetAttribute("IsSpectator") == true then
		return nil
	end

	local slip = worldSlips[orderId]
	if not slip or (position - slip.pickupPos).Magnitude > 16.5 then
		return nil
	end

	if usedSlots + slip.slotsRequired > Constants.MAX_PARCEL_SLOTS then
		if player then
			orderFeedbackRemote:FireClient(player, {
				kind = "SLOTS_FULL",
				cashDelta = 0,
				titleZh = "貨袋已滿 (3/3)",
				titleEn = "SLOTS FULL (3/3)",
				multiplier = 1.0,
				tier = slip.tier,
			})
		end
		return nil
	end

	-- Check if another rival holds active Dibs (including +0.22s high-ping Dibs grace buffer)
	local nowServer = workspace:GetServerTimeNow()
	local dibsGrace = LiveOpsTuningConfig.getDibsPingGraceSecs()
	local dibs = slipDibsInternal[orderId]
	if dibs and (dibs.expiresAt + dibsGrace) > nowServer and dibs.ownerKey ~= runnerKey then
		local started = startCounterShowdown(
			slip,
			dibs.ownerKey,
			dibs.ownerName,
			dibs.ownerPlayer,
			dibs.isAI,
			runnerKey,
			displayName,
			player,
			isAI
		)
		if started then
			replenishWorldSlips()
			return nil
		end
	end

	removeWorldSlip(orderId)
	local activeOrd = slipToActiveOrder(slip, if player then player.UserId else nil)

	if player then
		local st = playerStates[player.UserId]
		if st then
			table.insert(st.active, activeOrd)
			CollisionGroupService.updateVisualCarryStack(player.Character, st.active)
			sendActiveOrders(player)
			orderFeedbackRemote:FireClient(player, {
				kind = "CLAIMED",
				cashDelta = 0,
				titleZh = activeOrd.titleZh,
				titleEn = activeOrd.titleEn,
				multiplier = LiveOpsTuningConfig.getStreakMultiplier(st.streakIndex),
				tier = activeOrd.tier,
			})
		end
	end

	replenishWorldSlips()
	broadcastWorldSlips()
	return activeOrd
end

function OrderManager.getOpenWorldSlips(): { Types.WorldSlipDTO }
	return serializeWorldSlips()
end

local function creditCashToHuman(player: Player, amount: number)
	local curCash = tonumber(player:GetAttribute("PurseCash")) or 0
	local newCash = math.max(0, curCash + amount)
	player:SetAttribute("PurseCash", newCash)

	local ls = player:FindFirstChild("leaderstats")
	local cashStat = if ls then ls:FindFirstChild("HK$") :: IntValue? else nil
	if cashStat then
		cashStat.Value = newCash
	end

	if amount > 0 and onCashEarnedCallback then
		onCashEarnedCallback(player, nil, amount)
	end
end

function OrderManager.deductPurseCash(player: Player, cost: number): boolean
	local curCash = tonumber(player:GetAttribute("PurseCash")) or 0
	if curCash < cost then
		return false
	end
	local newCash = curCash - cost
	player:SetAttribute("PurseCash", newCash)
	local ls = player:FindFirstChild("leaderstats")
	local cashStat = if ls then ls:FindFirstChild("HK$") :: IntValue? else nil
	if cashStat then
		cashStat.Value = newCash
	end
	return true
end

function OrderManager.sendFeedback(player: Player, fb: Types.OrderFeedbackDTO)
	orderFeedbackRemote:FireClient(player, fb)
end

function OrderManager.grantSpeedBoost(player: Player, mult: number, durationSecs: number)
	grantTemporarySpeedBoost(player, mult, durationSecs)
end

-- Applies 1.4s non-ragdoll banana-skid slow AND automatic 6.0s "Grumpy Focus" Prank Immunity Shield
function OrderManager.applyPrankSkid(player: Player): boolean
	local nowSrv = workspace:GetServerTimeNow()
	local shieldUntil = tonumber(player:GetAttribute("PrankShieldUntil")) or 0
	local glovesUntil = tonumber(player:GetAttribute("GripGlovesUntil")) or 0
	if nowSrv < shieldUntil then
		return false
	end
	player:SetAttribute("PrankShieldUntil", nowSrv + Constants.PRANK_IMMUNITY_SHIELD_SECS)
	grantTemporarySpeedBoost(player, 0.42, Constants.PRANK_SKID_DURATION_SECS)
	orderFeedbackRemote:FireClient(player, {
		kind = "PRANK_SKID",
		cashDelta = 0,
		titleZh = "跣腳！6秒免整蠱護盾",
		titleEn = "SKID! 6s IMMUNITY SHIELD",
		multiplier = 1.0,
	})
	-- Grip Gloves protect carried cargo from fumbling even when skidding!
	return nowSrv >= glovesUntil
end

function OrderManager.getPlayerFreeSlots(player: Player): number
	local st = playerStates[player.UserId]
	if not st then
		return 0
	end
	return math.max(0, Constants.MAX_PARCEL_SLOTS - getUsedSlots(st.active))
end

function OrderManager.getPlayerActiveCount(player: Player): number
	local st = playerStates[player.UserId]
	return if st then #st.active else 0
end

function OrderManager.peekTopActiveOrder(player: Player): Types.ActiveOrderDTO?
	local st = playerStates[player.UserId]
	if not st or #st.active == 0 then
		return nil
	end
	return st.active[#st.active]
end

function OrderManager.hasActiveTandemOrder(player: Player): boolean
	local st = playerStates[player.UserId]
	if not st then
		return false
	end
	for _, ord in st.active do
		if ord.isTandem == true then
			return true
		end
	end
	return false
end

function OrderManager.setTandemPartner(pioneer: Player, partnerUserId: number?, soloDragSlow: boolean)
	local st = playerStates[pioneer.UserId]
	if not st then
		return
	end
	st.tandemDragSlow = soloDragSlow
	local changed = false
	for _, ord in st.active do
		if ord.isTandem == true then
			ord.tandemPartnerUserId = partnerUserId
			changed = true
		end
	end
	applyEffectiveWalkSpeed(pioneer)
	if changed then
		sendActiveOrders(pioneer)
	end
end

function OrderManager.refreshWalkSpeed(player: Player)
	applyEffectiveWalkSpeed(player)
end

function OrderManager.popTopActiveOrder(player: Player): Types.ActiveOrderDTO?
	local st = playerStates[player.UserId]
	if not st or #st.active == 0 then
		return nil
	end
	local top = table.remove(st.active, #st.active)
	CollisionGroupService.updateVisualCarryStack(player.Character, st.active)
	sendActiveOrders(player)
	return top
end

function OrderManager.giveOrderToPlayer(
	player: Player,
	ord: Types.ActiveOrderDTO,
	feedbackKind: "CLAIMED" | "RELAY_CATCH" | "CLUTCH_SAVE" | "VIP_INTERCEPT"
): boolean
	local st = playerStates[player.UserId]
	if not st then
		return false
	end
	if getUsedSlots(st.active) + ord.slotsRequired > Constants.MAX_PARCEL_SLOTS then
		return false
	end

	local alreadyListed = false
	for _, uid in ord.contributors do
		if uid == player.UserId then
			alreadyListed = true
			break
		end
	end
	if not alreadyListed then
		table.insert(ord.contributors, player.UserId)
	end

	table.insert(st.active, ord)
	CollisionGroupService.updateVisualCarryStack(player.Character, st.active)
	sendActiveOrders(player)
	orderFeedbackRemote:FireClient(player, {
		kind = feedbackKind,
		cashDelta = 0,
		titleZh = ord.titleZh,
		titleEn = ord.titleEn,
		multiplier = STREAK_STEPS[st.streakIndex],
		tier = ord.tier,
	})
	return true
end

function OrderManager.addFreshnessToAll(player: Player, addSecs: number)
	local st = playerStates[player.UserId]
	if not st or #st.active == 0 then
		return
	end
	for _, ord in st.active do
		ord.remainingSecs = math.min(ord.maxWindowSecs, ord.remainingSecs + addSecs)
	end
	sendActiveOrders(player)
end

-- Tall-Poppy Leader Heat (B3): true when holding 3/3 slots, a ★ VIP order, or >= 1.4x streak
function OrderManager.hasLeaderHeat(player: Player): boolean
	local st = playerStates[player.UserId]
	if not st then
		return false
	end
	if getUsedSlots(st.active) >= 3 or (STREAK_STEPS[st.streakIndex] or 1.0) >= 1.4 then
		return true
	end
	for _, ord in st.active do
		if ord.tier == "vip" or ord.isTandem then
			return true
		end
	end
	return false
end

function OrderManager.grantLateJoinStarterPack(player: Player)
	local st = playerStates[player.UserId]
	if not st then
		return
	end
	creditCashToHuman(player, 40)
	grantTemporarySpeedBoost(player, 1.18, 6.0)
	table.insert(st.receipts, {
		titleZh = "中途入城開工利是",
		titleEn = "Late-Join Starter Pack",
		tier = "yellow",
		cashDelta = 40,
		status = "STARTER",
	})
	orderFeedbackRemote:FireClient(player, {
		kind = "LATE_JOIN_PACK",
		cashDelta = 40,
		titleZh = "開工利是 +$40",
		titleEn = "LATE-JOIN PACK +$40",
		multiplier = 1.0,
		tier = "yellow",
	})
end

-- Task P5.2: Guarantees a rookie courier (LifetimeDeliveries == 0) has an easy short-alley Green slip <= 95 studs away
function OrderManager.ensureRookieGreenSlipNear(originPos: Vector3)
	if not matchActive then
		return
	end
	for _, slip in worldSlips do
		if slip.tier == "green" and (slip.pickupPos - originPos).Magnitude <= 105.0 then
			return
		end
	end

	local shops = NavMarkersConfig.shops :: { any }
	local busyShops: { [string]: boolean } = {}
	for _, s in worldSlips do
		busyShops[s.pickupShopId] = true
	end

	local bestShop: any = nil
	local bestDist = math.huge
	for _, cand in shops do
		if not busyShops[cand.shopId] then
			local d = (Vector3.new(cand.xSt, cand.ySt, cand.zSt) - originPos).Magnitude
			if d < bestDist then
				bestDist = d
				bestShop = cand
			end
		end
	end
	if not bestShop then
		return
	end

	local pickupPos = Vector3.new(bestShop.xSt, bestShop.ySt, bestShop.zSt)
	local dropShop: any = nil
	local bestDropErr = math.huge
	for _, cand in shops do
		if cand.shopId ~= bestShop.shopId then
			local d = (Vector3.new(cand.xSt, cand.ySt, cand.zSt) - pickupPos).Magnitude
			local err = math.abs(d - 95.0)
			if err < bestDropErr then
				bestDropErr = err
				dropShop = cand
			end
		end
	end
	if not dropShop then
		return
	end

	local itemKey, itemMeta = pickCargoForShopKind(bestShop.kind)
	nextOrderSeq += 1
	local orderId = string.format("ORD_%04d", nextOrderSeq)
	local dropPos = Vector3.new(dropShop.xSt, dropShop.ySt, dropShop.zSt)

	local rookieSlip: Types.WorldSlipDTO = {
		orderId = orderId,
		itemKey = itemKey,
		titleZh = tostring(itemMeta.zh),
		titleEn = tostring(itemMeta.en),
		tier = "green",
		slotsRequired = 1,
		pickupShopId = bestShop.shopId,
		pickupSector = bestShop.sector,
		pickupZone = tostring(bestShop.zone),
		dropoffId = dropShop.shopId,
		dropoffSector = dropShop.sector,
		dropoffIsRoof = false,
		pickupPos = pickupPos,
		dropoffPos = dropPos,
		baseFare = 24,
		routeBonus = 0,
		windowSecs = 55,
		rainSensitive = false,
		itemCost = 6,
		spawnedAt = workspace:GetServerTimeNow(),
		dibsOwnerName = nil,
		dibsExpiresAt = nil,
		isRushBoosted = false,
	}

	worldSlips[orderId] = rookieSlip
	createOrRefreshBeacon(rookieSlip)
	broadcastWorldSlips()
end

function OrderManager.setRushDistrict(zoneId: string, sectorId: string)
	currentRushZone = zoneId
	currentRushSector = sectorId
	replenishWorldSlips()
	broadcastWorldSlips()
end

local function cancelActiveShowdownsOnShiftEnd()
	for _, sd in activeShowdowns do
		sendShowdownSnapshot(sd, "SHIFT_ENDED")
	end
	table.clear(activeShowdowns)
end

function OrderManager.resetForNewShift(active: boolean, mode: Types.MatchMode, zoneId: string, sectorId: string)
	matchActive = active
	currentMode = mode
	currentRushZone = zoneId
	currentRushSector = sectorId

	for id in worldSlips do
		removeWorldSlip(id)
	end
	cancelActiveShowdownsOnShiftEnd()

	if active then
		for _, player in Players:GetPlayers() do
			local st = playerStates[player.UserId]
			if st then
				table.clear(st.active)
				table.clear(st.receipts)
				st.streakIndex = 1
				st.peakStreakMult = 1.0
				st.deliveriesCompleted = 0
				CollisionGroupService.updateVisualCarryStack(player.Character, st.active)
				sendActiveOrders(player)
			end
			player:SetAttribute("PurseCash", 0)
			player:SetAttribute("StreakMultiplier", 1.0)
			player:SetAttribute("DeliveriesDone", 0)
			local ls = player:FindFirstChild("leaderstats")
			local cashStat = if ls then ls:FindFirstChild("HK$") :: IntValue? else nil
			if cashStat then
				cashStat.Value = 0
			end
		end
		replenishWorldSlips()
	end
	broadcastWorldSlips()
end

function OrderManager.setMatchActive(active: boolean)
	matchActive = active
	if not active then
		for id in worldSlips do
			removeWorldSlip(id)
		end
		cancelActiveShowdownsOnShiftEnd()
		broadcastWorldSlips()
	end
end

function OrderManager.getPlayerShiftStats(player: Player): (number, number, number, { Types.ShiftReceiptRowDTO })
	local st = playerStates[player.UserId]
	local cash = tonumber(player:GetAttribute("PurseCash")) or 0
	if not st then
		return 0, 1.0, cash, {}
	end
	return st.deliveriesCompleted, st.peakStreakMult, cash, table.clone(st.receipts)
end

local function isPlayerExposedToRain(player: Player): boolean
	if ReplicatedStorage:GetAttribute("IsRaining") ~= true then
		return false
	end
	-- Shared Monsoon Umbrella Cone or Waxed Rain Poncho cancels 100% of rain bleed!
	if player:GetAttribute("InDryUmbrellaCone") == true then
		return false
	end
	local ponchoUntil = tonumber(player:GetAttribute("RainPonchoUntil")) or 0
	if workspace:GetServerTimeNow() < ponchoUntil then
		return false
	end
	local char = player.Character
	local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
	if not root then
		return false
	end
	local hit = workspace:Raycast(root.Position, Vector3.new(0, 45, 0), shelterRayParams)
	return hit == nil
end

local function getRelayMultiplier(passes: number): number
	if passes >= 3 then
		return 2.0
	elseif passes == 2 then
		return 1.6
	elseif passes == 1 then
		return 1.3
	end
	return 1.0
end

local function handleDeliverOrder(player: Player)
	if not matchActive or player:GetAttribute("IsSpectator") == true then
		return
	end
	local st = playerStates[player.UserId]
	if not st or #st.active == 0 then
		return
	end
	local now = os.clock()
	if now - st.lastActionClock < 0.12 then
		return
	end
	st.lastActionClock = now

	local char = player.Character
	local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
	if not root then
		return
	end

	local usedSlotsBefore = math.clamp(getUsedSlots(st.active), 1, 3)
	local batchMult = BATCH_MULTS[usedSlotsBefore] or 1.0
	local shiftLeft = tonumber(ReplicatedStorage:GetAttribute("ShiftRemainingSecs")) or 270
	local phaseMult = if shiftLeft <= 60 then 1.5 else 1.0

	local remainingList: { Types.ActiveOrderDTO } = {}
	local deliveredAny = false

	for _, ord in st.active do
		if (root.Position - ord.dropoffPos).Magnitude <= 16.5 then
			deliveredAny = true
			local streakMult = LiveOpsTuningConfig.getStreakMultiplier(st.streakIndex)
			local relayMult = getRelayMultiplier(ord.relayPasses)
			local maxCap = LiveOpsTuningConfig.getMaxPayoutMultiplier()
			local combinedMult = math.min(batchMult * relayMult * streakMult * phaseMult, maxCap)
			local speedTip = math.floor(math.max(0, ord.remainingSecs) * 0.75)
			local fullPayout = math.round((ord.baseFare + ord.routeBonus + speedTip) * combinedMult)

			st.deliveriesCompleted += 1
			local persistedLifetime = tonumber(player:GetAttribute("LifetimeDeliveries")) or st.lifetimeDeliveries
			st.lifetimeDeliveries = persistedLifetime + 1
			if persistedLifetime == 0 then
				fullPayout += 50
			end
			if ord.dropoffIsRoof then
				player:SetAttribute("ShiftRoofActions", (tonumber(player:GetAttribute("ShiftRoofActions")) or 0) + 2)
			end
			ProfileAndShopService.recordDeliveryCompleted(player, ord)

			st.streakIndex = math.min(LiveOpsTuningConfig.getMaxStreakSteps(), st.streakIndex + 1)
			local nextStreak = LiveOpsTuningConfig.getStreakMultiplier(st.streakIndex)
			st.peakStreakMult = math.max(st.peakStreakMult, nextStreak)

			player:SetAttribute("StreakMultiplier", nextStreak)
			player:SetAttribute("DeliveriesDone", st.deliveriesCompleted)

			-- Win-Win 85% FFA Brotherhood Split (C1) or Tandem Co-Op Split (C4)
			local partnerPlayer: Player? = nil
			if ord.tandemPartnerUserId and ord.tandemPartnerUserId ~= player.UserId then
				partnerPlayer = Players:GetPlayerByUserId(ord.tandemPartnerUserId)
			elseif #ord.contributors >= 2 then
				for _, uid in ord.contributors do
					if uid ~= player.UserId then
						partnerPlayer = Players:GetPlayerByUserId(uid)
						if partnerPlayer then
							break
						end
					end
				end
			end

			local myPay = fullPayout
			if partnerPlayer then
				local splitRatio = if ord.isTandem then 0.55 else Constants.FFA_BROTHERHOOD_SPLIT_RATIO -- 85% each!
				myPay = if currentMode == "TurfScrambleFFA" then math.round(fullPayout * splitRatio) else fullPayout
				local partnerPay = math.round(fullPayout * splitRatio)
				creditCashToHuman(partnerPlayer, partnerPay)

				local pSt = playerStates[partnerPlayer.UserId]
				if pSt then
					table.insert(pSt.receipts, {
						titleZh = `義氣接力：{ord.titleZh}`,
						titleEn = `Relay Split: {ord.titleEn}`,
						tier = ord.tier,
						cashDelta = partnerPay,
						status = "RELAY_SPLIT",
					})
				end
				orderFeedbackRemote:FireClient(partnerPlayer, {
					kind = "RELAY_SPLIT_BONUS",
					cashDelta = partnerPay,
					titleZh = `義氣分紅：{ord.titleZh}`,
					titleEn = `BROTHERHOOD SPLIT: {ord.titleEn}`,
					multiplier = combinedMult,
					tier = ord.tier,
				})
			end

			creditCashToHuman(player, myPay)

			table.insert(st.receipts, {
				titleZh = ord.titleZh,
				titleEn = ord.titleEn,
				tier = ord.tier,
				cashDelta = myPay,
				status = "DONE",
			})

			orderFeedbackRemote:FireClient(player, {
				kind = "DELIVERED",
				cashDelta = myPay,
				titleZh = ord.titleZh,
				titleEn = ord.titleEn,
				multiplier = combinedMult,
				tier = ord.tier,
			})
		else
			table.insert(remainingList, ord)
		end
	end

	if deliveredAny then
		st.active = remainingList
		CollisionGroupService.updateVisualCarryStack(player.Character, st.active)
		sendActiveOrders(player)
	end
end

local function handleShowdownTap(player: Player)
	local pKey = `P_{player.UserId}`
	local now = os.clock()
	for _, sd in activeShowdowns do
		local c: ContenderRef? = if sd.a.key == pKey
			then sd.a
			elseif sd.b.key == pKey then sd.b
			else nil
		if c and now <= sd.settleAt and c.taps < sd.maxTapsCap then
			if now - c.tapWindowStart >= 1.0 then
				c.tapWindowStart = now
				c.tapsInWindow = 0
			end
			-- Task P6.1: Jitter-tolerant 0.050s spacing (absorbs 2% packet-loss burst coalescing at 250ms RTT)
			-- while strictly enforcing <= 10 taps/s AND hard total showdown cap `sd.maxTapsCap` (17)!
			if c.tapsInWindow < Constants.SHOWDOWN_MAX_TAPS_PER_SEC and (now - c.lastTapClock) >= 0.050 then
				c.tapsInWindow += 1
				c.lastTapClock = now
				c.taps += 1
			end
			break
		end
	end
end

local function handleUseStairPortal(player: Player, stairIdRaw: unknown)
	local stairId = RemoteSanitizer.toBoundedString(stairIdRaw, 48)
	if not stairId or player:GetAttribute("IsSpectator") == true then
		return
	end
	local st = playerStates[player.UserId]
	if not st then
		return
	end
	local now = os.clock()
	if now - st.lastPortalClock < 0.85 then
		return
	end

	local char = player.Character
	local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
	if not root then
		return
	end

	for _, stair in (NavMarkersConfig.stairs :: { any }) do
		if stair.stairId == stairId then
			local groundPos = Vector3.new(stair.xSt, 3.2, stair.zSt)
			local roofPos = Vector3.new(stair.xSt, stair.roofYSt + 3.4, stair.zSt)
			if (root.Position - groundPos).Magnitude <= 15.0 then
				st.lastPortalClock = now
				root.CFrame = CFrame.new(roofPos)
				player:SetAttribute("ShiftRoofActions", (tonumber(player:GetAttribute("ShiftRoofActions")) or 0) + 1)
				orderFeedbackRemote:FireClient(player, {
					kind = "PORTAL_ROOF",
					cashDelta = 0,
					titleZh = "上天台捷徑",
					titleEn = "ROOFTOP SHORTCUT",
					multiplier = LiveOpsTuningConfig.getStreakMultiplier(st.streakIndex),
				})
			elseif (root.Position - roofPos).Magnitude <= 18.0 then
				st.lastPortalClock = now
				root.CFrame = CFrame.new(groundPos)
				orderFeedbackRemote:FireClient(player, {
					kind = "PORTAL_GROUND",
					cashDelta = 0,
					titleZh = "落街巷",
					titleEn = "STREET LEVEL",
					multiplier = LiveOpsTuningConfig.getStreakMultiplier(st.streakIndex),
				})
			end
			break
		end
	end
end

function OrderManager.init(remotesFolder: Folder)
	beaconsFolder = Instance.new("Folder")
	beaconsFolder.Name = "ActiveOrderBeacons"
	beaconsFolder.Parent = workspace

	local shelterSet: { [string]: boolean } = {
		CollisionShell = true,
		RooftopSkybridges = true,
		HeroLandmarks = true,
	}
	local filterList: { Instance } = {}
	local function addShelterFolder(inst: Instance)
		if shelterSet[inst.Name] and not table.find(filterList, inst) then
			table.insert(filterList, inst)
			shelterRayParams.FilterDescendantsInstances = filterList
		end
	end
	for name in shelterSet do
		local f = workspace:FindFirstChild(name)
		if f then
			addShelterFolder(f)
		end
	end
	workspace.ChildAdded:Connect(addShelterFolder)

	local function makeRemote(name: string): RemoteEvent
		local r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = remotesFolder
		return r
	end

	syncWorldSlipsRemote = makeRemote("SyncWorldSlips")
	syncActiveOrdersRemote = makeRemote("SyncActiveOrders")
	orderFeedbackRemote = makeRemote("OrderFeedback")
	claimOrderRemote = makeRemote("ClaimOrder")
	deliverOrderRemote = makeRemote("DeliverOrder")
	useStairPortalRemote = makeRemote("UseStairPortal")
	callDibsRemote = makeRemote("CallDibs")
	showdownTapRemote = makeRemote("ShowdownTap")
	showdownStateRemote = makeRemote("ShowdownState")

	claimOrderRemote.OnServerEvent:Connect(function(player: Player, orderIdRaw: unknown)
		local orderId = RemoteSanitizer.toBoundedString(orderIdRaw, 48)
		if not orderId then
			return
		end
		local st = playerStates[player.UserId]
		local char = player.Character
		local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
		if st and root then
			OrderManager.attemptClaimByRunner(
				`P_{player.UserId}`,
				player.DisplayName,
				root.Position,
				orderId,
				getUsedSlots(st.active),
				player,
				false
			)
		end
	end)

	callDibsRemote.OnServerEvent:Connect(function(player: Player)
		local char = player.Character
		local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
		if root then
			OrderManager.callDibsByRunner(`P_{player.UserId}`, player.DisplayName, root.Position, player, false)
		end
	end)

	showdownTapRemote.OnServerEvent:Connect(handleShowdownTap)
	deliverOrderRemote.OnServerEvent:Connect(handleDeliverOrder)
	useStairPortalRemote.OnServerEvent:Connect(handleUseStairPortal)

	local function registerPlayer(player: Player)
		playerStates[player.UserId] = {
			active = {},
			receipts = {},
			streakIndex = 1,
			peakStreakMult = 1.0,
			deliveriesCompleted = 0,
			lifetimeDeliveries = 0,
			lastActionClock = 0,
			lastPortalClock = 0,
			speedBoostUntil = 0,
			speedBoostMult = 1.0,
			isSprinting = false,
			tandemDragSlow = false,
		}

		local ls = Instance.new("Folder")
		ls.Name = "leaderstats"
		ls.Parent = player

		local cashVal = Instance.new("IntValue")
		cashVal.Name = "HK$"
		cashVal.Value = 0
		cashVal.Parent = ls

		player.CharacterAdded:Connect(function(char: Model)
			task.defer(function()
				local st = playerStates[player.UserId]
				if st then
					CollisionGroupService.updateVisualCarryStack(char, st.active)
					applyEffectiveWalkSpeed(player)
				end
			end)
		end)

		replenishWorldSlips()
		task.defer(function()
			syncWorldSlipsRemote:FireClient(player, serializeWorldSlips())
			sendActiveOrders(player)
		end)
	end

	Players.PlayerAdded:Connect(registerPlayer)
	for _, p in Players:GetPlayers() do
		task.spawn(registerPlayer, p)
	end

	Players.PlayerRemoving:Connect(function(player: Player)
		local uid = player.UserId
		local pKey = `P_{uid}`

		-- 1. Clear any Call-Dibs lock held by the disconnecting player
		local dibsCleared = false
		for orderId, dibs in slipDibsInternal do
			if dibs.ownerKey == pKey then
				slipDibsInternal[orderId] = nil
				local slip = worldSlips[orderId]
				if slip then
					slip.dibsOwnerName = nil
					slip.dibsExpiresAt = nil
					createOrRefreshBeacon(slip)
					dibsCleared = true
				end
			end
		end

		-- 2. Immediately resolve any active 1.6s Counter Showdown in favor of the remaining contender
		for sid, sd in activeShowdowns do
			if sd.a.key == pKey or sd.b.key == pKey then
				local winner = if sd.a.key == pKey then sd.b else sd.a
				if sd.a.key == pKey then
					sd.a.player = nil
				else
					sd.b.player = nil
				end
				sendShowdownSnapshot(sd, winner.displayName)
				activeShowdowns[sid] = nil
				if winner.player then
					awardSlipToHuman(winner.player, sd.slip, true)
					winner.player:SetAttribute(
						"ShiftShowdownWins",
						(tonumber(winner.player:GetAttribute("ShiftShowdownWins")) or 0) + 1
					)
				elseif winner.isAI and aiWonSlipCallbacks[winner.key] then
					aiWonSlipCallbacks[winner.key](slipToActiveOrder(sd.slip))
				end
				dibsCleared = true
			end
		end

		-- 3. Section 7.4 Mid-Carry Disconnect Drop: drop ★ VIP / team parcels onto street & replenish district pool
		local st = playerStates[uid]
		if matchActive and st and #st.active > 0 and disconnectDropHook then
			local char = player.Character
			local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
			local dropPos = if root
				then root.Position
				else NavGraphPathfinder.getNodePosition(1) + Vector3.new(0, 1.5, 0)
			local teamName = if player.Team then player.Team.Name else nil
			local carriedSnapshot = table.clone(st.active)
			table.clear(st.active)
			disconnectDropHook(player, carriedSnapshot, dropPos, teamName)
			dibsCleared = true
		end

		playerStates[uid] = nil
		if matchActive then
			replenishWorldSlips()
			if dibsCleared then
				broadcastWorldSlips()
			end
		end
	end)

	-- 10 Hz Simulation Loop: Showdown Resolution, AI Taps, Speed-Boost Expiry & Order Rain-Bleed Decay
	task.spawn(function()
		local DT = 0.1
		local syncTick = 0
		while true do
			task.wait(DT)
			syncTick += 1
			local now = os.clock()

			-- 1. Advance & Resolve Active 1.6s Counter Showdowns (+0.25s High-Ping RTT Settlement Buffer)
			for sid, sd in activeShowdowns do
				if now < sd.endsAt then
					if sd.a.isAI and sd.a.taps < sd.maxTapsCap and rng:NextNumber() < (sd.a.aiTapRate * DT) then
						sd.a.taps += 1
					end
					if sd.b.isAI and sd.b.taps < sd.maxTapsCap and rng:NextNumber() < (sd.b.aiTapRate * DT) then
						sd.b.taps += 1
					end
				end

				if now >= sd.settleAt then
					local aWins = if sd.a.taps ~= sd.b.taps then (sd.a.taps > sd.b.taps) else (rng:NextNumber() < 0.5)
					local winner = if aWins then sd.a else sd.b
					local loser = if aWins then sd.b else sd.a

					sendShowdownSnapshot(sd, winner.displayName)
					activeShowdowns[sid] = nil

					-- Award contested parcel to Winner
					if winner.player then
						awardSlipToHuman(winner.player, sd.slip, true)
						winner.player:SetAttribute(
							"ShiftShowdownWins",
							(tonumber(winner.player:GetAttribute("ShiftShowdownWins")) or 0) + 1
						)
						ProfileAndShopService.awardMilestoneBadge(winner.player, "CounterShowdownVictor")
						ProfileAndShopService.logFunnelEvent(winner.player, "RushDistrict_ShowdownRate", 1)
					elseif winner.isAI and aiWonSlipCallbacks[winner.key] then
						aiWonSlipCallbacks[winner.key](slipToActiveOrder(sd.slip))
					end

					-- Consolation Rebound Sprint (+20% for 2.5s) + $10 Hustle Tip for Runner-Up
					if loser.player then
						grantTemporarySpeedBoost(loser.player, 1.20, 2.5)
						creditCashToHuman(loser.player, 10)
						orderFeedbackRemote:FireClient(loser.player, {
							kind = "SHOWDOWN_CONSOLATION",
							cashDelta = 10,
							titleZh = "搶輸回氣加速 +$10",
							titleEn = "REBOUND SPRINT +$10",
							multiplier = 1.2,
							tier = sd.slip.tier,
						})
					end
					replenishWorldSlips()
				else
					sendShowdownSnapshot(sd, nil)
				end
			end

			-- 2. Active Parcel Decay & Speed Boost Refresh
			if matchActive then
				for _, player in Players:GetPlayers() do
					local st = playerStates[player.UserId]
					if st then
						if st.speedBoostMult > 1.0 and now >= st.speedBoostUntil then
							st.speedBoostMult = 1.0
							applyEffectiveWalkSpeed(player)
						end

						if #st.active > 0 then
							local exposedRain = isPlayerExposedToRain(player)
							local changed = false
							local kept: { Types.ActiveOrderDTO } = {}

							for _, ord in st.active do
								local bleed = if (ord.rainSensitive and exposedRain) then 1.30 else 1.0
								if ord.isRainBleeding ~= (bleed > 1.0) then
									ord.isRainBleeding = bleed > 1.0
									changed = true
								end
								ord.remainingSecs -= DT * bleed

								if ord.remainingSecs <= 0 then
									changed = true
									st.streakIndex = 1
									local curCash = tonumber(player:GetAttribute("PurseCash")) or 0
									local newCash = math.max(0, curCash - ord.itemCost)
									local actualLoss = curCash - newCash

									player:SetAttribute("PurseCash", newCash)
									player:SetAttribute("StreakMultiplier", 1.0)
									local ls = player:FindFirstChild("leaderstats")
									local cashStat = if ls then ls:FindFirstChild("HK$") :: IntValue? else nil
									if cashStat then
										cashStat.Value = newCash
									end

									table.insert(st.receipts, {
										titleZh = ord.titleZh,
										titleEn = ord.titleEn,
										tier = ord.tier,
										cashDelta = -actualLoss,
										status = "EXPIRED",
									})

									orderFeedbackRemote:FireClient(player, {
										kind = "EXPIRED",
										cashDelta = -actualLoss,
										titleZh = ord.titleZh,
										titleEn = ord.titleEn,
										multiplier = 1.0,
										tier = ord.tier,
									})
								else
									table.insert(kept, ord)
								end
							end

							if #kept ~= #st.active then
								st.active = kept
								CollisionGroupService.updateVisualCarryStack(player.Character, st.active)
								sendActiveOrders(player)
							elseif changed or (syncTick % 5 == 0) then
								sendActiveOrders(player)
							end
						end
					end
				end

				-- Clean expired Dibs badges periodically
				if syncTick % 10 == 0 then
					local nowSrv = workspace:GetServerTimeNow()
					local dibsExpiredAny = false
					for oid, dibs in slipDibsInternal do
						if nowSrv >= dibs.expiresAt then
							slipDibsInternal[oid] = nil
							local sl = worldSlips[oid]
							if sl then
								sl.dibsOwnerName = nil
								sl.dibsExpiresAt = nil
								createOrRefreshBeacon(sl)
								dibsExpiredAny = true
							end
						end
					end
					if dibsExpiredAny then
						broadcastWorldSlips()
					end
				end

				if syncTick % 30 == 0 then
					replenishWorldSlips()
				end
			end
		end
	end)
end

return table.freeze(OrderManager)
