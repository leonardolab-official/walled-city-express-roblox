--!strict
-- Polished 1987 Hong Kong Hand-Bent Glass Neon & Wrought-Iron Signbox UI Builder
-- Mirrors the exact tokens of styles/tokens.css, hud.css, boot-crt.css & delivery.json

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Constants = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Constants"))
local UI = Constants.UI

local HKNeonTheme = {}

export type TubeStyle = "Jade" | "Amber" | "Vermilion" | "Iron" | "TriTube"

local function resolveTubeColors(style: TubeStyle): (Color3, Color3, Color3)
	if style == "Jade" then
		return UI.JadeCore, UI.JadeTube, UI.JadeHalo
	elseif style == "Amber" then
		return UI.AmberCore, UI.AmberTube, UI.AmberHalo
	elseif style == "Vermilion" then
		return UI.VermilionCore, UI.VermilionTube, UI.VermilionHalo
	else
		return UI.BrassKicker, UI.IronSlipBorder, UI.IronDivider
	end
end

-- Creates a sharp 0px-corner 1987 Kowloon Wrought-Iron Signbox with 3-Layer Bent-Glass Neon Tube Frame
function HKNeonTheme.createSignbox(
	name: string,
	size: UDim2,
	position: UDim2,
	anchorPoint: Vector2,
	style: TubeStyle,
	parent: Instance
): Frame
	local box = Instance.new("Frame")
	box.Name = name
	box.Size = size
	box.Position = position
	box.AnchorPoint = anchorPoint
	box.BackgroundColor3 = if style == "TriTube" then UI.IronModal else UI.IronHousing
	box.BackgroundTransparency = 0.04
	box.BorderSizePixel = 0
	box.Parent = parent

	-- Subtle vertical brushed iron-oxide sheen (#120806 -> #190d0a)
	local bgGrad = Instance.new("UIGradient")
	bgGrad.Rotation = 90
	bgGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(215, 198, 192)),
	})
	bgGrad.Parent = box

	local coreCol, tubeCol, haloCol = resolveTubeColors(style)

	-- Layer 1: Outer Neon Halo Frame
	local outerHalo = Instance.new("UIStroke")
	outerHalo.Name = "NeonOuterBloom"
	outerHalo.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	outerHalo.LineJoinMode = Enum.LineJoinMode.Miter
	outerHalo.Thickness = if style == "Iron" then 1.5 else 3.2
	outerHalo.Color = if style == "TriTube" then Color3.new(1, 1, 1) else tubeCol
	outerHalo.Transparency = if style == "Iron" then 0.15 else 0.08
	outerHalo.Parent = box

	if style == "TriTube" then
		-- Exact HTML signature tri-tube gradient: #ff4a38 (0%) -> #ffc56a (46%) -> #ffe7a4 (54%) -> #3dff88 (100%)
		local triGrad = Instance.new("UIGradient")
		triGrad.Rotation = 0
		triGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0.0, UI.VermilionTube),
			ColorSequenceKeypoint.new(0.46, UI.AmberTube),
			ColorSequenceKeypoint.new(0.54, UI.AmberMid),
			ColorSequenceKeypoint.new(1.0, UI.JadeTube),
		})
		triGrad.Parent = outerHalo
	end

	-- Layer 2 & 3: Inner White-Hot Filament Core & Antique Brass Corner Electrode Caps
	if style ~= "Iron" then
		local innerCore = Instance.new("Frame")
		innerCore.Name = "GlassFilamentCore"
		innerCore.Size = UDim2.new(1, -4, 1, -4)
		innerCore.Position = UDim2.fromOffset(2, 2)
		innerCore.BackgroundTransparency = 1
		innerCore.BorderSizePixel = 0
		innerCore.Parent = box

		local coreStroke = Instance.new("UIStroke")
		coreStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		coreStroke.LineJoinMode = Enum.LineJoinMode.Miter
		coreStroke.Thickness = 1
		coreStroke.Color = if style == "TriTube" then UI.AmberCore else coreCol
		coreStroke.Transparency = 0.25
		coreStroke.Parent = innerCore

		-- 4 Corner Wrought-Iron / Black Ceramic Electrode Sleeves (屈管黑膠電極套)
		local corners = {
			{ Vector2.new(0, 0), UDim2.fromScale(0, 0) },
			{ Vector2.new(1, 0), UDim2.fromScale(1, 0) },
			{ Vector2.new(0, 1), UDim2.fromScale(0, 1) },
			{ Vector2.new(1, 1), UDim2.fromScale(1, 1) },
		}
		for idx, c in corners do
			local cap = Instance.new("Frame")
			cap.Name = `ElectrodeCap_{idx}`
			cap.Size = UDim2.fromOffset(5, 5)
			cap.AnchorPoint = c[1]
			cap.Position = c[2]
			cap.BackgroundColor3 = UI.IronDivider
			cap.BorderSizePixel = 0
			cap.Parent = box
		end
	else
		local _ = haloCol
	end

	return box
end

-- Plays the 0.18s 50Hz Transformer Starter-Switch Ignition Flicker ("啪掣著燈")
function HKNeonTheme.playStarterFlicker(signbox: Frame)
	local stroke = signbox:FindFirstChild("NeonOuterBloom") :: UIStroke?
	if not stroke then
		return
	end
	task.spawn(function()
		local baseT = stroke.Transparency
		stroke.Transparency = 0.65
		task.wait(0.045)
		stroke.Transparency = 0.02
		task.wait(0.045)
		stroke.Transparency = 0.42
		task.wait(0.04)
		TweenService:Create(stroke, TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Transparency = baseT,
		}):Play()
	end)
end

-- Task P5.1 / Section 5.1.6: Optional 1987 Wet-Glass Noir Edge Vignette (`#crt` adaptation; Off on <750px handsets)
function HKNeonTheme.createWetGlassVignette(parentGui: ScreenGui): Frame
	local vignette = Instance.new("Frame")
	vignette.Name = "WetGlassNoirVignette"
	vignette.Size = UDim2.fromScale(1, 1)
	vignette.BackgroundTransparency = 1
	vignette.BorderSizePixel = 0
	vignette.Active = false
	vignette.ZIndex = 1
	vignette.Parent = parentGui

	local edgeStroke = Instance.new("UIStroke")
	edgeStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edgeStroke.Color = Color3.fromHex("#060404")
	edgeStroke.Thickness = 22
	edgeStroke.Transparency = 0.52
	edgeStroke.Parent = vignette

	local cam = workspace.CurrentCamera
	local vp = if cam then cam.ViewportSize else Vector2.new(1280, 720)
	local isCompactHandset = math.min(vp.X, vp.Y) < 750
	vignette.Visible = not isCompactHandset

	-- Subtle toggle pill in bottom-left margin so PC/Console/Mobile players can toggle `#crt` noir bezel anytime
	local toggleBtn = Instance.new("TextButton")
	toggleBtn.Name = "VignetteTogglePill"
	toggleBtn.Size = UDim2.fromOffset(66, 22)
	toggleBtn.Position = UDim2.new(0, 272, 1, -24)
	toggleBtn.AnchorPoint = Vector2.new(0, 1)
	toggleBtn.BackgroundColor3 = UI.IronHousing
	toggleBtn.BackgroundTransparency = 0.18
	toggleBtn.BorderSizePixel = 0
	toggleBtn.Font = Enum.Font.GothamBold
	toggleBtn.TextSize = 10
	toggleBtn.TextColor3 = if vignette.Visible then UI.BrassKicker else UI.IronDivider
	toggleBtn.Text = if vignette.Visible then "🎞️暗角 ON" else "🎞️暗角 OFF"
	toggleBtn.Parent = parentGui

	local pillStroke = Instance.new("UIStroke")
	pillStroke.Color = UI.IronDivider
	pillStroke.Thickness = 1
	pillStroke.Parent = toggleBtn

	toggleBtn.Activated:Connect(function()
		vignette.Visible = not vignette.Visible
		toggleBtn.TextColor3 = if vignette.Visible then UI.BrassKicker else UI.IronDivider
		toggleBtn.Text = if vignette.Visible then "🎞️暗角 ON" else "🎞️暗角 OFF"
	end)

	return vignette
end

return table.freeze(HKNeonTheme)
