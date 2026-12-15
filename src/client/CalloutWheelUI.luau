--!strict
-- Task P4.4 — 6-Phrase Trilingual (`ZH-HK` / `EN` / `JA`) Spatial Callout Wheel (`#120806` HK Neon Signcraft)
--   - Toggle via `[V]` / Gamepad `DPadUp` / Mobile `📣 口號 [V]` button
--   - Server-validated enum callout IDs (`1..6`, zero free-text abuse)
--   - Spawns crisp `2.6s` `#120806` HK Neon overhead speech signboxes (`BillboardGui`) on nearby couriers

local Debris = game:GetService("Debris")
local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))

local HKNeonTheme = require(script.Parent:WaitForChild("HKNeonTheme"))

local CalloutWheelUI = {}

type CalloutOption = {
	id: number,
	icon: string,
	zh: string,
	en: string,
	ja: string,
	style: HKNeonTheme.TubeStyle,
}

local CALLOUT_OPTIONS: { CalloutOption } = {
	{
		id = 1,
		icon = "🔥",
		zh = "借借！小心熱湯呀！",
		en = "Coming through! Hot soup!",
		ja = "通して！熱いスープだよ！",
		style = "Amber",
	},
	{
		id = 2,
		icon = "📦",
		zh = "接貨！拋過嚟呢邊！",
		en = "Pass here! Lob it over!",
		ja = "パスして！こっちへ投げて！",
		style = "Jade",
	},
	{
		id = 3,
		icon = "🌉",
		zh = "上天台行木橋捷徑！",
		en = "Up to the rooftop bridges!",
		ja = "屋上の木の橋で近道しよう！",
		style = "Amber",
	},
	{
		id = 4,
		icon = "⚠️",
		zh = "小心前面巷口有整蠱！",
		en = "Watch out! Prank ahead!",
		ja = "気をつけて！前方に仕掛けあり！",
		style = "Vermilion",
	},
	{
		id = 5,
		icon = "👥",
		zh = "過嚟幫手合抬重貨！",
		en = "Help carry this heavy tandem!",
		ja = "重い荷物の二人運び手伝って！",
		style = "Jade",
	},
	{
		id = 6,
		icon = "🤝",
		zh = "唔該晒好兄弟！好嘢！",
		en = "Cheers partner! Nice save!",
		ja = "ありがとう相棒！ナイス！",
		style = "Jade",
	},
}

-- Radial 6-slice offsets around center of Callout Wheel
local SLICE_OFFSETS: { Vector2 } = {
	Vector2.new(0, -82),
	Vector2.new(138, -42),
	Vector2.new(138, 42),
	Vector2.new(0, 82),
	Vector2.new(-138, 42),
	Vector2.new(-138, -42),
}

local function prefersJapaneseLocale(): boolean
	local ok, locale = pcall(function()
		return string.lower(LocalizationService.RobloxLocaleId)
	end)
	return ok and string.sub(locale, 1, 2) == "ja"
end

local function formatLocalizedSubtitle(en: string, ja: string): string
	return if prefersJapaneseLocale() then ja else en
end

local function spawnOverheadCalloutBubble(payload: Types.CalloutBroadcastDTO)
	local UI = Constants.UI
	local speaker = Players:GetPlayerByUserId(payload.senderUserId)
	local char = if speaker then speaker.Character else nil
	local head = if char then (char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")) :: BasePart? else nil
	if not head then
		return
	end

	local old = head:FindFirstChild("HKCalloutBubble")
	if old then
		old:Destroy()
	end

	local bbg = Instance.new("BillboardGui")
	bbg.Name = "HKCalloutBubble"
	bbg.Size = UDim2.fromOffset(226, 48)
	bbg.StudsOffset = Vector3.new(0, 3.4, 0)
	bbg.AlwaysOnTop = true
	bbg.MaxDistance = 95
	bbg.Parent = head

	local opt = CALLOUT_OPTIONS[payload.calloutId] or CALLOUT_OPTIONS[1]
	local accent = if opt.style == "Vermilion"
		then UI.VermilionTube
		elseif opt.style == "Amber" then UI.AmberTube
		else UI.JadeTube

	local plate = Instance.new("Frame")
	plate.Size = UDim2.fromScale(1, 1)
	plate.BackgroundColor3 = UI.IronHousing
	plate.BackgroundTransparency = 0.05
	plate.BorderSizePixel = 0
	plate.Parent = bbg

	local st = Instance.new("UIStroke")
	st.Color = accent
	st.Thickness = 2.2
	st.Parent = plate

	local topLbl = Instance.new("TextLabel")
	topLbl.Size = UDim2.new(1, -12, 0, 24)
	topLbl.Position = UDim2.fromOffset(6, 3)
	topLbl.BackgroundTransparency = 1
	topLbl.Font = Enum.Font.GothamBold
	topLbl.TextSize = 13
	topLbl.TextXAlignment = Enum.TextXAlignment.Left
	topLbl.TextColor3 = UI.WarmCreamInk
	topLbl.Text = `{opt.icon} {payload.textZh}`
	topLbl.Parent = plate

	local subLbl = Instance.new("TextLabel")
	subLbl.Size = UDim2.new(1, -12, 0, 18)
	subLbl.Position = UDim2.fromOffset(6, 26)
	subLbl.BackgroundTransparency = 1
	subLbl.Font = Enum.Font.GothamMedium
	subLbl.TextSize = 11
	subLbl.TextXAlignment = Enum.TextXAlignment.Left
	subLbl.TextColor3 = accent
	subLbl.Text = formatLocalizedSubtitle(payload.textEn, payload.textJa)
	subLbl.Parent = plate

	Debris:AddItem(bbg, 2.75)
end

function CalloutWheelUI.init(parentGui: ScreenGui)
	local UI = Constants.UI
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local sendCalloutRemote = remotes:WaitForChild("SendQuickCallout") :: RemoteEvent
	local broadcastCalloutRemote = remotes:WaitForChild("BroadcastQuickCallout") :: RemoteEvent

	-- 1. Bottom-Left Compact Toggle Button (`📣 口號 [V]`)
	local toggleBox = HKNeonTheme.createSignbox(
		"CalloutWheelToggle",
		UDim2.fromOffset(116, 36),
		UDim2.new(0, 16, 1, -24),
		Vector2.new(0, 1),
		"Jade",
		parentGui
	)

	local toggleBtn = Instance.new("TextButton")
	toggleBtn.Size = UDim2.fromScale(1, 1)
	toggleBtn.BackgroundTransparency = 1
	toggleBtn.Font = Enum.Font.GothamBold
	toggleBtn.TextSize = 12
	toggleBtn.TextColor3 = UI.JadeTube
	toggleBtn.Text = "📣 街坊口號 [V]"
	toggleBtn.Parent = toggleBox

	-- 2. Recent Callout Feed Toast (above toggle button)
	local feedBox = HKNeonTheme.createSignbox(
		"CalloutToastPlate",
		UDim2.fromOffset(276, 32),
		UDim2.new(0, 16, 1, -68),
		Vector2.new(0, 1),
		"Iron",
		parentGui
	)
	feedBox.Visible = false

	local feedLbl = Instance.new("TextLabel")
	feedLbl.Size = UDim2.new(1, -12, 1, 0)
	feedLbl.Position = UDim2.fromOffset(6, 0)
	feedLbl.BackgroundTransparency = 1
	feedLbl.Font = Enum.Font.GothamBold
	feedLbl.TextSize = 11
	feedLbl.TextXAlignment = Enum.TextXAlignment.Left
	feedLbl.TextColor3 = UI.PaperModalInk
	feedLbl.Text = ""
	feedLbl.Parent = feedBox

	-- 3. Center 6-Slice Radial HK Bent-Glass Neon Callout Wheel Container
	local wheelRoot = Instance.new("Frame")
	wheelRoot.Name = "HKNeonCalloutWheel"
	wheelRoot.Size = UDim2.fromOffset(440, 240)
	wheelRoot.AnchorPoint = Vector2.new(0.5, 0.5)
	wheelRoot.Position = UDim2.fromScale(0.5, 0.52)
	wheelRoot.BackgroundTransparency = 1
	wheelRoot.ZIndex = 22
	wheelRoot.Visible = false
	wheelRoot.Parent = parentGui

	local centerHub = HKNeonTheme.createSignbox(
		"WheelCenterHub",
		UDim2.fromOffset(108, 36),
		UDim2.fromScale(0.5, 0.5),
		Vector2.new(0.5, 0.5),
		"Amber",
		wheelRoot
	)
	centerHub.ZIndex = 23

	local hubLbl = Instance.new("TextLabel")
	hubLbl.Size = UDim2.fromScale(1, 1)
	hubLbl.BackgroundTransparency = 1
	hubLbl.Font = Enum.Font.GothamBold
	hubLbl.TextSize = 11
	hubLbl.TextColor3 = UI.AmberTube
	hubLbl.ZIndex = 24
	hubLbl.Text = "揀口號 [1-6]"
	hubLbl.Parent = centerHub

	local function fireCallout(id: number)
		wheelRoot.Visible = false
		sendCalloutRemote:FireServer(id)
		HKNeonTheme.playStarterFlicker(toggleBox)
	end

	for idx, opt in CALLOUT_OPTIONS do
		local off = SLICE_OFFSETS[idx]
		local sliceBox = HKNeonTheme.createSignbox(
			`CalloutSlice_{idx}`,
			UDim2.fromOffset(162, 48),
			UDim2.new(0.5, off.X, 0.5, off.Y),
			Vector2.new(0.5, 0.5),
			opt.style,
			wheelRoot
		)
		sliceBox.ZIndex = 23

		local btn = Instance.new("TextButton")
		btn.Size = UDim2.fromScale(1, 1)
		btn.BackgroundTransparency = 1
		btn.Text = ""
		btn.ZIndex = 25
		btn.Parent = sliceBox

		local zhLbl = Instance.new("TextLabel")
		zhLbl.Size = UDim2.new(1, -10, 0, 22)
		zhLbl.Position = UDim2.fromOffset(5, 4)
		zhLbl.BackgroundTransparency = 1
		zhLbl.Font = Enum.Font.GothamBold
		zhLbl.TextSize = 12
		zhLbl.TextXAlignment = Enum.TextXAlignment.Left
		zhLbl.TextColor3 = UI.WarmCreamInk
		zhLbl.ZIndex = 24
		zhLbl.Text = `[{idx}] {opt.icon} {opt.zh}`
		zhLbl.Parent = sliceBox

		local subLbl = Instance.new("TextLabel")
		subLbl.Size = UDim2.new(1, -10, 0, 16)
		subLbl.Position = UDim2.fromOffset(5, 26)
		subLbl.BackgroundTransparency = 1
		subLbl.Font = Enum.Font.GothamMedium
		subLbl.TextSize = 10
		subLbl.TextXAlignment = Enum.TextXAlignment.Left
		subLbl.TextColor3 = UI.BrassOchre
		subLbl.ZIndex = 24
		subLbl.Text = formatLocalizedSubtitle(opt.en, opt.ja)
		subLbl.Parent = sliceBox

		btn.Activated:Connect(function()
			fireCallout(opt.id)
		end)
	end

	local function toggleWheel()
		wheelRoot.Visible = not wheelRoot.Visible
		if wheelRoot.Visible then
			HKNeonTheme.playStarterFlicker(centerHub)
		end
	end

	toggleBtn.Activated:Connect(toggleWheel)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then
			return
		end
		if input.KeyCode == Enum.KeyCode.V or input.KeyCode == Enum.KeyCode.DPadUp then
			toggleWheel()
		elseif wheelRoot.Visible then
			if input.KeyCode == Enum.KeyCode.One then
				fireCallout(1)
			elseif input.KeyCode == Enum.KeyCode.Two then
				fireCallout(2)
			elseif input.KeyCode == Enum.KeyCode.Three then
				fireCallout(3)
			elseif input.KeyCode == Enum.KeyCode.Four then
				fireCallout(4)
			elseif input.KeyCode == Enum.KeyCode.Five then
				fireCallout(5)
			elseif input.KeyCode == Enum.KeyCode.Six then
				fireCallout(6)
			end
		end
	end)

	local toastSeq = 0
	broadcastCalloutRemote.OnClientEvent:Connect(function(payload: Types.CalloutBroadcastDTO)
		spawnOverheadCalloutBubble(payload)

		toastSeq += 1
		local mySeq = toastSeq
		local opt = CALLOUT_OPTIONS[payload.calloutId] or CALLOUT_OPTIONS[1]
		feedLbl.Text = `{opt.icon} {string.sub(payload.senderName, 1, 10)}: {payload.textZh}`
		feedBox.Visible = true
		task.delay(3.0, function()
			if toastSeq == mySeq then
				feedBox.Visible = false
			end
		end)
	end)
end

return table.freeze(CalloutWheelUI)
