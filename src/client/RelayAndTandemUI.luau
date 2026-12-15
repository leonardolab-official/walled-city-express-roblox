--!strict
-- Task P3.3 Client UI — 28-Stud Parabolic Parcel Lob `[G]` + Trajectory Ring,
-- 6-Stud Shared Monsoon Umbrella `[U]` + Cyan Slipstream Ground Ring & Heavy Tandem Sync Sprint Bar

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))

local HKNeonTheme = require(script.Parent:WaitForChild("HKNeonTheme"))

local RelayAndTandemUI = {}

local latestOrders: { Types.ActiveOrderDTO } = {}

function RelayAndTandemUI.setActiveOrders(orders: { Types.ActiveOrderDTO })
	latestOrders = orders
end

local function canLobTopOrder(): boolean
	if #latestOrders == 0 then
		return false
	end
	local top = latestOrders[#latestOrders]
	return top ~= nil and top.isTandem ~= true
end

local function getFreeSlots(): number
	local used = 0
	for _, ord in latestOrders do
		used += ord.slotsRequired
	end
	return math.max(0, Constants.MAX_PARCEL_SLOTS - used)
end

function RelayAndTandemUI.init(parentGui: ScreenGui)
	local UI = Constants.UI
	local localPlayer = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local throwRelayRemote = remotes:WaitForChild("ThrowRelayParcel") :: RemoteEvent
	local toggleUmbrellaRemote = remotes:WaitForChild("ToggleUmbrella") :: RemoteEvent
	local tandemSyncRemote = remotes:WaitForChild("TandemSyncSprint") :: RemoteEvent

	-- 1. Lob Parcel `[G]` Button (Right Thumb Arc, beside Bell `[Q]`)
	local lobBox = HKNeonTheme.createSignbox(
		"RelayLobButton",
		UDim2.fromOffset(112, 40),
		UDim2.new(1, -316, 1, -24),
		Vector2.new(1, 1),
		"Jade",
		parentGui
	)
	lobBox.Visible = false

	local lobBtn = Instance.new("TextButton")
	lobBtn.Size = UDim2.fromScale(1, 1)
	lobBtn.BackgroundTransparency = 1
	lobBtn.Font = Enum.Font.GothamBold
	lobBtn.TextSize = 13
	lobBtn.TextColor3 = UI.JadeTube
	lobBtn.Text = "📦 拋接 [G]"
	lobBtn.Parent = lobBox

	-- 2. Shared Monsoon Umbrella `[U]` Button (visible during Monsoon Rain shifts)
	local umbBox = HKNeonTheme.createSignbox(
		"SharedUmbrellaButton",
		UDim2.fromOffset(112, 36),
		UDim2.new(1, -316, 1, -72),
		Vector2.new(1, 1),
		"Amber",
		parentGui
	)
	umbBox.Visible = false

	local umbBtn = Instance.new("TextButton")
	umbBtn.Size = UDim2.fromScale(1, 1)
	umbBtn.BackgroundTransparency = 1
	umbBtn.Font = Enum.Font.GothamBold
	umbBtn.TextSize = 12
	umbBtn.TextColor3 = Color3.fromHex("#4ef2ff")
	umbBtn.Text = "☂️ 擔遮 [U]"
	umbBtn.Parent = umbBox

	-- 3. Heavy Tandem (`👥`) Role & `+20%` Sync Sprint Cadence Plate
	local tandemBox = HKNeonTheme.createSignbox(
		"HeavyTandemBanner",
		UDim2.fromOffset(296, 40),
		UDim2.new(0.5, 0, 0, 92),
		Vector2.new(0.5, 0),
		"Jade",
		parentGui
	)
	tandemBox.Visible = false

	local tandemBtn = Instance.new("TextButton")
	tandemBtn.Size = UDim2.fromScale(1, 1)
	tandemBtn.BackgroundTransparency = 1
	tandemBtn.Font = Enum.Font.GothamBold
	tandemBtn.TextSize = 12
	tandemBtn.TextColor3 = Color3.fromHex("#4ef2ff")
	tandemBtn.Text = "👥 雙人擔挑 · 齊步衝 [T]"
	tandemBtn.Parent = tandemBox

	-- 4. 3D Trajectory Landing Preview Ring (while holding `[G]`) & 6-Stud Shared Umbrella Ring
	local aimRing = Instance.new("Part")
	aimRing.Name = "LocalLobLandingRing"
	aimRing.Shape = Enum.PartType.Cylinder
	aimRing.Size = Vector3.new(0.15, 5.2, 5.2)
	aimRing.Anchored = true
	aimRing.CanCollide = false
	aimRing.CanQuery = false
	aimRing.CanTouch = false
	aimRing.CastShadow = false
	aimRing.Material = Enum.Material.Neon
	aimRing.Color = UI.JadeTube
	aimRing.Transparency = 1.0
	aimRing.Parent = workspace

	local umbrellaRing = Instance.new("Part")
	umbrellaRing.Name = "LocalSharedUmbrellaCone"
	umbrellaRing.Shape = Enum.PartType.Cylinder
	umbrellaRing.Size = Vector3.new(0.10, Constants.SHARED_UMBRELLA_RADIUS_STUDS * 2, Constants.SHARED_UMBRELLA_RADIUS_STUDS * 2)
	umbrellaRing.Anchored = true
	umbrellaRing.CanCollide = false
	umbrellaRing.CanQuery = false
	umbrellaRing.CanTouch = false
	umbrellaRing.CastShadow = false
	umbrellaRing.Material = Enum.Material.Neon
	umbrellaRing.Color = Color3.fromHex("#4ef2ff")
	umbrellaRing.Transparency = 1.0
	umbrellaRing.Parent = workspace

	local isAimingLob = false

	local function computeAimVector(): Vector3
		local cam = workspace.CurrentCamera
		local char = localPlayer.Character
		local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
		if cam then
			local lv = cam.CFrame.LookVector
			return Vector3.new(lv.X, math.clamp(lv.Y + 0.12, -0.20, 0.42), lv.Z).Unit
		elseif root then
			return root.CFrame.LookVector
		end
		return Vector3.zAxis
	end

	local function fireLob()
		isAimingLob = false
		aimRing.Transparency = 1.0
		if canLobTopOrder() then
			throwRelayRemote:FireServer(computeAimVector())
			HKNeonTheme.playStarterFlicker(lobBox)
		end
	end

	lobBtn.MouseButton1Down:Connect(function()
		if canLobTopOrder() then
			isAimingLob = true
		end
	end)
	lobBtn.MouseButton1Up:Connect(fireLob)

	umbBtn.Activated:Connect(function()
		toggleUmbrellaRemote:FireServer()
		HKNeonTheme.playStarterFlicker(umbBox)
	end)

	tandemBtn.Activated:Connect(function()
		tandemSyncRemote:FireServer()
		HKNeonTheme.playStarterFlicker(tandemBox)
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then
			return
		end
		if input.KeyCode == Enum.KeyCode.G or input.KeyCode == Enum.KeyCode.ButtonR1 then
			if canLobTopOrder() then
				isAimingLob = true
			end
		elseif input.KeyCode == Enum.KeyCode.U then
			toggleUmbrellaRemote:FireServer()
		elseif input.KeyCode == Enum.KeyCode.T then
			tandemSyncRemote:FireServer()
		end
	end)

	UserInputService.InputEnded:Connect(function(input: InputObject)
		if (input.KeyCode == Enum.KeyCode.G or input.KeyCode == Enum.KeyCode.ButtonR1) and isAimingLob then
			fireLob()
		end
	end)

	RunService.RenderStepped:Connect(function()
		lobBox.Visible = canLobTopOrder()

		local isRaining = ReplicatedStorage:GetAttribute("IsRaining") == true
		local umbOpen = localPlayer:GetAttribute("UmbrellaOpen") == true
		local inDryCone = localPlayer:GetAttribute("InDryUmbrellaCone") == true
		local ponchoActive = workspace:GetServerTimeNow() < (tonumber(localPlayer:GetAttribute("RainPonchoUntil")) or 0)

		umbBox.Visible = isRaining and (getFreeSlots() >= 1 or umbOpen)
		umbBtn.Text = if umbOpen
			then "☂️ 收遮 [U]"
			elseif inDryCone then "☂️ 同遮避雨 +8%"
			else "☂️ 擔遮 [U]"

		local tRole = localPlayer:GetAttribute("TandemRole")
		if tRole == "SOLO_PIONEER" then
			tandemBox.Visible = true
			tandemBtn.Text = "👥 單人推重貨 (0.72x) · 等隊友按 [E] 合抬！"
		elseif tRole == "FRONT_PIONEER" then
			tandemBox.Visible = true
			tandemBtn.Text = "👥 前鋒領航 [Q]開路 · 齊步衝 +20% [T]"
		elseif tRole == "REAR_ANCHOR" then
			tandemBox.Visible = true
			tandemBtn.Text = "👥 後衛壓陣 [R]後置道具 · 齊步衝 +20% [T]"
		else
			tandemBox.Visible = false
		end

		local char = localPlayer.Character
		local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
		if not root then
			aimRing.Transparency = 1.0
			umbrellaRing.Transparency = 1.0
			return
		end

		if isAimingLob and canLobTopOrder() then
			local target = root.Position + computeAimVector() * Constants.PARCEL_THROW_MAX_STUDS
			aimRing.Transparency = 0.25
			aimRing.CFrame = CFrame.new(target.X, root.Position.Y - 2.4, target.Z) * CFrame.Angles(0, 0, math.rad(90))
		else
			aimRing.Transparency = 1.0
		end

		if umbOpen or ponchoActive or inDryCone then
			umbrellaRing.Transparency = 0.58
			umbrellaRing.CFrame = CFrame.new(root.Position.X, root.Position.Y - 2.75, root.Position.Z)
				* CFrame.Angles(0, 0, math.rad(90))
		else
			umbrellaRing.Transparency = 1.0
		end
	end)
end

return table.freeze(RelayAndTandemUI)
