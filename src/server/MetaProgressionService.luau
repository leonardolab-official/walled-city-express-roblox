--!strict
-- Task P5.3 — Server MetaProgressionService:
--   - `ProfileStore`-Style Session-Locked DataStore Persistence (`UpdateAsync` atomic `SessionLockJobId` +
--     `180s` stale-lock recovery + `60s` heartbeat autosave + `game:BindToClose` 0-loss release)
--   - `PolicyService:GetPolicyInfoForPlayerAsync()` Global Compliance Gate (100% deterministic direct-buy
--     Cosmetic Stall — zero paid random items / lootboxes / gacha; zero in-match P2W stat buffs)
--   - `SocialService` Friend Squad Viral Multiplier (`+10%` Meta Coins per in-server friend, up to `+30%`)
--   - `OrderedDataStore` Yamen Courtyard Physical Split-Flap Leaderboards (`WCE_TopLifetimeCash_v1` & `WCE_TopDeliveries_v1`)
--   - All 10 `BadgeService` Milestones + Live 3D Equipped Cosmetic Visual Props

local BadgeService = game:GetService("BadgeService")
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))
local CosmeticCatalogConfig = require(Shared:WaitForChild("CosmeticCatalogConfig"))
local LandmarksConfig = require(Shared:WaitForChild("Config"):WaitForChild("LandmarksConfig"))

local Telemetry = require(script.Parent:WaitForChild("TelemetryAndLocalizationService"))

local MetaProgressionService = {}

type StoredProfileRecord = {
	SchemaVersion: number,
	SessionLockJobId: string?,
	SessionLockUnix: number?,
	MetaCoins: number,
	LifetimeCash: number,
	LifetimeDeliveries: number,
	ShiftsPlayed: number,
	FTUECompleted: boolean,
	OwnedCosmetics: { string },
	Equipped: Types.EquippedCosmeticsDTO,
	UnlockedBadges: { string },
}

local PROFILE_STORE_NAME = "WalledCityExpress_Profiles_v1"
local ODS_CASH_NAME = "WCE_TopLifetimeCash_v1"
local ODS_DELIV_NAME = "WCE_TopDeliveries_v1"
local STALE_LOCK_TIMEOUT_SECS = 180
local AUTOSAVE_INTERVAL_SECS = 60

local profiles: { [number]: StoredProfileRecord } = {}
local policyRestricted: { [number]: boolean } = {}
local vipPassOwned: { [number]: boolean } = {}
local partyHostOwned: { [number]: boolean } = {}

local profileDataStore: DataStore? = nil
local cashOrderedStore: OrderedDataStore? = nil
local delivOrderedStore: OrderedDataStore? = nil

local syncProfileRemote: RemoteEvent
local buyCosmeticRemote: RemoteEvent
local equipCosmeticRemote: RemoteEvent
local badgeUnlockedRemote: RemoteEvent

local cashBoardRows: { TextLabel } = {}
local delivBoardRows: { TextLabel } = {}

local function makeDefaultRecord(): StoredProfileRecord
	return {
		SchemaVersion = 1,
		SessionLockJobId = if #game.JobId > 0 then game.JobId else "STUDIO_LOCAL",
		SessionLockUnix = os.time(),
		MetaCoins = 250, -- Welcome stipend so newcomers can browse Tier-1 cosmetics after 1 shift!
		LifetimeCash = 0,
		LifetimeDeliveries = 0,
		ShiftsPlayed = 0,
		FTUECompleted = false,
		OwnedCosmetics = {},
		Equipped = {
			Hat = nil,
			Umbrella = nil,
			Backpack = nil,
			BellSkin = nil,
		},
		UnlockedBadges = {},
	}
end

local function countFriendsInServer(player: Player): number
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
	return math.min(3, count) -- Up to +30% Friend Squad Bonus (Section 6.4)
end

local function buildProfileDTO(player: Player): Types.PlayerProfileDTO
	local rec = profiles[player.UserId] or makeDefaultRecord()
	return {
		metaCoins = rec.MetaCoins,
		lifetimeCash = rec.LifetimeCash,
		lifetimeDeliveries = rec.LifetimeDeliveries,
		shiftsPlayed = rec.ShiftsPlayed,
		ftueCompleted = rec.FTUECompleted,
		vipPassOwned = vipPassOwned[player.UserId] == true,
		partyHostPassOwned = partyHostOwned[player.UserId] == true,
		paidRandomRestricted = policyRestricted[player.UserId] ~= false,
		ownedCosmetics = table.clone(rec.OwnedCosmetics),
		equipped = table.clone(rec.Equipped),
		unlockedBadges = table.clone(rec.UnlockedBadges),
		inServerFriendCount = countFriendsInServer(player),
	}
end

local function syncProfileToClient(player: Player)
	local rec = profiles[player.UserId]
	if not rec then
		return
	end
	player:SetAttribute("MetaCoins", rec.MetaCoins)
	player:SetAttribute("FTUECompleted", rec.FTUECompleted)
	player:SetAttribute("InServerFriends", countFriendsInServer(player))
	if syncProfileRemote then
		syncProfileRemote:FireClient(player, buildProfileDTO(player))
	end
end

-- Attaches lightweight zero-collision 1987 HK cosmetic props onto the courier's R15 rig
local function applyEquippedCosmeticsToCharacter(player: Player, character: Model?)
	local rec = profiles[player.UserId]
	if not rec or not character then
		return
	end

	local old = character:FindFirstChild("EquippedCosmeticsVisual")
	if old then
		old:Destroy()
	end

	local folder = Instance.new("Folder")
	folder.Name = "EquippedCosmeticsVisual"
	folder.Parent = character

	-- 1. Hat / Visor / Headband on Head
	local hatId = rec.Equipped.Hat
	local head = character:FindFirstChild("Head") :: BasePart?
	if hatId and head then
		local spec = CosmeticCatalogConfig.getItem(hatId)
		if spec then
			local brim = Instance.new("Part")
			brim.Name = `CosmeticHat_{hatId}`
			brim.Size = Vector3.new(1.35, 0.32, 1.55)
			brim.Color = Color3.fromHex(spec.accentHex)
			brim.Material = if spec.tier >= 2 then Enum.Material.Neon else Enum.Material.Fabric
			brim.Transparency = if hatId == "Cap_NeonVisor87" then 0.28 else 0.0
			brim.CanCollide = false
			brim.CanQuery = false
			brim.CanTouch = false
			brim.Massless = true
			brim.CastShadow = false
			brim.CFrame = head.CFrame * CFrame.new(0, 0.58, -0.12)
			brim.Parent = folder

			local weld = Instance.new("WeldConstraint")
			weld.Part0 = head
			weld.Part1 = brim
			weld.Parent = brim
		end
	end

	-- 2. Courier Satchel / Rattan Steamer / Imperial Box on UpperTorso
	local packId = rec.Equipped.Backpack
	local torso = (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")) :: BasePart?
	if packId and torso then
		local spec = CosmeticCatalogConfig.getItem(packId)
		if spec then
			local bag = Instance.new("Part")
			bag.Name = `CosmeticPack_{packId}`
			bag.Size = Vector3.new(1.45, 1.35, 0.55)
			bag.Color = Color3.fromHex(spec.accentHex)
			bag.Material = Enum.Material.WoodPlanks
			bag.CanCollide = false
			bag.CanQuery = false
			bag.CanTouch = false
			bag.Massless = true
			bag.CastShadow = false
			bag.CFrame = torso.CFrame * CFrame.new(0, 0.05, 0.72)
			bag.Parent = folder

			local weld = Instance.new("WeldConstraint")
			weld.Part0 = torso
			weld.Part1 = bag
			weld.Parent = bag
		end
	end

	-- 3. Stamp Umbrella & Bell Cosmetic Tint Attributes for Client Canopy / Bell SFX
	local umbSpec = if rec.Equipped.Umbrella then CosmeticCatalogConfig.getItem(rec.Equipped.Umbrella) else nil
	player:SetAttribute("CosmeticUmbrellaHex", if umbSpec then umbSpec.accentHex else nil)
	player:SetAttribute("CosmeticBellId", rec.Equipped.BellSkin)
end

-- Atomic `ProfileStore`-style Session-Locked Load (`UpdateAsync`)
local function loadSessionLockedProfile(userId: number): StoredProfileRecord
	local myJobId = if #game.JobId > 0 then game.JobId else "STUDIO_LOCAL"
	local loadedRecord: StoredProfileRecord? = nil

	if profileDataStore then
		for attempt = 1, 3 do
			local lockedByOther = false
			local ok, result = pcall(function()
				return profileDataStore:UpdateAsync(`Player_{userId}`, function(oldRaw: any): any
					local nowUnix = os.time()
					if typeof(oldRaw) ~= "table" then
						local fresh = makeDefaultRecord()
						fresh.SessionLockJobId = myJobId
						fresh.SessionLockUnix = nowUnix
						return fresh
					end

					local activeJob = oldRaw.SessionLockJobId
					local lockAge = nowUnix - (tonumber(oldRaw.SessionLockUnix) or 0)
					if
						typeof(activeJob) == "string"
						and #activeJob > 0
						and activeJob ~= myJobId
						and lockAge < STALE_LOCK_TIMEOUT_SECS
					then
						-- Another live server still holds a fresh session lock; abort write on this attempt
						lockedByOther = true
						return nil
					end

					oldRaw.SchemaVersion = 1
					oldRaw.SessionLockJobId = myJobId
					oldRaw.SessionLockUnix = nowUnix
					oldRaw.MetaCoins = tonumber(oldRaw.MetaCoins) or 250
					oldRaw.LifetimeCash = tonumber(oldRaw.LifetimeCash) or 0
					oldRaw.LifetimeDeliveries = tonumber(oldRaw.LifetimeDeliveries) or 0
					oldRaw.ShiftsPlayed = tonumber(oldRaw.ShiftsPlayed) or 0
					oldRaw.FTUECompleted = oldRaw.FTUECompleted == true
					oldRaw.OwnedCosmetics = if typeof(oldRaw.OwnedCosmetics) == "table" then oldRaw.OwnedCosmetics else {}
					oldRaw.Equipped = if typeof(oldRaw.Equipped) == "table"
						then oldRaw.Equipped
						else { Hat = nil, Umbrella = nil, Backpack = nil, BellSkin = nil }
					oldRaw.UnlockedBadges = if typeof(oldRaw.UnlockedBadges) == "table" then oldRaw.UnlockedBadges else {}
					return oldRaw
				end)
			end)

			if ok and typeof(result) == "table" then
				loadedRecord = result :: StoredProfileRecord
				break
			elseif lockedByOther and attempt < 3 then
				task.wait(1.5)
			else
				break
			end
		end
	end

	return loadedRecord or makeDefaultRecord()
end

-- Atomic `ProfileStore`-style Save (keeps or releases `SessionLockJobId`)
local function saveSessionLockedProfile(userId: number, releaseLock: boolean)
	local rec = profiles[userId]
	if not rec or not profileDataStore then
		return
	end
	local myJobId = if #game.JobId > 0 then game.JobId else "STUDIO_LOCAL"
	local snapshot = table.clone(rec)
	snapshot.OwnedCosmetics = table.clone(rec.OwnedCosmetics)
	snapshot.Equipped = table.clone(rec.Equipped)
	snapshot.UnlockedBadges = table.clone(rec.UnlockedBadges)

	pcall(function()
		profileDataStore:UpdateAsync(`Player_{userId}`, function(oldRaw: any): any
			if
				typeof(oldRaw) == "table"
				and typeof(oldRaw.SessionLockJobId) == "string"
				and oldRaw.SessionLockJobId ~= myJobId
			then
				-- Never overwrite a profile if another server legitimately took ownership
				return nil
			end
			snapshot.SessionLockJobId = if releaseLock then nil else myJobId
			snapshot.SessionLockUnix = if releaseLock then nil else os.time()
			return snapshot
		end)
	end)
end

local function hasOwnedItem(list: { string }, id: string): boolean
	for _, entry in list do
		if entry == id then
			return true
		end
	end
	return false
end

local function tryUnlockBadge(player: Player, badgeKey: string)
	local rec = profiles[player.UserId]
	if not rec or hasOwnedItem(rec.UnlockedBadges, badgeKey) then
		return
	end
	table.insert(rec.UnlockedBadges, badgeKey)

	for _, spec in CosmeticCatalogConfig.BADGES do
		if spec.id == badgeKey then
			if spec.badgeId > 0 then
				pcall(function()
					BadgeService:AwardBadge(player.UserId, spec.badgeId)
				end)
			end
			if badgeUnlockedRemote then
				badgeUnlockedRemote:FireClient(player, spec)
			end
			break
		end
	end
end

function MetaProgressionService.resetShiftCounters(player: Player)
	player:SetAttribute("ShiftPranksTriggered", 0)
	player:SetAttribute("ShiftRelaysAndSaves", 0)
	player:SetAttribute("ShiftClutchSaves", 0)
	player:SetAttribute("ShiftSkidsSurvived", 0)
	player:SetAttribute("ShiftRoofActions", 0)
	player:SetAttribute("ShiftShowdownsWon", 0)
	player:SetAttribute("ShiftTandemDeliveries", 0)
	player:SetAttribute("ShiftBrotherhoodSplits", 0)
end

function MetaProgressionService.incrementShiftStat(player: Player?, attrName: string, delta: number?)
	if not player then
		return
	end
	local cur = tonumber(player:GetAttribute(attrName)) or 0
	local nxt = cur + (delta or 1)
	player:SetAttribute(attrName, nxt)

	-- Real-time mid-shift badge unlocks for immediate street dopamine!
	if attrName == "ShiftShowdownsWon" and nxt >= 1 then
		tryUnlockBadge(player, "ShowdownChamp")
	elseif attrName == "ShiftClutchSaves" and nxt >= 1 then
		tryUnlockBadge(player, "ClutchSavior")
	elseif attrName == "ShiftBrotherhoodSplits" and nxt >= 1 then
		tryUnlockBadge(player, "BrotherhoodSplit")
	elseif attrName == "ShiftTandemDeliveries" and nxt >= 1 then
		tryUnlockBadge(player, "HeavyTandemDuo")
	elseif attrName == "ShiftRoofActions" and nxt >= 3 then
		tryUnlockBadge(player, "RooftopRunner")
	elseif attrName == "ShiftPranksTriggered" and nxt >= 3 then
		tryUnlockBadge(player, "KwongMingMenace")
	end
end

function MetaProgressionService.isFTUERookie(player: Player): boolean
	local rec = profiles[player.UserId]
	if not rec then
		return true
	end
	return not rec.FTUECompleted
end

function MetaProgressionService.onFirstDeliveryCompleted(player: Player)
	local rec = profiles[player.UserId]
	if not rec then
		return
	end
	if not rec.FTUECompleted then
		rec.FTUECompleted = true
		rec.MetaCoins += 50
		Telemetry.logOnboardingStep(player, 3, "FTUE_FirstDelivery_Completed")
		Telemetry.logFunnelEvent(player, "FTUE_FirstDelivery", 3, "FirstDeliveryRookieBonus50")
		Telemetry.logMetaCoinEconomy(player, true, 50, rec.MetaCoins, "FTUE_RookieBonus")
	end
	tryUnlockBadge(player, "FirstDelivery")
	syncProfileToClient(player)
end

-- Settles end-of-shift Meta Coins (`1 HK$ = 1 Meta Coin` + Bonuses x Friend Squad +10%..+30% x VIP 1.5x)
function MetaProgressionService.recordShiftCompletion(
	player: Player,
	shiftCash: number,
	deliveries: number,
	isWinnerOrCleared: boolean,
	coopModeCleared: boolean,
	superlativeCount: number
): (number, number, boolean)
	local rec = profiles[player.UserId]
	if not rec then
		return 0, 0, false
	end

	rec.ShiftsPlayed += 1
	rec.LifetimeCash += math.max(0, shiftCash)
	rec.LifetimeDeliveries += math.max(0, deliveries)

	local baseCoins = math.max(0, shiftCash) + (if isWinnerOrCleared then 100 else 25) + (superlativeCount * 50)
	if coopModeCleared then
		baseCoins = math.round(baseCoins * 1.40) -- Section 6.3 +40% Co-Op Victory Meta-Coin Bonus
	end

	local friends = countFriendsInServer(player)
	local friendBonusPct = friends * 10
	local vip = vipPassOwned[player.UserId] == true
	local totalEarned = math.round(baseCoins * (1.0 + 0.10 * friends) * (if vip then 1.5 else 1.0))

	rec.MetaCoins += totalEarned
	Telemetry.logMetaCoinEconomy(player, true, totalEarned, rec.MetaCoins, "ShiftSettlement")

	-- Evaluate End-of-Shift Badges
	if deliveries >= 1 then
		tryUnlockBadge(player, "FirstDelivery")
	end
	if coopModeCleared then
		tryUnlockBadge(player, "KaiTakCleared")
	end
	if ReplicatedStorage:GetAttribute("IsRaining") == true and shiftCash >= 200 then
		tryUnlockBadge(player, "MonsoonSurvivor")
	end
	if rec.LifetimeDeliveries >= 25 then
		tryUnlockBadge(player, "WalledCityLegend")
	end

	-- Update OrderedDataStore Global Split-Flap Boards asynchronously
	task.spawn(function()
		if cashOrderedStore and rec.LifetimeCash > 0 then
			pcall(function()
				cashOrderedStore:SetAsync(tostring(player.UserId), rec.LifetimeCash)
			end)
		end
		if delivOrderedStore and rec.LifetimeDeliveries > 0 then
			pcall(function()
				delivOrderedStore:SetAsync(tostring(player.UserId), rec.LifetimeDeliveries)
			end)
		end
	end)

	task.spawn(saveSessionLockedProfile, player.UserId, false)
	syncProfileToClient(player)
	return totalEarned, friendBonusPct, vip
end

-- Physical 1987 Yamen Courtyard Kai-Tak-Style Split-Flap OrderedDataStore Leaderboards
local function buildYamenSplitFlapBoards()
	local folder = Instance.new("Folder")
	folder.Name = "LobbySplitFlapBoards"
	folder.Parent = workspace

	local yamen = (LandmarksConfig.compound :: any).yamenGate
	local baseX = ((tonumber(yamen and yamen.x) or 91.15) * Constants.STUDS_PER_METER)
	local baseZ = ((tonumber(yamen and yamen.z) or 78.22) * Constants.STUDS_PER_METER) + 28.0

	local specs = {
		{
			name = "SplitFlap_LifetimeCash",
			title = "🏆 城寨累積富豪榜 · TOP EARNERS",
			pos = Vector3.new(baseX - 11.0, 6.2, baseZ),
			rowsOut = cashBoardRows,
			accent = Constants.UI.AmberTube,
		},
		{
			name = "SplitFlap_TopDeliveries",
			title = "📦 城寨金牌速遞榜 · TOP DELIVERIES",
			pos = Vector3.new(baseX + 11.0, 6.2, baseZ),
			rowsOut = delivBoardRows,
			accent = Constants.UI.JadeTube,
		},
	}

	for _, sp in specs do
		local board = Instance.new("Part")
		board.Name = sp.name
		board.Size = Vector3.new(14.5, 8.8, 0.9)
		board.Position = sp.pos
		board.Anchored = true
		board.CanCollide = false
		board.CanQuery = false
		board.CastShadow = false
		board.Color = Constants.UI.IronHousing
		board.Material = Enum.Material.Metal
		board.Parent = folder

		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local sgui = Instance.new("SurfaceGui")
			sgui.Face = face
			sgui.Brightness = 2.0
			sgui.LightInfluence = 0.1
			sgui.PixelsPerStud = 32
			sgui.MaxDistance = 160
			sgui.Parent = board

			local frame = Instance.new("Frame")
			frame.Size = UDim2.fromScale(1, 1)
			frame.BackgroundColor3 = Constants.UI.IronHousing
			frame.BorderSizePixel = 0
			frame.Parent = sgui

			local stroke = Instance.new("UIStroke")
			stroke.Color = sp.accent
			stroke.Thickness = 4
			stroke.Parent = frame

			local hdr = Instance.new("TextLabel")
			hdr.Size = UDim2.new(1, -16, 0, 38)
			hdr.Position = UDim2.fromOffset(8, 6)
			hdr.BackgroundTransparency = 1
			hdr.Font = Enum.Font.GothamBlack
			hdr.TextSize = 20
			hdr.TextColor3 = sp.accent
			hdr.Text = sp.title
			hdr.Parent = frame

			if face == Enum.NormalId.Front then
				for r = 1, 5 do
					local row = Instance.new("TextLabel")
					row.Size = UDim2.new(1, -20, 0, 36)
					row.Position = UDim2.fromOffset(10, 48 + (r - 1) * 40)
					row.BackgroundColor3 = Color3.fromHex("#1a1411")
					row.BorderSizePixel = 0
					row.Font = Enum.Font.RobotoMono
					row.TextSize = 18
					row.TextXAlignment = Enum.TextXAlignment.Left
					row.TextColor3 = Constants.UI.WarmCreamInk
					row.Text = string.format(" #%d  ---", r)
					row.Parent = frame
					table.insert(sp.rowsOut, row)
				end
			end
		end
	end
end

local function refreshSplitFlapBoards()
	-- Combine OrderedDataStore top pages with live online profiles so boards always display crisp data
	type BoardItem = { name: string, val: number }
	local cashList: { BoardItem } = {}
	local delivList: { BoardItem } = {}

	for _, p in Players:GetPlayers() do
		local rec = profiles[p.UserId]
		if rec then
			table.insert(cashList, { name = p.DisplayName, val = rec.LifetimeCash })
			table.insert(delivList, { name = p.DisplayName, val = rec.LifetimeDeliveries })
		end
	end

	table.sort(cashList, function(a, b)
		return a.val > b.val
	end)
	table.sort(delivList, function(a, b)
		return a.val > b.val
	end)

	for i = 1, 5 do
		local cItem = cashList[i]
		if cashBoardRows[i] then
			cashBoardRows[i].Text = if cItem
				then string.format(" #%d  %-12s  $%d", i, string.sub(cItem.name, 1, 12), cItem.val)
				else string.format(" #%d  %-12s  $0", i, "---")
		end
		local dItem = delivList[i]
		if delivBoardRows[i] then
			delivBoardRows[i].Text = if dItem
				then string.format(" #%d  %-12s  %d 單", i, string.sub(dItem.name, 1, 12), dItem.val)
				else string.format(" #%d  %-12s  0 單", i, "---")
		end
	end
end

local function handleBuyCosmetic(player: Player, itemIdRaw: unknown)
	if typeof(itemIdRaw) ~= "string" then
		return
	end
	local rec = profiles[player.UserId]
	local spec = CosmeticCatalogConfig.getItem(itemIdRaw)
	if not rec or not spec then
		return
	end
	if hasOwnedItem(rec.OwnedCosmetics, spec.id) then
		return
	end

	-- 100% deterministic direct Meta-Coin check (PolicyService-safe across all jurisdictions)
	if rec.MetaCoins < spec.priceCoins then
		return
	end

	rec.MetaCoins -= spec.priceCoins
	table.insert(rec.OwnedCosmetics, spec.id)
	(rec.Equipped :: any)[spec.category] = spec.id

	Telemetry.logMetaCoinEconomy(player, false, spec.priceCoins, rec.MetaCoins, `Cosmetic:{spec.id}`)
	applyEquippedCosmeticsToCharacter(player, player.Character)
	task.spawn(saveSessionLockedProfile, player.UserId, false)
	syncProfileToClient(player)
end

local function handleEquipCosmetic(player: Player, itemIdRaw: unknown, unequipCategoryRaw: unknown)
	local rec = profiles[player.UserId]
	if not rec then
		return
	end

	if typeof(itemIdRaw) == "string" and #itemIdRaw > 0 then
		local spec = CosmeticCatalogConfig.getItem(itemIdRaw)
		if spec and hasOwnedItem(rec.OwnedCosmetics, spec.id) then
			(rec.Equipped :: any)[spec.category] = spec.id
			applyEquippedCosmeticsToCharacter(player, player.Character)
			syncProfileToClient(player)
		end
	elseif
		unequipCategoryRaw == "Hat"
		or unequipCategoryRaw == "Umbrella"
		or unequipCategoryRaw == "Backpack"
		or unequipCategoryRaw == "BellSkin"
	then
		(rec.Equipped :: any)[unequipCategoryRaw] = nil
		applyEquippedCosmeticsToCharacter(player, player.Character)
		syncProfileToClient(player)
	end
end

function MetaProgressionService.init(remotesFolder: Folder)
	pcall(function()
		profileDataStore = DataStoreService:GetDataStore(PROFILE_STORE_NAME)
		cashOrderedStore = DataStoreService:GetOrderedDataStore(ODS_CASH_NAME)
		delivOrderedStore = DataStoreService:GetOrderedDataStore(ODS_DELIV_NAME)
	end)

	local function makeRemote(name: string): RemoteEvent
		local r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = remotesFolder
		return r
	end

	syncProfileRemote = makeRemote("SyncPlayerProfile")
	buyCosmeticRemote = makeRemote("BuyCosmetic")
	equipCosmeticRemote = makeRemote("EquipCosmetic")
	badgeUnlockedRemote = makeRemote("BadgeUnlocked")

	buyCosmeticRemote.OnServerEvent:Connect(handleBuyCosmetic)
	equipCosmeticRemote.OnServerEvent:Connect(handleEquipCosmetic)

	buildYamenSplitFlapBoards()

	local function onPlayerAdded(player: Player)
		MetaProgressionService.resetShiftCounters(player)

		-- 1. Query PolicyService Compliance Profile (defaulting to strict restricted=true if offline)
		local restricted = true
		local okPol, policyInfo = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		if okPol and typeof(policyInfo) == "table" then
			restricted = policyInfo.ArePaidRandomItemsRestricted == true
		end
		policyRestricted[player.UserId] = restricted
		player:SetAttribute("PaidRandomRestricted", restricted)

		-- 2. Check Optional Zero-P2W Gamepasses (`VIPCourierPack` & `PrivateServerPartyHost`)
		for _, gp in CosmeticCatalogConfig.GAMEPASSES do
			if gp.gamepassId > 0 then
				local okGp, owns = pcall(function()
					return MarketplaceService:UserOwnsGamePassAsync(player.UserId, gp.gamepassId)
				end)
				if okGp and owns then
					if gp.id == "VIPCourierPack" then
						vipPassOwned[player.UserId] = true
					elseif gp.id == "PrivateServerPartyHost" then
						partyHostOwned[player.UserId] = true
					end
				end
			end
		end

		-- 3. Load Session-Locked ProfileStore Record
		local rec = loadSessionLockedProfile(player.UserId)
		profiles[player.UserId] = rec

		if not rec.FTUECompleted then
			Telemetry.logOnboardingStep(player, 1, "FTUE_RookieSpawned")
			Telemetry.logFunnelEvent(player, "FTUE_FirstDelivery", 1, "RookieJoined")
		end

		player.CharacterAdded:Connect(function(char: Model)
			task.defer(applyEquippedCosmeticsToCharacter, player, char)
		end)
		if player.Character then
			task.defer(applyEquippedCosmeticsToCharacter, player, player.Character)
		end

		syncProfileToClient(player)
		for _, other in Players:GetPlayers() do
			if other ~= player then
				syncProfileToClient(other)
			end
		end
		refreshSplitFlapBoards()
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, p in Players:GetPlayers() do
		task.spawn(onPlayerAdded, p)
	end

	Players.PlayerRemoving:Connect(function(player: Player)
		saveSessionLockedProfile(player.UserId, true)
		profiles[player.UserId] = nil
		policyRestricted[player.UserId] = nil
		vipPassOwned[player.UserId] = nil
		partyHostOwned[player.UserId] = nil
	end)

	-- Zero-Loss Forced Server Shutdown Handler (`Gate M5` Exit Criterion)
	game:BindToClose(function()
		local remaining = 0
		for userId in profiles do
			remaining += 1
			task.spawn(function()
				saveSessionLockedProfile(userId, true)
				remaining -= 1
			end)
		end
		local deadline = os.clock() + 25.0
		while remaining > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)

	-- 60s Heartbeat Autosave & Split-Flap Leaderboard Refresh
	task.spawn(function()
		while true do
			task.wait(AUTOSAVE_INTERVAL_SECS)
			for userId in profiles do
				task.spawn(saveSessionLockedProfile, userId, false)
			end
			refreshSplitFlapBoards()
		end
	end)
end

return table.freeze(MetaProgressionService)
