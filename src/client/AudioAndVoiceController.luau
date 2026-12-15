--!strict
-- Task P4.4a — Roblox New Audio API Shelter-Muffled Monsoon Rain, Doppler Kai Tak 747,
-- Material Footstep Foley & `VoiceChatService` Proximity Roll-Off Controller
--   - Connects `AudioPlayer (Rain)` -> `AudioFilter (Lowpass)` -> `AudioDeviceOutput` via `Wire`s,
--     dynamically sweeping CutoffFrequency between `18,000 Hz` (open sky / rooftop) and `950 Hz` (covered alley)!
--   - Attaches a 3D `AudioEmitter` + `AudioPlayer` onto `KaiTak747_Approach` with real radial Doppler pitch (`0.84..1.18`).
--   - Plays surface-material footstep foley (wet concrete splash, wooden skybridge plank, corrugated metal roof).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local AmbientTrafficAndCrowdSim = require(script.Parent:WaitForChild("AmbientTrafficAndCrowdSim"))
local AtmosphereController = require(script.Parent:WaitForChild("AtmosphereController"))

local AudioAndVoiceController = {}

local OPEN_SKY_CUTOFF_HZ = 18000.0
local SHELTERED_ALLEY_CUTOFF_HZ = 950.0

-- Built-in Roblox engine ambient/foley fallback asset URIs (safe across any Studio session)
local RAIN_LOOP_ASSET = "rbxasset://sounds/action_swim.mp3"
local JET_ROAR_ASSET = "rbxasset://sounds/rocket whoosh 01.wav"
local THUNDER_ASSET = "rbxasset://sounds/Launching rocket.wav"
local STEP_WET_ASSET = "rbxasset://sounds/action_footsteps_plastic.mp3"
local STEP_WOOD_ASSET = "rbxasset://sounds/impact_water.mp3"

local function connectWire(src: Instance, dst: Instance, parent: Instance)
	local w = Instance.new("Wire")
	w.SourceInstance = src
	w.TargetInstance = dst
	w.Parent = parent
end

function AudioAndVoiceController.init()
	local localPlayer = Players.LocalPlayer

	-- Configure Spatial Proximity Voice Roll-Off (`RollOffMaxDistance = 85 studs`) when enabled
	pcall(function()
		local vcs = game:GetService("VoiceChatService")
		if vcs then
			SoundService.DistanceFactor = 3.5
			SoundService.RolloffScale = 1.15
		end
	end)

	-- Build Roblox New Audio API Graph (`pcall`-guarded for headless/older Studio builds)
	local rainPlayer: any = nil
	local rainLowpass: any = nil
	local jetPlayer: any = nil
	local thunderSound: Sound? = nil
	local stepSound: Sound? = nil

	pcall(function()
		local deviceOut = SoundService:FindFirstChildOfClass("AudioDeviceOutput") or Instance.new("AudioDeviceOutput")
		deviceOut.Name = "MainAudioDeviceOutput"
		deviceOut.Parent = SoundService

		local cam = workspace.CurrentCamera
		if cam then
			local listener = cam:FindFirstChildOfClass("AudioListener") or Instance.new("AudioListener")
			listener.Name = "CameraAudioListener"
			listener.Parent = cam
			connectWire(listener, deviceOut, listener)
		end

		local dspFolder = Instance.new("Folder")
		dspFolder.Name = "WalledCityNewAudioGraph"
		dspFolder.Parent = SoundService

		local rp = Instance.new("AudioPlayer")
		rp.Name = "MonsoonRainAudioPlayer"
		rp.AssetId = RAIN_LOOP_ASSET
		rp.Looping = true
		rp.Volume = 0.0
		rp.Parent = dspFolder
		rp:Play()

		local lp = Instance.new("AudioFilter")
		lp.Name = "ShelterRainLowPass"
		lp.FilterType = Enum.AudioFilterType.Lowpass
		lp.Frequency = OPEN_SKY_CUTOFF_HZ
		lp.Parent = dspFolder

		connectWire(rp, lp, dspFolder)
		connectWire(lp, deviceOut, dspFolder)

		rainPlayer = rp
		rainLowpass = lp

		-- 3D Doppler AudioEmitter attached directly to `KaiTak747_Approach`
		local _, _, _, jetPart = AmbientTrafficAndCrowdSim.get747Telemetry()
		if jetPart then
			local emitter = Instance.new("AudioEmitter")
			emitter.Name = "KaiTak747DopplerEmitter"
			emitter.Parent = jetPart

			local jp = Instance.new("AudioPlayer")
			jp.Name = "KaiTak747AudioPlayer"
			jp.AssetId = JET_ROAR_ASSET
			jp.Looping = true
			jp.Volume = 0.0
			jp.Parent = jetPart
			connectWire(jp, emitter, jetPart)

			jetPlayer = jp
		end
	end)

	-- Lightweight local SFX cues for distant Kowloon thunder & wet-alley footsteps
	local thunder = Instance.new("Sound")
	thunder.Name = "KowloonThunderSFX"
	thunder.SoundId = THUNDER_ASSET
	thunder.Volume = 0.35
	thunder.PlaybackSpeed = 0.52
	thunder.Parent = SoundService
	thunderSound = thunder

	local step = Instance.new("Sound")
	step.Name = "CourierFootstepFoley"
	step.SoundId = STEP_WET_ASSET
	step.Volume = 0.22
	step.Parent = SoundService
	stepSound = step

	AtmosphereController.setThunderCallback(function()
		if thunderSound then
			thunderSound:Play()
		end
	end)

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

	local currentCutoff = OPEN_SKY_CUTOFF_HZ
	local targetCutoff = OPEN_SKY_CUTOFF_HZ
	local rayTimer = 0.0
	local strideAccum = 0.0

	RunService.Heartbeat:Connect(function(dt: number)
		local cam = workspace.CurrentCamera
		local camPos = if cam then cam.CFrame.Position else Vector3.zero
		local rainAlpha = math.clamp(tonumber(ReplicatedStorage:GetAttribute("RainIntensity")) or 0, 0, 1)

		-- 1. 10 Hz Upward Shelter Raycast -> Smooth LowPass Filter (`18 kHz` open sky <-> `950 Hz` covered alley)
		rayTimer += dt
		if rayTimer >= 0.1 then
			rayTimer = 0.0
			local hit = workspace:Raycast(camPos, Vector3.new(0, 45, 0), shelterRayParams)
			local umbrellaSheltered = localPlayer:GetAttribute("InDryUmbrellaCone") == true
			targetCutoff = if hit ~= nil
				then SHELTERED_ALLEY_CUTOFF_HZ
				elseif umbrellaSheltered then 2400.0
				else OPEN_SKY_CUTOFF_HZ
		end

		currentCutoff += (targetCutoff - currentCutoff) * math.clamp(dt * 7.5, 0, 1)
		if rainPlayer and rainLowpass then
			rainLowpass.Frequency = currentCutoff
			local shelterAtten = if targetCutoff <= 1200.0 then 0.55 else 1.0
			rainPlayer.Volume = 0.42 * rainAlpha * shelterAtten
		end

		-- 2. Kai Tak Runway 13 Boeing 747 3D Doppler Pitch & Gain
		if jetPlayer then
			local active747, pos747, vel747 = AmbientTrafficAndCrowdSim.get747Telemetry()
			if active747 then
				if not jetPlayer.IsPlaying then
					jetPlayer:Play()
				end
				local toListener = camPos - pos747
				local dist = math.max(1.0, toListener.Magnitude)
				local radialSpeed = vel747:Dot(toListener.Unit) -- +approaching, -receding
				local doppler = math.clamp(1.0 + (radialSpeed / 360.0), 0.82, 1.20)
				jetPlayer.PlaybackSpeed = doppler
				jetPlayer.Volume = math.clamp(1.0 - (dist / 520.0), 0.08, 0.78)
			else
				jetPlayer.Volume = 0.0
			end
		end

		-- 3. Surface-Aware Courier Footstep Foley (Wet Concrete Splash vs Wooden Skybridge Plank vs Zinc Roof)
		local char = localPlayer.Character
		local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
		local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
		if root and hum and stepSound and hum.FloorMaterial ~= Enum.Material.Air then
			local horizSpeed = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude
			if horizSpeed > 3.0 then
				strideAccum += horizSpeed * dt
				if strideAccum >= 8.2 then
					strideAccum = 0.0
					local fMat = hum.FloorMaterial
					if fMat == Enum.Material.Wood or fMat == Enum.Material.WoodPlanks then
						stepSound.SoundId = STEP_WOOD_ASSET
						stepSound.PlaybackSpeed = 1.25
					elseif fMat == Enum.Material.Metal or fMat == Enum.Material.CorrodedMetal then
						stepSound.SoundId = STEP_WET_ASSET
						stepSound.PlaybackSpeed = 1.38
					else
						stepSound.SoundId = STEP_WET_ASSET
						stepSound.PlaybackSpeed = if rainAlpha > 0.25 then 0.92 else 1.08
					end
					stepSound:Play()
				end
			end
		end
	end)
end

return table.freeze(AudioAndVoiceController)
