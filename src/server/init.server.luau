--!strict
-- Walled City Express (城寨快遞) — Server Bootstrap (Phase 1 Core Loop & Greybox Traversal)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local ZonesConfig = require(Shared:WaitForChild("Config"):WaitForChild("ZonesConfig"))
local DeliveryConfig = require(Shared:WaitForChild("Config"):WaitForChild("DeliveryConfig"))
local NavGraphPathfinder = require(Shared:WaitForChild("NavGraphPathfinder"))

local CollisionGroupService = require(script:WaitForChild("CollisionGroupService"))
local OrderManager = require(script:WaitForChild("OrderManager"))

CollisionGroupService.init()

-- Expose live session state attributes on ReplicatedStorage
ReplicatedStorage:SetAttribute("MatchMode", "TurfScrambleFFA")
ReplicatedStorage:SetAttribute("IsRaining", true)
ReplicatedStorage:SetAttribute("DiurnalWeatherLabel", "黃昏 · 暴雨 | DUSK · RAIN")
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

OrderManager.init(remotesFolder)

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

-- 1 Hz Shift Countdown & Rotating Weather / Rush Street Loop
local RUSH_STREETS = {
	"光明街 · KWONG MING RUSH",
	"龍津道 · LUNG TSUN RUSH",
	"大井街 · GREAT WELL RUSH",
	"西城路 · WEST CITY RUSH",
}

task.spawn(function()
	local remaining = DeliveryConfig.shiftSecs
	local rushIdx = 1
	while true do
		task.wait(1)
		remaining -= 1
		if remaining < 0 then
			remaining = DeliveryConfig.shiftSecs
			-- Toggle between Monsoon Dusk and Clear Neon Night each shift cycle
			local raining = not (ReplicatedStorage:GetAttribute("IsRaining") == true)
			ReplicatedStorage:SetAttribute("IsRaining", raining)
			ReplicatedStorage:SetAttribute(
				"DiurnalWeatherLabel",
				if raining then "黃昏 · 暴雨 | DUSK · RAIN" else "深夜 · 霓虹 | NIGHT · CLEAR"
			)
		end
		if remaining > 0 and remaining % 60 == 0 then
			rushIdx = (rushIdx % #RUSH_STREETS) + 1
			ReplicatedStorage:SetAttribute("RushStreetLabel", RUSH_STREETS[rushIdx])
		end
		ReplicatedStorage:SetAttribute("ShiftRemainingSecs", remaining)
	end
end)

print(
	string.format(
		"[WalledCityExpress Server] Phase 1 Ready (%d Lots, 48 Shops, 36 Roof Portals, Scale=%.1f st/m).",
		#ZonesConfig.lots,
		Constants.STUDS_PER_METER
	)
)
