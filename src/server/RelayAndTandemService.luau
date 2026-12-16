--!strict
-- Task P3.3 — Server-Authoritative RelayAndTandemService:
--   - 28-Stud Parabolic Parcel Lobbing (`ThrowRelayParcel`) with 6-segment `CollisionShell` wall/roof-edge safety
--   - +2.5-Stud Ping-Tolerant Catch Cone + Auto-Catch for Teammates & FFA Brotherhood Allies (`85%` Win-Win Split)
--   - 0.9s Mid-Air Clutch Fumble Save (`FUMBLE_AIR` -> `CLUTCH_SAVE`, canceling fumble penalty & stamping +1 Relay)
--   - Golden `★` VIP Ground Fumble Intercept (`> 1.5s` on ground -> publicly stealable `"截!"`)
--   - Two-Man Wall Boost (`12` `NavMarkersConfig.wallBoosts`, `10s` cooldown, assisted vault + 1P parkour fallback)
--   - 6-Stud Shared Monsoon Umbrella (`InDryUmbrellaCone` rain immunity + `1.08x` slipstream draft)
--   - Asymmetrical Heavy Tandem Orders (`👥` Front Pioneer `[Q]` + Rear Anchor `+20%` Sync Sprint & elastic `14st` break)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))
local RemoteSanitizer = require(Shared:WaitForChild("RemoteSanitizer"))
local LiveOpsTuningConfig = require(Shared:WaitForChild("LiveOpsTuningConfig"))
local NavGraphPathfinder = require(Shared:WaitForChild("NavGraphPathfinder"))
local NavMarkersConfig = require(Shared:WaitForChild("Config"):WaitForChild("NavMarkersConfig"))

local OrderManager = require(script.Parent:WaitForChild("OrderManager"))
local ProfileAndShopService = require(script.Parent:WaitForChild("ProfileAndShopService"))

local RelayAndTandemService = {}

type InternalParcel = {
	dto: Types.AirborneOrDroppedParcelDTO,
	ownerTeamName: string?,
	apexHeight: number,
	part: BasePart,
	statusLabel: TextLabel?,
	preDropState: ("RELAY_LOB" | "FUMBLE_AIR")?,
	landedOnGroundAtServer: number,
	fragileDockedSecs: number,
}

local function getPlayerPingSecs(player: Player?): number
	if not player then
		return 0.0
	end
	local rtt = 0.0
	pcall(function()
		rtt = player:GetNetworkPing()
	end)
	return math.clamp(rtt, 0.0, 0.35)
end

type TandemPair = {
	pioneerUserId: number,
	anchorUserId: number,
	overstretchSecs: number,
	lastSyncBoostAt: number,
}

local TIER_COLORS: { [Types.OrderTier]: Color3 } = {
	green = Constants.UI.JadeTube,
	yellow = Constants.UI.AmberTube,
	red = Constants.UI.VermilionTube,
	vip = Color3.fromHex("#ffe066"),
	tandem = Color3.fromHex("#4ef2ff"),
}

local activeParcels: { [string]: InternalParcel } = {}
local tandemByPioneer: { [number]: TandemPair } = {}
local pioneerByAnchor: { [number]: number } = {}
local lastWallBoostAt: { [number]: number } = {}
local lastThrowAt: { [number]: number } = {}

local nextParcelSeq = 0
local parcelsFolder: Folder
local shellRayParams = RaycastParams.new()
shellRayParams.FilterType = Enum.RaycastFilterType.Include
shellRayParams.RespectCanCollide = true

local syncAirborneRemote: RemoteEvent
local throwRelayRemote: RemoteEvent
local catchParcelRemote: RemoteEvent
local useWallBoostRemote: RemoteEvent
local toggleUmbrellaRemote: RemoteEvent
local joinTandemRemote: RemoteEvent
local tandemSyncRemote: RemoteEvent

local function getCurrentMode(): Types.MatchMode
	local m = ReplicatedStorage:GetAttribute("MatchMode")
	if m == "SyndicateRelay4v4" or m == "CoOpKaiTakRush" then
		return m
	end
	return "TurfScrambleFFA"
end

local function areAlliesForRelay(ownerUserId: number, candidate: Player, ownerTeamName: string?): boolean
	if candidate.UserId == ownerUserId then
		return true
	end
	local mode = getCurrentMode()
	if mode == "CoOpKaiTakRush" or mode == "TurfScrambleFFA" then
		-- In FFA, catching an airborne lob or 0.9s clutch-save forms an 85% Win-Win Brotherhood Relay!
		return true
	end
	-- In 4v4 Syndicate Relay, only same-crew teammates can catch friendly lobs / clutch saves
	local ownerPlayer = Players:GetPlayerByUserId(ownerUserId)
	if ownerPlayer and ownerPlayer.Team ~= nil and ownerPlayer.Team == candidate.Team then
		return true
	end
	if not ownerPlayer and ownerTeamName ~= nil and candidate.Team ~= nil and candidate.Team.Name == ownerTeamName then
		return true
	end
	return false
end

local function isSameTeamOrOwner(ownerUserId: number, candidate: Player, ownerTeamName: string?): boolean
	if candidate.UserId == ownerUserId then
		return true
	end
	local mode = getCurrentMode()
	if mode == "CoOpKaiTakRush" then
		return true
	end
	if mode == "SyndicateRelay4v4" then
		local ownerPlayer = Players:GetPlayerByUserId(ownerUserId)
		if ownerPlayer ~= nil then
			return ownerPlayer.Team ~= nil and ownerPlayer.Team == candidate.Team
		end
		return ownerTeamName ~= nil and candidate.Team ~= nil and candidate.Team.Name == ownerTeamName
	end
	return false
end

local function evalParabolicPos(origin: Vector3, landing: Vector3, apex: number, alpha: number): Vector3
	local t = math.clamp(alpha, 0, 1)
	local base = origin:Lerp(landing, t)
	local arcY = 4.0 * apex * t * (1.0 - t)
	return base + Vector3.new(0, arcY, 0)
end

-- Raycasts 6 segments against `CollisionShell` only so lobs never clip inside tenement walls
local function computeSafeLandingPoint(origin: Vector3, desiredTarget: Vector3, apex: number): Vector3
	local prev = origin
	local safePoint = desiredTarget

	for step = 1, 6 do
		local nxt = evalParabolicPos(origin, desiredTarget, apex, step / 6)
		local hit = workspace:Raycast(prev, nxt - prev, shellRayParams)
		if hit then
			safePoint = hit.Position + hit.Normal * 1.5
			break
		end
		prev = nxt
	end

	-- Snap landing elevation cleanly onto floor/rooftop surface below (or nearest A* nav node)
	local downHit = workspace:Raycast(safePoint + Vector3.new(0, 4.0, 0), Vector3.new(0, -140.0, 0), shellRayParams)
	if downHit then
		return downHit.Position + Vector3.new(0, 1.4, 0)
	end

	local nearestNode = NavGraphPathfinder.findNearestNode(safePoint)
	local navPos = NavGraphPathfinder.getNodePosition(nearestNode)
	return navPos + Vector3.new(0, 1.4, 0)
end

local function serializeParcels(): { Types.AirborneOrDroppedParcelDTO }
	local list: { Types.AirborneOrDroppedParcelDTO } = {}
	for _, entry in activeParcels do
		table.insert(list, entry.dto)
	end
	return list
end

local function broadcastParcels()
	if syncAirborneRemote then
		syncAirborneRemote:FireAllClients(serializeParcels())
	end
end

local function destroyParcel(parcelId: string)
	local entry = activeParcels[parcelId]
	if entry then
		if entry.part then
			entry.part:Destroy()
		end
		activeParcels[parcelId] = nil
	end
end

local function buildParcelVisual(dto: Types.AirborneOrDroppedParcelDTO): (BasePart, TextLabel)
	local col = TIER_COLORS[dto.order.tier] or Constants.UI.AmberTube

	local crate = Instance.new("Part")
	crate.Name = `WorldParcel_{dto.parcelId}`
	crate.Size = Vector3.new(1.8, 1.35, 1.5)
	crate.Position = dto.currentPos
	crate.Anchored = true
	crate.CanCollide = false
	crate.CanQuery = false
	crate.CanTouch = false
	crate.CastShadow = false
	crate.Material = Enum.Material.Wood
	crate.Color = Color3.fromHex("#8f6b47")
	crate.Parent = parcelsFolder

	local box = Instance.new("SelectionBox")
	box.LineThickness = 0.05
	box.Color3 = col
	box.SurfaceColor3 = col
	box.SurfaceTransparency = 0.72
	box.Adornee = crate
	box.Parent = crate

	-- Tall vertical neon BeaconBeam so rooftop throws that drop to street remain visible
	local beam = Instance.new("Part")
	beam.Name = "VerticalBeacon"
	beam.Shape = Enum.PartType.Cylinder
	beam.Size = Vector3.new(22.0, 0.65, 0.65)
	beam.CFrame = CFrame.new(dto.currentPos + Vector3.new(0, 11.0, 0)) * CFrame.Angles(0, 0, math.rad(90))
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanQuery = false
	beam.CanTouch = false
	beam.CastShadow = false
	beam.Material = Enum.Material.Neon
	beam.Color = col
	beam.Transparency = 0.55
	beam.Parent = crate

	local bbg = Instance.new("BillboardGui")
	bbg.Size = UDim2.fromOffset(156, 40)
	bbg.StudsOffset = Vector3.new(0, 2.8, 0)
	bbg.AlwaysOnTop = true
	bbg.MaxDistance = 120
	bbg.Parent = crate

	local plate = Instance.new("Frame")
	plate.Size = UDim2.fromScale(1, 1)
	plate.BackgroundColor3 = Constants.UI.IronHousing
	plate.BackgroundTransparency = 0.06
	plate.BorderSizePixel = 0
	plate.Parent = bbg

	local st = Instance.new("UIStroke")
	st.Color = col
	st.Thickness = 2
	st.Parent = plate

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -8, 1, 0)
	lbl.Position = UDim2.fromOffset(4, 0)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 12
	lbl.TextColor3 = Constants.UI.WarmCreamInk
	lbl.Text = if dto.state == "FUMBLE_AIR"
		then `⚡救貨 [E] · {dto.order.titleZh}`
		else `📦接力 [E] · {dto.order.titleZh}`
	lbl.Parent = plate

	return crate, lbl
end

-- Public hook invoked by GadgetAndPrankService when an ungloved runner skids on a PvP prank
function RelayAndTandemService.spawnFumbledParcel(victim: Player, ord: Types.ActiveOrderDTO)
	local char = victim.Character
	local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
	local origin = if root then root.Position + Vector3.new(0, 2.6, 0) else Vector3.new(0, 5, 0)
	local fwd = if root then root.CFrame.LookVector else Vector3.zAxis
	local desired = origin + Vector3.new(fwd.X, 0, fwd.Z) * 5.5
	local apex = 6.8
	local safeLanding = computeSafeLandingPoint(origin, desired, apex)

	nextParcelSeq += 1
	local pid = string.format("PCL_%04d", nextParcelSeq)
	local nowSrv = workspace:GetServerTimeNow()
	local landsAt = nowSrv + Constants.CLUTCH_SAVE_AIR_TIME_SECS -- 0.9s hang-time!

	local dto: Types.AirborneOrDroppedParcelDTO = {
		parcelId = pid,
		order = ord,
		ownerUserId = victim.UserId,
		ownerName = victim.DisplayName,
		state = "FUMBLE_AIR",
		originPos = origin,
		landingPos = safeLanding,
		currentPos = origin,
		spawnedAtServer = nowSrv,
		landsAtServer = landsAt,
		vipStealableAtServer = landsAt + Constants.VIP_FUMBLE_STEAL_GRACE_SECS,
	}

	local crate, lbl = buildParcelVisual(dto)
	activeParcels[pid] = {
		dto = dto,
		ownerTeamName = if victim.Team then victim.Team.Name else nil,
		apexHeight = apex,
		part = crate,
		statusLabel = lbl,
		preDropState = "FUMBLE_AIR",
		landedOnGroundAtServer = 0,
		fragileDockedSecs = 0,
	}
	broadcastParcels()
end

-- Section 7.4 Mid-Carry Disconnect Drop:
--   - Dropped `★` VIP orders fall onto the street (`1.5s` steal rule)
--   - In 4v4 / Co-Op, non-tandem team orders also drop onto the street so teammates can scoop them
--   - Standard FFA orders return to the district pool (handled by OrderManager.replenishWorldSlips)
function RelayAndTandemService.handleDisconnectedPlayerOrders(
	leavingPlayer: Player,
	carriedOrders: { Types.ActiveOrderDTO },
	dropPos: Vector3,
	teamName: string?
)
	local mode = getCurrentMode()
	local isTeamMode = (mode == "SyndicateRelay4v4" or mode == "CoOpKaiTakRush")
	local nowSrv = workspace:GetServerTimeNow()
	local spawnedAny = false

	for idx, ord in carriedOrders do
		local shouldDropToStreet = (ord.tier == "vip") or (isTeamMode and ord.isTandem ~= true)
		if shouldDropToStreet then
			local offsetAngle = (idx - 1) * 2.1
			local offsetVec = Vector3.new(math.cos(offsetAngle) * 1.8, 0, math.sin(offsetAngle) * 1.8)
			local safeGround = computeSafeLandingPoint(dropPos + Vector3.new(0, 2.2, 0), dropPos + offsetVec, 1.0)

			nextParcelSeq += 1
			local pid = string.format("PCL_%04d", nextParcelSeq)
			local dto: Types.AirborneOrDroppedParcelDTO = {
				parcelId = pid,
				order = ord,
				ownerUserId = leavingPlayer.UserId,
				ownerName = leavingPlayer.DisplayName,
				state = "GROUND_DROPPED",
				originPos = safeGround,
				landingPos = safeGround,
				currentPos = safeGround,
				spawnedAtServer = nowSrv,
				landsAtServer = nowSrv,
				vipStealableAtServer = nowSrv + Constants.VIP_FUMBLE_STEAL_GRACE_SECS,
			}

			local crate, lbl = buildParcelVisual(dto)
			if lbl then
				lbl.Text = if ord.tier == "vip"
					then `★1.5秒後可搶 · {ord.titleZh}`
					else `📦隊友執返 [E] · {ord.titleZh}`
			end
			activeParcels[pid] = {
				dto = dto,
				ownerTeamName = teamName,
				apexHeight = 0,
				part = crate,
				statusLabel = lbl,
				preDropState = nil,
				landedOnGroundAtServer = nowSrv,
				fragileDockedSecs = 0,
			}
			spawnedAny = true
		end
	end

	if spawnedAny then
		broadcastParcels()
	end
end

local function handleThrowRelayParcel(player: Player, aimDirRaw: unknown)
	if ReplicatedStorage:GetAttribute("MatchPhase") ~= "ACTIVE_SHIFT" then
		return
	end
	if player:GetAttribute("IsSpectator") == true then
		return
	end
	local now = os.clock()
	if now - (lastThrowAt[player.UserId] or 0) < 0.45 then
		return
	end

	local topPeek = OrderManager.peekTopActiveOrder(player)
	if not topPeek or topPeek.isTandem == true then
		return
	end

	local char = player.Character
	local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
	if not root then
		return
	end

	local popped = OrderManager.popTopActiveOrder(player)
	if not popped then
		return
	end
	lastThrowAt[player.UserId] = now

	local dir = RemoteSanitizer.toSafeUnitVector3(aimDirRaw, root.CFrame.LookVector)
	local flatDir = Vector3.new(dir.X, math.clamp(dir.Y, -0.25, 0.45), dir.Z)
	local flatMag = flatDir.Magnitude
	if flatMag ~= flatMag or flatMag < 0.05 then
		flatDir = Vector3.zAxis
	else
		flatDir = flatDir / flatMag
	end

	local origin = root.Position + Vector3.new(0, 2.8, 0)
	local desired = origin + flatDir * Constants.PARCEL_THROW_MAX_STUDS -- 28.0 studs
	local apex = 6.2
	local safeLanding = computeSafeLandingPoint(origin, desired, apex)

	nextParcelSeq += 1
	local pid = string.format("PCL_%04d", nextParcelSeq)
	local nowSrv = workspace:GetServerTimeNow()
	local flightDuration = 0.65
	local landsAt = nowSrv + flightDuration

	local dto: Types.AirborneOrDroppedParcelDTO = {
		parcelId = pid,
		order = popped,
		ownerUserId = player.UserId,
		ownerName = player.DisplayName,
		state = "RELAY_LOB",
		originPos = origin,
		landingPos = safeLanding,
		currentPos = origin,
		spawnedAtServer = nowSrv,
		landsAtServer = landsAt,
		vipStealableAtServer = landsAt + Constants.VIP_FUMBLE_STEAL_GRACE_SECS,
	}

	local crate, lbl = buildParcelVisual(dto)
	activeParcels[pid] = {
		dto = dto,
		ownerTeamName = if player.Team then player.Team.Name else nil,
		apexHeight = apex,
		part = crate,
		statusLabel = lbl,
		preDropState = "RELAY_LOB",
		landedOnGroundAtServer = 0,
		fragileDockedSecs = 0,
	}
	broadcastParcels()
end

-- Task P6.1: Evaluates closest historical arc position across `[nowSrv - rewindSecs, nowSrv]` for 250ms-ping runners
local function minRewindDistanceToParcel(
	entry: InternalParcel,
	myPos: Vector3,
	nowSrv: number,
	rewindSecs: number
): number
	local dto = entry.dto
	local best = (dto.currentPos - myPos).Magnitude
	if rewindSecs <= 0.01 then
		return best
	end
	local dur = math.max(0.1, dto.landsAtServer - dto.spawnedAtServer)
	for step = 1, 5 do
		local sampleTime = nowSrv - (rewindSecs * (step / 5.0))
		if sampleTime >= dto.spawnedAtServer and sampleTime <= dto.landsAtServer + 0.05 then
			local alpha = math.clamp((sampleTime - dto.spawnedAtServer) / dur, 0, 1)
			local rewoundPos = evalParabolicPos(dto.originPos, dto.landingPos, entry.apexHeight, alpha)
			local d = (rewoundPos - myPos).Magnitude
			if d < best then
				best = d
			end
		end
	end
	return best
end

local function tryAwardParcelToRunner(player: Player, entry: InternalParcel): boolean
	local dto = entry.dto
	local ord = dto.order
	local nowSrv = workspace:GetServerTimeNow()

	if OrderManager.getPlayerFreeSlots(player) < ord.slotsRequired then
		return false
	end

	-- Task P6.1: +0.30s Post-Landing Lag-Compensation Grace for 200-250ms mobile RTT!
	-- If the runner pressed Catch `[E]` while the parcel was airborne on their screen, honor the Mid-Air
	-- Clutch Save / Relay Catch and refund the fragile drop penalty (`+4.0s`)!
	local effectiveState = dto.state
	local maxGrace = math.clamp(
		getPlayerPingSecs(player) + 0.08,
		0.25,
		math.max(0.30, LiveOpsTuningConfig.getMaxRewindSecs() + 0.05)
	)
	local isLagCompensatedAirCatch = false
	if
		dto.state == "GROUND_DROPPED"
		and entry.preDropState ~= nil
		and entry.landedOnGroundAtServer > 0
		and (nowSrv - entry.landedOnGroundAtServer) <= maxGrace
		and areAlliesForRelay(dto.ownerUserId, player, entry.ownerTeamName)
	then
		effectiveState = entry.preDropState
		isLagCompensatedAirCatch = true
	end

	if effectiveState == "FUMBLE_AIR" then
		-- 0.9s Mid-Air Clutch Fumble Save!
		if not areAlliesForRelay(dto.ownerUserId, player, entry.ownerTeamName) then
			return false
		end
		if isLagCompensatedAirCatch and entry.fragileDockedSecs > 0 then
			ord.remainingSecs = math.min(ord.maxWindowSecs, ord.remainingSecs + entry.fragileDockedSecs)
		end
		if player.UserId ~= dto.ownerUserId then
			ord.relayPasses = math.min(3, ord.relayPasses + 1)
		end
		local ok = OrderManager.giveOrderToPlayer(player, ord, "CLUTCH_SAVE")
		if ok then
			OrderManager.grantSpeedBoost(player, 1.16, 2.2)
			player:SetAttribute("ShiftRelaySaves", (tonumber(player:GetAttribute("ShiftRelaySaves")) or 0) + 2)
			ProfileAndShopService.awardMilestoneBadge(player, "MidAirClutchSavior")
			ProfileAndShopService.logFunnelEvent(player, "Relay_ClutchSaveRate", 1)
			destroyParcel(dto.parcelId)
			broadcastParcels()
			return true
		end
		return false
	elseif effectiveState == "RELAY_LOB" then
		if not areAlliesForRelay(dto.ownerUserId, player, entry.ownerTeamName) then
			return false
		end
		if isLagCompensatedAirCatch and entry.fragileDockedSecs > 0 then
			ord.remainingSecs = math.min(ord.maxWindowSecs, ord.remainingSecs + entry.fragileDockedSecs)
		end
		-- Anti-Hot-Potato: only increment RelayMult when caught by a new unique UserId
		local isNewContributor = true
		for _, uid in ord.contributors do
			if uid == player.UserId then
				isNewContributor = false
				break
			end
		end
		local travelDist = (dto.currentPos - dto.originPos).Magnitude
		if isNewContributor and (travelDist >= 12.0 or math.abs(dto.currentPos.Y - dto.originPos.Y) >= 8.0) then
			ord.relayPasses = math.min(3, ord.relayPasses + 1)
		end
		local kind: "CLAIMED" | "RELAY_CATCH" = if player.UserId == dto.ownerUserId then "CLAIMED" else "RELAY_CATCH"
		local ok = OrderManager.giveOrderToPlayer(player, ord, kind)
		if ok then
			if kind == "RELAY_CATCH" then
				OrderManager.grantSpeedBoost(player, 1.14, 2.0)
				player:SetAttribute("ShiftRelaySaves", (tonumber(player:GetAttribute("ShiftRelaySaves")) or 0) + 1)
			end
			destroyParcel(dto.parcelId)
			broadcastParcels()
			return true
		end
		return false
	else
		-- GROUND_DROPPED:
		--   - Standard Green/Yellow/Red parcels can only be scooped by owner or same-team ally
		--   - `★` Golden VIP parcels become publicly stealable by ANY rival > 1.5s after landing!
		local isOwnerOrTeam = isSameTeamOrOwner(dto.ownerUserId, player, entry.ownerTeamName)
		local canVipSteal = (ord.tier == "vip")
			and (not isOwnerOrTeam)
			and (nowSrv >= dto.vipStealableAtServer)
			and (getCurrentMode() ~= "CoOpKaiTakRush")

		if not isOwnerOrTeam and not canVipSteal then
			return false
		end

		if canVipSteal then
			-- Rival VIP Intercept ("截!"): sole ownership transfers to the thief!
			ord.contributors = { player.UserId }
			ord.relayPasses = 0
			local ok = OrderManager.giveOrderToPlayer(player, ord, "VIP_INTERCEPT")
			if ok then
				OrderManager.grantSpeedBoost(player, 1.18, 2.5)
				player:SetAttribute("ShiftShowdownWins", (tonumber(player:GetAttribute("ShiftShowdownWins")) or 0) + 2)
				ProfileAndShopService.awardMilestoneBadge(player, "GoldenVipInterceptor")
				ProfileAndShopService.logFunnelEvent(player, "VIP_InterceptCount", 1)
				destroyParcel(dto.parcelId)
				broadcastParcels()
				return true
			end
			return false
		else
			local ok = OrderManager.giveOrderToPlayer(player, ord, "CLAIMED")
			if ok then
				destroyParcel(dto.parcelId)
				broadcastParcels()
				return true
			end
			return false
		end
	end
end

local function handleCatchAirborneParcel(player: Player, parcelIdRaw: unknown)
	if player:GetAttribute("IsSpectator") == true then
		return
	end
	local char = player.Character
	local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
	if not root then
		return
	end
	local myPos = root.Position
	local nowSrv = workspace:GetServerTimeNow()
	local maxRewind = LiveOpsTuningConfig.getMaxRewindSecs()
	local rewindSecs = math.clamp(getPlayerPingSecs(player) + 0.06, 0.15, maxRewind)
	local catchRadius = 9.5 + Constants.PARCEL_CATCH_CONE_PADDING_STUDS -- 12.0st ping-tolerant cone

	local parcelId = RemoteSanitizer.toBoundedString(parcelIdRaw, 48)
	if parcelId and activeParcels[parcelId] then
		local entry = activeParcels[parcelId]
		if minRewindDistanceToParcel(entry, myPos, nowSrv, rewindSecs) <= catchRadius + 2.5 then
			tryAwardParcelToRunner(player, entry)
			return
		end
	end

	-- Fallback: pick nearest eligible airborne or ground parcel within lag-compensated catch cone
	local bestEntry: InternalParcel? = nil
	local bestDist = catchRadius + 2.5
	for _, entry in activeParcels do
		local d = minRewindDistanceToParcel(entry, myPos, nowSrv, rewindSecs)
		if d <= bestDist then
			bestDist = d
			bestEntry = entry
		end
	end
	if bestEntry then
		tryAwardParcelToRunner(player, bestEntry)
	end
end

local function handleUseWallBoost(player: Player, boostIdRaw: unknown)
	local boostId = RemoteSanitizer.toBoundedString(boostIdRaw, 48)
	if not boostId or player:GetAttribute("IsSpectator") == true then
		return
	end
	local now = os.clock()
	-- 10s per-player Wall-Boost cooldown (Master Plan 7.3)
	if now - (lastWallBoostAt[player.UserId] or 0) < 10.0 then
		return
	end

	local char = player.Character
	local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
	if not root then
		return
	end

	for _, wb in (NavMarkersConfig.wallBoosts :: { any }) do
		if wb.boostId == boostId then
			local groundAnchor = Vector3.new(wb.xSt, 3.0, wb.zSt)
			if (Vector3.new(root.Position.X, 3.0, root.Position.Z) - groundAnchor).Magnitude <= 14.0 then
				lastWallBoostAt[player.UserId] = now

				-- Check if an ally bracer is standing within 8.5 studs for instant Two-Man Wall Boost!
				local hasAllyBracer = false
				for _, other in Players:GetPlayers() do
					if other ~= player and areAlliesForRelay(player.UserId, other) then
						local oChar = other.Character
						local oRoot = if oChar then oChar:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
						if oRoot and (oRoot.Position - root.Position).Magnitude <= 8.5 then
							hasAllyBracer = true
							other:SetAttribute("ShiftRelaySaves", (tonumber(other:GetAttribute("ShiftRelaySaves")) or 0) + 1)
							break
						end
					end
				end

				local targetPos = Vector3.new(wb.xSt, wb.ySt + 3.2, wb.zSt)
				root.CFrame = CFrame.new(targetPos)
				player:SetAttribute("ShiftRoofActions", (tonumber(player:GetAttribute("ShiftRoofActions")) or 0) + 2)
				OrderManager.grantSpeedBoost(player, if hasAllyBracer then 1.22 else 1.08, 2.2)
				OrderManager.sendFeedback(player, {
					kind = "WALL_BOOST",
					cashDelta = 0,
					titleZh = if hasAllyBracer then "雙人托上天台！" else "攀牆捷徑！",
					titleEn = if hasAllyBracer then "TWO-MAN WALL BOOST!" else "LEDGE VAULT!",
					multiplier = 1.0,
				})
			end
			break
		end
	end
end

local function unlatchTandemPair(pioneerUid: number)
	local pair = tandemByPioneer[pioneerUid]
	if not pair then
		return
	end
	tandemByPioneer[pioneerUid] = nil
	pioneerByAnchor[pair.anchorUserId] = nil

	local pioneer = Players:GetPlayerByUserId(pioneerUid)
	if pioneer then
		local stillCarrying = OrderManager.hasActiveTandemOrder(pioneer)
		pioneer:SetAttribute("TandemRole", if stillCarrying then "SOLO_PIONEER" else nil)
		pioneer:SetAttribute("TandemPartnerId", nil)
		OrderManager.setTandemPartner(pioneer, nil, stillCarrying)
	end

	local anchor = Players:GetPlayerByUserId(pair.anchorUserId)
	if anchor then
		anchor:SetAttribute("TandemRole", nil)
		anchor:SetAttribute("TandemPartnerId", nil)
	end
end

local function handleJoinTandem(anchor: Player, pioneerUidRaw: unknown)
	if anchor:GetAttribute("IsSpectator") == true then
		return
	end
	if pioneerByAnchor[anchor.UserId] or tandemByPioneer[anchor.UserId] then
		return
	end

	local aChar = anchor.Character
	local aRoot = if aChar then aChar:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
	if not aRoot then
		return
	end

	local targetPioneer: Player? = nil
	if pioneerUidRaw ~= nil then
		local validUid = RemoteSanitizer.toFiniteIntInRange(pioneerUidRaw, 1, 1e12)
		if not validUid then
			return
		end
		targetPioneer = Players:GetPlayerByUserId(validUid)
	else
		local bestD = 13.0
		for _, p in Players:GetPlayers() do
			if p ~= anchor and not tandemByPioneer[p.UserId] and OrderManager.hasActiveTandemOrder(p) then
				local pChar = p.Character
				local pRoot = if pChar then pChar:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
				if pRoot then
					local d = (pRoot.Position - aRoot.Position).Magnitude
					if d <= bestD then
						bestD = d
						targetPioneer = p
					end
				end
			end
		end
	end

	if not targetPioneer or targetPioneer == anchor or tandemByPioneer[targetPioneer.UserId] then
		return
	end
	if not OrderManager.hasActiveTandemOrder(targetPioneer) or not areAlliesForRelay(targetPioneer.UserId, anchor) then
		return
	end

	local pChar = targetPioneer.Character
	local pRoot = if pChar then pChar:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
	if not pRoot or (pRoot.Position - aRoot.Position).Magnitude > 13.5 then
		return
	end

	tandemByPioneer[targetPioneer.UserId] = {
		pioneerUserId = targetPioneer.UserId,
		anchorUserId = anchor.UserId,
		overstretchSecs = 0,
		lastSyncBoostAt = 0,
	}
	pioneerByAnchor[anchor.UserId] = targetPioneer.UserId

	targetPioneer:SetAttribute("TandemRole", "FRONT_PIONEER")
	targetPioneer:SetAttribute("TandemPartnerId", anchor.UserId)
	anchor:SetAttribute("TandemRole", "REAR_ANCHOR")
	anchor:SetAttribute("TandemPartnerId", targetPioneer.UserId)

	OrderManager.setTandemPartner(targetPioneer, anchor.UserId, false)
	OrderManager.grantSpeedBoost(targetPioneer, Constants.TANDEM_SYNC_SPRINT_MULT, 2.5)
	OrderManager.grantSpeedBoost(anchor, Constants.TANDEM_SYNC_SPRINT_MULT, 2.5)
end

local function handleTandemSyncSprint(player: Player)
	local pUid = pioneerByAnchor[player.UserId] or (if tandemByPioneer[player.UserId] then player.UserId else nil)
	if not pUid then
		return
	end
	local pair = tandemByPioneer[pUid]
	if not pair then
		return
	end
	local now = os.clock()
	if now - pair.lastSyncBoostAt < 2.2 then
		return
	end

	local pioneer = Players:GetPlayerByUserId(pair.pioneerUserId)
	local anchor = Players:GetPlayerByUserId(pair.anchorUserId)
	if not pioneer or not anchor then
		return
	end
	local pRoot = if pioneer.Character then pioneer.Character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
	local aRoot = if anchor.Character then anchor.Character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
	if pRoot and aRoot and (pRoot.Position - aRoot.Position).Magnitude <= 9.5 then
		pair.lastSyncBoostAt = now
		OrderManager.grantSpeedBoost(pioneer, Constants.TANDEM_SYNC_SPRINT_MULT, 2.4)
		OrderManager.grantSpeedBoost(anchor, Constants.TANDEM_SYNC_SPRINT_MULT, 2.4)
	end
end

function RelayAndTandemService.resetForShift()
	for pid in activeParcels do
		destroyParcel(pid)
	end
	for pUid in tandemByPioneer do
		unlatchTandemPair(pUid)
	end
	for _, p in Players:GetPlayers() do
		p:SetAttribute("TandemRole", nil)
		p:SetAttribute("TandemPartnerId", nil)
		p:SetAttribute("UmbrellaOpen", false)
		p:SetAttribute("InDryUmbrellaCone", false)
	end
	broadcastParcels()
end

function RelayAndTandemService.init(remotesFolder: Folder)
	parcelsFolder = Instance.new("Folder")
	parcelsFolder.Name = "AirborneAndDroppedParcels"
	parcelsFolder.Parent = workspace

	OrderManager.setDisconnectDropHook(RelayAndTandemService.handleDisconnectedPlayerOrders)

	local shell = workspace:FindFirstChild("CollisionShell")
	if shell then
		shellRayParams.FilterDescendantsInstances = { shell }
	else
		task.spawn(function()
			local streamedShell = workspace:WaitForChild("CollisionShell", 15)
			if streamedShell then
				shellRayParams.FilterDescendantsInstances = { streamedShell }
			end
		end)
	end

	local function makeRemote(name: string): RemoteEvent
		local r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = remotesFolder
		return r
	end

	syncAirborneRemote = makeRemote("SyncAirborneParcels")
	throwRelayRemote = makeRemote("ThrowRelayParcel")
	catchParcelRemote = makeRemote("CatchAirborneParcel")
	useWallBoostRemote = makeRemote("UseWallBoost")
	toggleUmbrellaRemote = makeRemote("ToggleUmbrella")
	joinTandemRemote = makeRemote("JoinTandem")
	tandemSyncRemote = makeRemote("TandemSyncSprint")

	throwRelayRemote.OnServerEvent:Connect(handleThrowRelayParcel)
	catchParcelRemote.OnServerEvent:Connect(handleCatchAirborneParcel)
	useWallBoostRemote.OnServerEvent:Connect(handleUseWallBoost)
	joinTandemRemote.OnServerEvent:Connect(handleJoinTandem)
	tandemSyncRemote.OnServerEvent:Connect(handleTandemSyncSprint)

	toggleUmbrellaRemote.OnServerEvent:Connect(function(player: Player)
		local currentlyOpen = player:GetAttribute("UmbrellaOpen") == true
		if currentlyOpen then
			player:SetAttribute("UmbrellaOpen", false)
		elseif OrderManager.getPlayerFreeSlots(player) >= 1 then
			player:SetAttribute("UmbrellaOpen", true)
		end
	end)

	-- Hydrate World Wall-Boost Visual Markers on the 12 Ledge Shortcuts
	local boostsFolder = Instance.new("Folder")
	boostsFolder.Name = "WallBoostPads"
	boostsFolder.Parent = workspace
	for _, wb in (NavMarkersConfig.wallBoosts :: { any }) do
		local pad = Instance.new("Part")
		pad.Name = wb.boostId
		pad.Size = Vector3.new(4.2, 0.35, 4.2)
		pad.Position = Vector3.new(wb.xSt, 0.2, wb.zSt)
		pad.Anchored = true
		pad.CanCollide = false
		pad.CanQuery = false
		pad.CanTouch = false
		pad.Material = Enum.Material.Neon
		pad.Color = Constants.UI.AmberTube
		pad.Transparency = 0.45
		pad.Parent = boostsFolder
	end

	Players.PlayerRemoving:Connect(function(player: Player)
		lastWallBoostAt[player.UserId] = nil
		lastThrowAt[player.UserId] = nil
		if tandemByPioneer[player.UserId] then
			unlatchTandemPair(player.UserId)
		end
		local pUid = pioneerByAnchor[player.UserId]
		if pUid then
			unlatchTandemPair(pUid)
		end
	end)

	-- 10 Hz Simulation Loop: Airborne Arcs, Auto-Catch, VIP Timers, 6-Stud Shared Umbrella & Tandem Elastic Links
	task.spawn(function()
		local DT = 0.1
		local tickCount = 0
		while true do
			task.wait(DT)
			tickCount += 1
			local nowSrv = workspace:GetServerTimeNow()
			local parcelsDirty = false

			-- 1. Update Airborne & Ground-Dropped Parcels
			for pid, entry in activeParcels do
				local dto = entry.dto
				dto.order.remainingSecs -= DT
				if dto.order.remainingSecs <= 0 then
					destroyParcel(pid)
					parcelsDirty = true
					continue
				end

				if dto.state == "RELAY_LOB" or dto.state == "FUMBLE_AIR" then
					local dur = math.max(0.1, dto.landsAtServer - dto.spawnedAtServer)
					local alpha = (nowSrv - dto.spawnedAtServer) / dur

					if alpha >= 1.0 then
						local prevRemaining = dto.order.remainingSecs
						dto.state = "GROUND_DROPPED"
						dto.currentPos = dto.landingPos
						-- Fragile drop penalty (-4s) when an uncaught parcel hits concrete (refunded if lag-comp saved!)
						dto.order.remainingSecs = math.max(2.0, prevRemaining - 4.0)
						entry.landedOnGroundAtServer = nowSrv
						entry.fragileDockedSecs = math.max(0.0, prevRemaining - dto.order.remainingSecs)
						entry.part.Position = dto.landingPos
						if entry.statusLabel then
							entry.statusLabel.Text = if dto.order.tier == "vip"
								then `★1.5秒後可搶 · {dto.order.titleZh}`
								else `📦執返 [E] · {dto.order.titleZh}`
						end
						parcelsDirty = true
					else
						dto.currentPos = evalParabolicPos(dto.originPos, dto.landingPos, entry.apexHeight, alpha)
						entry.part.Position = dto.currentPos

						-- Friendly Relay Lob Auto-Catch within 6.5 studs during second half of arc!
						if dto.state == "RELAY_LOB" and alpha >= 0.35 then
							for _, cand in Players:GetPlayers() do
								if cand.UserId ~= dto.ownerUserId and areAlliesForRelay(dto.ownerUserId, cand, entry.ownerTeamName) then
									local cRoot = if cand.Character
										then cand.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
										else nil
									if cRoot and (cRoot.Position - dto.currentPos).Magnitude <= 6.5 then
										if tryAwardParcelToRunner(cand, entry) then
											parcelsDirty = false
											break
										end
									end
								end
							end
						end
					end
				elseif dto.state == "GROUND_DROPPED" then
					if
						dto.order.tier == "vip"
						and nowSrv >= dto.vipStealableAtServer
						and entry.statusLabel
						and not string.find(entry.statusLabel.Text, "公開爭奪")
					then
						entry.statusLabel.Text = `★公開爭奪 [E] 截單 · {dto.order.titleZh}`
						entry.statusLabel.TextColor3 = Color3.fromHex("#ffe066")
						parcelsDirty = true
					end
				end
			end

			if parcelsDirty or (next(activeParcels) ~= nil and tickCount % 3 == 0) then
				broadcastParcels()
			end

			-- 2. 6-Stud Shared Monsoon Umbrella & Waxed Rain Poncho Dry Cone
			local umbrellaEmitters: { { owner: Player, pos: Vector3 } } = {}
			for _, p in Players:GetPlayers() do
				if p:GetAttribute("UmbrellaOpen") == true and OrderManager.getPlayerFreeSlots(p) == 0 then
					p:SetAttribute("UmbrellaOpen", false)
				end
				local ponchoUntil = tonumber(p:GetAttribute("RainPonchoUntil")) or 0
				local hasCanopy = (p:GetAttribute("UmbrellaOpen") == true) or (nowSrv < ponchoUntil)
				local pRoot = if p.Character then p.Character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
				if hasCanopy and pRoot then
					table.insert(umbrellaEmitters, { owner = p, pos = pRoot.Position })
				end
			end

			for _, p in Players:GetPlayers() do
				local pRoot = if p.Character then p.Character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
				local shelteredByAlly = false
				if pRoot then
					for _, em in umbrellaEmitters do
						if
							areAlliesForRelay(em.owner.UserId, p)
							and (em.pos - pRoot.Position).Magnitude <= Constants.SHARED_UMBRELLA_RADIUS_STUDS
						then
							shelteredByAlly = true
							if em.owner ~= p and ReplicatedStorage:GetAttribute("IsRaining") == true then
								ProfileAndShopService.awardMilestoneBadge(em.owner, "SharedUmbrellaAlly")
							end
							break
						end
					end
				end
				local wasInCone = p:GetAttribute("InDryUmbrellaCone") == true
				if wasInCone ~= shelteredByAlly then
					p:SetAttribute("InDryUmbrellaCone", shelteredByAlly)
					OrderManager.refreshWalkSpeed(p)
				end
			end

			-- 3. Heavy Tandem Lifecycle & Ping-Aware 14-Stud Elastic Tether Validation (Zero Physics Fling!)
			for _, p in Players:GetPlayers() do
				local hasTandem = OrderManager.hasActiveTandemOrder(p)
				local pair = tandemByPioneer[p.UserId]
				if hasTandem and not pair then
					if p:GetAttribute("TandemRole") ~= "SOLO_PIONEER" then
						p:SetAttribute("TandemRole", "SOLO_PIONEER")
						OrderManager.setTandemPartner(p, nil, true)
					end
				elseif not hasTandem and pair then
					unlatchTandemPair(p.UserId)
				elseif not hasTandem and p:GetAttribute("TandemRole") == "SOLO_PIONEER" then
					p:SetAttribute("TandemRole", nil)
					OrderManager.setTandemPartner(p, nil, false)
				end
			end

			for pUid, pair in tandemByPioneer do
				local pioneer = Players:GetPlayerByUserId(pair.pioneerUserId)
				local anchor = Players:GetPlayerByUserId(pair.anchorUserId)
				local pRoot = if pioneer and pioneer.Character
					then pioneer.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
					else nil
				local aRoot = if anchor and anchor.Character
					then anchor.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
					else nil

				if not pRoot or not aRoot then
					unlatchTandemPair(pUid)
				else
					local dist = (pRoot.Position - aRoot.Position).Magnitude
					-- Task P6.1: Add bounded RTT corner-turn jitter cushion (up to +2.1st at 250ms RTT)
					local combinedPing = math.clamp(getPlayerPingSecs(pioneer) + getPlayerPingSecs(anchor), 0, 0.35)
					local pingBreakThreshold = 14.0 + combinedPing * 6.0
					if dist > pingBreakThreshold then
						pair.overstretchSecs += DT
						if pair.overstretchSecs >= 1.2 then
							unlatchTandemPair(pUid)
						end
					else
						pair.overstretchSecs = math.max(0.0, pair.overstretchSecs - DT * 2.0)
						-- Auto cadence bonus when moving closely in aligned direction
						if dist <= 7.8 then
							local v1 = pRoot.AssemblyLinearVelocity
							local v2 = aRoot.AssemblyLinearVelocity
							if v1.Magnitude > 10 and v2.Magnitude > 10 and v1.Unit:Dot(v2.Unit) > 0.70 then
								handleTandemSyncSprint(anchor :: Player)
							end
						end
					end
				end
			end
		end
	end)
end

return table.freeze(RelayAndTandemService)
