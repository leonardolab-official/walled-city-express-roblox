--!strict
-- Phase 2B Architectural Stone-on-Soot 3D Rotating `ViewportFrame` Radar (`#map-dock`)
-- Upgraded with:
--   - Live Human & AI Courier Rival Pips + Top-Earner Leader Beacon
--   - 60s Hot-Street Rush Sector Highlight Plate
--   - Exact HTML `delivery.json` Stone-on-Soot Palette (#090807, #3d342b, #c4b8a6, #ffc56a, #3dff88)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))
local ZonesConfig = require(Shared:WaitForChild("Config"):WaitForChild("ZonesConfig"))
local NavMarkersConfig = require(Shared:WaitForChild("Config"):WaitForChild("NavMarkersConfig"))

local GuidanceController = require(script.Parent:WaitForChild("GuidanceController"))

local ArchitecturalRadar = {}

local MAP_SCALE = 0.12
local MAX_ROUTE_SEGMENTS = 18
local MAX_RIVAL_PIPS = 8

local latestStandings: { Types.RivalLeaderboardEntryDTO } = {}
local activeRushSector = "Sector_03"

function ArchitecturalRadar.setStandings(standings: { Types.RivalLeaderboardEntryDTO })
	latestStandings = standings
end

function ArchitecturalRadar.setRushSector(sectorId: string)
	activeRushSector = sectorId
end

local function sectorBoundsStuds(sectorId: string): (Vector3, Vector3)
	local idx = tonumber(string.match(sectorId, "%d+")) or 3
	local zeroIdx = math.clamp(idx - 1, 0, 11)
	local col = zeroIdx % 4
	local row = math.floor(zeroIdx / 4)
	local cellW = ZonesConfig.siteWidthStuds / 4.0
	local cellD = ZonesConfig.siteDepthStuds / 3.0
	local center = Vector3.new((col + 0.5) * cellW, 0.2, (row + 0.5) * cellD)
	local size = Vector3.new(cellW, 0.25, cellD)
	return center, size
end

function ArchitecturalRadar.mount(radarFrame: Frame, compassLabel: TextLabel)
	local UI = Constants.UI

	local vpf = Instance.new("ViewportFrame")
	vpf.Name = "StoneOnSootViewport"
	vpf.Size = UDim2.new(1, -6, 1, -6)
	vpf.Position = UDim2.fromOffset(3, 3)
	vpf.BackgroundColor3 = UI.RadarPitchBg
	vpf.BackgroundTransparency = 0
	vpf.BorderSizePixel = 0
	vpf.Ambient = Color3.fromRGB(215, 210, 200)
	vpf.LightColor = Color3.fromRGB(255, 248, 235)
	vpf.LightDirection = Vector3.new(-0.3, -1, -0.4)
	vpf.Parent = radarFrame

	compassLabel.ZIndex = 5

	local worldModel = Instance.new("WorldModel")
	worldModel.Parent = vpf

	-- 1. Lot Baseplate (#3d342b)
	local siteW = ZonesConfig.siteWidthStuds * MAP_SCALE
	local siteD = ZonesConfig.siteDepthStuds * MAP_SCALE
	local lotPlate = Instance.new("Part")
	lotPlate.Name = "LotPlate"
	lotPlate.Anchored = true
	lotPlate.Size = Vector3.new(siteW, 0.2, siteD)
	lotPlate.Position = Vector3.new(siteW * 0.5, -0.1, siteD * 0.5)
	lotPlate.Color = UI.RadarLotPlate
	lotPlate.Material = Enum.Material.SmoothPlastic
	lotPlate.Parent = worldModel

	-- 1b. 60s Hot-Street Rush Sector Highlight Pad
	local rushPad = Instance.new("Part")
	rushPad.Name = "RushSectorGlow"
	rushPad.Anchored = true
	rushPad.Color = UI.AmberHalo
	rushPad.Material = Enum.Material.Neon
	rushPad.Transparency = 0.72
	rushPad.Parent = worldModel

	-- 2. All 289 Tenement Massings (#c4b8a6 warm architectural stone)
	for _, lot in (ZonesConfig.lots :: { any }) do
		local blk = Instance.new("Part")
		blk.Anchored = true
		local sx = math.max(0.2, lot.wSt * MAP_SCALE - 0.06)
		local sy = math.max(0.4, lot.hSt * MAP_SCALE * 0.32)
		local sz = math.max(0.2, lot.dSt * MAP_SCALE - 0.06)
		blk.Size = Vector3.new(sx, sy, sz)
		blk.Position = Vector3.new(
			(lot.xSt + lot.wSt * 0.5) * MAP_SCALE,
			sy * 0.5,
			(lot.zSt + lot.dSt * 0.5) * MAP_SCALE
		)
		blk.Color = UI.RadarStoneMass
		blk.Material = Enum.Material.SmoothPlastic
		blk.Parent = worldModel
	end

	-- 3. 42 Rooftop Skybridges (#ffc56a Warm Amber-Gold)
	for _, br in (NavMarkersConfig.skybridges :: { any }) do
		local pA = Vector3.new(br.axSt * MAP_SCALE, 4.4, br.azSt * MAP_SCALE)
		local pB = Vector3.new(br.bxSt * MAP_SCALE, 4.4, br.bzSt * MAP_SCALE)
		local len = (pB - pA).Magnitude
		if len > 0.1 then
			local plank = Instance.new("Part")
			plank.Anchored = true
			plank.Size = Vector3.new(0.45, 0.18, len)
			plank.CFrame = CFrame.lookAt((pA + pB) * 0.5, pB)
			plank.Color = UI.AmberTube
			plank.Material = Enum.Material.Neon
			plank.Parent = worldModel
		end
	end

	-- 4. Dynamic Player Pip (#ffc56a), Rival Pips & Target Destination Pin
	local playerPip = Instance.new("Part")
	playerPip.Name = "PlayerPip"
	playerPip.Anchored = true
	playerPip.Size = Vector3.new(1.3, 0.8, 1.9)
	playerPip.Color = UI.AmberTube
	playerPip.Material = Enum.Material.Neon
	playerPip.Parent = worldModel

	local targetPip = Instance.new("Part")
	targetPip.Name = "TargetPip"
	targetPip.Shape = Enum.PartType.Cylinder
	targetPip.Anchored = true
	targetPip.Size = Vector3.new(1.2, 2.2, 2.2)
	targetPip.Color = UI.JadeTube
	targetPip.Material = Enum.Material.Neon
	targetPip.Parent = worldModel

	local rivalPips: { Part } = table.create(MAX_RIVAL_PIPS)
	for i = 1, MAX_RIVAL_PIPS do
		local rp = Instance.new("Part")
		rp.Name = `RivalPip_{i}`
		rp.Shape = Enum.PartType.Ball
		rp.Anchored = true
		rp.Size = Vector3.new(1.5, 1.5, 1.5)
		rp.Color = UI.VermilionTube
		rp.Material = Enum.Material.Neon
		rp.Transparency = 1.0
		rp.Parent = worldModel
		table.insert(rivalPips, rp)
	end

	-- 5. Pooled 3D Neon A* Route Strips (#3dff88 Jade Argon)
	local routePool: { Part } = table.create(MAX_ROUTE_SEGMENTS)
	for i = 1, MAX_ROUTE_SEGMENTS do
		local seg = Instance.new("Part")
		seg.Name = `RouteSeg_{i}`
		seg.Anchored = true
		seg.Size = Vector3.new(0.55, 0.25, 1.0)
		seg.Color = UI.JadeTube
		seg.Material = Enum.Material.Neon
		seg.Transparency = 1.0
		seg.Parent = worldModel
		table.insert(routePool, seg)
	end

	local cam = Instance.new("Camera")
	cam.FieldOfView = 12
	cam.Parent = vpf
	vpf.CurrentCamera = cam

	local localPlayer = Players.LocalPlayer
	local accum = 0

	RunService.Heartbeat:Connect(function(dt: number)
		accum += dt
		if accum < 0.1 then
			return
		end
		accum = 0

		local char = localPlayer.Character
		local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
		if not root then
			return
		end

		-- Update Rush Sector Glow Pad
		local rCenter, rSize = sectorBoundsStuds(activeRushSector)
		rushPad.Size = Vector3.new(rSize.X * MAP_SCALE, 0.22, rSize.Z * MAP_SCALE)
		rushPad.Position = Vector3.new(rCenter.X * MAP_SCALE, 0.08, rCenter.Z * MAP_SCALE)

		local worldCam = workspace.CurrentCamera
		local look = if worldCam then worldCam.CFrame.LookVector else root.CFrame.LookVector
		local yaw = math.atan2(-look.X, -look.Z)

		local px = root.Position.X * MAP_SCALE
		local pz = root.Position.Z * MAP_SCALE
		local focus = Vector3.new(px, 4.8, pz)

		playerPip.CFrame = CFrame.new(focus) * CFrame.Angles(0, yaw, 0)

		local camHeight = 148.0
		cam.CFrame = CFrame.new(focus + Vector3.new(0, camHeight, 0))
			* CFrame.Angles(math.rad(-90), 0, 0)
			* CFrame.Angles(0, 0, -yaw)

		local nAngle = -yaw - math.pi * 0.5
		local rimR = 68
		compassLabel.Position = UDim2.new(
			0.5,
			math.round(math.cos(nAngle) * rimR) - 10,
			0.5,
			math.round(math.sin(nAngle) * rimR) - 9
		)

		-- Render Rival & AI Courier Pips (Rank #1 leader or Tall-Poppy Leader Heat `👑` glows pulsing Gold!)
		local myId = `P_{localPlayer.UserId}`
		local pulse = 1.85 + 0.30 * math.sin(os.clock() * 6.5)
		local pipUsed = 0
		for rankIdx, entry in latestStandings do
			if entry.id ~= myId and entry.worldPos and pipUsed < MAX_RIVAL_PIPS then
				pipUsed += 1
				local pip = rivalPips[pipUsed]
				pip.Transparency = 0.05
				if (rankIdx == 1 and entry.cash > 0) or entry.hasLeaderHeat == true then
					pip.Color = Color3.fromHex("#ffe066") -- Crown / Tall-Poppy Heat Pin
					pip.Size = Vector3.new(pulse, pulse, pulse)
				elseif localPlayer.Team and entry.teamName == localPlayer.Team.Name then
					pip.Color = UI.JadeTube
					pip.Size = Vector3.new(1.4, 1.4, 1.4)
				else
					pip.Color = UI.VermilionTube
					pip.Size = Vector3.new(1.4, 1.4, 1.4)
				end
				pip.Position = Vector3.new(entry.worldPos.X * MAP_SCALE, 5.0, entry.worldPos.Z * MAP_SCALE)
			end
		end
		for i = pipUsed + 1, MAX_RIVAL_PIPS do
			rivalPips[i].Transparency = 1.0
		end

		-- Update A* Route Segments & Destination Pin
		local gState = GuidanceController.getState()
		if gState.hasTarget then
			targetPip.Transparency = 0.05
			targetPip.Color = gState.accentColor
			targetPip.CFrame = CFrame.new(
				gState.targetPos.X * MAP_SCALE,
				5.1,
				gState.targetPos.Z * MAP_SCALE
			) * CFrame.Angles(0, 0, math.rad(90))

			local pts = gState.waypoints
			local prev = Vector3.new(px, 4.6, pz)
			local segUsed = 0
			for i = 1, math.min(#pts, MAX_ROUTE_SEGMENTS) do
				local nxt = Vector3.new(pts[i].X * MAP_SCALE, 4.6, pts[i].Z * MAP_SCALE)
				local span = (nxt - prev)
				local flatLen = Vector3.new(span.X, 0, span.Z).Magnitude
				if flatLen > 0.15 then
					segUsed += 1
					local seg = routePool[segUsed]
					seg.Color = gState.accentColor
					seg.Transparency = 0.1
					seg.Size = Vector3.new(0.55, 0.25, flatLen)
					seg.CFrame = CFrame.lookAt((prev + nxt) * 0.5, nxt)
					prev = nxt
				end
			end
			for i = segUsed + 1, MAX_ROUTE_SEGMENTS do
				routePool[i].Transparency = 1.0
			end
		else
			targetPip.Transparency = 1.0
			for i = 1, MAX_ROUTE_SEGMENTS do
				routePool[i].Transparency = 1.0
			end
		end
	end)
end

return table.freeze(ArchitecturalRadar)
