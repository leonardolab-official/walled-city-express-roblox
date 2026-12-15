--!strict
-- Tasks P4.2 & P4.4 — Server-Authoritative WorldClockService & Spatial Callout Relay:
--   - Synchronized 24h Kowloon Diurnal Cycle across each 270s shift:
--       Act 1 (07:30 -> 13:30 Morning/Noon Hustle)
--       Act 2 (13:30 -> 19:00 Sunset Monsoon & Neon Ignition)
--       Act 3 (19:00 -> 23:15 Deep City of Darkness Night Market)
--   - 4-Weather Monsoon Choreography (`ClearNeon`, `HumidHaze`, `LightRain`, `MonsoonStorm`)
--     with smooth `RainIntensity` (0..1) and synchronized `+0.22` contrast Lightning triggers
--   - Rate-limited 6-Phrase Bilingual Callout Wheel (`EN` / `ZH-HK` / `JA`) + 1P AI Bot response hook

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types"))

local WorldClockService = {}

type CalloutSpec = {
	id: Types.CalloutId,
	zh: string,
	en: string,
	ja: string,
}

local CALLOUT_CATALOG: { [Types.CalloutId]: CalloutSpec } = {
	PASS_HERE = {
		id = "PASS_HERE",
		zh = "掟過嚟！",
		en = "Pass it here!",
		ja = "こっちへ投げて！",
	},
	HELP_CARRY = {
		id = "HELP_CARRY",
		zh = "幫手抬！",
		en = "Help carry!",
		ja = "一緒に運んで！",
	},
	ON_ROOF = {
		id = "ON_ROOF",
		zh = "喺天台！",
		en = "On the roof!",
		ja = "屋上にいるぞ！",
	},
	WATCH_OUT = {
		id = "WATCH_OUT",
		zh = "小心呀！",
		en = "Watch out!",
		ja = "気をつけて！",
	},
	NICE_CATCH = {
		id = "NICE_CATCH",
		zh = "接得好！",
		en = "Nice catch!",
		ja = "ナイスキャッチ！",
	},
	HAHA_SORRY = {
		id = "HAHA_SORRY",
		zh = "唔好意思！",
		en = "Haha sorry!",
		ja = "ごめんごめん！",
	},
}

local WEATHER_LABELS: { [Types.WeatherKind]: { zh: string, en: string, targetRain: number } } = {
	ClearNeon = { zh = "晴朗", en = "CLEAR", targetRain = 0.0 },
	HumidHaze = { zh = "薄霧", en = "HUMID", targetRain = 0.0 },
	LightRain = { zh = "微雨", en = "LIGHT RAIN", targetRain = 0.48 },
	MonsoonStorm = { zh = "暴雨", en = "MONSOON", targetRain = 1.0 },
}

-- Deterministic 3-act weather arcs rotated per shift so every match feels alive & readable
local SHIFT_WEATHER_ARCS: { { Types.WeatherKind } } = {
	{ "HumidHaze", "LightRain", "MonsoonStorm" },
	{ "ClearNeon", "HumidHaze", "ClearNeon" },
	{ "LightRain", "MonsoonStorm", "HumidHaze" },
	{ "HumidHaze", "ClearNeon", "LightRain" },
}

local clockHour = 18.5
local currentWeather: Types.WeatherKind = "LightRain"
local rainIntensity = 0.48
local shiftArcIdx = 1
local shiftStartClock = 0
local shiftTotalSecs = 270
local isShiftRunning = false
local lightningSeq = 0
local nextLightningClock = 0
local rng = Random.new()

local lastCalloutClock: { [number]: number } = {}
local onPlayerCalloutHook: ((player: Player, calloutId: Types.CalloutId, worldPos: Vector3) -> ())? = nil

local sendCalloutRemote: RemoteEvent
local broadcastCalloutRemote: RemoteEvent

local function getTimeOfDayLabel(hour: number): (string, string)
	if hour >= 6.0 and hour < 11.5 then
		return "清晨", "MORNING"
	elseif hour >= 11.5 and hour < 16.5 then
		return "正午", "NOON"
	elseif hour >= 16.5 and hour < 19.5 then
		return "黃昏", "DUSK"
	else
		return "深夜", "NIGHT"
	end
end

local function publishAttributes()
	local todZh, todEn = getTimeOfDayLabel(clockHour)
	local wx = WEATHER_LABELS[currentWeather]
	local raining = rainIntensity >= 0.25

	ReplicatedStorage:SetAttribute("ClockHour", math.round(clockHour * 100) / 100)
	ReplicatedStorage:SetAttribute("WeatherState", currentWeather)
	ReplicatedStorage:SetAttribute("RainIntensity", math.round(rainIntensity * 100) / 100)
	ReplicatedStorage:SetAttribute("IsRaining", raining)

	local label = `{todZh} · {wx.zh} | {todEn} · {wx.en}`
	if ReplicatedStorage:GetAttribute("DiurnalWeatherLabel") ~= label then
		ReplicatedStorage:SetAttribute("DiurnalWeatherLabel", label)
	end
end

function WorldClockService.setAICalloutHook(fn: (player: Player, calloutId: Types.CalloutId, worldPos: Vector3) -> ())
	onPlayerCalloutHook = fn
end

function WorldClockService.emitBotCallout(botName: string, botId: string, calloutId: Types.CalloutId, worldPos: Vector3)
	if not broadcastCalloutRemote then
		return
	end
	local spec = CALLOUT_CATALOG[calloutId]
	if not spec then
		return
	end
	local payload: Types.CalloutBroadcastDTO = {
		senderId = `AI_{botId}`,
		senderName = botName,
		calloutId = calloutId,
		textZh = spec.zh,
		textEn = spec.en,
		textJa = spec.ja,
		worldPos = worldPos,
	}
	for _, recipient in Players:GetPlayers() do
		local rRoot = if recipient.Character
			then recipient.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			else nil
		if not rRoot or (rRoot.Position - worldPos).Magnitude <= 125.0 then
			broadcastCalloutRemote:FireClient(recipient, payload)
		end
	end
end

function WorldClockService.onShiftStarted(durationSecs: number)
	isShiftRunning = true
	shiftTotalSecs = math.max(60, durationSecs)
	shiftStartClock = os.clock()
	shiftArcIdx = (shiftArcIdx % #SHIFT_WEATHER_ARCS) + 1
	clockHour = 7.5
	currentWeather = SHIFT_WEATHER_ARCS[shiftArcIdx][1]
	nextLightningClock = os.clock() + rng:NextNumber(18.0, 28.0)
	publishAttributes()
end

function WorldClockService.onShiftEnded()
	isShiftRunning = false
	clockHour = 20.5
	currentWeather = "HumidHaze"
	publishAttributes()
end

function WorldClockService.init(remotesFolder: Folder)
	sendCalloutRemote = Instance.new("RemoteEvent")
	sendCalloutRemote.Name = "SendCallout"
	sendCalloutRemote.Parent = remotesFolder

	broadcastCalloutRemote = Instance.new("RemoteEvent")
	broadcastCalloutRemote.Name = "BroadcastCallout"
	broadcastCalloutRemote.Parent = remotesFolder

	ReplicatedStorage:SetAttribute("LightningSeq", 0)
	publishAttributes()

	sendCalloutRemote.OnServerEvent:Connect(function(player: Player, calloutIdRaw: unknown)
		if typeof(calloutIdRaw) ~= "string" then
			return
		end
		local now = os.clock()
		if now - (lastCalloutClock[player.UserId] or 0) < 1.1 then
			return
		end
		local spec = (CALLOUT_CATALOG :: any)[calloutIdRaw] :: CalloutSpec?
		if not spec then
			return
		end
		local char = player.Character
		local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
		if not root then
			return
		end
		lastCalloutClock[player.UserId] = now

		local payload: Types.CalloutBroadcastDTO = {
			senderId = `P_{player.UserId}`,
			senderName = player.DisplayName,
			calloutId = spec.id,
			textZh = spec.zh,
			textEn = spec.en,
			textJa = spec.ja,
			worldPos = root.Position,
		}

		-- Spatial broadcast within 120 studs (matching proximity voice neighborhood)
		for _, recipient in Players:GetPlayers() do
			local rRoot = if recipient.Character
				then recipient.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				else nil
			if recipient == player or (rRoot and (rRoot.Position - root.Position).Magnitude <= 120.0) then
				broadcastCalloutRemote:FireClient(recipient, payload)
			end
		end

		if onPlayerCalloutHook then
			onPlayerCalloutHook(player, spec.id, root.Position)
		end
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		lastCalloutClock[player.UserId] = nil
	end)

	-- 2 Hz Diurnal & Weather Interpolation Loop
	task.spawn(function()
		local DT = 0.5
		while true do
			task.wait(DT)
			local now = os.clock()

			if isShiftRunning then
				local elapsed = math.clamp(now - shiftStartClock, 0, shiftTotalSecs)
				local progress = elapsed / shiftTotalSecs
				-- Sweep smoothly from 07:30 Morning Hustle -> 23:15 Deep Neon Night across the 4.5m shift
				clockHour = (7.5 + progress * 15.75) % 24.0

				local arc = SHIFT_WEATHER_ARCS[shiftArcIdx]
				local actIdx = if progress < 0.36 then 1 elseif progress < 0.72 then 2 else 3
				currentWeather = arc[actIdx]
			else
				clockHour = (clockHour + DT * 0.04) % 24.0
			end

			local targetRain = WEATHER_LABELS[currentWeather].targetRain
			rainIntensity += (targetRain - rainIntensity) * math.clamp(DT * 0.45, 0, 1)
			if math.abs(targetRain - rainIntensity) < 0.01 then
				rainIntensity = targetRain
			end

			-- Trigger synchronized +0.22 contrast chiaroscuro lightning flash during MonsoonStorm!
			if currentWeather == "MonsoonStorm" and rainIntensity >= 0.75 and now >= nextLightningClock then
				lightningSeq += 1
				nextLightningClock = now + rng:NextNumber(20.0, 34.0)
				ReplicatedStorage:SetAttribute("LightningSeq", lightningSeq)
			end

			publishAttributes()
		end
	end)
end

return table.freeze(WorldClockService)
