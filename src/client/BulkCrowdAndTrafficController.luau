--!strict
-- Task P4.3 — Deterministic Client `workspace:BulkMoveTo()` Crowds (32 Safe NPCs),
-- Compliant `KCB` / `KOWLOON` 7-Vehicle Perimeter Traffic & Kai Tak Runway 13 `747` Flyover
-- Zero server `Humanoid` cost; 100% client-synchronized via `workspace:GetServerTimeNow()`.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local ZonesConfig = require(Shared:WaitForChild("Config"):WaitForChild("ZonesConfig"))
local NavMarkersConfig = require(Shared:WaitForChild("Config"):WaitForChild("NavMarkersConfig"))
local EventsAndCrowdConfig = require(Shared:WaitForChild("Config"):WaitForChild("EventsAndCrowdConfig"))

local BulkCrowdAndTrafficController = {}

type CitizenTrack = {
	part: Part,
	posA: Vector3,
	posB: Vector3,
	speedStuds: number,
	phaseOffset: number,
	isRooftopKid: boolean,
}

type VehicleTrack = {
	part: Part,
	headlight: SpotLight,
	posA: Vector3,
	posB: Vector3,
	speedStuds: number,
	phaseOffset: number,
}

local PARKED_CFRAME = CFrame.new(0, -450, 0)
local KAI_TAK_PERIOD_SECS = 60.0 -- Locked inside 45-75s spec window
local KAI_TAK_ACTIVE_SECS = 14.0
local KAI_TAK_START_POS = Vector3.new(-260.0, 184.0, -140.0)
local KAI_TAK_END_POS = Vector3.new(980.0, 152.0, 560.0)

local SAFE_CITIZEN_LABELS: { { alias: string, titleZh: string, shirtHex: string } } = {
	{ alias = "uncle_keung", titleZh = "強叔 · 魚蛋師傅", shirtHex = "#d8d2c5" },
	{ alias = "auntie_may", titleZh = "梅姐 · 冰室伙記", shirtHex = "#5b828e" },
	{ alias = "sister_fong", titleZh = "芳姐 · 車衣女工", shirtHex = "#8f5b64" },
	{ alias = "old_man_ho", titleZh = "何伯 · 電器師傅", shirtHex = "#4f6272" },
	{ alias = "grandpa_leung", titleZh = "梁伯 · 街坊長者", shirtHex = "#786f63" },
	{ alias = "boss_cheung", titleZh = "張老闆 · 士多掌櫃", shirtHex = "#a68b6a" },
	{ alias = "master_fook", titleZh = "福師傅 · 飛髮匠", shirtHex = "#d4dce2" },
	{ alias = "granny_gan", titleZh = "根婆 · 糖果街坊", shirtHex = "#7d5c68" },
	{ alias = "uncle_tat", titleZh = "達叔 · 塑膠師傅", shirtHex = "#4e6b58" },
	{ alias = "auntie_lin", titleZh = "蓮姐 · 香燭街坊", shirtHex = "#9c4a3c" },
	{ alias = "water_ah_piu", titleZh = "阿標 · 水房擔水", shirtHex = "#3f5a73" },
	{ alias = "old_kwan", titleZh = "老關 · 煲仔飯師傅", shirtHex = "#6e5644" },
	{ alias = "brother_fei", titleZh = "肥哥 · 街市搬運", shirtHex = "#637058" },
	{ alias = "foreman_wah", titleZh = "華叔 · 棚架管工", shirtHex = "#8a6d46" },
	{ alias = "accountant_hung", titleZh = "雄叔 · 茶樓掌櫃", shirtHex = "#544c63" },
	{ alias = "dr_chan", titleZh = "陳醫生 · 街坊西醫", shirtHex = "#e8ecee" },
	{ alias = "master_wong", titleZh = "黃師傅 · 跌打涼茶", shirtHex = "#5c4938" },
	{ alias = "fatty_biao", titleZh = "彪叔 · 燒味師傅", shirtHex = "#b89f86" },
}

local KID_LABELS: { { alias: string, titleZh: string, shirtHex: string } } = {
	{ alias = "kid_xiaoming", titleZh = "小明 · 紙飛機", shirtHex = "#4f86b8" },
	{ alias = "kid_meiling", titleZh = "美玲 · 放學童", shirtHex = "#d8dce2" },
	{ alias = "kid_ah_b", titleZh = "阿B · 練拳童", shirtHex = "#c95b48" },
	{ alias = "kid_siufong", titleZh = "小芳 · 天台紙鳶", shirtHex = "#d49a4a" },
	{ alias = "kid_fat_tim", titleZh = "肥添 · 波子王", shirtHex = "#568a6a" },
	{ alias = "kid_ah_kit", titleZh = "阿傑 · 天台白鴿", shirtHex = "#7a8899" },
}

local citizens: { CitizenTrack } = {}
local vehicles: { VehicleTrack } = {}

local jet747Fuselage: Part? = nil
local jet747Wings: Part? = nil
local jet747Active = false
local jet747Pos = Vector3.new(0, -450, 0)
local jet747Vel = Vector3.zero

local function buildCitizenPart(name: string, labelZh: string, shirtHex: string, isKid: boolean, parent: Folder): Part
	local height = if isKid then 3.8 else 5.0
	local width = if isKid then 1.4 else 1.7
	local p = Instance.new("Part")
	p.Name = name
	p.Size = Vector3.new(width, height, 1.05)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.CollisionGroup = Constants.COLLISION_GROUP_CROWD
	p.Material = Enum.Material.SmoothPlastic
	p.Color = Color3.fromHex(shirtHex)
	p.CFrame = PARKED_CFRAME
	p.Parent = parent

	local bbg = Instance.new("BillboardGui")
	bbg.Size = UDim2.fromOffset(108, 20)
	bbg.StudsOffset = Vector3.new(0, height * 0.5 + 0.8, 0)
	bbg.MaxDistance = 58
	bbg.Parent = p

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundColor3 = Constants.UI.IronHousing
	lbl.BackgroundTransparency = 0.25
	lbl.BorderSizePixel = 0
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextSize = 10
	lbl.TextColor3 = Constants.UI.PaperModalInk
	lbl.Text = labelZh
	lbl.Parent = bbg

	return p
end

local function spawn32SafeCitizens(folder: Folder)
	local S = Constants.STUDS_PER_METER

	-- 1. 12 Perimeter Sidewalk Walkers (from EventsAndCrowdConfig.crowd.perimeterWalks)
	local pWalks = EventsAndCrowdConfig.crowd.perimeterWalks
	local perimeterSpans = {
		{ Vector3.new(pWalks.north.a * S, 2.5, pWalks.north.c * S), Vector3.new(pWalks.north.b * S, 2.5, pWalks.north.c * S) },
		{ Vector3.new(pWalks.south.a * S, 2.5, pWalks.south.c * S), Vector3.new(pWalks.south.b * S, 2.5, pWalks.south.c * S) },
		{ Vector3.new(pWalks.east.c * S, 2.5, pWalks.east.a * S), Vector3.new(pWalks.east.c * S, 2.5, pWalks.east.b * S) },
	}
	for i = 1, 12 do
		local span = perimeterSpans[((i - 1) % #perimeterSpans) + 1]
		local meta = SAFE_CITIZEN_LABELS[((i - 1) % #SAFE_CITIZEN_LABELS) + 1]
		local part = buildCitizenPart(string.format("Citizen_%02d_%s", i, meta.alias), meta.titleZh, meta.shirtHex, false, folder)
		table.insert(citizens, {
			part = part,
			posA = span[1],
			posB = span[2],
			speedStuds = 4.4 + (i % 4) * 0.55,
			phaseOffset = i * 11.7,
			isRooftopKid = false,
		})
	end

	-- 2. 14 Interior Named-Alley & Yamen / Market-Commotion Plaza Citizens
	local mains = ZonesConfig.mains :: { any }
	for i = 1, 14 do
		local idx = 12 + i
		local m = mains[((i - 1) % #mains) + 1]
		local posA: Vector3
		local posB: Vector3
		if m.axis == "x" then
			posA = Vector3.new(m.at * S, 2.5, m.z0 * S)
			posB = Vector3.new(m.at * S, 2.5, m.z1 * S)
		else
			posA = Vector3.new(m.x0 * S, 2.5, m.at * S)
			posB = Vector3.new(m.x1 * S, 2.5, m.at * S)
		end
		local meta = SAFE_CITIZEN_LABELS[((idx - 1) % #SAFE_CITIZEN_LABELS) + 1]
		local part = buildCitizenPart(string.format("Citizen_%02d_%s", idx, meta.alias), meta.titleZh, meta.shirtHex, false, folder)
		table.insert(citizens, {
			part = part,
			posA = posA,
			posB = posB,
			speedStuds = 3.8 + (i % 3) * 0.6,
			phaseOffset = i * 8.3,
			isRooftopKid = false,
		})
	end

	-- 3. 6 Rooftop Kids (active 13:00-18:00 when RainIntensity <= 0.35 per EventsAndCrowdConfig.events.rooftopKids)
	local roofs = NavMarkersConfig.roofDropoffs :: { any }
	for i = 1, 6 do
		local idx = 26 + i
		local rf = roofs[((i * 5 - 1) % math.max(1, #roofs)) + 1]
		local center = if rf then Vector3.new(rf.xSt, rf.ySt + 1.9, rf.zSt) else Vector3.new(200, 102, 150)
		local meta = KID_LABELS[((i - 1) % #KID_LABELS) + 1]
		local part = buildCitizenPart(string.format("Citizen_%02d_%s", idx, meta.alias), meta.titleZh, meta.shirtHex, true, folder)
		table.insert(citizens, {
			part = part,
			posA = center + Vector3.new(-6.0, 0, -4.0),
			posB = center + Vector3.new(6.0, 0, 4.0),
			speedStuds = 5.2,
			phaseOffset = i * 5.1,
			isRooftopKid = true,
		})
	end
end

local function spawnPerimeterKCBFleet(folder: Folder)
	local S = Constants.STUDS_PER_METER
	local vCfg = EventsAndCrowdConfig.vehicles
	local paints = EventsAndCrowdConfig.vehiclePaints

	type FleetSpawnSpec = {
		name: string,
		badgeText: string,
		sizeStuds: Vector3,
		colorHex: string,
		speedStuds: number,
		posA: Vector3,
		posB: Vector3,
		phase: number,
	}

	local specs: { FleetSpawnSpec } = {
		{
			name = "KCB_DoubleDecker_5C",
			badgeText = `{vCfg.bus.operator} {vCfg.bus.route} · {vCfg.bus.destZh} {vCfg.bus.destEn}`,
			sizeStuds = Vector3.new(8.6, 13.8, vCfg.bus.len * S),
			colorHex = paints.busRed,
			speedStuds = vCfg.bus.cruise * S,
			posA = Vector3.new(-45.0, 6.9, -24.0),
			posB = Vector3.new(785.0, 6.9, -24.0),
			phase = 0.0,
		},
		{
			name = "KOWLOON_Minibus_14",
			badgeText = `{vCfg.minibus.make} {vCfg.minibus.route} · {vCfg.minibus.origZh} ↔ {vCfg.minibus.destZh}`,
			sizeStuds = Vector3.new(7.2, 8.2, vCfg.minibus.len * S),
			colorHex = paints.miniCream,
			speedStuds = vCfg.minibus.cruise * S,
			posA = Vector3.new(785.0, 4.1, -35.0),
			posB = Vector3.new(-45.0, 4.1, -35.0),
			phase = 14.0,
		},
		{
			name = "HK_RedTaxi_North",
			badgeText = `{vCfg.taxi.doorZh} {vCfg.taxi.roofLabel} · {vCfg.taxi.seatsLabel}`,
			sizeStuds = Vector3.new(6.2, 5.2, vCfg.taxi.len * S),
			colorHex = paints.taxiRed,
			speedStuds = vCfg.taxi.cruise * S,
			posA = Vector3.new(-45.0, 2.6, -24.0),
			posB = Vector3.new(785.0, 2.6, -24.0),
			phase = 27.0,
		},
		{
			name = "HK_RedTaxi_South",
			badgeText = `{vCfg.taxi.doorZh} {vCfg.taxi.roofLabel} · {vCfg.taxi.seatsLabel}`,
			sizeStuds = Vector3.new(6.2, 5.2, vCfg.taxi.len * S),
			colorHex = paints.taxiRed,
			speedStuds = vCfg.taxi.cruise * S,
			posA = Vector3.new(780.0, 2.6, 444.0),
			posB = Vector3.new(-40.0, 2.6, 444.0),
			phase = 9.0,
		},
		{
			name = "Kowloon_GoodsLorry_A",
			badgeText = "九龍貨運 · KOWLOON FREIGHT",
			sizeStuds = Vector3.new(7.8, 9.6, vCfg.lorry.len * S),
			colorHex = paints.lorryBlue,
			speedStuds = vCfg.lorry.cruise * S,
			posA = Vector3.new(-40.0, 4.8, 455.0),
			posB = Vector3.new(780.0, 4.8, 455.0),
			phase = 5.0,
		},
		{
			name = "Kowloon_GoodsLorry_B",
			badgeText = "城寨五金運輸 · HARDWARE LORRY",
			sizeStuds = Vector3.new(7.8, 9.6, vCfg.lorry.len * S),
			colorHex = paints.lorryGreen,
			speedStuds = vCfg.lorry.cruise * S,
			posA = Vector3.new(762.0, 4.8, -30.0),
			posB = Vector3.new(762.0, 4.8, 445.0),
			phase = 19.0,
		},
		{
			name = "Kowloon_DeliveryVan",
			badgeText = "九龍快運客貨車 · KOWLOON VAN",
			sizeStuds = Vector3.new(6.5, 6.8, vCfg.van.len * S),
			colorHex = paints.vanCream,
			speedStuds = vCfg.van.cruise * S,
			posA = Vector3.new(773.0, 3.4, 445.0),
			posB = Vector3.new(773.0, 3.4, -30.0),
			phase = 31.0,
		},
		{
			name = "Kowloon_SaloonCar",
			badgeText = "KOWLOON SALOON",
			sizeStuds = Vector3.new(6.0, 4.9, vCfg.car.len * S),
			colorHex = paints.carBlue,
			speedStuds = vCfg.car.cruise * S,
			posA = Vector3.new(785.0, 2.45, -35.0),
			posB = Vector3.new(-45.0, 2.45, -35.0),
			phase = 41.0,
		},
		{
			name = "Cyclist_AhFai",
			badgeText = "單車送貨 · 阿輝",
			sizeStuds = Vector3.new(2.0, 4.4, vCfg.bike.len * S),
			colorHex = paints.crateBlue,
			speedStuds = vCfg.bike.cruise * S,
			posA = Vector3.new(10.0, 2.2, -12.0),
			posB = Vector3.new(720.0, 2.2, -12.0),
			phase = 3.5,
		},
		{
			name = "Cyclist_SiuKeung",
			badgeText = "單車送貨 · 小強",
			sizeStuds = Vector3.new(2.0, 4.4, vCfg.bike.len * S),
			colorHex = paints.crateRed,
			speedStuds = vCfg.bike.cruise * S,
			posA = Vector3.new(715.0, 2.2, 432.0),
			posB = Vector3.new(15.0, 2.2, 432.0),
			phase = 17.5,
		},
	}

	for _, sp in specs do
		local chassis = Instance.new("Part")
		chassis.Name = sp.name
		chassis.Size = sp.sizeStuds
		chassis.Anchored = true
		chassis.CanCollide = false
		chassis.CanQuery = false
		chassis.CanTouch = false
		chassis.CastShadow = false
		chassis.CollisionGroup = Constants.COLLISION_GROUP_CROWD
		chassis.Material = Enum.Material.Metal
		chassis.Color = Color3.fromHex(sp.colorHex)
		chassis.CFrame = PARKED_CFRAME
		chassis.Parent = folder

		local bbg = Instance.new("BillboardGui")
		bbg.Size = UDim2.fromOffset(168, 22)
		bbg.StudsOffset = Vector3.new(0, sp.sizeStuds.Y * 0.5 + 1.4, 0)
		bbg.MaxDistance = 135
		bbg.Parent = chassis

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundColor3 = Constants.UI.IronHousing
		lbl.BackgroundTransparency = 0.15
		lbl.BorderSizePixel = 0
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 11
		lbl.TextColor3 = Constants.UI.AmberTube
		lbl.Text = sp.badgeText
		lbl.Parent = bbg

		-- Unshadowed SpotLight headlight beam (never consumes the <= 6 Future shadow light pool!)
		local beam = Instance.new("SpotLight")
		beam.Name = "HeadlightBeam"
		beam.Face = Enum.NormalId.Front
		beam.Color = Color3.fromHex("#ffe6b3")
		beam.Angle = 52
		beam.Range = 42
		beam.Brightness = 1.65
		beam.Shadows = false
		beam.Enabled = true
		beam.Parent = chassis

		table.insert(vehicles, {
			part = chassis,
			headlight = beam,
			posA = sp.posA,
			posB = sp.posB,
			speedStuds = sp.speedStuds,
			phaseOffset = sp.phase,
		})
	end
end

local function spawnKaiTak747Widebody(folder: Folder)
	local body = Instance.new("Part")
	body.Name = "KaiTak747_Fuselage"
	body.Size = Vector3.new(19.0, 18.0, 165.0)
	body.Anchored = true
	body.CanCollide = false
	body.CanQuery = false
	body.CanTouch = false
	body.CastShadow = false
	body.CollisionGroup = Constants.COLLISION_GROUP_CROWD
	body.Material = Enum.Material.Metal
	body.Color = Color3.fromHex("#d8dee6")
	body.CFrame = PARKED_CFRAME
	body.Parent = folder

	local wings = Instance.new("Part")
	wings.Name = "KaiTak747_SweptWings"
	wings.Size = Vector3.new(152.0, 2.6, 34.0)
	wings.Anchored = true
	wings.CanCollide = false
	wings.CanQuery = false
	wings.CanTouch = false
	wings.CastShadow = false
	wings.CollisionGroup = Constants.COLLISION_GROUP_CROWD
	wings.Material = Enum.Material.Metal
	wings.Color = Color3.fromHex("#265947")
	wings.CFrame = PARKED_CFRAME
	wings.Parent = folder

	local landingSpot = Instance.new("SpotLight")
	landingSpot.Face = Enum.NormalId.Front
	landingSpot.Color = Color3.fromHex("#fff5db")
	landingSpot.Angle = 38
	landingSpot.Range = 60
	landingSpot.Brightness = 2.4
	landingSpot.Shadows = false
	landingSpot.Parent = body

	jet747Fuselage = body
	jet747Wings = wings
end

function BulkCrowdAndTrafficController.get747EmitterPart(): BasePart?
	return jet747Fuselage
end

function BulkCrowdAndTrafficController.get747Telemetry(): (boolean, Vector3, Vector3)
	return jet747Active, jet747Pos, jet747Vel
end

function BulkCrowdAndTrafficController.init()
	local ambientFolder = Instance.new("Folder")
	ambientFolder.Name = "ClientBulkAmbientActors"
	ambientFolder.Parent = workspace

	spawn32SafeCitizens(ambientFolder)
	spawnPerimeterKCBFleet(ambientFolder)
	spawnKaiTak747Widebody(ambientFolder)

	local totalBulkParts = #citizens + #vehicles + 2
	local partList: { BasePart } = table.create(totalBulkParts)
	local cfList: { CFrame } = table.create(totalBulkParts)

	for _, c in citizens do
		table.insert(partList, c.part)
		table.insert(cfList, PARKED_CFRAME)
	end
	for _, v in vehicles do
		table.insert(partList, v.part)
		table.insert(cfList, PARKED_CFRAME)
	end
	if jet747Fuselage and jet747Wings then
		table.insert(partList, jet747Fuselage)
		table.insert(cfList, PARKED_CFRAME)
		table.insert(partList, jet747Wings)
		table.insert(cfList, PARKED_CFRAME)
	end

	local localPlayer = Players.LocalPlayer
	local kidsMeta = EventsAndCrowdConfig.events.rooftopKids

	RunService.Heartbeat:Connect(function()
		local srvT = workspace:GetServerTimeNow()
		local hour = tonumber(ReplicatedStorage:GetAttribute("ClockHour")) or 19.2
		local rainIntensity = tonumber(ReplicatedStorage:GetAttribute("RainIntensity")) or 0.0
		local headlightsOn = (hour >= 17.2 or hour < 6.8 or rainIntensity >= 0.35)
		local kidsAllowed = (hour >= kidsMeta.startHour and hour <= kidsMeta.endHour and rainIntensity <= kidsMeta.maxRain)

		local pChar = localPlayer.Character
		local pRoot = if pChar then pChar:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
		local myPos = if pRoot then pRoot.Position else nil

		local writeIdx = 0

		-- 1. Compute 32 Citizens (Analytic Ping-Pong + Stride Bob + Courteous Courier Dodge)
		for idx, c in citizens do
			writeIdx += 1
			if c.isRooftopKid and not kidsAllowed then
				cfList[writeIdx] = PARKED_CFRAME
				continue
			end

			local span = c.posB - c.posA
			local spanLen = math.max(1.0, span.Magnitude)
			local cycleDist = (srvT * c.speedStuds + c.phaseOffset) % (spanLen * 2.0)
			local forward = cycleDist <= spanLen
			local alpha = if forward then (cycleDist / spanLen) else (2.0 - cycleDist / spanLen)

			local basePos = c.posA:Lerp(c.posB, alpha)
			local dir = if forward then span.Unit else -span.Unit
			local bobY = math.abs(math.sin((srvT * c.speedStuds * 1.4) + idx)) * 0.14

			-- Gentle step-aside when courier sprints within 6.5 studs
			local dodgeOffset = Vector3.zero
			if myPos then
				local delta = basePos - myPos
				local flatD = Vector3.new(delta.X, 0, delta.Z).Magnitude
				if flatD > 0.1 and flatD < 6.5 then
					local side = dir:Cross(Vector3.yAxis)
					local sign = if delta:Dot(side) >= 0 then 1 else -1
					dodgeOffset = side * (sign * (1.75 * (1.0 - flatD / 6.5)))
				end
			end

			local finalPos = basePos + dodgeOffset + Vector3.new(0, bobY, 0)
			cfList[writeIdx] = CFrame.lookAt(finalPos, finalPos + Vector3.new(dir.X, 0, dir.Z))
		end

		-- 2. Compute 10 Compliant KCB / KOWLOON Perimeter Vehicles
		for _, v in vehicles do
			writeIdx += 1
			if v.headlight.Enabled ~= headlightsOn then
				v.headlight.Enabled = headlightsOn
			end
			local span = v.posB - v.posA
			local spanLen = math.max(1.0, span.Magnitude)
			local alpha = ((srvT * v.speedStuds + v.phaseOffset * 12.0) % spanLen) / spanLen
			local pos = v.posA:Lerp(v.posB, alpha)
			local dir = span.Unit
			cfList[writeIdx] = CFrame.lookAt(pos, pos + dir)
		end

		-- 3. Compute Synchronized Kai Tak Runway 13 Banking 747 Flyover (60s Period)
		if jet747Fuselage and jet747Wings then
			local phaseSecs = srvT % KAI_TAK_PERIOD_SECS
			if phaseSecs <= KAI_TAK_ACTIVE_SECS then
				local alpha = phaseSecs / KAI_TAK_ACTIVE_SECS
				local pos = KAI_TAK_START_POS:Lerp(KAI_TAK_END_POS, alpha)
				local flightSpan = KAI_TAK_END_POS - KAI_TAK_START_POS
				local dir = flightSpan.Unit
				-- Iconic Checkerboard Hill 16-degree right bank turn into Runway 13!
				local bankRad = math.rad(-16.0 * math.sin(alpha * math.pi))
				local jetCf = CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, 0, bankRad)

				jet747Active = true
				jet747Pos = pos
				jet747Vel = flightSpan / KAI_TAK_ACTIVE_SECS

				cfList[writeIdx + 1] = jetCf
				cfList[writeIdx + 2] = jetCf * CFrame.new(0, -1.5, 4.0)
			else
				jet747Active = false
				jet747Pos = PARKED_CFRAME.Position
				jet747Vel = Vector3.zero
				cfList[writeIdx + 1] = PARKED_CFRAME
				cfList[writeIdx + 2] = PARKED_CFRAME
			end
		end

		workspace:BulkMoveTo(partList, cfList, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end

return table.freeze(BulkCrowdAndTrafficController)
