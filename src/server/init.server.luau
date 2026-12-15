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
local TelemetryAndLocalizationService = require(script:WaitForChild("TelemetryAndLocalizationService"))
local MetaProgressionService = require(script:WaitForChild("MetaProgressionService"))
local OrderManager = require(script:WaitForChild("OrderManager"))
local RelayAndTandemService = require(script:WaitForChild("RelayAndTandemService"))
local GadgetAndPrankService = require(script:WaitForChild("GadgetAndPrankService"))
local WorldClockService = require(script:WaitForChild("WorldClockService"))
local MatchManager = require(script:WaitForChild("MatchManager"))

CollisionGroupService.init()

ReplicatedStorage:SetAttribute("MatchMode", "TurfScrambleFFA")
ReplicatedStorage:SetAttribute("MatchPhase", "VOTING")
ReplicatedStorage:SetAttribute("IsRaining", true)
ReplicatedStorage:SetAttribute("RainIntensity", 0.48)
ReplicatedStorage:SetAttribute("ClockHour", 18.5)
ReplicatedStorage:SetAttribute("WeatherState", "LightRain")
ReplicatedStorage:SetAttribute("DiurnalWeatherLabel", "黃昏 · 微雨 | DUSK · LIGHT RAIN")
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

TelemetryAndLocalizationService.init(remotesFolder)
MetaProgressionService.init(remotesFolder)
WorldClockService.init(remotesFolder)
OrderManager.init(remotesFolder)
RelayAndTandemService.init(remotesFolder)
GadgetAndPrankService.init(remotesFolder)
MatchManager.init(remotesFolder)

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
		"[WalledCityExpress Server] Phase 5 Closed Beta Ready (%d Lots, ProfileStore Session Locks, PolicyService Direct Shop, 10 Badges & LocalizationTable).",
		#ZonesConfig.lots
	)
)
