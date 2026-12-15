--!strict
-- Task P5.3 — 100% Deterministic Direct-Buy 1987 HK Cosmetic Catalog, Zero-P2W Gamepasses & 10 Milestone Badges
-- Strictly complies with global PolicyService rules (UK/EU/NL/BE/All-Ages):
--   - ZERO paid random items, mystery crates, or probability tables
--   - ZERO in-match WalkSpeed, CarrySlot, or Cash-Payout advantages

local Types = require(script.Parent:WaitForChild("Types"))

local CosmeticCatalogConfig = {}

CosmeticCatalogConfig.ITEMS = {
	-- Tier 1 (400 - 800 Meta Coins · 1-2 Shifts)
	{
		id = "Cap_KowloonCanvas",
		category = "Hat",
		tier = 1,
		priceCoins = 450,
		titleZh = "九龍帆布鴨舌帽",
		titleEn = "Kowloon Canvas Cap",
		accentHex = "#c6a15a",
		descZh = "八十年代街坊速遞經典帆布帽",
		descEn = "Classic 1987 Kowloon canvas courier cap",
	},
	{
		id = "Umb_RedWhiteBlue",
		category = "Umbrella",
		tier = 1,
		priceCoins = 600,
		titleZh = "紅白藍膠布遮",
		titleEn = "Red-White-Blue Canopy",
		accentHex = "#ff4a38",
		descZh = "香港特色紅白藍防水油布雨遮",
		descEn = "Iconic HK red-white-blue woven tarp canopy",
	},
	{
		id = "Pack_WaxedSatchel",
		category = "Backpack",
		tier = 1,
		priceCoins = 700,
		titleZh = "油布派遞斜孭袋",
		titleEn = "Waxed Courier Satchel",
		accentHex = "#3dff88",
		descZh = "防雨帆布外賣單斜孭袋",
		descEn = "Monsoon-proof waxed canvas dispatch bag",
	},
	{
		id = "Bell_BrassDaiPaiDong",
		category = "BellSkin",
		tier = 1,
		priceCoins = 500,
		titleZh = "大排檔黃銅手鈴",
		titleEn = "Dai-Pai-Dong Brass Bell",
		accentHex = "#ffc56a",
		descZh = "清脆大排檔開路銅鈴外觀",
		descEn = "Polished street-stall brass Dibs bell finish",
	},

	-- Tier 2 (1,200 - 2,200 Meta Coins · 3-5 Shifts)
	{
		id = "Cap_NeonVisor87",
		category = "Hat",
		tier = 2,
		priceCoins = 1400,
		titleZh = "八七翡翠遮陽帽",
		titleEn = "'87 Jade Neon Visor",
		accentHex = "#3dff88",
		descZh = "透明翡翠綠膠片夜行遮陽帽",
		descEn = "Translucent Jade-tinted 1987 night-shift visor",
	},
	{
		id = "Umb_OiledPaperBamboo",
		category = "Umbrella",
		tier = 2,
		priceCoins = 1650,
		titleZh = "傳統油紙竹骨遮",
		titleEn = "Oiled-Paper Bamboo Umbrella",
		accentHex = "#ffc56a",
		descZh = "手工竹骨桐油紙雨遮",
		descEn = "Hand-crafted split-bamboo oiled-paper umbrella",
	},
	{
		id = "Pack_RattanDimSum",
		category = "Backpack",
		tier = 2,
		priceCoins = 1950,
		titleZh = "茶樓藤編蒸籠背架",
		titleEn = "Teahouse Rattan Steamer Rack",
		accentHex = "#d4b56a",
		descZh = "傳統茶樓點心竹藤雙層背架",
		descEn = "Woven rattan dim-sum steamer courier frame",
	},
	{
		id = "Bell_RubberDuckSuds",
		category = "BellSkin",
		tier = 2,
		priceCoins = 1800,
		titleZh = "黃鴨番梘泡響鈴",
		titleEn = "Rubber-Duck Suds Bell",
		accentHex = "#ffe066",
		descZh = "搞笑塑膠黃鴨造型響鈴（純外觀）",
		descEn = "Playful yellow bath-duck bell ornament (visual only)",
	},

	-- Tier 3 (3,500 - 5,500 Meta Coins · 8-12 Shifts)
	{
		id = "Cap_GoldenSifuHeadband",
		category = "Hat",
		tier = 3,
		priceCoins = 3600,
		titleZh = "老師傅金邊頭巾",
		titleEn = "Master Sifu Gold Headband",
		accentHex = "#ffe066",
		descZh = "城寨送貨老師傅刺繡金邊頭巾",
		descEn = "Embroidered gold-trim master runner headband",
	},
	{
		id = "Umb_JadeArgonTrail",
		category = "Umbrella",
		tier = 3,
		priceCoins = 4400,
		titleZh = "屈管翡翠霓虹遮",
		titleEn = "Jade Argon Neon Umbrella",
		accentHex = "#3dff88",
		descZh = "遮骨鑲嵌翡翠綠冷光燈管（純視覺）",
		descEn = "Jade neon-ribbed monsoon canopy (cosmetic glow only)",
	},
	{
		id = "Pack_ImperialClaypotBox",
		category = "Backpack",
		tier = 3,
		priceCoins = 4900,
		titleZh = "御宴紫砂保溫箱",
		titleEn = "Imperial Claypot Thermal Box",
		accentHex = "#ff4a38",
		descZh = "朱紅金漆御宴煲仔飯專用背箱",
		descEn = "Vermilion-and-brass banquet claypot carrier box",
	},
	{
		id = "Bell_VintageDingDingTram",
		category = "BellSkin",
		tier = 3,
		priceCoins = 5200,
		titleZh = "港島叮叮電車銅鐘",
		titleEn = "Vintage Ding-Ding Tram Bell",
		accentHex = "#ffc56a",
		descZh = "復古雙層電車叮叮銅鐘外觀",
		descEn = "Heritage double-decker tram gong ornament",
	},
} :: { Types.CosmeticItemSpecDTO }

-- Ethical Zero-P2W Gamepasses (Placeholder Roblox Asset IDs replace with published IDs in Studio)
CosmeticCatalogConfig.GAMEPASSES = {
	{
		id = "VIPCourierPack",
		gamepassId = 0,
		titleZh = "城寨金牌速遞通行證",
		titleEn = "VIP Courier Meta Pass",
		descZh = "專屬金漆制服 + 結算代幣 1.5x（絕不影響局內跑速或搶單）",
		descEn = "Exclusive Brass Uniform + 1.5x Meta Coins (Zero in-match stat boost)",
		isCosmeticOrMetaOnly = true,
	},
	{
		id = "PrivateServerPartyHost",
		gamepassId = 0,
		titleZh = "私人街坊派對房主證",
		titleEn = "Private Server Party Host",
		descZh = "私人伺服器自訂天氣、時長與道具機折扣",
		descEn = "Custom private-server weather, shift length & party presets",
		isCosmeticOrMetaOnly = true,
	},
	{
		id = "CantoneseStreetCallouts",
		gamepassId = 0,
		titleZh = "地道街坊吆喝語音包",
		titleEn = "1987 Street Callout Flair Pack",
		descZh = "解鎖懷舊茶餐廳霓虹對話框邊框（純社交外觀）",
		descEn = "Unlocks vintage cha-chaan-teng callout bubble frames",
		isCosmeticOrMetaOnly = true,
	},
} :: { Types.GamepassSpecDTO }

-- 10 Roblox BadgeService Milestones (Placeholder Badge IDs replace with published Studio IDs)
CosmeticCatalogConfig.BADGES = {
	{
		id = "FirstDelivery",
		badgeId = 0,
		icon = "📦",
		titleZh = "初入城寨 · First Errand",
		titleEn = "First Errand",
		descZh = "完成人生第一張城寨外賣單",
	},
	{
		id = "RooftopRunner",
		badgeId = 0,
		icon = "🦅",
		titleZh = "飛躍天台 · Rooftop Runner",
		titleEn = "Rooftop Runner",
		descZh = "單更完成 3 次天台捷徑或雙人托牆",
	},
	{
		id = "ShowdownChamp",
		badgeId = 0,
		icon = "🔔",
		titleZh = "響鈴搶單王 · Showdown Champ",
		titleEn = "Showdown Champ",
		descZh = "勝出一次 1.6 秒櫃檯搶單對決",
	},
	{
		id = "ClutchSavior",
		badgeId = 0,
		icon = "⚡",
		titleZh = "飛身救貨 · Mid-Air Savior",
		titleEn = "Mid-Air Savior",
		descZh = "於 0.9 秒半空成功接住隊友跌落包裹",
	},
	{
		id = "BrotherhoodSplit",
		badgeId = 0,
		icon = "🤝",
		titleZh = "雙贏義氣 · Brotherhood Split",
		titleEn = "Brotherhood Split",
		descZh = "完成一次雙贏 85% 義氣接力分紅",
	},
	{
		id = "KaiTakCleared",
		badgeId = 0,
		icon = "✈️",
		titleZh = "啟德達標 · Kai Tak Quota Cleared",
		titleEn = "Kai Tak Quota Cleared",
		descZh = "與全服街坊合力達成啟德趕貨目標",
	},
	{
		id = "KwongMingMenace",
		badgeId = 0,
		icon = "😈",
		titleZh = "光明街整蠱王 · Alley Trickster",
		titleEn = "Alley Trickster",
		descZh = "單更發動 3 次街巷機關或整蠱道具",
	},
	{
		id = "HeavyTandemDuo",
		badgeId = 0,
		icon = "👥",
		titleZh = "齊步擔挑 · Heavy Tandem Duo",
		titleEn = "Heavy Tandem Duo",
		descZh = "合力送達一張雙人擔挑大冰磚重貨",
	},
	{
		id = "MonsoonSurvivor",
		badgeId = 0,
		icon = "☔",
		titleZh = "風雨同路 · Monsoon Courier",
		titleEn = "Monsoon Courier",
		descZh = "於暴雨天氣下完成整更送貨並賺取 $200+",
	},
	{
		id = "WalledCityLegend",
		badgeId = 0,
		icon = "👑",
		titleZh = "城寨傳奇 · Walled City Legend",
		titleEn = "Walled City Legend",
		descZh = "累積送達 25 張城寨快遞訂單",
	},
} :: { Types.BadgeMilestoneSpecDTO }

local itemLookup: { [string]: Types.CosmeticItemSpecDTO } = {}
for _, item in CosmeticCatalogConfig.ITEMS do
	itemLookup[item.id] = item
end

function CosmeticCatalogConfig.getItem(itemId: string): Types.CosmeticItemSpecDTO?
	return itemLookup[itemId]
end

return table.freeze(CosmeticCatalogConfig)
