--!strict
-- Task P5.1 — Polished 1987 Hong Kong Hand-Bent Glass Neon & Wrought-Iron Signbox UI Builder
-- Mirrors the exact tokens of styles/tokens.css, hud.css, boot-crt.css & delivery.json:
--   - 3-Layer Bent-Glass Neon Tubes (Jade #3dff88, Amber #ffc56a, Vermilion #ff4a38, TriTube 0-deg gradient)
--   - Black Ceramic Electrode Bend-Gaps + Notched Antique-Brass Inner Corner Fillets (`傳統招牌凹角金線`)
--   - Unlit Dark-Glass Ghost Filaments (`#261814`) for zero-jitter tabular readouts
--   - Optional 1987 `#crt` Wet-Glass / Trinitron Edge Vignette (`Off` by default on `< 750px` mobile handsets)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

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

	-- Layer 2 & 3: Inner White-Hot Filament Core, Ceramic Bend-Gap Caps & Brass Corner Fillets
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

		-- 4 Corner Black Ceramic Electrode Sleeves (`屈管黑膠電極套`) + Antique Brass Inner Fillets (`凹角金線`)
		local corners = {
			{ Vector2.new(0, 0), UDim2.fromScale(0, 0), UDim2.fromOffset(4, 4) },
			{ Vector2.new(1, 0), UDim2.fromScale(1, 0), UDim2.new(1, -4, 0, 4) },
			{ Vector2.new(0, 1), UDim2.fromScale(0, 1), UDim2.new(0, 4, 1, -4) },
			{ Vector2.new(1, 1), UDim2.fromScale(1, 1), UDim2.new(1, -4, 1, -4) },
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

			local fillet = Instance.new("Frame")
			fillet.Name = `BrassFillet_{idx}`
			fillet.Size = UDim2.fromOffset(4, 4)
			fillet.AnchorPoint = c[1]
			fillet.Position = c[3]
			fillet.BackgroundTransparency = 0.35
			fillet.BackgroundColor3 = UI.BrassFillet
			fillet.BorderSizePixel = 0
			fillet.Parent = box
		end
	else
		local _ = haloCol
	end

	return box
end

-- Places a faint `#261814` unlit dark-glass ghost filament behind tabular numbers (zero-jitter width lock)
function HKNeonTheme.attachGhostFilament(targetLabel: TextLabel, ghostSample: string): TextLabel
	local ghost = Instance.new("TextLabel")
	ghost.Name = "UnlitGhostFilament"
	ghost.Size = targetLabel.Size
	ghost.Position = targetLabel.Position
	ghost.AnchorPoint = targetLabel.AnchorPoint
	ghost.BackgroundTransparency = 1
	ghost.Font = targetLabel.Font
	ghost.TextSize = targetLabel.TextSize
	ghost.TextXAlignment = targetLabel.TextXAlignment
	ghost.TextYAlignment = targetLabel.TextYAlignment
	ghost.TextColor3 = Color3.fromHex("#261814")
	ghost.TextTransparency = 0.22
	ghost.ZIndex = math.max(1, targetLabel.ZIndex - 1)
	ghost.Text = ghostSample
	ghost.Parent = targetLabel.Parent
	targetLabel.ZIndex = ghost.ZIndex + 1
	return ghost
end

-- Optional 1987 Wet-Glass / Trinitron Edge Vignette (`#crt`, Off by default on `< 750px` mobile handsets; `[V]` toggle)
function HKNeonTheme.createWetGlassVignette(parentGui: ScreenGui): Frame
	local vignette = Instance.new("Frame")
	vignette.Name = "WetGlassCRTVignette"
	vignette.Size = UDim2.fromScale(1, 1)
	vignette.BackgroundTransparency = 1
	vignette.BorderSizePixel = 0
	vignette.ZIndex = 2
	vignette.Parent = parentGui

	local bezelStroke = Instance.new("UIStroke")
	bezelStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	bezelStroke.Thickness = 14
	bezelStroke.Color = Color3.fromHex("#070504")
	bezelStroke.Transparency = 0.55
	bezelStroke.Parent = vignette

	local cam = workspace.CurrentCamera
	local vpHeight = if cam then cam.ViewportSize.Y else 900
	local isSmallHandset = UserInputService.TouchEnabled and vpHeight < 750
	vignette.Visible = not isSmallHandset

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if not gameProcessed and input.KeyCode == Enum.KeyCode.V then
			vignette.Visible = not vignette.Visible
		end
	end)

	return vignette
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

return table.freeze(HKNeonTheme)
