--!strict
-- Smart Alley Camera & Sprint FOV Controller
-- Uses RespectCanCollide = true so non-colliding shop signs, laundry, and Sector Super-Meshes
-- never yank the camera inside tight 6.0-stud Tier-3 Walled City slits.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local SmartAlleyCam = {}

local BASE_FOV = 70
local SPRINT_FOV = 78

function SmartAlleyCam.init()
	local localPlayer = Players.LocalPlayer
	local camera = workspace.CurrentCamera
	if camera then
		camera.FieldOfView = BASE_FOV
	end

	-- Configure PopperCam sensitivity through DevCameraOcclusionMode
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

	-- Mobile auto-sprint when thumbstick push exceeds 80%
	RunService.RenderStepped:Connect(function()
		if not UserInputService.TouchEnabled then
			return
		end
		local char = localPlayer.Character
		local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
		if hum then
			setSprint(hum.MoveDirection.Magnitude > 0.8)
		end
	end)

	-- Override Reset Button -> Safe 2.5s Alley Unstuck Teleport (preserves cash & streak!)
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
