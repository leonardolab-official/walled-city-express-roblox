--!strict
-- Task P4.3 — Deterministic `workspace:BulkMoveTo()` Client Crowds, Compliant `KCB` Traffic & Kai Tak 747 Flyover
--   - Zero server `Humanoid` cost & zero network bandwidth: synchronized across all 8 clients via `workspace:GetServerTimeNow()`.
--   - 32 Period-Safe Compliant Alley & Perimeter Citizens (`EventsAndCrowdConfig.rosters`, `rooftopKids` rain/hour rules,
--     and local `[Q]` Courier Bell lane-clearing dodge).
--   - Compliant `KCB` Route 5C Double-Decker, `KOWLOON` Route 14 Minibus, Red/Silver `的士 TAXI`, Lorry, Van, Car & RWB Bike.
--   - `56s`-interval low-altitude Kai Tak Runway 13 Boeing 747 banking flyover (`KaiTak747_Approach`) exposing 3D Doppler telemetry.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Constants = require(Shared:WaitForChild("Constants"))
local ZonesConfig = require(Shared:WaitForChild("Config"):WaitForChild("ZonesConfig"))
local EventsAndCrowdConfig = require(Shared:WaitForChild("Config"):WaitForChild("EventsAndCrowdConfig"))

local AmbientTrafficAndCrowdSim = {}

type CitizenTrack = {
	part: Part,
	axis: "x" | "z",
	fixedCoordSt: number,
	minSpanSt: number,
	maxSpanSt: number,
	ySt: number,
	speedSt: number,
	phaseOffset: number,
	isRooftopKid: boolean,
	dodgeOffset: number,
}

type VehicleTrack = {
	part: Part,
	headlight: SpotLight?,
	axis: "x" | "z",
	laneCoordSt: number,
	startSt: number,
	endSt: number,
	ySt: number,
	speedSt: number,
	phaseOffset: number,
}

local OUTFIT_COLORS: { Color3 } = {
	Color3.fromHex("#466078"),
	Color3.fromHex("#7c5844"),
	Color3.fromHex("#3f685c"),
	Color3.fromHex("#8c7a64"),
	Color3.fromHex("#5c4a56"),
	Color3.fromHex("#9a6a4c"),
	Color3.fromHex("#4a5560"),
	Color3.fromHex("#6e7858"),
}

local citizens: { CitizenTrack } = {}
local vehicles: { VehicleTrack } = {}

local jetPart: Part? = nil
local jetActive = false
local jetPos = Vector3.new(0, -500, 0)
local jetVel = Vector3.zero

local lastBellPos: Vector3? = nil
local lastBellUntil = 0.0

function AmbientTrafficAndCrowdSim.notifyCourierBell(worldPos: Vector3)
	lastBellPos = worldPos
	lastBellUntil = os.clock() + 3.0
end

function AmbientTrafficAndCrowdSim.get747Telemetry(): (boolean, Vector3, Vector3, Part?)
	return jetActive, jetPos, jetVel, jetPart
end

local function makeAmbientPart(name: string, size: Vector3, color: Color3, mat: Enum.Material, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = mat
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.CollisionGroup = Constants.COLLISION_GROUP_CROWD
	p.Parent = parent
	return p
end

local function attachVehicleLiveryLabel(part: Part, text: string, bgHex: string, inkHex: string)
	for _, face in { Enum.NormalId.Left, Enum.NormalId.Right } do
		local sgui = Instance.new("SurfaceGui")
		sgui.Face = face
		sgui.Brightness = 1.6
		sgui.LightInfluence = 0.35
		sgui.PixelsPerStud = 24
		sgui.MaxDistance = 210
		sgui.Parent = part

		local bar = Instance.new("Frame")
		bar.Size = UDim2.new(1, 0, 0.38, 0)
		bar.Position = UDim2.fromScale(0, 0.31)
		bar.BackgroundColor3 = Color3.fromHex(bgHex)
		bar.BorderSizePixel = 0
		bar.Parent = sgui

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamBold
		lbl.TextScaled = true
		lbl.TextColor3 = Color3.fromHex(inkHex)
		lbl.Text = text
		lbl.Parent = bar
	end
end

local function spawn32SafeCitizens(folder: Folder)
	local streetRoster = EventsAndCrowdConfig.rosters.street :: { string }
	local commotionRoster = EventsAndCrowdConfig.rosters.marketCommotion :: { string }
	local kidsRoster = EventsAndCrowdConfig.rosters.kids :: { string }
	local mains = ZonesConfig.mains :: { any }
	local stPerM = Constants.STUDS_PER_METER

	-- 18 Interior Alley & Market Plaza Citizens
	for i = 1, 18 do
		local m = mains[((i - 1) % #mains) + 1]
		local key = if i <= 14
			then streetRoster[((i - 1) % #streetRoster) + 1]
			else commotionRoster[((i - 15) % #commotionRoster) + 1]
		local col = OUTFIT_COLORS[((i - 1) % #OUTFIT_COLORS) + 1]
		local body = makeAmbientPart(`Citizen_{i:02d}_{key}`, Vector3.new(1.6, 4.9, 1.0), col, Enum.Material.SmoothPlastic, folder)

		local axis: "x" | "z" = if m.axis == "x" then "z" else "x"
		local fixedSt = tonumber(m.at) * stPerM + (if i % 2 == 0 then 1.8 else -1.8)
		local s0 = (if m.axis == "x" then tonumber(m.z0) else tonumber(m.x0)) * stPerM + 4.0
		local s1 = (if m.axis == "x" then tonumber(m.z1) else tonumber(m.x1)) * stPerM - 4.0
		if s1 - s0 < 12.0 then
			s1 = s0 + 24.0
		end

		table.insert(citizens, {
			part = body,
			axis = axis,
			fixedCoordSt = fixedSt,
			minSpanSt = s0,
			maxSpanSt = s1,
			ySt = 2.55,
			speedSt = 4.6 + (i % 4) * 0.75,
			phaseOffset = i * 11.3,
			isRooftopKid = false,
			dodgeOffset = 0,
		})
	end

	-- 10 Perimeter Sidewalk Walkers (Tung Tau Tsuen Rd North, Carpenter Rd South, Lung Tsun East)
	local pWalks = EventsAndCrowdConfig.crowd.perimeterWalks :: any
	local sides = {
		{ axis = "x" :: "x", fixed = pWalks.north.c * stPerM, a = pWalks.north.a * stPerM, b = pWalks.north.b * stPerM },
		{ axis = "x" :: "x", fixed = pWalks.south.c * stPerM, a = pWalks.south.a * stPerM, b = pWalks.south.b * stPerM },
		{ axis = "z" :: "z", fixed = pWalks.east.c * stPerM, a = pWalks.east.a * stPerM, b = pWalks.east.b * stPerM },
	}
	for i = 1, 10 do
		local side = sides[((i - 1) % #sides) + 1]
		local key = streetRoster[((i + 3) % #streetRoster) + 1]
		local col = OUTFIT_COLORS[((i + 2) % #OUTFIT_COLORS) + 1]
		local body = makeAmbientPart(`PerimCitizen_{i:02d}_{key}`, Vector3.new(1.6, 4.9, 1.0), col, Enum.Material.SmoothPlastic, folder)

		table.insert(citizens, {
			part = body,
			axis = side.axis,
			fixedCoordSt = side.fixed,
			minSpanSt = side.a,
			maxSpanSt = side.b,
			ySt = 2.55,
			speedSt = 5.4 + (i % 3) * 0.8,
			phaseOffset = i * 19.7,
			isRooftopKid = false,
			dodgeOffset = 0,
		})
	end

	-- 4 Daytime Dry-Weather Rooftop Kids (`EventsAndCrowdConfig.events.rooftopKids`: 13:00..18:00, maxRain <= 0.35)
	local lots = ZonesConfig.lots :: { any }
	for i = 1, 4 do
		local lot = lots[(i * 41) % #lots + 1]
		local key = kidsRoster[((i - 1) % #kidsRoster) + 1]
		local col = Color3.fromHex("#d8a654")
		local body = makeAmbientPart(`RooftopKid_{i:02d}_{key}`, Vector3.new(1.3, 3.8, 0.9), col, Enum.Material.SmoothPlastic, folder)
		local x0 = tonumber(lot.xSt) + 2.5
		local x1 = math.max(x0 + 6.0, tonumber(lot.xSt) + tonumber(lot.wSt) - 2.5)
		local zMid = tonumber(lot.zSt) + tonumber(lot.dSt) * 0.5
		local roofY = tonumber(lot.hSt) + 1.95

		table.insert(citizens, {
			part = body,
			axis = "x",
			fixedCoordSt = zMid,
			minSpanSt = x0,
			maxSpanSt = x1,
			ySt = roofY,
			speedSt = 6.2,
			phaseOffset = i * 7.1,
			isRooftopKid = true,
			dodgeOffset = 0,
		})
	end
end

local function spawnKCBPerimeterFleet(folder: Folder)
	local vCfg = EventsAndCrowdConfig.vehicles :: any
	local paints = EventsAndCrowdConfig.vehiclePaints :: any
	local stPerM = Constants.STUDS_PER_METER
	local siteW = ZonesConfig.siteWidthStuds
	local siteD = ZonesConfig.siteDepthStuds

	local specs = {
		{
			name = "KCB_5C_DoubleDecker",
			size = Vector3.new(9.0, 14.2, vCfg.bus.len * stPerM),
			hex = paints.busRed,
			label = `{vCfg.bus.operator} {vCfg.bus.route} · {vCfg.bus.destZh} {vCfg.bus.destEn}`,
			stripeHex = paints.kcbCream,
			inkHex = "#8a1014",
			axis = "x" :: "x",
			lane = -24.0,
			s0 = -90.0,
			s1 = siteW + 90.0,
			y = 7.2,
			speed = vCfg.bus.cruise * stPerM,
			phase = 0.0,
		},
		{
			name = "KOWLOON_14_Minibus",
			size = Vector3.new(7.4, 8.2, vCfg.minibus.len * stPerM),
			hex = paints.miniCream,
			label = `{vCfg.minibus.make} {vCfg.minibus.route} · {vCfg.minibus.origZh}↔{vCfg.minibus.destZh}`,
			stripeHex = paints.kcbOrange,
			inkHex = "#fff4e0",
			axis = "x" :: "x",
			lane = siteD + 24.0,
			s0 = siteW + 80.0,
			s1 = -80.0,
			y = 4.2,
			speed = vCfg.minibus.cruise * stPerM,
			phase = 9.0,
		},
		{
			name = "HK_UrbanTaxi_North",
			size = Vector3.new(6.2, 5.2, vCfg.taxi.len * stPerM),
			hex = paints.taxiRed,
			label = `{vCfg.taxi.doorZh} {vCfg.taxi.doorEn} · {vCfg.taxi.seatsLabel}`,
			stripeHex = paints.taxiRoof,
			inkHex = "#18181a",
			axis = "x" :: "x",
			lane = -34.0,
			s0 = siteW + 60.0,
			s1 = -60.0,
			y = 2.7,
			speed = vCfg.taxi.cruise * stPerM,
			phase = 4.5,
		},
		{
			name = "GoodsLorry_South",
			size = Vector3.new(8.2, 9.6, vCfg.lorry.len * stPerM),
			hex = paints.lorryBlue,
			label = "九龍城貨運 · KOWLOON FREIGHT",
			stripeHex = paints.plateYellow,
			inkHex = "#16181a",
			axis = "x" :: "x",
			lane = siteD + 35.0,
			s0 = -95.0,
			s1 = siteW + 95.0,
			y = 4.9,
			speed = vCfg.lorry.cruise * stPerM,
			phase = 16.0,
		},
		{
			name = "DeliveryVan_East",
			size = Vector3.new(6.6, 6.6, vCfg.van.len * stPerM),
			hex = paints.vanCream,
			label = "城寨冰室配送 · EXPRESS VAN",
			stripeHex = "#24506a",
			inkHex = "#f4f1e6",
			axis = "z" :: "z",
			lane = siteW + 24.0,
			s0 = -60.0,
			s1 = siteD + 60.0,
			y = 3.4,
			speed = vCfg.van.cruise * stPerM,
			phase = 7.2,
		},
		{
			name = "KowloonSedan_North",
			size = Vector3.new(6.0, 4.9, vCfg.car.len * stPerM),
			hex = paints.carBlue,
			label = "",
			stripeHex = paints.silver,
			inkHex = "#16181a",
			axis = "x" :: "x",
			lane = -24.0,
			s0 = -70.0,
			s1 = siteW + 70.0,
			y = 2.5,
			speed = vCfg.car.cruise * stPerM,
			phase = 21.0,
		},
		{
			name = "RWB_CourierBike_South",
			size = Vector3.new(2.2, 3.8, vCfg.bike.len * stPerM),
			hex = "#b4232a",
			label = "",
			stripeHex = "#1d3f86",
			inkHex = "#f3efe4",
			axis = "x" :: "x",
			lane = siteD + 17.5,
			s0 = -40.0,
			s1 = siteW + 40.0,
			y = 2.0,
			speed = vCfg.bike.cruise * stPerM,
			phase = 3.0,
		},
	}

	for _, sp in specs do
		local body = makeAmbientPart(sp.name, sp.size, Color3.fromHex(sp.hex), Enum.Material.Metal, folder)
		if #sp.label > 0 then
			attachVehicleLiveryLabel(body, sp.label, sp.stripeHex, sp.inkHex)
		end

		local hl = Instance.new("SpotLight")
		hl.Face = Enum.NormalId.Front
		hl.Angle = 48
		hl.Range = 36
		hl.Brightness = 1.8
		hl.Color = Color3.fromHex("#fff0c4")
		hl.Shadows = false
		hl.Enabled = true
		hl.Parent = body

		table.insert(vehicles, {
			part = body,
			headlight = hl,
			axis = sp.axis,
			laneCoordSt = sp.lane,
			startSt = sp.s0,
			endSt = sp.s1,
			ySt = sp.y,
			speedSt = sp.speed,
			phaseOffset = sp.phase,
		})
	end
end

local function spawnKaiTak747(folder: Folder)
	-- Iconic low-altitude Kai Tak Runway 13 approach widebody silhouette (`Y = 182 studs`)
	local fuselage = makeAmbientPart(
		"KaiTak747_Approach",
		Vector3.new(118.0, 14.0, 132.0),
		Color3.fromHex("#e6eaee"),
		Enum.Material.Metal,
		folder
	)
	fuselage.CFrame = CFrame.new(0, -500, 0)

	local landingSpot = Instance.new("SpotLight")
	landingSpot.Face = Enum.NormalId.Bottom
	landingSpot.Angle = 65
	landingSpot.Range = 60
	landingSpot.Brightness = 2.4
	landingSpot.Color = Color3.fromHex("#fff6dc")
	landingSpot.Shadows = false
	landingSpot.Parent = fuselage

	jetPart = fuselage
end

-- Triangle wave 0..1..0 along a patrol span
local function pingPong01(u: number): (number, number)
	local m = u % 2.0
	if m <= 1.0 then
		return m, 1
	else
		return 2.0 - m, -1
	end
end

function AmbientTrafficAndCrowdSim.init()
	local rootFolder = Instance.new("Folder")
	rootFolder.Name = "ClientAmbientWorldSim"
	rootFolder.Parent = workspace

	spawn32SafeCitizens(rootFolder)
	spawnKCBPerimeterFleet(rootFolder)
	spawnKaiTak747(rootFolder)

	-- Listen to local Courier Bell `[Q]` presses so nearby pedestrians step aside cleanly
	local localPlayer = Players.LocalPlayer
	task.spawn(function()
		local remotes = ReplicatedStorage:WaitForChild("Remotes", 15)
		local dibsRemote = if remotes then remotes:WaitForChild("CallDibs", 15) :: RemoteEvent? else nil
		if dibsRemote then
			-- Also watch player's position whenever they ring Dibs / Bell
			local UserInputService = game:GetService("UserInputService")
			UserInputService.InputBegan:Connect(function(input: InputObject, gp: boolean)
				if not gp and (input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.ButtonB) then
					local root = if localPlayer.Character
						then localPlayer.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
						else nil
					if root then
						AmbientTrafficAndCrowdSim.notifyCourierBell(root.Position)
					end
				end
			end)
		end
	end)

	local totalMoved = #citizens + #vehicles + 1
	local bulkParts: { BasePart } = table.create(totalMoved)
	local bulkCFrames: { CFrame } = table.create(totalMoved)

	local kidsCfg = EventsAndCrowdConfig.events.rooftopKids
	local siteW = ZonesConfig.siteWidthStuds
	local siteD = ZonesConfig.siteDepthStuds
	local jetStart = Vector3.new(-260.0, 186.0, -140.0)
	local jetEnd = Vector3.new(siteW + 320.0, 168.0, siteD + 210.0)
	local jetDir = (jetEnd - jetStart).Unit
	local jetSpan = (jetEnd - jetStart).Magnitude

	RunService.Heartbeat:Connect(function(dt: number)
		local serverNow = workspace:GetServerTimeNow()
		local hour = tonumber(ReplicatedStorage:GetAttribute("ClockHour")) or 18.5
		local rainAlpha = tonumber(ReplicatedStorage:GetAttribute("RainIntensity")) or 0
		local headlightsOn = (hour >= 17.5 or hour <= 6.8 or rainAlpha >= 0.4)
		local kidsAllowed = (hour >= kidsCfg.startHour and hour <= kidsCfg.endHour and rainAlpha <= kidsCfg.maxRain)
		local bellActive = os.clock() < lastBellUntil and lastBellPos ~= nil

		table.clear(bulkParts)
		table.clear(bulkCFrames)

		-- 1. Update 32 Compliant Citizens
		for _, c in citizens do
			if c.isRooftopKid and not kidsAllowed then
				table.insert(bulkParts, c.part)
				table.insert(bulkCFrames, CFrame.new(0, -450, 0))
				continue
			end

			local span = math.max(4.0, c.maxSpanSt - c.minSpanSt)
			local u = ((serverNow + c.phaseOffset) * c.speedSt) / span
			local alpha, dirSign = pingPong01(u)
			local along = c.minSpanSt + alpha * span

			local basePos = if c.axis == "x"
				then Vector3.new(along, c.ySt, c.fixedCoordSt)
				else Vector3.new(c.fixedCoordSt, c.ySt, along)

			local targetDodge = 0.0
			if bellActive and lastBellPos and (basePos - lastBellPos).Magnitude <= 20.0 then
				targetDodge = 2.2
			end
			c.dodgeOffset += (targetDodge - c.dodgeOffset) * math.clamp(dt * 8.0, 0, 1)

			local pos = if c.axis == "x"
				then basePos + Vector3.new(0, 0, c.dodgeOffset)
				else basePos + Vector3.new(c.dodgeOffset, 0, 0)
			local fwd = if c.axis == "x"
				then Vector3.new(dirSign, 0, 0)
				else Vector3.new(0, 0, dirSign)

			-- Subtle walking stride bob
			local bob = math.abs(math.sin((serverNow + c.phaseOffset) * 7.5)) * 0.14
			table.insert(bulkParts, c.part)
			table.insert(bulkCFrames, CFrame.lookAt(pos + Vector3.new(0, bob, 0), pos + Vector3.new(0, bob, 0) + fwd))
		end

		-- 2. Update 7 Compliant KCB / KOWLOON Perimeter Vehicles
		for _, v in vehicles do
			if v.headlight and v.headlight.Enabled ~= headlightsOn then
				v.headlight.Enabled = headlightsOn
			end
			local distSpan = math.abs(v.endSt - v.startSt)
			local alpha = (((serverNow + v.phaseOffset) * v.speedSt) % distSpan) / distSpan
			local along = v.startSt + (v.endSt - v.startSt) * alpha
			local dirSign = if v.endSt >= v.startSt then 1 else -1

			local pos = if v.axis == "x"
				then Vector3.new(along, v.ySt, v.laneCoordSt)
				else Vector3.new(v.laneCoordSt, v.ySt, along)
			local fwd = if v.axis == "x"
				then Vector3.new(dirSign, 0, 0)
				else Vector3.new(0, 0, dirSign)

			table.insert(bulkParts, v.part)
			table.insert(bulkCFrames, CFrame.lookAt(pos, pos + fwd))
		end

		-- 3. Update Synchronized 56s Overhead Kai Tak Runway 13 Boeing 747 Banking Flyover
		local jet = jetPart
		if jet then
			local cycleT = serverNow % 56.0
			local flyDuration = 9.0
			if cycleT <= flyDuration then
				local a = cycleT / flyDuration
				jetActive = true
				jetPos = jetStart:Lerp(jetEnd, a)
				jetVel = jetDir * (jetSpan / flyDuration)
				-- Iconic 13-degree right-wing Checkerboard Hill bank!
				local cf = CFrame.lookAt(jetPos, jetPos + jetDir) * CFrame.Angles(0, 0, math.rad(-13))
				table.insert(bulkParts, jet)
				table.insert(bulkCFrames, cf)
			else
				jetActive = false
				jetPos = Vector3.new(0, -500, 0)
				jetVel = Vector3.zero
				table.insert(bulkParts, jet)
				table.insert(bulkCFrames, CFrame.new(0, -500, 0))
			end
		end

		workspace:BulkMoveTo(bulkParts, bulkCFrames, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end

return table.freeze(AmbientTrafficAndCrowdSim)
