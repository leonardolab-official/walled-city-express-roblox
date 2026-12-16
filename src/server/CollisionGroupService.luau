--!strict
-- 19-Group PhysicsService Collision Matrix, R15 Hitbox Normalizer & Visual Parcel Carry Stack
-- Enforces uniform 5.2 x 2.0 x 1.2 stud courier envelope, zero runner-to-runner blocking,
-- zero self-prank hits, and renders carried 1987 HK parcel crates on the courier.

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))

local CollisionGroupService = {}

local allocatedSlots: { [number]: number } = {} -- [userId] = slotIndex (1..8)
local slotOccupied: { [number]: boolean } = {}

local TIER_COLORS: { [string]: Color3 } = {
	green = Constants.UI.JadeTube,
	yellow = Constants.UI.AmberTube,
	red = Constants.UI.VermilionTube,
	vip = Color3.fromHex("#ffe066"),
	tandem = Color3.fromHex("#4ef2ff"),
}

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

local function safeSetCollidable(groupA: string, groupB: string, collidable: boolean)
	pcall(function()
		PhysicsService:CollisionGroupSetCollidable(groupA, groupB, collidable)
	end)
end

function CollisionGroupService.init()
	safeRegisterGroup(Constants.COLLISION_GROUP_SHELL)
	safeRegisterGroup(Constants.COLLISION_GROUP_CROWD)
	safeRegisterGroup(Constants.COLLISION_GROUP_PARCEL)

	for i = 1, Constants.MAX_RUNNER_SLOTS do
		safeRegisterGroup(`Runner_{i}`)
		safeRegisterGroup(`Hazard_{i}`)
	end

	for i = 1, Constants.MAX_RUNNER_SLOTS do
		local rGroup = `Runner_{i}`
		local hGroup = `Hazard_{i}`

		safeSetCollidable(rGroup, Constants.COLLISION_GROUP_SHELL, true)
		safeSetCollidable(rGroup, Constants.COLLISION_GROUP_CROWD, false)
		safeSetCollidable(rGroup, Constants.COLLISION_GROUP_PARCEL, false)
		safeSetCollidable(rGroup, hGroup, false)

		for j = 1, Constants.MAX_RUNNER_SLOTS do
			safeSetCollidable(rGroup, `Runner_{j}`, false)
			if i ~= j then
				safeSetCollidable(rGroup, `Hazard_{j}`, true)
			end
		end
	end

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
				safeSetCollidable(`Runner_{i}`, `Hazard_{j}`, false)
			elseif mode == "CoOpKaiTakRush" then
				safeSetCollidable(`Runner_{i}`, `Hazard_{j}`, false)
			elseif mode == "SyndicateRelay4v4" then
				local pi = playersBySlot[i]
				local pj = playersBySlot[j]
				local sameTeam = (pi ~= nil and pj ~= nil and pi.Team ~= nil and pi.Team == pj.Team)
				safeSetCollidable(`Runner_{i}`, `Hazard_{j}`, not sameTeam)
			else
				safeSetCollidable(`Runner_{i}`, `Hazard_{j}`, true)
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

-- Normalizes UGC R15 avatar dimensions to fair 5.2 x 2.0 x 1.2 stud Walled City alley clearance
function CollisionGroupService.normalizeCharacter(player: Player, character: Model)
	local slot = CollisionGroupService.assignPlayerSlot(player)
	local rGroup = `Runner_{slot}`

	local humanoid = (character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 5)) :: Humanoid?
	if character.Parent == nil then
		return
	end
	if humanoid then
		humanoid.WalkSpeed = Constants.WALK_SPEED_STUDS
		humanoid.JumpPower = 50
		humanoid.UseJumpPower = true

		-- Clamp R15 scale values so all couriers fit 6.0-stud Tier-3 slits identically
		for _, scaleName in { "BodyHeightScale", "BodyWidthScale", "BodyDepthScale", "HeadScale" } do
			local scaleVal = humanoid:FindFirstChild(scaleName)
			if scaleVal and scaleVal:IsA("NumberValue") then
				scaleVal.Value = 1.0
			end
		end
	end

	local rootPart = character:FindFirstChild("HumanoidRootPart") or character:WaitForChild("HumanoidRootPart", 5)
	if character.Parent == nil then
		return
	end
	if rootPart and rootPart:IsA("BasePart") then
		rootPart.Size = Vector3.new(2.0, 2.0, 1.0)
	end

	local function applyPartGroup(inst: Instance)
		if inst:IsA("BasePart") and inst.CollisionGroup ~= Constants.COLLISION_GROUP_PARCEL then
			inst.CollisionGroup = rGroup
		end
	end

	for _, desc in character:GetDescendants() do
		applyPartGroup(desc)
	end
	character.DescendantAdded:Connect(applyPartGroup)
end

-- Attaches lightweight zero-collision 3D parcel boxes onto the courier's back/arms
function CollisionGroupService.updateVisualCarryStack(character: Model?, activeOrders: { Types.ActiveOrderDTO })
	if not character or character.Parent == nil then
		return
	end
	local oldStack = character:FindFirstChild("CarryStackVisual")
	if oldStack then
		oldStack:Destroy()
	end
	if #activeOrders == 0 then
		return
	end

	local upperTorso = (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso") or character:FindFirstChild("HumanoidRootPart")) :: BasePart?
	if not upperTorso then
		return
	end

	local folder = Instance.new("Folder")
	folder.Name = "CarryStackVisual"
	folder.Parent = character

	local yOffset = -0.2
	for idx, order in activeOrders do
		local crateHeight = if order.slotsRequired >= 2 then 1.45 else 0.95
		local parcel = Instance.new("Part")
		parcel.Name = `ParcelVisual_{idx}`
		parcel.Size = Vector3.new(1.55, crateHeight, 1.25)
		parcel.Color = Color3.fromHex("#8a6848")
		parcel.Material = Enum.Material.Wood
		parcel.CollisionGroup = Constants.COLLISION_GROUP_PARCEL
		parcel.CanCollide = false
		parcel.CanQuery = false
		parcel.CanTouch = false
		parcel.Massless = true
		parcel.CastShadow = false
		parcel.CFrame = upperTorso.CFrame * CFrame.new(0, yOffset + crateHeight * 0.5, 1.15)
		parcel.Parent = folder

		-- Tier-colored HK neon twine / seal strip around the parcel
		local band = Instance.new("SelectionBox")
		band.LineThickness = 0.035
		band.Color3 = TIER_COLORS[order.tier] or Constants.UI.JadeTube
		band.SurfaceColor3 = band.Color3
		band.SurfaceTransparency = 0.85
		band.Adornee = parcel
		band.Parent = parcel

		local weld = Instance.new("WeldConstraint")
		weld.Part0 = upperTorso
		weld.Part1 = parcel
		weld.Parent = parcel

		yOffset += crateHeight + 0.08
	end
end

return table.freeze(CollisionGroupService)
