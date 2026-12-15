--!strict
-- Task P2.1 — Server MatchManager:
--   - 15s 3-Mode HK Neon Ballot (Turf Scramble FFA, 4v4 Syndicate Relay, Co-Op Kai Tak Rush)
--   - "Keep Friends Together" 4v4 Party Team Assigner (`Player:IsFriendsWith`)
--   - 60s Rotating Hot-Street Rush Waves
--   - Fair Late-Join Handling (>= 90s Starter Pack +$40 vs. < 90s Rooftop Spectator)
--   - 35s "On Tea Break" AFK Detector & Dynamic Co-Op Quota Scaling
--   - 15s Post-Shift Summary & Red->Amber->Jade Tri-Tube Shift Ledger

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Teams = game:GetService("Teams")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types"))
local DeliveryConfig = require(Shared:WaitForChild("Config"):WaitForChild("DeliveryConfig"))

local CollisionGroupService = require(script.Parent:WaitForChild("CollisionGroupService"))
local OrderManager = require(script.Parent:WaitForChild("OrderManager"))
local AICourierController = require(script.Parent:WaitForChild("AICourierController"))
local RelayAndTandemService = require(script.Parent:WaitForChild("RelayAndTandemService"))
local GadgetAndPrankService = require(script.Parent:WaitForChild("GadgetAndPrankService"))
local WorldClockService = require(script.Parent:WaitForChild("WorldClockService"))
local MetaProgressionService = require(script.Parent:WaitForChild("MetaProgressionService"))
local Telemetry = require(script.Parent:WaitForChild("TelemetryAndLocalizationService"))

local MatchManager = {}

local VOTING_SECS = 15
local SHIFT_SECS = DeliveryConfig.shiftSecs -- 270s (4m 30s)
local POST_SHIFT_SECS = 20 -- 20s Rooftop Podium + 5 Superlative Plaques + Tri-Tube Shift Ledger
local LATE_JOIN_CUTOFF_SECS = 90
local AFK_TEA_BREAK_SECS = 35
local COOP_QUOTA_PER_ACTIVE_RUNNER = 420

local RUSH_ROTATION = {
	{ zone = "kwong", sector = "Sector_03", banner = "光明街 · KWONG MING RUSH" },
	{ zone = "tsun", sector = "Sector_10", banner = "龍津道 · LUNG TSUN RUSH" },
	{ zone = "well", sector = "Sector_06", banner = "大井街 · GREAT WELL RUSH" },
	{ zone = "west", sector = "Sector_05", banner = "西城路 · WEST CITY RUSH" },
	{ zone = "chun", sector = "Sector_11", banner = "龍津路 · LUNG CHUN RUSH" },
}

local phase: Types.MatchPhase = "VOTING"
local selectedMode: Types.MatchMode = "TurfScrambleFFA"
local phaseRemaining = VOTING_SECS
local rushIdx = 1

local playerVotes: { [number]: Types.MatchMode } = {}
local keepFriendsPref: { [number]: boolean } = {}
local lastMovedPos: { [number]: Vector3 } = {}
local lastMovedClock: { [number]: number } = {}
local onTeaBreak: { [number]: boolean } = {}

local coopEarnedCash = 0
local teamScores = {
	DragonRed = 0,
	JadeGreen = 0,
}

local dragonTeam: Team
local jadeTeam: Team

local syncMatchStateRemote: RemoteEvent
local syncStandingsRemote: RemoteEvent
local syncShiftSummaryRemote: RemoteEvent
local castModeVoteRemote: RemoteEvent
local toggleKeepFriendsRemote: RemoteEvent

local function ensureTeams()
	dragonTeam = (Teams:FindFirstChild("DragonRed") :: Team?) or Instance.new("Team")
	dragonTeam.Name = "DragonRed"
	dragonTeam.TeamColor = BrickColor.new("Bright red")
	dragonTeam.AutoAssignable = false
	dragonTeam.Parent = Teams

	jadeTeam = (Teams:FindFirstChild("JadeGreen") :: Team?) or Instance.new("Team")
	jadeTeam.Name = "JadeGreen"
	jadeTeam.TeamColor = BrickColor.new("Bright green")
	jadeTeam.AutoAssignable = false
	jadeTeam.Parent = Teams
end

local function countVotes(): { TurfScrambleFFA: number, SyndicateRelay4v4: number, CoOpKaiTakRush: number }
	local counts = {
		TurfScrambleFFA = 0,
		SyndicateRelay4v4 = 0,
		CoOpKaiTakRush = 0,
	}
	for _, p in Players:GetPlayers() do
		local v = playerVotes[p.UserId]
		if v == "TurfScrambleFFA" then
			counts.TurfScrambleFFA += 1
		elseif v == "SyndicateRelay4v4" then
			counts.SyndicateRelay4v4 += 1
		elseif v == "CoOpKaiTakRush" then
			counts.CoOpKaiTakRush += 1
		end
	end
	return counts
end

local function tallyWinningMode(): Types.MatchMode
	local c = countVotes()
	if c.SyndicateRelay4v4 > c.TurfScrambleFFA and c.SyndicateRelay4v4 >= c.CoOpKaiTakRush then
		return "SyndicateRelay4v4"
	elseif c.CoOpKaiTakRush > c.TurfScrambleFFA and c.CoOpKaiTakRush > c.SyndicateRelay4v4 then
		return "CoOpKaiTakRush"
	end
	return "TurfScrambleFFA"
end

local function getActiveNonAFKRunnerCount(): number
	local activeHumans = 0
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("IsSpectator") ~= true and not onTeaBreak[p.UserId] then
			activeHumans += 1
		end
	end
	return math.max(1, activeHumans + AICourierController.getActiveCount())
end

local function getDynamicCoOpQuota(): number
	local activeHumans = 0
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("IsSpectator") ~= true and not onTeaBreak[p.UserId] then
			activeHumans += 1
		end
	end
	local effective = math.max(1, activeHumans + math.floor(AICourierController.getActiveCount() * 0.5))
	return effective * COOP_QUOTA_PER_ACTIVE_RUNNER
end

-- Assigns 4v4 Teams while honoring "Keep Friends Together" (`Player:IsFriendsWith`)
local function assignTeamsForMode(mode: Types.MatchMode)
	local roster = Players:GetPlayers()
	if mode ~= "SyndicateRelay4v4" then
		for _, p in roster do
			p.Team = nil
			p.Neutral = true
		end
		CollisionGroupService.updateTeamFriendlyFire(mode)
		return
	end

	local assigned: { [number]: Team } = {}
	local redCount, greenCount = 0, 0

	for _, p in roster do
		if not assigned[p.UserId] then
			local targetTeam = if redCount <= greenCount then dragonTeam else jadeTeam
			assigned[p.UserId] = targetTeam
			if targetTeam == dragonTeam then
				redCount += 1
			else
				greenCount += 1
			end

			-- Group in-server friends onto the same 4v4 crew if "Keep Friends Together" is ON (default true)
			if keepFriendsPref[p.UserId] ~= false then
				for _, other in roster do
					if other ~= p and not assigned[other.UserId] and keepFriendsPref[other.UserId] ~= false then
						local ok, isFriend = pcall(function()
							return p:IsFriendsWith(other.UserId)
						end)
						if ok and isFriend then
							local cap = math.ceil(#roster / 2)
							local curTeamSize = if targetTeam == dragonTeam then redCount else greenCount
							if curTeamSize < cap then
								assigned[other.UserId] = targetTeam
								if targetTeam == dragonTeam then
									redCount += 1
								else
									greenCount += 1
								end
							end
						end
					end
				end
			end
		end
	end

	for _, p in roster do
		p.Neutral = false
		p.Team = assigned[p.UserId] or dragonTeam
	end
	CollisionGroupService.updateTeamFriendlyFire(mode)
end

local function buildMatchStateSnapshot(): Types.MatchStateDTO
	local rush = RUSH_ROTATION[rushIdx]
	return {
		phase = phase,
		selectedMode = selectedMode,
		phaseRemainingSecs = phaseRemaining,
		voteCounts = countVotes(),
		rushZoneId = rush.zone,
		rushSectorId = rush.sector,
		rushBannerText = rush.banner,
		coopEarnedCash = coopEarnedCash,
		coopTargetQuota = getDynamicCoOpQuota(),
		aiRivalCount = AICourierController.getActiveCount(),
		teamScores = {
			DragonRed = teamScores.DragonRed,
			JadeGreen = teamScores.JadeGreen,
		},
	}
end

local function broadcastMatchState()
	local snap = buildMatchStateSnapshot()
	ReplicatedStorage:SetAttribute("MatchMode", snap.selectedMode)
	ReplicatedStorage:SetAttribute("MatchPhase", snap.phase)
	ReplicatedStorage:SetAttribute("RushStreetLabel", snap.rushBannerText)
	ReplicatedStorage:SetAttribute("ShiftRemainingSecs", snap.phaseRemainingSecs)
	syncMatchStateRemote:FireAllClients(snap)
end

local function collectUnifiedStandings(): { Types.RivalLeaderboardEntryDTO }
	local list: { Types.RivalLeaderboardEntryDTO } = {}
	for _, p in Players:GetPlayers() do
		local char = p.Character
		local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
		table.insert(list, {
			id = `P_{p.UserId}`,
			displayName = p.DisplayName,
			isAI = false,
			teamName = if p.Team then p.Team.Name else nil,
			cash = tonumber(p:GetAttribute("PurseCash")) or 0,
			deliveries = tonumber(p:GetAttribute("DeliveriesDone")) or 0,
			streakMult = tonumber(p:GetAttribute("StreakMultiplier")) or 1.0,
			onTeaBreak = onTeaBreak[p.UserId] == true,
			hasLeaderHeat = OrderManager.hasLeaderHeat(p),
			worldPos = if root then root.Position else nil,
		})
	end
	for _, aiEntry in AICourierController.getStandings() do
		table.insert(list, aiEntry)
	end
	table.sort(list, function(a, b)
		return a.cash > b.cash
	end)
	return list
end

local function broadcastStandings()
	syncStandingsRemote:FireAllClients(collectUnifiedStandings())
end

local function updateAFKStates()
	local now = os.clock()
	for _, p in Players:GetPlayers() do
		if phase ~= "ACTIVE_SHIFT" or p:GetAttribute("IsSpectator") == true then
			onTeaBreak[p.UserId] = false
			p:SetAttribute("OnTeaBreak", false)
			lastMovedClock[p.UserId] = now
		else
			local char = p.Character
			local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
			if root then
				local prev = lastMovedPos[p.UserId]
				if not prev or (root.Position - prev).Magnitude >= 2.2 then
					lastMovedPos[p.UserId] = root.Position
					lastMovedClock[p.UserId] = now
					if onTeaBreak[p.UserId] then
						onTeaBreak[p.UserId] = false
						p:SetAttribute("OnTeaBreak", false)
					end
				elseif (now - (lastMovedClock[p.UserId] or now)) >= AFK_TEA_BREAK_SECS then
					if not onTeaBreak[p.UserId] then
						onTeaBreak[p.UserId] = true
						p:SetAttribute("OnTeaBreak", true)
					end
				end
			end
		end
	end
end

local function beginVotingPhase()
	phase = "VOTING"
	phaseRemaining = VOTING_SECS
	table.clear(playerVotes)

	for _, p in Players:GetPlayers() do
		p:SetAttribute("IsSpectator", false)
		onTeaBreak[p.UserId] = false
		p:SetAttribute("OnTeaBreak", false)
	end

	OrderManager.setMatchActive(false)
	RelayAndTandemService.resetForShift()
	GadgetAndPrankService.resetForShift()
	AICourierController.resetForShift(false, selectedMode)
	broadcastMatchState()
	broadcastStandings()
end

local function beginActiveShift()
	selectedMode = tallyWinningMode()
	phase = "ACTIVE_SHIFT"
	phaseRemaining = SHIFT_SECS
	rushIdx = 1
	coopEarnedCash = 0
	teamScores.DragonRed = 0
	teamScores.JadeGreen = 0

	-- Launch synchronized 24h Kowloon diurnal & 3-act monsoon weather arc for this shift
	WorldClockService.onShiftStarted(SHIFT_SECS)

	local now = os.clock()
	local roster = Players:GetPlayers()
	for _, p in roster do
		p:SetAttribute("IsSpectator", false)
		onTeaBreak[p.UserId] = false
		p:SetAttribute("OnTeaBreak", false)
		lastMovedClock[p.UserId] = now
		MetaProgressionService.resetShiftCounters(p)
	end

	if #roster == 1 then
		Telemetry.logFunnelEvent(roster[1], "AICourier_SoloRetention", 1, selectedMode)
	end

	assignTeamsForMode(selectedMode)
	local rush = RUSH_ROTATION[rushIdx]
	AICourierController.resetForShift(true, selectedMode)
	OrderManager.resetForNewShift(true, selectedMode, rush.zone, rush.sector)

	broadcastMatchState()
	RelayAndTandemService.resetForShift()
	GadgetAndPrankService.resetForShift()
	broadcastStandings()
end

local function computeFiveSuperlatives(
	standings: { Types.RivalLeaderboardEntryDTO }
): ({ Types.SuperlativeAwardDTO }, { [number]: number })
	local awards: { Types.SuperlativeAwardDTO } = {}
	local winsByUserId: { [number]: number } = {}

	local function creditIfHuman(idKey: string?)
		if not idKey then
			return
		end
		local uid = tonumber(string.match(idKey, "^P_(%d+)$"))
		if uid then
			winsByUserId[uid] = (winsByUserId[uid] or 0) + 1
		end
	end

	local fallbackName = if #standings > 0 then standings[1].displayName else "細郭 Little Kwok"
	local fallbackId = if #standings > 0 then standings[1].id else nil

	-- 1. 🏆 Walled City Tycoon (Top Cash Earner)
	local tycoonCash = if #standings > 0 then standings[1].cash else 0
	table.insert(awards, {
		id = "TYCOON",
		icon = "🏆",
		titleZh = "城寨送貨王",
		titleEn = "Walled City Tycoon",
		winnerName = fallbackName,
		statText = `${tycoonCash} HK$`,
		metaCoinBonus = 50,
	})
	creditIfHuman(fallbackId)

	local function pickTopHumanAttr(attrName: string, unitZh: string): (string, string?, string)
		local bestPlayer: Player? = nil
		local bestVal = 0
		for _, p in Players:GetPlayers() do
			local v = tonumber(p:GetAttribute(attrName)) or 0
			if v > bestVal then
				bestVal = v
				bestPlayer = p
			end
		end
		if bestPlayer and bestVal > 0 then
			return bestPlayer.DisplayName, `P_{bestPlayer.UserId}`, `{bestVal} {unitZh}`
		end
		local altIdx = math.min(#standings, 2)
		local altName = if altIdx >= 1 then standings[altIdx].displayName else fallbackName
		return altName, nil, `1 {unitZh}`
	end

	-- 2. 😈 Kwong Ming Menace
	local mName, mId, mStat = pickTopHumanAttr("ShiftPranksTriggered", "次整蠱")
	table.insert(awards, {
		id = "MENACE",
		icon = "😈",
		titleZh = "光明街整蠱王",
		titleEn = "Kwong Ming Menace",
		winnerName = mName,
		statText = mStat,
		metaCoinBonus = 50,
	})
	creditIfHuman(mId)

	-- 3. 🤝 Golden Relay Duo
	local rName, rId, rStat = pickTopHumanAttr("ShiftRelaysAndSaves", "次接力")
	table.insert(awards, {
		id = "RELAY_DUO",
		icon = "🤝",
		titleZh = "黃金義氣拍檔",
		titleEn = "Golden Relay Duo",
		winnerName = rName,
		statText = rStat,
		metaCoinBonus = 50,
	})
	creditIfHuman(rId)

	-- 4. 🧈 Butterfingers
	local bName, bId, bStat = pickTopHumanAttr("ShiftSkidsSurvived", "次跣腳")
	table.insert(awards, {
		id = "BUTTERFINGERS",
		icon = "🧈",
		titleZh = "滑手蝦碌王",
		titleEn = "Butterfingers",
		winnerName = bName,
		statText = bStat,
		metaCoinBonus = 50,
	})
	creditIfHuman(bId)

	-- 5. 🦅 Rooftop Parkour King
	local pName, pId, pStat = pickTopHumanAttr("ShiftRoofActions", "次飛躍")
	table.insert(awards, {
		id = "PARKOUR_KING",
		icon = "🦅",
		titleZh = "天台飛躍王",
		titleEn = "Rooftop Parkour King",
		winnerName = pName,
		statText = pStat,
		metaCoinBonus = 50,
	})
	creditIfHuman(pId)

	return awards, winsByUserId
end

local function beginPostShiftSummary()
	phase = "POST_SHIFT"
	phaseRemaining = POST_SHIFT_SECS

	local standings = collectUnifiedStandings()
	local quota = getDynamicCoOpQuota()
	local coopCleared = coopEarnedCash >= quota

	OrderManager.setMatchActive(false)
	RelayAndTandemService.resetForShift()
	GadgetAndPrankService.resetForShift()
	WorldClockService.onShiftEnded()

	local winZh = "收工結算！"
	local winEn = "SHIFT COMPLETE!"
	if selectedMode == "CoOpKaiTakRush" then
		if coopCleared then
			winZh = `啟德趕貨達標！(${coopEarnedCash}/${quota})`
			winEn = "KAI TAK QUOTA CLEARED!"
		else
			winZh = `啟德趕貨未達標 (${coopEarnedCash}/${quota})`
			winEn = "QUOTA MISSED — TRY AGAIN!"
		end
	elseif selectedMode == "SyndicateRelay4v4" then
		if teamScores.DragonRed >= teamScores.JadeGreen then
			winZh = `紅龍堂勝出！(${teamScores.DragonRed})`
			winEn = "DRAGON RED CREW WINS!"
		else
			winZh = `翡翠幫勝出！(${teamScores.JadeGreen})`
			winEn = "JADE GREEN CREW WINS!"
		end
	elseif #standings > 0 then
		winZh = `城寨送貨王：{standings[1].displayName} (${standings[1].cash})`
		winEn = `TOP COURIER: {standings[1].displayName}`
	end

	local superlatives, supWinsByUid = computeFiveSuperlatives(standings)
	local topId = if #standings > 0 then standings[1].id else ""
	local dragonWon = teamScores.DragonRed >= teamScores.JadeGreen

	for _, p in Players:GetPlayers() do
		local delivs, peakStreak, totalCash, receipts = OrderManager.getPlayerShiftStats(p)
		local isWinner = false
		if selectedMode == "CoOpKaiTakRush" then
			isWinner = coopCleared
		elseif selectedMode == "SyndicateRelay4v4" then
			isWinner = (dragonWon and p.Team == dragonTeam) or ((not dragonWon) and p.Team == jadeTeam)
		else
			isWinner = (`P_{p.UserId}` == topId and totalCash > 0)
		end

		local coinsEarned, friendPct, vipApplied = MetaProgressionService.recordShiftCompletion(
			p,
			totalCash,
			delivs,
			isWinner,
			selectedMode == "CoOpKaiTakRush" and coopCleared,
			supWinsByUid[p.UserId] or 0
		)

		local summary: Types.ShiftSummaryDTO = {
			mode = selectedMode,
			winnerHeadlineZh = winZh,
			winnerHeadlineEn = winEn,
			coopCleared = coopCleared,
			coopEarned = coopEarnedCash,
			coopQuota = quota,
			myDeliveries = delivs,
			myPeakStreak = peakStreak,
			myTotalCash = totalCash,
			standings = standings,
			myReceipts = receipts,
			superlatives = superlatives,
			metaCoinsEarned = coinsEarned,
			friendBonusPct = friendPct,
			vipMultiplierApplied = vipApplied,
		}
		syncShiftSummaryRemote:FireClient(p, summary)
	end

	AICourierController.resetForShift(false, selectedMode)
	broadcastMatchState()
end

function MatchManager.init(remotesFolder: Folder)
	ensureTeams()

	local function makeRemote(name: string): RemoteEvent
		local r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = remotesFolder
		return r
	end

	syncMatchStateRemote = makeRemote("SyncMatchState")
	syncStandingsRemote = makeRemote("SyncStandings")
	syncShiftSummaryRemote = makeRemote("SyncShiftSummary")
	castModeVoteRemote = makeRemote("CastModeVote")
	toggleKeepFriendsRemote = makeRemote("ToggleKeepFriends")

	-- Wire OrderManager & AICourierController cash/scarcity hooks
	local function recordCashContribution(player: Player?, botId: string?, amount: number)
		coopEarnedCash += amount
		if selectedMode == "SyndicateRelay4v4" then
			if player and player.Team == dragonTeam then
				teamScores.DragonRed += amount
			else
				teamScores.JadeGreen += amount
			end
		end
	end

	OrderManager.setHooks(getActiveNonAFKRunnerCount, recordCashContribution)
	AICourierController.init(function(botId: string, amount: number)
		recordCashContribution(nil, botId, amount)
	end)
	WorldClockService.setAICalloutHook(function(player: Player, calloutId: Types.CalloutId, worldPos: Vector3)
		AICourierController.handlePlayerCallout(player, calloutId, worldPos, WorldClockService.emitBotCallout)
	end)

	castModeVoteRemote.OnServerEvent:Connect(function(player: Player, modeRaw: unknown)
		if phase ~= "VOTING" then
			return
		end
		if modeRaw == "TurfScrambleFFA" or modeRaw == "SyndicateRelay4v4" or modeRaw == "CoOpKaiTakRush" then
			playerVotes[player.UserId] = modeRaw :: Types.MatchMode
			Telemetry.logFunnelEvent(player, "ModeVote_Selected", 1, tostring(modeRaw))
			broadcastMatchState()
		end
	end)

	toggleKeepFriendsRemote.OnServerEvent:Connect(function(player: Player, enabledRaw: unknown)
		if typeof(enabledRaw) == "boolean" then
			keepFriendsPref[player.UserId] = enabledRaw
			player:SetAttribute("KeepFriendsTogether", enabledRaw)
		end
	end)

	local function onPlayerJoined(player: Player)
		keepFriendsPref[player.UserId] = true
		player:SetAttribute("KeepFriendsTogether", true)
		lastMovedClock[player.UserId] = os.clock()

		task.defer(function()
			if phase == "ACTIVE_SHIFT" then
				if phaseRemaining >= LATE_JOIN_CUTOFF_SECS then
					-- Fair Late-Join Starter Pack (+$40 + 6s sprint boost)
					player:SetAttribute("IsSpectator", false)
					if selectedMode == "SyndicateRelay4v4" then
						player.Neutral = false
						player.Team = if #dragonTeam:GetPlayers() <= #jadeTeam:GetPlayers()
							then dragonTeam
							else jadeTeam
						CollisionGroupService.updateTeamFriendlyFire(selectedMode)
					end
					OrderManager.grantLateJoinStarterPack(player)
					GadgetAndPrankService.grantRandomFreeGadget(player)
					GadgetAndPrankService.broadcastVendingMenus()
				else
					-- < 90s remaining: Rooftop Spectator Cam until next voting ballot
					player:SetAttribute("IsSpectator", true)
				end
			else
				player:SetAttribute("IsSpectator", false)
			end
			syncMatchStateRemote:FireClient(player, buildMatchStateSnapshot())
			syncStandingsRemote:FireClient(player, collectUnifiedStandings())
		end)
	end

	Players.PlayerAdded:Connect(onPlayerJoined)
	for _, p in Players:GetPlayers() do
		task.spawn(onPlayerJoined, p)
	end

	Players.PlayerRemoving:Connect(function(player: Player)
		playerVotes[player.UserId] = nil
		keepFriendsPref[player.UserId] = nil
		lastMovedPos[player.UserId] = nil
		lastMovedClock[player.UserId] = nil
		onTeaBreak[player.UserId] = nil
	end)

	-- Start first match cycle immediately in VOTING (15s) -> ACTIVE_SHIFT (270s) -> POST_SHIFT (15s)
	beginVotingPhase()

	task.spawn(function()
		local elapsedInShift = 0
		while true do
			task.wait(1.0)
			phaseRemaining -= 1
			updateAFKStates()

			if phase == "ACTIVE_SHIFT" then
				elapsedInShift += 1
				if elapsedInShift > 0 and elapsedInShift % 60 == 0 and phaseRemaining > 10 then
					rushIdx = (rushIdx % #RUSH_ROTATION) + 1
					local rush = RUSH_ROTATION[rushIdx]
					OrderManager.setRushDistrict(rush.zone, rush.sector)
				end
			else
				elapsedInShift = 0
			end

			if phaseRemaining <= 0 then
				if phase == "VOTING" then
					beginActiveShift()
				elseif phase == "ACTIVE_SHIFT" then
					beginPostShiftSummary()
				else
					beginVotingPhase()
				end
			else
				broadcastMatchState()
				broadcastStandings()
			end
		end
	end)
end

return table.freeze(MatchManager)
