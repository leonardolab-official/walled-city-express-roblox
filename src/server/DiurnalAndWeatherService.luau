--!strict
-- Tasks P4.2 & P4.4 — Server-Authoritative DiurnalAndWeatherService:
--   - Synced 24-Hour Kowloon Diurnal Clock (`ClockHour` 0..24 advancing across each 270s shift)
--   - 4-Weather Monsoon Choreography (`"clear" | "haze" | "rain" | "market"`, matching `LandmarksConfig.wxNames`)
--   - Smooth `RainIntensity` (`0.0..1.0`) & `IsRaining` (`>= 0.45`) driving OrderManager rain bleed & Shared Umbrella
--   - Synchronized Server-Driven Chiaroscuro Monsoon Lightning (`MonsoonLightning` RemoteEvent)
--   - Rate-Limited 6-Phrase Trilingual (`ZH`/`EN`/`JA`) Spatial Callout Relay (`SendQuickCallout` -> `BroadcastQuickCallout`)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types"))
local RemoteSanitizer = require(Shared:WaitForChild("RemoteSanitizer"))
local DeliveryConfig = require(Shared:WaitForChild("Config"):WaitForChild("DeliveryConfig"))

local DiurnalAndWeatherService = {}

type CalloutEntry = {
	id: number,
	zh: string,
	en: string,
	ja: string,
}

local CALLOUT_CATALOG: { CalloutEntry } = {
	{
		id = 1,
		zh = "借借！小心熱湯呀！",
		en = "Coming through! Hot soup!",
		ja = "通して！熱いスープだよ！",
	},
	{
		id = 2,
		zh = "接貨！拋過嚟呢邊！",
		en = "Pass here! Lob it over!",
		ja = "パスして！こっちへ投げて！",
	},
	{
		id = 3,
		zh = "上天台行木橋捷徑！",
		en = "Up to the rooftop bridges!",
		ja = "屋上の木の橋で近道しよう！",
	},
	{
		id = 4,
		zh = "小心前面巷口有整蠱！",
		en = "Watch out! Prank ahead!",
		ja = "気をつけて！前方に仕掛けあり！",
	},
	{
		id = 5,
		zh = "過嚟幫手合抬重貨！",
		en = "Help carry this heavy tandem!",
		ja = "重い荷物の二人運び手伝って！",
	},
	{
		id = 6,
		zh = "唔該晒好兄弟！好嘢！",
		en = "Cheers partner! Nice save!",
		ja = "ありがとう相棒！ナイス！",
	},
}

type ShiftWeatherStage = {
	progressStart: number,
	progressEnd: number,
	weather: Types.WeatherKind,
	targetRain: number,
}

-- Two alternating 24h Kowloon Monsoon Shift Schedules so every shift spans dawn/noon/monsoon/neon-night
local SHIFT_SCHEDULES: { { ShiftWeatherStage } } = {
	{
		{ progressStart = 0.00, progressEnd = 0.25, weather = "haze", targetRain = 0.08 },
		{ progressStart = 0.25, progressEnd = 0.50, weather = "market", targetRain = 0.00 },
		{ progressStart = 0.50, progressEnd = 0.80, weather = "rain", targetRain = 0.92 },
		{ progressStart = 0.80, progressEnd = 1.00, weather = "clear", targetRain = 0.05 },
	},
	{
		{ progressStart = 0.00, progressEnd = 0.22, weather = "clear", targetRain = 0.00 },
		{ progressStart = 0.22, progressEnd = 0.54, weather = "rain", targetRain = 0.95 },
		{ progressStart = 0.54, progressEnd = 0.78, weather = "haze", targetRain = 0.22 },
		{ progressStart = 0.78, progressEnd = 1.00, weather = "market", targetRain = 0.00 },
	},
}

local CALLOUT_COOLDOWN_SECS = 1.8
local CALLOUT_MAX_RANGE_STUDS = 115.0

local shiftCounter = 0
local shiftStartClock = os.clock()
local shiftActive = false
local clockHour = 18.6
local weatherState: Types.WeatherKind = "rain"
local rainIntensity = 0.80
local nextLightningClock = 0

local lastCalloutAt: { [number]: number } = {}
local rng = Random.new()

local monsoonLightningRemote: RemoteEvent
local sendCalloutRemote: RemoteEvent
local broadcastCalloutRemote: RemoteEvent

local function formatDiurnalWeatherBanner(hour: number, wx: Types.WeatherKind): string
	local periodZh: string
	local periodEn: string
	if hour >= 5.5 and hour < 11.0 then
		periodZh, periodEn = "清晨", "MORNING"
	elseif hour >= 11.0 and hour < 16.8 then
		periodZh, periodEn = "午後", "AFTERNOON"
	elseif hour >= 16.8 and hour < 20.5 then
		periodZh, periodEn = "黃昏", "DUSK"
	else
		periodZh, periodEn = "深夜", "NIGHT"
	end

	local wxZh: string
	local wxEn: string
	if wx == "rain" then
		wxZh, wxEn = "暴雨", "RAIN"
	elseif wx == "haze" then
		wxZh, wxEn = "煙霞", "HAZE"
	elseif wx == "market" then
		wxZh, wxEn = "旺市", "MARKET"
	else
		wxZh, wxEn = "霓虹", "CLEAR"
	end

	return `{periodZh} · {wxZh} | {periodEn} · {wxEn}`
end

local function pushAttributes()
	local isRaining = rainIntensity >= 0.45
	ReplicatedStorage:SetAttribute("ClockHour", math.round(clockHour * 100) / 100)
	ReplicatedStorage:SetAttribute("WeatherState", weatherState)
	ReplicatedStorage:SetAttribute("RainIntensity", math.round(rainIntensity * 100) / 100)
	if ReplicatedStorage:GetAttribute("IsRaining") ~= isRaining then
		ReplicatedStorage:SetAttribute("IsRaining", isRaining)
	end
	local banner = formatDiurnalWeatherBanner(clockHour, weatherState)
	if ReplicatedStorage:GetAttribute("DiurnalWeatherLabel") ~= banner then
		ReplicatedStorage:SetAttribute("DiurnalWeatherLabel", banner)
	end
end

function DiurnalAndWeatherService.setLobbyMood()
	shiftActive = false
	clockHour = 19.2
	weatherState = "haze"
	rainIntensity = 0.20
	pushAttributes()
end

function DiurnalAndWeatherService.beginShiftCycle()
	shiftCounter += 1
	shiftStartClock = os.clock()
	shiftActive = true
	clockHour = 7.5
	local sched = SHIFT_SCHEDULES[((shiftCounter - 1) % #SHIFT_SCHEDULES) + 1]
	weatherState = sched[1].weather
	rainIntensity = sched[1].targetRain
	nextLightningClock = os.clock() + rng:NextNumber(16.0, 26.0)
	pushAttributes()
end

function DiurnalAndWeatherService.setPostShiftMood()
	shiftActive = false
	clockHour = 22.8
	weatherState = "clear"
	rainIntensity = 0.05
	pushAttributes()
end

local weatherLockOverride: Types.WeatherKind? = nil

function DiurnalAndWeatherService.setWeatherLockOverride(wx: Types.WeatherKind?)
	weatherLockOverride = wx
	if wx then
		weatherState = wx
		rainIntensity = if wx == "rain" then 0.92 elseif wx == "haze" then 0.20 else 0.0
		pushAttributes()
	end
end

function DiurnalAndWeatherService.getCalloutCatalog(): { CalloutEntry }
	return CALLOUT_CATALOG
end

local function handleSendQuickCallout(player: Player, calloutIdRaw: unknown)
	local idx = RemoteSanitizer.toFiniteIntInRange(calloutIdRaw, 1, #CALLOUT_CATALOG)
	if not idx then
		return
	end
	local spec = CALLOUT_CATALOG[idx]
	if not spec then
		return
	end

	local now = os.clock()
	if now - (lastCalloutAt[player.UserId] or 0) < CALLOUT_COOLDOWN_SECS then
		return
	end
	lastCalloutAt[player.UserId] = now

	local char = player.Character
	local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
	if not root then
		return
	end

	local payload: Types.CalloutBroadcastDTO = {
		senderUserId = player.UserId,
		senderName = player.DisplayName,
		calloutId = spec.id,
		textZh = spec.zh,
		textEn = spec.en,
		textJa = spec.ja,
		worldPos = root.Position,
	}

	for _, recipient in Players:GetPlayers() do
		local rChar = recipient.Character
		local rRoot = if rChar then rChar:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
		if recipient == player or not rRoot or (rRoot.Position - root.Position).Magnitude <= CALLOUT_MAX_RANGE_STUDS then
			broadcastCalloutRemote:FireClient(recipient, payload)
		end
	end
end

function DiurnalAndWeatherService.init(remotesFolder: Folder)
	local function makeRemote(name: string): RemoteEvent
		local r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = remotesFolder
		return r
	end

	monsoonLightningRemote = makeRemote("MonsoonLightning")
	sendCalloutRemote = makeRemote("SendQuickCallout")
	broadcastCalloutRemote = makeRemote("BroadcastQuickCallout")

	sendCalloutRemote.OnServerEvent:Connect(handleSendQuickCallout)

	Players.PlayerRemoving:Connect(function(player: Player)
		lastCalloutAt[player.UserId] = nil
	end)

	DiurnalAndWeatherService.setLobbyMood()

	-- 2 Hz Diurnal Clock, 4-Weather Monsoon Interpolation & Synchronized Lightning Trigger
	task.spawn(function()
		local DT = 0.5
		local shiftDuration = math.max(60, tonumber(DeliveryConfig.shiftSecs) or 270)
		while true do
			task.wait(DT)
			local now = os.clock()

			if shiftActive then
				local progress = math.clamp((now - shiftStartClock) / shiftDuration, 0, 1)
				-- Advance 19.5 full Kowloon hours (07:30 Morning -> 03:00 Neon Late-Night) across a 4.5-min shift
				clockHour = (7.5 + progress * 19.5) % 24.0

				local sched = SHIFT_SCHEDULES[((shiftCounter - 1) % #SHIFT_SCHEDULES) + 1]
				local targetRain = 0.0
				if weatherLockOverride then
					weatherState = weatherLockOverride
					targetRain = if weatherLockOverride == "rain"
						then 0.92
						elseif weatherLockOverride == "haze" then 0.20
						else 0.0
				else
					for _, stage in sched do
						if progress >= stage.progressStart and progress <= stage.progressEnd then
							weatherState = stage.weather
							targetRain = stage.targetRain
							break
						end
					end
				end

				-- Smooth exponential weather transition so puddles & rain curtains ramp organically
				rainIntensity += (targetRain - rainIntensity) * math.clamp(DT * 0.45, 0, 1)
				pushAttributes()

				if weatherState == "rain" and rainIntensity >= 0.65 and now >= nextLightningClock then
					nextLightningClock = now + rng:NextNumber(22.0, 36.0)
					monsoonLightningRemote:FireAllClients(rng:NextNumber(0.85, 1.0))
				end
			end
		end
	end)
end

return table.freeze(DiurnalAndWeatherService)
