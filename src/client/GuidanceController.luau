--!strict
-- Phase 1B 6.6 Hz 3D Neon A* Guidance Controller & Personal Dropoff Beacon
-- Queries NavGraphPathfinder (< 0.2 ms) toward most urgent active dropoff (or nearest open slip).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))
local NavGraphPathfinder = require(Shared:WaitForChild("NavGraphPathfinder"))

local GuidanceController = {}

export type GuidanceState = {
	hasTarget: boolean,
	isDropoff: boolean,
	labelText: string,
	distanceMeters: number,
	elevationTag: string, -- "▲▲ 天台 ROOF" | "▼▼ 落街 STREET" | ""
	accentColor: Color3,
	targetPos: Vector3,
	waypoints: { Vector3 },
}

local TIER_COLORS: { [Types.OrderTier]: Color3 } = {
	green = Constants.UI.JadeTube,
	yellow = Constants.UI.AmberTube,
	red = Constants.UI.VermilionTube,
	vip = Color3.fromHex("#ffe066"),
	tandem = Color3.fromHex("#4ef2ff"),
}

local latestWorldSlips: { Types.WorldSlipDTO } = {}
local latestActiveOrders: { Types.ActiveOrderDTO } = {}

local currentState: GuidanceState = {
	hasTarget = false,
	isDropoff = false,
	labelText = "搵舖頭接單 · FIND OPEN SHOP",
	distanceMeters = 0,
	elevationTag = "",
	accentColor = Constants.UI.AmberTube,
	targetPos = Vector3.zero,
	waypoints = {},
}

local arrowPart: Part? = nil
local dropoffPillar: Part? = nil
local currentArrowDir = Vector3.zAxis

local function ensureVisuals()
	if not arrowPart then
		local p = Instance.new("Part")
		p.Name = "LocalGuidanceChevron"
		p.Size = Vector3.new(1.3, 0.32, 2.2)
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Color = Constants.UI.AmberTube
		p.Transparency = 0.12
		p.Parent = workspace
		arrowPart = p
	end

	if not dropoffPillar then
		local col = Instance.new("Part")
		col.Name = "LocalDropoffBeacon"
		col.Shape = Enum.PartType.Cylinder
		col.Size = Vector3.new(26.0, 5.0, 5.0)
		col.Anchored = true
		col.CanCollide = false
		col.CanQuery = false
		col.CanTouch = false
		col.CastShadow = false
		col.Material = Enum.Material.Neon
		col.Color = Constants.UI.JadeTube
		col.Transparency = 1.0
		col.Parent = workspace
		dropoffPillar = col
	end
end

function GuidanceController.setWorldSlips(slips: { Types.WorldSlipDTO })
	latestWorldSlips = slips
end

function GuidanceController.setActiveOrders(orders: { Types.ActiveOrderDTO })
	latestActiveOrders = orders
end

function GuidanceController.getState(): GuidanceState
	return currentState
end

function GuidanceController.init()
	ensureVisuals()
	local localPlayer = Players.LocalPlayer

	-- 6.6 Hz A* Pathing Loop (every 0.15s)
	task.spawn(function()
		while true do
			task.wait(0.15)
			local char = localPlayer.Character
			local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
			if not root then
				continue
			end

			local myPos = root.Position
			if #latestActiveOrders > 0 then
				-- Guide to most urgent active order (lowest remainingSecs)
				local urgent = latestActiveOrders[1]
				for i = 2, #latestActiveOrders do
					if latestActiveOrders[i].remainingSecs < urgent.remainingSecs then
						urgent = latestActiveOrders[i]
					end
				end

				local path = NavGraphPathfinder.findPath(myPos, urgent.dropoffPos, false)
				local distStuds = if path.reachable then path.totalCostStuds else (urgent.dropoffPos - myPos).Magnitude
				local dy = urgent.dropoffPos.Y - myPos.Y
				local elev = if dy > 22 then "▲▲ 天台 ROOF" elseif dy < -22 then "▼▼ 落街 STREET" else ""
				local col = if urgent.remainingSecs <= 10
					then Constants.UI.VermilionTube
					else (TIER_COLORS[urgent.tier] or Constants.UI.JadeTube)

				currentArrowDir = path.nextDirection
				currentState = {
					hasTarget = true,
					isDropoff = true,
					labelText = `送往 · {urgent.titleZh}`,
					distanceMeters = math.max(1, math.round(distStuds / Constants.STUDS_PER_METER)),
					elevationTag = elev,
					accentColor = col,
					targetPos = urgent.dropoffPos,
					waypoints = path.waypoints,
				}

				if dropoffPillar then
					dropoffPillar.Color = col
					dropoffPillar.Transparency = 0.68
					dropoffPillar.CFrame = CFrame.new(urgent.dropoffPos + Vector3.new(0, 13, 0))
						* CFrame.Angles(0, 0, math.rad(90))
				end
			elseif #latestWorldSlips > 0 then
				-- Guide Rookie / Empty-handed courier to nearest open shop slip
				local nearest = latestWorldSlips[1]
				local bestD = (nearest.pickupPos - myPos).Magnitude
				for i = 2, #latestWorldSlips do
					local d = (latestWorldSlips[i].pickupPos - myPos).Magnitude
					if d < bestD then
						bestD = d
						nearest = latestWorldSlips[i]
					end
				end

				local path = NavGraphPathfinder.findPath(myPos, nearest.pickupPos, false)
				local distStuds = if path.reachable then path.totalCostStuds else bestD
				local col = TIER_COLORS[nearest.tier] or Constants.UI.AmberTube

				currentArrowDir = path.nextDirection
				currentState = {
					hasTarget = true,
					isDropoff = false,
					labelText = `接單 · {nearest.titleZh} (${nearest.baseFare})`,
					distanceMeters = math.max(1, math.round(distStuds / Constants.STUDS_PER_METER)),
					elevationTag = "",
					accentColor = col,
					targetPos = nearest.pickupPos,
					waypoints = path.waypoints,
				}

				if dropoffPillar then
					dropoffPillar.Transparency = 1.0
				end
			else
				currentState = {
					hasTarget = false,
					isDropoff = false,
					labelText = "候單中 · WAITING FOR ORDERS",
					distanceMeters = 0,
					elevationTag = "",
					accentColor = Constants.UI.AmberTube,
					targetPos = Vector3.zero,
					waypoints = {},
				}
				if dropoffPillar then
					dropoffPillar.Transparency = 1.0
				end
			end
		end
	end)

	-- Smooth 60 FPS visual chevron interpolation above courier (+ 3.0s Crooked-Sign / Megaphone jitter)
	RunService.RenderStepped:Connect(function(dt: number)
		local arrow = arrowPart
		if not arrow then
			return
		end
		local char = localPlayer.Character
		local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
		if not root or not currentState.hasTarget then
			arrow.Transparency = 1.0
			return
		end

		local scrambledUntil = tonumber(localPlayer:GetAttribute("NavScrambledUntil")) or 0
		local isScrambled = workspace:GetServerTimeNow() < scrambledUntil

		local flatArrow = Vector3.new(currentArrowDir.X, 0, currentArrowDir.Z)
		local baseDir = if flatArrow.Magnitude > 0.01 then flatArrow.Unit else Vector3.zAxis
		local effectiveDir = baseDir
		if isScrambled then
			local wobbleSign = if math.sin(os.clock() * 7.5) >= 0 then 1 else -1
			local yawOffset = math.rad(110 * wobbleSign)
			effectiveDir = (CFrame.Angles(0, yawOffset, 0) * baseDir).Unit
			arrow.Color = Constants.UI.VermilionTube
		else
			arrow.Color = currentState.accentColor
		end

		arrow.Transparency = 0.12
		local anchor = root.Position + Vector3.new(0, 4.9, 0) + effectiveDir * 2.2
		local targetCf = CFrame.lookAt(anchor, anchor + effectiveDir)
		arrow.CFrame = arrow.CFrame:Lerp(targetCf, math.clamp(dt * 14.0, 0, 1))
	end)
end

return table.freeze(GuidanceController)
