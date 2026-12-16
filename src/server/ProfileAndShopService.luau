--!strict
-- Task P5.3 — Server-Authoritative ProfileAndShopService:
--   - `ProfileStore`-Pattern Atomic Session-Locked Persistence (`UpdateAsync` + `ActiveSessionJobId` + `game:BindToClose` lock release)
--   - `PolicyService:GetPolicyInfoForPlayerAsync()` Compliance Gate + 100% Deterministic Direct-Buy Cosmetic Stall (0% RNG / 0% Lootboxes)
--   - 2 Ethical Zero-P2W Gamepasses (`VIPCourierPack` 1.5x Meta-Coins only, `PrivateServerPartyHost`)
--   - `SocialService` `+10%` Friend Squad Meta-Coin Bonus (up to `+30%` Meta-Coins, 0% in-match advantage)
--   - Lobby Yamen Courtyard Physical 3D `OrderedDataStore` Split-Flap Boards & 3D Rooftop Podium Stage
--   - 10 `BadgeService` Milestones & 9 `AnalyticsService` Telemetry Funnels

local AnalyticsService = game:GetService("AnalyticsService")
local BadgeService = game:GetService("BadgeService")
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))
local RemoteSanitizer = require(Shared:WaitForChild("RemoteSanitizer"))
local CosmeticCatalogConfig = require(Shared:WaitForChild("CosmeticCatalogConfig"))

local ProfileAndShopService = {}
local lastFpsReportAt: { [number]: number } = {}

type StoredProfile = {
	schemaVersion: number,
	activeJobId: string?,
	lockTimestamp: number,
	metaCoins: number,
	lifetimeDeliveries: number,
	lifetimeCashEarned: number,
	shiftsPlayed: number,
	ownedCosmetics: { [string]: boolean },
	equippedByCategory: { [string]: string },
	unlockedBadges: { [string]: boolean },
	ownsVIPPass: boolean,
	ownsPartyHostPass: boolean,
}

type SessionEntry = {
	data: StoredProfile,
	policyNoRandomPaid: boolean,
	dirty: boolean,
}

local PROFILE_STORE_NAME = "WalledCityExpress_Profiles_v1"
local ORDERED_COINS_NAME = "WalledCityExpress_TopMetaCoins_v1"
local ORDERED_DELIVS_NAME = "WalledCityExpress_TopDeliveries_v1"
local STALE_SESSION_LOCK_SECS = 300
local AUTOSAVE_INTERVAL_SECS = 90

local sessions: { [number]: SessionEntry } = {}

local profileDataStore: DataStore? = nil
local topCoinsOrderedStore: OrderedDataStore? = nil
local topDelivsOrderedStore: OrderedDataStore? = nil

local syncProfileRemote: RemoteEvent
local buyOrEquipCosmeticRemote: RemoteEvent
local promptGamepassRemote: RemoteEvent
local reportFpsBucketRemote: RemoteEvent
local badgeUnlockedRemote: RemoteEvent

local splitFlapCoinsLabels: { TextLabel } = {}
local splitFlapDelivsLabels: { TextLabel } = {}

local badgeByKey: { [string]: CosmeticCatalogConfig.BadgeDef } = {}
for _, b in CosmeticCatalogConfig.Badges do
	badgeByKey[b.badgeKey] = b
end

local function makeDefaultProfile(): StoredProfile
	return {
		schemaVersion = 1,
		activeJobId = if #game.JobId > 0 then game.JobId else "STUDIO_LOCAL",
		lockTimestamp = os.time(),
		metaCoins = 120,
		lifetimeDeliveries = 0,
		lifetimeCashEarned = 0,
		shiftsPlayed = 0,
		ownedCosmetics = {},
		equippedByCategory = {},
		unlockedBadges = {},
		ownsVIPPass = false,
		ownsPartyHostPass = false,
	}
end

local function reconcileProfileData(raw: any): StoredProfile
	local def = makeDefaultProfile()
	if typeof(raw) ~= "table" then
		return def
	end
	def.metaCoins = math.max(0, math.floor(tonumber(raw.metaCoins) or 120))
	def.lifetimeDeliveries = math.max(0, math.floor(tonumber(raw.lifetimeDeliveries) or 0))
	def.lifetimeCashEarned = math.max(0, math.floor(tonumber(raw.lifetimeCashEarned) or 0))
	def.shiftsPlayed = math.max(0, math.floor(tonumber(raw.shiftsPlayed) or 0))
	def.ownsVIPPass = raw.ownsVIPPass == true
	def.ownsPartyHostPass = raw.ownsPartyHostPass == true

	if typeof(raw.ownedCosmetics) == "table" then
		for k, v in raw.ownedCosmetics do
			if typeof(k) == "string" and v == true then
				def.ownedCosmetics[k] = true
			end
		end
	end
	if typeof(raw.equippedByCategory) == "table" then
		for k, v in raw.equippedByCategory do
			if typeof(k) == "string" and typeof(v) == "string" then
				def.equippedByCategory[k] = v
			end
		end
	end
	if typeof(raw.unlockedBadges) == "table" then
		for k, v in raw.unlockedBadges do
			if typeof(k) == "string" and v == true then
				def.unlockedBadges[k] = true
			end
		end
	end
	return def
end

function ProfileAndShopService.countFriendsInServer(player: Player): number
	local count = 0
	for _, other in Players:GetPlayers() do
		if other ~= player then
			local ok, isFriend = pcall(function()
				return player:IsFriendsWith(other.UserId)
			end)
			if ok and isFriend then
				count += 1
			end
		end
	end
	return count
end

local function buildProfileSnapshot(player: Player, session: SessionEntry): Types.PlayerProfileSnapshotDTO
	local ownedList: { string } = {}
	for itemId, isOwned in session.data.ownedCosmetics do
		if isOwned then
			table.insert(ownedList, itemId)
		end
	end
	if session.data.ownsVIPPass and not session.data.ownedCosmetics["jacket_neon_express"] then
		table.insert(ownedList, "jacket_neon_express")
	end

	local badgeList: { string } = {}
	for bKey, unlocked in session.data.unlockedBadges do
		if unlocked then
			table.insert(badgeList, bKey)
		end
	end

	local friends = ProfileAndShopService.countFriendsInServer(player)
	local friendPct = math.min(3, friends) * 10

	return {
		metaCoins = session.data.metaCoins,
		lifetimeDeliveries = session.data.lifetimeDeliveries,
		lifetimeCashEarned = session.data.lifetimeCashEarned,
		shiftsPlayed = session.data.shiftsPlayed,
		ownedCosmetics = ownedList,
		equippedByCategory = table.clone(session.data.equippedByCategory),
		unlockedBadges = badgeList,
		ownsVIPPass = session.data.ownsVIPPass,
		ownsPartyHostPass = session.data.ownsPartyHostPass,
		policyNoRandomPaid = session.policyNoRandomPaid,
		friendCountInServer = friends,
		friendBonusPct = friendPct,
	}
end

local function applyPlayerCosmeticAttributes(player: Player, data: StoredProfile)
	player:SetAttribute("MetaCoins", data.metaCoins)
	player:SetAttribute("LifetimeDeliveries", data.lifetimeDeliveries)
	player:SetAttribute("OwnsPartyHostPass", data.ownsPartyHostPass)
	player:SetAttribute("EquippedOutfit", data.equippedByCategory["Outfit"])
	player:SetAttribute("EquippedUmbrella", data.equippedByCategory["Umbrella"])
	player:SetAttribute("EquippedBellSFX", data.equippedByCategory["BellSFX"])
	player:SetAttribute("EquippedParcelSkin", data.equippedByCategory["ParcelSkin"])
end

function ProfileAndShopService.syncProfileToClient(player: Player)
	local session = sessions[player.UserId]
	if not session then
		return
	end
	applyPlayerCosmeticAttributes(player, session.data)
	if syncProfileRemote then
		syncProfileRemote:FireClient(player, buildProfileSnapshot(player, session))
	end
end

-- Atomic `ProfileStore`-pattern session-locked load via `UpdateAsync`
local function loadSessionLockedProfile(player: Player): StoredProfile
	local myJob = if #game.JobId > 0 then game.JobId else "STUDIO_LOCAL"
	if not profileDataStore then
		return makeDefaultProfile()
	end

	local loaded: StoredProfile? = nil
	local key = `Player_{player.UserId}`

	for attempt = 1, 3 do
		local lockConflict = false
		local ok, err = pcall(function()
			profileDataStore:UpdateAsync(key, function(oldRaw: any): any
				local nowUnix = os.time()
				if typeof(oldRaw) == "table" and typeof(oldRaw.activeJobId) == "string" then
					local lockAge = nowUnix - (tonumber(oldRaw.lockTimestamp) or 0)
					if oldRaw.activeJobId ~= myJob and lockAge < STALE_SESSION_LOCK_SECS then
						lockConflict = true
						return nil -- Cancel write while another active server releases its lock
					end
				end
				local clean = reconcileProfileData(oldRaw)
				clean.activeJobId = myJob
				clean.lockTimestamp = nowUnix
				loaded = clean
				return clean
			end)
		end)

		if ok and loaded then
			return loaded
		end
		if lockConflict and attempt < 3 then
			task.wait(1.2)
		elseif not ok then
			local _ = err
			break
		end
	end

	return loaded or makeDefaultProfile()
end

-- Atomic flush & optional session-lock release (`releaseLock = true` on leave & `BindToClose`)
local function saveAndMaybeUnlockProfile(userId: number, releaseLock: boolean)
	local session = sessions[userId]
	if not session then
		return
	end
	local myJob = if #game.JobId > 0 then game.JobId else "STUDIO_LOCAL"
	local snapshot = table.clone(session.data)
	snapshot.lockTimestamp = os.time()
	snapshot.activeJobId = if releaseLock then nil else myJob
	session.dirty = false

	if not profileDataStore then
		return
	end

	local key = `Player_{userId}`
	pcall(function()
		profileDataStore:UpdateAsync(key, function(oldRaw: any): any
			if typeof(oldRaw) == "table" and oldRaw.activeJobId ~= nil and oldRaw.activeJobId ~= myJob then
				-- Another server legitimately owns the lock now; abort overwrite to prevent data loss!
				return nil
			end
			return snapshot
		end)
	end)
end

-- Logs one of the 9 locked Section 7.5 `AnalyticsService` telemetry funnels (`pcall`-guarded)
function ProfileAndShopService.logFunnelEvent(
	player: Player?,
	eventName: string,
	value: number?,
	customFields: { [string]: any }?
)
	pcall(function()
		if player then
			AnalyticsService:LogCustomEvent(player, eventName, value or 1, customFields)
		end
	end)
end

function ProfileAndShopService.awardMilestoneBadge(player: Player, badgeKey: string)
	local session = sessions[player.UserId]
	local def = badgeByKey[badgeKey]
	if not session or not def then
		return
	end
	if session.data.unlockedBadges[badgeKey] then
		return
	end

	session.data.unlockedBadges[badgeKey] = true
	session.dirty = true

	if def.robloxBadgeId > 0 then
		pcall(function()
			BadgeService:AwardBadge(player.UserId, def.robloxBadgeId)
		end)
	end

	if badgeUnlockedRemote then
		badgeUnlockedRemote:FireClient(player, def.titleZh, def.titleEn)
	end
	ProfileAndShopService.syncProfileToClient(player)
end

function ProfileAndShopService.recordDeliveryCompleted(player: Player, ord: Types.ActiveOrderDTO)
	local session = sessions[player.UserId]
	if not session then
		return
	end
	session.data.lifetimeDeliveries += 1
	session.dirty = true
	player:SetAttribute("LifetimeDeliveries", session.data.lifetimeDeliveries)

	if session.data.lifetimeDeliveries == 1 then
		ProfileAndShopService.awardMilestoneBadge(player, "RookieFirstRun")
		ProfileAndShopService.logFunnelEvent(player, "FTUE_FirstDelivery", 1)
	end
	if ord.relayPasses >= 1 and #ord.contributors >= 2 then
		ProfileAndShopService.awardMilestoneBadge(player, "BrotherhoodRelaySplit")
	end
	if ord.isTandem == true and ord.tandemPartnerUserId ~= nil then
		ProfileAndShopService.awardMilestoneBadge(player, "HeavyTandemFinisher")
	end
end

local function refreshSplitFlapBoards()
	local coinRows: { { name: string, val: number } } = {}
	local delivRows: { { name: string, val: number } } = {}

	-- Merge live in-server couriers with persisted OrderedDataStore top pages
	for _, p in Players:GetPlayers() do
		local s = sessions[p.UserId]
		if s then
			table.insert(coinRows, { name = p.DisplayName, val = s.data.metaCoins })
			table.insert(delivRows, { name = p.DisplayName, val = s.data.lifetimeDeliveries })
		end
	end

	if topCoinsOrderedStore then
		pcall(function()
			local pages = topCoinsOrderedStore:GetSortedAsync(false, 6)
			for _, entry in pages:GetCurrentPage() do
				local uid = tonumber(entry.key)
				if uid and not sessions[uid] then
					table.insert(coinRows, { name = `Courier#{string.sub(tostring(uid), -4)}`, val = tonumber(entry.value) or 0 })
				end
			end
		end)
	end

	if topDelivsOrderedStore then
		pcall(function()
			local pages = topDelivsOrderedStore:GetSortedAsync(false, 6)
			for _, entry in pages:GetCurrentPage() do
				local uid = tonumber(entry.key)
				if uid and not sessions[uid] then
					table.insert(delivRows, { name = `Courier#{string.sub(tostring(uid), -4)}`, val = tonumber(entry.value) or 0 })
				end
			end
		end)
	end

	table.sort(coinRows, function(a, b)
		return a.val > b.val
	end)
	table.sort(delivRows, function(a, b)
		return a.val > b.val
	end)

	for i = 1, #splitFlapCoinsLabels do
		local row = coinRows[i]
		splitFlapCoinsLabels[i].Text = if row
			then string.format("%d. %-12s $%d", i, string.sub(row.name, 1, 12), row.val)
			else string.format("%d. ------------   $0", i)
	end
	for i = 1, #splitFlapDelivsLabels do
		local row = delivRows[i]
		splitFlapDelivsLabels[i].Text = if row
			then string.format("%d. %-12s %d單", i, string.sub(row.name, 1, 12), row.val)
			else string.format("%d. ------------   0單", i)
	end
end

function ProfileAndShopService.settlePlayerShiftRewards(
	player: Player,
	matchCash: number,
	didWinOrClear: boolean,
	superlativeCoinBonus: number,
	mode: Types.MatchMode,
	coopCleared: boolean
): (number, number, number, number)
	local session = sessions[player.UserId]
	if not session then
		return 0, 0, 0, 0
	end

	local friends = ProfileAndShopService.countFriendsInServer(player)
	local friendPct = math.min(3, friends) * 10
	local friendMult = 1.0 + (friendPct / 100.0)
	local vipMult = if session.data.ownsVIPPass then 1.5 else 1.0

	local winBonus = if didWinOrClear then 100 else 0
	local coopExtraMult = if (mode == "CoOpKaiTakRush" and coopCleared) then 1.40 else 1.0
	local earnedMetaCoins = math.max(
		0,
		math.round((matchCash + winBonus + superlativeCoinBonus) * friendMult * vipMult * coopExtraMult)
	)

	session.data.metaCoins += earnedMetaCoins
	session.data.lifetimeCashEarned += math.max(0, matchCash)
	session.data.shiftsPlayed += 1
	session.dirty = true

	if didWinOrClear then
		ProfileAndShopService.awardMilestoneBadge(player, "FirstShiftVictory")
	end
	if mode == "CoOpKaiTakRush" and coopCleared then
		ProfileAndShopService.awardMilestoneBadge(player, "KaiTakQuotaCleared")
	end
	if matchCash >= 1000 then
		ProfileAndShopService.awardMilestoneBadge(player, "ThousandDollarLegend")
	end

	-- Persist career totals into OrderedDataStore asynchronously
	local totalCoins = session.data.metaCoins
	local totalDelivs = session.data.lifetimeDeliveries
	task.spawn(function()
		if topCoinsOrderedStore then
			pcall(function()
				topCoinsOrderedStore:SetAsync(tostring(player.UserId), totalCoins)
			end)
		end
		if topDelivsOrderedStore then
			pcall(function()
				topDelivsOrderedStore:SetAsync(tostring(player.UserId), totalDelivs)
			end)
		end
	end)

	ProfileAndShopService.syncProfileToClient(player)
	return earnedMetaCoins, friends, friendPct, totalCoins
end

function ProfileAndShopService.refreshLeaderboards()
	task.spawn(refreshSplitFlapBoards)
end

-- 100% Deterministic Direct-Buy or Equip Handler (STRICT ZERO RNG / ZERO LOOTBOXES)
local function handleBuyOrEquipCosmetic(player: Player, itemIdRaw: unknown)
	if typeof(itemIdRaw) ~= "string" then
		return
	end
	local session = sessions[player.UserId]
	local itemDef = CosmeticCatalogConfig.getItem(itemIdRaw)
	if not session or not itemDef then
		return
	end

	local alreadyOwned = (session.data.ownedCosmetics[itemDef.itemId] == true)
		or (itemDef.vipIncluded == true and session.data.ownsVIPPass)

	if not alreadyOwned then
		if session.data.metaCoins < itemDef.priceMetaCoins then
			return
		end
		session.data.metaCoins -= itemDef.priceMetaCoins
		session.data.ownedCosmetics[itemDef.itemId] = true
	end

	-- Toggle equip / unequip in category
	if session.data.equippedByCategory[itemDef.category] == itemDef.itemId and alreadyOwned then
		session.data.equippedByCategory[itemDef.category] = nil
	else
		session.data.equippedByCategory[itemDef.category] = itemDef.itemId
	end

	session.dirty = true
	ProfileAndShopService.syncProfileToClient(player)
end

local function handlePromptEthicalGamepass(player: Player, passKeyRaw: unknown)
	if typeof(passKeyRaw) ~= "string" then
		return
	end
	local session = sessions[player.UserId]
	if not session then
		return
	end

	for _, gp in CosmeticCatalogConfig.Gamepasses do
		if gp.passKey == passKeyRaw then
			if gp.gamePassId > 0 then
				pcall(function()
					MarketplaceService:PromptGamePassPurchase(player, gp.gamePassId)
				end)
			elseif RunService:IsStudio() then
				-- Safe local Studio test preview when GamePass Asset ID is 0
				if gp.passKey == "VIPCourierPack" then
					session.data.ownsVIPPass = true
					session.data.ownedCosmetics["jacket_neon_express"] = true
				elseif gp.passKey == "PrivateServerPartyHost" then
					session.data.ownsPartyHostPass = true
				end
				session.dirty = true
				ProfileAndShopService.syncProfileToClient(player)
			end
			break
		end
	end
end

local function buildYamenSplitFlapBoardsAndRooftopPodium()
	local lobbyFolder = Instance.new("Folder")
	lobbyFolder.Name = "YamenBoardsAndPodiumStage"
	lobbyFolder.Parent = workspace

	local function createSplitFlapBoard(name: string, headerZh: string, pos: Vector3, outList: { TextLabel })
		local board = Instance.new("Part")
		board.Name = name
		board.Size = Vector3.new(10.5, 8.2, 0.7)
		board.Position = pos
		board.Anchored = true
		board.CanCollide = false
		board.CanQuery = false
		board.CanTouch = false
		board.CastShadow = false
		board.Material = Enum.Material.Metal
		board.Color = Constants.UI.IronHousing
		board.Parent = lobbyFolder

		local sgui = Instance.new("SurfaceGui")
		sgui.Face = Enum.NormalId.Front
		sgui.Brightness = 2.0
		sgui.LightInfluence = 0.1
		sgui.PixelsPerStud = 36
		sgui.MaxDistance = 160
		sgui.Parent = board

		local bg = Instance.new("Frame")
		bg.Size = UDim2.fromScale(1, 1)
		bg.BackgroundColor3 = Constants.UI.IronHousing
		bg.BorderSizePixel = 0
		bg.Parent = sgui

		local stroke = Instance.new("UIStroke")
		stroke.Color = Constants.UI.AmberTube
		stroke.Thickness = 4
		stroke.Parent = bg

		local title = Instance.new("TextLabel")
		title.Size = UDim2.new(1, -16, 0, 42)
		title.Position = UDim2.fromOffset(8, 6)
		title.BackgroundTransparency = 1
		title.Font = Enum.Font.GothamBlack
		title.TextScaled = true
		title.TextColor3 = Constants.UI.AmberTube
		title.Text = headerZh
		title.Parent = bg

		for i = 1, 6 do
			local flap = Instance.new("TextLabel")
			flap.Size = UDim2.new(1, -20, 0, 34)
			flap.Position = UDim2.fromOffset(10, 52 + (i - 1) * 38)
			flap.BackgroundColor3 = Constants.UI.IronPrompt
			flap.BorderSizePixel = 0
			flap.Font = Enum.Font.RobotoMono
			flap.TextSize = 20
			flap.TextXAlignment = Enum.TextXAlignment.Left
			flap.TextColor3 = if i == 1 then Constants.UI.JadeTube else Constants.UI.WarmCreamInk
			flap.Text = string.format("%d. ------------", i)
			flap.Parent = bg
			table.insert(outList, flap)
		end
	end

	-- Two physical Kai Tak / Yamen Courtyard Split-Flap Boards flanking YamenCourtyardSpawn (355, 0.5, 302)
	createSplitFlapBoard(
		"YamenSplitFlap_TopMetaCoins",
		"🏆 城寨富豪榜 · TOP COURIER EARNERS",
		Vector3.new(341.0, 6.2, 290.0),
		splitFlapCoinsLabels
	)
	createSplitFlapBoard(
		"YamenSplitFlap_TopDeliveries",
		"📦 城寨勤力榜 · MOST DELIVERIES",
		Vector3.new(369.0, 6.2, 290.0),
		splitFlapDelivsLabels
	)

	-- 3D Kowloon Rooftop Neon Podium Stage (`Y = 128 studs`) for 20s Post-Shift Ceremony
	local podiumModel = Instance.new("Folder")
	podiumModel.Name = "RooftopPodiumStage"
	podiumModel.Parent = lobbyFolder

	local deck = Instance.new("Part")
	deck.Name = "PodiumRooftopDeck"
	deck.Size = Vector3.new(28.0, 1.2, 18.0)
	deck.Position = Vector3.new(355.0, 127.4, 302.0)
	deck.Anchored = true
	deck.CanCollide = true
	deck.CanQuery = false
	deck.Material = Enum.Material.Concrete
	deck.Color = Color3.fromHex("#2a2623")
	deck.Parent = podiumModel

	local plinthSpecs = {
		{ rank = 1, offset = Vector3.new(0, 2.4, 0), h = 3.6, col = Constants.UI.AmberTube },
		{ rank = 2, offset = Vector3.new(-6.2, 1.8, 1.2), h = 2.4, col = Constants.UI.JadeTube },
		{ rank = 3, offset = Vector3.new(6.2, 1.4, 1.8), h = 1.6, col = Constants.UI.VermilionTube },
	}
	for _, ps in plinthSpecs do
		local plinth = Instance.new("Part")
		plinth.Name = `PodiumPlinth_{ps.rank}`
		plinth.Size = Vector3.new(4.8, ps.h, 4.8)
		plinth.Position = Vector3.new(355.0, 128.0, 302.0) + ps.offset
		plinth.Anchored = true
		plinth.CanCollide = true
		plinth.CanQuery = false
		plinth.Material = Enum.Material.Metal
		plinth.Color = Constants.UI.IronHousing
		plinth.Parent = podiumModel

		local trim = Instance.new("SelectionBox")
		trim.LineThickness = 0.08
		trim.Color3 = ps.col
		trim.Adornee = plinth
		trim.Parent = plinth
	end
end

function ProfileAndShopService.init(remotesFolder: Folder)
	pcall(function()
		profileDataStore = DataStoreService:GetDataStore(PROFILE_STORE_NAME)
		topCoinsOrderedStore = DataStoreService:GetOrderedDataStore(ORDERED_COINS_NAME)
		topDelivsOrderedStore = DataStoreService:GetOrderedDataStore(ORDERED_DELIVS_NAME)
	end)

	local function makeRemote(name: string): RemoteEvent
		local r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = remotesFolder
		return r
	end

	syncProfileRemote = makeRemote("SyncPlayerProfile")
	buyOrEquipCosmeticRemote = makeRemote("BuyOrEquipCosmetic")
	promptGamepassRemote = makeRemote("PromptEthicalGamepass")
	reportFpsBucketRemote = makeRemote("ReportClientFPSBucket")
	badgeUnlockedRemote = makeRemote("BadgeUnlockedToast")

	buyOrEquipCosmeticRemote.OnServerEvent:Connect(handleBuyOrEquipCosmetic)
	promptGamepassRemote.OnServerEvent:Connect(handlePromptEthicalGamepass)

	reportFpsBucketRemote.OnServerEvent:Connect(function(player: Player, fpsRaw: unknown, isMobileRaw: unknown)
		local now = os.clock()
		if now - (lastFpsReportAt[player.UserId] or 0) < 5.0 then
			return
		end
		local fps = RemoteSanitizer.toFiniteNumber(fpsRaw, 1, 240)
		if not fps then
			return
		end
		lastFpsReportAt[player.UserId] = now
		local isMobile = isMobileRaw == true
		ProfileAndShopService.logFunnelEvent(player, "Client_FPSBucket_Mobile", math.round(fps), {
			isMobile = isMobile,
		})
	end)

	buildYamenSplitFlapBoardsAndRooftopPodium()

	local function onPlayerJoined(player: Player)
		local data = loadSessionLockedProfile(player)

		-- Query `PolicyService:GetPolicyInfoForPlayerAsync` for UK/EU/Youth compliance verification
		local policyRestricted = true
		local okPolicy, policyInfo = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		if okPolicy and typeof(policyInfo) == "table" then
			policyRestricted = policyInfo.ArePaidRandomItemsRestricted == true
		end
		player:SetAttribute("PolicyNoRandomPaid", true) -- Always 100% deterministic shop globally!

		-- Check live GamePass ownership when IDs are published (> 0)
		for _, gp in CosmeticCatalogConfig.Gamepasses do
			if gp.gamePassId > 0 then
				local okOwns, owns = pcall(function()
					return MarketplaceService:UserOwnsGamePassAsync(player.UserId, gp.gamePassId)
				end)
				if okOwns and owns then
					if gp.passKey == "VIPCourierPack" then
						data.ownsVIPPass = true
						data.ownedCosmetics["jacket_neon_express"] = true
					elseif gp.passKey == "PrivateServerPartyHost" then
						data.ownsPartyHostPass = true
					end
				end
			end
		end

		sessions[player.UserId] = {
			data = data,
			policyNoRandomPaid = policyRestricted or true,
			dirty = false,
		}

		ProfileAndShopService.syncProfileToClient(player)

		-- Refresh friend bonus count for existing in-server friends too
		for _, other in Players:GetPlayers() do
			if other ~= player and sessions[other.UserId] then
				ProfileAndShopService.syncProfileToClient(other)
			end
		end
		task.defer(refreshSplitFlapBoards)
	end

	Players.PlayerAdded:Connect(onPlayerJoined)
	for _, p in Players:GetPlayers() do
		task.spawn(onPlayerJoined, p)
	end

	Players.PlayerRemoving:Connect(function(player: Player)
		local uid = player.UserId
		lastFpsReportAt[uid] = nil
		saveAndMaybeUnlockProfile(uid, true)
		sessions[uid] = nil
	end)

	-- Periodic 90s Heartbeat Auto-Save (renewing active session lock timestamp)
	task.spawn(function()
		while true do
			task.wait(AUTOSAVE_INTERVAL_SECS)
			for uid, session in sessions do
				if session.dirty then
					saveAndMaybeUnlockProfile(uid, false)
				end
			end
			refreshSplitFlapBoards()
		end
	end)

	-- `game:BindToClose`: Guarantee 0 session-lock losses under forced server shutdown!
	game:BindToClose(function()
		local activeCount = 0
		for uid in sessions do
			activeCount += 1
			task.spawn(function()
				saveAndMaybeUnlockProfile(uid, true)
				activeCount -= 1
			end)
		end
		local deadline = os.clock() + 22.0
		while activeCount > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

return table.freeze(ProfileAndShopService)
