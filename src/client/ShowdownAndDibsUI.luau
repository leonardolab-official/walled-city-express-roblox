--!strict
-- Phase 2B Call-Dibs Bell [Q], 45-Stud Rival Convergence Radar & 1.6s Bell-Mash Counter Showdown UI
-- Implements Master Plan A2:
--   - `[Q]` / Gamepad `ButtonB` / Mobile `🔔` button rings courier bell & calls Dibs within 25 studs
--   - 45-stud Rival Closing Alert Tube ("對手迫近 XXm · RIVAL CLOSING") in Cinnabar Vermilion (#ff4a38)
--   - 1.6s Dual-Tube Tug-of-War Counter Showdown Meter ("搶單對決!")

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))

local HKNeonTheme = require(script.Parent:WaitForChild("HKNeonTheme"))
local GuidanceController = require(script.Parent:WaitForChild("GuidanceController"))

local ShowdownAndDibsUI = {}

local latestStandings: { Types.RivalLeaderboardEntryDTO } = {}
local activeShowdownId: string? = nil

function ShowdownAndDibsUI.setStandings(standings: { Types.RivalLeaderboardEntryDTO })
	latestStandings = standings
end

function ShowdownAndDibsUI.init(parentGui: ScreenGui, onSlash: (glyph: string, color: Color3) -> ())
	local UI = Constants.UI
	local localPlayer = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local callDibsRemote = remotes:WaitForChild("CallDibs") :: RemoteEvent
	local showdownTapRemote = remotes:WaitForChild("ShowdownTap") :: RemoteEvent
	local showdownStateRemote = remotes:WaitForChild("ShowdownState") :: RemoteEvent

	-- 1. Top-Center Vermilion Rival Convergence Alert Tube ("對手迫近 XXm · RIVAL CLOSING")
	local rivalAlertBox = HKNeonTheme.createSignbox(
		"RivalClosingAlert",
		UDim2.fromOffset(278, 30),
		UDim2.new(0.5, 0, 0, 56),
		Vector2.new(0.5, 0),
		"Vermilion",
		parentGui
	)
	rivalAlertBox.Visible = false

	local rivalAlertLbl = Instance.new("TextLabel")
	rivalAlertLbl.Size = UDim2.fromScale(1, 1)
	rivalAlertLbl.BackgroundTransparency = 1
	rivalAlertLbl.Font = Enum.Font.GothamBold
	rivalAlertLbl.TextSize = 12
	rivalAlertLbl.TextColor3 = UI.VermilionTube
	rivalAlertLbl.Text = "對手迫近 18m · RIVAL CLOSING"
	rivalAlertLbl.Parent = rivalAlertBox

	-- 2. Mobile / Touch Dedicated Courier Bell `[Q]` Button (Right Thumb Arc)
	local bellBtnBox = HKNeonTheme.createSignbox(
		"CourierBellButton",
		UDim2.fromOffset(112, 40),
		UDim2.new(1, -196, 1, -24),
		Vector2.new(1, 1),
		"Amber",
		parentGui
	)

	local bellBtn = Instance.new("TextButton")
	bellBtn.Size = UDim2.fromScale(1, 1)
	bellBtn.BackgroundTransparency = 1
	bellBtn.Font = Enum.Font.GothamBold
	bellBtn.TextSize = 13
	bellBtn.TextColor3 = UI.AmberTube
	bellBtn.Text = "🔔 響鈴 [Q]"
	bellBtn.Parent = bellBtnBox

	-- 3. Center-Screen 1.6s Bell-Mash Counter Showdown Signbox
	local sdBox = HKNeonTheme.createSignbox(
		"CounterShowdownBox",
		UDim2.fromOffset(352, 118),
		UDim2.fromScale(0.5, 0.56),
		Vector2.new(0.5, 0.5),
		"TriTube",
		parentGui
	)
	sdBox.ZIndex = 18
	sdBox.Visible = false

	local sdHeader = Instance.new("TextLabel")
	sdHeader.Size = UDim2.new(1, -20, 0, 24)
	sdHeader.Position = UDim2.fromOffset(10, 8)
	sdHeader.BackgroundTransparency = 1
	sdHeader.Font = Enum.Font.GothamBlack
	sdHeader.TextSize = 16
	sdHeader.TextColor3 = UI.WarmCreamInk
	sdHeader.ZIndex = 19
	sdHeader.Text = "搶單對決 · COUNTER SHOWDOWN!"
	sdHeader.Parent = sdBox

	local sdSub = Instance.new("TextLabel")
	sdSub.Size = UDim2.new(1, -20, 0, 18)
	sdSub.Position = UDim2.fromOffset(10, 32)
	sdSub.BackgroundTransparency = 1
	sdSub.Font = Enum.Font.GothamBold
	sdSub.TextSize = 12
	sdSub.TextColor3 = UI.AmberTube
	sdSub.ZIndex = 19
	sdSub.Text = ""
	sdSub.Parent = sdBox

	-- Dual-Tube Tug-of-War Plasma Bar (Jade YOU left vs. Vermilion RIVAL right)
	local barTrack = Instance.new("Frame")
	barTrack.Size = UDim2.new(1, -24, 0, 18)
	barTrack.Position = UDim2.fromOffset(12, 56)
	barTrack.BackgroundColor3 = UI.VermilionTube
	barTrack.BorderSizePixel = 0
	barTrack.ZIndex = 19
	barTrack.Parent = sdBox

	local myFill = Instance.new("Frame")
	myFill.Size = UDim2.fromScale(0.5, 1)
	myFill.BackgroundColor3 = UI.JadeTube
	myFill.BorderSizePixel = 0
	myFill.ZIndex = 20
	myFill.Parent = barTrack

	local sdTapBtn = Instance.new("TextButton")
	sdTapBtn.Size = UDim2.new(1, -24, 0, 28)
	sdTapBtn.Position = UDim2.fromOffset(12, 82)
	sdTapBtn.BackgroundColor3 = UI.IronPrompt
	sdTapBtn.BorderSizePixel = 0
	sdTapBtn.Font = Enum.Font.RobotoMono
	sdTapBtn.TextSize = 13
	sdTapBtn.TextColor3 = UI.JadeTube
	sdTapBtn.ZIndex = 20
	sdTapBtn.Text = "狂撳 [Q] / [F] / TAP! (0 vs 0)"
	sdTapBtn.Parent = sdBox

	local function handleBellOrTap()
		if activeShowdownId then
			showdownTapRemote:FireServer()
		else
			callDibsRemote:FireServer()
			HKNeonTheme.playStarterFlicker(bellBtnBox)
		end
	end

	bellBtn.Activated:Connect(handleBellOrTap)
	sdTapBtn.Activated:Connect(function()
		if activeShowdownId then
			showdownTapRemote:FireServer()
		end
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then
			return
		end
		if input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.ButtonB then
			handleBellOrTap()
		elseif activeShowdownId and (input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.ButtonX) then
			showdownTapRemote:FireServer()
		end
	end)

	ReplicatedStorage:GetAttributeChangedSignal("MatchPhase"):Connect(function()
		if tostring(ReplicatedStorage:GetAttribute("MatchPhase") or "ACTIVE_SHIFT") ~= "ACTIVE_SHIFT" then
			activeShowdownId = nil
			sdBox.Visible = false
			rivalAlertBox.Visible = false
		end
	end)

	showdownStateRemote.OnClientEvent:Connect(function(sd: Types.ShowdownStateDTO)
		if sd.resolvedWinnerName == "SHIFT_ENDED" then
			activeShowdownId = nil
			sdBox.Visible = false
			return
		end
		if sd.resolvedWinnerName then
			activeShowdownId = nil
			if sd.didWin then
				onSlash("搶!", UI.JadeTube)
				sdHeader.Text = "搶單成功 · YOU SNATCHED IT!"
			else
				onSlash("衝!", UI.AmberTube)
				sdHeader.Text = "回氣加速 +$10 · REBOUND SPRINT!"
			end
			task.delay(0.75, function()
				if activeShowdownId == nil then
					sdBox.Visible = false
				end
			end)
			return
		end

		if activeShowdownId ~= sd.showdownId then
			activeShowdownId = sd.showdownId
			sdHeader.Text = "搶單對決 · COUNTER SHOWDOWN!"
			sdBox.Visible = true
			HKNeonTheme.playStarterFlicker(sdBox)
			onSlash("搶!", UI.VermilionTube)
		end

		sdSub.Text = `{sd.titleZh} (${sd.baseFare}) · VS {sd.opponentName} ({string.format("%.1fs", sd.remainingSecs)})`
		local total = math.max(1, sd.myTaps + sd.oppTaps)
		myFill.Size = UDim2.fromScale(math.clamp(sd.myTaps / total, 0.08, 0.92), 1)
		sdTapBtn.Text = `狂撳 [Q] / [F] / TAP! ({sd.myTaps} vs {sd.oppTaps})`
	end)

	-- 5 Hz 45-Stud Rival Convergence Radar Check
	local accum = 0
	RunService.Heartbeat:Connect(function(dt: number)
		accum += dt
		if accum < 0.2 then
			return
		end
		accum = 0

		if tostring(ReplicatedStorage:GetAttribute("MatchPhase") or "ACTIVE_SHIFT") ~= "ACTIVE_SHIFT" then
			rivalAlertBox.Visible = false
			return
		end

		local gState = GuidanceController.getState()
		if not gState.hasTarget or gState.isDropoff or ReplicatedStorage:GetAttribute("MatchMode") == "CoOpKaiTakRush" then
			rivalAlertBox.Visible = false
			return
		end

		local myId = `P_{localPlayer.UserId}`
		local closestRivalMeters: number? = nil
		local closestRivalName = ""

		for _, entry in latestStandings do
			if entry.id ~= myId and entry.worldPos then
				local dStuds = (entry.worldPos - gState.targetPos).Magnitude
				if dStuds <= Constants.RIVAL_RADAR_RADIUS_STUDS then
					local dM = math.max(1, math.round(dStuds / Constants.STUDS_PER_METER))
					if not closestRivalMeters or dM < closestRivalMeters then
						closestRivalMeters = dM
						closestRivalName = string.sub(entry.displayName, 1, 10)
					end
				end
			end
		end

		if closestRivalMeters then
			rivalAlertLbl.Text = `對手迫近 {closestRivalMeters}m ({closestRivalName}) · RIVAL CLOSING`
			if not rivalAlertBox.Visible then
				rivalAlertBox.Visible = true
				HKNeonTheme.playStarterFlicker(rivalAlertBox)
			end
		else
			rivalAlertBox.Visible = false
		end
	end)
end

return table.freeze(ShowdownAndDibsUI)
