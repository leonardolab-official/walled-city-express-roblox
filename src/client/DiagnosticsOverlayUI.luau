--!strict
-- Tasks P6.1 & P6.2 — Client DiagnosticsOverlayUI (`[F3]` / `📊` High-Ping, Mobile RAM & Live-Ops HUD):
--   - Displays live FPS, Network RTT Ping (`ms`), Client Total Memory (`< 400 MB` mobile ceiling),
--     Server Heartbeat P95 (`< 3.0 ms` ceiling), and active `LiveOps_*` soft-launch economy attributes
--   - Provides Private Server Party Host quick controls (`PrivateServerPartyHost` Gamepass / Private Server Owner / Studio)
--     to lock weather (`AUTO / CLEAR / HAZE / RAIN / MARKET`) or rotate the active Hot-Street Rush Wave for friend nights

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local LiveOpsTuningConfig = require(Shared:WaitForChild("LiveOpsTuningConfig"))

local HKNeonTheme = require(script.Parent:WaitForChild("HKNeonTheme"))

local DiagnosticsOverlayUI = {}

local WEATHER_MODES = {
	{ key = "auto", label = "🔄自動" },
	{ key = "clear", label = "☀️霓虹" },
	{ key = "rain", label = "🌧️暴雨" },
	{ key = "market", label = "🏮旺市" },
}

local function countWorkspaceBaseParts(): number
	local count = 0
	for _, inst in workspace:GetDescendants() do
		if inst:IsA("BasePart") then
			count += 1
		end
	end
	return count
end

function DiagnosticsOverlayUI.init(parentGui: ScreenGui)
	local UI = Constants.UI
	local localPlayer = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local partyOverrideRemote = remotes:WaitForChild("SetPrivatePartyOverride") :: RemoteEvent

	-- Subtle bottom-left Diagnostics Pill (`📊 診斷 [F3]`, beside Vignette Toggle `🎞️暗角`)
	local togglePill = Instance.new("TextButton")
	togglePill.Name = "DiagnosticsTogglePill"
	togglePill.Size = UDim2.fromOffset(74, 22)
	togglePill.Position = UDim2.new(0, 344, 1, -24)
	togglePill.AnchorPoint = Vector2.new(0, 1)
	togglePill.BackgroundColor3 = UI.IronHousing
	togglePill.BackgroundTransparency = 0.18
	togglePill.BorderSizePixel = 0
	togglePill.Font = Enum.Font.GothamBold
	togglePill.TextSize = 10
	togglePill.TextColor3 = UI.BrassKicker
	togglePill.Text = "📊診斷 [F3]"
	togglePill.Parent = parentGui

	local pillStroke = Instance.new("UIStroke")
	pillStroke.Color = UI.IronDivider
	pillStroke.Thickness = 1
	pillStroke.Parent = togglePill

	-- Compact Diagnostics & Private Party Host Signbox (`348 x 164`)
	local panel = HKNeonTheme.createSignbox(
		"Phase6DiagnosticsAndLiveOpsPanel",
		UDim2.fromOffset(352, 168),
		UDim2.new(0, 16, 1, -70),
		Vector2.new(0, 1),
		"Jade",
		parentGui
	)
	panel.ZIndex = 23
	panel.Visible = false

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Size = UDim2.new(1, -20, 0, 18)
	titleLbl.Position = UDim2.fromOffset(10, 6)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Font = Enum.Font.GothamBold
	titleLbl.TextSize = 11
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	titleLbl.TextColor3 = UI.JadeTube
	titleLbl.ZIndex = 24
	titleLbl.Text = "📊 城寨網絡及記憶體監測 · QA & LIVE-OPS [F3]"
	titleLbl.Parent = panel

	local metricsLbl = Instance.new("TextLabel")
	metricsLbl.Size = UDim2.new(1, -20, 0, 56)
	metricsLbl.Position = UDim2.fromOffset(10, 26)
	metricsLbl.BackgroundTransparency = 1
	metricsLbl.Font = Enum.Font.RobotoMono
	metricsLbl.TextSize = 11
	metricsLbl.TextWrapped = true
	metricsLbl.TextXAlignment = Enum.TextXAlignment.Left
	metricsLbl.TextYAlignment = Enum.TextYAlignment.Top
	metricsLbl.TextColor3 = UI.WarmCreamInk
	metricsLbl.ZIndex = 24
	metricsLbl.Text = "FPS: 60 | RTT: 0ms | RAM: 254 / 400 MB\nPARTS: 708 / 1200 | SRV P95: 0.8ms (<3.0ms)"
	metricsLbl.Parent = panel

	local liveOpsLbl = Instance.new("TextLabel")
	liveOpsLbl.Size = UDim2.new(1, -20, 0, 32)
	liveOpsLbl.Position = UDim2.fromOffset(10, 84)
	liveOpsLbl.BackgroundTransparency = 1
	liveOpsLbl.Font = Enum.Font.RobotoMono
	liveOpsLbl.TextSize = 10
	liveOpsLbl.TextWrapped = true
	liveOpsLbl.TextXAlignment = Enum.TextXAlignment.Left
	liveOpsLbl.TextColor3 = UI.AmberTube
	liveOpsLbl.ZIndex = 24
	liveOpsLbl.Text = "LIVE-OPS: Rush 60s · Vend x1.00 · Cap x3.50 · AI x1.00"
	liveOpsLbl.Parent = panel

	-- Private Server Party Host Controls Bar
	local hostRow = Instance.new("Frame")
	hostRow.Name = "PrivatePartyHostBar"
	hostRow.Size = UDim2.new(1, -20, 0, 38)
	hostRow.Position = UDim2.fromOffset(10, 120)
	hostRow.BackgroundTransparency = 1
	hostRow.ZIndex = 24
	hostRow.Parent = panel

	local hostHint = Instance.new("TextLabel")
	hostHint.Size = UDim2.new(1, 0, 0, 13)
	hostHint.BackgroundTransparency = 1
	hostHint.Font = Enum.Font.GothamBold
	hostHint.TextSize = 9
	hostHint.TextXAlignment = Enum.TextXAlignment.Left
	hostHint.TextColor3 = UI.BrassKicker
	hostHint.ZIndex = 24
	hostHint.Text = "🎉 私人派對房主控制器 · PRIVATE PARTY HOST:"
	hostHint.Parent = hostRow

	for idx, wm in WEATHER_MODES do
		local wBtn = Instance.new("TextButton")
		wBtn.Name = `PartyWeather_{wm.key}`
		wBtn.Size = UDim2.fromOffset(58, 22)
		wBtn.Position = UDim2.fromOffset((idx - 1) * 62, 15)
		wBtn.BackgroundColor3 = UI.IronPrompt
		wBtn.BorderSizePixel = 0
		wBtn.Font = Enum.Font.GothamBold
		wBtn.TextSize = 10
		wBtn.TextColor3 = UI.AmberTube
		wBtn.ZIndex = 25
		wBtn.Text = wm.label
		wBtn.Parent = hostRow

		local wst = Instance.new("UIStroke")
		wst.Color = UI.IronDivider
		wst.Thickness = 1
		wst.Parent = wBtn

		wBtn.Activated:Connect(function()
			partyOverrideRemote:FireServer("WEATHER", wm.key)
			HKNeonTheme.playStarterFlicker(panel)
		end)
	end

	local rushBtn = Instance.new("TextButton")
	rushBtn.Name = "PartyRotateRushBtn"
	rushBtn.Size = UDim2.fromOffset(78, 22)
	rushBtn.Position = UDim2.fromOffset(250, 15)
	rushBtn.BackgroundColor3 = UI.IronPrompt
	rushBtn.BorderSizePixel = 0
	rushBtn.Font = Enum.Font.GothamBold
	rushBtn.TextSize = 10
	rushBtn.TextColor3 = UI.JadeTube
	rushBtn.ZIndex = 25
	rushBtn.Text = "🔥轉旺街"
	rushBtn.Parent = hostRow

	local rst = Instance.new("UIStroke")
	rst.Color = UI.JadeTube
	rst.Thickness = 1
	rst.Parent = rushBtn

	rushBtn.Activated:Connect(function()
		partyOverrideRemote:FireServer("NEXT_RUSH", "")
		HKNeonTheme.playStarterFlicker(panel)
	end)

	local cachedParts = 708
	local lastPartCountAt = 0.0

	local function togglePanel()
		panel.Visible = not panel.Visible
		if panel.Visible then
			cachedParts = countWorkspaceBaseParts()
			lastPartCountAt = os.clock()
			HKNeonTheme.playStarterFlicker(panel)
		end
	end

	togglePill.Activated:Connect(togglePanel)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if not gameProcessed and input.KeyCode == Enum.KeyCode.F3 then
			togglePanel()
		end
	end)

	local frames = 0
	local elapsed = 0.0
	local displayFps = 60

	RunService.Heartbeat:Connect(function(dt: number)
		frames += 1
		elapsed += dt
		if elapsed < 0.5 then
			return
		end
		displayFps = math.clamp(math.round(frames / math.max(0.01, elapsed)), 1, 240)
		frames = 0
		elapsed = 0.0

		if not panel.Visible then
			return
		end

		local now = os.clock()
		if now - lastPartCountAt >= 4.0 then
			cachedParts = countWorkspaceBaseParts()
			lastPartCountAt = now
		end

		local pingMs = 0
		pcall(function()
			pingMs = math.round(localPlayer:GetNetworkPing() * 1000)
		end)

		local ramMb = 254
		pcall(function()
			ramMb = math.round(Stats:GetTotalMemoryUsageMb())
		end)

		local srvP95 = tonumber(ReplicatedStorage:GetAttribute("ServerHealth_HeartbeatP95Ms")) or 0.9
		local snap = LiveOpsTuningConfig.readSnapshot()

		metricsLbl.Text = string.format(
			"FPS: %d | RTT: %dms (LagComp <=%dms) | RAM: %d/400MB\nPARTS: %d/1200 | SRV P95: %.2fms (<3.0ms) | %s",
			displayFps,
			pingMs,
			snap.lagCompMaxRewindMs,
			ramMb,
			cachedParts,
			srvP95,
			snap.softLaunchStage
		)

		liveOpsLbl.Text = string.format(
			"LIVE-OPS: Rush %ds · Vend x%.2f · Cap x%.2f · AI x%.2f · CoOp $%d",
			snap.rushWaveIntervalSecs,
			snap.vendingPriceMult,
			snap.maxPayoutMultiplier,
			snap.aiRivalDifficultyMult,
			snap.coopQuotaPerRunner
		)
	end)
end

return table.freeze(DiagnosticsOverlayUI)
