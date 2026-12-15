--!strict
-- Tasks P5.1 & P5.3 — 3D Rooftop Podium Stage, 5 Post-Match Superlative Neon Plaques,
-- PolicyService-Compliant 100% Deterministic Direct-Buy HK Neon Cosmetic Stall (`[B]`),
-- 10-Badge Unlock Toast & Mobile FPS Telemetry Reporter (`Client_FPSBucket_Mobile`)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))
local CosmeticCatalogConfig = require(Shared:WaitForChild("CosmeticCatalogConfig"))
local LandmarksConfig = require(Shared:WaitForChild("Config"):WaitForChild("LandmarksConfig"))

local HKNeonTheme = require(script.Parent:WaitForChild("HKNeonTheme"))

local PodiumAndCosmeticShopUI = {}

local shopModalRef: Frame? = nil
local latestProfile: Types.PlayerProfileDTO = {
	metaCoins = 250,
	lifetimeCash = 0,
	lifetimeDeliveries = 0,
	shiftsPlayed = 0,
	ftueCompleted = false,
	vipPassOwned = false,
	partyHostPassOwned = false,
	paidRandomRestricted = true,
	ownedCosmetics = {},
	equipped = { Hat = nil, Umbrella = nil, Backpack = nil, BellSkin = nil },
	unlockedBadges = {},
	inServerFriendCount = 0,
}

function PodiumAndCosmeticShopUI.toggleShopModal(forceOpen: boolean?)
	local modal = shopModalRef
	if not modal then
		return
	end
	local target = if forceOpen ~= nil then forceOpen else (not modal.Visible)
	modal.Visible = target
	if target then
		HKNeonTheme.playStarterFlicker(modal)
	end
end

local function buildRooftopPodiumWorldStage(): { TextLabel }
	local existing = workspace:FindFirstChild("RooftopPodiumStage")
	if existing then
		existing:Destroy()
	end

	local folder = Instance.new("Folder")
	folder.Name = "RooftopPodiumStage"
	folder.Parent = workspace

	local yamen = (LandmarksConfig.compound :: any).yamenGate
	local cx = ((tonumber(yamen and yamen.x) or 91.15) * Constants.STUDS_PER_METER)
	local cz = ((tonumber(yamen and yamen.z) or 78.22) * Constants.STUDS_PER_METER)
	local roofY = 122.0

	local deck = Instance.new("Part")
	deck.Name = "PodiumDeck"
	deck.Size = Vector3.new(26.0, 1.0, 16.0)
	deck.Position = Vector3.new(cx, roofY, cz)
	deck.Anchored = true
	deck.CanCollide = true
	deck.Color = Constants.UI.IronHousing
	deck.Material = Enum.Material.Slate
	deck.Parent = folder

	local plinthSpecs = {
		{ rank = 1, offset = Vector3.new(0, 2.4, -1.5), h = 3.8, col = Constants.UI.AmberTube, tag = "🥇 第一名 1ST" },
		{ rank = 2, offset = Vector3.new(-6.6, 1.8, 0), h = 2.6, col = Constants.UI.JadeTube, tag = "🥈 第二名 2ND" },
		{ rank = 3, offset = Vector3.new(6.6, 1.4, 0.8), h = 1.8, col = Constants.UI.VermilionTube, tag = "🥉 第三名 3RD" },
	}

	local labelsByRank: { TextLabel } = {}

	for _, sp in plinthSpecs do
		local p = Instance.new("Part")
		p.Name = `Plinth_{sp.rank}`
		p.Size = Vector3.new(5.4, sp.h, 5.4)
		p.Position = Vector3.new(cx, roofY, cz) + sp.offset
		p.Anchored = true
		p.CanCollide = true
		p.Color = Constants.UI.IronPrompt
		p.Material = Enum.Material.Metal
		p.Parent = folder

		local sel = Instance.new("SelectionBox")
		sel.Color3 = sp.col
		sel.LineThickness = 0.06
		sel.Adornee = p
		sel.Parent = p

		local bbg = Instance.new("BillboardGui")
		bbg.Size = UDim2.fromOffset(160, 44)
		bbg.StudsOffset = Vector3.new(0, sp.h * 0.5 + 3.4, 0)
		bbg.MaxDistance = 180
		bbg.Parent = p

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundColor3 = Constants.UI.IronHousing
		lbl.BorderSizePixel = 0
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 12
		lbl.TextColor3 = sp.col
		lbl.Text = sp.tag
		lbl.Parent = bbg

		labelsByRank[sp.rank] = lbl
	end

	return labelsByRank
end

local function listContains(list: { string }, val: string): boolean
	for _, item in list do
		if item == val then
			return true
		end
	end
	return false
end

function PodiumAndCosmeticShopUI.init(parentGui: ScreenGui)
	local UI = Constants.UI
	local localPlayer = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local syncProfileRemote = remotes:WaitForChild("SyncPlayerProfile") :: RemoteEvent
	local buyCosmeticRemote = remotes:WaitForChild("BuyCosmetic") :: RemoteEvent
	local equipCosmeticRemote = remotes:WaitForChild("EquipCosmetic") :: RemoteEvent
	local badgeUnlockedRemote = remotes:WaitForChild("BadgeUnlocked") :: RemoteEvent
	local syncShiftSummary = remotes:WaitForChild("SyncShiftSummary") :: RemoteEvent
	local syncMatchState = remotes:WaitForChild("SyncMatchState") :: RemoteEvent
	local reportFpsRemote = remotes:WaitForChild("ReportClientFPSBucket") :: RemoteEvent

	local podiumLabels = buildRooftopPodiumWorldStage()

	-- =========================================================================
	-- 1. TOP-RIGHT HUD COMPACT META-COIN & COSMETIC STALL BUTTON (`🛍️ 百貨 [B]`)
	-- =========================================================================
	local shopBtnBox = HKNeonTheme.createSignbox(
		"HudShopToggleBox",
		UDim2.fromOffset(216, 32),
		UDim2.new(1, -16, 0, 220),
		Vector2.new(1, 0),
		"Amber",
		parentGui
	)

	local shopToggleBtn = Instance.new("TextButton")
	shopToggleBtn.Size = UDim2.fromScale(1, 1)
	shopToggleBtn.BackgroundTransparency = 1
	shopToggleBtn.Font = Enum.Font.GothamBold
	shopToggleBtn.TextSize = 12
	shopToggleBtn.TextColor3 = UI.AmberTube
	shopToggleBtn.Text = "🛍️ 城寨百貨 [B] · 🪙 250"
	shopToggleBtn.Parent = shopBtnBox

	shopToggleBtn.Activated:Connect(function()
		PodiumAndCosmeticShopUI.toggleShopModal()
	end)

	-- =========================================================================
	-- 2. 5 POST-MATCH SUPERLATIVE NEON PLAQUES RIBBON (`POST_SHIFT`)
	-- =========================================================================
	local supRibbon = Instance.new("Frame")
	supRibbon.Name = "SuperlativePlaquesRibbon"
	supRibbon.Size = UDim2.fromOffset(780, 66)
	supRibbon.AnchorPoint = Vector2.new(0.5, 1)
	supRibbon.Position = UDim2.new(0.5, 0, 0.5, -242)
	supRibbon.BackgroundTransparency = 1
	supRibbon.ZIndex = 27
	supRibbon.Visible = false
	supRibbon.Parent = parentGui

	local plaqueWidgets: { { box: Frame, title: TextLabel, winner: TextLabel } } = {}
	for i = 1, 5 do
		local style: HKNeonTheme.TubeStyle = if i == 1 then "Amber" elseif i % 2 == 0 then "Vermilion" else "Jade"
		local pBox = HKNeonTheme.createSignbox(
			`SuperlativePlaque_{i}`,
			UDim2.fromOffset(150, 64),
			UDim2.fromOffset((i - 1) * 157, 0),
			Vector2.new(0, 0),
			style,
			supRibbon
		)
		pBox.ZIndex = 27

		local tLbl = Instance.new("TextLabel")
		tLbl.Size = UDim2.new(1, -10, 0, 22)
		tLbl.Position = UDim2.fromOffset(5, 6)
		tLbl.BackgroundTransparency = 1
		tLbl.Font = Enum.Font.GothamBlack
		tLbl.TextSize = 12
		tLbl.TextColor3 = UI.AmberTube
		tLbl.ZIndex = 28
		tLbl.Text = "🏆 城寨送貨王"
		tLbl.Parent = pBox

		local wLbl = Instance.new("TextLabel")
		wLbl.Size = UDim2.new(1, -10, 0, 32)
		wLbl.Position = UDim2.fromOffset(5, 28)
		wLbl.BackgroundTransparency = 1
		wLbl.Font = Enum.Font.GothamMedium
		wLbl.TextSize = 11
		wLbl.TextWrapped = true
		wLbl.TextColor3 = UI.WarmCreamInk
		wLbl.ZIndex = 28
		wLbl.Text = "---"
		wLbl.Parent = pBox

		table.insert(plaqueWidgets, { box = pBox, title = tLbl, winner = wLbl })
	end

	-- =========================================================================
	-- 3. `🏅` BADGE UNLOCKED TOP-CENTER NEON TOAST
	-- =========================================================================
	local badgeToast = HKNeonTheme.createSignbox(
		"BadgeUnlockedToast",
		UDim2.fromOffset(324, 54),
		UDim2.new(0.5, 0, 0, -70),
		Vector2.new(0.5, 0),
		"TriTube",
		parentGui
	)
	badgeToast.ZIndex = 35

	local badgeToastLbl = Instance.new("TextLabel")
	badgeToastLbl.Size = UDim2.new(1, -16, 1, 0)
	badgeToastLbl.Position = UDim2.fromOffset(8, 0)
	badgeToastLbl.BackgroundTransparency = 1
	badgeToastLbl.Font = Enum.Font.GothamBlack
	badgeToastLbl.TextSize = 13
	badgeToastLbl.TextWrapped = true
	badgeToastLbl.TextColor3 = UI.WarmCreamInk
	badgeToastLbl.ZIndex = 36
	badgeToastLbl.Text = "🏅 成就解鎖！"
	badgeToastLbl.Parent = badgeToast

	badgeUnlockedRemote.OnClientEvent:Connect(function(spec: Types.BadgeMilestoneSpecDTO)
		badgeToastLbl.Text = `🏅 成就解鎖 · {spec.icon} {spec.titleZh}\n{spec.descZh}`
		badgeToast.Position = UDim2.new(0.5, 0, 0, -70)
		HKNeonTheme.playStarterFlicker(badgeToast)
		TweenService:Create(badgeToast, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Position = UDim2.new(0.5, 0, 0, 16),
		}):Play()
		task.delay(3.6, function()
			TweenService:Create(badgeToast, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Position = UDim2.new(0.5, 0, 0, -70),
			}):Play()
		end)
	end)

	-- =========================================================================
	-- 4. DETERMINISTIC DIRECT-BUY HK NEON COSMETIC STALL MODAL (`[B]`)
	-- =========================================================================
	local shopModal = HKNeonTheme.createSignbox(
		"DeterministicCosmeticStallModal",
		UDim2.fromOffset(690, 468),
		UDim2.fromScale(0.5, 0.5),
		Vector2.new(0.5, 0.5),
		"TriTube",
		parentGui
	)
	shopModal.ZIndex = 30
	shopModal.Visible = false
	shopModalRef = shopModal

	local modalTitle = Instance.new("TextLabel")
	modalTitle.Size = UDim2.new(1, -180, 0, 32)
	modalTitle.Position = UDim2.fromOffset(18, 12)
	modalTitle.BackgroundTransparency = 1
	modalTitle.Font = Enum.Font.GothamBlack
	modalTitle.TextSize = 22
	modalTitle.TextXAlignment = Enum.TextXAlignment.Left
	modalTitle.TextColor3 = UI.WarmCreamInk
	modalTitle.ZIndex = 31
	modalTitle.Text = "城寨百貨 · WALLED CITY COSMETIC STALL"
	modalTitle.Parent = shopModal

	local policySeal = Instance.new("TextLabel")
	policySeal.Size = UDim2.new(1, -180, 0, 18)
	policySeal.Position = UDim2.fromOffset(18, 44)
	policySeal.BackgroundTransparency = 1
	policySeal.Font = Enum.Font.GothamBold
	policySeal.TextSize = 11
	policySeal.TextXAlignment = Enum.TextXAlignment.Left
	policySeal.TextColor3 = UI.JadeTube
	policySeal.ZIndex = 31
	policySeal.Text = "✓ 100% 透明直購 · 無隨機抽獎 · 零數值加成 (PolicyService Global Safe)"
	policySeal.Parent = shopModal

	local coinReadout = Instance.new("TextLabel")
	coinReadout.Size = UDim2.fromOffset(168, 30)
	coinReadout.AnchorPoint = Vector2.new(1, 0)
	coinReadout.Position = UDim2.new(1, -56, 0, 16)
	coinReadout.BackgroundTransparency = 1
	coinReadout.Font = Enum.Font.RobotoMono
	coinReadout.TextSize = 18
	coinReadout.TextXAlignment = Enum.TextXAlignment.Right
	coinReadout.TextColor3 = UI.AmberTube
	coinReadout.ZIndex = 31
	coinReadout.Text = "🪙 250"
	coinReadout.Parent = shopModal

	local closeBtn = Instance.new("TextButton")
	closeBtn.Size = UDim2.fromOffset(32, 30)
	closeBtn.AnchorPoint = Vector2.new(1, 0)
	closeBtn.Position = UDim2.new(1, -16, 0, 16)
	closeBtn.BackgroundColor3 = UI.IronPrompt
	closeBtn.BorderSizePixel = 0
	closeBtn.Font = Enum.Font.GothamBlack
	closeBtn.TextSize = 15
	closeBtn.TextColor3 = UI.VermilionTube
	closeBtn.ZIndex = 32
	closeBtn.Text = "✕"
	closeBtn.Parent = shopModal
	closeBtn.Activated:Connect(function()
		shopModal.Visible = false
	end)

	-- Category Filter Tabs
	local TABS = {
		{ key = "ALL", label = "全部 ALL" },
		{ key = "Hat", label = "帽 HATS" },
		{ key = "Umbrella", label = "雨遮 UMBRELLAS" },
		{ key = "Backpack", label = "背囊 PACKS" },
		{ key = "BellSkin", label = "銅鈴 BELLS" },
		{ key = "BADGES", label = "🏅 10 成就 & 通行證" },
	}
	local selectedTab = "ALL"
	local tabButtons: { [string]: TextButton } = {}

	local scrollGrid = Instance.new("ScrollingFrame")
	scrollGrid.Size = UDim2.new(1, -36, 1, -124)
	scrollGrid.Position = UDim2.fromOffset(18, 106)
	scrollGrid.BackgroundColor3 = UI.IronHousing
	scrollGrid.BorderSizePixel = 0
	scrollGrid.ScrollBarThickness = 4
	scrollGrid.ScrollBarImageColor3 = UI.AmberTube
	scrollGrid.ZIndex = 31
	scrollGrid.Parent = shopModal

	local function rebuildCatalogGrid()
		for _, child in scrollGrid:GetChildren() do
			child:Destroy()
		end

		for k, btn in tabButtons do
			btn.TextColor3 = if k == selectedTab then UI.IronHousing else UI.AmberTube
			btn.BackgroundColor3 = if k == selectedTab then UI.AmberTube else UI.IronPrompt
		end

		if selectedTab == "BADGES" then
			local y = 8
			-- Ethical Zero-P2W Gamepasses Header
			for _, gp in CosmeticCatalogConfig.GAMEPASSES do
				local row = Instance.new("Frame")
				row.Size = UDim2.new(1, -20, 0, 52)
				row.Position = UDim2.fromOffset(10, y)
				row.BackgroundColor3 = UI.IronPrompt
				row.BorderSizePixel = 0
				row.ZIndex = 32
				row.Parent = scrollGrid

				local st = Instance.new("UIStroke")
				st.Color = UI.AmberTube
				st.Thickness = 1.4
				st.Parent = row

				local tl = Instance.new("TextLabel")
				tl.Size = UDim2.new(1, -130, 0, 22)
				tl.Position = UDim2.fromOffset(10, 5)
				tl.BackgroundTransparency = 1
				tl.Font = Enum.Font.GothamBold
				tl.TextSize = 13
				tl.TextXAlignment = Enum.TextXAlignment.Left
				tl.TextColor3 = UI.AmberTube
				tl.ZIndex = 33
				tl.Text = `🎟️ {gp.titleZh} · {gp.titleEn}`
				tl.Parent = row

				local dl = Instance.new("TextLabel")
				dl.Size = UDim2.new(1, -130, 0, 20)
				dl.Position = UDim2.fromOffset(10, 27)
				dl.BackgroundTransparency = 1
				dl.Font = Enum.Font.Gotham
				dl.TextSize = 11
				dl.TextXAlignment = Enum.TextXAlignment.Left
				dl.TextColor3 = UI.PaperModalInk
				dl.ZIndex = 33
				dl.Text = gp.descZh
				dl.Parent = row

				local owned = (gp.id == "VIPCourierPack" and latestProfile.vipPassOwned)
					or (gp.id == "PrivateServerPartyHost" and latestProfile.partyHostPassOwned)
				local tag = Instance.new("TextLabel")
				tag.Size = UDim2.fromOffset(106, 28)
				tag.AnchorPoint = Vector2.new(1, 0.5)
				tag.Position = UDim2.new(1, -10, 0.5, 0)
				tag.BackgroundColor3 = UI.IronHousing
				tag.BorderSizePixel = 0
				tag.Font = Enum.Font.GothamBold
				tag.TextSize = 11
				tag.TextColor3 = if owned then UI.JadeTube else UI.BrassKicker
				tag.ZIndex = 33
				tag.Text = if owned then "✓ 已擁有 OWNED" else "純外觀 ZERO-P2W"
				tag.Parent = row

				y += 58
			end

			-- 10 Milestone Badges
			for _, b in CosmeticCatalogConfig.BADGES do
				local unlocked = listContains(latestProfile.unlockedBadges, b.id)
				local row = Instance.new("Frame")
				row.Size = UDim2.new(1, -20, 0, 44)
				row.Position = UDim2.fromOffset(10, y)
				row.BackgroundColor3 = UI.IronPrompt
				row.BorderSizePixel = 0
				row.ZIndex = 32
				row.Parent = scrollGrid

				local st = Instance.new("UIStroke")
				st.Color = if unlocked then UI.JadeTube else UI.IronDivider
				st.Thickness = 1.2
				st.Parent = row

				local tl = Instance.new("TextLabel")
				tl.Size = UDim2.new(1, -110, 1, 0)
				tl.Position = UDim2.fromOffset(10, 0)
				tl.BackgroundTransparency = 1
				tl.Font = Enum.Font.GothamBold
				tl.TextSize = 12
				tl.TextXAlignment = Enum.TextXAlignment.Left
				tl.TextColor3 = if unlocked then UI.WarmCreamInk else UI.BrassOchre
				tl.ZIndex = 33
				tl.Text = `{b.icon} {b.titleZh} — {b.descZh}`
				tl.Parent = row

				local badgeStat = Instance.new("TextLabel")
				badgeStat.Size = UDim2.fromOffset(92, 24)
				badgeStat.AnchorPoint = Vector2.new(1, 0.5)
				badgeStat.Position = UDim2.new(1, -10, 0.5, 0)
				badgeStat.BackgroundTransparency = 1
				badgeStat.Font = Enum.Font.RobotoMono
				badgeStat.TextSize = 12
				badgeStat.TextXAlignment = Enum.TextXAlignment.Right
				badgeStat.TextColor3 = if unlocked then UI.JadeTube else UI.IronDivider
				badgeStat.ZIndex = 33
				badgeStat.Text = if unlocked then "✓ 已解鎖" else "未解鎖"
				badgeStat.Parent = row

				y += 50
			end

			scrollGrid.CanvasSize = UDim2.fromOffset(0, y + 10)
			return
		end

		-- Deterministic Direct-Buy Cosmetic Cards (2 Columns)
		local filtered: { Types.CosmeticItemSpecDTO } = {}
		for _, item in CosmeticCatalogConfig.ITEMS do
			if selectedTab == "ALL" or item.category == selectedTab then
				table.insert(filtered, item)
			end
		end

		for idx, item in filtered do
			local col = (idx - 1) % 2
			local rowIdx = math.floor((idx - 1) / 2)
			local card = Instance.new("Frame")
			card.Size = UDim2.fromOffset(312, 86)
			card.Position = UDim2.fromOffset(10 + col * 322, 10 + rowIdx * 94)
			card.BackgroundColor3 = UI.IronPrompt
			card.BorderSizePixel = 0
			card.ZIndex = 32
			card.Parent = scrollGrid

			local owned = listContains(latestProfile.ownedCosmetics, item.id)
			local equippedId = (latestProfile.equipped :: any)[item.category]
			local isEquipped = owned and (equippedId == item.id)

			local st = Instance.new("UIStroke")
			st.Color = if isEquipped
				then UI.JadeTube
				elseif owned then UI.AmberTube
				else Color3.fromHex(item.accentHex)
			st.Thickness = if isEquipped then 2.2 else 1.2
			st.Parent = card

			local nameLbl = Instance.new("TextLabel")
			nameLbl.Size = UDim2.new(1, -108, 0, 22)
			nameLbl.Position = UDim2.fromOffset(10, 6)
			nameLbl.BackgroundTransparency = 1
			nameLbl.Font = Enum.Font.GothamBold
			nameLbl.TextSize = 13
			nameLbl.TextXAlignment = Enum.TextXAlignment.Left
			nameLbl.TextColor3 = UI.WarmCreamInk
			nameLbl.ZIndex = 33
			nameLbl.Text = `[T{item.tier}] {item.titleZh}`
			nameLbl.Parent = card

			local subLbl = Instance.new("TextLabel")
			subLbl.Size = UDim2.new(1, -108, 0, 18)
			subLbl.Position = UDim2.fromOffset(10, 28)
			subLbl.BackgroundTransparency = 1
			subLbl.Font = Enum.Font.GothamMedium
			subLbl.TextSize = 11
			subLbl.TextXAlignment = Enum.TextXAlignment.Left
			subLbl.TextColor3 = UI.BrassKicker
			subLbl.ZIndex = 33
			subLbl.Text = item.titleEn
			subLbl.Parent = card

			local descLbl = Instance.new("TextLabel")
			descLbl.Size = UDim2.new(1, -108, 0, 30)
			descLbl.Position = UDim2.fromOffset(10, 48)
			descLbl.BackgroundTransparency = 1
			descLbl.Font = Enum.Font.Gotham
			descLbl.TextSize = 11
			descLbl.TextWrapped = true
			descLbl.TextXAlignment = Enum.TextXAlignment.Left
			descLbl.TextColor3 = UI.PaperModalInk
			descLbl.ZIndex = 33
			descLbl.Text = item.descZh
			descLbl.Parent = card

			local actionBtn = Instance.new("TextButton")
			actionBtn.Size = UDim2.fromOffset(88, 36)
			actionBtn.AnchorPoint = Vector2.new(1, 0.5)
			actionBtn.Position = UDim2.new(1, -10, 0.5, 0)
			actionBtn.BackgroundColor3 = UI.IronHousing
			actionBtn.BorderSizePixel = 0
			actionBtn.Font = Enum.Font.GothamBold
			actionBtn.TextSize = 12
			actionBtn.ZIndex = 33
			actionBtn.Parent = card

			local btnSt = Instance.new("UIStroke")
			btnSt.Thickness = 1.4
			btnSt.Parent = actionBtn

			if isEquipped then
				actionBtn.Text = "卸下 UNEQUIP"
				actionBtn.TextColor3 = UI.JadeTube
				btnSt.Color = UI.JadeTube
				actionBtn.Activated:Connect(function()
					equipCosmeticRemote:FireServer("", item.category)
				end)
			elseif owned then
				actionBtn.Text = "裝備 EQUIP"
				actionBtn.TextColor3 = UI.AmberTube
				btnSt.Color = UI.AmberTube
				actionBtn.Activated:Connect(function()
					equipCosmeticRemote:FireServer(item.id)
				end)
			else
				local canAfford = latestProfile.metaCoins >= item.priceCoins
				actionBtn.Text = `🪙 {item.priceCoins}`
				actionBtn.TextColor3 = if canAfford then UI.AmberTube else UI.IronDivider
				btnSt.Color = if canAfford then UI.AmberTube else UI.IronDivider
				actionBtn.Activated:Connect(function()
					if latestProfile.metaCoins >= item.priceCoins then
						buyCosmeticRemote:FireServer(item.id)
					end
				end)
			end
		end

		local totalRows = math.ceil(#filtered / 2)
		scrollGrid.CanvasSize = UDim2.fromOffset(0, totalRows * 94 + 16)
	end

	for idx, t in TABS do
		local tb = Instance.new("TextButton")
		tb.Size = UDim2.fromOffset(104, 26)
		tb.Position = UDim2.fromOffset(18 + (idx - 1) * 109, 70)
		tb.BackgroundColor3 = UI.IronPrompt
		tb.BorderSizePixel = 0
		tb.Font = Enum.Font.GothamBold
		tb.TextSize = 11
		tb.TextColor3 = UI.AmberTube
		tb.ZIndex = 32
		tb.Text = t.label
		tb.Parent = shopModal
		tabButtons[t.key] = tb

		tb.Activated:Connect(function()
			selectedTab = t.key
			rebuildCatalogGrid()
		end)
	end

	local function refreshProfileUI()
		local friendTag = if latestProfile.inServerFriendCount > 0
			then ` (+{latestProfile.inServerFriendCount * 10}%好友)`
			else ""
		shopToggleBtn.Text = `🛍️ 城寨百貨 [B] · 🪙 {latestProfile.metaCoins}{friendTag}`
		coinReadout.Text = `🪙 {latestProfile.metaCoins}{friendTag}`
		rebuildCatalogGrid()
	end

	syncProfileRemote.OnClientEvent:Connect(function(dto: Types.PlayerProfileDTO)
		latestProfile = dto
		refreshProfileUI()
	end)

	localPlayer:GetAttributeChangedSignal("MetaCoins"):Connect(function()
		latestProfile.metaCoins = tonumber(localPlayer:GetAttribute("MetaCoins")) or latestProfile.metaCoins
		refreshProfileUI()
	end)

	syncMatchState.OnClientEvent:Connect(function(st: Types.MatchStateDTO)
		if st.phase ~= "POST_SHIFT" then
			supRibbon.Visible = false
		end
	end)

	syncShiftSummary.OnClientEvent:Connect(function(sum: Types.ShiftSummaryDTO)
		-- Populate 3D Rooftop Podium Plinth Nameplates
		for r = 1, 3 do
			local entry = sum.standings[r]
			local lbl = podiumLabels[r]
			if lbl then
				if entry then
					lbl.Text = `#{r} {entry.displayName}\n${entry.cash} HK$`
				else
					lbl.Text = `#{r} ---`
				end
			end
		end

		-- Populate 5 Post-Match Superlative Neon Plaques (+50 Meta Coins each)
		local sups = sum.superlatives
		if sups and #sups > 0 then
			supRibbon.Visible = true
			for i = 1, math.min(5, #sups) do
				local aw = sups[i]
				local w = plaqueWidgets[i]
				w.title.Text = `{aw.icon} {aw.titleZh}`
				w.winner.Text = `{string.sub(aw.winnerName, 1, 12)}\n{aw.statText} (+{aw.metaCoinBonus}🪙)`
				HKNeonTheme.playStarterFlicker(w.box)
			end
		else
			supRibbon.Visible = false
		end
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if not gameProcessed and input.KeyCode == Enum.KeyCode.B then
			PodiumAndCosmeticShopUI.toggleShopModal()
		end
	end)

	refreshProfileUI()

	-- 5. Mobile & Desktop Client FPS Bucket Telemetry (`Client_FPSBucket_Mobile`, every 30s)
	task.spawn(function()
		local frames = 0
		local windowStart = os.clock()
		RunService.RenderStepped:Connect(function()
			frames += 1
		end)
		while true do
			task.wait(30.0)
			local elapsed = math.max(1.0, os.clock() - windowStart)
			local avgFps = frames / elapsed
			frames = 0
			windowStart = os.clock()

			local bucket = if avgFps >= 57.5
				then "58-60_FPS"
				elseif avgFps >= 45.0 then "45-57_FPS"
				elseif avgFps >= 30.0 then "30-44_FPS"
				else "Under30_FPS"
			reportFpsRemote:FireServer(bucket, UserInputService.TouchEnabled)
		end
	end)
end

return table.freeze(PodiumAndCosmeticShopUI)
