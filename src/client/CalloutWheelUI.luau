--!strict
-- Task P4.4b — 6-Slice Bilingual HK Neon Callout Wheel (`EN` / `ZH-HK` / `JA`) & Spatial Speech Plaques
--   - `[C]` / Gamepad `DPadUp` / Mobile `💬 叫喊 [C]` toggles the 6-phrase HK Neon Callout Grid (`#120806` signbox)
--   - Quick keys `[1]..[6]` while open (or direct tap) fire `SendCallout` (`PASS_HERE`, `HELP_CARRY`, `ON_ROOF`,
--     `WATCH_OUT`, `NICE_CATCH`, `HAHA_SORRY`) — triggering both teammate alerts and 1P AI squadmate handoffs!
--   - Renders a 3.2s 3D HK Neon `BillboardGui` callout plaque at the speaker's world position + HUD callout ticker.

local LocalizationService = game:GetService("LocalizationService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))

local HKNeonTheme = require(script.Parent:WaitForChild("HKNeonTheme"))

local CalloutWheelUI = {}

type WheelOption = {
	id: Types.CalloutId,
	zh: string,
	en: string,
	ja: string,
	style: HKNeonTheme.TubeStyle,
}

local WHEEL_OPTIONS: { WheelOption } = {
	{ id = "PASS_HERE", zh = "掟過嚟！", en = "Pass it here!", ja = "こっちへ投げて！", style = "Jade" },
	{ id = "HELP_CARRY", zh = "幫手抬！", en = "Help carry!", ja = "一緒に運んで！", style = "Amber" },
	{ id = "ON_ROOF", zh = "喺天台！", en = "On the roof!", ja = "屋上にいるぞ！", style = "Amber" },
	{ id = "WATCH_OUT", zh = "小心呀！", en = "Watch out!", ja = "気をつけて！", style = "Vermilion" },
	{ id = "NICE_CATCH", zh = "接得好！", en = "Nice catch!", ja = "ナイスキャッチ！", style = "Jade" },
	{ id = "HAHA_SORRY", zh = "唔好意思！", en = "Haha sorry!", ja = "ごめんごめん！", style = "Vermilion" },
}

local function formatLocalizedPhrase(zh: string, en: string, ja: string): string
	local locale = string.lower(LocalizationService.RobloxLocaleId or "en-us")
	if string.find(locale, "ja") then
		return `{zh} · {ja}`
	end
	return `{zh} · {en}`
end

local function spawnWorldCalloutPlaque(dto: Types.CalloutBroadcastDTO)
	local anchor = Instance.new("Part")
	anchor.Name = "CalloutSpeechAnchor"
	anchor.Size = Vector3.new(0.4, 0.4, 0.4)
	anchor.Position = dto.worldPos + Vector3.new(0, 5.8, 0)
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1.0
	anchor.Parent = workspace

	local bbg = Instance.new("BillboardGui")
	bbg.Size = UDim2.fromOffset(188, 42)
	bbg.AlwaysOnTop = true
	bbg.MaxDistance = 135
	bbg.Parent = anchor

	local plate = Instance.new("Frame")
	plate.Size = UDim2.fromScale(1, 1)
	plate.BackgroundColor3 = Constants.UI.IronHousing
	plate.BackgroundTransparency = 0.05
	plate.BorderSizePixel = 0
	plate.Parent = bbg

	local isAlert = (dto.calloutId == "WATCH_OUT" or dto.calloutId == "HAHA_SORRY")
	local stroke = Instance.new("UIStroke")
	stroke.Color = if isAlert then Constants.UI.VermilionTube else Constants.UI.JadeTube
	stroke.Thickness = 2
	stroke.Parent = plate

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -10, 1, 0)
	lbl.Position = UDim2.fromOffset(5, 0)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 12
	lbl.TextColor3 = Constants.UI.WarmCreamInk
	lbl.Text = `💬 {string.sub(dto.senderName, 1, 8)}: {dto.textZh}`
	lbl.Parent = plate

	TweenService:Create(anchor, TweenInfo.new(2.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = dto.worldPos + Vector3.new(0, 8.2, 0),
	}):Play()

	task.delay(2.85, function()
		anchor:Destroy()
	end)
end

function CalloutWheelUI.init(parentGui: ScreenGui)
	local UI = Constants.UI
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local sendCalloutRemote = remotes:WaitForChild("SendCallout") :: RemoteEvent
	local broadcastCalloutRemote = remotes:WaitForChild("BroadcastCallout") :: RemoteEvent

	-- 1. Toggle Button (`💬 叫喊 [C]`, Bottom-Left Street Comms Corner)
	local toggleBox = HKNeonTheme.createSignbox(
		"CalloutWheelToggle",
		UDim2.fromOffset(118, 36),
		UDim2.new(0, 16, 1, -24),
		Vector2.new(0, 1),
		"Amber",
		parentGui
	)

	local toggleBtn = Instance.new("TextButton")
	toggleBtn.Size = UDim2.fromScale(1, 1)
	toggleBtn.BackgroundTransparency = 1
	toggleBtn.Font = Enum.Font.GothamBold
	toggleBtn.TextSize = 12
	toggleBtn.TextColor3 = UI.AmberTube
	toggleBtn.Text = "💬 叫喊 [C]"
	toggleBtn.Parent = toggleBox

	-- 2. Live Spatial Callout Toast Feed (above `[C]` button)
	local toastBox = HKNeonTheme.createSignbox(
		"CalloutToastPlate",
		UDim2.fromOffset(276, 32),
		UDim2.new(0, 16, 1, -68),
		Vector2.new(0, 1),
		"Jade",
		parentGui
	)
	toastBox.Visible = false

	local toastLbl = Instance.new("TextLabel")
	toastLbl.Size = UDim2.new(1, -12, 1, 0)
	toastLbl.Position = UDim2.fromOffset(6, 0)
	toastLbl.BackgroundTransparency = 1
	toastLbl.Font = Enum.Font.GothamBold
	toastLbl.TextSize = 12
	toastLbl.TextXAlignment = Enum.TextXAlignment.Left
	toastLbl.TextColor3 = UI.WarmCreamInk
	toastLbl.Text = ""
	toastLbl.Parent = toastBox

	-- 3. 6-Slice Bilingual HK Neon Callout Wheel Modal (`2 x 3` Radial/Tactile Signbox)
	local wheelModal = HKNeonTheme.createSignbox(
		"CalloutWheelModal",
		UDim2.fromOffset(412, 162),
		UDim2.fromScale(0.5, 0.54),
		Vector2.new(0.5, 0.5),
		"TriTube",
		parentGui
	)
	wheelModal.ZIndex = 21
	wheelModal.Visible = false

	local header = Instance.new("TextLabel")
	header.Size = UDim2.new(1, -16, 0, 22)
	header.Position = UDim2.fromOffset(10, 6)
	header.BackgroundTransparency = 1
	header.Font = Enum.Font.GothamBold
	header.TextSize = 12
	header.TextXAlignment = Enum.TextXAlignment.Left
	header.TextColor3 = UI.BrassKicker
	header.ZIndex = 22
	header.Text = "💬 街坊暗號 · STREET CALLOUT WHEEL [C]"
	header.Parent = wheelModal

	local function fireOption(opt: WheelOption)
		wheelModal.Visible = false
		sendCalloutRemote:FireServer(opt.id)
		HKNeonTheme.playStarterFlicker(toggleBox)
	end

	for idx, opt in WHEEL_OPTIONS do
		local colIdx = (idx - 1) % 2
		local rowIdx = math.floor((idx - 1) / 2)
		local btn = Instance.new("TextButton")
		btn.Name = `CalloutSlice_{idx}`
		btn.Size = UDim2.fromOffset(192, 36)
		btn.Position = UDim2.fromOffset(10 + colIdx * 200, 32 + rowIdx * 41)
		btn.BackgroundColor3 = UI.IronPrompt
		btn.BorderSizePixel = 0
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 12
		btn.ZIndex = 22
		btn.TextColor3 = if opt.style == "Jade"
			then UI.JadeTube
			elseif opt.style == "Vermilion" then UI.VermilionTube
			else UI.AmberTube
		btn.Text = `[{idx}] {formatLocalizedPhrase(opt.zh, opt.en, opt.ja)}`
		btn.Parent = wheelModal

		local st = Instance.new("UIStroke")
		st.Color = btn.TextColor3
		st.Thickness = 1.3
		st.Transparency = 0.25
		st.Parent = btn

		btn.Activated:Connect(function()
			fireOption(opt)
		end)
	end

	local function toggleWheel()
		wheelModal.Visible = not wheelModal.Visible
		if wheelModal.Visible then
			HKNeonTheme.playStarterFlicker(wheelModal)
		end
	end

	toggleBtn.Activated:Connect(toggleWheel)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then
			return
		end
		if input.KeyCode == Enum.KeyCode.C or input.KeyCode == Enum.KeyCode.DPadUp then
			toggleWheel()
		elseif wheelModal.Visible then
			local keyMap: { [Enum.KeyCode]: number } = {
				[Enum.KeyCode.One] = 1,
				[Enum.KeyCode.Two] = 2,
				[Enum.KeyCode.Three] = 3,
				[Enum.KeyCode.Four] = 4,
				[Enum.KeyCode.Five] = 5,
				[Enum.KeyCode.Six] = 6,
			}
			local pick = keyMap[input.KeyCode]
			if pick and WHEEL_OPTIONS[pick] then
				fireOption(WHEEL_OPTIONS[pick])
			end
		end
	end)

	local toastSeq = 0
	broadcastCalloutRemote.OnClientEvent:Connect(function(dto: Types.CalloutBroadcastDTO)
		spawnWorldCalloutPlaque(dto)
		toastSeq += 1
		local mySeq = toastSeq
		toastLbl.Text = `💬 {string.sub(dto.senderName, 1, 10)}: {formatLocalizedPhrase(dto.textZh, dto.textEn, dto.textJa)}`
		toastBox.Visible = true
		HKNeonTheme.playStarterFlicker(toastBox)
		task.delay(3.2, function()
			if toastSeq == mySeq then
				toastBox.Visible = false
			end
		end)
	end)
end

return table.freeze(CalloutWheelUI)
