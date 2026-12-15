--!strict
-- Task P5.2 — 30-Second Non-Blocking Interactive FTUE ("Rookie First Run")
-- Zero blocking text modals: projects an Amber-Gold `#ffc56a` Neon Floor Guide Ribbon (`Beam`)
-- from the rookie courier directly to the nearest easy Green order slip (and then to its dropoff),
-- culminating in the `+$50` Rookie First-Delivery celebration burst!

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))

local HKNeonTheme = require(script.Parent:WaitForChild("HKNeonTheme"))

local FTUEController = {}

local worldSlips: { Types.WorldSlipDTO } = {}
local activeOrders: { Types.ActiveOrderDTO } = {}
local celebrationUntil = 0

function FTUEController.setWorldSlips(slips: { Types.WorldSlipDTO })
	worldSlips = slips
end

function FTUEController.setActiveOrders(orders: { Types.ActiveOrderDTO })
	activeOrders = orders
end

function FTUEController.onRookieBonusEarned()
	celebrationUntil = os.clock() + 3.8
end

local function pickBestRookieSlip(myPos: Vector3): Types.WorldSlipDTO?
	local bestGreen: Types.WorldSlipDTO? = nil
	local bestGreenD = math.huge
	local bestAny: Types.WorldSlipDTO? = nil
	local bestAnyD = math.huge

	for _, slip in worldSlips do
		local d = (slip.pickupPos - myPos).Magnitude
		if slip.tier == "green" and d < bestGreenD then
			bestGreenD = d
			bestGreen = slip
		end
		if d < bestAnyD then
			bestAnyD = d
			bestAny = slip
		end
	end
	return bestGreen or bestAny
end

function FTUEController.init(parentGui: ScreenGui)
	local UI = Constants.UI
	local localPlayer = Players.LocalPlayer

	-- Non-blocking Amber-Gold HK Neon FTUE Cue Strip (Top-Center below Guidance Banner)
	local cueBox = HKNeonTheme.createSignbox(
		"FTUERookieCueBox",
		UDim2.fromOffset(372, 36),
		UDim2.new(0.5, 0, 0, 56),
		Vector2.new(0.5, 0),
		"Amber",
		parentGui
	)
	cueBox.Visible = false

	local stepPill = Instance.new("TextLabel")
	stepPill.Size = UDim2.fromOffset(48, 22)
	stepPill.Position = UDim2.fromOffset(7, 7)
	stepPill.BackgroundColor3 = UI.AmberTube
	stepPill.BorderSizePixel = 0
	stepPill.Font = Enum.Font.GothamBlack
	stepPill.TextSize = 11
	stepPill.TextColor3 = UI.IronHousing
	stepPill.Text = "新手"
	stepPill.Parent = cueBox

	local cueText = Instance.new("TextLabel")
	cueText.Size = UDim2.new(1, -66, 1, 0)
	cueText.Position = UDim2.fromOffset(60, 0)
	cueText.BackgroundTransparency = 1
	cueText.Font = Enum.Font.GothamBold
	cueText.TextSize = 12
	cueText.TextXAlignment = Enum.TextXAlignment.Left
	cueText.TextColor3 = UI.WarmCreamInk
	cueText.Text = "跟琥珀光帶接第一張綠單 [F]"
	cueText.Parent = cueBox

	-- 3D Amber-Gold Neon Floor Guide Ribbon (`Beam` between two anchored Attachments)
	local ribbonHolder = Instance.new("Part")
	ribbonHolder.Name = "FTUEAmberGuideAnchor"
	ribbonHolder.Size = Vector3.new(0.5, 0.5, 0.5)
	ribbonHolder.Transparency = 1
	ribbonHolder.Anchored = true
	ribbonHolder.CanCollide = false
	ribbonHolder.CanQuery = false
	ribbonHolder.CanTouch = false
	ribbonHolder.Parent = workspace

	local att0 = Instance.new("Attachment")
	att0.Name = "FTUEStart"
	att0.Parent = ribbonHolder

	local att1 = Instance.new("Attachment")
	att1.Name = "FTUEEnd"
	att1.Parent = ribbonHolder

	local beam = Instance.new("Beam")
	beam.Name = "AmberRookieGuideRibbon"
	beam.Attachment0 = att0
	beam.Attachment1 = att1
	beam.FaceCamera = false
	beam.Width0 = 1.65
	beam.Width1 = 2.10
	beam.CurveSize0 = 4.0
	beam.CurveSize1 = -4.0
	beam.Segments = 16
	beam.LightEmission = 1.0
	beam.LightInfluence = 0.0
	beam.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0.0, UI.AmberTube),
		ColorSequenceKeypoint.new(0.5, UI.AmberCore),
		ColorSequenceKeypoint.new(1.0, UI.JadeTube),
	})
	beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0.0, 0.15),
		NumberSequenceKeypoint.new(0.85, 0.10),
		NumberSequenceKeypoint.new(1.0, 0.35),
	})
	beam.Enabled = false
	beam.Parent = ribbonHolder

	local lastCueStep = ""

	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		if now < celebrationUntil then
			beam.Enabled = false
			stepPill.BackgroundColor3 = UI.JadeTube
			stepPill.Text = "利是"
			cueText.TextColor3 = UI.JadeTube
			cueText.Text = "🎉 開工大吉 +$50 新手利是！解鎖疊單 & 道具機"
			if not cueBox.Visible then
				cueBox.Visible = true
				HKNeonTheme.playStarterFlicker(cueBox)
			end
			return
		end

		local ftueDone = localPlayer:GetAttribute("FTUECompleted") == true
		local phase = ReplicatedStorage:GetAttribute("MatchPhase")
		if ftueDone or phase ~= "ACTIVE_SHIFT" or localPlayer:GetAttribute("IsSpectator") == true then
			cueBox.Visible = false
			beam.Enabled = false
			return
		end

		local char = localPlayer.Character
		local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
		if not root then
			cueBox.Visible = false
			beam.Enabled = false
			return
		end

		local myPos = root.Position
		if #activeOrders > 0 then
			local ord = activeOrders[1]
			att0.WorldPosition = myPos + Vector3.new(0, -2.2, 0)
			att1.WorldPosition = ord.dropoffPos + Vector3.new(0, 1.5, 0)
			beam.Enabled = true
			cueBox.Visible = true
			stepPill.BackgroundColor3 = UI.JadeTube
			stepPill.Text = "送貨"
			cueText.TextColor3 = UI.WarmCreamInk
			cueText.Text = `響鈴 [Q] 開路 · 送去目標交貨點撳 [F] (+$50利是)`
			if lastCueStep ~= "DELIVER" then
				lastCueStep = "DELIVER"
				HKNeonTheme.playStarterFlicker(cueBox)
			end
		else
			local slip = pickBestRookieSlip(myPos)
			if slip then
				att0.WorldPosition = myPos + Vector3.new(0, -2.2, 0)
				att1.WorldPosition = slip.pickupPos + Vector3.new(0, 1.5, 0)
				beam.Enabled = true
				cueBox.Visible = true
				stepPill.BackgroundColor3 = UI.AmberTube
				stepPill.Text = "首單"
				cueText.TextColor3 = UI.AmberTube
				local dM = math.max(1, math.round((slip.pickupPos - myPos).Magnitude / Constants.STUDS_PER_METER))
				cueText.Text = `跟琥珀光帶 ({dM}m) 搵 {slip.titleZh} 長撳 [F] 接單！`
				if lastCueStep ~= "CLAIM" then
					lastCueStep = "CLAIM"
					HKNeonTheme.playStarterFlicker(cueBox)
				end
			else
				beam.Enabled = false
				cueBox.Visible = false
			end
		end
	end)
end

return table.freeze(FTUEController)
