--!strict
-- Task P6.2 & Task P6.1 — Shared Live-Ops Economy & Lag-Compensation Attribute Schema (`LiveOpsTuningConfig`)
-- Reads clamped server-authoritative `LiveOps_*` attributes from `ReplicatedStorage` so staged soft-launch
-- (`500-1,000 CCU`) telemetry adjustments apply live across active servers with zero restarts or code redeploys.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Constants = require(script.Parent:WaitForChild("Constants"))

local LiveOpsTuningConfig = {}

export type TuningSnapshot = {
	rushWaveIntervalSecs: number,
	vendingPriceMult: number,
	maxPayoutMultiplier: number,
	streakStepScale: number,
	aiRivalDifficultyMult: number,
	coopQuotaPerRunner: number,
	lagCompMaxRewindMs: number,
	dibsPingGraceSecs: number,
	showdownSettleGraceSecs: number,
	softLaunchStage: string,
}

LiveOpsTuningConfig.DEFAULTS = {
	LiveOps_RushWaveIntervalSecs = 60,
	LiveOps_VendingPriceMult = 1.00,
	LiveOps_MaxPayoutMultiplier = Constants.MAX_PAYOUT_MULTIPLIER, -- 3.50
	LiveOps_StreakStepScale = 1.00,
	LiveOps_AIRivalDifficultyMult = 1.00,
	LiveOps_CoOpQuotaPerRunner = 420,
	LiveOps_LagCompMaxRewindMs = 250,
	LiveOps_DibsPingGraceSecs = 0.22,
	LiveOps_ShowdownSettleGraceSecs = 0.25,
	LiveOps_SoftLaunchStage = "GLOBAL_LAUNCH_READY",
}

local BASE_STREAK_STEPS = { 1.0, 1.1, 1.25, 1.4, 1.5 }

local function readClampedNumber(attrName: string, fallback: number, minVal: number, maxVal: number): number
	local raw = ReplicatedStorage:GetAttribute(attrName)
	local num = if typeof(raw) == "number" then raw else tonumber(raw)
	if not num or num ~= num then
		return fallback
	end
	return math.clamp(num, minVal, maxVal)
end

function LiveOpsTuningConfig.getRushWaveIntervalSecs(): number
	return math.round(readClampedNumber("LiveOps_RushWaveIntervalSecs", 60, 30, 120))
end

function LiveOpsTuningConfig.getVendingPriceMult(): number
	return readClampedNumber("LiveOps_VendingPriceMult", 1.00, 0.60, 1.50)
end

function LiveOpsTuningConfig.getMaxPayoutMultiplier(): number
	return readClampedNumber("LiveOps_MaxPayoutMultiplier", Constants.MAX_PAYOUT_MULTIPLIER, 2.00, 4.50)
end

function LiveOpsTuningConfig.getStreakStepScale(): number
	return readClampedNumber("LiveOps_StreakStepScale", 1.00, 0.50, 1.60)
end

function LiveOpsTuningConfig.getStreakMultiplier(streakIndex: number): number
	local idx = math.clamp(math.floor(streakIndex), 1, #BASE_STREAK_STEPS)
	local base = BASE_STREAK_STEPS[idx] or 1.0
	local scale = LiveOpsTuningConfig.getStreakStepScale()
	return 1.0 + (base - 1.0) * scale
end

function LiveOpsTuningConfig.getMaxStreakSteps(): number
	return #BASE_STREAK_STEPS
end

function LiveOpsTuningConfig.getAIRivalDifficultyMult(): number
	return readClampedNumber("LiveOps_AIRivalDifficultyMult", 1.00, 0.65, 1.35)
end

function LiveOpsTuningConfig.getCoOpQuotaPerRunner(): number
	return math.round(readClampedNumber("LiveOps_CoOpQuotaPerRunner", 420, 240, 700))
end

function LiveOpsTuningConfig.getMaxRewindSecs(): number
	local ms = readClampedNumber("LiveOps_LagCompMaxRewindMs", 250, 100, 350)
	return ms / 1000.0
end

function LiveOpsTuningConfig.getDibsPingGraceSecs(): number
	return readClampedNumber("LiveOps_DibsPingGraceSecs", 0.22, 0.05, 0.40)
end

function LiveOpsTuningConfig.getShowdownSettleGraceSecs(): number
	return readClampedNumber("LiveOps_ShowdownSettleGraceSecs", 0.25, 0.05, 0.40)
end

function LiveOpsTuningConfig.getSoftLaunchStage(): string
	local raw = ReplicatedStorage:GetAttribute("LiveOps_SoftLaunchStage")
	if typeof(raw) == "string" and #raw > 0 then
		return raw
	end
	return "GLOBAL_LAUNCH_READY"
end

function LiveOpsTuningConfig.readSnapshot(): TuningSnapshot
	return {
		rushWaveIntervalSecs = LiveOpsTuningConfig.getRushWaveIntervalSecs(),
		vendingPriceMult = LiveOpsTuningConfig.getVendingPriceMult(),
		maxPayoutMultiplier = LiveOpsTuningConfig.getMaxPayoutMultiplier(),
		streakStepScale = LiveOpsTuningConfig.getStreakStepScale(),
		aiRivalDifficultyMult = LiveOpsTuningConfig.getAIRivalDifficultyMult(),
		coopQuotaPerRunner = LiveOpsTuningConfig.getCoOpQuotaPerRunner(),
		lagCompMaxRewindMs = math.round(LiveOpsTuningConfig.getMaxRewindSecs() * 1000),
		dibsPingGraceSecs = LiveOpsTuningConfig.getDibsPingGraceSecs(),
		showdownSettleGraceSecs = LiveOpsTuningConfig.getShowdownSettleGraceSecs(),
		softLaunchStage = LiveOpsTuningConfig.getSoftLaunchStage(),
	}
end

return table.freeze(LiveOpsTuningConfig)
