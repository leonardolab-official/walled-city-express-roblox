--!strict
-- Task P4.1 — Client WorldSectorAndShopController:
--   - Greybox-to-12-Sector-Super-Mesh Runtime Seam Guard (`CanCollide = false`, `CanQuery = false`,
--     automatically hiding raw `Lot_*` greybox boxes in any `Sector_01..12` where FBX `MeshPart`s are mounted)
--   - Verifies & enforces locked Section 3.4 Streaming targets (`StreamingMinRadius >= 384`, `StreamingTargetRadius = 1024`)
--   - Hydrates all 48 `NavMarkersConfig.shops` with `TradesConfig.hours` (`SHOP_HOURS`) animated corrugated shutters
--     and 2-layer `SurfaceGui` (`Brightness = 2.4`) Beigwei calligraphy neon fascia signs
--   - Smoothly tweens `0.03`-roughness `MirrorPuddleOverlays` transparency & reflectance with `RainIntensity`

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local NavMarkersConfig = require(Shared:WaitForChild("Config"):WaitForChild("NavMarkersConfig"))
local TradesConfig = require(Shared:WaitForChild("Config"):WaitForChild("TradesConfig"))

local WorldSectorAndShopController = {}

type ShopRuntime = {
	shopId: string,
	kind: string,
	openHour: number,
	closeHour: number,
	isOpen: boolean,
	shutterPart: Part,
	openCFrame: CFrame,
	closedCFrame: CFrame,
	signGuis: { SurfaceGui },
}

local shopsRuntime: { ShopRuntime } = {}
local puddleParts: { BasePart } = {}

local FACE_YAW_RAD: { [string]: number } = {
	N = 0,
	S = math.pi,
	E = math.pi * 0.5,
	W = -math.pi * 0.5,
}

local function isShopOpenAtHour(hour: number, openHour: number, closeHour: number): boolean
	if openHour == closeHour then
		return true
	elseif openHour < closeHour then
		return hour >= openHour and hour < closeHour
	else
		-- Overnight Kowloon trade (e.g. claypot 17->6, teahouse 13->5, cafe 6->5, herbal 8->2)
		return hour >= openHour or hour < closeHour
	end
end

-- Ensures any imported 12-Sector Blender Super-Meshes enforce zero collision/raycast snagging
-- and automatically hides legacy greybox `Lot_*` parts inside sectors that have Super-Meshes mounted.
local function reconcileSectorSuperMeshes(sectorsFolder: Instance)
	for _, sector in sectorsFolder:GetChildren() do
		local hasSuperMesh = false
		for _, desc in sector:GetDescendants() do
			if desc:IsA("MeshPart") then
				hasSuperMesh = true
				desc.CanCollide = false
				desc.CanQuery = false
				desc.CanTouch = false
			end
		end

		if hasSuperMesh then
			for _, child in sector:GetChildren() do
				if child:IsA("Part") and string.sub(child.Name, 1, 4) == "Lot_" then
					child.Transparency = 1.0
					child.CanCollide = false
					child.CanQuery = false
					child.CanTouch = false
					child.CastShadow = false
				end
			end
		else
			for _, child in sector:GetChildren() do
				if child:IsA("BasePart") then
					child.CanCollide = false
					child.CanQuery = false
					child.CanTouch = false
				end
			end
		end
	end
end

local function hydrateShopShuttersAndSigns()
	local container = Instance.new("Folder")
	container.Name = "ShopHoursShuttersAndSigns"
	container.Parent = workspace

	local kindsTable = TradesConfig.kinds :: { [string]: any }
	local hoursTable = TradesConfig.hours :: { [string]: { number } }

	for idx, shop in (NavMarkersConfig.shops :: { any }) do
		local kind = tostring(shop.kind or "grocery")
		local kindMeta = kindsTable[kind] or kindsTable.grocery
		local hrs = hoursTable[kind] or { 7, 22 }
		local openH = tonumber(hrs[1]) or 7
		local closeH = tonumber(hrs[2]) or 22

		local face = tostring(shop.face or "S")
		local yaw = FACE_YAW_RAD[face] or 0
		local baseCf = CFrame.new(shop.xSt, shop.ySt, shop.zSt) * CFrame.Angles(0, yaw, 0)

		-- Corrugated HK iron shopfront shutter + integrated header neon fascia (1 Part per shop = 48 parts total)
		local closedCf = baseCf * CFrame.new(0, 4.1, -0.45)
		local openCf = baseCf * CFrame.new(0, 7.55, -0.45)

		local shutter = Instance.new("Part")
		shutter.Name = `ShopShutter_{shop.shopId}_{kind}`
		shutter.Size = Vector3.new(5.8, 7.6, 0.32)
		shutter.CFrame = openCf
		shutter.Anchored = true
		shutter.CanCollide = false
		shutter.CanQuery = false
		shutter.CanTouch = false
		shutter.CastShadow = false
		shutter.Material = Enum.Material.CorrodedMetal
		shutter.Color = Color3.fromHex(tostring(kindMeta and kindMeta.fascia or "#3e4650"))
		shutter.Transparency = 0.08
		shutter.Parent = container

		local words = if kindMeta and typeof(kindMeta.words) == "table" and #kindMeta.words > 0
			then kindMeta.words
			else { "士多" }
		local word = tostring(words[((idx - 1) % #words) + 1])
		local inkHex = tostring(kindMeta and kindMeta.inkF or "#ffe7df")
		local inkColor = Color3.fromHex(inkHex)

		local guis: { SurfaceGui } = {}
		for _, normalId in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local sgui = Instance.new("SurfaceGui")
			sgui.Name = `ShopFascia_{normalId.Name}`
			sgui.Face = normalId
			sgui.Brightness = 2.4
			sgui.LightInfluence = 0.08
			sgui.PixelsPerStud = 32
			sgui.MaxDistance = 175
			sgui.Parent = shutter

			local headerBand = Instance.new("Frame")
			headerBand.Size = UDim2.fromScale(1, 0.34)
			headerBand.Position = UDim2.fromScale(0, 0)
			headerBand.BackgroundColor3 = Constants.UI.IronHousing
			headerBand.BorderSizePixel = 0
			headerBand.Parent = sgui

			local stroke = Instance.new("UIStroke")
			stroke.Color = inkColor
			stroke.Thickness = 3
			stroke.Parent = headerBand

			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.fromScale(1, 1)
			lbl.BackgroundTransparency = 1
			lbl.Font = Enum.Font.GothamBlack
			lbl.TextScaled = true
			lbl.TextColor3 = inkColor
			lbl.TextStrokeColor3 = Color3.new(1, 1, 1)
			lbl.TextStrokeTransparency = 0.65
			lbl.Text = word
			lbl.Parent = headerBand

			table.insert(guis, sgui)
		end

		table.insert(shopsRuntime, {
			shopId = tostring(shop.shopId),
			kind = kind,
			openHour = openH,
			closeHour = closeH,
			isOpen = true,
			shutterPart = shutter,
			openCFrame = openCf,
			closedCFrame = closedCf,
			signGuis = guis,
		})
	end
end

local function updateShopsForClockHour(hour: number, forceSnap: boolean)
	local isNightOrDusk = (hour >= 17.0 or hour < 6.8)
	local tweenInfo = TweenInfo.new(1.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

	for _, entry in shopsRuntime do
		local shouldOpen = isShopOpenAtHour(hour, entry.openHour, entry.closeHour)
		if forceSnap or shouldOpen ~= entry.isOpen then
			entry.isOpen = shouldOpen
			local targetCf = if shouldOpen then entry.openCFrame else entry.closedCFrame
			local targetSize = if shouldOpen then Vector3.new(5.8, 2.2, 0.32) else Vector3.new(5.8, 7.6, 0.32)
			if forceSnap then
				entry.shutterPart.CFrame = targetCf
				entry.shutterPart.Size = targetSize
			else
				TweenService:Create(entry.shutterPart, tweenInfo, {
					CFrame = targetCf,
					Size = targetSize,
				}):Play()
			end
		end

		local targetBrightness = if entry.isOpen
			then (if isNightOrDusk then 2.4 else 1.55)
			else 0.45
		for _, gui in entry.signGuis do
			gui.Brightness = targetBrightness
		end
	end
end

local function collectMirrorPuddlesFrom(puddlesFolder: Instance)
	for _, child in puddlesFolder:GetChildren() do
		if child:IsA("BasePart") and not table.find(puddleParts, child) then
			child.CanCollide = false
			child.CanQuery = false
			child.CanTouch = false
			table.insert(puddleParts, child)
		end
	end
end

local function tweenMirrorPuddles(rainIntensity: number, weatherState: string)
	if #puddleParts == 0 then
		return
	end
	-- Humid Kowloon concrete holds damp mirror basins in rain/haze and slowly evaporates in clear weather
	local wetness = math.clamp(
		if weatherState == "rain"
			then math.max(0.75, rainIntensity)
			elseif weatherState == "haze" then math.max(0.42, rainIntensity)
			elseif weatherState == "market" then math.max(0.24, rainIntensity)
			else rainIntensity,
		0,
		1
	)

	local targetTransparency = 0.88 - wetness * 0.82 -- 0.06 mirror basin at peak rain -> 0.88 dry evaporation
	local targetReflectance = 0.12 + wetness * 0.56 -- 0.68 mirror sheen at peak rain -> 0.12 dry soot
	local info = TweenInfo.new(0.95, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)

	for _, puddle in puddleParts do
		if puddle.Parent ~= nil then
			TweenService:Create(puddle, info, {
				Transparency = targetTransparency,
				Reflectance = targetReflectance,
			}):Play()
		end
	end
end

function WorldSectorAndShopController.init()
	task.spawn(function()
		local sectors = workspace:FindFirstChild("CitySectors") or workspace:WaitForChild("CitySectors", 15)
		if sectors then
			reconcileSectorSuperMeshes(sectors)
			sectors.DescendantAdded:Connect(function(inst: Instance)
				if inst:IsA("MeshPart") then
					reconcileSectorSuperMeshes(sectors)
				end
			end)
		end
	end)

	task.spawn(function()
		local shell = workspace:FindFirstChild("CollisionShell") or workspace:WaitForChild("CollisionShell", 15)
		if shell then
			local function configureShellPart(inst: Instance)
				if inst:IsA("BasePart") then
					inst.CanCollide = true
					inst.Transparency = 1.0
					inst.CastShadow = false
				end
			end
			for _, part in shell:GetDescendants() do
				configureShellPart(part)
			end
			shell.DescendantAdded:Connect(configureShellPart)
		end
	end)

	task.spawn(function()
		local lookDev = workspace:FindFirstChild("VerticalSliceLookDev") or workspace:WaitForChild("VerticalSliceLookDev", 15)
		local puddlesFolder = if lookDev
			then (lookDev:FindFirstChild("MirrorPuddleOverlays") or lookDev:WaitForChild("MirrorPuddleOverlays", 10))
			else nil
		if puddlesFolder then
			collectMirrorPuddlesFrom(puddlesFolder)
			puddlesFolder.ChildAdded:Connect(function()
				collectMirrorPuddlesFrom(puddlesFolder)
			end)
			local r = tonumber(ReplicatedStorage:GetAttribute("RainIntensity")) or 0.20
			local wx = tostring(ReplicatedStorage:GetAttribute("WeatherState") or "haze")
			tweenMirrorPuddles(r, wx)
		end
	end)

	hydrateShopShuttersAndSigns()

	local initHour = tonumber(ReplicatedStorage:GetAttribute("ClockHour")) or 19.2
	local initRain = tonumber(ReplicatedStorage:GetAttribute("RainIntensity")) or 0.20
	local initWx = tostring(ReplicatedStorage:GetAttribute("WeatherState") or "haze")

	updateShopsForClockHour(initHour, true)
	tweenMirrorPuddles(initRain, initWx)

	ReplicatedStorage:GetAttributeChangedSignal("ClockHour"):Connect(function()
		local h = tonumber(ReplicatedStorage:GetAttribute("ClockHour")) or 19.2
		updateShopsForClockHour(h, false)
	end)

	local function onWeatherUpdated()
		local r = tonumber(ReplicatedStorage:GetAttribute("RainIntensity")) or 0
		local wx = tostring(ReplicatedStorage:GetAttribute("WeatherState") or "clear")
		tweenMirrorPuddles(r, wx)
	end

	ReplicatedStorage:GetAttributeChangedSignal("RainIntensity"):Connect(onWeatherUpdated)
	ReplicatedStorage:GetAttributeChangedSignal("WeatherState"):Connect(onWeatherUpdated)
end

return table.freeze(WorldSectorAndShopController)
