--!strict
-- Task P4.1 — Client Sector Super-Mesh Hot-Swapper, `SHOP_HOURS` Shutter/Sign Choreographer & Mirror Puddle Tweener
--   - Automatically hides per-sector Greybox blocks whenever `workspace.ProductionSuperMeshes.Sector_XX` is mounted,
--     keeping the beveled `CollisionShell` active underneath (`CanCollide = false, CanQuery = false` on all visuals).
--   - Hydrates all 48 ground-floor shops from `NavMarkersConfig.shops` & `TradesConfig` with authentic 1987
--     `2-layer SurfaceGui` (`Brightness = 2.4`) shopfront signs, `TradesConfig.hours` (`SHOP_HOURS`) animated
--     corrugated iron shutters, and Dai-Pai-Dong Wok Steam `ParticleEmitter` plumes on open food/tea workshops.
--   - Tweens `MirrorPuddleOverlays` (`0.03`-roughness mirror puddles) smoothly with `RainIntensity` (0..1).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local NavMarkersConfig = require(Shared:WaitForChild("Config"):WaitForChild("NavMarkersConfig"))
local TradesConfig = require(Shared:WaitForChild("Config"):WaitForChild("TradesConfig"))

local SectorAndShopWorldController = {}

type ShopRuntime = {
	shopId: string,
	kind: string,
	shutterPart: Part,
	openCf: CFrame,
	closedCf: CFrame,
	isOpen: boolean,
	signGui: SurfaceGui,
	steamEmitter: ParticleEmitter?,
}

local STEAM_KINDS: { [string]: boolean } = {
	bbq = true,
	claypot = true,
	fishball = true,
	noodle = true,
	tofu = true,
	herbal = true,
	cafe = true,
	teahouse = true,
}

local FACE_YAW_RAD: { [string]: number } = {
	N = math.pi,
	S = 0,
	E = math.pi * 0.5,
	W = -math.pi * 0.5,
}

local shopsRuntime: { ShopRuntime } = {}
local puddles: { BasePart } = {}

local function isShopOpenAtHour(kind: string, hour: number): boolean
	local hoursMap = TradesConfig.hours :: any
	local pair = hoursMap[kind]
	if typeof(pair) ~= "table" or #pair < 2 then
		return true
	end
	local openH = tonumber(pair[1]) or 8
	local closeH = tonumber(pair[2]) or 22
	if openH < closeH then
		return hour >= openH and hour < closeH
	else
		-- Overnight Kowloon workshops / claypot / teahouses (e.g. 17 -> 06 or 13 -> 05)
		return hour >= openH or hour < closeH
	end
end

local function enforceNonCollidableVisuals(container: Instance)
	local function sanitize(inst: Instance)
		if inst:IsA("BasePart") then
			inst.Anchored = true
			inst.CanCollide = false
			inst.CanQuery = false
			inst.CanTouch = false
		end
	end
	for _, d in container:GetDescendants() do
		sanitize(d)
	end
	container.DescendantAdded:Connect(sanitize)
end

-- Swaps out Greybox `CitySectors.Sector_XX` blocks seamlessly whenever `ProductionSuperMeshes.Sector_XX` is present
local function bindSuperMeshSectorSwap()
	local greyboxSectors = workspace:FindFirstChild("CitySectors")
	local prodSuper = workspace:FindFirstChild("ProductionSuperMeshes")
	if not prodSuper then
		prodSuper = Instance.new("Folder")
		prodSuper.Name = "ProductionSuperMeshes"
		prodSuper.Parent = workspace
	end
	enforceNonCollidableVisuals(prodSuper)

	local function syncSectorVisibility()
		if not greyboxSectors or not prodSuper then
			return
		end
		for i = 1, 12 do
			local secName = string.format("Sector_%02d", i)
			local prodSec = prodSuper:FindFirstChild(secName)
			local hasMeshes = prodSec ~= nil and (#prodSec:GetChildren() > 0 or prodSec:IsA("BasePart"))
			local greySec = greyboxSectors:FindFirstChild(secName)
			if greySec and hasMeshes then
				for _, desc in greySec:GetDescendants() do
					if desc:IsA("BasePart") then
						desc.LocalTransparencyModifier = 1.0
						desc.CanCollide = false
						desc.CanQuery = false
						desc.CanTouch = false
					end
				end
			end
		end
	end

	syncSectorVisibility()
	prodSuper.ChildAdded:Connect(function()
		task.defer(syncSectorVisibility)
	end)
end

local function buildShopFronts()
	local folder = Instance.new("Folder")
	folder.Name = "ActiveShopFronts"
	folder.Parent = workspace

	local kindsMap = TradesConfig.kinds :: any

	for idx, shop in (NavMarkersConfig.shops :: { any }) do
		local kind = tostring(shop.kind or "grocery")
		local kMeta = kindsMap[kind] or kindsMap.grocery
		local words = if kMeta and typeof(kMeta.words) == "table" and #kMeta.words > 0
			then kMeta.words
			else { "士多" }
		local word = tostring(words[((idx - 1) % #words) + 1])
		local fasciaHex = tostring((kMeta and kMeta.fascia) or "#3a241e")
		local inkHex = tostring((kMeta and kMeta.inkF) or "#ffe7a4")

		local yaw = FACE_YAW_RAD[tostring(shop.face or "S")] or 0
		local basePos = Vector3.new(shop.xSt, shop.ySt, shop.zSt)
		local frameCf = CFrame.new(basePos) * CFrame.Angles(0, yaw, 0)

		-- 1. Fascia Signboard Housing (`2-layer SurfaceGui`, Brightness = 2.4)
		local signPart = Instance.new("Part")
		signPart.Name = `Fascia_{shop.shopId}_{word}`
		signPart.Size = Vector3.new(5.6, 1.7, 0.35)
		signPart.CFrame = frameCf * CFrame.new(0, 7.8, -0.35)
		signPart.Anchored = true
		signPart.CanCollide = false
		signPart.CanQuery = false
		signPart.CanTouch = false
		signPart.CastShadow = false
		signPart.Material = Enum.Material.Metal
		signPart.Color = Constants.UI.IronHousing
		signPart.Parent = folder

		local sgui = Instance.new("SurfaceGui")
		sgui.Face = Enum.NormalId.Front
		sgui.Brightness = 2.4
		sgui.LightInfluence = 0.10
		sgui.PixelsPerStud = 32
		sgui.MaxDistance = 175
		sgui.Parent = signPart

		local plate = Instance.new("Frame")
		plate.Size = UDim2.fromScale(1, 1)
		plate.BackgroundColor3 = Color3.fromHex(fasciaHex)
		plate.BorderSizePixel = 0
		plate.Parent = sgui

		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromHex(inkHex)
		stroke.Thickness = 3
		stroke.Parent = plate

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamBlack
		lbl.TextScaled = true
		lbl.TextColor3 = Color3.fromHex(inkHex)
		lbl.Text = word
		lbl.Parent = plate

		-- 2. Corrugated Iron Rolling Shutter (`SHOP_HOURS` animated open vs half-latched)
		local openCf = frameCf * CFrame.new(0, 6.55, -0.20)
		local closedCf = frameCf * CFrame.new(0, 3.65, -0.20)
		local shutter = Instance.new("Part")
		shutter.Name = `Shutter_{shop.shopId}`
		shutter.Size = Vector3.new(5.4, 1.2, 0.22)
		shutter.CFrame = openCf
		shutter.Anchored = true
		shutter.CanCollide = false
		shutter.CanQuery = false
		shutter.CanTouch = false
		shutter.CastShadow = false
		shutter.Material = Enum.Material.CorrodedMetal
		shutter.Color = Color3.fromHex("#545b62")
		shutter.Parent = folder

		-- 3. Dai-Pai-Dong Wok / Herbal Urn Steam Emitter on Food & Tea Stalls
		local steam: ParticleEmitter? = nil
		if STEAM_KINDS[kind] then
			local vent = Instance.new("Attachment")
			vent.Position = Vector3.new(0, -4.8, 0.9)
			vent.Parent = signPart

			local pe = Instance.new("ParticleEmitter")
			pe.Name = "WokSteamPlume"
			pe.Color = ColorSequence.new(Color3.fromRGB(235, 232, 224))
			pe.LightInfluence = 0.85
			pe.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0.0, 0.7),
				NumberSequenceKeypoint.new(0.6, 2.2),
				NumberSequenceKeypoint.new(1.0, 3.6),
			})
			pe.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0.0, 0.72),
				NumberSequenceKeypoint.new(0.4, 0.62),
				NumberSequenceKeypoint.new(1.0, 1.0),
			})
			pe.Lifetime = NumberRange.new(1.8, 2.8)
			pe.Rate = 7
			pe.Speed = NumberRange.new(1.8, 3.2)
			pe.SpreadAngle = Vector2.new(16, 16)
			pe.Parent = vent
			steam = pe
		end

		table.insert(shopsRuntime, {
			shopId = tostring(shop.shopId),
			kind = kind,
			shutterPart = shutter,
			openCf = openCf,
			closedCf = closedCf,
			isOpen = true,
			signGui = sgui,
			steamEmitter = steam,
		})
	end
end

local function updateShopsForClockHour(hour: number)
	local tweenInfo = TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local isNight = (hour >= 17.5 or hour < 6.8)

	for _, sh in shopsRuntime do
		local openNow = isShopOpenAtHour(sh.kind, hour)
		sh.signGui.Brightness = if openNow then (if isNight then 2.55 else 1.75) else 0.75
		if sh.steamEmitter then
			sh.steamEmitter.Enabled = openNow
		end
		if openNow ~= sh.isOpen then
			sh.isOpen = openNow
			TweenService:Create(sh.shutterPart, tweenInfo, {
				CFrame = if openNow then sh.openCf else sh.closedCf,
				Size = if openNow then Vector3.new(5.4, 1.2, 0.22) else Vector3.new(5.4, 5.2, 0.22),
			}):Play()
		end
	end
end

local function updatePuddlesForRain(rainAlpha: number)
	local clamped = math.clamp(rainAlpha, 0, 1)
	local targetRefl = 0.14 + 0.50 * clamped
	local targetTrans = 0.64 - 0.56 * clamped
	local info = TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
	for _, p in puddles do
		TweenService:Create(p, info, {
			Reflectance = targetRefl,
			Transparency = targetTrans,
		}):Play()
	end
end

function SectorAndShopWorldController.init()
	bindSuperMeshSectorSwap()
	buildShopFronts()

	local lookDev = workspace:FindFirstChild("VerticalSliceLookDev")
	local puddleFolder = if lookDev then lookDev:FindFirstChild("MirrorPuddleOverlays") else nil
	if puddleFolder then
		for _, inst in puddleFolder:GetChildren() do
			if inst:IsA("BasePart") then
				table.insert(puddles, inst)
			end
		end
	end

	local initialHour = tonumber(ReplicatedStorage:GetAttribute("ClockHour")) or 18.5
	local initialRain = tonumber(ReplicatedStorage:GetAttribute("RainIntensity")) or 0.48
	updateShopsForClockHour(initialHour)
	updatePuddlesForRain(initialRain)

	ReplicatedStorage:GetAttributeChangedSignal("ClockHour"):Connect(function()
		updateShopsForClockHour(tonumber(ReplicatedStorage:GetAttribute("ClockHour")) or 18.5)
	end)

	ReplicatedStorage:GetAttributeChangedSignal("RainIntensity"):Connect(function()
		updatePuddlesForRain(tonumber(ReplicatedStorage:GetAttribute("RainIntensity")) or 0)
	end)
end

return table.freeze(SectorAndShopWorldController)
