--!strict
-- Phase 1A/1B Client Spatial `Future` Shadow-Light Pooler & 2-Layer HK Neon SurfaceGui Hydrator
-- Enforces <= 6 active shadow-casting lights within 90 studs for 60 FPS mobile performance.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Constants = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Constants"))

local FutureLightPooler = {}

local MAX_SHADOW_LIGHTS = 6
local SHADOW_RADIUS_STUDS = 90.0
local UNSHADOWED_RADIUS_STUDS = 165.0

type EmitterEntry = {
	part: BasePart,
	light: PointLight,
	isNeonSign: boolean,
}

type BlackoutZone = {
	center: Vector3,
	expiresAtClock: number,
}

local emitters: { EmitterEntry } = {}
local activeBlackouts: { BlackoutZone } = {}

local function isStreetLampBlackedOut(pos: Vector3, nowClk: number): boolean
	for _, bz in activeBlackouts do
		if nowClk < bz.expiresAtClock and (pos - bz.center).Magnitude <= 58.0 then
			return true
		end
	end
	return false
end

local function hydrateNeonBladeSigns(signsFolder: Instance)
	for _, inst in signsFolder:GetChildren() do
		if inst:IsA("BasePart") and not inst:FindFirstChild("PooledNeonLight") then
			-- Parse word from "NeonSign_01_燒味"
			local word = string.match(inst.Name, "^NeonSign_%d+_(.+)$") or "城寨"
			local neonColor = inst.Color
			inst.Color = Constants.UI.IronHousing
			inst.Material = Enum.Material.Metal

			for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
				local sgui = Instance.new("SurfaceGui")
				sgui.Name = `HKSign_{face.Name}`
				sgui.Face = face
				sgui.Brightness = 2.4
				sgui.LightInfluence = 0.08
				sgui.PixelsPerStud = 36
				sgui.MaxDistance = 220
				sgui.Parent = inst

				local bg = Instance.new("Frame")
				bg.Size = UDim2.fromScale(1, 1)
				bg.BackgroundColor3 = Constants.UI.IronHousing
				bg.BorderSizePixel = 0
				bg.Parent = sgui

				local outerTube = Instance.new("Frame")
				outerTube.Size = UDim2.new(1, -8, 1, -8)
				outerTube.Position = UDim2.fromOffset(4, 4)
				outerTube.BackgroundTransparency = 1
				outerTube.Parent = bg

				local stroke = Instance.new("UIStroke")
				stroke.Color = neonColor
				stroke.Thickness = 4
				stroke.Parent = outerTube

				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.fromScale(1, 1)
				lbl.BackgroundTransparency = 1
				lbl.Font = Enum.Font.Michroma
				lbl.TextScaled = true
				lbl.TextColor3 = neonColor
				lbl.TextStrokeColor3 = Color3.new(1, 1, 1)
				lbl.TextStrokeTransparency = 0.65
				lbl.Text = word
				lbl.Parent = outerTube
			end

			local pt = Instance.new("PointLight")
			pt.Name = "PooledNeonLight"
			pt.Color = neonColor
			pt.Range = 22
			pt.Brightness = 1.35
			pt.Shadows = false
			pt.Enabled = false
			pt.Parent = inst
			table.insert(emitters, { part = inst, light = pt, isNeonSign = true })
		end
	end
end

local function hydrateStreetLamps(lampsFolder: Instance)
	for _, inst in lampsFolder:GetChildren() do
		if inst:IsA("BasePart") and not inst:FindFirstChild("PooledStreetLight") then
			local pt = Instance.new("PointLight")
			pt.Name = "PooledStreetLight"
			pt.Color = inst.Color
			pt.Range = 30
			pt.Brightness = 1.65
			pt.Shadows = false
			pt.Enabled = false
			pt.Parent = inst
			table.insert(emitters, { part = inst, light = pt, isNeonSign = false })
		end
	end
end

function FutureLightPooler.init()
	task.spawn(function()
		local remotes = ReplicatedStorage:WaitForChild("Remotes", 15)
		local blackoutRemote = if remotes then remotes:WaitForChild("LocalBlackoutEvent", 15) :: RemoteEvent? else nil
		if blackoutRemote then
			blackoutRemote.OnClientEvent:Connect(function(centerPos: unknown, durationSecs: unknown)
				if typeof(centerPos) ~= "Vector3" then
					return
				end
				table.insert(activeBlackouts, {
					center = centerPos,
					expiresAtClock = os.clock() + math.clamp(tonumber(durationSecs) or 7.0, 0.5, 30.0),
				})
			end)
		end
	end)

	task.spawn(function()
		local lookDev = workspace:FindFirstChild("VerticalSliceLookDev") or workspace:WaitForChild("VerticalSliceLookDev", 15)
		if not lookDev then
			return
		end

		local lamps = lookDev:FindFirstChild("StreetLampAnchors") or lookDev:WaitForChild("StreetLampAnchors", 10)
		if lamps then
			hydrateStreetLamps(lamps)
			lamps.ChildAdded:Connect(function()
				hydrateStreetLamps(lamps)
			end)
		end

		local signs = lookDev:FindFirstChild("KwongMingNeonSigns") or lookDev:WaitForChild("KwongMingNeonSigns", 10)
		if signs then
			hydrateNeonBladeSigns(signs)
			signs.ChildAdded:Connect(function()
				hydrateNeonBladeSigns(signs)
			end)
		end
	end)

	local localPlayer = Players.LocalPlayer

	-- 4 Hz spatial distance sort enforcing <= 6 Future shadow lights (+ 7s Fuse-Box streetlamp blackout)
	task.spawn(function()
		while true do
			task.wait(0.25)
			local nowClk = os.clock()
			if #activeBlackouts > 0 then
				local kept: { BlackoutZone } = {}
				for _, bz in activeBlackouts do
					if nowClk < bz.expiresAtClock then
						table.insert(kept, bz)
					end
				end
				activeBlackouts = kept
			end

			local char = localPlayer.Character
			local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
			local cam = workspace.CurrentCamera
			local refPos = if root then root.Position elseif cam then cam.CFrame.Position else nil

			if refPos and #emitters > 0 then
				local scored: { { idx: number, dist: number } } = table.create(#emitters)
				for i, entry in emitters do
					if entry.part.Parent ~= nil then
						table.insert(scored, {
							idx = i,
							dist = (entry.part.Position - refPos).Magnitude,
						})
					else
						entry.light.Enabled = false
						entry.light.Shadows = false
					end
				end
				table.sort(scored, function(a, b)
					return a.dist < b.dist
				end)

				local shadowBudgetUsed = 0
				for _, item in scored do
					local entry = emitters[item.idx]
					-- Core Fuse-Box sabotage extinguishes nearby overhead fluorescent streetlamps while keeping HK Neon signs glowing!
					if not entry.isNeonSign and isStreetLampBlackedOut(entry.part.Position, nowClk) then
						entry.light.Enabled = false
						entry.light.Shadows = false
					elseif item.dist <= SHADOW_RADIUS_STUDS and shadowBudgetUsed < MAX_SHADOW_LIGHTS then
						shadowBudgetUsed += 1
						entry.light.Enabled = true
						entry.light.Shadows = true
					elseif item.dist <= UNSHADOWED_RADIUS_STUDS then
						entry.light.Enabled = true
						entry.light.Shadows = false
					else
						entry.light.Enabled = false
						entry.light.Shadows = false
					end
				end
			end
		end
	end)
end

return table.freeze(FutureLightPooler)
