--!strict
-- Walled City Express (城寨快遞) — Server Bootstrap (Phase 0 Greybox Ready)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local ZonesConfig = require(Shared:WaitForChild("Config"):WaitForChild("ZonesConfig"))
local DeliveryConfig = require(Shared:WaitForChild("Config"):WaitForChild("DeliveryConfig"))
local NavGraphPathfinder = require(Shared:WaitForChild("NavGraphPathfinder"))

local CollisionGroupService = require(script:WaitForChild("CollisionGroupService"))

CollisionGroupService.init()

-- Expose live Greybox session state attributes on ReplicatedStorage for HK Neon HUD preview
ReplicatedStorage:SetAttribute("MatchMode", "TurfScrambleFFA")
ReplicatedStorage:SetAttribute("DiurnalWeatherLabel", "黃昏 · 暴雨 | DUSK · RAIN")
ReplicatedStorage:SetAttribute("RushStreetLabel", "光明街 · KWONG MING RUSH")
ReplicatedStorage:SetAttribute("ShiftRemainingSecs", DeliveryConfig.shiftSecs)

-- RemoteEvent for client sprint & unstuck requests
local remotesFolder = Instance.new("Folder")
remotesFolder.Name = "Remotes"
remotesFolder.Parent = ReplicatedStorage

local sprintRemote = Instance.new("RemoteEvent")
sprintRemote.Name = "SetSprinting"
sprintRemote.Parent = remotesFolder

local unstuckRemote = Instance.new("RemoteEvent")
unstuckRemote.Name = "RequestUnstuck"
unstuckRemote.Parent = remotesFolder

local lastUnstuckAt: { [number]: number } = {}

sprintRemote.OnServerEvent:Connect(function(player: Player, isSprinting: unknown)
	if typeof(isSprinting) ~= "boolean" then
		return
	end
	local char = player.Character
	local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
	if hum then
		hum.WalkSpeed = if isSprinting then Constants.SPRINT_SPEED_STUDS else Constants.WALK_SPEED_STUDS
	end
end)

unstuckRemote.OnServerEvent:Connect(function(player: Player)
	local now = os.clock()
	if now - (lastUnstuckAt[player.UserId] or 0) < 3.0 then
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

-- 1 Hz Shift Clock Loop (loops cleanly in Greybox Sandbox mode)
task.spawn(function()
	local remaining = DeliveryConfig.shiftSecs
	while true do
		task.wait(1)
		remaining -= 1
		if remaining < 0 then
			remaining = DeliveryConfig.shiftSecs
		end
		ReplicatedStorage:SetAttribute("ShiftRemainingSecs", remaining)
	end
end)

print(
	string.format(
		"[WalledCityExpress Server] Booted Phase 0 Greybox (%d Lots across 12 Sectors, Scale=%.1f st/m).",
		#ZonesConfig.lots,
		Constants.STUDS_PER_METER
	)
)
