--!strict
-- Task P5.3 — Client CosmeticShopUI (`城寨士多 · 100% 直購零抽獎`):
--   - Toggle via `[B]` or compact `[👕 城寨士多 [B]]` Amber-Gold HK Neon button
--   - Displays 3D `ViewportFrame` courier mannequin turntable previewing selected outfit/umbrella/parcel trim
--   - 100% Deterministic Direct-Buy Catalog (`CosmeticCatalogConfig.Items`, 0% RNG / 0% Paid Lootboxes)
--   - Displays `PolicyService` Zero-RNG compliance badge, `SocialService` `+10%..+30%` Friend Bonus,
--     2 Zero-P2W Gamepasses, and live Badge Unlock Neon Toasts (`10` Milestones)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))
local CosmeticCatalogConfig = require(Shared:WaitForChild("CosmeticCatalogConfig"))

local HKNeonTheme = require(script.Parent:WaitForChild("HKNeonTheme"))

local CosmeticShopUI = {}

type TabId = "Outfit" | "Umbrella" | "BellSFX" | "ParcelSkin" | "Passes"

local TABS: { { id: TabId, label: string } } = {
	{ id = "Outfit", label = "服飾 OUTFIT" },
	{ id = "Umbrella", label = "雨遮 UMBRELLA" },
	{ id = "BellSFX", label = "銅鈴 BELL" },
	{ id = "ParcelSkin", label = "貨箱 PARCEL" },
	{ id = "Passes", label = "通行證 PASS" },
}

function CosmeticShopUI.init(parentGui: ScreenGui)
	local UI = Constants.UI
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local syncProfileRemote = remotes:WaitForChild("SyncPlayerProfile") :: RemoteEvent
	local buyOrEquipRemote = remotes:WaitForChild("BuyOrEquipCosmetic") :: RemoteEvent
	local promptPassRemote = remotes:WaitForChild("PromptEthicalGamepass") :: RemoteEvent
	local badgeToastRemote = remotes:WaitForChild("BadgeUnlockedToast") :: RemoteEvent

	local latestProfile: Types.PlayerProfileSnapshotDTO = {
		metaCoins = 120,
		lifetimeDeliveries = 0,
		lifetimeCashEarned = 0,
		shiftsPlayed = 0,
		ownedCosmetics = {},
		equippedByCategory = {},
		unlockedBadges = {},
		ownsVIPPass = false,
		ownsPartyHostPass = false,
		policyNoRandomPaid = true,
		friendCountInServer = 0,
		friendBonusPct = 0,
	}

	local activeTab: TabId = "Outfit"
	local previewColorHex = "#3dff88"

	-- 1. Compact Bottom-Left Shop Button (`👕 城寨士多 [B]`, beside Callout `[V]`)
	local openBtnBox = HKNeonTheme.createSignbox(
		"CosmeticStallOpenBtn",
		UDim2.fromOffset(124, 36),
		UDim2.new(0, 140, 1, -24),
		Vector2.new(0, 1),
		"Amber",
		parentGui
	)

	local openBtn = Instance.new("TextButton")
	openBtn.Size = UDim2.fromScale(1, 1)
	openBtn.BackgroundTransparency = 1
	openBtn.Font = Enum.Font.GothamBold
	openBtn.TextSize = 12
	openBtn.TextColor3 = UI.AmberTube
	openBtn.Text = "👕 士多 $120 [B]"
	openBtn.Parent = openBtnBox

	-- 2. Badge Unlocked Toast Plaque (Top-Center Celebration)
	local badgeToastBox = HKNeonTheme.createSignbox(
		"BadgeUnlockedPlaque",
		UDim2.fromOffset(312, 46),
		UDim2.new(0.5, 0, 0, 126),
		Vector2.new(0.5, 0),
		"Jade",
		parentGui
	)
	badgeToastBox.ZIndex = 24
	badgeToastBox.Visible = false

	local badgeToastLbl = Instance.new("TextLabel")
	badgeToastLbl.Size = UDim2.new(1, -16, 1, 0)
	badgeToastLbl.Position = UDim2.fromOffset(8, 0)
	badgeToastLbl.BackgroundTransparency = 1
	badgeToastLbl.Font = Enum.Font.GothamBold
	badgeToastLbl.TextSize = 13
	badgeToastLbl.TextColor3 = UI.JadeTube
	badgeToastLbl.ZIndex = 25
	badgeToastLbl.Text = ""
	badgeToastLbl.Parent = badgeToastBox

	-- 3. Main Tri-Tube Kowloon Cosmetic Stall Modal (`760 x 430`)
	local shopModal = HKNeonTheme.createSignbox(
		"KowloonCosmeticStallModal",
		UDim2.fromOffset(756, 428),
		UDim2.fromScale(0.5, 0.5),
		Vector2.new(0.5, 0.5),
		"TriTube",
		parentGui
	)
	shopModal.ZIndex = 26
	shopModal.Visible = false

	local headerLbl = Instance.new("TextLabel")
	headerLbl.Size = UDim2.new(1, -120, 0, 26)
	headerLbl.Position = UDim2.fromOffset(16, 12)
	headerLbl.BackgroundTransparency = 1
	headerLbl.Font = Enum.Font.GothamBlack
	headerLbl.TextSize = 18
	headerLbl.TextXAlignment = Enum.TextXAlignment.Left
	headerLbl.TextColor3 = UI.WarmCreamInk
	headerLbl.ZIndex = 27
	headerLbl.Text = "城寨士多 · 外觀直購檔 (100% 明碼實價 · 零隨機抽獎)"
	headerLbl.Parent = shopModal

	local subStatsLbl = Instance.new("TextLabel")
	subStatsLbl.Size = UDim2.new(1, -120, 0, 18)
	subStatsLbl.Position = UDim2.fromOffset(16, 38)
	subStatsLbl.BackgroundTransparency = 1
	subStatsLbl.Font = Enum.Font.RobotoMono
	subStatsLbl.TextSize = 12
	subStatsLbl.TextXAlignment = Enum.TextXAlignment.Left
	subStatsLbl.TextColor3 = UI.AmberTube
	subStatsLbl.ZIndex = 27
	subStatsLbl.Text = "🪙 士多幣: $120 · 好友加成: +0% · 成就章: 0/10"
	subStatsLbl.Parent = shopModal

	local closeBtn = Instance.new("TextButton")
	closeBtn.Size = UDim2.fromOffset(78, 30)
	closeBtn.AnchorPoint = Vector2.new(1, 0)
	closeBtn.Position = UDim2.new(1, -16, 0, 14)
	closeBtn.BackgroundColor3 = UI.IronPrompt
	closeBtn.BorderSizePixel = 0
	closeBtn.Font = Enum.Font.GothamBold
	closeBtn.TextSize = 12
	closeBtn.TextColor3 = UI.VermilionTube
	closeBtn.ZIndex = 28
	closeBtn.Text = "關閉 [B]"
	closeBtn.Parent = shopModal

	local closeStroke = Instance.new("UIStroke")
	closeStroke.Color = UI.VermilionTube
	closeStroke.Thickness = 1.4
	closeStroke.Parent = closeBtn

	-- 3A. Left Column: 3D Rotating Mannequin & Umbrella Turntable (`ViewportFrame`)
	local previewBox = HKNeonTheme.createSignbox(
		"CosmeticTurntableFrame",
		UDim2.fromOffset(220, 344),
		UDim2.fromOffset(16, 68),
		Vector2.new(0, 0),
		"Jade",
		shopModal
	)
	previewBox.ZIndex = 27

	local vpf = Instance.new("ViewportFrame")
	vpf.Size = UDim2.new(1, -12, 1, -48)
	vpf.Position = UDim2.fromOffset(6, 6)
	vpf.BackgroundColor3 = UI.RadarPitchBg
	vpf.BorderSizePixel = 0
	vpf.Ambient = Color3.fromRGB(200, 195, 190)
	vpf.LightColor = Color3.fromRGB(255, 235, 200)
	vpf.LightDirection = Vector3.new(-0.4, -0.8, -0.5)
	vpf.ZIndex = 28
	vpf.Parent = previewBox

	local wm = Instance.new("WorldModel")
	wm.Parent = vpf

	local rigRoot = Instance.new("Model")
	rigRoot.Parent = wm

	local torso = Instance.new("Part")
	torso.Size = Vector3.new(2.0, 2.3, 1.0)
	torso.Position = Vector3.new(0, 2.8, 0)
	torso.Anchored = true
	torso.Color = Color3.fromHex(previewColorHex)
	torso.Material = Enum.Material.SmoothPlastic
	torso.Parent = rigRoot

	local head = Instance.new("Part")
	head.Size = Vector3.new(1.2, 1.2, 1.2)
	head.Position = Vector3.new(0, 4.65, 0)
	head.Anchored = true
	head.Color = Color3.fromHex("#e2b995")
	head.Parent = rigRoot

	local canopy = Instance.new("Part")
	canopy.Shape = Enum.PartType.Cylinder
	canopy.Size = Vector3.new(0.25, 4.4, 4.4)
	canopy.CFrame = CFrame.new(0.8, 5.8, 0) * CFrame.Angles(0, 0, math.rad(90))
	canopy.Anchored = true
	canopy.Color = UI.AmberTube
	canopy.Material = Enum.Material.Neon
	canopy.Transparency = 0.25
	canopy.Parent = rigRoot

	local vpCam = Instance.new("Camera")
	vpCam.FieldOfView = 34
	vpCam.Parent = vpf
	vpf.CurrentCamera = vpCam

	local previewCaption = Instance.new("TextLabel")
	previewCaption.Size = UDim2.new(1, -12, 0, 34)
	previewCaption.Position = UDim2.new(0, 6, 1, -38)
	previewCaption.BackgroundTransparency = 1
	previewCaption.Font = Enum.Font.GothamBold
	previewCaption.TextSize = 11
	previewCaption.TextWrapped = true
	previewCaption.TextColor3 = UI.PaperModalInk
	previewCaption.ZIndex = 28
	previewCaption.Text = "揀選右邊外觀即時預覽 · PolicyService 認證零抽獎"
	previewCaption.Parent = previewBox

	-- 3B. Right Column: Category Tabs + Item Grid Scroll
	local tabButtons: { [TabId]: TextButton } = {} :: any
	for idx, tb in TABS do
		local tBtn = Instance.new("TextButton")
		tBtn.Size = UDim2.fromOffset(94, 28)
		tBtn.Position = UDim2.fromOffset(248 + (idx - 1) * 99, 68)
		tBtn.BackgroundColor3 = UI.IronPrompt
		tBtn.BorderSizePixel = 0
		tBtn.Font = Enum.Font.GothamBold
		tBtn.TextSize = 11
		tBtn.TextColor3 = UI.AmberTube
		tBtn.ZIndex = 28
		tBtn.Text = tb.label
		tBtn.Parent = shopModal

		local tst = Instance.new("UIStroke")
		tst.Color = UI.IronDivider
		tst.Thickness = 1.2
		tst.Parent = tBtn

		tabButtons[tb.id] = tBtn
	end

	local itemScroll = Instance.new("ScrollingFrame")
	itemScroll.Size = UDim2.fromOffset(492, 308)
	itemScroll.Position = UDim2.fromOffset(248, 104)
	itemScroll.BackgroundColor3 = Color3.fromHex("#130b09")
	itemScroll.BorderSizePixel = 0
	itemScroll.ScrollBarThickness = 4
	itemScroll.ScrollBarImageColor3 = UI.BrassKicker
	itemScroll.ZIndex = 27
	itemScroll.Parent = shopModal

	local function isCosmeticOwned(itemId: string): boolean
		for _, id in latestProfile.ownedCosmetics do
			if id == itemId then
				return true
			end
		end
		return false
	end

	local function rebuildShopList()
		openBtn.Text = `👕 士多 ${latestProfile.metaCoins} [B]`
		subStatsLbl.Text = string.format(
			"🪙 士多幣: $%d · 好友加成: +%d%% (%d位) · 成就章: %d/%d",
			latestProfile.metaCoins,
			latestProfile.friendBonusPct,
			latestProfile.friendCountInServer,
			#latestProfile.unlockedBadges,
			#CosmeticCatalogConfig.Badges
		)

		for id, btn in tabButtons do
			btn.TextColor3 = if id == activeTab then UI.JadeTube else UI.PaperModalInk
		end

		for _, child in itemScroll:GetChildren() do
			child:Destroy()
		end

		local rowIdx = 0
		if activeTab == "Passes" then
			for _, gp in CosmeticCatalogConfig.Gamepasses do
				rowIdx += 1
				local ownsPass = if gp.passKey == "VIPCourierPack"
					then latestProfile.ownsVIPPass
					else latestProfile.ownsPartyHostPass

				local card = Instance.new("Frame")
				card.Size = UDim2.new(1, -16, 0, 74)
				card.Position = UDim2.fromOffset(8, 8 + (rowIdx - 1) * 82)
				card.BackgroundColor3 = UI.IronPrompt
				card.BorderSizePixel = 0
				card.ZIndex = 28
				card.Parent = itemScroll

				local cst = Instance.new("UIStroke")
				cst.Color = UI.AmberTube
				cst.Thickness = 1.5
				cst.Parent = card

				local tLbl = Instance.new("TextLabel")
				tLbl.Size = UDim2.new(1, -132, 0, 24)
				tLbl.Position = UDim2.fromOffset(10, 8)
				tLbl.BackgroundTransparency = 1
				tLbl.Font = Enum.Font.GothamBold
				tLbl.TextSize = 13
				tLbl.TextXAlignment = Enum.TextXAlignment.Left
				tLbl.TextColor3 = UI.AmberTube
				tLbl.ZIndex = 29
				tLbl.Text = `★ {gp.titleZh} · {gp.titleEn}`
				tLbl.Parent = card

				local dLbl = Instance.new("TextLabel")
				dLbl.Size = UDim2.new(1, -132, 0, 34)
				dLbl.Position = UDim2.fromOffset(10, 32)
				dLbl.BackgroundTransparency = 1
				dLbl.Font = Enum.Font.Gotham
				dLbl.TextSize = 11
				dLbl.TextWrapped = true
				dLbl.TextXAlignment = Enum.TextXAlignment.Left
				dLbl.TextColor3 = UI.PaperModalInk
				dLbl.ZIndex = 29
				dLbl.Text = gp.descZh
				dLbl.Parent = card

				local actBtn = Instance.new("TextButton")
				actBtn.Size = UDim2.fromOffset(106, 36)
				actBtn.AnchorPoint = Vector2.new(1, 0.5)
				actBtn.Position = UDim2.new(1, -10, 0.5, 0)
				actBtn.BackgroundColor3 = UI.IronHousing
				actBtn.BorderSizePixel = 0
				actBtn.Font = Enum.Font.GothamBold
				actBtn.TextSize = 12
				actBtn.TextColor3 = if ownsPass then UI.JadeTube else UI.AmberTube
				actBtn.ZIndex = 29
				actBtn.Text = if ownsPass then "✓ 已擁有 OWNED" else "查看通行證"
				actBtn.Parent = card

				actBtn.Activated:Connect(function()
					if not ownsPass then
						promptPassRemote:FireServer(gp.passKey)
					end
				end)
			end
		else
			for _, item in CosmeticCatalogConfig.Items do
				if item.category == activeTab then
					rowIdx += 1
					local owned = isCosmeticOwned(item.itemId)
					local equipped = latestProfile.equippedByCategory[item.category] == item.itemId
					local canAfford = latestProfile.metaCoins >= item.priceMetaCoins

					local card = Instance.new("Frame")
					card.Size = UDim2.new(1, -16, 0, 68)
					card.Position = UDim2.fromOffset(8, 8 + (rowIdx - 1) * 74)
					card.BackgroundColor3 = UI.IronPrompt
					card.BorderSizePixel = 0
					card.ZIndex = 28
					card.Parent = itemScroll

					local cst = Instance.new("UIStroke")
					cst.Color = if equipped then UI.JadeTube elseif owned then UI.AmberTube else UI.IronDivider
					cst.Thickness = if equipped then 2.0 else 1.2
					cst.Parent = card

					local swatch = Instance.new("Frame")
					swatch.Size = UDim2.fromOffset(10, 48)
					swatch.Position = UDim2.fromOffset(8, 10)
					swatch.BackgroundColor3 = Color3.fromHex(item.previewHex)
					swatch.BorderSizePixel = 0
					swatch.ZIndex = 29
					swatch.Parent = card

					local tLbl = Instance.new("TextLabel")
					tLbl.Size = UDim2.new(1, -148, 0, 22)
					tLbl.Position = UDim2.fromOffset(26, 8)
					tLbl.BackgroundTransparency = 1
					tLbl.Font = Enum.Font.GothamBold
					tLbl.TextSize = 13
					tLbl.TextXAlignment = Enum.TextXAlignment.Left
					tLbl.TextColor3 = UI.WarmCreamInk
					tLbl.ZIndex = 29
					tLbl.Text = `[T{item.tier}] {item.titleZh} · {item.titleEn}`
					tLbl.Parent = card

					local dLbl = Instance.new("TextLabel")
					dLbl.Size = UDim2.new(1, -148, 0, 28)
					dLbl.Position = UDim2.fromOffset(26, 32)
					dLbl.BackgroundTransparency = 1
					dLbl.Font = Enum.Font.Gotham
					dLbl.TextSize = 11
					dLbl.TextWrapped = true
					dLbl.TextXAlignment = Enum.TextXAlignment.Left
					dLbl.TextColor3 = UI.BrassOchre
					dLbl.ZIndex = 29
					dLbl.Text = item.descZh
					dLbl.Parent = card

					local actBtn = Instance.new("TextButton")
					actBtn.Size = UDim2.fromOffset(108, 36)
					actBtn.AnchorPoint = Vector2.new(1, 0.5)
					actBtn.Position = UDim2.new(1, -10, 0.5, 0)
					actBtn.BackgroundColor3 = UI.IronHousing
					actBtn.BorderSizePixel = 0
					actBtn.Font = Enum.Font.GothamBold
					actBtn.TextSize = 12
					actBtn.ZIndex = 29
					if equipped then
						actBtn.TextColor3 = UI.JadeTube
						actBtn.Text = "✓ 已穿戴 EQUIPPED"
					elseif owned then
						actBtn.TextColor3 = UI.AmberTube
						actBtn.Text = "穿戴 EQUIP"
					else
						actBtn.TextColor3 = if canAfford then UI.AmberTube else UI.IronDivider
						actBtn.Text = `直購 ${item.priceMetaCoins}`
					end
					actBtn.Parent = card

					actBtn.Activated:Connect(function()
						previewColorHex = item.previewHex
						torso.Color = Color3.fromHex(previewColorHex)
						canopy.Color = Color3.fromHex(previewColorHex)
						previewCaption.Text = `{item.titleZh} · {item.titleEn}`
						buyOrEquipRemote:FireServer(item.itemId)
					end)
				end
			end
		end

		itemScroll.CanvasSize = UDim2.fromOffset(0, math.max(300, rowIdx * 76 + 12))
	end

	for id, btn in tabButtons do
		btn.Activated:Connect(function()
			activeTab = id
			rebuildShopList()
		end)
	end

	local function toggleShop()
		shopModal.Visible = not shopModal.Visible
		if shopModal.Visible then
			rebuildShopList()
			HKNeonTheme.playStarterFlicker(shopModal)
		end
	end

	openBtn.Activated:Connect(toggleShop)
	closeBtn.Activated:Connect(function()
		shopModal.Visible = false
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then
			return
		end
		if input.KeyCode == Enum.KeyCode.B then
			toggleShop()
		end
	end)

	syncProfileRemote.OnClientEvent:Connect(function(snap: Types.PlayerProfileSnapshotDTO)
		latestProfile = snap
		local eqOutfit = snap.equippedByCategory["Outfit"]
		local def = if eqOutfit then CosmeticCatalogConfig.getItem(eqOutfit) else nil
		if def then
			torso.Color = Color3.fromHex(def.previewHex)
		end
		local eqUmb = snap.equippedByCategory["Umbrella"]
		local uDef = if eqUmb then CosmeticCatalogConfig.getItem(eqUmb) else nil
		if uDef then
			canopy.Color = Color3.fromHex(uDef.previewHex)
		end
		rebuildShopList()
	end)

	local toastSeq = 0
	badgeToastRemote.OnClientEvent:Connect(function(titleZh: string, titleEn: string)
		toastSeq += 1
		local mySeq = toastSeq
		badgeToastLbl.Text = `🏆 解鎖成就章：{titleZh} · {titleEn}!`
		badgeToastBox.Visible = true
		HKNeonTheme.playStarterFlicker(badgeToastBox)
		task.delay(3.8, function()
			if toastSeq == mySeq then
				badgeToastBox.Visible = false
			end
		end)
	end)

	-- Rotate 3D Mannequin Turntable only while Cosmetic Stall Modal is open (0 GPU cost during shifts!)
	RunService.RenderStepped:Connect(function()
		if not shopModal.Visible then
			return
		end
		local angle = os.clock() * 0.9
		local camPos = Vector3.new(math.sin(angle) * 11.5, 4.6, math.cos(angle) * 11.5)
		vpCam.CFrame = CFrame.lookAt(camPos, Vector3.new(0, 3.6, 0))
	end)

	-- Suppress unused warning if Players service isn't queried further
	local _ = Players.LocalPlayer
end

return table.freeze(CosmeticShopUI)
