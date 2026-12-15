--!strict
-- Task P4.2 — Client 24h Diurnal Oil-Wash & 4-Weather Monsoon AtmosphereController:
--   - Interpolates 3 painterly *City of Darkness* diurnal phases (Morning Mist, Amber Sunset, Noir Neon Night)
--     across `Lighting`, `Atmosphere`, `ColorCorrectionEffect` & `Sky`
--   - Attaches a camera-tracked `LightInfluence = 0.80` Monsoon Rain Curtain `ParticleEmitter` rig
--     (automatically reduced when camera is sheltered deep inside covered Tier-2/3 alleys!)
--   - Triggers `+0.22` contrast chiaroscuro lightning double-flashes on `LightningSeq`

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AtmosphereController = {}

type DiurnalKeyframe = {
	hour: number,
	brightness: number,
	ambient: Color3,
	outdoor: Color3,
	tint: Color3,
	density: number,
	haze: number,
	glare: number,
	atmColor: Color3,
	atmDecay: Color3,
}

-- 3 Hand-Tuned 1987 Kowloon *City of Darkness* Mineral Oil-Wash Keyframes (+ wrap at 24h)
local KEYFRAMES: { DiurnalKeyframe } = {
	{
		hour = 0.0, -- Midnight Noir Neon
		brightness = 1.15,
		ambient = Color3.fromRGB(24, 28, 36),
		outdoor = Color3.fromRGB(36, 44, 56),
		tint = Color3.fromRGB(238, 244, 255),
		density = 0.36,
		haze = 1.6,
		glare = 0.22,
		atmColor = Color3.fromRGB(40, 48, 60),
		atmDecay = Color3.fromRGB(24, 26, 34),
	},
	{
		hour = 8.0, -- Humid Morning Mist
		brightness = 1.95,
		ambient = Color3.fromRGB(64, 66, 68),
		outdoor = Color3.fromRGB(118, 122, 124),
		tint = Color3.fromRGB(252, 246, 234),
		density = 0.31,
		haze = 1.35,
		glare = 0.14,
		atmColor = Color3.fromRGB(168, 174, 176),
		atmDecay = Color3.fromRGB(112, 108, 102),
	},
	{
		hour = 18.2, -- Amber Sunset Ignition
		brightness = 1.55,
		ambient = Color3.fromRGB(48, 38, 36),
		outdoor = Color3.fromRGB(96, 74, 66),
		tint = Color3.fromRGB(255, 236, 216),
		density = 0.35,
		haze = 1.75,
		glare = 0.26,
		atmColor = Color3.fromRGB(142, 98, 78),
		atmDecay = Color3.fromRGB(66, 46, 44),
	},
	{
		hour = 24.0, -- Wrap to Midnight Noir Neon
		brightness = 1.15,
		ambient = Color3.fromRGB(24, 28, 36),
		outdoor = Color3.fromRGB(36, 44, 56),
		tint = Color3.fromRGB(238, 244, 255),
		density = 0.36,
		haze = 1.6,
		glare = 0.22,
		atmColor = Color3.fromRGB(40, 48, 60),
		atmDecay = Color3.fromRGB(24, 26, 34),
	},
}

local onThunderCallback: (() -> ())? = nil
local lightningBoost = 0.0

function AtmosphereController.setThunderCallback(cb: () -> ())
	onThunderCallback = cb
end

local function sampleDiurnal(hour: number): DiurnalKeyframe
	local h = hour % 24.0
	local a = KEYFRAMES[1]
	local b = KEYFRAMES[#KEYFRAMES]
	for i = 1, #KEYFRAMES - 1 do
		if h >= KEYFRAMES[i].hour and h <= KEYFRAMES[i + 1].hour then
			a = KEYFRAMES[i]
			b = KEYFRAMES[i + 1]
			break
		end
	end
	local span = math.max(0.01, b.hour - a.hour)
	local t = math.clamp((h - a.hour) / span, 0, 1)
	return {
		hour = h,
		brightness = a.brightness + (b.brightness - a.brightness) * t,
		ambient = a.ambient:Lerp(b.ambient, t),
		outdoor = a.outdoor:Lerp(b.outdoor, t),
		tint = a.tint:Lerp(b.tint, t),
		density = a.density + (b.density - a.density) * t,
		haze = a.haze + (b.haze - a.haze) * t,
		glare = a.glare + (b.glare - a.glare) * t,
		atmColor = a.atmColor:Lerp(b.atmColor, t),
		atmDecay = a.atmDecay:Lerp(b.atmDecay, t),
	}
end

function AtmosphereController.init()
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.18

	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atmosphere.Name = "KowloonHumidityHaze"
	atmosphere.Parent = Lighting

	local colorCorr = Lighting:FindFirstChildOfClass("ColorCorrectionEffect") or Instance.new("ColorCorrectionEffect")
	colorCorr.Name = "CityOfDarknessGrade"
	colorCorr.Saturation = -0.08
	colorCorr.Parent = Lighting

	local sky = Lighting:FindFirstChildOfClass("Sky") or Instance.new("Sky")
	sky.Name = "KowloonOilWashSky"
	sky.SunAngularSize = 14
	sky.MoonAngularSize = 10
	sky.StarCount = 400
	sky.Parent = Lighting

	-- Camera-tracked Monsoon Rain Curtain (`LightInfluence = 0.80` so HK neon signs color nearby rain!)
	local rainCanopy = Instance.new("Part")
	rainCanopy.Name = "LocalMonsoonRainRig"
	rainCanopy.Size = Vector3.new(44, 0.5, 44)
	rainCanopy.Anchored = true
	rainCanopy.CanCollide = false
	rainCanopy.CanQuery = false
	rainCanopy.CanTouch = false
	rainCanopy.CastShadow = false
	rainCanopy.Transparency = 1.0
	rainCanopy.Parent = workspace

	local rainEmitter = Instance.new("ParticleEmitter")
	rainEmitter.Name = "MonsoonRainCurtain"
	rainEmitter.EmissionDirection = Enum.NormalId.Bottom
	rainEmitter.LightInfluence = 0.80
	rainEmitter.Color = ColorSequence.new(Color3.fromRGB(205, 222, 238))
	rainEmitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0.0, 0.14),
		NumberSequenceKeypoint.new(1.0, 0.18),
	})
	rainEmitter.Squash = NumberSequence.new(2.8)
	rainEmitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0.0, 0.45),
		NumberSequenceKeypoint.new(0.85, 0.55),
		NumberSequenceKeypoint.new(1.0, 1.0),
	})
	rainEmitter.Lifetime = NumberRange.new(0.45, 0.65)
	rainEmitter.Speed = NumberRange.new(58, 72)
	rainEmitter.Rate = 0
	rainEmitter.Parent = rainCanopy

	local shelterRayParams = RaycastParams.new()
	shelterRayParams.FilterType = Enum.RaycastFilterType.Include
	local filterList: { Instance } = {}
	for _, fname in { "CollisionShell", "RooftopSkybridges", "HeroLandmarks" } do
		local f = workspace:FindFirstChild(fname)
		if f then
			table.insert(filterList, f)
		end
	end
	shelterRayParams.FilterDescendantsInstances = filterList

	-- Synchronized `+0.22` Contrast Chiaroscuro Lightning Flash
	ReplicatedStorage:GetAttributeChangedSignal("LightningSeq"):Connect(function()
		local seq = tonumber(ReplicatedStorage:GetAttribute("LightningSeq")) or 0
		if seq <= 0 then
			return
		end
		task.spawn(function()
			lightningBoost = 1.0
			task.wait(0.07)
			lightningBoost = 0.25
			task.wait(0.05)
			lightningBoost = 0.85
			if onThunderCallback then
				onThunderCallback()
			end
		end)
	end)

	local cameraSheltered = false
	local rayAccum = 0

	RunService.RenderStepped:Connect(function(dt: number)
		if lightningBoost > 0 then
			lightningBoost = math.max(0, lightningBoost - dt * 3.4)
		end

		local hour = tonumber(ReplicatedStorage:GetAttribute("ClockHour")) or 18.5
		local rainAlpha = math.clamp(tonumber(ReplicatedStorage:GetAttribute("RainIntensity")) or 0, 0, 1)
		local kf = sampleDiurnal(hour)

		Lighting.ClockTime = hour
		Lighting.Brightness = kf.brightness * (1.0 - 0.24 * rainAlpha) + lightningBoost * 1.15
		Lighting.Ambient = kf.ambient:Lerp(Color3.fromRGB(22, 26, 32), rainAlpha * 0.45)
		Lighting.OutdoorAmbient = kf.outdoor:Lerp(Color3.fromRGB(40, 48, 58), rainAlpha * 0.55)
		Lighting.EnvironmentSpecularScale = 0.65 + 0.35 * rainAlpha

		atmosphere.Density = kf.density + 0.12 * rainAlpha
		atmosphere.Offset = 0.12
		atmosphere.Haze = kf.haze + 0.85 * rainAlpha
		atmosphere.Glare = kf.glare
		atmosphere.Color = kf.atmColor:Lerp(Color3.fromRGB(64, 74, 86), rainAlpha * 0.5)
		atmosphere.Decay = kf.atmDecay

		-- Locked +0.22 Contrast Chiaroscuro Lightning Spike on top of base +0.10 City of Darkness grade
		colorCorr.Contrast = 0.10 + 0.04 * rainAlpha + lightningBoost * 0.22
		colorCorr.Brightness = lightningBoost * 0.08
		colorCorr.TintColor = kf.tint:Lerp(Color3.fromRGB(222, 234, 248), math.max(rainAlpha * 0.35, lightningBoost * 0.6))

		local cam = workspace.CurrentCamera
		if cam then
			local camPos = cam.CFrame.Position
			rainCanopy.Position = camPos + Vector3.new(0, 22, 0)

			rayAccum += dt
			if rayAccum >= 0.15 then
				rayAccum = 0
				local hit = workspace:Raycast(camPos, Vector3.new(0, 42, 0), shelterRayParams)
				cameraSheltered = hit ~= nil
			end

			local shelterMult = if cameraSheltered then 0.18 else 1.0
			rainEmitter.Enabled = rainAlpha > 0.05
			rainEmitter.Rate = math.round(210 * rainAlpha * shelterMult)
		end
	end)
end

return table.freeze(AtmosphereController)
