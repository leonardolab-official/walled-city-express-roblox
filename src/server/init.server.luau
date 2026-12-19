--!strict
-- Walled City Express (城寨快遞) — Server Bootstrap (Phase 2 Competitive Snatching, Modes & AI Rivals)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local ZonesConfig = require(Shared:WaitForChild("Config"):WaitForChild("ZonesConfig"))
local DeliveryConfig = require(Shared:WaitForChild("Config"):WaitForChild("DeliveryConfig"))
local NavGraphPathfinder = require(Shared:WaitForChild("NavGraphPathfinder"))

local CollisionGroupService = require(script:WaitForChild("CollisionGroupService"))
local LocalizationSetupService = require(script:WaitForChild("LocalizationSetupService"))
local ProfileAndShopService = require(script:WaitForChild("ProfileAndShopService"))
local OrderManager = require(script:WaitForChild("OrderManager"))
local RelayAndTandemService = require(script:WaitForChild("RelayAndTandemService"))
local GadgetAndPrankService = require(script:WaitForChild("GadgetAndPrankService"))
local DiurnalAndWeatherService = require(script:WaitForChild("DiurnalAndWeatherService"))
local MatchManager = require(script:WaitForChild("MatchManager"))
local LiveOpsConfigService = require(script:WaitForChild("LiveOpsConfigService"))

local YAMEN_SPAWN_POS = Vector3.new(355.0, 4.5, 302.0)
local YAMEN_LOOK_TARGET = Vector3.new(355.0, 4.5, 290.0)

local function ensureWorldFloorAndYamenSpawn()
	-- Disable any stray default Studio template SpawnLocations at (0, 0, 0) outside the Walled City
	for _, child in workspace:GetChildren() do
		if child:IsA("SpawnLocation") and child.Name ~= "YamenCourtyardSpawn" then
			child.Enabled = false
		end
	end

	-- Failsafe ground slab in case scripts ever run before Rojo 3D world models finish syncing
	if not workspace:FindFirstChild("KowloonGroundSlab") then
		local slab = Instance.new("Part")
		slab.Name = "KowloonGroundSlab"
		slab.Size = Vector3.new(1400.0, 2.0, 910.0)
		slab.Position = Vector3.new(367.5, -1.0, 210.0)
		slab.Anchored = true
		slab.CanCollide = true
		slab.Material = Enum.Material.Concrete
		slab.Color = Color3.fromHex("#1c1a18")
		slab.Parent = workspace
	end

	if not workspace:FindFirstChild("YamenCourtyardSpawn") then
		local sp = Instance.new("SpawnLocation")
		sp.Name = "YamenCourtyardSpawn"
		sp.Size = Vector3.new(16.0, 1.0, 16.0)
		sp.Position = Vector3.new(355.0, 0.5, 302.0)
		sp.Anchored = true
		sp.CanCollide = true
		sp.Neutral = true
		sp.Duration = 0
		sp.Material = Enum.Material.Neon
		sp.Color = Color3.fromHex("#3dff88")
		sp.Transparency = 0.25
		sp.Parent = workspace
	end
end

ensureWorldFloorAndYamenSpawn()
CollisionGroupService.init()
LocalizationSetupService.init()

ReplicatedStorage:SetAttribute("MatchMode", "TurfScrambleFFA")
ReplicatedStorage:SetAttribute("MatchPhase", "VOTING")
ReplicatedStorage:SetAttribute("ClockHour", 19.2)
ReplicatedStorage:SetAttribute("WeatherState", "haze")
ReplicatedStorage:SetAttribute("RainIntensity", 0.20)
ReplicatedStorage:SetAttribute("IsRaining", false)
ReplicatedStorage:SetAttribute("DiurnalWeatherLabel", "黃昏 · 煙霞 | DUSK · HAZE")
ReplicatedStorage:SetAttribute("RushStreetLabel", "光明街 · KWONG MING RUSH")
ReplicatedStorage:SetAttribute("ShiftRemainingSecs", DeliveryConfig.shiftSecs)

local remotesFolder = Instance.new("Folder")
remotesFolder.Name = "Remotes"
remotesFolder.Parent = ReplicatedStorage

local sprintRemote = Instance.new("RemoteEvent")
sprintRemote.Name = "SetSprinting"
sprintRemote.Parent = remotesFolder

local unstuckRemote = Instance.new("RemoteEvent")
unstuckRemote.Name = "RequestUnstuck"
unstuckRemote.Parent = remotesFolder

ProfileAndShopService.init(remotesFolder)
DiurnalAndWeatherService.init(remotesFolder)
OrderManager.init(remotesFolder)
RelayAndTandemService.init(remotesFolder)
GadgetAndPrankService.init(remotesFolder)
MatchManager.init(remotesFolder)
LiveOpsConfigService.init(remotesFolder)

local lastUnstuckAt: { [number]: number } = {}

sprintRemote.OnServerEvent:Connect(function(player: Player, isSprinting: unknown)
	if typeof(isSprinting) == "boolean" then
		OrderManager.setPlayerSprinting(player, isSprinting)
	end
end)

unstuckRemote.OnServerEvent:Connect(function(player: Player)
	local now = os.clock()
	if now - (lastUnstuckAt[player.UserId] or 0) < 2.5 then
		return
	end
	lastUnstuckAt[player.UserId] = now

	local char = player.Character
	local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
	if root then
		local nearestId = NavGraphPathfinder.findNearestNode(root.Position)
		local safePos = NavGraphPathfinder.getNodePosition(nearestId)
		root.CFrame = CFrame.new(safePos + Vector3.new(0, 3.5, 0))
	end
end)

local function placeCharacterAtYamenIfOutOfBounds(player: Player, character: Model)
	pcall(function()
		player:RequestStreamAroundAsync(YAMEN_SPAWN_POS, 3)
	end)
	local root = (character:FindFirstChild("HumanoidRootPart") or character:WaitForChild("HumanoidRootPart", 5)) :: BasePart?
	if not root or character.Parent == nil then
		return
	end
	local pos = root.Position
	local outOfBounds = (pos.Y < -1.5) or (pos.X < -45.0) or (pos.X > 820.0) or (pos.Z < -45.0) or (pos.Z > 490.0)
	local atOriginOutsideYamen = (math.abs(pos.X) < 12.0 and math.abs(pos.Z) < 12.0)
	if outOfBounds or atOriginOutsideYamen then
		local slot = CollisionGroupService.assignPlayerSlot(player)
		local spreadX = ((slot - 1) % 4 - 1.5) * 3.0
		local spawnPos = YAMEN_SPAWN_POS + Vector3.new(spreadX, 0, 0)
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = CFrame.lookAt(spawnPos, Vector3.new(spawnPos.X, spawnPos.Y, YAMEN_LOOK_TARGET.Z))
	end
end

local function onPlayerAdded(player: Player)
	player:SetAttribute("PurseCash", 0)
	player:SetAttribute("StreakMultiplier", 1.0)
	player:SetAttribute("DeliveriesDone", 0)
	CollisionGroupService.assignPlayerSlot(player)
	pcall(function()
		player:RequestStreamAroundAsync(YAMEN_SPAWN_POS, 3)
	end)

	player.CharacterAdded:Connect(function(character: Model)
		task.spawn(placeCharacterAtYamenIfOutOfBounds, player, character)
		CollisionGroupService.normalizeCharacter(player, character)
	end)
	if player.Character then
		task.spawn(placeCharacterAtYamenIfOutOfBounds, player, player.Character)
		CollisionGroupService.normalizeCharacter(player, player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player: Player)
	lastUnstuckAt[player.UserId] = nil
	CollisionGroupService.releasePlayerSlot(player)
end)

-- 1 Hz Void-Fall Safety Net: rescues any courier if they ever drop below Y = -8.0 studs
task.spawn(function()
	while true do
		task.wait(1.0)
		for _, player in Players:GetPlayers() do
			local char = player.Character
			local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
			if root and root.Position.Y < -8.0 then
				root.AssemblyLinearVelocity = Vector3.zero
				root.CFrame = CFrame.lookAt(YAMEN_SPAWN_POS, YAMEN_LOOK_TARGET)
			end
		end
	end
end)

print(
	string.format(
		"[WalledCityExpress Server] Phase 6 Global Launch Ready — Gate M6 (%d Lots, 250ms LagComp, LiveOps MessagingService Tuner, ProfileStore Locks & Zero-RNG Shop).",
		#ZonesConfig.lots
	)
)
