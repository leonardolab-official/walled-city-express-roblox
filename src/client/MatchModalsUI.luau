--!strict
-- Phase 2B Polished HK Tri-Tube Neon Match Modals:
--   1. 15s 3-Card Mode Ballot ("城寨快遞" Dual-Tube Header + Keep Friends Together + SocialService Invite + 1P AI Notice)
--   2. 15s End-of-Shift Red->Amber->Jade Tri-Tube Shift Ledger ("收工結算單 · SHIFT LEDGER")
--   3. Late-Join (< 90s) Rooftop Spectator Banner

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))

local HKNeonTheme = require(script.Parent:WaitForChild("HKNeonTheme"))
local PodiumAndCosmeticShopUI = require(script.Parent:WaitForChild("PodiumAndCosmeticShopUI"))

local MatchModalsUI = {}

local MODE_CARDS: { { id: Types.MatchMode, titleZh: string, titleEn: string, desc: string } } = {
	{
		id = "TurfScrambleFFA",
		titleZh = "街頭爭霸",
		titleEn = "TURF SCRAMBLE (FFA)",
		desc = "個人搶單賺錢賽 · Solo cash race, Dibs showdowns & rush waves",
	},
	{
		id = "SyndicateRelay4v4",
		titleZh = "4v4 街坊接力",
		titleEn = "4v4 SYNDICATE RELAY",
		desc = "紅龍堂 vs 翡翠幫 · Two crews compete for total syndicate revenue",
	},
	{
		id = "CoOpKaiTakRush",
		titleZh = "啟德趕貨",
		titleEn = "CO-OP KAI TAK RUSH",
		desc = "全體街坊合作達標 · Hit the dynamic server cash quota together!",
	},
}

function MatchModalsUI.init(parentGui: ScreenGui)
	local UI = Constants.UI
	local localPlayer = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local syncMatchState = remotes:WaitForChild("SyncMatchState") :: RemoteEvent
	local syncShiftSummary = remotes:WaitForChild("SyncShiftSummary") :: RemoteEvent
	local castModeVote = remotes:WaitForChild("CastModeVote") :: RemoteEvent
	local toggleKeepFriends = remotes:WaitForChild("ToggleKeepFriends") :: RemoteEvent

	-- =========================================================================
	-- A. 15s 3-MODE HK NEON BALLOT OVERLAY (VOTING PHASE)
	-- =========================================================================
	local voteOverlay = Instance.new("Frame")
	voteOverlay.Name = "ModeBallotOverlay"
	voteOverlay.Size = UDim2.fromScale(1, 1)
	voteOverlay.BackgroundColor3 = Color3.fromRGB(8, 6, 5)
	voteOverlay.BackgroundTransparency = 0.35
	voteOverlay.BorderSizePixel = 0
	voteOverlay.ZIndex = 20
	voteOverlay.Visible = false
	voteOverlay.Parent = parentGui

	-- Iconic Dual-Tube "城寨快遞" Songti Signboard (Vermilion Glyphs inside Jade Double Border)
	local titleSign = HKNeonTheme.createSignbox(
		"HeroDualTubeSignboard",
		UDim2.fromOffset(396, 98),
		UDim2.new(0.5, 0, 0.14, 0),
		Vector2.new(0.5, 0),
		"Jade",
		voteOverlay
	)
	titleSign.ZIndex = 21

	local titleZhLbl = Instance.new("TextLabel")
	titleZhLbl.Size = UDim2.new(1, -20, 0, 56)
	titleZhLbl.Position = UDim2.fromOffset(10, 8)
	titleZhLbl.BackgroundTransparency = 1
	titleZhLbl.Font = Enum.Font.Michroma
	titleZhLbl.TextSize = 40
	titleZhLbl.TextColor3 = UI.VermilionTube
	titleZhLbl.TextStrokeColor3 = UI.VermilionCore
	titleZhLbl.TextStrokeTransparency = 0.65
	titleZhLbl.ZIndex = 22
	titleZhLbl.Text = "城 寨 快 遞"
	titleZhLbl.Parent = titleSign

	local titleEnLbl = Instance.new("TextLabel")
	titleEnLbl.Size = UDim2.new(1, -20, 0, 22)
	titleEnLbl.Position = UDim2.fromOffset(10, 66)
	titleEnLbl.BackgroundTransparency = 1
	titleEnLbl.Font = Enum.Font.GothamBold
	titleEnLbl.TextSize = 14
	titleEnLbl.TextColor3 = UI.AmberTube
	titleEnLbl.ZIndex = 22
	titleEnLbl.Text = "WALLED CITY EXPRESS · 開工投票"
	titleEnLbl.Parent = titleSign

	local ballotTimerLbl = Instance.new("TextLabel")
	ballotTimerLbl.Size = UDim2.fromOffset(480, 26)
	ballotTimerLbl.AnchorPoint = Vector2.new(0.5, 0)
	ballotTimerLbl.Position = UDim2.new(0.5, 0, 0.14, 108)
	ballotTimerLbl.BackgroundTransparency = 1
	ballotTimerLbl.Font = Enum.Font.GothamBold
	ballotTimerLbl.TextSize = 14
	ballotTimerLbl.TextColor3 = UI.WarmCreamInk
	ballotTimerLbl.ZIndex = 21
	ballotTimerLbl.Text = "揀選今更玩法 · SELECT SHIFT MODE (15s)"
	ballotTimerLbl.Parent = voteOverlay

	-- 3 Horizontal Mode Cards
	local cardsContainer = Instance.new("Frame")
	cardsContainer.Size = UDim2.fromOffset(736, 152)
	cardsContainer.AnchorPoint = Vector2.new(0.5, 0)
	cardsContainer.Position = UDim2.new(0.5, 0, 0.14, 142)
	cardsContainer.BackgroundTransparency = 1
	cardsContainer.ZIndex = 21
	cardsContainer.Parent = voteOverlay

	local cardBadges: { [Types.MatchMode]: TextLabel } = {} :: any
	local cardFrames: { [Types.MatchMode]: Frame } = {} :: any
	local myVotedMode: Types.MatchMode = "TurfScrambleFFA"

	for idx, spec in MODE_CARDS do
		local cFrame = HKNeonTheme.createSignbox(
			`VoteCard_{spec.id}`,
			UDim2.fromOffset(236, 148),
			UDim2.fromOffset((idx - 1) * 250, 0),
			Vector2.new(0, 0),
			if idx == 1 then "TriTube" else "Iron",
			cardsContainer
		)
		cFrame.ZIndex = 22
		cardFrames[spec.id] = cFrame

		local btn = Instance.new("TextButton")
		btn.Size = UDim2.fromScale(1, 1)
		btn.BackgroundTransparency = 1
		btn.Text = ""
		btn.ZIndex = 25
		btn.Parent = cFrame

		local zhH = Instance.new("TextLabel")
		zhH.Size = UDim2.new(1, -72, 0, 26)
		zhH.Position = UDim2.fromOffset(12, 12)
		zhH.BackgroundTransparency = 1
		zhH.Font = Enum.Font.GothamBold
		zhH.TextSize = 18
		zhH.TextXAlignment = Enum.TextXAlignment.Left
		zhH.TextColor3 = UI.WarmCreamInk
		zhH.ZIndex = 23
		zhH.Text = spec.titleZh
		zhH.Parent = cFrame

		local enH = Instance.new("TextLabel")
		enH.Size = UDim2.new(1, -24, 0, 18)
		enH.Position = UDim2.fromOffset(12, 40)
		enH.BackgroundTransparency = 1
		enH.Font = Enum.Font.GothamBold
		enH.TextSize = 11
		enH.TextXAlignment = Enum.TextXAlignment.Left
		enH.TextColor3 = UI.AmberTube
		enH.ZIndex = 23
		enH.Text = spec.titleEn
		enH.Parent = cFrame

		local descLbl = Instance.new("TextLabel")
		descLbl.Size = UDim2.new(1, -24, 0, 56)
		descLbl.Position = UDim2.fromOffset(12, 66)
		descLbl.BackgroundTransparency = 1
		descLbl.Font = Enum.Font.Gotham
		descLbl.TextSize = 12
		descLbl.TextWrapped = true
		descLbl.TextXAlignment = Enum.TextXAlignment.Left
		descLbl.TextYAlignment = Enum.TextYAlignment.Top
		descLbl.TextColor3 = UI.PaperModalInk
		descLbl.ZIndex = 23
		descLbl.Text = spec.desc
		descLbl.Parent = cFrame

		local votePill = Instance.new("TextLabel")
		votePill.Size = UDim2.fromOffset(52, 26)
		votePill.AnchorPoint = Vector2.new(1, 0)
		votePill.Position = UDim2.new(1, -10, 0, 12)
		votePill.BackgroundColor3 = UI.IronPrompt
		votePill.BorderSizePixel = 0
		votePill.Font = Enum.Font.RobotoMono
		votePill.TextSize = 12
		votePill.TextColor3 = UI.AmberTube
		votePill.ZIndex = 23
		votePill.Text = "0 票"
		votePill.Parent = cFrame

		local pillStroke = Instance.new("UIStroke")
		pillStroke.Color = UI.AmberTube
		pillStroke.Thickness = 1.2
		pillStroke.Parent = votePill

		cardBadges[spec.id] = votePill

		btn.Activated:Connect(function()
			myVotedMode = spec.id
			castModeVote:FireServer(spec.id)
			for mId, frm in cardFrames do
				local st = frm:FindFirstChild("NeonOuterBloom") :: UIStroke?
				if st then
					st.Color = if mId == myVotedMode then UI.JadeTube else UI.IronSlipBorder
					st.Thickness = if mId == myVotedMode then 3.2 else 1.5
				end
			end
			HKNeonTheme.playStarterFlicker(cFrame)
		end)
	end

	-- Bottom Party & Invite Action Bar
	local socialBar = Instance.new("Frame")
	socialBar.Size = UDim2.fromOffset(560, 40)
	socialBar.AnchorPoint = Vector2.new(0.5, 0)
	socialBar.Position = UDim2.new(0.5, 0, 0.14, 308)
	socialBar.BackgroundTransparency = 1
	socialBar.ZIndex = 22
	socialBar.Parent = voteOverlay

	local keepFriendsOn = true
	local partyBox = HKNeonTheme.createSignbox(
		"KeepFriendsBtn",
		UDim2.fromOffset(264, 38),
		UDim2.fromOffset(0, 0),
		Vector2.new(0, 0),
		"Jade",
		socialBar
	)
	partyBox.ZIndex = 23

	local partyBtn = Instance.new("TextButton")
	partyBtn.Size = UDim2.fromScale(1, 1)
	partyBtn.BackgroundTransparency = 1
	partyBtn.Font = Enum.Font.GothamBold
	partyBtn.TextSize = 12
	partyBtn.TextColor3 = UI.JadeTube
	partyBtn.ZIndex = 24
	partyBtn.Text = "好友同隊 KEEP FRIENDS: ON"
	partyBtn.Parent = partyBox

	partyBtn.Activated:Connect(function()
		keepFriendsOn = not keepFriendsOn
		toggleKeepFriends:FireServer(keepFriendsOn)
		partyBtn.Text = if keepFriendsOn then "好友同隊 KEEP FRIENDS: ON" else "好友同隊 KEEP FRIENDS: OFF"
		partyBtn.TextColor3 = if keepFriendsOn then UI.JadeTube else UI.BrassOchre
	end)

	local inviteBox = HKNeonTheme.createSignbox(
		"InviteFriendsBtn",
		UDim2.fromOffset(264, 38),
		UDim2.new(1, 0, 0, 0),
		Vector2.new(1, 0),
		"Amber",
		socialBar
	)
	inviteBox.ZIndex = 23

	local inviteBtn = Instance.new("TextButton")
	inviteBtn.Size = UDim2.fromScale(1, 1)
	inviteBtn.BackgroundTransparency = 1
	inviteBtn.Font = Enum.Font.GothamBold
	inviteBtn.TextSize = 12
	inviteBtn.TextColor3 = UI.AmberTube
	inviteBtn.ZIndex = 24
	inviteBtn.Text = "+ 邀請好友 INVITE (+10% BONUS)"
	inviteBtn.Parent = inviteBox

	inviteBtn.Activated:Connect(function()
		pcall(function()
			SocialService:PromptGameInvite(localPlayer)
		end)
	end)

	local soloAiNotice = Instance.new("TextLabel")
	soloAiNotice.Size = UDim2.fromOffset(560, 22)
	soloAiNotice.AnchorPoint = Vector2.new(0.5, 0)
	soloAiNotice.Position = UDim2.new(0.5, 0, 0.14, 354)
	soloAiNotice.BackgroundTransparency = 1
	soloAiNotice.Font = Enum.Font.GothamMedium
	soloAiNotice.TextSize = 12
	soloAiNotice.TextColor3 = UI.AmberTube
	soloAiNotice.ZIndex = 22
	soloAiNotice.Text = "單人開工：細郭、梅姐、阿標 3 位 AI 街坊快遞員將同場競逐！"
	soloAiNotice.Parent = voteOverlay

	-- =========================================================================
	-- B. END-OF-SHIFT TRI-TUBE LEDGER ("收工結算單 · SHIFT LEDGER")
	-- =========================================================================
	local ledgerOverlay = Instance.new("Frame")
	ledgerOverlay.Name = "ShiftLedgerOverlay"
	ledgerOverlay.Size = UDim2.fromScale(1, 1)
	ledgerOverlay.BackgroundColor3 = Color3.fromRGB(8, 6, 5)
	ledgerOverlay.BackgroundTransparency = 0.32
	ledgerOverlay.BorderSizePixel = 0
	ledgerOverlay.ZIndex = 25
	ledgerOverlay.Visible = false
	ledgerOverlay.Parent = parentGui

	local ledgerSheet = HKNeonTheme.createSignbox(
		"ShiftLedgerSheet",
		UDim2.fromOffset(456, 388),
		UDim2.fromScale(0.5, 0.5),
		Vector2.new(0.5, 0.5),
		"TriTube",
		ledgerOverlay
	)
	ledgerSheet.ZIndex = 26

	local ledgerHeader = Instance.new("TextLabel")
	ledgerHeader.Size = UDim2.new(1, -28, 0, 26)
	ledgerHeader.Position = UDim2.fromOffset(14, 12)
	ledgerHeader.BackgroundTransparency = 1
	ledgerHeader.Font = Enum.Font.GothamBold
	ledgerHeader.TextSize = 18
	ledgerHeader.TextXAlignment = Enum.TextXAlignment.Left
	ledgerHeader.TextColor3 = UI.WarmCreamInk
	ledgerHeader.ZIndex = 27
	ledgerHeader.Text = "收工結算單 · SHIFT LEDGER"
	ledgerHeader.Parent = ledgerSheet

	local winnerBanner = Instance.new("TextLabel")
	winnerBanner.Size = UDim2.new(1, -28, 0, 20)
	winnerBanner.Position = UDim2.fromOffset(14, 40)
	winnerBanner.BackgroundTransparency = 1
	winnerBanner.Font = Enum.Font.GothamBold
	winnerBanner.TextSize = 13
	winnerBanner.TextXAlignment = Enum.TextXAlignment.Left
	winnerBanner.TextColor3 = UI.AmberTube
	winnerBanner.ZIndex = 27
	winnerBanner.Text = ""
	winnerBanner.Parent = ledgerSheet

	-- 3 Recessed Iron KPI Tiles (DONE / STREAK / EARNED)
	local kpiValues: { TextLabel } = {}
	local kpiSpecs = {
		{ label = "送達 DONE", col = UI.JadeTube },
		{ label = "最高連勝 STREAK", col = UI.WarmCreamInk },
		{ label = "總收入 EARNED", col = UI.AmberTube },
	}
	for idx, ks in kpiSpecs do
		local tile = Instance.new("Frame")
		tile.Size = UDim2.fromOffset(136, 56)
		tile.Position = UDim2.fromOffset(14 + (idx - 1) * 146, 68)
		tile.BackgroundColor3 = UI.IronPrompt
		tile.BorderSizePixel = 0
		tile.ZIndex = 27
		tile.Parent = ledgerSheet

		local tst = Instance.new("UIStroke")
		tst.Color = UI.IronDivider
		tst.Thickness = 1.2
		tst.Parent = tile

		local kl = Instance.new("TextLabel")
		kl.Size = UDim2.new(1, -12, 0, 16)
		kl.Position = UDim2.fromOffset(6, 6)
		kl.BackgroundTransparency = 1
		kl.Font = Enum.Font.GothamBold
		kl.TextSize = 10
		kl.TextXAlignment = Enum.TextXAlignment.Left
		kl.TextColor3 = UI.BrassKicker
		kl.ZIndex = 28
		kl.Text = ks.label
		kl.Parent = tile

		local kv = Instance.new("TextLabel")
		kv.Size = UDim2.new(1, -12, 0, 28)
		kv.Position = UDim2.fromOffset(6, 24)
		kv.BackgroundTransparency = 1
		kv.Font = Enum.Font.RobotoMono
		kv.TextSize = 22
		kv.TextXAlignment = Enum.TextXAlignment.Left
		kv.TextColor3 = ks.col
		kv.ZIndex = 28
		kv.Text = "0"
		kv.Parent = tile
		table.insert(kpiValues, kv)
	end

	local receiptScroll = Instance.new("ScrollingFrame")
	receiptScroll.Size = UDim2.new(1, -28, 0, 158)
	receiptScroll.Position = UDim2.fromOffset(14, 134)
	receiptScroll.BackgroundColor3 = Color3.fromHex("#130b09")
	receiptScroll.BorderSizePixel = 0
	receiptScroll.ScrollBarThickness = 4
	receiptScroll.ScrollBarImageColor3 = UI.BrassKicker
	receiptScroll.ZIndex = 27
	receiptScroll.Parent = ledgerSheet

	local metaCoinsLbl = Instance.new("TextLabel")
	metaCoinsLbl.Size = UDim2.new(1, -28, 0, 22)
	metaCoinsLbl.Position = UDim2.fromOffset(14, 296)
	metaCoinsLbl.BackgroundTransparency = 1
	metaCoinsLbl.Font = Enum.Font.GothamBold
	metaCoinsLbl.TextSize = 12
	metaCoinsLbl.TextXAlignment = Enum.TextXAlignment.Left
	metaCoinsLbl.TextColor3 = UI.AmberTube
	metaCoinsLbl.ZIndex = 28
	metaCoinsLbl.Text = "🪙 本更入袋代幣 META COINS: +0"
	metaCoinsLbl.Parent = ledgerSheet

	local shopQuickBox = HKNeonTheme.createSignbox(
		"PostShiftShopBtnBox",
		UDim2.fromOffset(132, 44),
		UDim2.new(0, 14, 1, -14),
		Vector2.new(0, 1),
		"Amber",
		ledgerSheet
	)
	shopQuickBox.ZIndex = 27

	local shopQuickBtn = Instance.new("TextButton")
	shopQuickBtn.Size = UDim2.fromScale(1, 1)
	shopQuickBtn.BackgroundTransparency = 1
	shopQuickBtn.Font = Enum.Font.GothamBold
	shopQuickBtn.TextSize = 13
	shopQuickBtn.TextColor3 = UI.AmberTube
	shopQuickBtn.ZIndex = 28
	shopQuickBtn.Text = "🛍️ 城寨百貨 [B]"
	shopQuickBtn.Parent = shopQuickBox
	shopQuickBtn.Activated:Connect(function()
		PodiumAndCosmeticShopUI.toggleShopModal(true)
	end)

	local nextShiftBox = HKNeonTheme.createSignbox(
		"NextShiftButtonBox",
		UDim2.new(1, -168, 0, 44),
		UDim2.new(1, -14, 1, -14),
		Vector2.new(1, 1),
		"Jade",
		ledgerSheet
	)
	nextShiftBox.ZIndex = 27

	local nextShiftLbl = Instance.new("TextLabel")
	nextShiftLbl.Size = UDim2.fromScale(1, 1)
	nextShiftLbl.BackgroundTransparency = 1
	nextShiftLbl.Font = Enum.Font.GothamBold
	nextShiftLbl.TextSize = 15
	nextShiftLbl.TextColor3 = UI.JadeTube
	nextShiftLbl.ZIndex = 28
	nextShiftLbl.Text = "繼續開工 · NEXT SHIFT IN 20s"
	nextShiftLbl.Parent = nextShiftBox

	-- =========================================================================
	-- C. LATE-JOIN ROOFTOP SPECTATOR BANNER (< 90s LEFT)
	-- =========================================================================
	local specBox = HKNeonTheme.createSignbox(
		"SpectatorBanner",
		UDim2.fromOffset(386, 36),
		UDim2.new(0.5, 0, 1, -28),
		Vector2.new(0.5, 1),
		"Amber",
		parentGui
	)
	specBox.Visible = false

	local specLbl = Instance.new("TextLabel")
	specLbl.Size = UDim2.fromScale(1, 1)
	specLbl.BackgroundTransparency = 1
	specLbl.Font = Enum.Font.GothamBold
	specLbl.TextSize = 12
	specLbl.TextColor3 = UI.AmberTube
	specLbl.Text = "天台觀戰中 · SPECTATING — NEXT SHIFT SOON"
	specLbl.Parent = specBox

	-- Wire Remotes
	syncMatchState.OnClientEvent:Connect(function(st: Types.MatchStateDTO)
		local wasVoting = voteOverlay.Visible
		voteOverlay.Visible = (st.phase == "VOTING")
		ledgerOverlay.Visible = (st.phase == "POST_SHIFT")
		specBox.Visible = (st.phase == "ACTIVE_SHIFT" and localPlayer:GetAttribute("IsSpectator") == true)

		if st.phase == "VOTING" then
			if not wasVoting then
				HKNeonTheme.playStarterFlicker(titleSign)
			end
			ballotTimerLbl.Text = `揀選今更玩法 · SELECT SHIFT MODE ({st.phaseRemainingSecs}s)`
			cardBadges.TurfScrambleFFA.Text = `{st.voteCounts.TurfScrambleFFA} 票`
			cardBadges.SyndicateRelay4v4.Text = `{st.voteCounts.SyndicateRelay4v4} 票`
			cardBadges.CoOpKaiTakRush.Text = `{st.voteCounts.CoOpKaiTakRush} 票`
			soloAiNotice.Visible = (#Players:GetPlayers() <= 1)
		elseif st.phase == "POST_SHIFT" then
			nextShiftLbl.Text = `繼續開工 · NEXT SHIFT IN {st.phaseRemainingSecs}s`
		elseif specBox.Visible then
			specLbl.Text = `天台觀戰中 · NEXT SHIFT VOTE IN {st.phaseRemainingSecs}s`
		end
	end)

	syncShiftSummary.OnClientEvent:Connect(function(sum: Types.ShiftSummaryDTO)
		HKNeonTheme.playStarterFlicker(ledgerSheet)
		winnerBanner.Text = `{sum.winnerHeadlineZh} · {sum.winnerHeadlineEn}`
		kpiValues[1].Text = tostring(sum.myDeliveries)
		kpiValues[2].Text = string.format("×%.2f", sum.myPeakStreak)
		kpiValues[3].Text = `${sum.myTotalCash}`

		local coins = sum.metaCoinsEarned or 0
		local fPct = sum.friendBonusPct or 0
		local vipTxt = if sum.vipMultiplierApplied == true then " · VIP ×1.5" else ""
		local friendTxt = if fPct > 0 then ` · 好友同場 +{fPct}%` else ""
		metaCoinsLbl.Text = `🪙 本更入袋代幣 META COINS: +{coins}{friendTxt}{vipTxt}`

		for _, child in receiptScroll:GetChildren() do
			child:Destroy()
		end

		local rows = sum.myReceipts
		if #rows == 0 then
			local empty = Instance.new("TextLabel")
			empty.Size = UDim2.new(1, 0, 0, 44)
			empty.BackgroundTransparency = 1
			empty.Font = Enum.Font.Gotham
			empty.TextSize = 13
			empty.TextColor3 = UI.BrassOchre
			empty.ZIndex = 28
			empty.Text = "今更未有送貨記錄 · No completed orders this shift"
			empty.Parent = receiptScroll
			receiptScroll.CanvasSize = UDim2.fromOffset(0, 48)
		else
			for idx, r in rows do
				local rowFrame = Instance.new("Frame")
				rowFrame.Size = UDim2.new(1, -12, 0, 28)
				rowFrame.Position = UDim2.fromOffset(6, (idx - 1) * 30)
				rowFrame.BackgroundTransparency = 1
				rowFrame.ZIndex = 28
				rowFrame.Parent = receiptScroll

				local left = Instance.new("TextLabel")
				left.Size = UDim2.new(1, -84, 1, 0)
				left.BackgroundTransparency = 1
				left.Font = Enum.Font.GothamMedium
				left.TextSize = 13
				left.TextXAlignment = Enum.TextXAlignment.Left
				left.TextColor3 = UI.WarmCreamInk
				left.ZIndex = 28
				local mark = if r.status == "DONE"
					then "✓"
					elseif r.status == "RELAY_SPLIT" then "🤝"
					elseif r.status == "STARTER" then "★"
					else "✕"
				left.Text = `{mark} {r.titleZh} · {r.titleEn}`
				left.Parent = rowFrame

				local right = Instance.new("TextLabel")
				right.Size = UDim2.fromOffset(78, 28)
				right.AnchorPoint = Vector2.new(1, 0)
				right.Position = UDim2.fromScale(1, 0)
				right.BackgroundTransparency = 1
				right.Font = Enum.Font.RobotoMono
				right.TextSize = 13
				right.TextXAlignment = Enum.TextXAlignment.Right
				right.TextColor3 = if r.cashDelta >= 0 then UI.JadeTube else UI.VermilionTube
				right.ZIndex = 28
				right.Text = if r.cashDelta >= 0 then `+${r.cashDelta}` else `-${math.abs(r.cashDelta)}`
				right.Parent = rowFrame
			end
			receiptScroll.CanvasSize = UDim2.fromOffset(0, #rows * 30 + 8)
		end
	end)
end

return table.freeze(MatchModalsUI)
