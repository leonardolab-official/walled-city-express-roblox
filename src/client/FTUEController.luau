--!strict
-- Task P5.2 — 30-Second Non-Blocking Interactive FTUE ("Rookie First Run"):
--   - Active ONLY when `LifetimeDeliveries == 0` during `ACTIVE_SHIFT` (zero blocking text modals!)
--   - Renders a glowing Amber-Gold `#ffc56a` Floor Guide Ribbon (`Beam`) linking the rookie courier
--     along the live 3D A* path to their nearby guaranteed Green Errand (`<= 95 studs`) and dropoff
--   - Displays concise bilingual neon cues (`① 接單 GRAB [F]` -> `🔔 響鈴 [Q]` -> `② 交貨 DELIVER [F]`)
--   - Celebrates completion with a `+$50` Rookie Bonus neon burst before retiring permanently

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))

local HKNeonTheme = require(script.Parent:WaitForChild("HKNeonTheme"))
local GuidanceController = require(script.Parent:WaitForChild("GuidanceController"))

local FTUEController = {}

function FTUEController.init(parentGui: ScreenGui)
	local UI = Constants.UI
	local localPlayer = Players.LocalPlayer

	-- Non-blocking Top-Center FTUE Cue Ribbon Signbox
	local cueBox = HKNeonTheme.createSignbox(
		"FTUERookieCueStrip",
		UDim2.fromOffset(428, 34),
		UDim2.new(0.5, 0, 0, 88),
		Vector2.new(0.5, 0),
		"Amber",
		parentGui
	)
	cueBox.Visible = false

	local cueStroke = cueBox:FindFirstChild("NeonOuterBloom") :: UIStroke?
	local cueLabel = Instance.new("TextLabel")
	cueLabel.Size = UDim2.new(1, -16, 1, 0)
	cueLabel.Position = UDim2.fromOffset(8, 0)
	cueLabel.BackgroundTransparency = 1
	cueLabel.Font = Enum.Font.GothamBold
	cueLabel.TextSize = 12
	cueLabel.TextColor3 = UI.AmberTube
	cueLabel.Text = "① 新丁開工：跟住金光帶去舖頭按住 [F] 接單 (+$50 開張獎)！"
	cueLabel.Parent = cueBox

	-- 3D Amber-Gold Neon Floor Guide Ribbon (`Beam` between two invisible floor anchor Attachments)
	local ribbonHolder = Instance.new("Part")
	ribbonHolder.Name = "FTUEAmberGuideRibbonAnchor"
	ribbonHolder.Size = Vector3.new(0.5, 0.5, 0.5)
	ribbonHolder.Anchored = true
	ribbonHolder.Transparency = 1.0
	ribbonHolder.CanCollide = false
	ribbonHolder.CanQuery = false
	ribbonHolder.CanTouch = false
	ribbonHolder.CastShadow = false
	ribbonHolder.Parent = workspace

	local attStart = Instance.new("Attachment")
	attStart.Name = "RibbonStart"
	attStart.Parent = ribbonHolder

	local attMid = Instance.new("Attachment")
	attMid.Name = "RibbonMid"
	attMid.Parent = ribbonHolder

	local attEnd = Instance.new("Attachment")
	attEnd.Name = "RibbonEnd"
	attEnd.Parent = ribbonHolder

	local function makeRibbonBeam(name: string, a0: Attachment, a1: Attachment): Beam
		local bm = Instance.new("Beam")
		bm.Name = name
		bm.Attachment0 = a0
		bm.Attachment1 = a1
		bm.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0.0, UI.AmberTube),
			ColorSequenceKeypoint.new(0.5, UI.AmberCore),
			ColorSequenceKeypoint.new(1.0, UI.JadeTube),
		})
		bm.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0.0, 0.15),
			NumberSequenceKeypoint.new(1.0, 0.25),
		})
		bm.LightInfluence = 0.0
		bm.LightEmission = 0.85
		bm.Brightness = 2.4
		bm.Width0 = 1.45
		bm.Width1 = 1.05
		bm.FaceCamera = false
		bm.Segments = 12
		bm.Enabled = false
		bm.Parent = ribbonHolder
		return bm
	end

	local beamSeg1 = makeRibbonBeam("FTUERibbonSeg1", attStart, attMid)
	local beamSeg2 = makeRibbonBeam("FTUERibbonSeg2", attMid, attEnd)

	local celebratingUntil = 0.0
	local wasRookieZero = (tonumber(localPlayer:GetAttribute("LifetimeDeliveries")) or 0) == 0

	localPlayer:GetAttributeChangedSignal("LifetimeDeliveries"):Connect(function()
		local lifeDelivs = tonumber(localPlayer:GetAttribute("LifetimeDeliveries")) or 0
		if wasRookieZero and lifeDelivs >= 1 then
			wasRookieZero = false
			celebratingUntil = os.clock() + 4.0
			cueBox.Visible = true
			cueLabel.TextColor3 = UI.JadeTube
			if cueStroke then
				cueStroke.Color = UI.JadeTube
			end
			cueLabel.Text = "🎉 新丁開張獎 +$50！已解鎖 3 格疊單 & 汽水道具機！"
			HKNeonTheme.playStarterFlicker(cueBox)
		elseif lifeDelivs == 0 then
			wasRookieZero = true
		end
	end)

	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		if now < celebratingUntil then
			beamSeg1.Enabled = false
			beamSeg2.Enabled = false
			cueBox.Visible = true
			return
		end

		local lifeDelivs = tonumber(localPlayer:GetAttribute("LifetimeDeliveries")) or 0
		local inActiveShift = ReplicatedStorage:GetAttribute("MatchPhase") == "ACTIVE_SHIFT"
		local isSpectator = localPlayer:GetAttribute("IsSpectator") == true

		if lifeDelivs > 0 or not inActiveShift or isSpectator then
			cueBox.Visible = false
			beamSeg1.Enabled = false
			beamSeg2.Enabled = false
			return
		end

		local char = localPlayer.Character
		local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
		local gState = GuidanceController.getState()
		if not root or not gState.hasTarget then
			cueBox.Visible = false
			beamSeg1.Enabled = false
			beamSeg2.Enabled = false
			return
		end

		cueBox.Visible = true
		local startFloor = root.Position + Vector3.new(0, -2.3, 0)
		local wp1 = if #gState.waypoints >= 2
			then gState.waypoints[2] + Vector3.new(0, 0.45, 0)
			else startFloor:Lerp(gState.targetPos, 0.5)
		local endFloor = if #gState.waypoints >= 4
			then gState.waypoints[4] + Vector3.new(0, 0.45, 0)
			else gState.targetPos + Vector3.new(0, 0.55, 0)

		attStart.WorldPosition = startFloor
		attMid.WorldPosition = wp1
		attEnd.WorldPosition = endFloor
		beamSeg1.Enabled = true
		beamSeg2.Enabled = true

		if gState.isDropoff then
			cueLabel.TextColor3 = UI.JadeTube
			if cueStroke then
				cueStroke.Color = UI.JadeTube
			end
			cueLabel.Text = "② 跟住金光帶去目標舖頭撳 [F] 交貨拎 +$50 新丁獎！ · DELIVER [F]"
		else
			cueLabel.TextColor3 = UI.AmberTube
			if cueStroke then
				cueStroke.Color = UI.AmberTube
			end
			if gState.distanceMeters <= 7 then
				cueLabel.Text = "🔔 到舖頭喇！可撳 [Q] 響鈴霸單，再按住 [F] 接單！ · HOLD [F]"
			else
				cueLabel.Text = "① 新丁開工：跟住金光帶去綠單舖頭按住 [F] 接單！ · FOLLOW RIBBON"
			end
		end
	end)
end

return table.freeze(FTUEController)
