--!strict
-- Phase 5 (`Gate M5`) — 100% Deterministic Direct-Buy Cosmetic Catalog, Ethical Zero-P2W Gamepasses,
-- 5 Post-Match Superlative Awards & 10 Roblox Milestone Badges
-- STRICT POLICY GUARANTEE: 0% Paid Random Items / 0% Lootboxes / 0% In-Match P2W Stat Boosts.

local CosmeticCatalogConfig = {}

export type CosmeticCategory = "Outfit" | "Umbrella" | "BellSFX" | "ParcelSkin"

export type CosmeticItemDef = {
	itemId: string,
	category: CosmeticCategory,
	tier: number, -- 1 ($400-$800), 2 ($1,200-$2,200), 3 ($3,500-$5,500)
	priceMetaCoins: number,
	titleZh: string,
	titleEn: string,
	descZh: string,
	descEn: string,
	previewHex: string,
	vipIncluded: boolean?,
}

export type GamepassDef = {
	passKey: "VIPCourierPack" | "PrivateServerPartyHost",
	gamePassId: number, -- Replace with published Studio GamePass Asset ID
	titleZh: string,
	titleEn: string,
	descZh: string,
	descEn: string,
	isZeroP2W: boolean,
}

export type BadgeDef = {
	badgeKey: string,
	badgeIndex: number,
	robloxBadgeId: number, -- Replace with published Studio Badge ID (0 = dry-run tracked in Profile)
	titleZh: string,
	titleEn: string,
	descZh: string,
	descEn: string,
}

export type SuperlativeDef = {
	awardId: "KingOfKowloon" | "RooftopSprinter" | "BrotherhoodSavior" | "CounterShowdownAce" | "AlleyTrickster",
	icon: string,
	titleZh: string,
	titleEn: string,
	metaCoinBonus: number,
	tubeStyle: "Amber" | "Jade" | "Vermilion",
}

-- 12 Deterministic Direct-Buy Cosmetics Across Tiers 1-3 (Exact Displayed Price, Zero RNG)
CosmeticCatalogConfig.Items = {
	-- Tier 1 ($400 - $800, 1-2 shifts)
	{
		itemId = "cap_kowloon_courier",
		category = "Outfit",
		tier = 1,
		priceMetaCoins = 450,
		titleZh = "城寨鴨舌送貨帽",
		titleEn = "Kowloon Courier Flat-Cap",
		descZh = "1987年光明街外賣仔經典格仔鴨舌帽",
		descEn = "Classic 1987 Kwong Ming St checkered courier cap",
		previewHex = "#8d6d38",
	},
	{
		itemId = "bell_brass_hawker",
		category = "BellSFX",
		tier = 1,
		priceMetaCoins = 400,
		titleZh = "街市黃銅搖鈴",
		titleEn = "Hawker Brass Hand-Bell",
		descZh = "清脆大井街銅鈴聲效 [Q]",
		descEn = "Crisp Great Well St brass dibs bell chime [Q]",
		previewHex = "#ffc56a",
	},
	{
		itemId = "umb_rwb_market",
		category = "Umbrella",
		tier = 1,
		priceMetaCoins = 550,
		titleZh = "紅白藍帆布大雨遮",
		titleEn = "Red-White-Blue Market Umbrella",
		descZh = "香港經典紅白藍條紋同遮避雨外觀 [U]",
		descEn = "Iconic HK red-white-blue striped shared umbrella [U]",
		previewHex = "#c82828",
	},
	{
		itemId = "parcel_red_string_kraft",
		category = "ParcelSkin",
		tier = 1,
		priceMetaCoins = 650,
		titleZh = "紅繩牛皮紙包",
		titleEn = "Red-Twine Kraft Parcel Wrap",
		descZh = "老字號藥房涼茶舖牛皮紙紮紅繩貨箱外觀",
		descEn = "Traditional herbalist kraft paper & red twine wrap",
		previewHex = "#b8874b",
	},

	-- Tier 2 ($1,200 - $2,200, 3-5 shifts)
	{
		itemId = "bell_bicycle_double",
		category = "BellSFX",
		tier = 2,
		priceMetaCoins = 1350,
		titleZh = "鳳凰單車雙響鈴",
		titleEn = "Twin-Chime Delivery Bike Bell",
		descZh = "送米單車雙連環清脆響鈴 [Q]",
		descEn = "Classic double-ring courier bicycle bell [Q]",
		previewHex = "#e6d48a",
	},
	{
		itemId = "apron_daipaidong_1987",
		category = "Outfit",
		tier = 2,
		priceMetaCoins = 1400,
		titleZh = "大牌檔油布圍裙裝",
		titleEn = "1987 Dai-Pai-Dong Waxed Apron",
		descZh = "防油防雨茶記伙記深綠圍裙制服",
		descEn = "Deep-jade waxed canvas cha-chaan-teng runner apron",
		previewHex = "#265947",
	},
	{
		itemId = "umb_waxed_oiled",
		category = "Umbrella",
		tier = 2,
		priceMetaCoins = 1600,
		titleZh = "手工桐油竹骨紙傘",
		titleEn = "Oiled-Bamboo Artisan Umbrella",
		descZh = "天后廟街老匠人手工桐油竹骨雨傘 [U]",
		descEn = "Hand-lacquered bamboo rib monsoon umbrella [U]",
		previewHex = "#d49a4a",
	},
	{
		itemId = "pack_bamboo_rattan",
		category = "Outfit",
		tier = 2,
		priceMetaCoins = 1950,
		titleZh = "手工藤織三層背架",
		titleEn = "Woven Rattan 3-Slot Backpack",
		descZh = "城寨山寨廠精編輕身藤織送貨背架",
		descEn = "Artisan Kowloon rattan 3-tier courier carry frame",
		previewHex = "#a67b4b",
	},

	-- Tier 3 ($3,500 - $5,500, 8-12 shifts)
	{
		itemId = "jacket_neon_express",
		category = "Outfit",
		tier = 3,
		priceMetaCoins = 3800,
		titleZh = "城寨霓虹快遞風褸",
		titleEn = "Neon Express Windbreaker",
		descZh = "翡翠綠反光滾邊夜更皇牌快遞風褸 (VIP通行證亦附送)",
		descEn = "Jade-piped night-shift windbreaker (also in VIP Pass)",
		previewHex = "#3dff88",
		vipIncluded = true,
	},
	{
		itemId = "umb_jade_neon_rim",
		category = "Umbrella",
		tier = 3,
		priceMetaCoins = 4200,
		titleZh = "翡翠屈管光環雨遮",
		titleEn = "Jade Argon Rim-Lit Umbrella",
		descZh = "傘邊帶柔和翡翠霓虹光暈嘅夜雨神遮 [U]",
		descEn = "Jade argon edge-lit canopy for night monsoon runs [U]",
		previewHex = "#14e06a",
	},
	{
		itemId = "bell_vintage_tram",
		category = "BellSFX",
		tier = 3,
		priceMetaCoins = 4500,
		titleZh = "懷舊叮叮電車銅鐘",
		titleEn = "Vintage HK Ding-Ding Tram Bell",
		descZh = "港島經典叮叮電車雙踏重銅鐘聲 [Q]",
		descEn = "Iconic Hong Kong double-pedal tram gong [Q]",
		previewHex = "#ffb020",
	},
	{
		itemId = "parcel_imperial_brocade",
		category = "ParcelSkin",
		tier = 3,
		priceMetaCoins = 4900,
		titleZh = "御宴金絲錦盒包裝",
		titleEn = "Imperial Gold-Brocade Banquet Box",
		descZh = "酒樓御宴級朱紅燙金絲綢貨箱外觀",
		descEn = "Cinnabar & gold-brocade banquet delivery case",
		previewHex = "#ff4a38",
	},
} :: { CosmeticItemDef }

CosmeticCatalogConfig.Gamepasses = {
	{
		passKey = "VIPCourierPack",
		gamePassId = 0,
		titleZh = "皇牌快遞員通行證 (零數值加成)",
		titleEn = "VIP Courier Pack (Zero P2W)",
		descZh = "附送「城寨霓虹快遞風褸」+ 結算士多幣 ×1.5 (絕不影響比賽跑速或單價)",
		descEn = "Unlocks Neon Windbreaker + 1.5x Meta-Coins (0% match speed/cash advantage)",
		isZeroP2W = true,
	},
	{
		passKey = "PrivateServerPartyHost",
		gamePassId = 0,
		titleZh = "私人派對房主控制器",
		titleEn = "Private Server Party Host",
		descZh = "喺私人伺服器自訂日夜天氣鎖定同開工模式，方便朋友直播開局",
		descEn = "Unlock custom weather & shift controls in Private Servers for friend nights",
		isZeroP2W = true,
	},
} :: { GamepassDef }

CosmeticCatalogConfig.Superlatives = {
	{
		awardId = "KingOfKowloon",
		icon = "👑",
		titleZh = "城寨送貨王",
		titleEn = "KING OF KOWLOON",
		metaCoinBonus = 50,
		tubeStyle = "Amber",
	},
	{
		awardId = "RooftopSprinter",
		icon = "⚡",
		titleZh = "天台飛毛腿",
		titleEn = "ROOFTOP SPRINTER",
		metaCoinBonus = 50,
		tubeStyle = "Amber",
	},
	{
		awardId = "BrotherhoodSavior",
		icon = "🤝",
		titleZh = "義氣救貨手",
		titleEn = "BROTHERHOOD SAVIOR",
		metaCoinBonus = 50,
		tubeStyle = "Jade",
	},
	{
		awardId = "CounterShowdownAce",
		icon = "🔔",
		titleZh = "街頭搶單霸",
		titleEn = "SHOWDOWN ACE",
		metaCoinBonus = 50,
		tubeStyle = "Vermilion",
	},
	{
		awardId = "AlleyTrickster",
		icon = "🎭",
		titleZh = "橫巷整蠱王",
		titleEn = "ALLEY TRICKSTER",
		metaCoinBonus = 50,
		tubeStyle = "Vermilion",
	},
} :: { SuperlativeDef }

CosmeticCatalogConfig.Badges = {
	{
		badgeKey = "RookieFirstRun",
		badgeIndex = 1,
		robloxBadgeId = 0,
		titleZh = "新丁開張",
		titleEn = "Rookie First Run",
		descZh = "完成人生第一張城寨外賣單",
		descEn = "Complete your very first Walled City delivery",
	},
	{
		badgeKey = "FirstShiftVictory",
		badgeIndex = 2,
		robloxBadgeId = 0,
		titleZh = "頭籌送貨王",
		titleEn = "Top of the Shift",
		descZh = "喺任何一更贏得全場第一或隊伍勝利",
		descEn = "Finish #1 or win a crew shift",
	},
	{
		badgeKey = "CounterShowdownVictor",
		badgeIndex = 3,
		robloxBadgeId = 0,
		titleZh = "搶單快手",
		titleEn = "Showdown Victor",
		descZh = "贏出一次 1.6 秒狂撳響鈴搶單對決",
		descEn = "Win a 1.6s Bell-Mash Counter Showdown",
	},
	{
		badgeKey = "BrotherhoodRelaySplit",
		badgeIndex = 4,
		robloxBadgeId = 0,
		titleZh = "雙贏義氣仔女",
		titleEn = "Brotherhood Relay",
		descZh = "透過拋接力完成一單 85% 雙贏義氣分紅",
		descEn = "Complete an 85% Win-Win Brotherhood Relay delivery",
	},
	{
		badgeKey = "MidAirClutchSavior",
		badgeIndex = 5,
		robloxBadgeId = 0,
		titleZh = "飛身救貨",
		titleEn = "Mid-Air Clutch Savior",
		descZh = "喺 0.9 秒半空拋飛時間內成功救起隊友跌出嘅包裹",
		descEn = "Catch a fumbled parcel mid-air within its 0.9s hang-time",
	},
	{
		badgeKey = "GoldenVipInterceptor",
		badgeIndex = 6,
		robloxBadgeId = 0,
		titleZh = "御宴截糊",
		titleEn = "Golden VIP Interceptor",
		descZh = "成功截劫落地超過 1.5 秒嘅 ★ 御宴金單",
		descEn = "Intercept a rival's fumbled Golden VIP banquet order",
	},
	{
		badgeKey = "SharedUmbrellaAlly",
		badgeIndex = 7,
		robloxBadgeId = 0,
		titleZh = "風雨同路",
		titleEn = "Under One Umbrella",
		descZh = "喺暴雨更為身邊街坊撐起 6 格同遮避雨圈",
		descEn = "Shelter a fellow courier inside your 6-stud Shared Umbrella cone",
	},
	{
		badgeKey = "HeavyTandemFinisher",
		badgeIndex = 8,
		robloxBadgeId = 0,
		titleZh = "雙人合抬",
		titleEn = "Heavy Tandem Duo",
		descZh = "同拍檔合力送達一單 👥 雙人擔挑大冰磚",
		descEn = "Deliver a Heavy Tandem Ice Crate alongside a partner",
	},
	{
		badgeKey = "KaiTakQuotaCleared",
		badgeIndex = 9,
		robloxBadgeId = 0,
		titleZh = "啟德達標",
		titleEn = "Kai Tak Rush Cleared",
		descZh = "喺啟德趕貨合作模式全服合力達成目標金額",
		descEn = "Clear the server-wide quota in Co-Op Kai Tak Rush",
	},
	{
		badgeKey = "ThousandDollarLegend",
		badgeIndex = 10,
		robloxBadgeId = 0,
		titleZh = "千元傳奇快遞王",
		titleEn = "HK$1,000 Shift Legend",
		descZh = "單更個人送貨總收入突破 HK$1,000",
		descEn = "Earn HK$1,000 or more in a single 4.5-minute shift",
	},
} :: { BadgeDef }

local itemsById: { [string]: CosmeticItemDef } = {}
for _, item in CosmeticCatalogConfig.Items do
	itemsById[item.itemId] = item
end

function CosmeticCatalogConfig.getItem(itemId: string): CosmeticItemDef?
	return itemsById[itemId]
end

return table.freeze(CosmeticCatalogConfig)
