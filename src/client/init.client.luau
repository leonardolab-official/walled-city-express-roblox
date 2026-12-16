--!strict
-- Walled City Express (城寨快遞) — Phase 2B Full Client Bootstrap & Polished 1987 HK Neon HUD
-- Integrates MatchModalsUI (3-Mode Ballot + Shift Ledger), ShowdownAndDibsUI ([Q] Bell + 1.6s Showdown),
-- FutureLightPooler, SmartAlleyCam, GuidanceController, PromptArbiter & ArchitecturalRadar.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))
local ZonesConfig = require(Shared:WaitForChild("Config"):WaitForChild("ZonesConfig"))

local HKNeonTheme = require(script:WaitForChild("HKNeonTheme"))
local SmartAlleyCam = require(script:WaitForChild("SmartAlleyCam"))
local FutureLightPooler = require(script:WaitForChild("FutureLightPooler"))
local GuidanceController = require(script:WaitForChild("GuidanceController"))
local PromptArbiter = require(script:WaitForChild("PromptArbiter"))
local ArchitecturalRadar = require(script:WaitForChild("ArchitecturalRadar"))
local MatchModalsUI = require(script:WaitForChild("MatchModalsUI"))
local ShowdownAndDibsUI = require(script:WaitForChild("ShowdownAndDibsUI"))
local GadgetAndVendingUI = require(script:WaitForChild("GadgetAndVendingUI"))
local RelayAndTandemUI = require(script:WaitForChild("RelayAndTandemUI"))
local WorldSectorAndShopController = require(script:WaitForChild("WorldSectorAndShopController"))
local AtmosphereController = require(script:WaitForChild("AtmosphereController"))
local BulkCrowdAndTrafficController = require(script:WaitForChild("BulkCrowdAndTrafficController"))
local AudioAndVoiceController = require(script:WaitForChild("AudioAndVoiceController"))
local CalloutWheelUI = require(script:WaitForChild("CalloutWheelUI"))
local FTUEController = require(script:WaitForChild("FTUEController"))
local CosmeticShopUI = require(script:WaitForChild("CosmeticShopUI"))
local DiagnosticsOverlayUI = require(script:WaitForChild("DiagnosticsOverlayUI"))

local UI = Constants.UI
local localPlayer = Players.LocalPlayer

local TIER_COLORS: { [Types.OrderTier]: Color3 } = {
	green = UI.JadeTube,
	yellow = UI.AmberTube,
	red = UI.VermilionTube,
	vip = Color3.fromHex("#ffe066"),
	tandem = Color3.fromHex("#4ef2ff"),
}

WorldSectorAndShopController.init()
AtmosphereController.init()
BulkCrowdAndTrafficController.init()
AudioAndVoiceController.init()
SmartAlleyCam.init()
FutureLightPooler.init()
GuidanceController.init()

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

	HKNeonTheme.createWetGlassVignette(gui)
	PromptArbiter.init(gui)
	MatchModalsUI.init(gui)

	-- Kinetic 0.45s HK Cinema Dry-Brush Slash Overlay ("搶!" / "接!" / "送!" / "天台!")
	local slashLabel = Instance.new("TextLabel")
	slashLabel.Name = "DryBrushSlash"
	slashLabel.Size = UDim2.fromOffset(240, 96)
	slashLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	slashLabel.Position = UDim2.fromScale(0.5, 0.36)
	slashLabel.BackgroundTransparency = 1
	slashLabel.Font = Enum.Font.GothamBlack
	slashLabel.TextSize = 68
	slashLabel.TextColor3 = UI.WarmCreamInk
	slashLabel.TextStrokeColor3 = UI.VermilionTube
	slashLabel.TextStrokeTransparency = 1
	slashLabel.TextTransparency = 1
	slashLabel.Rotation = -8
	slashLabel.ZIndex = 17
	slashLabel.Text = "接!"
	slashLabel.Parent = gui

	local function triggerDryBrushSlash(glyph: string, strokeCol: Color3)
		slashLabel.Text = glyph
		slashLabel.TextStrokeColor3 = strokeCol
		slashLabel.TextTransparency = 0
		slashLabel.TextStrokeTransparency = 0.08
		slashLabel.TextSize = 84
		TweenService:Create(slashLabel, TweenInfo.new(0.45, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			TextSize = 62,
			TextTransparency = 1,
			TextStrokeTransparency = 1,
		}):Play()
	end

	ShowdownAndDibsUI.init(gui, triggerDryBrushSlash)
	GadgetAndVendingUI.init(gui)
	RelayAndTandemUI.init(gui)
	CalloutWheelUI.init(gui)
	FTUEController.init(gui)
	CosmeticShopUI.init(gui)
	DiagnosticsOverlayUI.init(gui)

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

	-- 2. TOP-LEFT BELOW CLOCK: 3-Slot Cha-Chaan-Teng Order Slip Board (#run-board)
	local slipBoard = HKNeonTheme.createSignbox(
		"OrderSlipBoard",
		UDim2.fromOffset(252, 134),
		UDim2.fromOffset(16, 92),
		Vector2.new(0, 0),
		"Iron",
		gui
	)

	type SlotWidgets = {
		card: Frame,
		stroke: UIStroke,
		title: TextLabel,
		fare: TextLabel,
		barFill: Frame,
	}
	local slotRows: { SlotWidgets } = {}

	for slotIdx = 1, Constants.MAX_PARCEL_SLOTS do
		local card = Instance.new("Frame")
		card.Name = `SlotCard_{slotIdx}`
		card.Size = UDim2.new(1, -16, 0, 36)
		card.Position = UDim2.fromOffset(8, 8 + (slotIdx - 1) * 40)
		card.BackgroundColor3 = UI.IronPrompt
		card.BorderSizePixel = 0
		card.Parent = slipBoard

		local st = Instance.new("UIStroke")
		st.Color = UI.IronDivider
		st.Thickness = 1.2
		st.Parent = card

		local title = Instance.new("TextLabel")
		title.Size = UDim2.new(1, -62, 0, 22)
		title.Position = UDim2.fromOffset(8, 3)
		title.BackgroundTransparency = 1
		title.Font = Enum.Font.GothamMedium
		title.TextSize = 12
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.TextColor3 = UI.BrassOchre
		title.Text = `[ 空位 OPEN SLOT {slotIdx} ]`
		title.Parent = card

		local fare = Instance.new("TextLabel")
		fare.Size = UDim2.fromOffset(50, 22)
		fare.AnchorPoint = Vector2.new(1, 0)
		fare.Position = UDim2.new(1, -8, 0, 3)
		fare.BackgroundTransparency = 1
		fare.Font = Enum.Font.RobotoMono
		fare.TextSize = 13
		fare.TextXAlignment = Enum.TextXAlignment.Right
		fare.TextColor3 = UI.AmberTube
		fare.Text = ""
		fare.Parent = card

		local barTrack = Instance.new("Frame")
		barTrack.Size = UDim2.new(1, -16, 0, 4)
		barTrack.Position = UDim2.fromOffset(8, 28)
		barTrack.BackgroundColor3 = UI.UnlitGlassTrack
		barTrack.BorderSizePixel = 0
		barTrack.Parent = card

		local barFill = Instance.new("Frame")
		barFill.Size = UDim2.fromScale(0, 1)
		barFill.BackgroundColor3 = UI.JadeTube
		barFill.BorderSizePixel = 0
		barFill.Parent = barTrack

		table.insert(slotRows, {
			card = card,
			stroke = st,
			title = title,
			fare = fare,
			barFill = barFill,
		})
	end

	-- 2b. Mode Objective Sub-Plate (4v4 Crew Totals or Co-Op Dynamic Server Quota)
	local modeGoalBox = HKNeonTheme.createSignbox(
		"ModeObjectiveBox",
		UDim2.fromOffset(252, 32),
		UDim2.fromOffset(16, 234),
		Vector2.new(0, 0),
		"Jade",
		gui
	)
	modeGoalBox.Visible = false

	local modeGoalLbl = Instance.new("TextLabel")
	modeGoalLbl.Size = UDim2.fromScale(1, 1)
	modeGoalLbl.BackgroundTransparency = 1
	modeGoalLbl.Font = Enum.Font.GothamBold
	modeGoalLbl.TextSize = 12
	modeGoalLbl.TextColor3 = UI.JadeTube
	modeGoalLbl.Text = ""
	modeGoalLbl.Parent = modeGoalBox

	-- 3. TOP-CENTER: Live 6.6 Hz A* Guidance & Rush Banner (#run-arrows)
	local guideBox = HKNeonTheme.createSignbox(
		"GuidanceBanner",
		UDim2.fromOffset(336, 38),
		UDim2.new(0.5, 0, 0, 12),
		Vector2.new(0.5, 0),
		"Amber",
		gui
	)

	local guideLabel = Instance.new("TextLabel")
	guideLabel.Size = UDim2.new(1, -16, 1, 0)
	guideLabel.Position = UDim2.fromOffset(8, 0)
	guideLabel.BackgroundTransparency = 1
	guideLabel.Font = Enum.Font.GothamBold
	guideLabel.TextSize = 14
	guideLabel.TextColor3 = UI.AmberTube
	guideLabel.Text = "▲ 光明街 · KWONG MING RUSH"
	guideLabel.Parent = guideBox

	local guideStroke = guideBox:FindFirstChild("NeonOuterBloom") :: UIStroke?

	-- 4. TOP-RIGHT: Diurnal/Weather Signbox + Standalone Amber Purse + Unified Human/AI Rival Ticker
	local wxBox = HKNeonTheme.createSignbox(
		"WeatherSignbox",
		UDim2.fromOffset(214, 34),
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
		UDim2.fromOffset(182, 42),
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

	local cashPopLabel = Instance.new("TextLabel")
	cashPopLabel.Size = UDim2.fromOffset(200, 30)
	cashPopLabel.AnchorPoint = Vector2.new(1, 0)
	cashPopLabel.Position = UDim2.new(1, -16, 0, 98)
	cashPopLabel.BackgroundTransparency = 1
	cashPopLabel.Font = Enum.Font.RobotoMono
	cashPopLabel.TextSize = 22
	cashPopLabel.TextXAlignment = Enum.TextXAlignment.Right
	cashPopLabel.TextTransparency = 1
	cashPopLabel.Text = "+$54"
	cashPopLabel.Parent = gui

	local rivalBox = HKNeonTheme.createSignbox(
		"RivalTicker",
		UDim2.fromOffset(216, 108),
		UDim2.new(1, -16, 0, 104),
		Vector2.new(1, 0),
		"Iron",
		gui
	)

	local rivalRows: { TextLabel } = {}
	for i = 1, 4 do
		local rLbl = Instance.new("TextLabel")
		rLbl.Size = UDim2.new(1, -16, 0, 22)
		rLbl.Position = UDim2.fromOffset(8, 6 + (i - 1) * 24)
		rLbl.BackgroundTransparency = 1
		rLbl.Font = Enum.Font.RobotoMono
		rLbl.TextSize = 12
		rLbl.TextXAlignment = Enum.TextXAlignment.Left
		rLbl.TextColor3 = if i == 1 then UI.AmberTube else UI.PaperModalInk
		rLbl.Text = ""
		rLbl.Parent = rivalBox
		table.insert(rivalRows, rLbl)
	end

	-- 5. BOTTOM-RIGHT: Street Plate (#wx-loc) + Architectural Stone-on-Soot Radar (#minimap)
	local locBox = HKNeonTheme.createSignbox(
		"StreetPlate",
		UDim2.fromOffset(168, 30),
		UDim2.new(1, -16, 1, -188),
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

	ArchitecturalRadar.mount(radarBox, compassN)

	HKNeonTheme.playStarterFlicker(clockBox)
	HKNeonTheme.playStarterFlicker(purseBox)
	HKNeonTheme.playStarterFlicker(guideBox)

	-- Bind Remotes
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local syncWorldSlips = remotes:WaitForChild("SyncWorldSlips") :: RemoteEvent
	local syncActiveOrders = remotes:WaitForChild("SyncActiveOrders") :: RemoteEvent
	local orderFeedback = remotes:WaitForChild("OrderFeedback") :: RemoteEvent
	local syncMatchState = remotes:WaitForChild("SyncMatchState") :: RemoteEvent
	local syncStandings = remotes:WaitForChild("SyncStandings") :: RemoteEvent
	local syncAirborneParcels = remotes:WaitForChild("SyncAirborneParcels") :: RemoteEvent
	local syncSabotageStates = remotes:WaitForChild("SyncSabotageStates") :: RemoteEvent
	local reportFpsBucket = remotes:WaitForChild("ReportClientFPSBucket") :: RemoteEvent

	local activeOrdersCache: { Types.ActiveOrderDTO } = {}

	local function showCashPopup(amount: number, multText: string)
		cashPopLabel.TextColor3 = if amount >= 0 then UI.AmberTube else UI.VermilionTube
		cashPopLabel.Text = if amount >= 0 then `+${amount}{multText}` else `-${math.abs(amount)}`
		cashPopLabel.Position = UDim2.new(1, -16, 0, 96)
		cashPopLabel.TextTransparency = 0
		TweenService:Create(cashPopLabel, TweenInfo.new(1.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.new(1, -16, 0, 118),
			TextTransparency = 1,
		}):Play()
	end

	local function refreshSlipCards()
		for i = 1, Constants.MAX_PARCEL_SLOTS do
			local row = slotRows[i]
			local ord = activeOrdersCache[i]
			if ord then
				local col = TIER_COLORS[ord.tier] or UI.JadeTube
				local rainIcon = if ord.isRainBleeding then " ☔" else ""
				local roofIcon = if ord.dropoffIsRoof then " [天台]" else ""
				local relayTag = if ord.relayPasses > 0 then ` 🤝×{ord.relayPasses}` else ""
				row.stroke.Color = col
				row.title.TextColor3 = UI.WarmCreamInk
				row.title.Text = `{ord.titleZh}{roofIcon}{relayTag}{rainIcon}`
				row.fare.TextColor3 = col
				row.fare.Text = `${ord.baseFare}`
				local ratio = math.clamp(ord.remainingSecs / math.max(1, ord.maxWindowSecs), 0, 1)
				row.barFill.Size = UDim2.fromScale(ratio, 1)
				row.barFill.BackgroundColor3 = if ratio <= 0.25
					then UI.VermilionTube
					elseif ratio <= 0.55 then UI.AmberTube
					else UI.JadeTube
			else
				row.stroke.Color = UI.IronDivider
				row.title.TextColor3 = UI.BrassOchre
				row.title.Text = `[ 空位 OPEN SLOT {i} ]`
				row.fare.Text = ""
				row.barFill.Size = UDim2.fromScale(0, 1)
			end
		end
	end

	syncWorldSlips.OnClientEvent:Connect(function(slips: { Types.WorldSlipDTO })
		GuidanceController.setWorldSlips(slips)
		PromptArbiter.setWorldSlips(slips)
	end)

	syncActiveOrders.OnClientEvent:Connect(function(orders: { Types.ActiveOrderDTO })
		activeOrdersCache = orders
		GuidanceController.setActiveOrders(orders)
		PromptArbiter.setActiveOrders(orders)
		RelayAndTandemUI.setActiveOrders(orders)
		refreshSlipCards()
	end)

	syncAirborneParcels.OnClientEvent:Connect(function(parcels: { Types.AirborneOrDroppedParcelDTO })
		PromptArbiter.setAirborneParcels(parcels)
	end)

	syncSabotageStates.OnClientEvent:Connect(function(states: { Types.SabotageStateDTO })
		PromptArbiter.setSabotageStates(states)
	end)

	syncMatchState.OnClientEvent:Connect(function(st: Types.MatchStateDTO)
		ArchitecturalRadar.setRushSector(st.rushSectorId)
		clockKicker.Text = if st.phase == "VOTING"
			then "開工投票 · VOTE"
			elseif st.phase == "POST_SHIFT" then "收工結算 · END"
			else "距離收工 · SHIFT"

		if st.phase == "ACTIVE_SHIFT" and st.selectedMode == "CoOpKaiTakRush" then
			modeGoalBox.Visible = true
			modeGoalLbl.Text = `啟德合資 QUOTA: ${st.coopEarnedCash} / ${st.coopTargetQuota}`
		elseif st.phase == "ACTIVE_SHIFT" and st.selectedMode == "SyndicateRelay4v4" then
			modeGoalBox.Visible = true
			modeGoalLbl.Text = `紅龍 ${st.teamScores.DragonRed}  vs  翡翠 ${st.teamScores.JadeGreen}`
		else
			modeGoalBox.Visible = false
		end
	end)

	syncStandings.OnClientEvent:Connect(function(standings: { Types.RivalLeaderboardEntryDTO })
		ShowdownAndDibsUI.setStandings(standings)
		ArchitecturalRadar.setStandings(standings)

		local myId = `P_{localPlayer.UserId}`
		for i = 1, 4 do
			local entry = standings[i]
			if entry then
				local crown = if ((i == 1 and entry.cash > 0) or entry.hasLeaderHeat == true) then "👑" else "  "
				local tea = if entry.onTeaBreak then "🍵" else ""
				local label = if entry.id == myId then "YOU" else string.sub(entry.displayName, 1, 10)
				rivalRows[i].Text = string.format("%d.%s%-10s $%d%s", i, crown, label, entry.cash, tea)
			else
				rivalRows[i].Text = ""
			end
		end
	end)

	orderFeedback.OnClientEvent:Connect(function(fb: Types.OrderFeedbackDTO)
		if fb.kind == "CLAIMED" then
			HKNeonTheme.playStarterFlicker(slipBoard)
			triggerDryBrushSlash("接!", UI.JadeTube)
		elseif fb.kind == "SHOWDOWN_WIN" then
			HKNeonTheme.playStarterFlicker(slipBoard)
			triggerDryBrushSlash("搶!", UI.JadeTube)
		elseif fb.kind == "SHOWDOWN_CONSOLATION" then
			showCashPopup(fb.cashDelta, " 回氣!")
		elseif fb.kind == "DIBS_CALLED" then
			triggerDryBrushSlash("鈴!", UI.AmberTube)
		elseif fb.kind == "LATE_JOIN_PACK" then
			showCashPopup(fb.cashDelta, " 開工利是")
		elseif fb.kind == "DELIVERED" then
			HKNeonTheme.playStarterFlicker(purseBox)
			triggerDryBrushSlash("送!", UI.AmberTube)
			showCashPopup(fb.cashDelta, string.format(" (×%.2f)", fb.multiplier))
		elseif fb.kind == "RELAY_SPLIT_BONUS" then
			HKNeonTheme.playStarterFlicker(purseBox)
			triggerDryBrushSlash("義!", UI.JadeTube)
			showCashPopup(fb.cashDelta, " 義氣分紅!")
		elseif fb.kind == "CLUTCH_SAVE" then
			HKNeonTheme.playStarterFlicker(slipBoard)
			triggerDryBrushSlash("救!", UI.JadeTube)
		elseif fb.kind == "RELAY_CATCH" then
			HKNeonTheme.playStarterFlicker(slipBoard)
			triggerDryBrushSlash("接!", UI.JadeTube)
		elseif fb.kind == "VIP_INTERCEPT" then
			HKNeonTheme.playStarterFlicker(slipBoard)
			triggerDryBrushSlash("截!", Color3.fromHex("#ffe066"))
		elseif fb.kind == "PRANK_SKID" then
			triggerDryBrushSlash("滑!", UI.VermilionTube)
		elseif fb.kind == "WALL_BOOST" then
			triggerDryBrushSlash("托!", UI.AmberTube)
		elseif fb.kind == "GADGET_ACQUIRED" then
			if fb.cashDelta < 0 then
				showCashPopup(fb.cashDelta, "")
			end
		elseif fb.kind == "BLACKOUT_HIT" then
			triggerDryBrushSlash("熄!", UI.VermilionTube)
		elseif fb.kind == "NAV_SCRAMBLED" then
			triggerDryBrushSlash("歪!", UI.VermilionTube)
		elseif fb.kind == "EXPIRED" then
			triggerDryBrushSlash("超時!", UI.VermilionTube)
			if fb.cashDelta < 0 then
				showCashPopup(fb.cashDelta, "")
			end
		elseif fb.kind == "PORTAL_ROOF" then
			triggerDryBrushSlash("天台!", UI.AmberTube)
		elseif fb.kind == "SLOTS_FULL" then
			triggerDryBrushSlash("滿袋!", UI.VermilionTube)
		end
	end)

	ReplicatedStorage:GetAttributeChangedSignal("ShiftRemainingSecs"):Connect(function()
		local secs = tonumber(ReplicatedStorage:GetAttribute("ShiftRemainingSecs")) or 0
		clockVal.Text = formatClock(secs)
		if secs <= 30 and ReplicatedStorage:GetAttribute("MatchPhase") == "ACTIVE_SHIFT" then
			clockVal.TextColor3 = UI.VermilionTube
		elseif secs <= 75 and ReplicatedStorage:GetAttribute("MatchPhase") == "ACTIVE_SHIFT" then
			clockVal.TextColor3 = UI.AmberTube
		else
			clockVal.TextColor3 = UI.JadeTube
		end
	end)

	ReplicatedStorage:GetAttributeChangedSignal("DiurnalWeatherLabel"):Connect(function()
		wxLabel.Text = tostring(ReplicatedStorage:GetAttribute("DiurnalWeatherLabel") or "")
		HKNeonTheme.playStarterFlicker(wxBox)
	end)

	local function refreshPurse()
		local cash = tonumber(localPlayer:GetAttribute("PurseCash")) or 0
		local mult = tonumber(localPlayer:GetAttribute("StreakMultiplier")) or 1.0
		purseLabel.Text = string.format("$%d  ×%.2f", cash, mult)
	end
	localPlayer:GetAttributeChangedSignal("PurseCash"):Connect(refreshPurse)
	localPlayer:GetAttributeChangedSignal("StreakMultiplier"):Connect(refreshPurse)

	-- 5 Hz HUD Guidance & Street Readout Loop + 30s Mobile/Client FPS Telemetry Reporter
	local accum = 0
	local fpsFrames = 0
	local fpsElapsed = 0.0
	RunService.Heartbeat:Connect(function(dt: number)
		fpsFrames += 1
		fpsElapsed += dt
		if fpsElapsed >= 30.0 then
			local avgFps = math.clamp(math.round(fpsFrames / math.max(0.01, fpsElapsed)), 1, 240)
			reportFpsBucket:FireServer(avgFps, UserInputService.TouchEnabled)
			fpsFrames = 0
			fpsElapsed = 0.0
		end

		if #activeOrdersCache > 0 then
			for i, ord in activeOrdersCache do
				local bleed = if ord.isRainBleeding then 1.30 else 1.0
				ord.remainingSecs = math.max(0, ord.remainingSecs - dt * bleed)
				local row = slotRows[i]
				if row then
					local ratio = math.clamp(ord.remainingSecs / math.max(1, ord.maxWindowSecs), 0, 1)
					row.barFill.Size = UDim2.fromScale(ratio, 1)
				end
			end
		end

		accum += dt
		if accum < 0.2 then
			return
		end
		accum = 0

		local gState = GuidanceController.getState()
		if gState.hasTarget then
			local elevSuffix = if #gState.elevationTag > 0 then ` · {gState.elevationTag}` else ""
			guideLabel.Text = `▲ {gState.distanceMeters}m  {gState.labelText}{elevSuffix}`
			guideLabel.TextColor3 = gState.accentColor
			if guideStroke then
				guideStroke.Color = gState.accentColor
			end
		else
			guideLabel.Text = `🔥 {tostring(ReplicatedStorage:GetAttribute("RushStreetLabel") or "光明街 · KWONG MING RUSH")}`
			guideLabel.TextColor3 = UI.AmberTube
		end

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
