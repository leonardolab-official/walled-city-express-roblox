--!strict
-- Tasks P3.1 & P3.2 — Server-Authoritative GadgetAndPrankService:
--   - 10 Hybrid Supply Crates (22s respawn, free mode-filtered pickup in stride)
--   - 6 Quick-Buy HK Neon Vending Machines (`[1]..[4]` cash purchase + 4v4 `-20%` Underdog Discount)
--   - 19-Group `PhysicsService` Pranks (`Hazard_1..8`: zero self-hit, zero friendly-fire, zero Co-Op griefing)
--   - 1.4s Non-Ragdoll Banana-Skid + 6.0s Cyan `"Grumpy Focus"` Prank Immunity Shield + 0.9s Fumble Pop
--   - 16 Free Environmental Alley Sabotage Props (`20s` cooldown: RollingShutter, WashbasinStack,
--     CoreFuseBox 7s lamp blackout keeping SurfaceGui neon signs lit, CrookedSign 3s nav-arrow offset)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))
local RemoteSanitizer = require(Shared:WaitForChild("RemoteSanitizer"))
local LiveOpsTuningConfig = require(Shared:WaitForChild("LiveOpsTuningConfig"))
local NavMarkersConfig = require(Shared:WaitForChild("Config"):WaitForChild("NavMarkersConfig"))

local CollisionGroupService = require(script.Parent:WaitForChild("CollisionGroupService"))
local OrderManager = require(script.Parent:WaitForChild("OrderManager"))
local RelayAndTandemService = require(script.Parent:WaitForChild("RelayAndTandemService"))
local ProfileAndShopService = require(script.Parent:WaitForChild("ProfileAndShopService"))

local GadgetAndPrankService = {}

type GadgetMeta = {
	id: Types.GadgetId,
	titleZh: string,
	titleEn: string,
	price: number,
	isCoOpSafe: boolean,
}

type CrateRuntime = {
	crateId: string,
	position: Vector3,
	respawnAtServer: number,
	part: BasePart,
}

type ActiveHazard = {
	part: BasePart,
	ownerUserId: number,
	ownerTeam: Team?,
	kind: "SAWHORSE" | "SOAP_PUDDLE" | "SHUTTER",
	expiresAtClock: number,
	hitVictims: { [number]: boolean },
}

local GADGET_META: { [Types.GadgetId]: GadgetMeta } = {
	BambooSawhorse = {
		id = "BambooSawhorse",
		titleZh = "竹馬路障",
		titleEn = "Bamboo Sawhorse",
		price = 30,
		isCoOpSafe = false,
	},
	SoapyMopBucket = {
		id = "SoapyMopBucket",
		titleZh = "番梘水桶",
		titleEn = "Soapy Mop Bucket",
		price = 35,
		isCoOpSafe = false,
	},
	HawkerMegaphone = {
		id = "HawkerMegaphone",
		titleZh = "小販大聲公",
		titleEn = "Hawker Megaphone",
		price = 40,
		isCoOpSafe = false,
	},
	CrowdClearerBell = {
		id = "CrowdClearerBell",
		titleZh = "開路銅鈴",
		titleEn = "Crowd-Clearer Bell",
		price = 25,
		isCoOpSafe = true,
	},
	GripGloves = {
		id = "GripGloves",
		titleZh = "防滑勞工手套",
		titleEn = "Grip Gloves (28s)",
		price = 35,
		isCoOpSafe = true,
	},
	WaxedRainPoncho = {
		id = "WaxedRainPoncho",
		titleZh = "油布雨衣",
		titleEn = "Waxed Rain Poncho",
		price = 45,
		isCoOpSafe = true,
	},
	ThermosHotTea = {
		id = "ThermosHotTea",
		titleZh = "保溫壺熱奶茶",
		titleEn = "Hot Milk-Tea Thermos",
		price = 55,
		isCoOpSafe = true,
	},
}

local PVP_CRATE_POOL: { Types.GadgetId } = {
	"BambooSawhorse",
	"SoapyMopBucket",
	"HawkerMegaphone",
	"CrowdClearerBell",
	"GripGloves",
	"WaxedRainPoncho",
	"ThermosHotTea",
}

local COOP_CRATE_POOL: { Types.GadgetId } = {
	"CrowdClearerBell",
	"GripGloves",
	"WaxedRainPoncho",
	"ThermosHotTea",
}

local PVP_VENDING_SLOTS: { Types.GadgetId } = {
	"SoapyMopBucket",
	"BambooSawhorse",
	"GripGloves",
	"ThermosHotTea",
}

local COOP_VENDING_SLOTS: { Types.GadgetId } = {
	"CrowdClearerBell",
	"GripGloves",
	"WaxedRainPoncho",
	"ThermosHotTea",
}

local CRATE_RESPAWN_SECS = 22.0
local NO_BUILD_EXCLUSION_RADIUS = 5.0

local crates: { CrateRuntime } = {}
local vendingPositions: { Vector3 } = {}
local noBuildCenters: { Vector3 } = {}
local sabotageStates: { [string]: Types.SabotageStateDTO } = {}
local sabotageVisuals: { [string]: BasePart } = {}
local activeHazards: { ActiveHazard } = {}
local rng = Random.new()

local hazardsFolder: Folder
local buyVendingRemote: RemoteEvent
local useGadgetRemote: RemoteEvent
local triggerSabotageRemote: RemoteEvent
local syncSabotageRemote: RemoteEvent
local syncVendingMenuRemote: RemoteEvent
local localBlackoutRemote: RemoteEvent

local function getCurrentMode(): Types.MatchMode
	local m = ReplicatedStorage:GetAttribute("MatchMode")
	if m == "SyndicateRelay4v4" or m == "CoOpKaiTakRush" then
		return m
	end
	return "TurfScrambleFFA"
end

local function isEnemyTarget(attackerUserId: number, attackerTeam: Team?, victim: Player): boolean
	if victim.UserId == attackerUserId then
		return false
	end
	if victim:GetAttribute("IsSpectator") == true then
		return false
	end
	local mode = getCurrentMode()
	if mode == "CoOpKaiTakRush" then
		return false
	end
	if mode == "SyndicateRelay4v4" and attackerTeam ~= nil and victim.Team == attackerTeam then
		return false
	end
	return true
end

local function hasUnderdogVendingDiscount(player: Player): boolean
	if getCurrentMode() ~= "SyndicateRelay4v4" or not player.Team then
		return false
	end
	local myCount = #player.Team:GetPlayers()
	local total = #Players:GetPlayers()
	return myCount < (total - myCount)
end

local function buildVendingMenuForPlayer(player: Player): { Types.VendingItemSpecDTO }
	local mode = getCurrentMode()
	local slotIds = if mode == "CoOpKaiTakRush" then COOP_VENDING_SLOTS else PVP_VENDING_SLOTS
	local discountMult = if hasUnderdogVendingDiscount(player) then 0.80 else 1.0
	local liveOpsPriceMult = LiveOpsTuningConfig.getVendingPriceMult()
	local menu: { Types.VendingItemSpecDTO } = {}

	for idx, gid in slotIds do
		local meta = GADGET_META[gid]
		table.insert(menu, {
			slotNum = idx,
			gadgetId = gid,
			titleZh = meta.titleZh,
			titleEn = meta.titleEn,
			price = math.clamp(math.round(meta.price * liveOpsPriceMult * discountMult), 10, 95),
			isCoOpSafe = meta.isCoOpSafe,
		})
	end
	return menu
end

local function serializeSabotageStates(): { Types.SabotageStateDTO }
	local list: { Types.SabotageStateDTO } = {}
	for _, st in sabotageStates do
		table.insert(list, st)
	end
	return list
end

local function broadcastSabotageStates()
	if syncSabotageRemote then
		syncSabotageRemote:FireAllClients(serializeSabotageStates())
	end
end

function GadgetAndPrankService.broadcastVendingMenus()
	if not syncVendingMenuRemote then
		return
	end
	for _, p in Players:GetPlayers() do
		syncVendingMenuRemote:FireClient(p, buildVendingMenuForPlayer(p))
	end
end

local function applyPrankHitToVictim(victim: Player)
	-- Tandem duos take a 1.0s 0.5x synced wobble instead of unlinking or dropping heavy cargo (Section 7.4)
	local tandemRole = victim:GetAttribute("TandemRole")
	if tandemRole == "FRONT_PIONEER" or tandemRole == "REAR_ANCHOR" then
		local nowSrv = workspace:GetServerTimeNow()
		local shieldUntil = tonumber(victim:GetAttribute("PrankShieldUntil")) or 0
		if nowSrv >= shieldUntil then
			victim:SetAttribute("PrankShieldUntil", nowSrv + Constants.PRANK_IMMUNITY_SHIELD_SECS)
			OrderManager.grantSpeedBoost(victim, 0.50, 1.0)
			local partnerId = tonumber(victim:GetAttribute("TandemPartnerId"))
			local partner = if partnerId then Players:GetPlayerByUserId(partnerId) else nil
			if partner then
				partner:SetAttribute("PrankShieldUntil", nowSrv + Constants.PRANK_IMMUNITY_SHIELD_SECS)
				OrderManager.grantSpeedBoost(partner, 0.50, 1.0)
			end
		end
		return
	end

	local shouldFumble = OrderManager.applyPrankSkid(victim)
	if shouldFumble and OrderManager.getPlayerActiveCount(victim) > 0 then
		local topPeek = OrderManager.peekTopActiveOrder(victim)
		if topPeek and topPeek.isTandem ~= true then
			local popped = OrderManager.popTopActiveOrder(victim)
			if popped then
				RelayAndTandemService.spawnFumbledParcel(victim, popped)
			end
		end
	end
end

local function applyNavScrambleToVictim(victim: Player)
	local nowSrv = workspace:GetServerTimeNow()
	local shieldUntil = tonumber(victim:GetAttribute("PrankShieldUntil")) or 0
	if nowSrv < shieldUntil then
		return
	end
	victim:SetAttribute("NavScrambledUntil", nowSrv + 3.0)
	OrderManager.sendFeedback(victim, {
		kind = "NAV_SCRAMBLED",
		cashDelta = 0,
		titleZh = "路牌被扭歪！3秒迷向",
		titleEn = "CROOKED SIGN! 3s NAV SCRAMBLE",
		multiplier = 1.0,
	})
end

local function isInsideNoBuildZone(pos: Vector3): boolean
	for _, center in noBuildCenters do
		if (Vector3.new(pos.X, 0, pos.Z) - Vector3.new(center.X, 0, center.Z)).Magnitude < NO_BUILD_EXCLUSION_RADIUS then
			return true
		end
	end
	return false
end

local function grantGadgetToPlayer(player: Player, gadgetId: Types.GadgetId, costPaid: number)
	local meta = GADGET_META[gadgetId]
	player:SetAttribute("HeldGadget", gadgetId)
	player:SetAttribute("HeldGadgetZh", meta.titleZh)
	OrderManager.sendFeedback(player, {
		kind = "GADGET_ACQUIRED",
		cashDelta = -costPaid,
		titleZh = `{meta.titleZh} [R]`,
		titleEn = `{meta.titleEn} [R]`,
		multiplier = 1.0,
	})
end

function GadgetAndPrankService.grantRandomFreeGadget(player: Player)
	local pool = if getCurrentMode() == "CoOpKaiTakRush" then COOP_CRATE_POOL else PVP_CRATE_POOL
	local chosen = pool[rng:NextInteger(1, #pool)]
	grantGadgetToPlayer(player, chosen, 0)
end

local function handleBuyVendingGadget(player: Player, slotNumRaw: unknown)
	if ReplicatedStorage:GetAttribute("MatchPhase") ~= "ACTIVE_SHIFT" then
		return
	end
	if player:GetAttribute("IsSpectator") == true or not RemoteSanitizer.isFiniteNumber(slotNumRaw, 100) then
		return
	end
	if player:GetAttribute("HeldGadget") ~= nil then
		return
	end

	local char = player.Character
	local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
	if not root then
		return
	end

	local nearVending = false
	for _, vPos in vendingPositions do
		if (root.Position - vPos).Magnitude <= 12.5 then
			nearVending = true
			break
		end
	end
	if not nearVending then
		return
	end

	local menu = buildVendingMenuForPlayer(player)
	local slotIdx = RemoteSanitizer.toFiniteIntInRange(slotNumRaw, 1, #menu)
	if not slotIdx then
		return
	end
	local spec = menu[slotIdx]
	if not spec then
		return
	end

	if OrderManager.deductPurseCash(player, spec.price) then
		grantGadgetToPlayer(player, spec.gadgetId, spec.price)
		ProfileAndShopService.logFunnelEvent(player, "Vending_GadgetPurchased", spec.price, {
			gadgetId = spec.gadgetId,
		})
	end
end

local function spawnHazardPart(
	owner: Player,
	kind: "SAWHORSE" | "SOAP_PUDDLE" | "SHUTTER",
	cframe: CFrame,
	size: Vector3,
	color: Color3,
	material: Enum.Material,
	canCollide: boolean,
	durationSecs: number
)
	local slot = CollisionGroupService.assignPlayerSlot(owner)
	local part = Instance.new("Part")
	part.Name = `{kind}_Slot{slot}`
	part.Size = size
	part.CFrame = cframe
	part.Anchored = true
	part.CanCollide = canCollide
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Color = color
	part.Material = material
	part.Transparency = if kind == "SOAP_PUDDLE" then 0.25 else 0.05
	part.CollisionGroup = `Hazard_{slot}`
	part.Parent = hazardsFolder

	table.insert(activeHazards, {
		part = part,
		ownerUserId = owner.UserId,
		ownerTeam = owner.Team,
		kind = kind,
		expiresAtClock = os.clock() + durationSecs,
		hitVictims = {},
	})
end

local function handleUseGadget(player: Player)
	if ReplicatedStorage:GetAttribute("MatchPhase") ~= "ACTIVE_SHIFT" then
		return
	end
	if player:GetAttribute("IsSpectator") == true then
		return
	end
	local heldRaw = player:GetAttribute("HeldGadget")
	if typeof(heldRaw) ~= "string" then
		return
	end
	local meta = (GADGET_META :: any)[heldRaw] :: GadgetMeta?
	if not meta then
		player:SetAttribute("HeldGadget", nil)
		player:SetAttribute("HeldGadgetZh", nil)
		return
	end

	local mode = getCurrentMode()
	if mode == "CoOpKaiTakRush" and not meta.isCoOpSafe then
		player:SetAttribute("HeldGadget", nil)
		player:SetAttribute("HeldGadgetZh", nil)
		return
	end

	local char = player.Character
	local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
	if not root then
		return
	end

	local nowSrv = workspace:GetServerTimeNow()
	local isRearAnchor = player:GetAttribute("TandemRole") == "REAR_ANCHOR"
	local deployDir = if isRearAnchor then -root.CFrame.LookVector else root.CFrame.LookVector
	local flatDeploy = RemoteSanitizer.toSafeHorizontalUnit(deployDir, Vector3.zAxis)

	if meta.id == "BambooSawhorse" then
		player:SetAttribute("ShiftTricksterHits", (tonumber(player:GetAttribute("ShiftTricksterHits")) or 0) + 1)
		local placePos = root.Position + flatDeploy * 4.5
		if isInsideNoBuildZone(placePos) then
			-- Nudge slightly outside 5-stud door/counter exclusion zone instead of eating gadget
			placePos += flatDeploy * 3.8
		end
		local sawhorseCenter = Vector3.new(placePos.X, root.Position.Y - 0.3, placePos.Z)
		local cf = CFrame.lookAt(sawhorseCenter, sawhorseCenter + flatDeploy)
		spawnHazardPart(
			player,
			"SAWHORSE",
			cf,
			Vector3.new(5.2, 3.2, 1.3),
			Color3.fromHex("#d4a459"),
			Enum.Material.Wood,
			true,
			14.0
		)
	elseif meta.id == "SoapyMopBucket" then
		player:SetAttribute("ShiftTricksterHits", (tonumber(player:GetAttribute("ShiftTricksterHits")) or 0) + 1)
		local dropDir = if isRearAnchor then flatDeploy else -flatDeploy
		local puddlePos = root.Position + dropDir * 3.8
		local cf = CFrame.new(puddlePos.X, root.Position.Y - 2.6, puddlePos.Z)
		spawnHazardPart(
			player,
			"SOAP_PUDDLE",
			cf,
			Vector3.new(5.6, 0.35, 5.6),
			Color3.fromHex("#8ef6ff"),
			Enum.Material.Neon,
			false,
			12.0
		)
	elseif meta.id == "HawkerMegaphone" then
		for _, other in Players:GetPlayers() do
			if isEnemyTarget(player.UserId, player.Team, other) then
				local oRoot = if other.Character then other.Character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
				if oRoot then
					local delta = oRoot.Position - root.Position
					local mag = delta.Magnitude
					if mag < 0.05 or (mag <= 24.0 and (delta / mag):Dot(flatDeploy) >= -0.15) then
						applyNavScrambleToVictim(other)
						player:SetAttribute(
							"ShiftTricksterHits",
							(tonumber(player:GetAttribute("ShiftTricksterHits")) or 0) + 1
						)
					end
				end
			end
		end
	elseif meta.id == "CrowdClearerBell" then
		for _, other in Players:GetPlayers() do
			if not isEnemyTarget(player.UserId, player.Team, other) or other == player then
				local oRoot = if other.Character then other.Character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
				if oRoot and (oRoot.Position - root.Position).Magnitude <= 12.0 then
					OrderManager.grantSpeedBoost(other, 1.18, 5.0)
				end
			end
		end
	elseif meta.id == "GripGloves" then
		player:SetAttribute("GripGlovesUntil", nowSrv + 28.0)
	elseif meta.id == "WaxedRainPoncho" then
		player:SetAttribute("RainPonchoUntil", nowSrv + 45.0)
	elseif meta.id == "ThermosHotTea" then
		OrderManager.addFreshnessToAll(player, 8.0)
		OrderManager.grantSpeedBoost(player, 1.20, 4.0)
	end

	player:SetAttribute("HeldGadget", nil)
	player:SetAttribute("HeldGadgetZh", nil)
end

local function handleTriggerSabotage(player: Player, sabotageIdRaw: unknown)
	if ReplicatedStorage:GetAttribute("MatchPhase") ~= "ACTIVE_SHIFT" then
		return
	end
	if getCurrentMode() == "CoOpKaiTakRush" or player:GetAttribute("IsSpectator") == true then
		return
	end
	local sabotageId = RemoteSanitizer.toBoundedString(sabotageIdRaw, 48)
	if not sabotageId then
		return
	end

	local st = sabotageStates[sabotageId]
	if not st then
		return
	end

	local nowSrv = workspace:GetServerTimeNow()
	if nowSrv < st.cooldownUntilServer then
		return
	end

	local char = player.Character
	local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
	if not root or (root.Position - st.position).Magnitude > 14.5 then
		return
	end

	st.cooldownUntilServer = nowSrv + Constants.ALLEY_SABOTAGE_COOLDOWN_SECS -- 20.0s cooldown
	st.triggeredByUserId = player.UserId
	player:SetAttribute("ShiftTricksterHits", (tonumber(player:GetAttribute("ShiftTricksterHits")) or 0) + 1)
	ProfileAndShopService.logFunnelEvent(player, "AlleySabotage_TriggerRate", 1, {
		kind = st.kind,
	})

	if st.kind == "RollingShutter" then
		st.activeUntilServer = nowSrv + 6.0
		spawnHazardPart(
			player,
			"SHUTTER",
			CFrame.new(st.position + Vector3.new(0, 4.2, 0)),
			Vector3.new(8.6, 8.2, 1.1),
			Color3.fromHex("#5c646d"),
			Enum.Material.CorrodedMetal,
			true,
			6.0
		)
	elseif st.kind == "WashbasinStack" then
		st.activeUntilServer = nowSrv + 2.5
		for _, other in Players:GetPlayers() do
			if isEnemyTarget(player.UserId, player.Team, other) then
				local oRoot = if other.Character then other.Character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
				if oRoot and (oRoot.Position - st.position).Magnitude <= 15.0 then
					applyPrankHitToVictim(other)
				end
			end
		end
	elseif st.kind == "CoreFuseBox" then
		st.activeUntilServer = nowSrv + 7.0
		for _, other in Players:GetPlayers() do
			if isEnemyTarget(player.UserId, player.Team, other) then
				local oRoot = if other.Character then other.Character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
				if oRoot and (oRoot.Position - st.position).Magnitude <= 65.0 then
					localBlackoutRemote:FireClient(other, st.position, 7.0)
					OrderManager.sendFeedback(other, {
						kind = "BLACKOUT_HIT",
						cashDelta = 0,
						titleZh = "電箱跳掣！街燈熄滅7秒",
						titleEn = "FUSE BLOWN! 7s ALLEY BLACKOUT",
						multiplier = 1.0,
					})
				end
			end
		end
	elseif st.kind == "CrookedSign" then
		st.activeUntilServer = nowSrv + 8.0
		for _, other in Players:GetPlayers() do
			if isEnemyTarget(player.UserId, player.Team, other) then
				local oRoot = if other.Character then other.Character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
				if oRoot and (oRoot.Position - st.position).Magnitude <= 28.0 then
					applyNavScrambleToVictim(other)
				end
			end
		end
	end

	local vis = sabotageVisuals[sabotageId]
	if vis then
		vis.Color = Constants.UI.IronDivider
	end
	broadcastSabotageStates()
end

function GadgetAndPrankService.resetForShift()
	for _, h in activeHazards do
		if h.part then
			h.part:Destroy()
		end
	end
	table.clear(activeHazards)

	for _, cr in crates do
		cr.respawnAtServer = 0
		cr.part.Transparency = 0.08
	end

	for id, st in sabotageStates do
		st.cooldownUntilServer = 0
		st.activeUntilServer = 0
		st.triggeredByUserId = nil
		local vis = sabotageVisuals[id]
		if vis then
			vis.Color = Constants.UI.VermilionTube
		end
	end

	for _, p in Players:GetPlayers() do
		p:SetAttribute("HeldGadget", nil)
		p:SetAttribute("HeldGadgetZh", nil)
		p:SetAttribute("PrankShieldUntil", 0)
		p:SetAttribute("GripGlovesUntil", 0)
		p:SetAttribute("RainPonchoUntil", 0)
		p:SetAttribute("NavScrambledUntil", 0)
	end

	broadcastSabotageStates()
	GadgetAndPrankService.broadcastVendingMenus()
end

function GadgetAndPrankService.init(remotesFolder: Folder)
	hazardsFolder = Instance.new("Folder")
	hazardsFolder.Name = "ActivePrankHazards"
	hazardsFolder.Parent = workspace

	local function makeRemote(name: string): RemoteEvent
		local r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = remotesFolder
		return r
	end

	buyVendingRemote = makeRemote("BuyVendingGadget")
	useGadgetRemote = makeRemote("UseGadget")
	triggerSabotageRemote = makeRemote("TriggerSabotage")
	syncSabotageRemote = makeRemote("SyncSabotageStates")
	syncVendingMenuRemote = makeRemote("SyncVendingMenu")
	localBlackoutRemote = makeRemote("LocalBlackoutEvent")

	buyVendingRemote.OnServerEvent:Connect(handleBuyVendingGadget)
	useGadgetRemote.OnServerEvent:Connect(handleUseGadget)
	triggerSabotageRemote.OnServerEvent:Connect(handleTriggerSabotage)

	-- Populate 5.0-stud No-Build Exclusion Centers around shops, stairwells & vending machines
	for _, shop in (NavMarkersConfig.shops :: { any }) do
		table.insert(noBuildCenters, Vector3.new(shop.xSt, shop.ySt, shop.zSt))
	end
	for _, st in (NavMarkersConfig.stairs :: { any }) do
		table.insert(noBuildCenters, Vector3.new(st.xSt, 0, st.zSt))
	end

	-- 1. Hydrate 10 Free Supply Crates (`NavMarkersConfig.supplyCrates`)
	local cratesFolder = Instance.new("Folder")
	cratesFolder.Name = "SupplyCrates"
	cratesFolder.Parent = workspace

	for _, sc in (NavMarkersConfig.supplyCrates :: { any }) do
		local pos = Vector3.new(sc.xSt, sc.ySt + 2.0, sc.zSt)
		local box = Instance.new("Part")
		box.Name = sc.crateId
		box.Size = Vector3.new(2.8, 2.8, 2.8)
		box.Position = pos
		box.Anchored = true
		box.CanCollide = false
		box.CanQuery = false
		box.CanTouch = false
		box.CastShadow = false
		box.Material = Enum.Material.WoodPlanks
		box.Color = Color3.fromHex("#b8874b")
		box.Transparency = 0.08
		box.Parent = cratesFolder

		local sel = Instance.new("SelectionBox")
		sel.LineThickness = 0.05
		sel.Color3 = Constants.UI.JadeTube
		sel.Adornee = box
		sel.Parent = box

		table.insert(crates, {
			crateId = sc.crateId,
			position = pos,
			respawnAtServer = 0,
			part = box,
		})
	end

	-- 2. Hydrate 6 HK Neon Cash Vending Machines (`NavMarkersConfig.vendingMachines`)
	local vendingFolder = Instance.new("Folder")
	vendingFolder.Name = "VendingMachines"
	vendingFolder.Parent = workspace

	for _, vm in (NavMarkersConfig.vendingMachines :: { any }) do
		local pos = Vector3.new(vm.xSt, vm.ySt + 3.6, vm.zSt)
		table.insert(vendingPositions, pos)
		table.insert(noBuildCenters, pos)

		local cab = Instance.new("Part")
		cab.Name = vm.vendingId
		cab.Size = Vector3.new(3.6, 7.2, 2.4)
		cab.Position = pos
		cab.Anchored = true
		cab.CanCollide = false
		cab.CanQuery = false
		cab.CanTouch = false
		cab.CastShadow = false
		cab.Material = Enum.Material.Metal
		cab.Color = Constants.UI.IronHousing
		cab.Parent = vendingFolder

		local trim = Instance.new("SelectionBox")
		trim.LineThickness = 0.06
		trim.Color3 = Constants.UI.AmberTube
		trim.Adornee = cab
		trim.Parent = cab

		local bbg = Instance.new("BillboardGui")
		bbg.Size = UDim2.fromOffset(148, 36)
		bbg.StudsOffset = Vector3.new(0, 4.5, 0)
		bbg.MaxDistance = 95
		bbg.Parent = cab

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundColor3 = Constants.UI.IronHousing
		lbl.BorderSizePixel = 0
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 12
		lbl.TextColor3 = Constants.UI.AmberTube
		lbl.Text = "⚡城寨汽水道具機 [1-4]"
		lbl.Parent = bbg
	end

	-- 3. Hydrate 16 Free Environmental Alley Sabotage Props (`NavMarkersConfig.sabotageProps`)
	local sabFolder = Instance.new("Folder")
	sabFolder.Name = "AlleySabotageProps"
	sabFolder.Parent = workspace

	for _, sp in (NavMarkersConfig.sabotageProps :: { any }) do
		local pos = Vector3.new(sp.xSt, sp.ySt + 2.4, sp.zSt)
		local kind = sp.kind :: Types.SabotageKind
		sabotageStates[sp.sabotageId] = {
			sabotageId = sp.sabotageId,
			kind = kind,
			position = pos,
			cooldownUntilServer = 0,
			activeUntilServer = 0,
			triggeredByUserId = nil,
		}

		local marker = Instance.new("Part")
		marker.Name = sp.sabotageId
		marker.Size = Vector3.new(2.2, 3.6, 2.2)
		marker.Position = pos
		marker.Anchored = true
		marker.CanCollide = false
		marker.CanQuery = false
		marker.CanTouch = false
		marker.CastShadow = false
		marker.Material = Enum.Material.Neon
		marker.Color = Constants.UI.VermilionTube
		marker.Transparency = 0.35
		marker.Parent = sabFolder

		sabotageVisuals[sp.sabotageId] = marker
	end

	Players.PlayerAdded:Connect(function(player: Player)
		task.defer(function()
			syncSabotageRemote:FireClient(player, serializeSabotageStates())
			syncVendingMenuRemote:FireClient(player, buildVendingMenuForPlayer(player))
		end)
	end)
	for _, p in Players:GetPlayers() do
		task.defer(function()
			syncSabotageRemote:FireClient(p, serializeSabotageStates())
			syncVendingMenuRemote:FireClient(p, buildVendingMenuForPlayer(p))
		end)
	end

	ReplicatedStorage:GetAttributeChangedSignal("LiveOps_VendingPriceMult"):Connect(function()
		GadgetAndPrankService.broadcastVendingMenus()
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		local uid = player.UserId
		local kept: { ActiveHazard } = {}
		for _, h in activeHazards do
			if h.ownerUserId == uid and h.kind ~= "SHUTTER" then
				if h.part then
					h.part:Destroy()
				end
			else
				h.hitVictims[uid] = nil
				table.insert(kept, h)
			end
		end
		activeHazards = kept
		task.defer(GadgetAndPrankService.broadcastVendingMenus)
	end)

	-- 10 Hz Simulation Loop: Supply Crate Pickups, Soap Puddle Hits, Crooked Sign Aura & Cooldowns
	task.spawn(function()
		local DT = 0.1
		while true do
			task.wait(DT)
			local nowSrv = workspace:GetServerTimeNow()
			local nowClk = os.clock()
			local activeShift = ReplicatedStorage:GetAttribute("MatchPhase") == "ACTIVE_SHIFT"

			-- 1. Supply Crate Respawns & In-Stride Pickups
			for _, cr in crates do
				if cr.respawnAtServer > 0 and nowSrv >= cr.respawnAtServer then
					cr.respawnAtServer = 0
					cr.part.Transparency = 0.08
				end
				if activeShift and cr.respawnAtServer == 0 then
					for _, p in Players:GetPlayers() do
						if p:GetAttribute("IsSpectator") ~= true and p:GetAttribute("HeldGadget") == nil then
							local pRoot = if p.Character then p.Character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
							if pRoot and (pRoot.Position - cr.position).Magnitude <= 5.8 then
								cr.respawnAtServer = nowSrv + CRATE_RESPAWN_SECS
								cr.part.Transparency = 0.78
								GadgetAndPrankService.grantRandomFreeGadget(p)
								break
							end
						end
					end
				end
			end

			-- 2. Active Deployed Hazards (Soap Puddle Skids & Expiry)
			local keptHazards: { ActiveHazard } = {}
			for _, h in activeHazards do
				if nowClk >= h.expiresAtClock then
					if h.part then
						h.part:Destroy()
					end
				else
					if h.kind == "SOAP_PUDDLE" and activeShift then
						local hPos = h.part.Position
						for _, p in Players:GetPlayers() do
							if not h.hitVictims[p.UserId] and isEnemyTarget(h.ownerUserId, h.ownerTeam, p) then
								local pRoot = if p.Character
									then p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
									else nil
								if pRoot and (pRoot.Position - hPos).Magnitude <= 4.6 then
									h.hitVictims[p.UserId] = true
									applyPrankHitToVictim(p)
								end
							end
						end
					end
					table.insert(keptHazards, h)
				end
			end
			activeHazards = keptHazards

			-- 3. Sabotage Cooldown Visual Recovery
			local sabChanged = false
			for id, st in sabotageStates do
				local vis = sabotageVisuals[id]
				if vis and st.cooldownUntilServer > 0 and nowSrv >= st.cooldownUntilServer then
					st.cooldownUntilServer = 0
					st.activeUntilServer = 0
					st.triggeredByUserId = nil
					vis.Color = Constants.UI.VermilionTube
					sabChanged = true
				end
			end
			if sabChanged then
				broadcastSabotageStates()
			end
		end
	end)
end

return table.freeze(GadgetAndPrankService)
