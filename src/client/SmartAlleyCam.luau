--!strict
-- Phase 1B Smart Alley Camera, Narrow-Canyon Offset Framing & Safe Unstuck Controller
-- Uses RespectCanCollide = true against CollisionShell so non-colliding signs/Super-Meshes
-- never yank the camera inside 6.0-stud Tier-3 Walled City slits.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local SmartAlleyCam = {}

local BASE_FOV = 70
local SPRINT_FOV = 78
local OPEN_OFFSET = Vector3.new(0, 0.45, 0)
local NARROW_ALLEY_OFFSET = Vector3.new(0.75, 1.35, 0)

function SmartAlleyCam.init()
	local localPlayer = Players.LocalPlayer
	localPlayer.CameraMaxZoomDistance = 18
	localPlayer.CameraMinZoomDistance = 5.5

	local camera = workspace.CurrentCamera
	if camera then
		camera.FieldOfView = BASE_FOV
	end

	local rayParams = RaycastParams.new()
	rayParams.RespectCanCollide = true
	rayParams.IgnoreWater = true
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	local function bindCollisionShell(shell: Instance)
		rayParams.FilterType = Enum.RaycastFilterType.Include
		rayParams.FilterDescendantsInstances = { shell }
	end
	local existingShell = workspace:FindFirstChild("CollisionShell")
	if existingShell then
		bindCollisionShell(existingShell)
	else
		task.spawn(function()
			local streamedShell = workspace:WaitForChild("CollisionShell", 15)
			if streamedShell then
				bindCollisionShell(streamedShell)
			end
		end)
	end

	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local sprintRemote = remotes:WaitForChild("SetSprinting") :: RemoteEvent
	local unstuckRemote = remotes:WaitForChild("RequestUnstuck") :: RemoteEvent

	local isSprinting = false
	local function setSprint(active: boolean)
		if isSprinting == active then
			return
		end
		isSprinting = active
		sprintRemote:FireServer(active)
		local cam = workspace.CurrentCamera
		if cam then
			TweenService:Create(cam, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				FieldOfView = if active then SPRINT_FOV else BASE_FOV,
			}):Play()
		end
	end

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then
			return
		end
		if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.ButtonL3 then
			setSprint(true)
		end
	end)

	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.ButtonL3 then
			setSprint(false)
		end
	end)

	-- Smooth narrow-canyon shoulder elevation + mobile auto-sprint
	RunService.RenderStepped:Connect(function(dt: number)
		local char = localPlayer.Character
		local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
		local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
		if not hum or not root then
			return
		end

		if UserInputService.TouchEnabled then
			setSprint(hum.MoveDirection.Magnitude > 0.8)
		end

		-- Probe lateral clearance to detect tight Tier-2 / Tier-3 alleys (< 9.5 studs)
		local rightVec = root.CFrame.RightVector * 4.8
		local hitRight = workspace:Raycast(root.Position, rightVec, rayParams)
		local hitLeft = workspace:Raycast(root.Position, -rightVec, rayParams)
		local inTightAlley = (hitRight ~= nil and hitLeft ~= nil)
		local targetOffset = if inTightAlley then NARROW_ALLEY_OFFSET else OPEN_OFFSET
		hum.CameraOffset = hum.CameraOffset:Lerp(targetOffset, math.clamp(dt * 6.5, 0, 1))
	end)

	-- Override Reset Button -> Safe Alley Unstuck Teleport (preserves cash & streak)
	local unstuckBindable = Instance.new("BindableEvent")
	unstuckBindable.Event:Connect(function()
		unstuckRemote:FireServer()
	end)

	task.spawn(function()
		for _ = 1, 12 do
			local ok = pcall(function()
				StarterGui:SetCore("ResetButtonCallback", unstuckBindable)
			end)
			if ok then
				break
			end
			task.wait(0.5)
		end
	end)
end

return table.freeze(SmartAlleyCam)
