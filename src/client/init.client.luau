--!strict
-- Walled City Express (城寨快遞) — Client Bootstrap & Polished 1987 HK Neon HUD Shell

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local ZonesConfig = require(Shared:WaitForChild("Config"):WaitForChild("ZonesConfig"))

local HKNeonTheme = require(script:WaitForChild("HKNeonTheme"))
local SmartAlleyCam = require(script:WaitForChild("SmartAlleyCam"))

local UI = Constants.UI
local localPlayer = Players.LocalPlayer

SmartAlleyCam.init()

local function formatClock(totalSecs: number): string
	local clamped = math.max(0, math.floor(totalSecs))
	local mins = math.floor(clamped / 60)
	local secs = clamped % 60
	return string.format("%02d:%02d", mins, secs)
end

local function detectZoneDisplay(worldPos: Vector3): (string, boolean)
	local xM = worldPos.X / Constants.STUDS_PER_METER
	local zM = worldPos.Z / Constants.STUDS_PER_METER
	local isRoof = worldPos.Y >= (Constants.FLOOR_HEIGHT_STUDS * 6)

	local bestStreet = "九龍城寨 · WALLED CITY"
	local bestDist = 20.0
	for _, m in ZonesConfig.mains do
		local d: number
		if m.axis == "x" then
			local zClamped = math.clamp(zM, m.z0, m.z1)
			d = math.sqrt((xM - m.at) ^ 2 + (zM - zClamped) ^ 2)
		else
			local xClamped = math.clamp(xM, m.x0, m.x1)
			d = math.sqrt((zM - m.at) ^ 2 + (xM - xClamped) ^ 2)
		end
		if d < bestDist then
			bestDist = d
			local zMeta = (ZonesConfig.zones :: any)[m.id]
			if zMeta and zMeta.street and #zMeta.street > 0 then
				bestStreet = `{zMeta.street} · {string.upper(m.id)}`
			end
		end
	end
	return bestStreet, isRoof
end

local function buildHKNeonHud()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "HKNeonHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui

	-- 1. TOP-LEFT: Jade Argon Shift Countdown Signbox (#run-clock)
	local clockBox = HKNeonTheme.createSignbox(
		"RunClockSignbox",
		UDim2.fromOffset(154, 72),
		UDim2.fromOffset(16, 12),
		Vector2.new(0, 0),
		"Jade",
		gui
	)

	local clockKicker = Instance.new("TextLabel")
	clockKicker.Size = UDim2.new(1, -16, 0, 14)
	clockKicker.Position = UDim2.fromOffset(10, 6)
	clockKicker.BackgroundTransparency = 1
	clockKicker.Font = Enum.Font.GothamBold
	clockKicker.TextSize = 11
	clockKicker.TextXAlignment = Enum.TextXAlignment.Left
	clockKicker.TextColor3 = UI.BrassKicker
	clockKicker.Text = "距離收工 · SHIFT"
	clockKicker.Parent = clockBox

	local clockVal = Instance.new("TextLabel")
	clockVal.Size = UDim2.new(1, -16, 0, 44)
	clockVal.Position = UDim2.fromOffset(8, 22)
	clockVal.BackgroundTransparency = 1
	clockVal.Font = Enum.Font.RobotoMono
	clockVal.TextSize = 36
	clockVal.TextColor3 = UI.JadeTube
	clockVal.TextStrokeColor3 = UI.JadeHalo
	clockVal.TextStrokeTransparency = 0.55
	clockVal.Text = "04:30"
	clockVal.Parent = clockBox

	-- 2. TOP-LEFT BELOW CLOCK: 3-Slot Active Order Board (#run-board)
	local slipBoard = HKNeonTheme.createSignbox(
		"OrderSlipBoard",
		UDim2.fromOffset(238, 108),
		UDim2.fromOffset(16, 92),
		Vector2.new(0, 0),
		"Iron",
		gui
	)

	for slotIdx = 1, Constants.MAX_PARCEL_SLOTS do
		local row = Instance.new("TextLabel")
		row.Name = `Slot_{slotIdx}`
		row.Size = UDim2.new(1, -16, 0, 28)
		row.Position = UDim2.fromOffset(8, 8 + (slotIdx - 1) * 32)
		row.BackgroundColor3 = UI.IronPrompt
		row.BorderSizePixel = 0
		row.Font = Enum.Font.GothamMedium
		row.TextSize = 12
		row.TextColor3 = UI.BrassOchre
		row.Text = `[ 空位 SLOT {slotIdx} · READY ]`
		row.Parent = slipBoard

		local rowStroke = Instance.new("UIStroke")
		rowStroke.Color = UI.IronDivider
		rowStroke.Thickness = 1
		rowStroke.Parent = row
	end

	-- 3. TOP-CENTER: Hot-Street Rush Neon Banner (#run-arrows)
	local rushBox = HKNeonTheme.createSignbox(
		"RushBanner",
		UDim2.fromOffset(286, 36),
		UDim2.new(0.5, 0, 0, 12),
		Vector2.new(0.5, 0),
		"Amber",
		gui
	)

	local rushLabel = Instance.new("TextLabel")
	rushLabel.Size = UDim2.fromScale(1, 1)
	rushLabel.BackgroundTransparency = 1
	rushLabel.Font = Enum.Font.GothamBold
	rushLabel.TextSize = 14
	rushLabel.TextColor3 = UI.AmberTube
	rushLabel.Text = "▲ 光明街 · KWONG MING RUSH"
	rushLabel.Parent = rushBox

	-- 4. TOP-RIGHT: Diurnal/Weather Box + Standalone Amber Purse Box (#wx-purse)
	local wxBox = HKNeonTheme.createSignbox(
		"WeatherSignbox",
		UDim2.fromOffset(210, 34),
		UDim2.new(1, -16, 0, 12),
		Vector2.new(1, 0),
		"Jade",
		gui
	)

	local wxLabel = Instance.new("TextLabel")
	wxLabel.Size = UDim2.fromScale(1, 1)
	wxLabel.BackgroundTransparency = 1
	wxLabel.Font = Enum.Font.GothamBold
	wxLabel.TextSize = 13
	wxLabel.TextColor3 = UI.TungstenWhite
	wxLabel.Text = tostring(ReplicatedStorage:GetAttribute("DiurnalWeatherLabel") or "黃昏 · 暴雨 | DUSK · RAIN")
	wxLabel.Parent = wxBox

	local purseBox = HKNeonTheme.createSignbox(
		"PurseSignbox",
		UDim2.fromOffset(172, 42),
		UDim2.new(1, -16, 0, 54),
		Vector2.new(1, 0),
		"Amber",
		gui
	)

	local purseLabel = Instance.new("TextLabel")
	purseLabel.Size = UDim2.fromScale(1, 1)
	purseLabel.BackgroundTransparency = 1
	purseLabel.Font = Enum.Font.RobotoMono
	purseLabel.TextSize = 22
	purseLabel.TextColor3 = UI.AmberTube
	purseLabel.Text = "$0  ×1.0"
	purseLabel.Parent = purseBox

	-- 5. BOTTOM-RIGHT: Street Plate (#wx-loc) + Architectural Stone-on-Soot Radar Frame (#minimap)
	local locBox = HKNeonTheme.createSignbox(
		"StreetPlate",
		UDim2.fromOffset(168, 30),
		UDim2.new(1, -16, 1, -190),
		Vector2.new(1, 1),
		"Jade",
		gui
	)

	local roofTag = Instance.new("TextLabel")
	roofTag.Size = UDim2.fromOffset(38, 18)
	roofTag.Position = UDim2.fromOffset(6, 6)
	roofTag.BackgroundColor3 = UI.AmberTube
	roofTag.BorderSizePixel = 0
	roofTag.Font = Enum.Font.GothamBold
	roofTag.TextSize = 11
	roofTag.TextColor3 = UI.IronHousing
	roofTag.Text = "天台"
	roofTag.Visible = false
	roofTag.Parent = locBox

	local streetLabel = Instance.new("TextLabel")
	streetLabel.Size = UDim2.new(1, -12, 1, 0)
	streetLabel.Position = UDim2.fromOffset(6, 0)
	streetLabel.BackgroundTransparency = 1
	streetLabel.Font = Enum.Font.GothamBold
	streetLabel.TextSize = 12
	streetLabel.TextColor3 = UI.TungstenWhite
	streetLabel.Text = "九龍城寨 · WALLED CITY"
	streetLabel.Parent = locBox

	local radarBox = HKNeonTheme.createSignbox(
		"ArchitecturalRadarFrame",
		UDim2.fromOffset(168, 168),
		UDim2.new(1, -16, 1, -16),
		Vector2.new(1, 1),
		"Jade",
		gui
	)
	radarBox.BackgroundColor3 = UI.RadarPitchBg

	local compassN = Instance.new("TextLabel")
	compassN.Size = UDim2.fromOffset(20, 18)
	compassN.Position = UDim2.fromOffset(6, 4)
	compassN.BackgroundTransparency = 1
	compassN.Font = Enum.Font.GothamBold
	compassN.TextSize = 12
	compassN.TextColor3 = UI.VermilionTube
	compassN.Text = "N"
	compassN.Parent = radarBox

	-- Play 50Hz starter-switch neon ignition flicker on boot
	HKNeonTheme.playStarterFlicker(clockBox)
	HKNeonTheme.playStarterFlicker(purseBox)
	HKNeonTheme.playStarterFlicker(rushBox)

	-- Live bindings
	ReplicatedStorage:GetAttributeChangedSignal("ShiftRemainingSecs"):Connect(function()
		local secs = tonumber(ReplicatedStorage:GetAttribute("ShiftRemainingSecs")) or 0
		clockVal.Text = formatClock(secs)
		if secs <= 30 then
			clockVal.TextColor3 = UI.VermilionTube
		elseif secs <= 75 then
			clockVal.TextColor3 = UI.AmberTube
		else
			clockVal.TextColor3 = UI.JadeTube
		end
	end)

	local function refreshPurse()
		local cash = tonumber(localPlayer:GetAttribute("PurseCash")) or 0
		local mult = tonumber(localPlayer:GetAttribute("StreakMultiplier")) or 1.0
		purseLabel.Text = string.format("$%d  ×%.1f", cash, mult)
	end
	localPlayer:GetAttributeChangedSignal("PurseCash"):Connect(refreshPurse)
	localPlayer:GetAttributeChangedSignal("StreakMultiplier"):Connect(refreshPurse)

	-- Throttled 5 Hz Street / Rooftop Tag Readout
	local accum = 0
	RunService.Heartbeat:Connect(function(dt: number)
		accum += dt
		if accum < 0.2 then
			return
		end
		accum = 0
		local char = localPlayer.Character
		local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
		if root then
			local streetTxt, onRoof = detectZoneDisplay(root.Position)
			roofTag.Visible = onRoof
			streetLabel.Position = if onRoof then UDim2.fromOffset(48, 0) else UDim2.fromOffset(6, 0)
			streetLabel.Size = if onRoof then UDim2.new(1, -54, 1, 0) else UDim2.new(1, -12, 1, 0)
			streetLabel.Text = streetTxt
		end
	end)
end

buildHKNeonHud()
