--!strict
-- Phase 1B 6-Priority Single-Prompt Arbiter & Tactile HK Neon `#run-prompt` Signbox
-- Displays AT MOST 1 highest-priority action at any time to eliminate dense-alley mobile misfires:
--   Priority 1: Clutch Mid-Air Save / Catch Incoming Relay Parcel (Phase 3 hook)
--   Priority 2: Deliver Active Order at Target Counter / Rooftop (`[F]` instant tap)
--   Priority 3: Intercept ★ VIP (>1.5s) / Scoop Dropped Parcel (Phase 2/3 hook)
--   Priority 4: Claim Open Shop Order Slip (`[F]` 0.35s hold)
--   Priority 5: Two-Man Wall-Boost / Alley Sabotage Prop (Phase 3 hook)
--   Priority 6: Stairwell Ground <-> Rooftop Portal (`[E]` instant tap)

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))
local NavMarkersConfig = require(Shared:WaitForChild("Config"):WaitForChild("NavMarkersConfig"))

local HKNeonTheme = require(script.Parent:WaitForChild("HKNeonTheme"))

local PromptArbiter = {}

type CandidateAction = {
	kind: "DELIVER" | "CLAIM" | "STAIR_ROOF" | "STAIR_GROUND",
	priority: number,
	targetId: string,
	labelText: string,
	keyCode: Enum.KeyCode,
	keyGlyph: string,
	holdDuration: number,
	style: HKNeonTheme.TubeStyle,
}

local CLAIM_HOLD_SECS = 0.35
local ACTIVATE_RADIUS_STUDS = 13.5

local worldSlips: { Types.WorldSlipDTO } = {}
local activeOrders: { Types.ActiveOrderDTO } = {}
local currentAction: CandidateAction? = nil
local isHoldingKey = false
local holdElapsed = 0

function PromptArbiter.setWorldSlips(slips: { Types.WorldSlipDTO })
	worldSlips = slips
end

function PromptArbiter.setActiveOrders(orders: { Types.ActiveOrderDTO })
	activeOrders = orders
end

local function tierToTubeStyle(tier: Types.OrderTier): HKNeonTheme.TubeStyle
	if tier == "green" then
		return "Jade"
	elseif tier == "red" then
		return "Vermilion"
	else
		return "Amber"
	end
end

local function evaluateBestAction(myPos: Vector3): CandidateAction?
	-- Priority 2: Deliver Active Order
	for _, ord in activeOrders do
		if (ord.dropoffPos - myPos).Magnitude <= ACTIVATE_RADIUS_STUDS then
			return {
				kind = "DELIVER",
				priority = 2,
				targetId = ord.orderId,
				labelText = `交貨 · DELIVER {ord.titleZh}`,
				keyCode = Enum.KeyCode.F,
				keyGlyph = "F",
				holdDuration = 0,
				style = "Jade",
			}
		end
	end

	-- Priority 4: Claim Open Shop Order Slip (0.35s hold)
	local bestSlip: Types.WorldSlipDTO? = nil
	local bestSlipD = ACTIVATE_RADIUS_STUDS
	for _, slip in worldSlips do
		local d = (slip.pickupPos - myPos).Magnitude
		if d <= bestSlipD then
			bestSlipD = d
			bestSlip = slip
		end
	end
	if bestSlip then
		return {
			kind = "CLAIM",
			priority = 4,
			targetId = bestSlip.orderId,
			labelText = `接單 · {bestSlip.titleZh} (${bestSlip.baseFare})`,
			keyCode = Enum.KeyCode.F,
			keyGlyph = "F",
			holdDuration = CLAIM_HOLD_SECS,
			style = tierToTubeStyle(bestSlip.tier),
		}
	end

	-- Priority 6: Stairwell Ground <-> Rooftop Portal
	for _, stair in (NavMarkersConfig.stairs :: { any }) do
		local gPos = Vector3.new(stair.xSt, 3.0, stair.zSt)
		local rPos = Vector3.new(stair.xSt, stair.roofYSt + 3.0, stair.zSt)
		if (gPos - myPos).Magnitude <= 12.0 then
			return {
				kind = "STAIR_ROOF",
				priority = 6,
				targetId = stair.stairId,
				labelText = "上天台捷徑 · TO ROOFTOP",
				keyCode = Enum.KeyCode.E,
				keyGlyph = "E",
				holdDuration = 0,
				style = "Amber",
			}
		elseif (rPos - myPos).Magnitude <= 14.0 then
			return {
				kind = "STAIR_GROUND",
				priority = 6,
				targetId = stair.stairId,
				labelText = "落街巷 · TO STREET",
				keyCode = Enum.KeyCode.E,
				keyGlyph = "E",
				holdDuration = 0,
				style = "Amber",
			}
		end
	end

	return nil
end

function PromptArbiter.init(parentGui: ScreenGui)
	ProximityPromptService.MaxPromptsVisible = 1

	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local claimRemote = remotes:WaitForChild("ClaimOrder") :: RemoteEvent
	local deliverRemote = remotes:WaitForChild("DeliverOrder") :: RemoteEvent
	local stairRemote = remotes:WaitForChild("UseStairPortal") :: RemoteEvent

	local UI = Constants.UI

	-- Tactile HK Neon Prompt Signbox (#run-prompt)
	local promptBox = HKNeonTheme.createSignbox(
		"SinglePriorityPrompt",
		UDim2.fromOffset(274, 46),
		UDim2.new(0.5, 0, 1, -92),
		Vector2.new(0.5, 1),
		"Jade",
		parentGui
	)
	promptBox.BackgroundColor3 = UI.IronPrompt
	promptBox.Visible = false

	local tapButton = Instance.new("TextButton")
	tapButton.Name = "TouchTrigger"
	tapButton.Size = UDim2.fromScale(1, 1)
	tapButton.BackgroundTransparency = 1
	tapButton.Text = ""
	tapButton.Parent = promptBox

	local promptText = Instance.new("TextLabel")
	promptText.Size = UDim2.new(1, -52, 1, -6)
	promptText.Position = UDim2.fromOffset(12, 0)
	promptText.BackgroundTransparency = 1
	promptText.Font = Enum.Font.GothamBold
	promptText.TextSize = 13
	promptText.TextXAlignment = Enum.TextXAlignment.Left
	promptText.TextColor3 = UI.WarmCreamInk
	promptText.Text = "接單 · CLAIM ORDER"
	promptText.Parent = promptBox

	local keyCap = Instance.new("TextLabel")
	keyCap.Name = "BrassKeyCap"
	keyCap.Size = UDim2.fromOffset(28, 26)
	keyCap.AnchorPoint = Vector2.new(1, 0.5)
	keyCap.Position = UDim2.new(1, -10, 0.5, -2)
	keyCap.BackgroundColor3 = Color3.fromHex("#2b211b")
	keyCap.BorderSizePixel = 0
	keyCap.Font = Enum.Font.RobotoMono
	keyCap.TextSize = 14
	keyCap.TextColor3 = UI.AmberTube
	keyCap.Text = "F"
	keyCap.Parent = promptBox

	local keyStroke = Instance.new("UIStroke")
	keyStroke.Color = UI.BrassKicker
	keyStroke.Thickness = 1.4
	keyStroke.Parent = keyCap

	-- Recessed 4px HK Neon Glass-Filament Hold Bar
	local holdTrack = Instance.new("Frame")
	holdTrack.Size = UDim2.new(1, -12, 0, 4)
	holdTrack.Position = UDim2.new(0, 6, 1, -7)
	holdTrack.BackgroundColor3 = UI.UnlitGlassTrack
	holdTrack.BorderSizePixel = 0
	holdTrack.Parent = promptBox

	local holdFill = Instance.new("Frame")
	holdFill.Size = UDim2.fromScale(0, 1)
	holdFill.BackgroundColor3 = UI.JadeTube
	holdFill.BorderSizePixel = 0
	holdFill.Parent = holdTrack

	local outerStroke = promptBox:FindFirstChild("NeonOuterBloom") :: UIStroke?

	local function executeAction(act: CandidateAction)
		isHoldingKey = false
		holdElapsed = 0
		holdFill.Size = UDim2.fromScale(0, 1)

		if act.kind == "DELIVER" then
			deliverRemote:FireServer()
		elseif act.kind == "CLAIM" then
			claimRemote:FireServer(act.targetId)
		elseif act.kind == "STAIR_ROOF" or act.kind == "STAIR_GROUND" then
			stairRemote:FireServer(act.targetId)
		end
	end

	local function beginTrigger()
		local act = currentAction
		if not act then
			return
		end
		if act.holdDuration <= 0 then
			executeAction(act)
		else
			isHoldingKey = true
			holdElapsed = 0
		end
	end

	local function endTrigger()
		isHoldingKey = false
		holdElapsed = 0
		holdFill.Size = UDim2.fromScale(0, 1)
	end

	tapButton.MouseButton1Down:Connect(beginTrigger)
	tapButton.MouseButton1Up:Connect(endTrigger)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then
			return
		end
		local act = currentAction
		if not act then
			return
		end
		if
			input.KeyCode == act.keyCode
			or input.KeyCode == Enum.KeyCode.ButtonX
			or (act.keyCode == Enum.KeyCode.E and input.KeyCode == Enum.KeyCode.ButtonY)
		then
			beginTrigger()
		end
	end)

	UserInputService.InputEnded:Connect(function(input: InputObject)
		if
			input.KeyCode == Enum.KeyCode.F
			or input.KeyCode == Enum.KeyCode.E
			or input.KeyCode == Enum.KeyCode.ButtonX
			or input.KeyCode == Enum.KeyCode.ButtonY
		then
			endTrigger()
		end
	end)

	local localPlayer = Players.LocalPlayer
	local lastTargetKey = ""

	RunService.RenderStepped:Connect(function(dt: number)
		local char = localPlayer.Character
		local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
		if not root then
			promptBox.Visible = false
			currentAction = nil
			return
		end

		local best = evaluateBestAction(root.Position)
		currentAction = best

		if not best then
			promptBox.Visible = false
			lastTargetKey = ""
			isHoldingKey = false
			holdElapsed = 0
			return
		end

		local targetKey = `{best.kind}:{best.targetId}`
		if targetKey ~= lastTargetKey then
			lastTargetKey = targetKey
			holdElapsed = 0
			promptText.Text = best.labelText
			keyCap.Text = best.keyGlyph
			local accent = if best.style == "Jade"
				then UI.JadeTube
				elseif best.style == "Vermilion" then UI.VermilionTube
				else UI.AmberTube
			if outerStroke then
				outerStroke.Color = accent
			end
			holdFill.BackgroundColor3 = accent
			keyCap.TextColor3 = accent
			holdTrack.Visible = best.holdDuration > 0
			promptBox.Visible = true
		end

		if isHoldingKey and best.holdDuration > 0 then
			holdElapsed += dt
			local alpha = math.clamp(holdElapsed / best.holdDuration, 0, 1)
			holdFill.Size = UDim2.fromScale(alpha, 1)
			if alpha >= 1.0 then
				executeAction(best)
			end
		else
			holdFill.Size = UDim2.fromScale(0, 1)
		end
	end)
end

return table.freeze(PromptArbiter)
