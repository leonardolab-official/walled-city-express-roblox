--!strict
-- Task P4.2 — Client AtmosphereController:
--   - Interpolates 3 Painterly Oil-Wash `Sky` / `Lighting` / `Atmosphere` Keyframes across the 24h Kowloon Cycle
--     (1. Morning Amber Mist -> 2. Humid Market Noon/Dusk -> 3. Prussian-Indigo Neon Midnight)
--   - Enforces `Future` Chiaroscuro Noir Grade (`ShadowSoftness = 0.18`, `BloomEffect` 0.90/1.10, `CityOfDarknessGrade`)
--   - Camera-Following Neon-Lit Monsoon Rain Curtain (`ParticleEmitter`, `LightInfluence = 0.80`)
--   - 7 Dai-Pai-Dong Wok-Steam & Alley Smoke Plumes (`LandmarksConfig.smokeVents.coords`)
--   - Synchronized `+0.22` Contrast Chiaroscuro Lightning Flash (`MonsoonLightning` RemoteEvent)

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local LandmarksConfig = require(Shared:WaitForChild("Config"):WaitForChild("LandmarksConfig"))

local AtmosphereController = {}

type DiurnalPreset = {
	brightness: number,
	ambient: Color3,
	outdoorAmbient: Color3,
	colorShiftTop: Color3,
	colorShiftBottom: Color3,
	atmDensity: number,
	atmHaze: number,
	atmGlare: number,
	atmColor: Color3,
	atmDecay: Color3,
	ccContrast: number,
	ccSaturation: number,
}

-- 3 Painterly Oil-Wash City of Darkness Keyframes (Morning Amber Mist, Monsoon Dusk, Prussian Neon Night)
local PRESET_MORNING_OIL: DiurnalPreset = {
	brightness = 1.95,
	ambient = Color3.fromHex("#2d3138"),
	outdoorAmbient = Color3.fromHex("#5c6168"),
	colorShiftTop = Color3.fromHex("#ffd199"),
	colorShiftBottom = Color3.fromHex("#1b252e"),
	atmDensity = 0.31,
	atmHaze = 1.45,
	atmGlare = 0.24,
	atmColor = Color3.fromHex("#7b8187"),
	atmDecay = Color3.fromHex("#4a453f"),
	ccContrast = 0.14,
	ccSaturation = -0.02,
}

local PRESET_MONSOON_DUSK: DiurnalPreset = {
	brightness = 1.38,
	ambient = Color3.fromHex("#1c2229"),
	outdoorAmbient = Color3.fromHex("#2f3742"),
	colorShiftTop = Color3.fromHex("#ffba74"),
	colorShiftBottom = Color3.fromHex("#141e26"),
	atmDensity = 0.38,
	atmHaze = 1.85,
	atmGlare = 0.18,
	atmColor = Color3.fromHex("#303842"),
	atmDecay = Color3.fromHex("#1e2129"),
	ccContrast = 0.16,
	ccSaturation = -0.06,
}

local PRESET_PRUSSIAN_NIGHT: DiurnalPreset = {
	brightness = 0.92,
	ambient = Color3.fromHex("#121820"),
	outdoorAmbient = Color3.fromHex("#1c2530"),
	colorShiftTop = Color3.fromHex("#ffae62"),
	colorShiftBottom = Color3.fromHex("#0f1720"),
	atmDensity = 0.34,
	atmHaze = 1.60,
	atmGlare = 0.14,
	atmColor = Color3.fromHex("#1b232c"),
	atmDecay = Color3.fromHex("#11151c"),
	ccContrast = 0.18,
	ccSaturation = 0.04,
}

local lightningContrastBoost = 0.0
local lightningBrightnessBoost = 0.0

local function lerpNumber(a: number, b: number, t: number): number
	return a + (b - a) * t
end

local function blendPresets(a: DiurnalPreset, b: DiurnalPreset, alpha: number): DiurnalPreset
	local t = math.clamp(alpha, 0, 1)
	return {
		brightness = lerpNumber(a.brightness, b.brightness, t),
		ambient = a.ambient:Lerp(b.ambient, t),
		outdoorAmbient = a.outdoorAmbient:Lerp(b.outdoorAmbient, t),
		colorShiftTop = a.colorShiftTop:Lerp(b.colorShiftTop, t),
		colorShiftBottom = a.colorShiftBottom:Lerp(b.colorShiftBottom, t),
		atmDensity = lerpNumber(a.atmDensity, b.atmDensity, t),
		atmHaze = lerpNumber(a.atmHaze, b.atmHaze, t),
		atmGlare = lerpNumber(a.atmGlare, b.atmGlare, t),
		atmColor = a.atmColor:Lerp(b.atmColor, t),
		atmDecay = a.atmDecay:Lerp(b.atmDecay, t),
		ccContrast = lerpNumber(a.ccContrast, b.ccContrast, t),
		ccSaturation = lerpNumber(a.ccSaturation, b.ccSaturation, t),
	}
end

local function sampleDiurnalPreset(hour: number): DiurnalPreset
	local h = hour % 24.0
	if h >= 6.0 and h < 15.0 then
		local alpha = (h - 6.0) / 9.0
		return blendPresets(PRESET_MORNING_OIL, PRESET_MONSOON_DUSK, alpha * 0.45)
	elseif h >= 15.0 and h < 20.5 then
		local alpha = (h - 15.0) / 5.5
		return blendPresets(PRESET_MONSOON_DUSK, PRESET_PRUSSIAN_NIGHT, alpha * 0.65)
	elseif h >= 20.5 or h < 4.5 then
		return PRESET_PRUSSIAN_NIGHT
	else
		local alpha = (h - 4.5) / 1.5
		return blendPresets(PRESET_PRUSSIAN_NIGHT, PRESET_MORNING_OIL, alpha)
	end
end

local function ensureLightingPostStack(): (Atmosphere, ColorCorrectionEffect, BloomEffect, Sky)
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.18
	Lighting.EnvironmentDiffuseScale = 0.55
	Lighting.EnvironmentSpecularScale = 1.0

	local atm = (Lighting:FindFirstChildOfClass("Atmosphere") :: Atmosphere?) or Instance.new("Atmosphere")
	atm.Name = "KowloonHumidityHaze"
	atm.Offset = 0.12
	atm.Parent = Lighting

	local cc = (Lighting:FindFirstChild("CityOfDarknessGrade") :: ColorCorrectionEffect?)
		or (Lighting:FindFirstChildOfClass("ColorCorrectionEffect") :: ColorCorrectionEffect?)
		or Instance.new("ColorCorrectionEffect")
	cc.Name = "CityOfDarknessGrade"
	cc.TintColor = Color3.fromRGB(250, 245, 237)
	cc.Parent = Lighting

	local bloom = (Lighting:FindFirstChildOfClass("BloomEffect") :: BloomEffect?) or Instance.new("BloomEffect")
	bloom.Name = "HKNeonBloom"
	bloom.Intensity = 0.90
	bloom.Size = 24
	bloom.Threshold = 1.10
	bloom.Parent = Lighting

	local sky = (Lighting:FindFirstChildOfClass("Sky") :: Sky?) or Instance.new("Sky")
	sky.Name = "CityOfDarknessOilWashSky"
	sky.SunAngularSize = 11
	sky.MoonAngularSize = 8
	sky.StarCount = 350
	sky.Parent = Lighting

	return atm, cc, bloom, sky
end

local function createWokSteamVents(parentFolder: Folder): { ParticleEmitter }
	local emitters: { ParticleEmitter } = {}
	local ventsMeta = LandmarksConfig.smokeVents
	local coords = (ventsMeta and ventsMeta.coords or {}) :: { { number } }
	local warmCol = Color3.fromHex(tostring(ventsMeta and ventsMeta.warmColor or "#c8a888"))
	local rainCol = Color3.fromHex(tostring(ventsMeta and ventsMeta.rainColor or "#8e989e"))

	for idx, pair in coords do
		local xSt = (tonumber(pair[1]) or 100) * Constants.STUDS_PER_METER
		local zSt = (tonumber(pair[2]) or 60) * Constants.STUDS_PER_METER

		local vent = Instance.new("Part")
		vent.Name = string.format("WokSteamVent_%02d", idx)
		vent.Size = Vector3.new(2.0, 0.5, 2.0)
		vent.Position = Vector3.new(xSt, 3.2, zSt)
		vent.Anchored = true
		vent.Transparency = 1.0
		vent.CanCollide = false
		vent.CanQuery = false
		vent.CanTouch = false
		vent.CastShadow = false
		vent.Parent = parentFolder

		local pe = Instance.new("ParticleEmitter")
		pe.Name = "DaiPaiDongSteam"
		pe.LightInfluence = 0.85
		pe.Color = ColorSequence.new(warmCol, rainCol)
		pe.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0.0, 0.92),
			NumberSequenceKeypoint.new(0.35, 0.72),
			NumberSequenceKeypoint.new(1.0, 1.0),
		})
		pe.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0.0, 1.4),
			NumberSequenceKeypoint.new(1.0, 4.8),
		})
		pe.Lifetime = NumberRange.new(2.6, 4.2)
		pe.Rate = 7
		pe.Speed = NumberRange.new(2.2, 4.0)
		pe.SpreadAngle = Vector2.new(16, 16)
		pe.EmissionDirection = Enum.NormalId.Top
		pe.Parent = vent

		table.insert(emitters, pe)
	end
	return emitters
end

local function createCameraRainCurtain(parentFolder: Folder): (Part, ParticleEmitter)
	local canopy = Instance.new("Part")
	canopy.Name = "CameraMonsoonRainCanopy"
	canopy.Size = Vector3.new(64.0, 0.8, 64.0)
	canopy.Anchored = true
	canopy.Transparency = 1.0
	canopy.CanCollide = false
	canopy.CanQuery = false
	canopy.CanTouch = false
	canopy.CastShadow = false
	canopy.Parent = parentFolder

	local rain = Instance.new("ParticleEmitter")
	rain.Name = "MonsoonRainRibbon"
	-- Locked v1.5 Spec: LightInfluence = 0.80 so droplets catch real Future HK neon bloom!
	rain.LightInfluence = 0.80
	rain.LightEmission = 0.08
	rain.Color = ColorSequence.new(Color3.fromHex("#b8cad8"), Color3.fromHex("#8ea4b8"))
	rain.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0.0, 0.82),
		NumberSequenceKeypoint.new(0.5, 0.54),
		NumberSequenceKeypoint.new(1.0, 0.95),
	})
	rain.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0.0, 0.22),
		NumberSequenceKeypoint.new(1.0, 0.16),
	})
	rain.Squash = NumberSequence.new(2.6)
	rain.Lifetime = NumberRange.new(0.45, 0.70)
	rain.Speed = NumberRange.new(58.0, 74.0)
	rain.EmissionDirection = Enum.NormalId.Bottom
	rain.SpreadAngle = Vector2.new(4, 4)
	rain.Rate = 0
	rain.Enabled = false
	rain.Parent = canopy

	return canopy, rain
end

function AtmosphereController.init()
	local atm, cc, _bloom, sky = ensureLightingPostStack()

	local fxFolder = Instance.new("Folder")
	fxFolder.Name = "ClientAtmosphereVFX"
	fxFolder.Parent = workspace

	local steamEmitters = createWokSteamVents(fxFolder)
	local rainCanopy, rainEmitter = createCameraRainCurtain(fxFolder)

	local shelterRayParams = RaycastParams.new()
	shelterRayParams.FilterType = Enum.RaycastFilterType.Include
	local shelterFolderSet: { [string]: boolean } = {
		CollisionShell = true,
		RooftopSkybridges = true,
		HeroLandmarks = true,
	}
	local filterList: { Instance } = {}
	local function addShelterFolder(inst: Instance)
		if shelterFolderSet[inst.Name] and not table.find(filterList, inst) then
			table.insert(filterList, inst)
			shelterRayParams.FilterDescendantsInstances = filterList
		end
	end
	for folderName in shelterFolderSet do
		local f = workspace:FindFirstChild(folderName)
		if f then
			addShelterFolder(f)
		end
	end
	workspace.ChildAdded:Connect(addShelterFolder)

	-- Connect Synchronized Server Chiaroscuro Lightning (+0.22 Contrast Surge)
	task.spawn(function()
		local remotes = ReplicatedStorage:WaitForChild("Remotes", 15)
		local lightningRemote = if remotes then remotes:WaitForChild("MonsoonLightning", 15) :: RemoteEvent? else nil
		if lightningRemote then
			lightningRemote.OnClientEvent:Connect(function(powerRaw: unknown)
				local power = math.clamp(tonumber(powerRaw) or 1.0, 0.6, 1.0)
				-- Double-pulse Kowloon storm flash (+0.22 contrast surge per Section 2.5)
				lightningContrastBoost = 0.22 * power
				lightningBrightnessBoost = 1.15 * power
				task.delay(0.09, function()
					lightningContrastBoost = 0.08 * power
					lightningBrightnessBoost = 0.30 * power
				end)
				task.delay(0.16, function()
					lightningContrastBoost = 0.22 * power
					lightningBrightnessBoost = 0.95 * power
				end)
			end)
		end
	end)

	local localPlayer = Players.LocalPlayer

	RunService.RenderStepped:Connect(function(dt: number)
		-- Exponential decay of chiaroscuro lightning flash
		if lightningContrastBoost > 0.001 or lightningBrightnessBoost > 0.001 then
			local decay = math.exp(-dt * 9.5)
			lightningContrastBoost *= decay
			lightningBrightnessBoost *= decay
		else
			lightningContrastBoost = 0
			lightningBrightnessBoost = 0
		end

		local hour = tonumber(ReplicatedStorage:GetAttribute("ClockHour")) or 19.2
		local rainIntensity = math.clamp(tonumber(ReplicatedStorage:GetAttribute("RainIntensity")) or 0.0, 0, 1)
		local wx = tostring(ReplicatedStorage:GetAttribute("WeatherState") or "haze")

		local preset = sampleDiurnalPreset(hour)
		local extraHaze = if wx == "rain"
			then 0.08 * rainIntensity
			elseif wx == "haze" then 0.05
			else 0.0

		Lighting.ClockTime = hour
		Lighting.Brightness = preset.brightness * (1.0 - 0.22 * rainIntensity) + lightningBrightnessBoost
		Lighting.Ambient = preset.ambient
		Lighting.OutdoorAmbient = preset.outdoorAmbient
		Lighting.ColorShift_Top = preset.colorShiftTop
		Lighting.ColorShift_Bottom = preset.colorShiftBottom

		atm.Density = math.clamp(preset.atmDensity + extraHaze, 0.20, 0.55)
		atm.Haze = preset.atmHaze + rainIntensity * 0.45
		atm.Glare = preset.atmGlare
		atm.Color = preset.atmColor
		atm.Decay = preset.atmDecay

		cc.Contrast = preset.ccContrast + lightningContrastBoost
		cc.Saturation = preset.ccSaturation - rainIntensity * 0.04
		cc.Brightness = 0.02 + lightningBrightnessBoost * 0.06

		sky.CelestialBodiesShown = rainIntensity < 0.55

		-- Position rain canopy above camera/player and attenuate indoor/covered alley particle rate
		local cam = workspace.CurrentCamera
		local char = localPlayer.Character
		local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
		local anchorPos = if root then root.Position elseif cam then cam.CFrame.Position else nil

		if anchorPos and rainIntensity >= 0.08 then
			rainCanopy.Position = anchorPos + Vector3.new(0, 26.0, 0)
			local underCover = workspace:Raycast(anchorPos, Vector3.new(0, 42.0, 0), shelterRayParams) ~= nil
			local shelterFactor = if underCover then 0.28 else 1.0
			rainEmitter.Enabled = true
			rainEmitter.Rate = math.round(145 * rainIntensity * shelterFactor)
		else
			rainEmitter.Enabled = false
			rainEmitter.Rate = 0
		end

		-- Boost wok-steam plume density during evening market & humid rain
		local steamRate = if wx == "market" then 11 elseif wx == "rain" then 9 else 6
		for _, pe in steamEmitters do
			if pe.Rate ~= steamRate then
				pe.Rate = steamRate
			end
		end
	end)
end

return table.freeze(AtmosphereController)
