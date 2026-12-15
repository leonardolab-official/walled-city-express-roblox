--!strict
-- Phase 2B + Phase 5 (Task P5.1) Polished HK Tri-Tube Neon Match Modals & 20s Rooftop Podium Ceremony:
--   1. 15s 3-Card Mode Ballot ("城寨快遞" Dual-Tube Header + Keep Friends Together + SocialService Invite + 1P AI Notice)
--   2. 20s End-of-Shift 3D Rooftop Podium Camera + Top 3 Podium + 5 Glowing Superlative Neon Plaques
--      + Red->Amber->Jade Tri-Tube Shift Ledger ("收工結算單 · SHIFT LEDGER") & Meta-Coin Settlement
--   3. Late-Join (< 90s) Rooftop Spectator Banner

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SocialService = game:GetService("SocialService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))

local HKNeonTheme = require(script.Parent:WaitForChild("HKNeonTheme"))

local MatchModalsUI = {}

local PODIUM_LOOK_AT = Vector3.new(355.0, 131.6, 302.0)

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

local function tubeAccentColor(UI: any, style: "Amber" | "Jade" | "Vermilion"): Color3
	if style == "Jade" then
		return UI.JadeTube
	elseif style == "Vermilion" then
		return UI.VermilionTube
	end
	return UI.AmberTube
end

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
	-- B. 20s ROOFTOP PODIUM CEREMONY, 5 SUPERLATIVE PLAQUES & TRI-TUBE LEDGER
	-- =========================================================================
	local ledgerOverlay = Instance.new("Frame")
	ledgerOverlay.Name = "ShiftLedgerOverlay"
	ledgerOverlay.Size = UDim2.fromScale(1, 1)
	ledgerOverlay.BackgroundColor3 = Color3.fromRGB(8, 6, 5)
	ledgerOverlay.BackgroundTransparency = 0.56
	ledgerOverlay.BorderSizePixel = 0
	ledgerOverlay.ZIndex = 25
	ledgerOverlay.Visible = false
	ledgerOverlay.Parent = parentGui

	-- Toggle button to hide/show panels and admire the 3D Rooftop Podium Ceremony unobstructed
	local podiumViewOnly = false
	local togglePodiumCamBox = HKNeonTheme.createSignbox(
		"TogglePodiumShowcaseBtn",
		UDim2.fromOffset(212, 32),
		UDim2.new(0.5, 0, 0, 12),
		Vector2.new(0.5, 0),
		"Amber",
		ledgerOverlay
	)
	togglePodiumCamBox.ZIndex = 29

	local togglePodiumCamBtn = Instance.new("TextButton")
	togglePodiumCamBtn.Size = UDim2.fromScale(1, 1)
	togglePodiumCamBtn.BackgroundTransparency = 1
	togglePodiumCamBtn.Font = Enum.Font.GothamBold
	togglePodiumCamBtn.TextSize = 11
	togglePodiumCamBtn.TextColor3 = UI.AmberTube
	togglePodiumCamBtn.ZIndex = 30
	togglePodiumCamBtn.Text = "🎥 全景睇天台頒獎台 · PODIUM VIEW"
	togglePodiumCamBtn.Parent = togglePodiumCamBox

	-- Responsive two-column Ceremony Container (`876 x 430`, auto-scaled for mobile handsets)
	local ceremonyContainer = Instance.new("Frame")
	ceremonyContainer.Name = "PostShiftCeremonyContainer"
	ceremonyContainer.Size = UDim2.fromOffset(876, 430)
	ceremonyContainer.AnchorPoint = Vector2.new(0.5, 0.5)
	ceremonyContainer.Position = UDim2.new(0.5, 0, 0.53, 0)
	ceremonyContainer.BackgroundTransparency = 1
	ceremonyContainer.ZIndex = 26
	ceremonyContainer.Parent = ledgerOverlay

	local ceremonyScale = Instance.new("UIScale")
	ceremonyScale.Scale = 1.0
	ceremonyScale.Parent = ceremonyContainer

	togglePodiumCamBtn.Activated:Connect(function()
		podiumViewOnly = not podiumViewOnly
		ceremonyContainer.Visible = not podiumViewOnly
		ledgerOverlay.BackgroundTransparency = if podiumViewOnly then 0.92 else 0.56
		togglePodiumCamBtn.Text = if podiumViewOnly
			then "🧾 返回收工結算單 · SHOW LEDGER"
			else "🎥 全景睇天台頒獎台 · PODIUM VIEW"
	end)

	-- B1. LEFT PANEL: Top 3 Rooftop Podium + 5 Glowing Superlative Neon Plaques
	local awardsPanel = HKNeonTheme.createSignbox(
		"PodiumAndSuperlativesPanel",
		UDim2.fromOffset(412, 430),
		UDim2.fromOffset(0, 0),
		Vector2.new(0, 0),
		"Amber",
		ceremonyContainer
	)
	awardsPanel.ZIndex = 26

	local awardsHeader = Instance.new("TextLabel")
	awardsHeader.Size = UDim2.new(1, -24, 0, 24)
	awardsHeader.Position = UDim2.fromOffset(12, 10)
	awardsHeader.BackgroundTransparency = 1
	awardsHeader.Font = Enum.Font.GothamBlack
	awardsHeader.TextSize = 15
	awardsHeader.TextXAlignment = Enum.TextXAlignment.Left
	awardsHeader.TextColor3 = UI.AmberTube
	awardsHeader.ZIndex = 27
	awardsHeader.Text = "🏆 天台頒獎台 & 街坊榮譽 · PODIUM & AWARDS"
	awardsHeader.Parent = awardsPanel

	-- Top 3 Podium Cards Row
	type PodiumSlotUI = {
		frame: Frame,
		nameLbl: TextLabel,
		statLbl: TextLabel,
	}
	local podiumCards: { PodiumSlotUI } = {}
	local podiumSpecs = {
		{ rank = 1, badge = "👑 #1 冠軍", col = UI.AmberTube },
		{ rank = 2, badge = "🥈 #2 亞軍", col = UI.JadeTube },
		{ rank = 3, badge = "🥉 #3 季軍", col = UI.VermilionTube },
	}
	for idx, ps in podiumSpecs do
		local pCard = Instance.new("Frame")
		pCard.Name = `PodiumCard_{ps.rank}`
		pCard.Size = UDim2.fromOffset(124, 68)
		pCard.Position = UDim2.fromOffset(12 + (idx - 1) * 132, 40)
		pCard.BackgroundColor3 = UI.IronPrompt
		pCard.BorderSizePixel = 0
		pCard.ZIndex = 27
		pCard.Parent = awardsPanel

		local pst = Instance.new("UIStroke")
		pst.Color = ps.col
		pst.Thickness = if ps.rank == 1 then 2.0 else 1.2
		pst.Parent = pCard

		local rkLbl = Instance.new("TextLabel")
		rkLbl.Size = UDim2.new(1, -10, 0, 18)
		rkLbl.Position = UDim2.fromOffset(6, 4)
		rkLbl.BackgroundTransparency = 1
		rkLbl.Font = Enum.Font.GothamBold
		rkLbl.TextSize = 11
		rkLbl.TextXAlignment = Enum.TextXAlignment.Left
		rkLbl.TextColor3 = ps.col
		rkLbl.ZIndex = 28
		rkLbl.Text = ps.badge
		rkLbl.Parent = pCard

		local nmLbl = Instance.new("TextLabel")
		nmLbl.Size = UDim2.new(1, -10, 0, 20)
		nmLbl.Position = UDim2.fromOffset(6, 24)
		nmLbl.BackgroundTransparency = 1
		nmLbl.Font = Enum.Font.GothamBold
		nmLbl.TextSize = 12
		nmLbl.TextXAlignment = Enum.TextXAlignment.Left
		nmLbl.TextTruncate = Enum.TextTruncate.AtEnd
		nmLbl.TextColor3 = UI.WarmCreamInk
		nmLbl.ZIndex = 28
		nmLbl.Text = "—"
		nmLbl.Parent = pCard

		local stLbl = Instance.new("TextLabel")
		stLbl.Size = UDim2.new(1, -10, 0, 18)
		stLbl.Position = UDim2.fromOffset(6, 45)
		stLbl.BackgroundTransparency = 1
		stLbl.Font = Enum.Font.RobotoMono
		stLbl.TextSize = 11
		stLbl.TextXAlignment = Enum.TextXAlignment.Left
		stLbl.TextColor3 = UI.PaperModalInk
		stLbl.ZIndex = 28
		stLbl.Text = "$0 · 0單"
		stLbl.Parent = pCard

		table.insert(podiumCards, {
			frame = pCard,
			nameLbl = nmLbl,
			statLbl = stLbl,
		})
	end

	local supSectionKicker = Instance.new("TextLabel")
	supSectionKicker.Size = UDim2.new(1, -24, 0, 18)
	supSectionKicker.Position = UDim2.fromOffset(12, 116)
	supSectionKicker.BackgroundTransparency = 1
	supSectionKicker.Font = Enum.Font.GothamBold
	supSectionKicker.TextSize = 11
	supSectionKicker.TextXAlignment = Enum.TextXAlignment.Left
	supSectionKicker.TextColor3 = UI.BrassKicker
	supSectionKicker.ZIndex = 27
	supSectionKicker.Text = "五項城寨榮譽霓虹牌 · 5 SHIFT SUPERLATIVE PLAQUES (+🪙50 EACH)"
	supSectionKicker.Parent = awardsPanel

	-- 5 Pre-allocated Glowing Superlative Neon Plaques
	type SuperlativePlaqueUI = {
		frame: Frame,
		stroke: UIStroke,
		titleLbl: TextLabel,
		winnerLbl: TextLabel,
		bonusLbl: TextLabel,
	}
	local plaqueRows: { SuperlativePlaqueUI } = {}
	for i = 1, 5 do
		local pRow = Instance.new("Frame")
		pRow.Name = `SuperlativePlaque_{i}`
		pRow.Size = UDim2.new(1, -24, 0, 52)
		pRow.Position = UDim2.fromOffset(12, 138 + (i - 1) * 56)
		pRow.BackgroundColor3 = UI.IronPrompt
		pRow.BorderSizePixel = 0
		pRow.ZIndex = 27
		pRow.Parent = awardsPanel

		local st = Instance.new("UIStroke")
		st.Color = UI.AmberTube
		st.Thickness = 1.5
		st.Parent = pRow

		local tLbl = Instance.new("TextLabel")
		tLbl.Size = UDim2.new(1, -110, 0, 22)
		tLbl.Position = UDim2.fromOffset(10, 5)
		tLbl.BackgroundTransparency = 1
		tLbl.Font = Enum.Font.GothamBold
		tLbl.TextSize = 13
		tLbl.TextXAlignment = Enum.TextXAlignment.Left
		tLbl.TextColor3 = UI.AmberTube
		tLbl.ZIndex = 28
		tLbl.Text = ""
		tLbl.Parent = pRow

		local wLbl = Instance.new("TextLabel")
		wLbl.Size = UDim2.new(1, -110, 0, 20)
		wLbl.Position = UDim2.fromOffset(10, 27)
		wLbl.BackgroundTransparency = 1
		wLbl.Font = Enum.Font.GothamMedium
		wLbl.TextSize = 12
		wLbl.TextXAlignment = Enum.TextXAlignment.Left
		wLbl.TextColor3 = UI.WarmCreamInk
		wLbl.ZIndex = 28
		wLbl.Text = ""
		wLbl.Parent = pRow

		local bLbl = Instance.new("TextLabel")
		bLbl.Size = UDim2.fromOffset(96, 26)
		bLbl.AnchorPoint = Vector2.new(1, 0.5)
		bLbl.Position = UDim2.new(1, -8, 0.5, 0)
		bLbl.BackgroundColor3 = UI.IronHousing
		bLbl.BorderSizePixel = 0
		bLbl.Font = Enum.Font.RobotoMono
		bLbl.TextSize = 11
		bLbl.TextColor3 = UI.AmberTube
		bLbl.ZIndex = 28
		bLbl.Text = "+🪙50"
		bLbl.Parent = pRow

		table.insert(plaqueRows, {
			frame = pRow,
			stroke = st,
			titleLbl = tLbl,
			winnerLbl = wLbl,
			bonusLbl = bLbl,
		})
	end

	-- B2. RIGHT PANEL: Red->Amber->Jade Tri-Tube Shift Ledger ("收工結算單 · SHIFT LEDGER")
	local ledgerSheet = HKNeonTheme.createSignbox(
		"ShiftLedgerSheet",
		UDim2.fromOffset(452, 430),
		UDim2.new(1, 0, 0, 0),
		Vector2.new(1, 0),
		"TriTube",
		ceremonyContainer
	)
	ledgerSheet.ZIndex = 26

	local ledgerHeader = Instance.new("TextLabel")
	ledgerHeader.Size = UDim2.new(1, -28, 0, 24)
	ledgerHeader.Position = UDim2.fromOffset(14, 10)
	ledgerHeader.BackgroundTransparency = 1
	ledgerHeader.Font = Enum.Font.GothamBold
	ledgerHeader.TextSize = 17
	ledgerHeader.TextXAlignment = Enum.TextXAlignment.Left
	ledgerHeader.TextColor3 = UI.WarmCreamInk
	ledgerHeader.ZIndex = 27
	ledgerHeader.Text = "收工結算單 · SHIFT LEDGER"
	ledgerHeader.Parent = ledgerSheet

	local winnerBanner = Instance.new("TextLabel")
	winnerBanner.Size = UDim2.new(1, -28, 0, 20)
	winnerBanner.Position = UDim2.fromOffset(14, 36)
	winnerBanner.BackgroundTransparency = 1
	winnerBanner.Font = Enum.Font.GothamBold
	winnerBanner.TextSize = 12
	winnerBanner.TextXAlignment = Enum.TextXAlignment.Left
	winnerBanner.TextTruncate = Enum.TextTruncate.AtEnd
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
		tile.Size = UDim2.fromOffset(136, 54)
		tile.Position = UDim2.fromOffset(14 + (idx - 1) * 144, 62)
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
		kl.Position = UDim2.fromOffset(6, 5)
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
		kv.Position = UDim2.fromOffset(6, 22)
		kv.BackgroundTransparency = 1
		kv.Font = Enum.Font.RobotoMono
		kv.TextSize = 21
		kv.TextXAlignment = Enum.TextXAlignment.Left
		kv.TextColor3 = ks.col
		kv.ZIndex = 28
		kv.Text = "0"
		kv.Parent = tile
		table.insert(kpiValues, kv)
	end

	local receiptScroll = Instance.new("ScrollingFrame")
	receiptScroll.Size = UDim2.new(1, -28, 0, 196)
	receiptScroll.Position = UDim2.fromOffset(14, 124)
	receiptScroll.BackgroundColor3 = Color3.fromHex("#130b09")
	receiptScroll.BorderSizePixel = 0
	receiptScroll.ScrollBarThickness = 4
	receiptScroll.ScrollBarImageColor3 = UI.BrassKicker
	receiptScroll.ZIndex = 27
	receiptScroll.Parent = ledgerSheet

	-- Phase 5 Meta-Coin & SocialService Friend-Bonus Settlement Strip
	local metaCoinStrip = Instance.new("Frame")
	metaCoinStrip.Name = "MetaCoinSettlementStrip"
	metaCoinStrip.Size = UDim2.new(1, -28, 0, 36)
	metaCoinStrip.Position = UDim2.fromOffset(14, 328)
	metaCoinStrip.BackgroundColor3 = UI.IronPrompt
	metaCoinStrip.BorderSizePixel = 0
	metaCoinStrip.ZIndex = 27
	metaCoinStrip.Parent = ledgerSheet

	local metaStroke = Instance.new("UIStroke")
	metaStroke.Color = UI.AmberTube
	metaStroke.Thickness = 1.4
	metaStroke.Parent = metaCoinStrip

	local metaCoinLbl = Instance.new("TextLabel")
	metaCoinLbl.Size = UDim2.new(1, -16, 1, 0)
	metaCoinLbl.Position = UDim2.fromOffset(8, 0)
	metaCoinLbl.BackgroundTransparency = 1
	metaCoinLbl.Font = Enum.Font.GothamBold
	metaCoinLbl.TextSize = 12
	metaCoinLbl.TextXAlignment = Enum.TextXAlignment.Left
	metaCoinLbl.TextColor3 = UI.AmberTube
	metaCoinLbl.ZIndex = 28
	metaCoinLbl.Text = "🪙 今更士多幣 +0 · 城寨士多 [B] 直購外觀"
	metaCoinLbl.Parent = metaCoinStrip

	local nextShiftBox = HKNeonTheme.createSignbox(
		"NextShiftButtonBox",
		UDim2.new(1, -28, 0, 42),
		UDim2.new(0, 14, 1, -12),
		Vector2.new(0, 1),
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

	-- =========================================================================
	-- D. 3D ROOFTOP PODIUM CAMERA ORBIT & RESPONSIVE SCALING
	-- =========================================================================
	local podiumCamActive = false

	local function updateResponsiveCeremonyScale()
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local vp = cam.ViewportSize
		local sx = (vp.X - 24) / 876
		local sy = (vp.Y - 64) / 430
		ceremonyScale.Scale = math.clamp(math.min(sx, sy), 0.56, 1.0)
	end

	local function setPodiumCameraEnabled(enabled: boolean)
		if podiumCamActive == enabled then
			return
		end
		podiumCamActive = enabled
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		if enabled then
			cam.CameraType = Enum.CameraType.Scriptable
		else
			cam.CameraType = Enum.CameraType.Custom
		end
	end

	RunService.RenderStepped:Connect(function()
		if not podiumCamActive then
			return
		end
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		updateResponsiveCeremonyScale()
		local t = os.clock()
		local camPos = Vector3.new(
			355.0 + math.sin(t * 0.42) * 9.5,
			135.8 + math.sin(t * 0.85) * 0.6,
			320.5
		)
		cam.CFrame = CFrame.lookAt(camPos, PODIUM_LOOK_AT)
	end)

	-- Wire Remotes
	syncMatchState.OnClientEvent:Connect(function(st: Types.MatchStateDTO)
		local wasVoting = voteOverlay.Visible
		local inPostShift = (st.phase == "POST_SHIFT")

		voteOverlay.Visible = (st.phase == "VOTING")
		ledgerOverlay.Visible = inPostShift
		specBox.Visible = (st.phase == "ACTIVE_SHIFT" and localPlayer:GetAttribute("IsSpectator") == true)
		setPodiumCameraEnabled(inPostShift)

		if not inPostShift and podiumViewOnly then
			podiumViewOnly = false
			ceremonyContainer.Visible = true
			ledgerOverlay.BackgroundTransparency = 0.56
			togglePodiumCamBtn.Text = "🎥 全景睇天台頒獎台 · PODIUM VIEW"
		end

		if st.phase == "VOTING" then
			if not wasVoting then
				HKNeonTheme.playStarterFlicker(titleSign)
			end
			ballotTimerLbl.Text = `揀選今更玩法 · SELECT SHIFT MODE ({st.phaseRemainingSecs}s)`
			cardBadges.TurfScrambleFFA.Text = `{st.voteCounts.TurfScrambleFFA} 票`
			cardBadges.SyndicateRelay4v4.Text = `{st.voteCounts.SyndicateRelay4v4} 票`
			cardBadges.CoOpKaiTakRush.Text = `{st.voteCounts.CoOpKaiTakRush} 票`
			soloAiNotice.Visible = (#Players:GetPlayers() <= 1)
		elseif inPostShift then
			updateResponsiveCeremonyScale()
			nextShiftLbl.Text = `繼續開工 · NEXT SHIFT IN {st.phaseRemainingSecs}s`
		elseif specBox.Visible then
			specLbl.Text = `天台觀戰中 · NEXT SHIFT VOTE IN {st.phaseRemainingSecs}s`
		end
	end)

	syncShiftSummary.OnClientEvent:Connect(function(sum: Types.ShiftSummaryDTO)
		updateResponsiveCeremonyScale()
		HKNeonTheme.playStarterFlicker(ledgerSheet)
		HKNeonTheme.playStarterFlicker(awardsPanel)

		winnerBanner.Text = `{sum.winnerHeadlineZh} · {sum.winnerHeadlineEn}`
		kpiValues[1].Text = tostring(sum.myDeliveries)
		kpiValues[2].Text = string.format("×%.2f", sum.myPeakStreak)
		kpiValues[3].Text = `${sum.myTotalCash}`

		-- Populate Top 3 Rooftop Podium Cards
		for idx = 1, 3 do
			local card = podiumCards[idx]
			local entry = if sum.podiumTop3 then sum.podiumTop3[idx] else nil
			if entry then
				local aiSuffix = if entry.isAI then " [AI]" else ""
				card.nameLbl.Text = `{entry.displayName}{aiSuffix}`
				card.statLbl.Text = `${entry.cash} · {entry.deliveries}單`
			else
				card.nameLbl.Text = "—"
				card.statLbl.Text = "$0 · 0單"
			end
		end

		-- Populate 5 Glowing Superlative Neon Plaques
		for idx = 1, 5 do
			local row = plaqueRows[idx]
			local sup = if sum.superlatives then sum.superlatives[idx] else nil
			if sup then
				local col = tubeAccentColor(UI, sup.tubeStyle)
				row.frame.Visible = true
				row.stroke.Color = if sup.didWin then UI.JadeTube else col
				row.stroke.Thickness = if sup.didWin then 2.4 else 1.3
				row.titleLbl.TextColor3 = col
				row.titleLbl.Text = `{sup.icon} {sup.titleZh} · {sup.titleEn}`
				row.winnerLbl.Text = `{sup.winnerName}  ({sup.statLabel})`
				row.bonusLbl.TextColor3 = if sup.didWin then UI.JadeTube else UI.AmberTube
				row.bonusLbl.Text = if sup.didWin
					then `★ 你 +🪙{sup.metaCoinBonus}`
					else `+🪙{sup.metaCoinBonus}`
			else
				row.frame.Visible = false
			end
		end

		-- Populate Meta-Coin & Friend-Bonus Settlement Strip
		local earnedCoins = sum.metaCoinsEarned or 0
		local friendPct = sum.friendBonusPct or 0
		local newBal = sum.newMetaCoinBalance or 0
		local friendNote = if friendPct > 0 then ` (好友加成 +{friendPct}%)` else ""
		metaCoinLbl.Text = `🪙 士多幣 +{earnedCoins}{friendNote}  ·  總結餘 ${newBal} [按 B 逛城寨士多]`

		-- Populate Itemized Shift Receipts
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
