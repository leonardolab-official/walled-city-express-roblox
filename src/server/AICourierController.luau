--!strict
-- Task P2.3 — 1-Player Cold-Start AI Courier Rival Fallback (`Config.EnableAICourierFallback = true`)
-- Spawns up to 3 A*-driven 1987 Kowloon NPC Rivals ("Fast-Feet" Little Kwok, "Iron-Palm" Auntie May,
-- "Water-Room" Ah Piu) in 1-player lobbies and hot-swaps them out cleanly as real players join.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))
local NavGraphPathfinder = require(Shared:WaitForChild("NavGraphPathfinder"))
local NavMarkersConfig = require(Shared:WaitForChild("Config"):WaitForChild("NavMarkersConfig"))

local OrderManager = require(script.Parent:WaitForChild("OrderManager"))

local AICourierController = {}

type BotArchetype = {
	botId: string,
	key: string,
	displayName: string,
	jacketColor: Color3,
	speedStuds: number,
	maxCarrySlots: number,
	prefersRoof: boolean,
}

type BotInstance = {
	spec: BotArchetype,
	model: Model,
	rootPart: Part,
	carryVisual: Part,
	position: Vector3,
	facing: Vector3,
	waypoints: { Vector3 },
	wpIndex: number,
	targetSlipId: string?,
	activeOrders: { Types.ActiveOrderDTO },
	cash: number,
	deliveries: number,
	streakMult: number,
	calledDibsForId: string?,
	repathCooldown: number,
}

local ARCHETYPES: { BotArchetype } = {
	{
		botId = "kwok",
		key = "AI_kwok",
		displayName = "細郭 Kwok [AI]",
		jacketColor = Color3.fromHex("#3a6282"),
		speedStuds = 22.0,
		maxCarrySlots = 2,
		prefersRoof = false,
	},
	{
		botId = "may",
		key = "AI_may",
		displayName = "梅姐 May [AI]",
		jacketColor = Color3.fromHex("#b87a44"),
		speedStuds = 20.4,
		maxCarrySlots = 3,
		prefersRoof = false,
	},
	{
		botId = "piu",
		key = "AI_piu",
		displayName = "阿標 Piu [AI]",
		jacketColor = Color3.fromHex("#2f7a6e"),
		speedStuds = 21.4,
		maxCarrySlots = 2,
		prefersRoof = true,
	},
}

local botsFolder: Folder
local activeBots: { [string]: BotInstance } = {}
local isShiftActive = false
local currentMode: Types.MatchMode = "TurfScrambleFFA"
local onAICashEarned: ((botId: string, amount: number) -> ())? = nil

local function buildBotModel(spec: BotArchetype, spawnPos: Vector3): (Model, Part, Part)
	local model = Instance.new("Model")
	model.Name = `AICourier_{spec.botId}`

	local torso = Instance.new("Part")
	torso.Name = "HumanoidRootPart"
	torso.Size = Vector3.new(2.0, 2.6, 1.1)
	torso.Position = spawnPos + Vector3.new(0, 2.8, 0)
	torso.Anchored = true
	torso.CanCollide = false
	torso.CanQuery = false
	torso.Color = spec.jacketColor
	torso.Material = Enum.Material.SmoothPlastic
	torso.Parent = model
	model.PrimaryPart = torso

	local head = Instance.new("Part")
	head.Name = "Head"
	head.Size = Vector3.new(1.3, 1.3, 1.3)
	head.Position = torso.Position + Vector3.new(0, 2.0, 0)
	head.Anchored = true
	head.CanCollide = false
	head.CanQuery = false
	head.Color = Color3.fromHex("#e5b892")
	head.Material = Enum.Material.SmoothPlastic
	head.Parent = model

	local legs = Instance.new("Part")
	legs.Name = "Legs"
	legs.Size = Vector3.new(1.9, 2.1, 1.0)
	legs.Position = torso.Position - Vector3.new(0, 2.2, 0)
	legs.Anchored = true
	legs.CanCollide = false
	legs.CanQuery = false
	legs.Color = Color3.fromHex("#2b323b")
	legs.Material = Enum.Material.SmoothPlastic
	legs.Parent = model

	local carryBox = Instance.new("Part")
	carryBox.Name = "CarriedParcel"
	carryBox.Size = Vector3.new(1.5, 1.3, 1.2)
	carryBox.Anchored = true
	carryBox.CanCollide = false
	carryBox.CanQuery = false
	carryBox.Color = Color3.fromHex("#8a6848")
	carryBox.Material = Enum.Material.Wood
	carryBox.Transparency = 1.0
	carryBox.Parent = model

	-- HK Neon Rival Nameplate
	local bbg = Instance.new("BillboardGui")
	bbg.Size = UDim2.fromOffset(124, 26)
	bbg.StudsOffset = Vector3.new(0, 3.6, 0)
	bbg.MaxDistance = 120
	bbg.Parent = torso

	local plate = Instance.new("Frame")
	plate.Size = UDim2.fromScale(1, 1)
	plate.BackgroundColor3 = Constants.UI.IronHousing
	plate.BackgroundTransparency = 0.1
	plate.BorderSizePixel = 0
	plate.Parent = bbg

	local st = Instance.new("UIStroke")
	st.Color = Constants.UI.AmberTube
	st.Thickness = 1.5
	st.Parent = plate

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 11
	lbl.TextColor3 = Constants.UI.AmberTube
	lbl.Text = spec.displayName
	lbl.Parent = plate

	model.Parent = botsFolder
	return model, torso, carryBox
end

local function updateBotModelPose(bot: BotInstance)
	local basePos = bot.position + Vector3.new(0, 2.8, 0)
	local cf = CFrame.lookAt(basePos, basePos + bot.facing)
	bot.rootPart.CFrame = cf

	local head = bot.model:FindFirstChild("Head") :: BasePart?
	if head then
		head.CFrame = cf * CFrame.new(0, 2.0, 0)
	end
	local legs = bot.model:FindFirstChild("Legs") :: BasePart?
	if legs then
		legs.CFrame = cf * CFrame.new(0, -2.2, 0)
	end

	bot.carryVisual.Transparency = if #bot.activeOrders > 0 then 0.0 else 1.0
	bot.carryVisual.CFrame = cf * CFrame.new(0, 0.3, 1.15)
end

local function getDesiredBotCount(): number
	if not Constants.ENABLE_AI_COURIER_FALLBACK or not isShiftActive then
		return 0
	end
	local humanCount = #Players:GetPlayers()
	if humanCount <= 1 then
		return Constants.MAX_AI_COURIER_RIVALS -- 3 AI Rivals when playing solo!
	end
	return 0 -- Hot-swap all AI rivals out once 2+ real players are in the server
end

local function syncBotPopulation()
	local desired = getDesiredBotCount()
	local shops = NavMarkersConfig.shops :: { any }

	for idx, spec in ARCHETYPES do
		local shouldExist = (idx <= desired)
		local existing = activeBots[spec.botId]

		if shouldExist and not existing then
			local spawnShop = shops[((idx * 11) % math.max(1, #shops)) + 1]
			local startPos = if spawnShop
				then Vector3.new(spawnShop.xSt, 0, spawnShop.zSt)
				else Vector3.new(355, 0, 302)
			local mdl, root, carry = buildBotModel(spec, startPos)
			local bot: BotInstance = {
				spec = spec,
				model = mdl,
				rootPart = root,
				carryVisual = carry,
				position = startPos,
				facing = Vector3.zAxis,
				waypoints = {},
				wpIndex = 1,
				targetSlipId = nil,
				activeOrders = {},
				cash = 0,
				deliveries = 0,
				streakMult = 1.0,
				calledDibsForId = nil,
				repathCooldown = 0,
			}
			activeBots[spec.botId] = bot
			updateBotModelPose(bot)

			OrderManager.registerAIShowdownCallback(spec.key, function(wonOrd: Types.ActiveOrderDTO)
				local liveBot = activeBots[spec.botId]
				if liveBot then
					table.insert(liveBot.activeOrders, wonOrd)
					liveBot.targetSlipId = nil
					liveBot.waypoints = {}
				end
			end)
		elseif not shouldExist and existing then
			existing.model:Destroy()
			activeBots[spec.botId] = nil
		end
	end
end

local function usedSlotsForBot(bot: BotInstance): number
	local s = 0
	for _, o in bot.activeOrders do
		s += o.slotsRequired
	end
	return s
end

local function stepBot(bot: BotInstance, dt: number)
	bot.repathCooldown = math.max(0, bot.repathCooldown - dt)

	-- Decay carried parcel timers & complete deliveries on arrival
	if #bot.activeOrders > 0 then
		local kept: { Types.ActiveOrderDTO } = {}
		for _, ord in bot.activeOrders do
			ord.remainingSecs -= dt
			if (bot.position - ord.dropoffPos).Magnitude <= 14.0 then
				local tip = math.floor(math.max(0, ord.remainingSecs) * 0.65)
				local earned = math.round((ord.baseFare + ord.routeBonus + tip) * bot.streakMult)
				bot.cash += earned
				bot.deliveries += 1
				bot.streakMult = math.min(1.5, bot.streakMult + 0.1)
				bot.waypoints = {}
				if onAICashEarned then
					onAICashEarned(bot.spec.botId, earned)
				end
			elseif ord.remainingSecs > 0 then
				table.insert(kept, ord)
			else
				bot.streakMult = 1.0
				bot.cash = math.max(0, bot.cash - ord.itemCost)
			end
		end
		bot.activeOrders = kept
	end

	-- Choose goal: deliver active order if full (or holding any when no nearby slip), else chase an open slip
	local goalPos: Vector3? = nil
	local chasingSlip: Types.WorldSlipDTO? = nil
	local usedSlots = usedSlotsForBot(bot)
	local openSlips = OrderManager.getOpenWorldSlips()

	if usedSlots < bot.spec.maxCarrySlots and #openSlips > 0 then
		-- Score slips by proximity + Rush/Roof preference
		local bestSlip: Types.WorldSlipDTO? = nil
		local bestScore = -math.huge
		for _, sl in openSlips do
			if usedSlots + sl.slotsRequired <= bot.spec.maxCarrySlots then
				if #bot.activeOrders == 0 or (sl.pickupPos - bot.position).Magnitude <= 95.0 then
					local d = (sl.pickupPos - bot.position).Magnitude
					local score = (sl.baseFare * 2.2) - d
					if bot.spec.prefersRoof and sl.tier == "red" then
						score += 65
					end
					if sl.isRushBoosted then
						score += 40
					end
					if sl.orderId == bot.targetSlipId then
						score += 25 -- Hysteresis prevents jitter
					end
					if score > bestScore then
						bestScore = score
						bestSlip = sl
					end
				end
			end
		end
		if bestSlip then
			chasingSlip = bestSlip
			bot.targetSlipId = bestSlip.orderId
			goalPos = bestSlip.pickupPos
		end
	end

	if not goalPos and #bot.activeOrders > 0 then
		goalPos = bot.activeOrders[1].dropoffPos
		bot.targetSlipId = nil
	end

	if not goalPos then
		return
	end

	-- Call Dibs when closing within 22 studs of an open slip, and claim within 12 studs
	if chasingSlip then
		local distToSlip = (chasingSlip.pickupPos - bot.position).Magnitude
		if distToSlip <= 22.0 and bot.calledDibsForId ~= chasingSlip.orderId then
			bot.calledDibsForId = chasingSlip.orderId
			OrderManager.callDibsByRunner(bot.spec.key, bot.spec.displayName, bot.position, nil, true)
		end
		if distToSlip <= 12.5 then
			local claimed = OrderManager.attemptClaimByRunner(
				bot.spec.key,
				bot.spec.displayName,
				bot.position,
				chasingSlip.orderId,
				usedSlots,
				nil,
				true
			)
			if claimed then
				table.insert(bot.activeOrders, claimed)
			end
			bot.waypoints = {}
			bot.repathCooldown = 0
			updateBotModelPose(bot)
			return
		end
	end

	-- Recompute 3D A* path when needed
	if (#bot.waypoints == 0 or bot.wpIndex > #bot.waypoints) and bot.repathCooldown <= 0 then
		local path = NavGraphPathfinder.findPath(bot.position, goalPos, false)
		bot.waypoints = if #path.waypoints > 0 then path.waypoints else { goalPos }
		bot.wpIndex = 1
		bot.repathCooldown = 0.8
	end

	local wp = bot.waypoints[bot.wpIndex]
	if wp then
		-- Handle vertical Stairwell jump cleanly when waypoint climbs/drops > 18 studs
		if math.abs(wp.Y - bot.position.Y) > 18.0 and Vector3.new(wp.X - bot.position.X, 0, wp.Z - bot.position.Z).Magnitude < 16.0 then
			bot.position = wp
			bot.wpIndex += 1
		else
			local delta = wp - bot.position
			local dist = delta.Magnitude
			local stepDist = bot.spec.speedStuds * dt
			if dist <= math.max(2.0, stepDist) then
				bot.position = wp
				bot.wpIndex += 1
			else
				local dir = delta / dist
				bot.position += dir * stepDist
				local flat = Vector3.new(dir.X, 0, dir.Z)
				if flat.Magnitude > 0.05 then
					bot.facing = flat.Unit
				end
			end
		end
	end

	updateBotModelPose(bot)
end

function AICourierController.getActiveCount(): number
	local c = 0
	for _ in activeBots do
		c += 1
	end
	return c
end

function AICourierController.getStandings(): { Types.RivalLeaderboardEntryDTO }
	local out: { Types.RivalLeaderboardEntryDTO } = {}
	for _, bot in activeBots do
		table.insert(out, {
			id = bot.spec.key,
			displayName = bot.spec.displayName,
			isAI = true,
			teamName = if currentMode == "SyndicateRelay4v4" then "JadeGreen" else nil,
			cash = bot.cash,
			deliveries = bot.deliveries,
			streakMult = bot.streakMult,
			onTeaBreak = false,
			worldPos = bot.position,
		})
	end
	return out
end

function AICourierController.handlePlayerCallout(
	player: Player,
	calloutId: Types.CalloutId,
	worldPos: Vector3,
	emitBotReply: (botName: string, botId: string, replyId: Types.CalloutId, pos: Vector3) -> ()
)
	if not isShiftActive then
		return
	end

	if calloutId == "PASS_HERE" then
		-- Little Kwok / squadmate bots within 28 studs pass their top carried parcel to the calling player!
		for _, bot in activeBots do
			if #bot.activeOrders > 0 and (bot.position - worldPos).Magnitude <= 28.0 then
				local topOrd = bot.activeOrders[#bot.activeOrders]
				if OrderManager.getPlayerFreeSlots(player) >= topOrd.slotsRequired then
					table.remove(bot.activeOrders, #bot.activeOrders)
					topOrd.relayPasses = math.min(3, topOrd.relayPasses + 1)
					if OrderManager.giveOrderToPlayer(player, topOrd, "RELAY_CATCH") then
						bot.waypoints = {}
						bot.wpIndex = 1
						updateBotModelPose(bot)
						emitBotReply(bot.spec.displayName, bot.spec.botId, "NICE_CATCH", bot.position)
						break
					end
				end
			end
		end
	elseif calloutId == "HELP_CARRY" then
		-- Water-Room Ah Piu (or nearest AI bot) assists a solo player pushing a Heavy Tandem crate!
		if OrderManager.hasActiveTandemOrder(player) and player:GetAttribute("TandemRole") == "SOLO_PIONEER" then
			local helper = activeBots["piu"]
			if not helper then
				for _, b in activeBots do
					helper = b
					break
				end
			end
			if helper then
				player:SetAttribute("TandemRole", "FRONT_PIONEER")
				OrderManager.setTandemPartner(player, nil, false)
				OrderManager.grantSpeedBoost(player, Constants.TANDEM_SYNC_SPRINT_MULT, 4.0)
				emitBotReply(helper.spec.displayName, helper.spec.botId, "NICE_CATCH", helper.position)
			end
		end
	end
end

function AICourierController.resetForShift(active: boolean, mode: Types.MatchMode)
	isShiftActive = active
	currentMode = mode
	for _, bot in activeBots do
		bot.model:Destroy()
	end
	table.clear(activeBots)
	syncBotPopulation()
end

function AICourierController.init(cashCallback: (botId: string, amount: number) -> ())
	onAICashEarned = cashCallback
	botsFolder = Instance.new("Folder")
	botsFolder.Name = "AICourierRivals"
	botsFolder.Parent = workspace

	Players.PlayerAdded:Connect(function()
		task.defer(syncBotPopulation)
	end)
	Players.PlayerRemoving:Connect(function()
		task.defer(syncBotPopulation)
	end)

	-- 10 Hz AI Navigation & Order-Snatching Loop
	task.spawn(function()
		local DT = 0.1
		while true do
			task.wait(DT)
			if isShiftActive then
				syncBotPopulation()
				for _, bot in activeBots do
					stepBot(bot, DT)
				end
			end
		end
	end)
end

return table.freeze(AICourierController)
