--!strict
-- Phase 3 Complete 6-Priority Single-Prompt Arbiter & Tactile HK Neon `#run-prompt` Signbox
-- Displays AT MOST 1 highest-priority action at any time to eliminate dense-alley mobile misfires:
--   Priority 1: Clutch Mid-Air Save (`0.9s`) / Catch Incoming Relay Parcel (`[E]` instant tap)
--   Priority 2: Deliver Active Order at Target Counter / Rooftop (`[F]` instant tap)
--   Priority 3: Intercept `★` Golden VIP (`> 1.5s`) / Scoop Ground-Dropped Parcel (`[E]` instant tap)
--   Priority 4: Claim Open Shop Order Slip (`[F]` 0.35s hold)
--   Priority 5: Join Heavy Tandem (`👥`) / Trigger Alley Sabotage Prop / Two-Man Wall-Boost (`[E]` instant tap)
--   Priority 6: Stairwell Ground <-> Rooftop Portal (`[E]` instant tap)

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local Types = require(Shared:WaitForChild("Types"))
local NavMarkersConfig = require(Shared:WaitForChild("Config"):WaitForChild("NavMarkersConfig"))

local HKNeonTheme = require(script.Parent:WaitForChild("HKNeonTheme"))

local PromptArbiter = {}

type ActionKind =
	"CATCH_PARCEL"
	| "DELIVER"
	| "SCOOP_OR_VIP"
	| "CLAIM"
	| "JOIN_TANDEM"
	| "SABOTAGE"
	| "WALL_BOOST"
	| "STAIR_ROOF"
	| "STAIR_GROUND"

type CandidateAction = {
	kind: ActionKind,
	priority: number,
	targetId: string,
	targetUserId: number?,
	labelText: string,
	keyCode: Enum.KeyCode,
	keyGlyph: string,
	holdDuration: number,
	style: HKNeonTheme.TubeStyle,
}

local CLAIM_HOLD_SECS = 0.35
local ACTIVATE_RADIUS_STUDS = 13.5
local CATCH_CONE_STUDS = 9.5 + Constants.PARCEL_CATCH_CONE_PADDING_STUDS

local SABOTAGE_NAMES_ZH: { [Types.SabotageKind]: string } = {
	RollingShutter = "拉閘封巷 · DROP SHUTTER",
	WashbasinStack = "踢翻紅膠盆 · KICK BASINS",
	CoreFuseBox = "拉電箱跳掣 · BLOW FUSE",
	CrookedSign = "扭歪路牌 · SPIN SIGN",
}

local worldSlips: { Types.WorldSlipDTO } = {}
local activeOrders: { Types.ActiveOrderDTO } = {}
local airborneParcels: { Types.AirborneOrDroppedParcelDTO } = {}
local sabotageStates: { Types.SabotageStateDTO } = {}

local currentAction: CandidateAction? = nil
local isHoldingKey = false
local holdElapsed = 0

function PromptArbiter.setWorldSlips(slips: { Types.WorldSlipDTO })
	worldSlips = slips
end

function PromptArbiter.setActiveOrders(orders: { Types.ActiveOrderDTO })
	activeOrders = orders
end

function PromptArbiter.setAirborneParcels(parcels: { Types.AirborneOrDroppedParcelDTO })
	airborneParcels = parcels
end

function PromptArbiter.setSabotageStates(states: { Types.SabotageStateDTO })
	sabotageStates = states
end

local function tierToTubeStyle(tier: Types.OrderTier): HKNeonTheme.TubeStyle
	if tier == "green" then
		return "Jade"
	elseif tier == "red" then
		return "Vermilion"
	else
		return "Amber"
	end
end

local function getUsedSlots(): number
	local used = 0
	for _, ord in activeOrders do
		used += ord.slotsRequired
	end
	return used
end

local function isFriendlyOwner(localPlayer: Player, ownerUserId: number): boolean
	if localPlayer.UserId == ownerUserId then
		return true
	end
	local mode = ReplicatedStorage:GetAttribute("MatchMode")
	if mode == "CoOpKaiTakRush" then
		return true
	end
	if mode == "SyndicateRelay4v4" then
		local ownerPlayer = Players:GetPlayerByUserId(ownerUserId)
		return ownerPlayer ~= nil and localPlayer.Team ~= nil and ownerPlayer.Team == localPlayer.Team
	end
	return false
end

local function evaluateBestAction(localPlayer: Player, myPos: Vector3): CandidateAction?
	local freeSlots = Constants.MAX_PARCEL_SLOTS - getUsedSlots()
	local nowSrv = workspace:GetServerTimeNow()
	local mode = tostring(ReplicatedStorage:GetAttribute("MatchMode") or "TurfScrambleFFA")

	-- Priority 1: Mid-Air Clutch Fumble Save (`0.9s`) or Relay Lob Catch (`[E]` instant tap)
	for _, pcl in airborneParcels do
		if
			(pcl.state == "FUMBLE_AIR" or pcl.state == "RELAY_LOB")
			and freeSlots >= pcl.order.slotsRequired
			and (pcl.currentPos - myPos).Magnitude <= CATCH_CONE_STUDS
		then
			local isClutch = pcl.state == "FUMBLE_AIR"
			return {
				kind = "CATCH_PARCEL",
				priority = 1,
				targetId = pcl.parcelId,
				labelText = if isClutch
					then `⚡半空救貨 · CLUTCH SAVE {pcl.order.titleZh}!`
					else `📦義氣接力 · CATCH {pcl.order.titleZh}!`,
				keyCode = Enum.KeyCode.E,
				keyGlyph = "E",
				holdDuration = 0,
				style = if isClutch then "Vermilion" else "Jade",
			}
		end
	end

	-- Priority 2: Deliver Active Order
	for _, ord in activeOrders do
		if (ord.dropoffPos - myPos).Magnitude <= ACTIVATE_RADIUS_STUDS then
			return {
				kind = "DELIVER",
				priority = 2,
				targetId = ord.orderId,
				labelText = `交貨 · DELIVER {ord.titleZh}`,
				keyCode = Enum.KeyCode.F,
				keyGlyph = "F",
				holdDuration = 0,
				style = "Jade",
			}
		end
	end

	-- Priority 3: Intercept `★` Golden VIP (> 1.5s on ground) or Scoop Own/Team Dropped Parcel
	for _, pcl in airborneParcels do
		if
			pcl.state == "GROUND_DROPPED"
			and freeSlots >= pcl.order.slotsRequired
			and (pcl.currentPos - myPos).Magnitude <= 12.5
		then
			local friendly = isFriendlyOwner(localPlayer, pcl.ownerUserId)
			local canStealVip = (pcl.order.tier == "vip")
				and (not friendly)
				and (nowSrv >= pcl.vipStealableAtServer)
				and (mode ~= "CoOpKaiTakRush")
			if friendly or canStealVip then
				return {
					kind = "SCOOP_OR_VIP",
					priority = 3,
					targetId = pcl.parcelId,
					labelText = if canStealVip
						then `★截劫御宴 · INTERCEPT {pcl.order.titleZh}!`
						else `執返包裹 · SCOOP {pcl.order.titleZh}`,
					keyCode = Enum.KeyCode.E,
					keyGlyph = "E",
					holdDuration = 0,
					style = if canStealVip then "Vermilion" else "Amber",
				}
			end
		end
	end

	-- Priority 4: Claim Open Shop Order Slip (0.35s hold)
	local bestSlip: Types.WorldSlipDTO? = nil
	local bestSlipD = ACTIVATE_RADIUS_STUDS
	for _, slip in worldSlips do
		local d = (slip.pickupPos - myPos).Magnitude
		if d <= bestSlipD then
			bestSlipD = d
			bestSlip = slip
		end
	end
	if bestSlip then
		return {
			kind = "CLAIM",
			priority = 4,
			targetId = bestSlip.orderId,
			labelText = `接單 · {bestSlip.titleZh} (${bestSlip.baseFare})`,
			keyCode = Enum.KeyCode.F,
			keyGlyph = "F",
			holdDuration = CLAIM_HOLD_SECS,
			style = tierToTubeStyle(bestSlip.tier),
		}
	end

	-- Priority 5A: Latch onto Nearby Solo Pioneer's Heavy Tandem Bamboo-Pole Crate (`👥`)
	if localPlayer:GetAttribute("TandemRole") == nil then
		for _, other in Players:GetPlayers() do
			if other ~= localPlayer and other:GetAttribute("TandemRole") == "SOLO_PIONEER" then
				local sameSide = (mode ~= "SyndicateRelay4v4")
					or (localPlayer.Team ~= nil and localPlayer.Team == other.Team)
				local oRoot = if other.Character
					then other.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
					else nil
				if sameSide and oRoot and (oRoot.Position - myPos).Magnitude <= 11.5 then
					return {
						kind = "JOIN_TANDEM",
						priority = 5,
						targetId = `TANDEM_{other.UserId}`,
						targetUserId = other.UserId,
						labelText = `👥合抬重貨 · JOIN {string.sub(other.DisplayName, 1, 8)} TANDEM`,
						keyCode = Enum.KeyCode.E,
						keyGlyph = "E",
						holdDuration = 0,
						style = "Jade",
					}
				end
			end
		end
	end

	-- Priority 5B: Free Environmental Alley Sabotage Prop (`[E]` in stride, disabled in Co-Op)
	if mode ~= "CoOpKaiTakRush" then
		for _, sab in sabotageStates do
			if nowSrv >= sab.cooldownUntilServer and (sab.position - myPos).Magnitude <= 12.0 then
				return {
					kind = "SABOTAGE",
					priority = 5,
					targetId = sab.sabotageId,
					labelText = SABOTAGE_NAMES_ZH[sab.kind] or "整蠱機關 · SABOTAGE",
					keyCode = Enum.KeyCode.E,
					keyGlyph = "E",
					holdDuration = 0,
					style = "Vermilion",
				}
			end
		end
	end

	-- Priority 5C: Two-Man Wall-Boost Shortcut Ledge (`[E]` at street level)
	if myPos.Y <= 9.0 then
		for _, wb in (NavMarkersConfig.wallBoosts :: { any }) do
			local anchor = Vector3.new(wb.xSt, myPos.Y, wb.zSt)
			if (anchor - myPos).Magnitude <= 11.5 then
				return {
					kind = "WALL_BOOST",
					priority = 5,
					targetId = wb.boostId,
					labelText = "托上平台捷徑 · WALL BOOST",
					keyCode = Enum.KeyCode.E,
					keyGlyph = "E",
					holdDuration = 0,
					style = "Amber",
				}
			end
		end
	end

	-- Priority 6: Stairwell Ground <-> Rooftop Portal
	for _, stair in (NavMarkersConfig.stairs :: { any }) do
		local gPos = Vector3.new(stair.xSt, 3.0, stair.zSt)
		local rPos = Vector3.new(stair.xSt, stair.roofYSt + 3.0, stair.zSt)
		if (gPos - myPos).Magnitude <= 12.0 then
			return {
				kind = "STAIR_ROOF",
				priority = 6,
				targetId = stair.stairId,
				labelText = "上天台捷徑 · TO ROOFTOP",
				keyCode = Enum.KeyCode.E,
				keyGlyph = "E",
				holdDuration = 0,
				style = "Amber",
			}
		elseif (rPos - myPos).Magnitude <= 14.0 then
			return {
				kind = "STAIR_GROUND",
				priority = 6,
				targetId = stair.stairId,
				labelText = "落街巷 · TO STREET",
				keyCode = Enum.KeyCode.E,
				keyGlyph = "E",
				holdDuration = 0,
				style = "Amber",
			}
		end
	end

	return nil
end

function PromptArbiter.init(parentGui: ScreenGui)
	ProximityPromptService.MaxPromptsVisible = 1

	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local claimRemote = remotes:WaitForChild("ClaimOrder") :: RemoteEvent
	local deliverRemote = remotes:WaitForChild("DeliverOrder") :: RemoteEvent
	local stairRemote = remotes:WaitForChild("UseStairPortal") :: RemoteEvent
	local catchParcelRemote = remotes:WaitForChild("CatchAirborneParcel") :: RemoteEvent
	local useWallBoostRemote = remotes:WaitForChild("UseWallBoost") :: RemoteEvent
	local joinTandemRemote = remotes:WaitForChild("JoinTandem") :: RemoteEvent
	local triggerSabotageRemote = remotes:WaitForChild("TriggerSabotage") :: RemoteEvent

	local UI = Constants.UI

	-- Tactile HK Neon Prompt Signbox (#run-prompt)
	local promptBox = HKNeonTheme.createSignbox(
		"SinglePriorityPrompt",
		UDim2.fromOffset(292, 46),
		UDim2.new(0.5, 0, 1, -92),
		Vector2.new(0.5, 1),
		"Jade",
		parentGui
	)
	promptBox.BackgroundColor3 = UI.IronPrompt
	promptBox.Visible = false

	local tapButton = Instance.new("TextButton")
	tapButton.Name = "TouchTrigger"
	tapButton.Size = UDim2.fromScale(1, 1)
	tapButton.BackgroundTransparency = 1
	tapButton.Text = ""
	tapButton.Parent = promptBox

	local promptText = Instance.new("TextLabel")
	promptText.Size = UDim2.new(1, -52, 1, -6)
	promptText.Position = UDim2.fromOffset(12, 0)
	promptText.BackgroundTransparency = 1
	promptText.Font = Enum.Font.GothamBold
	promptText.TextSize = 13
	promptText.TextXAlignment = Enum.TextXAlignment.Left
	promptText.TextColor3 = UI.WarmCreamInk
	promptText.Text = "接單 · CLAIM ORDER"
	promptText.Parent = promptBox

	local keyCap = Instance.new("TextLabel")
	keyCap.Name = "BrassKeyCap"
	keyCap.Size = UDim2.fromOffset(28, 26)
	keyCap.AnchorPoint = Vector2.new(1, 0.5)
	keyCap.Position = UDim2.new(1, -10, 0.5, -2)
	keyCap.BackgroundColor3 = Color3.fromHex("#2b211b")
	keyCap.BorderSizePixel = 0
	keyCap.Font = Enum.Font.RobotoMono
	keyCap.TextSize = 14
	keyCap.TextColor3 = UI.AmberTube
	keyCap.Text = "F"
	keyCap.Parent = promptBox

	local keyStroke = Instance.new("UIStroke")
	keyStroke.Color = UI.BrassKicker
	keyStroke.Thickness = 1.4
	keyStroke.Parent = keyCap

	-- Recessed 4px HK Neon Glass-Filament Hold Bar
	local holdTrack = Instance.new("Frame")
	holdTrack.Size = UDim2.new(1, -12, 0, 4)
	holdTrack.Position = UDim2.new(0, 6, 1, -7)
	holdTrack.BackgroundColor3 = UI.UnlitGlassTrack
	holdTrack.BorderSizePixel = 0
	holdTrack.Parent = promptBox

	local holdFill = Instance.new("Frame")
	holdFill.Size = UDim2.fromScale(0, 1)
	holdFill.BackgroundColor3 = UI.JadeTube
	holdFill.BorderSizePixel = 0
	holdFill.Parent = holdTrack

	local outerStroke = promptBox:FindFirstChild("NeonOuterBloom") :: UIStroke?

	local function executeAction(act: CandidateAction)
		isHoldingKey = false
		holdElapsed = 0
		holdFill.Size = UDim2.fromScale(0, 1)

		if act.kind == "CATCH_PARCEL" or act.kind == "SCOOP_OR_VIP" then
			catchParcelRemote:FireServer(act.targetId)
		elseif act.kind == "DELIVER" then
			deliverRemote:FireServer()
		elseif act.kind == "CLAIM" then
			claimRemote:FireServer(act.targetId)
		elseif act.kind == "JOIN_TANDEM" then
			joinTandemRemote:FireServer(act.targetUserId)
		elseif act.kind == "SABOTAGE" then
			triggerSabotageRemote:FireServer(act.targetId)
		elseif act.kind == "WALL_BOOST" then
			useWallBoostRemote:FireServer(act.targetId)
		elseif act.kind == "STAIR_ROOF" or act.kind == "STAIR_GROUND" then
			stairRemote:FireServer(act.targetId)
		end
	end

	local function isPromptGameplayActive(): boolean
		if tostring(ReplicatedStorage:GetAttribute("MatchPhase") or "ACTIVE_SHIFT") ~= "ACTIVE_SHIFT" then
			return false
		end
		if Players.LocalPlayer:GetAttribute("IsSpectator") == true then
			return false
		end
		return true
	end

	local function beginTrigger()
		if not isPromptGameplayActive() then
			return
		end
		local act = currentAction
		if not act then
			return
		end
		if act.holdDuration <= 0 then
			executeAction(act)
		else
			isHoldingKey = true
			holdElapsed = 0
		end
	end

	local function endTrigger()
		isHoldingKey = false
		holdElapsed = 0
		holdFill.Size = UDim2.fromScale(0, 1)
	end

	tapButton.MouseButton1Down:Connect(beginTrigger)
	tapButton.MouseButton1Up:Connect(endTrigger)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then
			return
		end
		local act = currentAction
		if not act then
			return
		end
		if
			input.KeyCode == act.keyCode
			or input.KeyCode == Enum.KeyCode.ButtonX
			or (act.keyCode == Enum.KeyCode.E and input.KeyCode == Enum.KeyCode.ButtonY)
		then
			beginTrigger()
		end
	end)

	UserInputService.InputEnded:Connect(function(input: InputObject)
		if
			input.KeyCode == Enum.KeyCode.F
			or input.KeyCode == Enum.KeyCode.E
			or input.KeyCode == Enum.KeyCode.ButtonX
			or input.KeyCode == Enum.KeyCode.ButtonY
		then
			endTrigger()
		end
	end)

	local localPlayer = Players.LocalPlayer
	local lastTargetKey = ""

	RunService.RenderStepped:Connect(function(dt: number)
		if not isPromptGameplayActive() then
			promptBox.Visible = false
			currentAction = nil
			lastTargetKey = ""
			isHoldingKey = false
			holdElapsed = 0
			return
		end
		local char = localPlayer.Character
		local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
		if not root then
			promptBox.Visible = false
			currentAction = nil
			return
		end

		local best = evaluateBestAction(localPlayer, root.Position)
		currentAction = best

		if not best then
			promptBox.Visible = false
			lastTargetKey = ""
			isHoldingKey = false
			holdElapsed = 0
			return
		end

		local targetKey = `{best.kind}:{best.targetId}`
		if targetKey ~= lastTargetKey then
			lastTargetKey = targetKey
			holdElapsed = 0
			promptText.Text = best.labelText
			keyCap.Text = best.keyGlyph
			local accent = if best.style == "Jade"
				then UI.JadeTube
				elseif best.style == "Vermilion" then UI.VermilionTube
				else UI.AmberTube
			if outerStroke then
				outerStroke.Color = accent
			end
			holdFill.BackgroundColor3 = accent
			keyCap.TextColor3 = accent
			holdTrack.Visible = best.holdDuration > 0
			promptBox.Visible = true
		end

		if isHoldingKey and best.holdDuration > 0 then
			holdElapsed += dt
			local alpha = math.clamp(holdElapsed / best.holdDuration, 0, 1)
			holdFill.Size = UDim2.fromScale(alpha, 1)
			if alpha >= 1.0 then
				executeAction(best)
			end
		else
			holdFill.Size = UDim2.fromScale(0, 1)
		end
	end)
end

return table.freeze(PromptArbiter)
