--!strict
-- Task P5.3 — Server LocalizationTable Loader (`EN` / `ZH-HK` / `JA`) & `AnalyticsService` Funnels
-- Mounts all 212 compliant trilingual entries onto `LocalizationService` and instruments the 9
-- Master Plan Section 7.5 retention, onboarding, economy, and mobile FPS telemetry funnels.

local AnalyticsService = game:GetService("AnalyticsService")
local LocalizationService = game:GetService("LocalizationService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LocalizationConfig = require(Shared:WaitForChild("Config"):WaitForChild("LocalizationConfig"))

local TelemetryAndLocalizationService = {}

export type FunnelName =
	"FTUE_FirstDelivery"
	| "ModeVote_Selected"
	| "AICourier_SoloRetention"
	| "RushDistrict_ShowdownRate"
	| "VIP_InterceptCount"
	| "AlleySabotage_TriggerRate"
	| "Vending_GadgetPurchased"
	| "Relay_ClutchSaveRate"
	| "Client_FPSBucket_Mobile"

local lastFpsReportAt: { [number]: number } = {}

local function mountLocalizationTable()
	local existing = LocalizationService:FindFirstChild("WalledCityLocalizationTable")
	if existing then
		existing:Destroy()
	end

	local locTable = Instance.new("LocalizationTable")
	locTable.Name = "WalledCityLocalizationTable"
	locTable.SourceLocaleId = "en"

	pcall(function()
		locTable:SetEntries(LocalizationConfig.entries)
	end)

	locTable.Parent = LocalizationService
end

function TelemetryAndLocalizationService.logOnboardingStep(player: Player, stepNumber: number, stepName: string)
	pcall(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, stepNumber, stepName)
	end)
end

function TelemetryAndLocalizationService.logFunnelEvent(
	player: Player?,
	funnelName: FunnelName,
	stepNumber: number,
	stepLabel: string
)
	pcall(function()
		if player then
			AnalyticsService:LogFunnelStepEvent(player, funnelName, tostring(player.UserId), stepNumber, stepLabel)
		else
			AnalyticsService:LogCustomEvent(nil :: any, funnelName, stepNumber)
		end
	end)
end

function TelemetryAndLocalizationService.logMetaCoinEconomy(
	player: Player,
	isEarn: boolean,
	amount: number,
	endingBalance: number,
	transactionSku: string
)
	if amount <= 0 then
		return
	end
	pcall(function()
		local flowType = if isEarn
			then Enum.AnalyticsEconomyFlowType.Source
			else Enum.AnalyticsEconomyFlowType.Sink
		AnalyticsService:LogEconomyEvent(
			player,
			flowType,
			"MetaCoins",
			amount,
			endingBalance,
			Enum.AnalyticsEconomyTransactionType.Gameplay.Name,
			transactionSku
		)
	end)
end

function TelemetryAndLocalizationService.init(remotesFolder: Folder)
	mountLocalizationTable()

	local reportFpsRemote = Instance.new("RemoteEvent")
	reportFpsRemote.Name = "ReportClientFPSBucket"
	reportFpsRemote.Parent = remotesFolder

	reportFpsRemote.OnServerEvent:Connect(function(player: Player, bucketRaw: unknown, isTouchRaw: unknown)
		if typeof(bucketRaw) ~= "string" then
			return
		end
		local now = os.clock()
		if now - (lastFpsReportAt[player.UserId] or 0) < 25.0 then
			return
		end
		lastFpsReportAt[player.UserId] = now

		local platformTag = if isTouchRaw == true then "MobileTouch" else "DesktopConsole"
		local cleanBucket = string.sub(bucketRaw, 1, 24)
		TelemetryAndLocalizationService.logFunnelEvent(
			player,
			"Client_FPSBucket_Mobile",
			1,
			`{platformTag}:{cleanBucket}`
		)
	end)
end

return table.freeze(TelemetryAndLocalizationService)
