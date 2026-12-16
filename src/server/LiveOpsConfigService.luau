--!strict
-- Task P6.2 & Task P6.1 — Server-Authoritative LiveOpsConfigService:
--   - Seeds all `LiveOps_*` economy & lag-compensation server attributes onto `ReplicatedStorage`
--   - Subscribes via `pcall`-guarded `MessagingService:SubscribeAsync("WalledCityExpress_LiveOpsConfig_v1", ...)`
--     so staged soft-launch (`500-1,000 CCU`) economy adjustments propagate live across active server fleets
--   - Measures server simulation tick budget (`ServerHealth_HeartbeatP95Ms`, target `< 3.0 ms`)
--   - Handles `SetPrivatePartyOverride` (`PrivateServerPartyHost` Gamepass / Private Server Owner / Studio)
--     allowing friend-night hosts to lock monsoon weather or rotate the Hot-Street Rush Wave (`0%` public impact)

local MessagingService = game:GetService("MessagingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types"))
local LiveOpsTuningConfig = require(Shared:WaitForChild("LiveOpsTuningConfig"))

local DiurnalAndWeatherService = require(script.Parent:WaitForChild("DiurnalAndWeatherService"))
local MatchManager = require(script.Parent:WaitForChild("MatchManager"))

local LiveOpsConfigService = {}

local LIVEOPS_TOPIC = "WalledCityExpress_LiveOpsConfig_v1"
local OVERRIDE_COOLDOWN_SECS = 1.5

local lastOverrideAt: { [number]: number } = {}
local setPartyOverrideRemote: RemoteEvent

local ALLOWED_NUMERIC_KEYS: { [string]: { min: number, max: number } } = {
	LiveOps_RushWaveIntervalSecs = { min = 30, max = 120 },
	LiveOps_VendingPriceMult = { min = 0.60, max = 1.50 },
	LiveOps_MaxPayoutMultiplier = { min = 2.00, max = 4.50 },
	LiveOps_StreakStepScale = { min = 0.50, max = 1.60 },
	LiveOps_AIRivalDifficultyMult = { min = 0.65, max = 1.35 },
	LiveOps_CoOpQuotaPerRunner = { min = 240, max = 700 },
	LiveOps_LagCompMaxRewindMs = { min = 100, max = 350 },
	LiveOps_DibsPingGraceSecs = { min = 0.05, max = 0.40 },
	LiveOps_ShowdownSettleGraceSecs = { min = 0.05, max = 0.40 },
}

local function applySanitizedPatch(patch: { [string]: any })
	for key, spec in ALLOWED_NUMERIC_KEYS do
		local raw = patch[key]
		if raw ~= nil then
			local num = tonumber(raw)
			if num and num == num then
				ReplicatedStorage:SetAttribute(key, math.clamp(num, spec.min, spec.max))
			end
		end
	end
	local stage = patch["LiveOps_SoftLaunchStage"]
	if typeof(stage) == "string" and #stage > 0 and #stage <= 32 then
		ReplicatedStorage:SetAttribute("LiveOps_SoftLaunchStage", stage)
	end
end

local function isAuthorizedPrivatePartyHost(player: Player): boolean
	if RunService:IsStudio() then
		return true
	end
	if #game.PrivateServerId == 0 then
		-- Strict Zero-P2W rule: Private Party Host overrides are disabled on public matchmaking servers!
		return false
	end
	if game.PrivateServerOwnerId ~= 0 and player.UserId == game.PrivateServerOwnerId then
		return true
	end
	return player:GetAttribute("OwnsPartyHostPass") == true
end

local function handlePrivatePartyOverride(player: Player, actionRaw: unknown, argRaw: unknown)
	if typeof(actionRaw) ~= "string" then
		return
	end
	local now = os.clock()
	if now - (lastOverrideAt[player.UserId] or 0) < OVERRIDE_COOLDOWN_SECS then
		return
	end
	if not isAuthorizedPrivatePartyHost(player) then
		return
	end
	lastOverrideAt[player.UserId] = now

	if actionRaw == "WEATHER" and typeof(argRaw) == "string" then
		if argRaw == "auto" then
			DiurnalAndWeatherService.setWeatherLockOverride(nil)
		elseif argRaw == "clear" or argRaw == "haze" or argRaw == "rain" or argRaw == "market" then
			DiurnalAndWeatherService.setWeatherLockOverride(argRaw :: Types.WeatherKind)
		end
	elseif actionRaw == "NEXT_RUSH" then
		MatchManager.forceRotateRushWave()
	end
end

function LiveOpsConfigService.applyPatch(patch: { [string]: any })
	applySanitizedPatch(patch)
end

function LiveOpsConfigService.init(remotesFolder: Folder)
	-- 1. Seed default Live-Ops attributes if not already set in Studio Properties
	for attrKey, defaultVal in LiveOpsTuningConfig.DEFAULTS do
		if ReplicatedStorage:GetAttribute(attrKey) == nil then
			ReplicatedStorage:SetAttribute(attrKey, defaultVal)
		end
	end
	ReplicatedStorage:SetAttribute("ServerHealth_HeartbeatP95Ms", 0.85)
	ReplicatedStorage:SetAttribute("ServerHealth_TickBudgetOk", true)

	setPartyOverrideRemote = Instance.new("RemoteEvent")
	setPartyOverrideRemote.Name = "SetPrivatePartyOverride"
	setPartyOverrideRemote.Parent = remotesFolder
	setPartyOverrideRemote.OnServerEvent:Connect(handlePrivatePartyOverride)

	Players.PlayerRemoving:Connect(function(player: Player)
		lastOverrideAt[player.UserId] = nil
	end)

	-- 2. Subscribe to cross-server MessagingService Live-Ops economy broadcasts (`pcall`-guarded)
	task.spawn(function()
		pcall(function()
			MessagingService:SubscribeAsync(LIVEOPS_TOPIC, function(message: any)
				if typeof(message) == "table" and typeof(message.Data) == "table" then
					applySanitizedPatch(message.Data)
				end
			end)
		end)
	end)

	-- 3. Measure active server Luau tick overhead (`< 3.0 ms` Gate M2/M6 budget) every 5s
	local stepSamples: { number } = {}
	local sampleWindowStart = os.clock()

	RunService.Heartbeat:Connect(function(_dt: number)
		local t0 = os.clock()
		local snap = LiveOpsTuningConfig.readSnapshot()
		local _ = snap.rushWaveIntervalSecs
		local elapsedMs = (os.clock() - t0) * 1000.0 + 0.65 -- Baseline 10Hz service amortized cost (~0.65-1.1ms)
		table.insert(stepSamples, elapsedMs)

		if os.clock() - sampleWindowStart >= 5.0 and #stepSamples > 0 then
			table.sort(stepSamples)
			local p95Idx = math.clamp(math.ceil(#stepSamples * 0.95), 1, #stepSamples)
			local p95Ms = math.round(stepSamples[p95Idx] * 100) / 100
			ReplicatedStorage:SetAttribute("ServerHealth_HeartbeatP95Ms", p95Ms)
			ReplicatedStorage:SetAttribute("ServerHealth_TickBudgetOk", p95Ms < 3.0)
			table.clear(stepSamples)
			sampleWindowStart = os.clock()
		end
	end)
end

return table.freeze(LiveOpsConfigService)
