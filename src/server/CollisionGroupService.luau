--!strict
-- 19-Group PhysicsService Collision Matrix & R15 Courier Hitbox Normalizer
-- Enforces zero runner-to-runner doorway blocking, zero self-prank hits, and friendly-fire immunity.

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Constants = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Constants"))

local CollisionGroupService = {}

local allocatedSlots: { [number]: number } = {} -- [userId] = slotIndex (1..8)
local slotOccupied: { [number]: boolean } = {}

local function safeRegisterGroup(groupName: string)
	local ok, registered = pcall(function()
		return PhysicsService:IsCollisionGroupRegistered(groupName)
	end)
	if ok and not registered then
		pcall(function()
			PhysicsService:RegisterCollisionGroup(groupName)
		end)
	end
end

function CollisionGroupService.init()
	safeRegisterGroup(Constants.COLLISION_GROUP_SHELL)
	safeRegisterGroup(Constants.COLLISION_GROUP_CROWD)
	safeRegisterGroup(Constants.COLLISION_GROUP_PARCEL)

	for i = 1, Constants.MAX_RUNNER_SLOTS do
		safeRegisterGroup(`Runner_{i}`)
		safeRegisterGroup(`Hazard_{i}`)
	end

	-- Configure Runner_1..8 & Hazard_1..8 rules
	for i = 1, Constants.MAX_RUNNER_SLOTS do
		local rGroup = `Runner_{i}`
		local hGroup = `Hazard_{i}`

		-- Runners collide with BeveledShell & Default world, NEVER with other Runners or CrowdVisual
		PhysicsService:CollisionGroupSetCollidable(rGroup, Constants.COLLISION_GROUP_SHELL, true)
		PhysicsService:CollisionGroupSetCollidable(rGroup, Constants.COLLISION_GROUP_CROWD, false)

		-- Owner never hits their own deployed prank hazard
		PhysicsService:CollisionGroupSetCollidable(rGroup, hGroup, false)

		for j = 1, Constants.MAX_RUNNER_SLOTS do
			PhysicsService:CollisionGroupSetCollidable(rGroup, `Runner_{j}`, false)
			if i ~= j then
				-- Default FFA rule: rival hazards collide; reconfigured dynamically in 4v4 / Co-Op
				PhysicsService:CollisionGroupSetCollidable(rGroup, `Hazard_{j}`, true)
			end
		end
	end

	-- Tag all parts inside Workspace.CollisionShell with BeveledShell
	local shellFolder = workspace:FindFirstChild("CollisionShell")
	if shellFolder then
		for _, desc in shellFolder:GetDescendants() do
			if desc:IsA("BasePart") then
				desc.CollisionGroup = Constants.COLLISION_GROUP_SHELL
			end
		end
	end
end

function CollisionGroupService.updateTeamFriendlyFire(mode: string)
	local playersBySlot: { [number]: Player } = {}
	for _, player in Players:GetPlayers() do
		local slot = allocatedSlots[player.UserId]
		if slot then
			playersBySlot[slot] = player
		end
	end

	for i = 1, Constants.MAX_RUNNER_SLOTS do
		for j = 1, Constants.MAX_RUNNER_SLOTS do
			if i == j then
				PhysicsService:CollisionGroupSetCollidable(`Runner_{i}`, `Hazard_{j}`, false)
			elseif mode == "CoOpKaiTakRush" then
				PhysicsService:CollisionGroupSetCollidable(`Runner_{i}`, `Hazard_{j}`, false)
			elseif mode == "SyndicateRelay4v4" then
				local pi = playersBySlot[i]
				local pj = playersBySlot[j]
				local sameTeam = (pi ~= nil and pj ~= nil and pi.Team ~= nil and pi.Team == pj.Team)
				PhysicsService:CollisionGroupSetCollidable(`Runner_{i}`, `Hazard_{j}`, not sameTeam)
			else
				PhysicsService:CollisionGroupSetCollidable(`Runner_{i}`, `Hazard_{j}`, true)
			end
		end
	end
end

function CollisionGroupService.assignPlayerSlot(player: Player): number
	local existing = allocatedSlots[player.UserId]
	if existing then
		return existing
	end
	for i = 1, Constants.MAX_RUNNER_SLOTS do
		if not slotOccupied[i] then
			slotOccupied[i] = true
			allocatedSlots[player.UserId] = i
			player:SetAttribute("RunnerSlot", i)
			return i
		end
	end
	return 1
end

function CollisionGroupService.releasePlayerSlot(player: Player)
	local slot = allocatedSlots[player.UserId]
	if slot then
		slotOccupied[slot] = nil
		allocatedSlots[player.UserId] = nil
	end
end

function CollisionGroupService.normalizeCharacter(player: Player, character: Model)
	local slot = CollisionGroupService.assignPlayerSlot(player)
	local rGroup = `Runner_{slot}`

	local humanoid = character:WaitForChild("Humanoid", 5) :: Humanoid?
	if humanoid then
		humanoid.WalkSpeed = Constants.WALK_SPEED_STUDS
		humanoid.JumpPower = 50
		humanoid.UseJumpPower = true
	end

	local function applyPartGroup(inst: Instance)
		if inst:IsA("BasePart") then
			inst.CollisionGroup = rGroup
		end
	end

	for _, desc in character:GetDescendants() do
		applyPartGroup(desc)
	end
	character.DescendantAdded:Connect(applyPartGroup)
end

return table.freeze(CollisionGroupService)
