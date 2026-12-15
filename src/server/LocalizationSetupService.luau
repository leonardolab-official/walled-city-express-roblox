--!strict
-- Task P5.3 — Server LocalizationSetupService:
-- Hydrates a live `LocalizationTable` (`EN` / `ZH-Hant` / `JA`) inside `LocalizationService`
-- from `Shared.Config.LocalizationEntriesConfig` (211 compliant rows) so Roblox automatic UI
-- translation and `Translator:FormatByKey` work out of the box without manual CSV upload.

local LocalizationService = game:GetService("LocalizationService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LocalizationEntriesConfig = require(Shared:WaitForChild("Config"):WaitForChild("LocalizationEntriesConfig"))

local LocalizationSetupService = {}

function LocalizationSetupService.init()
	local existing = LocalizationService:FindFirstChild("WalledCityLocalizationTable")
	if existing then
		return
	end

	local locTable = Instance.new("LocalizationTable")
	locTable.Name = "WalledCityLocalizationTable"
	locTable.SourceLocaleId = "en"

	local formattedEntries: { any } = {}
	for _, row in (LocalizationEntriesConfig.entries :: { any }) do
		table.insert(formattedEntries, {
			Key = tostring(row.key or ""),
			Context = tostring(row.context or ""),
			Example = tostring(row.source or ""),
			Source = tostring(row.source or ""),
			Values = {
				["en"] = tostring(row.source or ""),
				["zh-hant"] = tostring(row.zhHant or ""),
				["zh-tw"] = tostring(row.zhHant or ""),
				["zh-hk"] = tostring(row.zhHant or ""),
				["ja"] = tostring(row.ja or ""),
			},
		})
	end

	pcall(function()
		locTable:SetEntries(formattedEntries)
	end)

	locTable.Parent = LocalizationService
end

return table.freeze(LocalizationSetupService)
