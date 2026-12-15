--!strict
-- Phase 1B Architectural Stone-on-Soot 3D Rotating `ViewportFrame` Radar (`#map-dock`)
-- Uses the exact HTML `delivery.json` architectural palette (#090807 ground, #3d342b lot plate,
-- #c4b8a6 warm stone blocks, #ffc56a roof skybridges, #3dff88 Jade Argon A* route tubes, zero Fog-of-War).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local ZonesConfig = require(Shared:WaitForChild("Config"):WaitForChild("ZonesConfig"))
local NavMarkersConfig = require(Shared:WaitForChild("Config"):WaitForChild("NavMarkersConfig"))

local GuidanceController = require(script.Parent:WaitForChild("GuidanceController"))

local ArchitecturalRadar = {}

local MAP_SCALE = 0.12 -- Scales 735x420 stud world cleanly into miniature ViewportFrame space
local MAX_ROUTE_SEGMENTS = 18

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

	-- 4. Dynamic Player Pip (#ffc56a) & Target Destination Pin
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
	cam.FieldOfView = 12 -- Narrow orthographic-like architectural projection
	cam.Parent = vpf
	vpf.CurrentCamera = cam

	local localPlayer = Players.LocalPlayer
	local accum = 0

	-- Throttled 10 Hz Radar Update for 60 FPS mobile budget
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

		local worldCam = workspace.CurrentCamera
		local look = if worldCam then worldCam.CFrame.LookVector else root.CFrame.LookVector
		local yaw = math.atan2(-look.X, -look.Z)

		local px = root.Position.X * MAP_SCALE
		local pz = root.Position.Z * MAP_SCALE
		local focus = Vector3.new(px, 4.8, pz)

		playerPip.CFrame = CFrame.new(focus) * CFrame.Angles(0, yaw, 0)

		-- Top-down narrow-FOV camera rotating smoothly with player camera yaw
		local camHeight = 148.0
		cam.CFrame = CFrame.new(focus + Vector3.new(0, camHeight, 0))
			* CFrame.Angles(math.rad(-90), 0, 0)
			* CFrame.Angles(0, 0, -yaw)

		-- Orbit North indicator around radar rim
		local nAngle = -yaw - math.pi * 0.5
		local rimR = 68
		compassLabel.Position = UDim2.new(
			0.5,
			math.round(math.cos(nAngle) * rimR) - 10,
			0.5,
			math.round(math.sin(nAngle) * rimR) - 9
		)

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
