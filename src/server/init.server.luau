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

local function onPlayerAdded(player: Player)
	player:SetAttribute("PurseCash", 0)
	player:SetAttribute("StreakMultiplier", 1.0)
	player:SetAttribute("DeliveriesDone", 0)
	CollisionGroupService.assignPlayerSlot(player)

	player.CharacterAdded:Connect(function(character: Model)
		CollisionGroupService.normalizeCharacter(player, character)
	end)
	if player.Character then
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

print(
	string.format(
		"[WalledCityExpress Server] Phase 6 Global Launch Ready — Gate M6 (%d Lots, 250ms LagComp, LiveOps MessagingService Tuner, ProfileStore Locks & Zero-RNG Shop).",
		#ZonesConfig.lots
	)
)
