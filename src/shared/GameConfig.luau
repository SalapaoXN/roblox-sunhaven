--!strict
-- GameConfig.luau
-- Core constants, palette, rarity colors, XP curve, CP formula, forge rates, and zone definitions.
-- Ported & expanded from public/games/sunhaven-chronicles/data.js

local GameConfig = {}

GameConfig.SAVE_VERSION = 1
GameConfig.MAX_LEVEL = 50
GameConfig.AWAKENING_LEVEL = 15
GameConfig.MAX_SKILL_RANK = 5
GameConfig.INV_MAX = 24
GameConfig.FORGE_MAX = 10

-- Design Palette (matches .agents/skills/roblox-design/SKILL.md)
GameConfig.PALETTE = {
	DeepObsidian = Color3.fromRGB(14, 18, 28),
	PanelTransparency = 0.08,
	SlateNight = Color3.fromRGB(24, 30, 46),
	SunGold = Color3.fromRGB(212, 166, 74),
	Cream = Color3.fromRGB(245, 238, 220),
	BrightGold = Color3.fromRGB(242, 207, 116),
	BorderThickness = 1.5,
	BorderThicknessBold = 2.0,
	StaggerYellow = Color3.fromRGB(250, 204, 21),
	HpRed = Color3.fromRGB(230, 72, 46),
	MpBlue = Color3.fromRGB(58, 123, 213),
	ExpGold = Color3.fromRGB(242, 207, 116),
}

-- Combat Game-Feel Constants
GameConfig.COMBAT = {
	HitstopHeavy = 0.04,
	CritScale = 1.4,
	CritMultBase = 1.7,
	MaxCritChance = 0.75,
	HitFlashDuration = 0.12,
	ShakeLight = 0.25,
	ShakeHeavy = 0.65,
}

-- Rarity Definitions (Common -> Mythic)
GameConfig.RARITY_ORDER = { "common", "uncommon", "rare", "epic", "legendary", "mythic" }

GameConfig.RARITIES = {
	common = {
		id = "common",
		label = "Common",
		thai = "ธรรมดา",
		color = Color3.fromRGB(180, 186, 198),
		mult = 1.0,
		bonusCount = 0,
		sellMult = 1.0,
		transferPenalty = 0,
		salvage = 0,
	},
	uncommon = {
		id = "uncommon",
		label = "Uncommon",
		thai = "ดี",
		color = Color3.fromRGB(76, 209, 124),
		mult = 1.25,
		bonusCount = 1,
		sellMult = 1.7,
		transferPenalty = 0,
		salvage = 0,
	},
	rare = {
		id = "rare",
		label = "Rare",
		thai = "หายาก",
		color = Color3.fromRGB(74, 163, 255),
		mult = 1.6,
		bonusCount = 2,
		sellMult = 2.8,
		transferPenalty = 2,
		salvage = 1,
	},
	epic = {
		id = "epic",
		label = "Epic",
		thai = "มหากาพย์",
		color = Color3.fromRGB(185, 103, 255),
		mult = 2.1,
		bonusCount = 3,
		sellMult = 4.5,
		transferPenalty = 4,
		salvage = 2,
	},
	legendary = {
		id = "legendary",
		label = "Legendary",
		thai = "ตำนาน",
		color = Color3.fromRGB(255, 190, 64),
		mult = 3.2,
		bonusCount = 4,
		sellMult = 8.0,
		transferPenalty = nil,
		salvage = 5,
	},
	mythic = {
		id = "mythic",
		label = "Mythic",
		thai = "เทวะ",
		color = Color3.fromRGB(255, 75, 92),
		mult = 4.5,
		bonusCount = 5,
		sellMult = 14.0,
		transferPenalty = nil,
		salvage = 10,
	},
}

-- Core Stats Info
GameConfig.STAT_ORDER = { "str", "agi", "int", "vit" }
GameConfig.STAT_INFO = {
	str = { label = "STR", thai = "พลังกาย", desc = "Increases physical ATK (Knight) and slight bow damage." },
	agi = { label = "AGI", thai = "ความคล่อง", desc = "Increases Crit chance, attack speed, and movement speed." },
	int = { label = "INT", thai = "สติปัญญา", desc = "Increases magic ATK, Max MP, and skill power for all classes." },
	vit = { label = "VIT", thai = "ความอึด", desc = "Increases Max HP and DEF." },
}

-- Forge Rates (+0 -> +1 through +9 -> +10)
-- Exact rates from data.js: [1, 1, 1, 0.95, 0.85, 0.75, 0.65, 0.55, 0.45, 0.38]
GameConfig.FORGE_RATES = {
	[0] = 1.00,
	[1] = 1.00,
	[2] = 1.00,
	[3] = 0.95,
	[4] = 0.85,
	[5] = 0.75,
	[6] = 0.65,
	[7] = 0.55,
	[8] = 0.45,
	[9] = 0.38,
}

-- Trait Reroll Rates (by tier weight)
GameConfig.TRAIT_REROLL_COST = {
	gold = 150,
	shards = 2,
}

GameConfig.TRAIT_TIER_RATES = {
	common = 0.42,
	uncommon = 0.30,
	rare = 0.17,
	epic = 0.08,
	legendary = 0.025,
	mythic = 0.005,
}

-- Zones (Sunhaven Plaza, Verdant Meadow, Moonlit Ruins, Ember Spire)
GameConfig.ZONE_ORDER = { "meadow", "ruins", "spire" }
GameConfig.ZONES = {
	town = {
		id = "town",
		name = "Sunhaven Plaza",
		thai = "ลานเมืองซันเฮเวน",
		safe = true,
		rec = 0,
		minLv = 0,
		maxLv = 50,
		theme = "town",
	},
	meadow = {
		id = "meadow",
		name = "Verdant Meadow",
		thai = "ทุ่งหญ้าเขียวขจี",
		safe = false,
		rec = 1,
		minLv = 1,
		maxLv = 10,
		mult = 1.0,
		theme = "meadow",
		monsters = {
			{ id = "slime", weight = 5 },
			{ id = "shaman", weight = 3 },
			{ id = "boar", weight = 3 },
		},
		spawnCount = 16,
		boss = "mossking",
	},
	ruins = {
		id = "ruins",
		name = "Moonlit Ruins",
		thai = "ซากปรักหักพังแสงจันทร์",
		safe = false,
		rec = 10,
		minLv = 10,
		maxLv = 25,
		mult = 2.6,
		theme = "ruins",
		monsters = {
			{ id = "bat", weight = 4 },
			{ id = "wisp", weight = 3 },
			{ id = "golem", weight = 3 },
		},
		spawnCount = 18,
		boss = "malakor",
	},
	spire = {
		id = "spire",
		name = "Ember Spire",
		thai = "หอคอยเพลิงอัคคี",
		safe = false,
		rec = 25,
		minLv = 25,
		maxLv = 50,
		mult = 5.2,
		theme = "spire",
		monsters = {
			{ id = "imp", weight = 4 },
			{ id = "hound", weight = 3 },
			{ id = "obsidian", weight = 3 },
		},
		spawnCount = 20,
		boss = "ignis",
	},
}

-- XP Curve: Math.round(55 * Math.pow(lv, 1.55))
function GameConfig.expToNext(level: number): number
	local lv = math.max(1, math.floor(level))
	return math.round(55 * (lv ^ 1.55))
end

-- Expected Player DPS (used for dynamic monster/boss scaling)
function GameConfig.expectedPlayerDps(level: number): number
	local lv = math.max(1, level)
	local prim = 7 + lv * 2.1
	local wp = 8 + math.min(10, (lv - 1) * 0.22) * 6
	local atk = wp + prim * 2.25 + lv * 1.55
	local spd = 1 + math.min(1.0, (4 + lv * 0.45) * 0.018)
	local crit = 1 + math.min(0.45, 0.06 + lv * 0.006)
	return (atk * spd * crit * 1.12) / 0.45
end

-- Weapon Power & Forge Bonus
function GameConfig.weaponPower(forgeLv: number): number
	local f = math.max(0, math.min(GameConfig.FORGE_MAX, forgeLv or 0))
	local p = 8 + f * 5
	if f > 5 then
		p += (f - 5) * 4
	end
	return p
end

function GameConfig.forgeBonus(forgeLv: number): number
	local f = math.max(0, math.min(GameConfig.FORGE_MAX, forgeLv or 0))
	local p = f * 5
	if f > 5 then
		p += (f - 5) * 4
	end
	return p
end

function GameConfig.forgeCost(currentLv: number)
	local lv = math.max(0, currentLv or 0)
	return {
		gold = math.round(40 * ((lv + 1) ^ 1.7)),
		shards = if lv < 2 then 0 else lv - 1,
		rate = GameConfig.FORGE_RATES[lv] or 0.30,
	}
end

function GameConfig.forgeTier(forgeLv: number)
	if forgeLv >= 9 then
		return { name = "Legendary", thai = "ตำนาน", color = GameConfig.RARITIES.legendary.color, vfxTier = 2 }
	elseif forgeLv >= 8 then
		return { name = "Masterwork", thai = "วิจิตร", color = GameConfig.RARITIES.mythic.color, vfxTier = 2 }
	elseif forgeLv >= 6 then
		return { name = "Epic", thai = "มหากาพย์", color = GameConfig.RARITIES.epic.color, vfxTier = 1 }
	elseif forgeLv >= 5 then
		return { name = "Radiant", thai = "เปล่งประกาย", color = GameConfig.PALETTE.BrightGold, vfxTier = 1 }
	elseif forgeLv >= 3 then
		return { name = "Rare", thai = "หายาก", color = GameConfig.RARITIES.rare.color, vfxTier = 0 }
	elseif forgeLv >= 1 then
		return { name = "Uncommon", thai = "ดี", color = GameConfig.RARITIES.uncommon.color, vfxTier = 0 }
	end
	return { name = "Common", thai = "ธรรมดา", color = GameConfig.RARITIES.common.color, vfxTier = 0 }
end

-- CP (Combat Power) Formula: atk*4 + maxHp*0.6 + def*6 + crit*400 + lv*25
function GameConfig.calculateCP(atk: number, maxHp: number, def: number, crit: number, level: number): number
	return math.round(atk * 4 + maxHp * 0.6 + def * 6 + crit * 400 + level * 25)
end

-- Skill rank scaling
function GameConfig.skillRankPower(rank: number): number
	return 1 + (math.max(1, rank) - 1) * 0.2
end

function GameConfig.skillRankCd(baseCd: number, rank: number): number
	return baseCd * (1 - (math.max(1, rank) - 1) * 0.08)
end

return GameConfig
