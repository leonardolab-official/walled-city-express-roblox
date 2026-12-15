--!strict
-- Phase 1B Server-Authoritative OrderManager & Stairwell Portal Service (10 Hz Tick)
-- Walled City Express (城寨快遞)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))
local NavGraphPathfinder = require(Shared:WaitForChild("NavGraphPathfinder"))

local ConfigFolder = Shared:WaitForChild("Config")
local DeliveryConfig = require(ConfigFolder:WaitForChild("DeliveryConfig"))
local NavMarkersConfig = require(ConfigFolder:WaitForChild("NavMarkersConfig"))

local CollisionGroupService = require(script.Parent:WaitForChild("CollisionGroupService"))

local OrderManager = {}

type PlayerOrderState = {
	active: { Types.ActiveOrderDTO },
	streakIndex: number,
	deliveriesCompleted: number,
	lastActionClock: number,
	lastPortalClock: number,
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
local worldBeacons: { [string]: BasePart } = {}
local playerStates: { [number]: PlayerOrderState } = {}
local nextOrderSeq = 0
local rng = Random.new()

local beaconsFolder: Folder
local syncWorldSlipsRemote: RemoteEvent
local syncActiveOrdersRemote: RemoteEvent
local orderFeedbackRemote: RemoteEvent
local claimOrderRemote: RemoteEvent
local deliverOrderRemote: RemoteEvent
local useStairPortalRemote: RemoteEvent

local shelterRayParams = RaycastParams.new()
shelterRayParams.FilterType = Enum.RaycastFilterType.Include

local function getTargetSlipCap(): number
	local runnerCount = math.max(1, #Players:GetPlayers())
	return math.clamp(math.ceil(runnerCount * 1.25) + 1, 5, 11)
end

local function getUsedSlots(active: { Types.ActiveOrderDTO }): number
	local total = 0
	for _, ord in active do
		total += ord.slotsRequired
	end
	return total
end

local function serializeWorldSlips(): { Types.WorldSlipDTO }
	local list: { Types.WorldSlipDTO } = {}
	for _, slip in worldSlips do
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

local function createWorldSlipBeacon(slip: Types.WorldSlipDTO)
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
	part.Transparency = 0.25
	part.Parent = beaconsFolder

	local bbg = Instance.new("BillboardGui")
	bbg.Name = "HKSlipSign"
	bbg.Size = UDim2.fromOffset(148, 46)
	bbg.StudsOffset = Vector3.new(0, 2.8, 0)
	bbg.AlwaysOnTop = false
	bbg.MaxDistance = 135
	bbg.Parent = part

	local plate = Instance.new("Frame")
	plate.Size = UDim2.fromScale(1, 1)
	plate.BackgroundColor3 = Constants.UI.IronHousing
	plate.BackgroundTransparency = 0.06
	plate.BorderSizePixel = 0
	plate.Parent = bbg

	local stroke = Instance.new("UIStroke")
	stroke.Color = TIER_COLORS[slip.tier]
	stroke.Thickness = 2
	stroke.Parent = plate

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -10, 0, 22)
	title.Position = UDim2.fromOffset(5, 3)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBold
	title.TextSize = 13
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextColor3 = Constants.UI.WarmCreamInk
	title.Text = `{TIER_GLYPHS[slip.tier]} {slip.titleZh}`
	title.Parent = plate

	local sub = Instance.new("TextLabel")
	sub.Size = UDim2.new(1, -10, 0, 18)
	sub.Position = UDim2.fromOffset(5, 24)
	sub.BackgroundTransparency = 1
	sub.Font = Enum.Font.RobotoMono
	sub.TextSize = 12
	sub.TextXAlignment = Enum.TextXAlignment.Left
	sub.TextColor3 = TIER_COLORS[slip.tier]
	local slotDots = string.rep("■", slip.slotsRequired)
	sub.Text = `${slip.baseFare} · {slotDots} · {slip.windowSecs}s`
	sub.Parent = plate

	worldBeacons[slip.orderId] = part
end

local function removeWorldSlip(orderId: string)
	worldSlips[orderId] = nil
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
	local shops = NavMarkersConfig.shops :: { any }
	local roofs = NavMarkersConfig.roofDropoffs :: { any }
	if #shops < 2 then
		return
	end

	-- Pick a shop without an existing active pickup slip
	local busyShops: { [string]: boolean } = {}
	for _, s in worldSlips do
		busyShops[s.pickupShopId] = true
	end

	local pickupShop: any = nil
	for _ = 1, 16 do
		local cand = shops[rng:NextInteger(1, #shops)]
		if not busyShops[cand.shopId] then
			pickupShop = cand
			break
		end
	end
	if not pickupShop then
		return
	end

	local shiftLeft = tonumber(ReplicatedStorage:GetAttribute("ShiftRemainingSecs")) or 270
	local roll = rng:NextNumber()
	local tier: Types.OrderTier
	if shiftLeft <= 60 and roll < 0.24 then
		tier = "vip"
	elseif roll < 0.08 then
		tier = "vip"
	elseif roll < 0.28 and #roofs > 0 then
		tier = "red"
	elseif roll < 0.60 then
		tier = "yellow"
	else
		tier = "green"
	end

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
		-- Select ground shop matching tier distance band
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
	else
		baseFare = rng:NextInteger(75, 95)
		bonusSecs = 34
	end

	local routeBonus = 0
	if pickupShop.sector ~= dropoffSector then
		routeBonus += 6
	end
	if dropoffIsRoof then
		routeBonus += 8
	end

	local windowSecs = math.clamp(math.floor((pathDist / 21.0) * 1.35 + bonusSecs), 24, 110)

	nextOrderSeq += 1
	local orderId = string.format("ORD_%04d", nextOrderSeq)

	local slip: Types.WorldSlipDTO = {
		orderId = orderId,
		itemKey = itemKey,
		titleZh = if tier == "vip" then `★御宴{itemMeta.zh}` else tostring(itemMeta.zh),
		titleEn = if tier == "vip" then `VIP {itemMeta.en}` else tostring(itemMeta.en),
		tier = tier,
		slotsRequired = math.clamp(tonumber(itemMeta.slots) or 1, 1, 2),
		pickupShopId = pickupShop.shopId,
		pickupSector = pickupShop.sector,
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
	}

	worldSlips[orderId] = slip
	createWorldSlipBeacon(slip)
end

local function replenishWorldSlips()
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

local function isPlayerExposedToRain(player: Player): boolean
	if ReplicatedStorage:GetAttribute("IsRaining") ~= true then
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

local function handleClaimOrder(player: Player, orderIdRaw: unknown)
	if typeof(orderIdRaw) ~= "string" then
		return
	end
	local st = playerStates[player.UserId]
	if not st then
		return
	end
	local now = os.clock()
	if now - st.lastActionClock < 0.12 then
		return
	end
	st.lastActionClock = now

	local slip = worldSlips[orderIdRaw]
	if not slip then
		return
	end

	local char = player.Character
	local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
	if not root or (root.Position - slip.pickupPos).Magnitude > 16.0 then
		return
	end

	local usedSlots = getUsedSlots(st.active)
	if usedSlots + slip.slotsRequired > Constants.MAX_PARCEL_SLOTS then
		orderFeedbackRemote:FireClient(player, {
			kind = "SLOTS_FULL",
			cashDelta = 0,
			titleZh = "貨袋已滿 (3/3)",
			titleEn = "SLOTS FULL (3/3)",
			multiplier = STREAK_STEPS[st.streakIndex],
			tier = slip.tier,
		})
		return
	end

	-- Surge +25% base fare if slip waited > 20s unclaimed
	local age = workspace:GetServerTimeNow() - slip.spawnedAt
	local finalBase = if age >= 20.0 then math.round(slip.baseFare * 1.25) else slip.baseFare

	removeWorldSlip(slip.orderId)

	local activeOrder: Types.ActiveOrderDTO = {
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
	}

	table.insert(st.active, activeOrder)
	CollisionGroupService.updateVisualCarryStack(player.Character, st.active)
	sendActiveOrders(player)
	orderFeedbackRemote:FireClient(player, {
		kind = "CLAIMED",
		cashDelta = 0,
		titleZh = activeOrder.titleZh,
		titleEn = activeOrder.titleEn,
		multiplier = STREAK_STEPS[st.streakIndex],
		tier = activeOrder.tier,
	})

	replenishWorldSlips()
	broadcastWorldSlips()
end

local function handleDeliverOrder(player: Player)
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
			local streakMult = STREAK_STEPS[st.streakIndex] or 1.0
			local combinedMult = math.min(batchMult * streakMult * phaseMult, Constants.MAX_PAYOUT_MULTIPLIER)
			local speedTip = math.floor(math.max(0, ord.remainingSecs) * 0.75)
			local payout = math.round((ord.baseFare + ord.routeBonus + speedTip) * combinedMult)

			-- First-ever rookie delivery bonus (+$50)
			st.deliveriesCompleted += 1
			if st.deliveriesCompleted == 1 then
				payout += 50
			end

			local curCash = tonumber(player:GetAttribute("PurseCash")) or 0
			local newCash = curCash + payout
			st.streakIndex = math.min(#STREAK_STEPS, st.streakIndex + 1)
			local nextStreak = STREAK_STEPS[st.streakIndex]

			player:SetAttribute("PurseCash", newCash)
			player:SetAttribute("StreakMultiplier", nextStreak)
			player:SetAttribute("DeliveriesDone", st.deliveriesCompleted)

			local leaderstats = player:FindFirstChild("leaderstats")
			local cashStat = if leaderstats then leaderstats:FindFirstChild("HK$") :: IntValue? else nil
			if cashStat then
				cashStat.Value = newCash
			end

			orderFeedbackRemote:FireClient(player, {
				kind = "DELIVERED",
				cashDelta = payout,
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

local function handleUseStairPortal(player: Player, stairIdRaw: unknown)
	if typeof(stairIdRaw) ~= "string" then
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
		if stair.stairId == stairIdRaw then
			local groundPos = Vector3.new(stair.xSt, 3.2, stair.zSt)
			local roofPos = Vector3.new(stair.xSt, stair.roofYSt + 3.4, stair.zSt)
			local distGround = (root.Position - groundPos).Magnitude
			local distRoof = (root.Position - roofPos).Magnitude

			if distGround <= 15.0 then
				st.lastPortalClock = now
				root.CFrame = CFrame.new(roofPos)
				orderFeedbackRemote:FireClient(player, {
					kind = "PORTAL_ROOF",
					cashDelta = 0,
					titleZh = "上天台捷徑",
					titleEn = "ROOFTOP SHORTCUT",
					multiplier = STREAK_STEPS[st.streakIndex],
				})
			elseif distRoof <= 18.0 then
				st.lastPortalClock = now
				root.CFrame = CFrame.new(groundPos)
				orderFeedbackRemote:FireClient(player, {
					kind = "PORTAL_GROUND",
					cashDelta = 0,
					titleZh = "落街巷",
					titleEn = "STREET LEVEL",
					multiplier = STREAK_STEPS[st.streakIndex],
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

	local filterList: { Instance } = {}
	for _, name in { "CollisionShell", "RooftopSkybridges", "HeroLandmarks" } do
		local f = workspace:FindFirstChild(name)
		if f then
			table.insert(filterList, f)
		end
	end
	shelterRayParams.FilterDescendantsInstances = filterList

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

	claimOrderRemote.OnServerEvent:Connect(handleClaimOrder)
	deliverOrderRemote.OnServerEvent:Connect(handleDeliverOrder)
	useStairPortalRemote.OnServerEvent:Connect(handleUseStairPortal)

	local function registerPlayer(player: Player)
		playerStates[player.UserId] = {
			active = {},
			streakIndex = 1,
			deliveriesCompleted = 0,
			lastActionClock = 0,
			lastPortalClock = 0,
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
		playerStates[player.UserId] = nil
	end)

	replenishWorldSlips()

	-- 10 Hz Server Order Decay & Monsoon Rain-Bleed Simulation Loop
	task.spawn(function()
		local DT = 0.1
		local syncTick = 0
		while true do
			task.wait(DT)
			syncTick += 1

			for _, player in Players:GetPlayers() do
				local st = playerStates[player.UserId]
				if st and #st.active > 0 then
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
						-- Push 2 Hz lightweight remaining-time sync for HUD filament bars
						sendActiveOrders(player)
					end
				end
			end

			if syncTick % 30 == 0 then
				replenishWorldSlips()
			end
		end
	end)
end

return table.freeze(OrderManager)
