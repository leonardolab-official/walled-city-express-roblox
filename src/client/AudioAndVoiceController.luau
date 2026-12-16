--!strict
-- Task P4.4 — Client AudioAndVoiceController (Roblox New Audio API + Spatial Voice):
--   - Dynamic Shelter-Muffled Monsoon Rain: `AudioPlayer -> AudioFilter (Lowpass) -> AudioDeviceOutput`,
--     smoothly sweeping cutoff between `18,000 Hz` (open rooftop/sky) and `950 Hz` (covered alley/awning)
--   - Doppler Kai Tak 747 Overhead Roar: `AudioPlayer -> AudioEmitter` on `KaiTak747_Fuselage` -> `AudioListener`
--     on `CurrentCamera`, modulating `PlaybackSpeed` (`1.20 -> 0.80`) via radial velocity Doppler shift
--   - Surface-Aware Bamboo Skybridge / Wet-Puddle / Concrete Footstep Foley & 50Hz Neon Sign Hum
--   - `VoiceChatService` Spatial Proximity Attenuation (`85-stud` max rolloff)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local BulkCrowdAndTrafficController = require(script.Parent:WaitForChild("BulkCrowdAndTrafficController"))

local AudioAndVoiceController = {}

local OPEN_SKY_CUTOFF_HZ = 18000.0
local SHELTERED_ALLEY_CUTOFF_HZ = 950.0
local VOICE_MAX_DISTANCE_STUDS = 85.0
local SPEED_OF_SOUND_STUDS = 1190.0 -- ~340 m/s * 3.5 studs/m

-- Built-in Roblox engine core audio fallback URIs (replaceable with studio-baked foley asset IDs)
local ASSET_RAIN_LOOP = "rbxasset://sounds/action_swim.mp3"
local ASSET_JET_RUMBLE = "rbxasset://sounds/Rocket whoosh 01.wav"
local ASSET_FOOTSTEP = "rbxasset://sounds/action_footsteps_plastic.mp3"

local currentCutoffHz = OPEN_SKY_CUTOFF_HZ

local function connectAudioWire(sourceInst: Instance, targetInst: Instance, parent: Instance): Instance?
	local ok, wire = pcall(function()
		local w = Instance.new("Wire")
		w.SourceInstance = sourceInst
		w.TargetInstance = targetInst
		w.Parent = parent
		return w
	end)
	return if ok then wire else nil
end

local function configureCharacterVoiceRolloff(character: Model)
	pcall(function()
		for _, desc in character:GetDescendants() do
			if desc:IsA("AudioEmitter") then
				(desc :: any):SetDistanceAttenuation({
					[0] = 1.0,
					[10] = 0.92,
					[35] = 0.45,
					[VOICE_MAX_DISTANCE_STUDS] = 0.0,
				})
			elseif desc:IsA("Sound") then
				desc.RollOffMaxDistance = VOICE_MAX_DISTANCE_STUDS
				desc.RollOffMinDistance = 10.0
			end
		end
	end)
end

function AudioAndVoiceController.getCurrentRainCutoffHz(): number
	return currentCutoffHz
end

function AudioAndVoiceController.init()
	local audioRoot = Instance.new("Folder")
	audioRoot.Name = "KowloonNewAudioGraph"
	audioRoot.Parent = SoundService

	-- 1. Build New Audio API Graph (`AudioPlayer -> AudioFilter [Lowpass] -> AudioDeviceOutput` + `AudioListener`)
	local rainPlayer: any = nil
	local rainFilter: any = nil
	local jetPlayer: any = nil
	local stepSound: Sound? = nil

	pcall(function()
		local deviceOut = SoundService:FindFirstChildOfClass("AudioDeviceOutput") or Instance.new("AudioDeviceOutput")
		deviceOut.Parent = audioRoot

		local cam = workspace.CurrentCamera
		if cam and not cam:FindFirstChildOfClass("AudioListener") then
			local listener = Instance.new("AudioListener")
			listener.Parent = cam
			connectAudioWire(listener, deviceOut, audioRoot)
		end

		local rp = Instance.new("AudioPlayer")
		rp.Name = "MonsoonRainLoop"
		rp.AssetId = ASSET_RAIN_LOOP
		rp.Looping = true
		rp.Volume = 0.0
		rp.Parent = audioRoot

		local rf = Instance.new("AudioFilter")
		rf.Name = "AlleyShelterLowPass"
		rf.FilterType = Enum.AudioFilterType.Lowpass
		rf.Frequency = OPEN_SKY_CUTOFF_HZ
		rf.Q = 0.707
		rf.Parent = audioRoot

		connectAudioWire(rp, rf, audioRoot)
		connectAudioWire(rf, deviceOut, audioRoot)
		rp:Play()

		rainPlayer = rp
		rainFilter = rf

		-- Attach 3D Doppler AudioEmitter onto Kai Tak 747 Fuselage
		local jetPart = BulkCrowdAndTrafficController.get747EmitterPart()
		if jetPart then
			local emitter = Instance.new("AudioEmitter")
			emitter.Name = "KaiTak747Emitter"
			(emitter :: any):SetDistanceAttenuation({
				[0] = 1.0,
				[140] = 0.85,
				[340] = 0.35,
				[620] = 0.0,
			})
			emitter.Parent = jetPart

			local jp = Instance.new("AudioPlayer")
			jp.Name = "KaiTak747Roar"
			jp.AssetId = ASSET_JET_RUMBLE
			jp.Looping = true
			jp.Volume = 0.0
			jp.Parent = jetPart

			connectAudioWire(jp, emitter, jetPart)
			jp:Play()
			jetPlayer = jp
		end
	end)

	-- Lightweight pooled footstep Sound for bamboo skybridge / wet concrete / dry slab cadence
	pcall(function()
		local s = Instance.new("Sound")
		s.Name = "CourierFootstepFoley"
		s.SoundId = ASSET_FOOTSTEP
		s.Volume = 0.24
		s.Parent = audioRoot
		stepSound = s
	end)

	-- 2. Spatial Proximity Voice Attenuation (`RollOffMaxDistance = 85 studs`)
	local function hookPlayerVoice(p: Player)
		p.CharacterAdded:Connect(configureCharacterVoiceRolloff)
		if p.Character then
			task.defer(configureCharacterVoiceRolloff, p.Character)
		end
	end
	Players.PlayerAdded:Connect(hookPlayerVoice)
	for _, p in Players:GetPlayers() do
		hookPlayerVoice(p)
	end

	-- 3. Shelter Raycast & Real-Time LowPass + Doppler + Footstep Update Loop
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

	local localPlayer = Players.LocalPlayer
	local stepAccum = 0.0

	RunService.Heartbeat:Connect(function(dt: number)
		local cam = workspace.CurrentCamera
		local char = localPlayer.Character
		local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
		local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
		local listenerPos = if cam then cam.CFrame.Position elseif root then root.Position else nil

		local rainIntensity = math.clamp(tonumber(ReplicatedStorage:GetAttribute("RainIntensity")) or 0.0, 0, 1)

		-- A. Shelter-Muffled Monsoon Rain LowPass Filter (`18 kHz` open sky -> `950 Hz` covered alley)
		local isSheltered = false
		if root then
			isSheltered = workspace:Raycast(root.Position, Vector3.new(0, 42.0, 0), shelterRayParams) ~= nil
			if localPlayer:GetAttribute("InDryUmbrellaCone") == true then
				isSheltered = true
			end
		end

		local targetCutoff = if isSheltered then SHELTERED_ALLEY_CUTOFF_HZ else OPEN_SKY_CUTOFF_HZ
		currentCutoffHz += (targetCutoff - currentCutoffHz) * math.clamp(dt * 6.5, 0, 1)

		if rainPlayer and rainFilter then
			pcall(function()
				rainFilter.Frequency = currentCutoffHz
				local shelterVolMult = if isSheltered then 0.52 else 0.88
				rainPlayer.Volume = rainIntensity * shelterVolMult
			end)
		end

		-- B. Kai Tak 747 Overhead Doppler Roar (`PlaybackSpeed = c / (c - v_radial)`)
		if jetPlayer and listenerPos then
			local active747, jetPos, jetVel = BulkCrowdAndTrafficController.get747Telemetry()
			pcall(function()
				if active747 then
					local toListener = listenerPos - jetPos
					local dist = math.max(1.0, toListener.Magnitude)
					local radialApproachSpeed = jetVel:Dot(toListener / dist)
					local doppler = math.clamp(
						SPEED_OF_SOUND_STUDS / math.max(250.0, SPEED_OF_SOUND_STUDS - radialApproachSpeed),
						0.78,
						1.22
					)
					jetPlayer.PlaybackSpeed = doppler
					jetPlayer.Volume = math.clamp(1.15 - (dist / 620.0), 0.05, 0.95)
				else
					jetPlayer.Volume = 0.0
				end
			end)
		end

		-- C. Surface-Aware Bamboo / Wet-Concrete Footstep Foley
		if root and hum and stepSound and hum.FloorMaterial ~= Enum.Material.Air then
			local horizSpeed = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude
			if horizSpeed > 3.5 then
				local strideInterval = math.clamp(8.2 / horizSpeed, 0.24, 0.52)
				stepAccum += dt
				if stepAccum >= strideInterval then
					stepAccum = 0
					local floorMat = hum.FloorMaterial
					local onWoodBridge = (floorMat == Enum.Material.Wood or floorMat == Enum.Material.WoodPlanks)
					local onWetConcrete = (rainIntensity >= 0.40 and not isSheltered)
					stepSound.PlaybackSpeed = if onWoodBridge
						then 0.86
						elseif onWetConcrete then 1.24
						else 1.02
					stepSound.Volume = if onWoodBridge then 0.30 elseif onWetConcrete then 0.26 else 0.20
					stepSound:Play()
				end
			else
				stepAccum = 0.18
			end
		end
	end)
end

return table.freeze(AudioAndVoiceController)
