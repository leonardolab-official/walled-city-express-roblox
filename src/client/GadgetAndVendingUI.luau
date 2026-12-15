--!strict
-- Tasks P3.1 & P3.2 Client UI — Held Gadget `[R]` Signbox, 6s Cyan Prank Immunity Shield Pill
-- & Auto-Sliding Amber `#ffc56a` `[1]..[4]` Cash Vending Quick-Buy Strip (<= 11.5 studs from 6 cabinets)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))
local NavMarkersConfig = require(Shared:WaitForChild("Config"):WaitForChild("NavMarkersConfig"))

local HKNeonTheme = require(script.Parent:WaitForChild("HKNeonTheme"))

local GadgetAndVendingUI = {}

local VENDING_PROXIMITY_STUDS = 11.5

function GadgetAndVendingUI.init(parentGui: ScreenGui)
	local UI = Constants.UI
	local localPlayer = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local buyVendingRemote = remotes:WaitForChild("BuyVendingGadget") :: RemoteEvent
	local useGadgetRemote = remotes:WaitForChild("UseGadget") :: RemoteEvent
	local syncVendingMenuRemote = remotes:WaitForChild("SyncVendingMenu") :: RemoteEvent

	local vendingCenters: { Vector3 } = {}
	for _, vm in (NavMarkersConfig.vendingMachines :: { any }) do
		table.insert(vendingCenters, Vector3.new(vm.xSt, vm.ySt + 3.0, vm.zSt))
	end

	-- 1. Held Gadget `[R]` / Mobile `⚡` Button (Right Thumb Arc, above Courier Bell `[Q]`)
	local gadgetBox = HKNeonTheme.createSignbox(
		"HeldGadgetButton",
		UDim2.fromOffset(146, 40),
		UDim2.new(1, -196, 1, -72),
		Vector2.new(1, 1),
		"Jade",
		parentGui
	)
	gadgetBox.Visible = false

	local gadgetBtn = Instance.new("TextButton")
	gadgetBtn.Size = UDim2.fromScale(1, 1)
	gadgetBtn.BackgroundTransparency = 1
	gadgetBtn.Font = Enum.Font.GothamBold
	gadgetBtn.TextSize = 12
	gadgetBtn.TextColor3 = UI.JadeTube
	gadgetBtn.Text = "⚡ 道具 [R]"
	gadgetBtn.Parent = gadgetBox

	-- 2. Active Buff & 6.0s Cyan `"Grumpy Focus"` Prank Immunity Shield Pill
	local buffBox = HKNeonTheme.createSignbox(
		"PrankShieldAndBuffPill",
		UDim2.fromOffset(252, 28),
		UDim2.fromOffset(16, 272),
		Vector2.new(0, 0),
		"Jade",
		parentGui
	)
	buffBox.Visible = false

	local buffStroke = buffBox:FindFirstChild("NeonOuterBloom") :: UIStroke?
	local buffLabel = Instance.new("TextLabel")
	buffLabel.Size = UDim2.new(1, -12, 1, 0)
	buffLabel.Position = UDim2.fromOffset(6, 0)
	buffLabel.BackgroundTransparency = 1
	buffLabel.Font = Enum.Font.GothamBold
	buffLabel.TextSize = 12
	buffLabel.TextXAlignment = Enum.TextXAlignment.Left
	buffLabel.TextColor3 = Color3.fromHex("#4ef2ff")
	buffLabel.Text = ""
	buffLabel.Parent = buffBox

	-- 3. Auto-Sliding Amber `#ffc56a` Quick-Buy Vending Strip (`[1]..[4]`)
	local vendingStrip = HKNeonTheme.createSignbox(
		"VendingQuickBuyStrip",
		UDim2.fromOffset(512, 58),
		UDim2.new(0.5, 0, 1, -146),
		Vector2.new(0.5, 1),
		"Amber",
		parentGui
	)
	vendingStrip.Visible = false

	local stripKicker = Instance.new("TextLabel")
	stripKicker.Size = UDim2.new(1, -16, 0, 14)
	stripKicker.Position = UDim2.fromOffset(8, 3)
	stripKicker.BackgroundTransparency = 1
	stripKicker.Font = Enum.Font.GothamBold
	stripKicker.TextSize = 11
	stripKicker.TextXAlignment = Enum.TextXAlignment.Left
	stripKicker.TextColor3 = UI.BrassKicker
	stripKicker.Text = "⚡ 城寨汽水道具機 · QUICK-BUY VENDING [1-4]"
	stripKicker.Parent = vendingStrip

	local slotButtons: { TextButton } = {}
	local currentMenu: { Types.VendingItemSpecDTO } = {}

	local function triggerVendingBuy(slotIdx: number)
		local wheel = parentGui:FindFirstChild("HKNeonCalloutWheel")
		if wheel and wheel:IsA("GuiObject") and wheel.Visible then
			return
		end
		if vendingStrip.Visible and slotIdx >= 1 and slotIdx <= #currentMenu then
			buyVendingRemote:FireServer(slotIdx)
			HKNeonTheme.playStarterFlicker(vendingStrip)
		end
	end

	for i = 1, 4 do
		local btn = Instance.new("TextButton")
		btn.Name = `VendingSlot_{i}`
		btn.Size = UDim2.fromOffset(118, 34)
		btn.Position = UDim2.fromOffset(8 + (i - 1) * 125, 19)
		btn.BackgroundColor3 = UI.IronPrompt
		btn.BorderSizePixel = 0
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 11
		btn.TextColor3 = UI.AmberTube
		btn.Text = `[{i}] 道具`
		btn.Parent = vendingStrip

		local st = Instance.new("UIStroke")
		st.Color = UI.IronSlipBorder
		st.Thickness = 1.2
		st.Parent = btn

		btn.Activated:Connect(function()
			triggerVendingBuy(i)
		end)
		table.insert(slotButtons, btn)
	end

	local function refreshMenuLabels()
		local cash = tonumber(localPlayer:GetAttribute("PurseCash")) or 0
		for i = 1, 4 do
			local spec = currentMenu[i]
			local btn = slotButtons[i]
			if spec then
				btn.Visible = true
				btn.Text = `[{i}] {spec.titleZh} ${spec.price}`
				btn.TextColor3 = if cash >= spec.price then UI.AmberTube else UI.IronDivider
			else
				btn.Visible = false
			end
		end
	end

	syncVendingMenuRemote.OnClientEvent:Connect(function(menu: { Types.VendingItemSpecDTO })
		currentMenu = menu
		refreshMenuLabels()
	end)

	localPlayer:GetAttributeChangedSignal("PurseCash"):Connect(refreshMenuLabels)

	local function refreshHeldGadget()
		local heldZh = localPlayer:GetAttribute("HeldGadgetZh")
		if typeof(heldZh) == "string" and #heldZh > 0 then
			local rearTag = if localPlayer:GetAttribute("TandemRole") == "REAR_ANCHOR" then "後佈 " else ""
			gadgetBtn.Text = `⚡ {rearTag}{heldZh} [R]`
			if not gadgetBox.Visible then
				gadgetBox.Visible = true
				HKNeonTheme.playStarterFlicker(gadgetBox)
			end
		else
			gadgetBox.Visible = false
		end
	end

	localPlayer:GetAttributeChangedSignal("HeldGadgetZh"):Connect(refreshHeldGadget)
	localPlayer:GetAttributeChangedSignal("TandemRole"):Connect(refreshHeldGadget)

	gadgetBtn.Activated:Connect(function()
		useGadgetRemote:FireServer()
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then
			return
		end
		if input.KeyCode == Enum.KeyCode.R or input.KeyCode == Enum.KeyCode.ButtonL1 then
			useGadgetRemote:FireServer()
		elseif input.KeyCode == Enum.KeyCode.One then
			triggerVendingBuy(1)
		elseif input.KeyCode == Enum.KeyCode.Two then
			triggerVendingBuy(2)
		elseif input.KeyCode == Enum.KeyCode.Three then
			triggerVendingBuy(3)
		elseif input.KeyCode == Enum.KeyCode.Four then
			triggerVendingBuy(4)
		end
	end)

	-- 5 Hz Vending Machine Proximity & Buff Countdown Loop
	local accum = 0
	RunService.Heartbeat:Connect(function(dt: number)
		accum += dt
		if accum < 0.2 then
			return
		end
		accum = 0

		local nowSrv = workspace:GetServerTimeNow()
		local shieldRem = (tonumber(localPlayer:GetAttribute("PrankShieldUntil")) or 0) - nowSrv
		local glovesRem = (tonumber(localPlayer:GetAttribute("GripGlovesUntil")) or 0) - nowSrv
		local ponchoRem = (tonumber(localPlayer:GetAttribute("RainPonchoUntil")) or 0) - nowSrv

		local tags: { string } = {}
		if shieldRem > 0 then
			table.insert(tags, string.format("🛡️免整蠱 %.1fs", shieldRem))
		end
		if glovesRem > 0 then
			table.insert(tags, string.format("🧤防滑 %ds", math.ceil(glovesRem)))
		end
		if ponchoRem > 0 then
			table.insert(tags, string.format("🧥雨衣 %ds", math.ceil(ponchoRem)))
		end

		if #tags > 0 then
			buffBox.Visible = true
			buffLabel.Text = table.concat(tags, " · ")
			local col = if shieldRem > 0 then Color3.fromHex("#4ef2ff") else UI.JadeTube
			buffLabel.TextColor3 = col
			if buffStroke then
				buffStroke.Color = col
			end
		else
			buffBox.Visible = false
		end

		local char = localPlayer.Character
		local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
		local shouldShowStrip = false
		if
			root
			and localPlayer:GetAttribute("HeldGadget") == nil
			and ReplicatedStorage:GetAttribute("MatchPhase") == "ACTIVE_SHIFT"
			and #currentMenu > 0
		then
			for _, vPos in vendingCenters do
				if (root.Position - vPos).Magnitude <= VENDING_PROXIMITY_STUDS then
					shouldShowStrip = true
					break
				end
			end
		end

		if shouldShowStrip ~= vendingStrip.Visible then
			vendingStrip.Visible = shouldShowStrip
			if shouldShowStrip then
				refreshMenuLabels()
				HKNeonTheme.playStarterFlicker(vendingStrip)
			end
		end
	end)
end

return table.freeze(GadgetAndVendingUI)
