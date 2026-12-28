--!strict
-- StudioCommandBarInstaller.luau (PoE-2 Isometric Diorama & ARPG Dual-Globe UI Overhaul)
local ReplicatedStorage = game:GetService('ReplicatedStorage')
local ServerScriptService = game:GetService('ServerScriptService')
local StarterPlayer = game:GetService('StarterPlayer')
local StarterPlayerScripts = StarterPlayer:WaitForChild('StarterPlayerScripts')

local function ensureFolder(parent: Instance, name: string): Folder
	local existing = parent:FindFirstChild(name)
	if existing and existing:IsA('Folder') then
		return existing
	end
	local folder = Instance.new('Folder')
	folder.Name = name
	folder.Parent = parent
	return folder
end

local function ensureScript(parent: Instance, className: 'ModuleScript' | 'Script' | 'LocalScript', name: string, source: string): Instance
	local existing = parent:FindFirstChild(name)
	local inst: any
	if existing and existing.ClassName == className then
		inst = existing
	else
		if existing then
			existing:Destroy()
		end
		inst = Instance.new(className)
		inst.Name = name
		inst.Parent = parent
	end
	inst.Source = source
	return inst
end

local sharedFolder = ensureFolder(ReplicatedStorage, 'Shared')
local _remotesFolder = ensureFolder(ReplicatedStorage, 'Remotes')
local serverFolder = ensureFolder(ServerScriptService, 'Server')
local clientFolder = ensureFolder(StarterPlayerScripts, 'Client')

local SHARED_SOURCES = {}
SHARED_SOURCES.GameConfig = [==[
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
]==]
SHARED_SOURCES.ClassData = [==[
--!strict
-- ClassData.luau
-- 3 starter classes, 9 skills, and Lv.15 Awakening subclasses.
-- Ported & expanded from public/games/sunhaven-chronicles/data.js

local ClassData = {}

ClassData.CLASS_ORDER = { "knight", "mage", "ranger" }

ClassData.CLASSES = {
	knight = {
		id = "knight",
		name = "Aegis Knight",
		thai = "อัศวินโล่สุริยะ",
		role = "Melee • Tank • AoE Cleave",
		color = Color3.fromRGB(230, 72, 46),
		bonus = { str = 3, agi = 0, int = 0, vit = 3 },
		hpBase = 120,
		mpBase = 30,
		defBase = 6,
		primaryStat = "str",
		attack = {
			type = "melee",
			range = 10,
			arc = 1.9,
			cd = 0.46,
			mult = 1.0,
		},
		skills = { "whirlwind", "aegis", "sunbreaker" },
		awakenings = { "solaris_paladin", "ember_warlord" },
	},
	mage = {
		id = "mage",
		name = "Astral Mage",
		thai = "จอมเวทดวงดาว",
		role = "Ranged • Burst Magic • Crowd Control",
		color = Color3.fromRGB(58, 123, 213),
		bonus = { str = 0, agi = 1, int = 5, vit = 0 },
		hpBase = 85,
		mpBase = 60,
		defBase = 2,
		primaryStat = "int",
		attack = {
			type = "bolt",
			speed = 70,
			cd = 0.52,
			mult = 1.0,
			life = 0.9,
		},
		skills = { "frostnova", "starfall", "blink" },
		awakenings = { "celestial_archmage", "void_chronomancer" },
	},
	ranger = {
		id = "ranger",
		name = "Gale Ranger",
		thai = "นักธนูวายุ",
		role = "Ranged • High Crit • Mobility",
		color = Color3.fromRGB(63, 163, 77),
		bonus = { str = 1, agi = 5, int = 0, vit = 0 },
		hpBase = 95,
		mpBase = 40,
		defBase = 3,
		primaryStat = "agi",
		attack = {
			type = "arrow",
			speed = 100,
			cd = 0.36,
			mult = 0.82,
			life = 0.75,
		},
		skills = { "volley", "windtrap", "barrage" },
		awakenings = { "tempest_sniper", "shadow_stalker" },
	},
}

-- Lv.15 Awakening Subclasses
ClassData.AWAKENINGS = {
	solaris_paladin = {
		id = "solaris_paladin",
		baseClass = "knight",
		unlockLevel = 15,
		name = "Solaris Paladin",
		thai = "พาลาดินแห่งสุริยะ",
		role = "Holy Tank • Party Shield • Sustain",
		color = Color3.fromRGB(242, 207, 116),
		bonus = { str = 4, agi = 0, int = 2, vit = 8 },
		passive = "Aegis Ward reflects 25% damage and heals nearby allies for 8% Max HP.",
		signatureSkill = "dawn_bastion",
	},
	ember_warlord = {
		id = "ember_warlord",
		baseClass = "knight",
		unlockLevel = 15,
		name = "Ember Warlord",
		thai = "ขุนศึกเพลิงอัคคี",
		role = "Berserker • Heavy Cleave • Stagger Breaker",
		color = Color3.fromRGB(255, 107, 44),
		bonus = { str = 10, agi = 2, int = 0, vit = 2 },
		passive = "Melee hits build +35% Stagger on bosses and ignite enemies below 40% HP.",
		signatureSkill = "cinder_cleave",
	},
	celestial_archmage = {
		id = "celestial_archmage",
		baseClass = "mage",
		unlockLevel = 15,
		name = "Celestial Archmage",
		thai = "มหาจอมเวทดารา",
		role = "Elemental Burst • Meteor Storms",
		color = Color3.fromRGB(127, 227, 240),
		bonus = { str = 0, agi = 2, int = 10, vit = 2 },
		passive = "Starfall drops 2 extra meteors and refunds 20% MP on crits.",
		signatureSkill = "supernova",
	},
	void_chronomancer = {
		id = "void_chronomancer",
		baseClass = "mage",
		unlockLevel = 15,
		name = "Void Chronomancer",
		thai = "ผู้คุมกาลเวลาแห่งความว่างเปล่า",
		role = "CDR • Blink Reset • Slow Control",
		color = Color3.fromRGB(185, 103, 255),
		bonus = { str = 0, agi = 4, int = 8, vit = 2 },
		passive = "-15% global cooldown; Astral Blink leaves a slowing time rift.",
		signatureSkill = "chrono_rift",
	},
	tempest_sniper = {
		id = "tempest_sniper",
		baseClass = "ranger",
		unlockLevel = 15,
		name = "Tempest Sniper",
		thai = "พลแม่นธนูวายุคลั่ง",
		role = "Long-Range Crit • Piercing Shots",
		color = Color3.fromRGB(76, 209, 124),
		bonus = { str = 2, agi = 10, int = 0, vit = 2 },
		passive = "+10% Crit chance and +25% Crit damage on targets beyond 18 studs.",
		signatureSkill = "sky_piercer",
	},
	shadow_stalker = {
		id = "shadow_stalker",
		baseClass = "ranger",
		unlockLevel = 15,
		name = "Shadow Stalker",
		thai = "นักล่าเงา",
		role = "Rapid Barrage • Bleed • Evasion",
		color = Color3.fromRGB(130, 140, 190),
		bonus = { str = 4, agi = 9, int = 1, vit = 0 },
		passive = "Gale Snare applies Mark (+20% damage taken) and grants +20% attack speed.",
		signatureSkill = "phantom_volley",
	},
}

ClassData.SKILLS = {
	-- Aegis Knight
	whirlwind = {
		id = "whirlwind",
		name = "Whirlwind",
		thai = "พายุดาบหมุน",
		unlock = 1,
		mp = 12,
		cd = 5,
		power = 0.9,
		hits = 3,
		radius = 12,
		stagger = 14,
		desc = "Spin around dealing 3 rapid hits to all nearby enemies.",
	},
	aegis = {
		id = "aegis",
		name = "Aegis Ward",
		thai = "โล่สุริยะ",
		unlock = 3,
		mp = 18,
		cd = 14,
		power = 0,
		duration = 4.0,
		dmgReduction = 0.65,
		healPct = 0.12,
		desc = "Reduce incoming damage by 65% and restore 12% HP over 4 seconds.",
	},
	sunbreaker = {
		id = "sunbreaker",
		name = "Sunbreaker",
		thai = "ทุบพสุธาสุริยัน",
		unlock = 6,
		mp = 26,
		cd = 10,
		power = 2.6,
		radius = 16,
		stunDuration = 1.6,
		stagger = 38,
		heavyHit = true,
		desc = "Leap forward and slam the ground, dealing heavy AoE damage and stunning foes.",
	},

	-- Astral Mage
	frostnova = {
		id = "frostnova",
		name = "Frost Nova",
		thai = "วงแหวนน้ำแข็ง",
		unlock = 1,
		mp = 14,
		cd = 6,
		power = 1.2,
		radius = 15,
		slowPct = 0.5,
		slowDuration = 3.0,
		stagger = 16,
		desc = "Detonate frost around you, damaging and slowing enemies by 50%.",
	},
	starfall = {
		id = "starfall",
		name = "Starfall",
		thai = "ดาวตกถล่ม",
		unlock = 3,
		mp = 24,
		cd = 9,
		power = 2.2,
		radius = 14,
		stagger = 28,
		heavyHit = true,
		desc = "Call down meteors on nearby foes; meteor count scales with skill rank.",
	},
	blink = {
		id = "blink",
		name = "Astral Blink",
		thai = "วาร์ปดวงดาว",
		unlock = 6,
		mp = 16,
		cd = 7,
		power = 1.5,
		distance = 18,
		radius = 10,
		iframes = 0.5,
		desc = "Teleport forward with an astral blast and brief invulnerability.",
	},

	-- Gale Ranger
	volley = {
		id = "volley",
		name = "Arrow Volley",
		thai = "ห่าธนูพัด",
		unlock = 1,
		mp = 12,
		cd = 5,
		power = 0.85,
		stagger = 12,
		desc = "Fire a fan of arrows; arrow count scales with skill rank.",
	},
	windtrap = {
		id = "windtrap",
		name = "Gale Snare",
		thai = "กับดักลมหมุน",
		unlock = 3,
		mp = 18,
		cd = 10,
		power = 0.35,
		radius = 14,
		duration = 4.0,
		stagger = 20,
		desc = "Deploy a vortex trap that pulls enemies inward and damages them over 4s.",
	},
	barrage = {
		id = "barrage",
		name = "Storm Barrage",
		thai = "พายุลูกศร",
		unlock = 6,
		mp = 28,
		cd = 14,
		power = 0.7,
		duration = 2.2,
		stagger = 10,
		heavyHit = true,
		desc = "Rapid-fire homing arrows at the nearest enemy for 2.2 seconds.",
	},

	-- Awakening Signature Skills (Lv.15+)
	dawn_bastion = {
		id = "dawn_bastion",
		name = "Dawn Bastion",
		thai = "ปราการรุ่งอรุณ",
		unlock = 15,
		mp = 32,
		cd = 18,
		power = 1.8,
		radius = 20,
		stagger = 30,
		heavyHit = true,
		desc = "Summon a golden sanctuary that shields allies and damages enemies.",
	},
	cinder_cleave = {
		id = "cinder_cleave",
		name = "Cinder Cleave",
		thai = "ฟันเพลิงผลาญ",
		unlock = 15,
		mp = 30,
		cd = 11,
		power = 3.1,
		radius = 16,
		stagger = 50,
		heavyHit = true,
		desc = "Execute a massive fiery arc dealing huge boss Stagger.",
	},
	supernova = {
		id = "supernova",
		name = "Supernova",
		thai = "มหานวดารา",
		unlock = 15,
		mp = 38,
		cd = 16,
		power = 3.6,
		radius = 22,
		stagger = 42,
		heavyHit = true,
		desc = "Collapse starlight into a devastating cosmic explosion.",
	},
	chrono_rift = {
		id = "chrono_rift",
		name = "Chrono Rift",
		thai = "รอยแยกกาลเวลา",
		unlock = 15,
		mp = 34,
		cd = 15,
		power = 2.0,
		radius = 18,
		duration = 4.5,
		stagger = 34,
		desc = "Tear open a rift that slows enemies by 70% and pulses void damage.",
	},
	sky_piercer = {
		id = "sky_piercer",
		name = "Sky Piercer",
		thai = "ศรทะลวงนภา",
		unlock = 15,
		mp = 30,
		cd = 12,
		power = 3.4,
		stagger = 36,
		heavyHit = true,
		desc = "Charge and fire a guaranteed-crit piercing beam arrow.",
	},
	phantom_volley = {
		id = "phantom_volley",
		name = "Phantom Volley",
		thai = "ห่าศรเงามายา",
		unlock = 15,
		mp = 32,
		cd = 14,
		power = 1.25,
		hits = 6,
		stagger = 26,
		heavyHit = true,
		desc = "Dash backward while loosing 6 shadow arrows that apply Bleed.",
	},
}

return ClassData
]==]
SHARED_SOURCES.ItemDatabase = [==[
--!strict
-- ItemDatabase.luau
-- Weapons, Armors, Rings (Common -> Mythic), Consumables, Materials, Boss Relics,
-- Weapon Enchant Traits, and Aether Spirit Pets.

local GameConfig = require(script.Parent.GameConfig)

local ItemDatabase = {}

ItemDatabase.WEAPON_NAMES = {
	knight = "Sunsteel Blade",
	mage = "Starwood Staff",
	ranger = "Galewind Bow",
}

ItemDatabase.CONSUMABLES = {
	hp_potion = {
		id = "hp_potion",
		kind = "consumable",
		name = "Health Potion",
		thai = "ยาฟื้น HP",
		desc = "Restores 40% Max HP immediately.",
		sell = 12,
		maxStack = 99,
		rarity = "common",
	},
	mp_potion = {
		id = "mp_potion",
		kind = "consumable",
		name = "Mana Potion",
		thai = "ยาฟื้น MP",
		desc = "Restores 50% Max MP immediately.",
		sell = 12,
		maxStack = 99,
		rarity = "common",
	},
	atk_elixir = {
		id = "atk_elixir",
		kind = "consumable",
		name = "Attack Elixir",
		thai = "ยาเร่งพลังโจมตี",
		desc = "+25% ATK for 30 seconds.",
		sell = 35,
		maxStack = 99,
		rarity = "uncommon",
	},
}

ItemDatabase.MATERIALS = {
	slime_gel = { id = "slime_gel", kind = "material", name = "Slime Gel", thai = "เมือกมอนสเตอร์", sell = 8, maxStack = 99, rarity = "common" },
	beast_pelt = { id = "beast_pelt", kind = "material", name = "Beast Pelt", thai = "หนังสัตว์ป่า", sell = 14, maxStack = 99, rarity = "common" },
	rune_dust = { id = "rune_dust", kind = "material", name = "Rune Dust", thai = "ผงรูนโบราณ", sell = 26, maxStack = 99, rarity = "uncommon" },
	ember_core = { id = "ember_core", kind = "material", name = "Ember Core", thai = "แกนเถ้าเพลิง", sell = 48, maxStack = 99, rarity = "rare" },
	dragon_scale = { id = "dragon_scale", kind = "material", name = "Dragon Scale", thai = "เกล็ดมังกร", sell = 120, maxStack = 99, rarity = "epic" },
	aether_shard = { id = "aether_shard", kind = "material", name = "Aether Shard", thai = "ผลึกอีเธอร์", sell = 60, maxStack = 999, rarity = "rare" },
}

-- Curated Weapons, Armors, and Rings across Common -> Mythic
ItemDatabase.ITEMS = {
	-- WEAPONS (Knight / Mage / Ranger)
	sunsteel_blade = { id = "sunsteel_blade", slot = "weapon", classId = "knight", name = "Sunsteel Blade", rarity = "common", level = 1, stats = { atk = 8 }, sell = 15 },
	fine_broadsword = { id = "fine_broadsword", slot = "weapon", classId = "knight", name = "Fine Broadsword", rarity = "uncommon", level = 5, stats = { atk = 22, str = 2 }, sell = 45 },
	azure_claymore = { id = "azure_claymore", slot = "weapon", classId = "knight", name = "Azure Claymore", rarity = "rare", level = 12, stats = { atk = 46, str = 5, vit = 3 }, sell = 140 },
	arcane_sunblade = { id = "arcane_sunblade", slot = "weapon", classId = "knight", name = "Arcane Sunblade", rarity = "epic", level = 22, stats = { atk = 84, str = 10, crit = 0.04 }, sell = 380 },
	sunforged_greatsword = { id = "sunforged_greatsword", slot = "weapon", classId = "knight", name = "Sunforged Greatsword", rarity = "legendary", level = 35, stats = { atk = 165, str = 18, vit = 12, crit = 0.06 }, sell = 1100 },
	dawnbreaker_mythic = { id = "dawnbreaker_mythic", slot = "weapon", classId = "knight", name = "Dawnbreaker, Blade of First Light", rarity = "mythic", level = 48, stats = { atk = 260, str = 28, vit = 18, crit = 0.10 }, sell = 2800 },

	starwood_staff = { id = "starwood_staff", slot = "weapon", classId = "mage", name = "Starwood Staff", rarity = "common", level = 1, stats = { atk = 8 }, sell = 15 },
	fine_wand = { id = "fine_wand", slot = "weapon", classId = "mage", name = "Fine Wand", rarity = "uncommon", level = 5, stats = { atk = 21, int = 3 }, sell = 45 },
	azure_scepter = { id = "azure_scepter", slot = "weapon", classId = "mage", name = "Azure Scepter", rarity = "rare", level = 12, stats = { atk = 44, int = 6, agi = 2 }, sell = 140 },
	arcane_starcaster = { id = "arcane_starcaster", slot = "weapon", classId = "mage", name = "Arcane Starcaster", rarity = "epic", level = 22, stats = { atk = 86, int = 12, crit = 0.04 }, sell = 380 },
	sunforged_rod = { id = "sunforged_rod", slot = "weapon", classId = "mage", name = "Sunforged Astral Rod", rarity = "legendary", level = 35, stats = { atk = 170, int = 22, crit = 0.07 }, sell = 1100 },
	malakor_grimoire_mythic = { id = "malakor_grimoire_mythic", slot = "weapon", classId = "mage", name = "Codex of the Shattered Moon", rarity = "mythic", level = 48, stats = { atk = 270, int = 32, agi = 10, crit = 0.10 }, sell = 2800 },

	galewind_bow = { id = "galewind_bow", slot = "weapon", classId = "ranger", name = "Galewind Bow", rarity = "common", level = 1, stats = { atk = 8 }, sell = 15 },
	fine_longbow = { id = "fine_longbow", slot = "weapon", classId = "ranger", name = "Fine Longbow", rarity = "uncommon", level = 5, stats = { atk = 20, agi = 3 }, sell = 45 },
	azure_recurve = { id = "azure_recurve", slot = "weapon", classId = "ranger", name = "Azure Recurve", rarity = "rare", level = 12, stats = { atk = 43, agi = 6, crit = 0.03 }, sell = 140 },
	arcane_galebow = { id = "arcane_galebow", slot = "weapon", classId = "ranger", name = "Arcane Galebow", rarity = "epic", level = 22, stats = { atk = 82, agi = 12, str = 4, crit = 0.06 }, sell = 380 },
	sunforged_windbow = { id = "sunforged_windbow", slot = "weapon", classId = "ranger", name = "Sunforged Windbow", rarity = "legendary", level = 35, stats = { atk = 160, agi = 22, crit = 0.10 }, sell = 1100 },
	ignis_skybow_mythic = { id = "ignis_skybow_mythic", slot = "weapon", classId = "ranger", name = "Cinderstorm Skybow", rarity = "mythic", level = 48, stats = { atk = 255, agi = 30, str = 12, crit = 0.14 }, sell = 2800 },

	-- ARMORS
	linen_tunic = { id = "linen_tunic", slot = "armor", name = "Adventurer Tunic", rarity = "common", level = 1, stats = { maxHp = 30, def = 2 }, sell = 18 },
	fine_chainmail = { id = "fine_chainmail", slot = "armor", name = "Fine Chainmail", rarity = "uncommon", level = 6, stats = { maxHp = 70, def = 6, vit = 2 }, sell = 55 },
	azure_cuirass = { id = "azure_cuirass", slot = "armor", name = "Azure Cuirass", rarity = "rare", level = 14, stats = { maxHp = 150, def = 14, vit = 5 }, sell = 175 },
	arcane_aegis_mail = { id = "arcane_aegis_mail", slot = "armor", name = "Arcane Aegis Mail", rarity = "epic", level = 24, stats = { maxHp = 300, def = 26, vit = 9, defPct = 0.05 }, sell = 460 },
	sunforged_plate = { id = "sunforged_plate", slot = "armor", name = "Sunforged Plate", rarity = "legendary", level = 36, stats = { maxHp = 580, def = 50, vit = 16, str = 8 }, sell = 1250 },
	emberlord_carapace = { id = "emberlord_carapace", slot = "armor", name = "Emberlord's Carapace", rarity = "mythic", level = 48, stats = { maxHp = 980, def = 82, vit = 26, atk = 28 }, sell = 3200 },

	-- RINGS
	copper_band = { id = "copper_band", slot = "ring", name = "Copper Band", rarity = "common", level = 1, stats = { crit = 0.03, str = 1 }, sell = 16 },
	fine_signet = { id = "fine_signet", slot = "ring", name = "Fine Signet", rarity = "uncommon", level = 6, stats = { crit = 0.04, agi = 3 }, sell = 50 },
	azure_loop = { id = "azure_loop", slot = "ring", name = "Azure Loop", rarity = "rare", level = 14, stats = { crit = 0.06, int = 6, maxHp = 60 }, sell = 165 },
	arcane_crest_ring = { id = "arcane_crest_ring", slot = "ring", name = "Arcane Crest Ring", rarity = "epic", level = 24, stats = { crit = 0.08, str = 8, agi = 8, atk = 18 }, sell = 440 },
	sunforged_signet = { id = "sunforged_signet", slot = "ring", name = "Sunforged Signet", rarity = "legendary", level = 36, stats = { crit = 0.11, str = 12, agi = 12, int = 12 }, sell = 1200 },
	eternal_eclipse_ring = { id = "eternal_eclipse_ring", slot = "ring", name = "Ring of the Eternal Eclipse", rarity = "mythic", level = 48, stats = { crit = 0.15, atk = 45, str = 16, agi = 16, int = 16, vit = 12 }, sell = 3000 },
}

-- Boss Relics (from data.js)
ItemDatabase.RELIC_ORDER = { "moss_crown", "aether_core", "ignis_fang" }
ItemDatabase.RELICS = {
	moss_crown = {
		id = "moss_crown",
		bossId = "mossking",
		name = "Moss Crown",
		thai = "มงกุฎมอส",
		desc = "+15% Max HP & passive HP regeneration in combat.",
		color = Color3.fromRGB(76, 209, 124),
	},
	aether_core = {
		id = "aether_core",
		bossId = "malakor",
		name = "Aether Core",
		thai = "แกนอีเธอร์",
		desc = "-15% Skill Cooldown & +20% MP regeneration.",
		color = Color3.fromRGB(127, 227, 240),
	},
	ignis_fang = {
		id = "ignis_fang",
		bossId = "ignis",
		name = "Ignis Fang",
		thai = "เขี้ยวอัคคี",
		desc = "+12% Crit Chance & +20% Crit Damage.",
		color = Color3.fromRGB(255, 122, 44),
	},
}

-- Weapon Enchant Traits (rolled via Blacksmith Trait Reroll)
ItemDatabase.ENCHANT_TRAITS = {
	keen = { id = "keen", name = "Keen", rarity = "common", stats = { crit = 0.03 }, desc = "+3% Crit Chance" },
	sturdy = { id = "sturdy", name = "Sturdy", rarity = "common", stats = { vit = 3 }, desc = "+3 VIT" },
	sharp = { id = "sharp", name = "Sharpened", rarity = "uncommon", stats = { atk = 10 }, desc = "+10 ATK" },
	swift = { id = "swift", name = "Swift", rarity = "uncommon", stats = { agi = 5 }, desc = "+5 AGI" },
	arcane_edge = { id = "arcane_edge", name = "Arcane Edge", rarity = "rare", stats = { int = 8, atk = 14 }, desc = "+8 INT, +14 ATK" },
	breaker = { id = "breaker", name = "Stagger Breaker", rarity = "rare", staggerBonus = 0.25, desc = "+25% Boss Stagger buildup" },
	vampiric = { id = "vampiric", name = "Vampiric", rarity = "epic", lifeSteal = 0.04, desc = "Heal 4% of damage dealt" },
	tempest = { id = "tempest", name = "Tempest", rarity = "epic", stats = { agi = 10, crit = 0.06 }, desc = "+10 AGI, +6% Crit" },
	solar_wrath = { id = "solar_wrath", name = "Solar Wrath", rarity = "legendary", atkPct = 0.14, desc = "+14% Total ATK" },
	aether_sovereign = { id = "aether_sovereign", name = "Aether Sovereign", rarity = "mythic", atkPct = 0.20, crit = 0.10, cdReduction = 0.10, desc = "+20% ATK, +10% Crit, -10% Skill CD" },
}

-- Aether Spirit Pets (follow player and grant passive bonuses)
ItemDatabase.PET_ORDER = { "moss_sprite", "lunar_wisp", "ember_drake", "astral_phoenix", "sunhaven_seraph" }
ItemDatabase.PETS = {
	moss_sprite = {
		id = "moss_sprite",
		name = "Moss Sprite",
		thai = "ภูตมอส",
		rarity = "uncommon",
		color = Color3.fromRGB(76, 209, 124),
		bonus = { maxHpPct = 0.06, vit = 3 },
		desc = "+6% Max HP & +3 VIT",
	},
	lunar_wisp = {
		id = "lunar_wisp",
		name = "Lunar Wisp",
		thai = "วิญญาณแสงจันทร์",
		rarity = "rare",
		color = Color3.fromRGB(74, 163, 255),
		bonus = { mpRegenPct = 0.20, int = 6 },
		desc = "+20% MP Regen & +6 INT",
	},
	ember_drake = {
		id = "ember_drake",
		name = "Ember Drake",
		thai = "ลูกมังกรเถ้าเพลิง",
		rarity = "epic",
		color = Color3.fromRGB(185, 103, 255),
		bonus = { atkPct = 0.10, crit = 0.05 },
		desc = "+10% ATK & +5% Crit",
	},
	astral_phoenix = {
		id = "astral_phoenix",
		name = "Astral Phoenix",
		thai = "ฟีนิกซ์ดารา",
		rarity = "legendary",
		color = Color3.fromRGB(255, 190, 64),
		bonus = { atkPct = 0.15, maxHpPct = 0.10, cdReduction = 0.08 },
		desc = "+15% ATK, +10% Max HP, -8% Skill CD",
	},
	sunhaven_seraph = {
		id = "sunhaven_seraph",
		name = "Sunhaven Seraph",
		thai = "เซราฟแห่งซันเฮเวน",
		rarity = "mythic",
		color = Color3.fromRGB(255, 75, 92),
		bonus = { atkPct = 0.22, crit = 0.10, expMult = 0.15, goldMult = 0.15 },
		desc = "+22% ATK, +10% Crit, +15% EXP & Gold",
	},
}

function ItemDatabase.itemStats(item)
	local out = {}
	if not item or not item.stats then
		return out
	end
	for k, v in pairs(item.stats) do
		out[k] = v
	end
	if item.slot == "weapon" and item.forge and item.forge > 0 then
		out.atk = (out.atk or 0) + GameConfig.forgeBonus(item.forge)
	end
	return out
end

function ItemDatabase.rollRarity(source: string): string
	local r = math.random()
	if source == "boss" then
		if r < 0.04 then
			return "mythic"
		elseif r < 0.22 then
			return "legendary"
		elseif r < 0.65 then
			return "epic"
		end
		return "rare"
	elseif source == "elite" or source == "chest" then
		if r < 0.008 then
			return "mythic"
		elseif r < 0.05 then
			return "legendary"
		elseif r < 0.22 then
			return "epic"
		elseif r < 0.62 then
			return "rare"
		end
		return "uncommon"
	end
	if r < 0.001 then
		return "mythic"
	elseif r < 0.006 then
		return "legendary"
	elseif r < 0.04 then
		return "epic"
	elseif r < 0.18 then
		return "rare"
	elseif r < 0.48 then
		return "uncommon"
	end
	return "common"
end

function ItemDatabase.salvageShards(item): number
	if not item then
		return 0
	end
	local rar = GameConfig.RARITIES[item.rarity]
	if not rar or rar.salvage == 0 then
		return 0
	end
	return rar.salvage + math.floor((item.forge or 0) / 2)
end

return ItemDatabase
]==]
SHARED_SOURCES.MonsterDatabase = [==[
--!strict
-- MonsterDatabase.luau
-- All 9 regular monsters + 3 Bosses with telegraph parameters and Stagger gauge values.
-- Ported & expanded from public/games/sunhaven-chronicles/data.js and engine-world.js

local GameConfig = require(script.Parent.GameConfig)

local MonsterDatabase = {}

MonsterDatabase.MONSTERS = {
	slime = {
		id = "slime",
		name = "Moss Slime",
		zone = "meadow",
		ai = "hopper",
		lvRange = { 1, 4 },
		hpMult = 0.80,
		atkMult = 0.90,
		expMult = 0.90,
		goldMult = 0.90,
		speed = 12,
		radius = 2.5,
		color = Color3.fromRGB(124, 217, 87),
		dropMat = "slime_gel",
		telegraph = { shape = "circle", windup = 0.55, radius = 6 },
	},
	shaman = {
		id = "shaman",
		name = "Sprout Shaman",
		zone = "meadow",
		ai = "ranged",
		lvRange = { 5, 7 },
		hpMult = 0.72,
		atkMult = 1.00,
		expMult = 1.00,
		goldMult = 1.00,
		speed = 10,
		radius = 2.5,
		color = Color3.fromRGB(86, 179, 98),
		shot = { speed = 32, color = Color3.fromRGB(124, 217, 87) },
		dropMat = "slime_gel",
		telegraph = { shape = "line", windup = 0.65, length = 24, width = 3 },
	},
	boar = {
		id = "boar",
		name = "Thorn Boar",
		zone = "meadow",
		ai = "charger",
		lvRange = { 7, 9 },
		hpMult = 1.10,
		atkMult = 1.15,
		expMult = 1.15,
		goldMult = 1.15,
		speed = 11,
		radius = 3.0,
		color = Color3.fromRGB(168, 110, 56),
		dropMat = "beast_pelt",
		telegraph = { shape = "line", windup = 0.75, length = 22, width = 5 },
	},
	bat = {
		id = "bat",
		name = "Dusk Bat",
		zone = "ruins",
		ai = "chaser",
		lvRange = { 11, 15 },
		hpMult = 0.72,
		atkMult = 0.92,
		expMult = 0.92,
		goldMult = 0.95,
		speed = 20,
		radius = 2.2,
		color = Color3.fromRGB(120, 96, 175),
		dropMat = "rune_dust",
		telegraph = { shape = "circle", windup = 0.45, radius = 5 },
	},
	wisp = {
		id = "wisp",
		name = "Aether Wisp",
		zone = "ruins",
		ai = "ranged",
		lvRange = { 16, 20 },
		hpMult = 0.80,
		atkMult = 1.05,
		expMult = 1.05,
		goldMult = 1.05,
		speed = 14,
		radius = 2.3,
		color = Color3.fromRGB(127, 227, 240),
		shot = { speed = 36, color = Color3.fromRGB(127, 227, 240) },
		dropMat = "rune_dust",
		telegraph = { shape = "line", windup = 0.60, length = 28, width = 3 },
	},
	golem = {
		id = "golem",
		name = "Rune Golem",
		zone = "ruins",
		ai = "slammer",
		lvRange = { 20, 24 },
		hpMult = 1.25,
		atkMult = 1.25,
		expMult = 1.25,
		goldMult = 1.25,
		speed = 8,
		radius = 3.8,
		color = Color3.fromRGB(98, 130, 170),
		dropMat = "rune_dust",
		telegraph = { shape = "circle", windup = 0.90, radius = 11 },
	},
	imp = {
		id = "imp",
		name = "Cinder Imp",
		zone = "spire",
		ai = "ranged",
		lvRange = { 27, 34 },
		hpMult = 0.78,
		atkMult = 1.05,
		expMult = 1.00,
		goldMult = 1.05,
		speed = 15,
		radius = 2.4,
		color = Color3.fromRGB(255, 122, 44),
		shot = { speed = 40, color = Color3.fromRGB(255, 138, 61) },
		dropMat = "ember_core",
		telegraph = { shape = "cone", windup = 0.65, length = 18, spreadDeg = 45 },
	},
	hound = {
		id = "hound",
		name = "Ember Hound",
		zone = "spire",
		ai = "chaser",
		lvRange = { 35, 42 },
		hpMult = 0.95,
		atkMult = 1.12,
		expMult = 1.12,
		goldMult = 1.12,
		speed = 22,
		radius = 2.8,
		color = Color3.fromRGB(230, 72, 46),
		dropMat = "ember_core",
		telegraph = { shape = "line", windup = 0.55, length = 16, width = 4 },
	},
	obsidian = {
		id = "obsidian",
		name = "Obsidian Ram",
		zone = "spire",
		ai = "charger",
		lvRange = { 42, 48 },
		hpMult = 1.25,
		atkMult = 1.28,
		expMult = 1.25,
		goldMult = 1.25,
		speed = 12,
		radius = 3.5,
		color = Color3.fromRGB(48, 42, 58),
		dropMat = "ember_core",
		telegraph = { shape = "line", windup = 0.80, length = 26, width = 6 },
	},
}

-- 3 Zone Bosses with full telegraph specs and yellow Stagger Gauge values
MonsterDatabase.BOSSES = {
	mossking = {
		id = "mossking",
		alias = "King Slime",
		name = "King Slime",
		fullTitle = "King Moss Slime",
		zone = "meadow",
		level = 10,
		scale = 3.0,
		hpMult = 0.95,
		atkMult = 1.05,
		speed = 10,
		radius = 8,
		shards = 3,
		minion = "slime",
		dropMat = "slime_gel",
		relicId = "moss_crown",
		color = Color3.fromRGB(124, 217, 87),
		staggerMax = 120,
		staggerDuration = 4.0,
		staggerDmgMult = 1.5,
		patterns = {
			{ id = "jumpSlam", shape = "circle", windup = 0.95, radius = 16, dmgMult = 1.55, color = Color3.fromRGB(124, 217, 87) },
			{ id = "radial", shape = "circle", windup = 0.70, radius = 22, count = 12, dmgMult = 1.0, color = Color3.fromRGB(124, 217, 87) },
			{ id = "summon", shape = "circle", windup = 1.10, radius = 12, summonCount = 3, dmgMult = 0.0, color = Color3.fromRGB(76, 209, 124) },
		},
	},
	malakor = {
		id = "malakor",
		alias = "Aether Warden",
		name = "Lich Lord Malakor",
		fullTitle = "Lich Lord Malakor, Aether Warden",
		zone = "ruins",
		level = 25,
		scale = 3.0,
		hpMult = 1.08,
		atkMult = 1.15,
		speed = 9,
		radius = 9,
		shards = 6,
		minion = "wisp",
		dropMat = "rune_dust",
		relicId = "aether_core",
		color = Color3.fromRGB(127, 227, 240),
		staggerMax = 220,
		staggerDuration = 4.5,
		staggerDmgMult = 1.6,
		patterns = {
			{ id = "circleRain", shape = "circle", windup = 0.85, radius = 10, count = 5, dmgMult = 1.4, color = Color3.fromRGB(127, 227, 240) },
			{ id = "laserCross", shape = "line", windup = 1.05, length = 42, width = 5, count = 4, dmgMult = 1.7, color = Color3.fromRGB(185, 103, 255) },
			{ id = "teleport", shape = "circle", windup = 0.75, radius = 14, dmgMult = 1.25, color = Color3.fromRGB(74, 163, 255) },
			{ id = "radial", shape = "circle", windup = 0.70, radius = 26, count = 16, dmgMult = 1.1, color = Color3.fromRGB(127, 227, 240) },
		},
	},
	ignis = {
		id = "ignis",
		alias = "Ignis Wyrmlord",
		name = "Ignis",
		fullTitle = "Ignis Wyrmlord",
		zone = "spire",
		level = 50,
		scale = 3.2,
		hpMult = 1.20,
		atkMult = 1.25,
		speed = 11,
		radius = 10,
		shards = 10,
		minion = "imp",
		dropMat = "dragon_scale",
		relicId = "ignis_fang",
		color = Color3.fromRGB(255, 107, 44),
		staggerMax = 350,
		staggerDuration = 5.0,
		staggerDmgMult = 1.75,
		patterns = {
			{ id = "cone", shape = "cone", windup = 0.85, length = 46, spreadDeg = 60, dmgMult = 1.6, color = Color3.fromRGB(255, 122, 44) },
			{ id = "charge", shape = "line", windup = 0.90, length = 48, width = 10, dmgMult = 1.85, color = Color3.fromRGB(255, 75, 92) },
			{ id = "circleRain", shape = "circle", windup = 0.80, radius = 11, count = 6, dmgMult = 1.5, color = Color3.fromRGB(255, 122, 44) },
			{ id = "radial", shape = "circle", windup = 0.75, radius = 30, count = 18, dmgMult = 1.15, color = Color3.fromRGB(255, 190, 64) },
			{ id = "summon", shape = "circle", windup = 1.15, radius = 14, summonCount = 3, dmgMult = 0.0, color = Color3.fromRGB(255, 75, 92) },
		},
	},
}

-- Dynamic Monster Scaling (mirrors data.js monsterStats)
function MonsterDatabase.getMonsterStats(id: string, level: number)
	local def = MonsterDatabase.MONSTERS[id]
	if not def then
		return nil
	end
	local lv = math.clamp(level, 1, GameConfig.MAX_LEVEL)
	local hp = math.round(GameConfig.expectedPlayerDps(lv) * 2.0 * (def.hpMult or 1))
	local atk = math.round((10 + lv * 2.4) * (def.atkMult or 1))
	local exp = math.round((14 + lv * 8 + (lv ^ 1.45) * 2.2) * (def.expMult or 1) * 1.25)
	local goldBase = (4 + lv * 2.8) * (def.goldMult or 1) * 1.25
	return {
		level = lv,
		hp = math.max(20, hp),
		atk = math.max(4, atk),
		exp = math.max(10, exp),
		goldMin = math.max(2, math.round(goldBase * 0.75)),
		goldMax = math.max(4, math.round(goldBase * 1.25)),
	}
end

-- Dynamic Boss Scaling (mirrors data.js bossStats)
function MonsterDatabase.getBossStats(id: string)
	local def = MonsterDatabase.BOSSES[id]
	if not def then
		return nil
	end
	local lv = def.level or 10
	local hp = math.round(GameConfig.expectedPlayerDps(lv) * 13 * (def.hpMult or 1))
	local atk = math.round((12 + lv * 2.6) * (def.atkMult or 1))
	local exp = math.round((160 + lv * 36 + (lv ^ 1.5) * 8) * 1.25)
	local goldBase = (70 + lv * 24) * 1.25
	return {
		level = lv,
		hp = hp,
		atk = atk,
		exp = exp,
		goldMin = math.round(goldBase * 0.85),
		goldMax = math.round(goldBase * 1.15),
		staggerMax = def.staggerMax,
	}
end

return MonsterDatabase
]==]
SHARED_SOURCES.QuestDatabase = [==[
--!strict
-- QuestDatabase.luau
-- Main quest chain (mq1-mq7) + repeatable zone bounties + zone-specific quest chains.
-- Ported & expanded from public/games/sunhaven-chronicles/data.js

local GameConfig = require(script.Parent.GameConfig)

local QuestDatabase = {}

-- Main Quest Chain (mq1-mq7)
QuestDatabase.MAIN_QUESTS = {
	{
		id = "mq1",
		title = "Slime Invasion",
		thai = "เมือกเขียวรุกทุ่ง",
		desc = "Defeat Moss Slimes threatening Verdant Meadow.",
		zone = "meadow",
		goals = {
			{ kind = "kill", target = "slime", count = 8 },
		},
		reward = { exp = 115, gold = 100, shards = 1, potions = 2 },
	},
	{
		id = "mq2",
		title = "Clear the Woods",
		thai = "ปราบผู้บุกรุกป่า",
		desc = "Defeat Thorn Boars and Sprout Shamans in Verdant Meadow.",
		zone = "meadow",
		goals = {
			{ kind = "kill", target = "boar", count = 5 },
			{ kind = "kill", target = "shaman", count = 4 },
		},
		reward = { exp = 380, gold = 240, shards = 2, potions = 2 },
	},
	{
		id = "mq3",
		title = "The Moss Monarch",
		thai = "ราชาเมือกมอส",
		desc = "Storm the northern altar of Verdant Meadow and defeat King Slime.",
		zone = "meadow",
		goals = {
			{ kind = "boss", target = "mossking", count = 1 },
		},
		unlocksZone = "ruins",
		reward = { exp = 900, gold = 480, shards = 3, potions = 3 },
	},
	{
		id = "mq4",
		title = "Awakening the Path",
		thai = "ปลุกพลังแห่งการตื่นรู้",
		desc = "Reach Lv.15 and unlock your Awakening subclass at the Guild Master.",
		zone = "town",
		goals = {
			{ kind = "level", target = "player", count = 15 },
		},
		reward = { exp = 1500, gold = 650, shards = 3, potions = 3 },
	},
	{
		id = "mq5",
		title = "Whispers in the Ruins",
		thai = "เสียงกระซิบในซากปรัก",
		desc = "Explore Moonlit Ruins and defeat 14 monsters.",
		zone = "ruins",
		goals = {
			{ kind = "zoneKill", target = "ruins", count = 14 },
		},
		reward = { exp = 2600, gold = 900, shards = 4, potions = 3 },
	},
	{
		id = "mq6",
		title = "Lord of the Moonlit Ruins",
		thai = "เจ้าแห่งซากปรักแสงจันทร์",
		desc = "Shatter Lich Lord Malakor at the runic altar.",
		zone = "ruins",
		goals = {
			{ kind = "boss", target = "malakor", count = 1 },
		},
		unlocksZone = "spire",
		reward = { exp = 5200, gold = 1600, shards = 6, potions = 4 },
	},
	{
		id = "mq7",
		title = "Flames of the Ember Spire",
		thai = "เปลวเพลิงแห่งยอดหอคอย",
		desc = "Defeat 12 foes in Ember Spire and slay Ignis Wyrmlord.",
		zone = "spire",
		goals = {
			{ kind = "zoneKill", target = "spire", count = 12 },
			{ kind = "boss", target = "ignis", count = 1 },
		},
		reward = { exp = 14000, gold = 3800, shards = 10, potions = 5 },
	},
}

-- Zone-Specific Quest NPCs
QuestDatabase.ZONE_NPCS = {
	meadow = { id = "zn_meadow", zone = "meadow", name = "Ranger Lyra", role = "Zone Quests" },
	ruins = { id = "zn_ruins", zone = "ruins", name = "Scholar Orin", role = "Zone Quests" },
	spire = { id = "zn_spire", zone = "spire", name = "Vanguard Kael", role = "Zone Quests" },
}

-- Repeatable Zone Bounties (scale dynamically with player level)
function QuestDatabase.getZoneBounty(zoneId: string, level: number)
	local zone = GameConfig.ZONES[zoneId]
	if not zone or zone.safe then
		zoneId = if level >= 25 then "spire" elseif level >= 10 then "ruins" else "meadow"
		zone = GameConfig.ZONES[zoneId]
	end
	return {
		id = "bounty_" .. zoneId,
		title = "Guild Bounty: " .. zone.name,
		thai = "ค่าหัวกิลด์: " .. zone.name,
		desc = "Defeat 20 monsters in " .. zone.name .. " (Repeatable).",
		zone = zoneId,
		repeatable = true,
		goals = {
			{ kind = "zoneKill", target = zoneId, count = 20 },
		},
		reward = {
			exp = math.round(GameConfig.expToNext(level) * 0.35 * 1.25),
			gold = math.round((80 + level * 42) * 1.25),
			shards = 2 + math.floor(level / 6),
			potions = 1,
		},
	}
end

-- Local repeatable patrols per zone (from data.js ZONE_QUESTS)
QuestDatabase.ZONE_REPEATABLES = {
	meadow = {
		id = "mq_rep",
		title = "Meadow Patrol",
		zone = "meadow",
		repeatable = true,
		goals = { { kind = "zoneKill", target = "meadow", count = 10 } },
		reward = { exp = 260, gold = 180, potions = 1 },
	},
	ruins = {
		id = "rq_rep",
		title = "Moonlit Purification",
		zone = "ruins",
		repeatable = true,
		goals = { { kind = "zoneKill", target = "ruins", count = 10 } },
		reward = { exp = 1800, gold = 680, shards = 2 },
	},
	spire = {
		id = "sq_rep",
		title = "Spire Sweep",
		zone = "spire",
		repeatable = true,
		goals = { { kind = "zoneKill", target = "spire", count = 10 } },
		reward = { exp = 7200, gold = 2000, shards = 4 },
	},
}

function QuestDatabase.getMainQuestById(questId: string)
	for _, q in ipairs(QuestDatabase.MAIN_QUESTS) do
		if q.id == questId then
			return q
		end
	end
	return nil
end

return QuestDatabase
]==]

local SERVER_MOD_SOURCES = {}
SERVER_MOD_SOURCES.ModelFactory = [==[
--!strict
-- ModelFactory.luau
-- Procedural 3D voxel/blocky rigs for NPCs, Monsters, Bosses, Held Weapons (with Forge VFX), and Aether Spirit Pets.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local ItemDatabase = require(Shared:WaitForChild("ItemDatabase"))

local ModelFactory = {}

local function makePart(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = if props.Anchored ~= nil then props.Anchored else false
	p.Locked = true
	p.CanCollide = if props.CanCollide ~= nil then props.CanCollide else false
	p.Massless = if props.Massless ~= nil then props.Massless else true
	p.CastShadow = if props.CastShadow ~= nil then props.CastShadow else true
	p.Size = props.Size or Vector3.new(1, 1, 1)
	p.Color = props.Color or Color3.fromRGB(200, 200, 200)
	p.Material = props.Material or Enum.Material.SmoothPlastic
	p.Shape = props.Shape or Enum.PartType.Block
	p.Transparency = props.Transparency or 0
	p.Name = props.Name or "Part"
	if props.CFrame then
		p.CFrame = props.CFrame
	end
	if props.Parent then
		p.Parent = props.Parent
	end
	return p
end

local function weld(a: BasePart, b: BasePart): WeldConstraint
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = a
	return w
end

-- Overhead BillboardGui for NPCs
local function attachNpcTag(head: BasePart, name: string, role: string, accent: Color3)
	local gui = Instance.new("BillboardGui")
	gui.Name = "NameTag"
	gui.Size = UDim2.fromScale(5.5, 1.35)
	gui.StudsOffset = Vector3.new(0, 3.8, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 42
	gui.LightInfluence = 0
	gui.Parent = head

	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = GameConfig.PALETTE.DeepObsidian
	frame.BackgroundTransparency = 0.25
	frame.BorderSizePixel = 0
	frame.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = frame

	local stroke = Instance.new("UIStroke")
	stroke.Color = accent
	stroke.Thickness = 1.5
	stroke.Parent = frame

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(1, -8, 0.56, 0)
	nameLbl.Position = UDim2.new(0, 4, 0.04, 0)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Text = name
	nameLbl.TextColor3 = GameConfig.PALETTE.Cream
	nameLbl.TextScaled = true
	nameLbl.Font = Enum.Font.GothamBold
	nameLbl.Parent = frame

	local roleLbl = Instance.new("TextLabel")
	roleLbl.Size = UDim2.new(1, -8, 0.36, 0)
	roleLbl.Position = UDim2.new(0, 4, 0.58, 0)
	roleLbl.BackgroundTransparency = 1
	roleLbl.Text = role
	roleLbl.TextColor3 = GameConfig.PALETTE.BrightGold
	roleLbl.TextScaled = true
	roleLbl.Font = Enum.Font.GothamMedium
	roleLbl.Parent = frame
end

-- Procedural NPC Rig with idle breathing, ProximityPrompt, and overhead tag
function ModelFactory.createNPC(config: {
	id: string,
	name: string,
	role: string,
	actionText: string,
	cframe: CFrame,
	bodyColor: Color3,
	accentColor: Color3,
	skinColor: Color3?,
	hatColor: Color3?,
	parent: Instance,
}): Model
	local model = Instance.new("Model")
	model.Name = "NPC_" .. config.id
	model:SetAttribute("NpcId", config.id)

	local hrp = makePart({
		Name = "HumanoidRootPart",
		Size = Vector3.new(2, 2, 1),
		Transparency = 1,
		Anchored = true,
		CanCollide = false,
		CFrame = config.cframe + Vector3.new(0, 3, 0),
		Parent = model,
	})
	model.PrimaryPart = hrp

	local torso = makePart({
		Name = "Torso",
		Size = Vector3.new(2, 2.2, 1.1),
		Color = config.bodyColor,
		Anchored = true,
		CanCollide = true,
		CFrame = hrp.CFrame,
		Parent = model,
	})

	local head = makePart({
		Name = "Head",
		Size = Vector3.new(1.4, 1.4, 1.4),
		Color = config.skinColor or Color3.fromRGB(238, 206, 178),
		Anchored = true,
		CFrame = hrp.CFrame * CFrame.new(0, 1.85, 0),
		Parent = model,
	})

	-- Simple voxel eyes
	for _, xOff in ipairs({ -0.32, 0.32 }) do
		makePart({
			Name = "Eye",
			Size = Vector3.new(0.22, 0.24, 0.1),
			Color = Color3.fromRGB(20, 24, 34),
			Anchored = true,
			CFrame = head.CFrame * CFrame.new(xOff, 0.1, -0.7),
			Parent = model,
		})
	end

	-- Optional hat/crown/hood
	if config.hatColor then
		makePart({
			Name = "Hat",
			Size = Vector3.new(1.6, 0.55, 1.6),
			Color = config.hatColor,
			Material = Enum.Material.Fabric,
			Anchored = true,
			CFrame = head.CFrame * CFrame.new(0, 0.85, 0),
			Parent = model,
		})
	end

	-- Legs
	for _, xOff in ipairs({ -0.5, 0.5 }) do
		makePart({
			Name = "Leg",
			Size = Vector3.new(0.85, 1.9, 0.9),
			Color = Color3.fromRGB(36, 40, 52),
			Anchored = true,
			CFrame = hrp.CFrame * CFrame.new(xOff, -2.0, 0),
			Parent = model,
		})
	end

	-- Arms
	for _, xOff in ipairs({ -1.4, 1.4 }) do
		makePart({
			Name = "Arm",
			Size = Vector3.new(0.75, 1.9, 0.8),
			Color = config.bodyColor:Lerp(config.accentColor, 0.25),
			Anchored = true,
			CFrame = hrp.CFrame * CFrame.new(xOff, 0.05, 0),
			Parent = model,
		})
	end

	-- Accent mantle/trim
	makePart({
		Name = "Sash",
		Size = Vector3.new(2.1, 0.4, 1.2),
		Color = config.accentColor,
		Material = Enum.Material.Neon,
		Anchored = true,
		CFrame = hrp.CFrame * CFrame.new(0, 0.95, 0),
		Parent = model,
	})

	-- ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "InteractPrompt"
	prompt.ObjectText = config.name
	prompt.ActionText = config.actionText
	prompt.MaxActivationDistance = 12
	prompt.HoldDuration = 0
	prompt.RequiresLineOfSight = false
	prompt.Parent = hrp

	attachNpcTag(head, config.name, config.role, config.accentColor)
	model.Parent = config.parent

	-- Subtle idle breathing animation on torso/head
	task.spawn(function()
		local baseTorso = torso.CFrame
		local baseHead = head.CFrame
		local phase = math.random() * 6.28
		while model.Parent do
			local bob = math.sin(os.clock() * 2.1 + phase) * 0.1
			torso.CFrame = baseTorso * CFrame.new(0, bob, 0)
			head.CFrame = baseHead * CFrame.new(0, bob * 1.15, 0)
			task.wait(0.05)
		end
	end)

	return model
end

-- Overhead BillboardGui for Monsters & Bosses (includes Yellow Stagger Bar for bosses)
local function attachEnemyHUD(root: BasePart, name: string, level: number, isBoss: boolean, heightOffset: number)
	local gui = Instance.new("BillboardGui")
	gui.Name = "EnemyHUD"
	gui.Size = if isBoss then UDim2.fromScale(8.0, 1.9) else UDim2.fromScale(4.5, 1.2)
	gui.StudsOffset = Vector3.new(0, heightOffset, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 65
	gui.LightInfluence = 0
	gui.Parent = root

	local bg = Instance.new("Frame")
	bg.Name = "Container"
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = GameConfig.PALETTE.DeepObsidian
	bg.BackgroundTransparency = 0.25
	bg.BorderSizePixel = 0
	bg.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = bg

	local stroke = Instance.new("UIStroke")
	stroke.Color = if isBoss then GameConfig.PALETTE.SunGold else Color3.fromRGB(70, 78, 98)
	stroke.Thickness = if isBoss then 2 else 1.2
	stroke.Parent = bg

	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.Size = UDim2.new(1, -8, if isBoss then 0.38 else 0.5, 0)
	title.Position = UDim2.new(0, 4, 0.04, 0)
	title.BackgroundTransparency = 1
	title.Text = string.format("%s  [Lv.%d]", name, level)
	title.TextColor3 = if isBoss then GameConfig.PALETTE.BrightGold else GameConfig.PALETTE.Cream
	title.TextScaled = true
	title.Font = Enum.Font.GothamBold
	title.Parent = bg

	local hpBack = Instance.new("Frame")
	hpBack.Name = "HpBack"
	hpBack.Size = UDim2.new(1, -12, if isBoss then 0.24 else 0.3, 0)
	hpBack.Position = UDim2.new(0, 6, if isBoss then 0.44 else 0.58, 0)
	hpBack.BackgroundColor3 = GameConfig.PALETTE.SlateNight
	hpBack.BorderSizePixel = 0
	hpBack.Parent = bg

	local hpFill = Instance.new("Frame")
	hpFill.Name = "HpFill"
	hpFill.Size = UDim2.fromScale(1, 1)
	hpFill.BackgroundColor3 = if isBoss then Color3.fromRGB(235, 64, 52) else Color3.fromRGB(220, 74, 62)
	hpFill.BorderSizePixel = 0
	hpFill.Parent = hpBack

	if isBoss then
		local staggerBack = Instance.new("Frame")
		staggerBack.Name = "StaggerBack"
		staggerBack.Size = UDim2.new(1, -12, 0.16, 0)
		staggerBack.Position = UDim2.new(0, 6, 0.74, 0)
		staggerBack.BackgroundColor3 = GameConfig.PALETTE.SlateNight
		staggerBack.BorderSizePixel = 0
		staggerBack.Parent = bg

		local staggerFill = Instance.new("Frame")
		staggerFill.Name = "StaggerFill"
		staggerFill.Size = UDim2.fromScale(0, 1)
		staggerFill.BackgroundColor3 = GameConfig.PALETTE.StaggerYellow
		staggerFill.BorderSizePixel = 0
		staggerFill.Parent = staggerBack
	end

	return gui
end

-- Procedural Monster / Boss 3D Rig
function ModelFactory.createEnemy(def: any, level: number, position: Vector3, isBoss: boolean, isElite: boolean, parent: Instance): Model
	local scale = if isBoss then (def.scale or 2.8) elseif isElite then 1.35 else 1.0
	local color = def.color or Color3.fromRGB(140, 180, 120)
	local model = Instance.new("Model")
	model.Name = (if isBoss then "BOSS_" else "") .. def.id
	model:SetAttribute("EnemyId", def.id)
	model:SetAttribute("IsBoss", isBoss)
	model:SetAttribute("Level", level)
	model:SetAttribute("BaseName", def.name)

	local bodySize = Vector3.new(3, 2.6, 3) * scale
	local root = makePart({
		Name = "HumanoidRootPart",
		Size = bodySize,
		Color = color,
		Material = if def.id == "wisp" then Enum.Material.Neon else Enum.Material.SmoothPlastic,
		Anchored = true,
		CanCollide = false,
		CFrame = CFrame.new(position + Vector3.new(0, bodySize.Y * 0.5, 0)),
		Parent = model,
	})
	model.PrimaryPart = root

	-- Shape customization by archetype (all decorative parts Anchored = true so Model:PivotTo moves the whole rig cleanly)
	if def.id == "slime" or def.id == "mossking" then
		root.Shape = Enum.PartType.Ball
		root.Transparency = 0.15
		root.Material = Enum.Material.Glass
		makePart({
			Name = "SlimeCore",
			Shape = Enum.PartType.Ball,
			Size = bodySize * 0.55,
			Color = color:Lerp(Color3.new(1, 1, 1), 0.25),
			Material = Enum.Material.Neon,
			Anchored = true,
			CFrame = root.CFrame,
			Parent = model,
		})
		if isBoss then
			-- King Slime golden crown
			makePart({
				Name = "Crown",
				Size = Vector3.new(3.2, 1.4, 3.2),
				Color = GameConfig.PALETTE.BrightGold,
				Material = Enum.Material.Metal,
				Anchored = true,
				CFrame = root.CFrame * CFrame.new(0, bodySize.Y * 0.52, 0),
				Parent = model,
			})
		end
	elseif def.id == "bat" then
		root.Size = Vector3.new(1.8, 1.5, 1.8) * scale
		for _, side in ipairs({ -1, 1 }) do
			makePart({
				Name = "Wing",
				Size = Vector3.new(2.8, 0.35, 1.4) * scale,
				Color = color:Lerp(Color3.new(0, 0, 0), 0.25),
				Anchored = true,
				CFrame = root.CFrame * CFrame.new(side * 2.0 * scale, 0.2 * scale, 0),
				Parent = model,
			})
		end
	elseif def.id == "golem" or def.id == "malakor" then
		root.Size = Vector3.new(2.8, 3.6, 2.0) * scale
		root.Material = if isBoss then Enum.Material.Neon else Enum.Material.Slate
		for _, side in ipairs({ -1, 1 }) do
			makePart({
				Name = "Pauldron",
				Size = Vector3.new(1.5, 1.5, 1.6) * scale,
				Color = if isBoss then Color3.fromRGB(185, 103, 255) else color:Lerp(Color3.new(0, 0, 0), 0.2),
				Anchored = true,
				CFrame = root.CFrame * CFrame.new(side * 2.0 * scale, 1.1 * scale, 0),
				Parent = model,
			})
		end
		if isBoss then
			-- Malakor floating halo
			makePart({
				Name = "AetherHalo",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.4, 7.5, 7.5),
				Color = Color3.fromRGB(127, 227, 240),
				Material = Enum.Material.Neon,
				Anchored = true,
				CFrame = root.CFrame * CFrame.new(0, 6.2, 0) * CFrame.Angles(0, 0, math.rad(90)),
				Parent = model,
			})
		end
	elseif def.id == "ignis" then
		root.Size = Vector3.new(7.5, 6.5, 9.5)
		root.Color = Color3.fromRGB(185, 42, 24)
		root.Material = Enum.Material.Basalt
		-- Glowing lava chest & horns
		makePart({
			Name = "LavaCore",
			Size = Vector3.new(4.2, 4.0, 4.2),
			Color = Color3.fromRGB(255, 122, 44),
			Material = Enum.Material.Neon,
			Anchored = true,
			CFrame = root.CFrame * CFrame.new(0, 0.2, -3.0),
			Parent = model,
		})
		for _, side in ipairs({ -1, 1 }) do
			makePart({
				Name = "DragonWing",
				Size = Vector3.new(11, 0.8, 5.5),
				Color = Color3.fromRGB(255, 90, 32),
				Material = Enum.Material.Neon,
				Anchored = true,
				CFrame = root.CFrame * CFrame.new(side * 8.2, 2.5, 1.0) * CFrame.Angles(0, 0, math.rad(side * 22)),
				Parent = model,
			})
			makePart({
				Name = "Horn",
				Size = Vector3.new(1.0, 4.2, 1.0),
				Color = Color3.fromRGB(242, 207, 116),
				Material = Enum.Material.Metal,
				Anchored = true,
				CFrame = root.CFrame * CFrame.new(side * 2.2, 4.4, -3.2) * CFrame.Angles(math.rad(-25), 0, math.rad(side * 15)),
				Parent = model,
			})
		end
	else
		-- Quadruped / humanoid-ish glowing eyes
		for _, side in ipairs({ -1, 1 }) do
			makePart({
				Name = "Eye",
				Size = Vector3.new(0.4, 0.4, 0.2) * scale,
				Color = Color3.fromRGB(255, 240, 120),
				Material = Enum.Material.Neon,
				Anchored = true,
				CFrame = root.CFrame * CFrame.new(side * 0.65 * scale, 0.4 * scale, -bodySize.Z * 0.52),
				Parent = model,
			})
		end
	end

	-- Elite gold highlight
	if isElite then
		local hl = Instance.new("Highlight")
		hl.Name = "EliteGlow"
		hl.FillColor = GameConfig.PALETTE.BrightGold
		hl.FillTransparency = 0.78
		hl.OutlineColor = GameConfig.PALETTE.BrightGold
		hl.OutlineTransparency = 0.1
		hl.Parent = model
	end

	-- Boss ambient PointLight
	if isBoss then
		local light = Instance.new("PointLight")
		light.Color = color
		light.Brightness = 2.5
		light.Range = 28
		light.Parent = root
	end

	attachEnemyHUD(root, (if isElite then "★ " else "") .. def.name, level, isBoss, bodySize.Y * 0.78 + (if isBoss then 3.2 else 1.4))
	model.Parent = parent
	return model
end

-- Update Enemy/Boss overhead HP & Stagger bar
function ModelFactory.updateEnemyHUD(model: Model?, hp: number, maxHp: number, stagger: number?, staggerMax: number?)
	if not model or not model.PrimaryPart then
		return
	end
	local gui = model.PrimaryPart:FindFirstChild("EnemyHUD")
	if not gui then
		return
	end
	local bg = gui:FindFirstChild("Container")
	if not bg then
		return
	end
	local hpBack = bg:FindFirstChild("HpBack")
	if hpBack then
		local fill = hpBack:FindFirstChild("HpFill") :: Frame?
		if fill then
			fill.Size = UDim2.fromScale(math.clamp(hp / math.max(1, maxHp), 0, 1), 1)
		end
	end
	if stagger and staggerMax then
		local stBack = bg:FindFirstChild("StaggerBack")
		if stBack then
			local fill = stBack:FindFirstChild("StaggerFill") :: Frame?
			if fill then
				fill.Size = UDim2.fromScale(math.clamp(stagger / math.max(1, staggerMax), 0, 1), 1)
			end
		end
	end
end

-- Attach 3D Weapon to Player Right Hand/Arm with Rarity tint & Forge VFX (+5..+7 Gold Highlight+Trail, +8..+10 Particles+Light)
function ModelFactory.attachWeapon(character: Model, classId: string, rarityId: string, forgeLv: number)
	local existing = character:FindFirstChild("EquippedWeapon3D")
	if existing then
		existing:Destroy()
	end
	local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm") or character:FindFirstChild("HumanoidRootPart")
	if not hand or not hand:IsA("BasePart") then
		return
	end

	local rar = GameConfig.RARITIES[rarityId] or GameConfig.RARITIES.common
	local color = rar.color
	local f = math.max(0, forgeLv or 0)

	local wepModel = Instance.new("Model")
	wepModel.Name = "EquippedWeapon3D"

	local handle: Part
	local tipOffset: Vector3

	if classId == "mage" then
		handle = makePart({
			Name = "StaffShaft",
			Size = Vector3.new(0.28, 4.8, 0.28),
			Color = Color3.fromRGB(92, 62, 42),
			Material = Enum.Material.Wood,
			CFrame = hand.CFrame * CFrame.new(0, 0, -1.2) * CFrame.Angles(math.rad(-20), 0, 0),
			Parent = wepModel,
		})
		local orb = makePart({
			Name = "StaffOrb",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(0.85, 0.85, 0.85),
			Color = color,
			Material = Enum.Material.Neon,
			CFrame = handle.CFrame * CFrame.new(0, 2.7, 0),
			Parent = wepModel,
		})
		weld(handle, orb)
		tipOffset = Vector3.new(0, 2.8, 0)
	elseif classId == "ranger" then
		handle = makePart({
			Name = "BowGrip",
			Size = Vector3.new(0.26, 3.6, 0.26),
			Color = color:Lerp(Color3.fromRGB(110, 75, 45), 0.45),
			Material = Enum.Material.Wood,
			CFrame = hand.CFrame * CFrame.new(0, 0, -1.1) * CFrame.Angles(math.rad(15), 0, 0),
			Parent = wepModel,
		})
		local stringPart = makePart({
			Name = "BowString",
			Size = Vector3.new(0.06, 3.4, 0.06),
			Color = Color3.fromRGB(245, 238, 220),
			Material = Enum.Material.Neon,
			CFrame = handle.CFrame * CFrame.new(0, 0, 0.65),
			Parent = wepModel,
		})
		weld(handle, stringPart)
		tipOffset = Vector3.new(0, 1.8, 0)
	else
		-- Knight Sword + Offhand Shield
		handle = makePart({
			Name = "SwordBlade",
			Size = Vector3.new(0.32, 3.8, 0.72),
			Color = color,
			Material = if f >= 5 then Enum.Material.Neon else Enum.Material.Metal,
			CFrame = hand.CFrame * CFrame.new(0, -0.3, -1.9) * CFrame.Angles(math.rad(-85), 0, 0),
			Parent = wepModel,
		})
		local hilt = makePart({
			Name = "SwordHilt",
			Size = Vector3.new(0.45, 0.28, 1.35),
			Color = GameConfig.PALETTE.SunGold,
			Material = Enum.Material.Metal,
			CFrame = handle.CFrame * CFrame.new(0, -1.8, 0),
			Parent = wepModel,
		})
		weld(handle, hilt)
		tipOffset = Vector3.new(0, 1.9, 0)

		local leftArm = character:FindFirstChild("LeftHand") or character:FindFirstChild("Left Arm")
		if leftArm and leftArm:IsA("BasePart") then
			local shield = makePart({
				Name = "AegisShield",
				Size = Vector3.new(0.35, 2.4, 2.0),
				Color = GameConfig.PALETTE.SlateNight,
				Material = Enum.Material.Metal,
				CFrame = leftArm.CFrame * CFrame.new(-0.3, 0, -0.5),
				Parent = wepModel,
			})
			weld(leftArm, shield)
			local emblem = makePart({
				Name = "ShieldEmblem",
				Size = Vector3.new(0.4, 1.0, 1.0),
				Color = GameConfig.PALETTE.SunGold,
				Material = Enum.Material.Neon,
				CFrame = shield.CFrame,
				Parent = wepModel,
			})
			weld(shield, emblem)
		end
	end

	weld(hand, handle)
	wepModel.PrimaryPart = handle
	wepModel.Parent = character

	-- Forge Visual Progression: +5..+7 Gold Highlight + Trail
	if f >= 5 then
		local hl = Instance.new("Highlight")
		hl.Name = "ForgeHighlight"
		hl.FillColor = if f >= 8 then Color3.fromRGB(255, 190, 64) else GameConfig.PALETTE.BrightGold
		hl.FillTransparency = if f >= 8 then 0.45 else 0.65
		hl.OutlineColor = GameConfig.PALETTE.BrightGold
		hl.OutlineTransparency = 0
		hl.Parent = wepModel

		local att0 = Instance.new("Attachment")
		att0.Position = Vector3.new(0, 0, 0)
		att0.Parent = handle
		local att1 = Instance.new("Attachment")
		att1.Position = tipOffset
		att1.Parent = handle

		local trail = Instance.new("Trail")
		trail.Attachment0 = att0
		trail.Attachment1 = att1
		trail.Lifetime = if f >= 8 then 0.35 else 0.22
		trail.Color = ColorSequence.new(GameConfig.PALETTE.BrightGold, if f >= 8 then Color3.fromRGB(255, 75, 92) else color)
		trail.Transparency = NumberSequence.new(0.15, 1)
		trail.Parent = handle
	end

	-- Forge Visual Progression: +8..+10 ParticleEmitter + PointLight Aura
	if f >= 8 then
		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = "MasterworkAura"
		emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		emitter.Color = ColorSequence.new(GameConfig.PALETTE.BrightGold, Color3.fromRGB(255, 120, 60))
		emitter.Size = NumberSequence.new(0.35, 0.05)
		emitter.Lifetime = NumberRange.new(0.45, 0.85)
		emitter.Rate = if f >= 10 then 32 else 18
		emitter.Speed = NumberRange.new(1.5, 3.5)
		emitter.LightEmission = 1
		emitter.Parent = handle

		local light = Instance.new("PointLight")
		light.Color = if f >= 10 then Color3.fromRGB(255, 180, 64) else GameConfig.PALETTE.BrightGold
		light.Brightness = if f >= 10 then 3.0 else 1.8
		light.Range = if f >= 10 then 14 else 10
		light.Parent = handle
	end
end

-- Attach 3D Floating Aether Spirit Pet orbiting player's shoulder
function ModelFactory.attachPet(character: Model, petId: string?)
	local existing = character:FindFirstChild("EquippedPet3D")
	if existing then
		existing:Destroy()
	end
	if not petId then
		return
	end
	local petDef = ItemDatabase.PETS[petId]
	if not petDef then
		return
	end
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not hrp or not hrp:IsA("BasePart") then
		return
	end

	local pet = makePart({
		Name = "EquippedPet3D",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(1.2, 1.2, 1.2),
		Color = petDef.color,
		Material = Enum.Material.Neon,
		Anchored = true,
		CanCollide = false,
		CFrame = hrp.CFrame * CFrame.new(2.8, 2.5, 1.2),
		Parent = character,
	})

	local light = Instance.new("PointLight")
	light.Color = petDef.color
	light.Brightness = 1.4
	light.Range = 9
	light.Parent = pet

	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = ColorSequence.new(petDef.color)
	emitter.Size = NumberSequence.new(0.25, 0)
	emitter.Lifetime = NumberRange.new(0.3, 0.6)
	emitter.Rate = 10
	emitter.Speed = NumberRange.new(0.5, 1.5)
	emitter.Parent = pet

	task.spawn(function()
		local phase = 0
		while pet.Parent and hrp.Parent do
			phase += 0.08
			local offset = Vector3.new(2.8 + math.cos(phase) * 0.4, 2.6 + math.sin(phase * 1.8) * 0.45, 1.2 + math.sin(phase) * 0.4)
			pet.CFrame = CFrame.new(hrp.Position + offset)
			task.wait(0.03)
		end
	end)
end

return ModelFactory
]==]
SERVER_MOD_SOURCES.WorldBuilder = [==[
--!strict
-- WorldBuilder.luau
-- Procedurally constructs all 4 connected 3D zones in Workspace.World:
-- Sunhaven Plaza (Town Hub), Verdant Meadow, Moonlit Ruins, and Ember Spire.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local ModelFactory = require(script.Parent:WaitForChild("ModelFactory"))

local WorldBuilder = {}

-- Zone anchor centers in 3D space (well-separated islands on a shared plane)
WorldBuilder.ZONE_CENTERS = {
	town = Vector3.new(0, 0, 0),
	meadow = Vector3.new(260, 0, 0),
	ruins = Vector3.new(540, 0, 0),
	spire = Vector3.new(840, 0, 0),
}

WorldBuilder.BOSS_ARENAS = {
	meadow = Vector3.new(260, 0, -90),
	ruins = Vector3.new(540, 0, -95),
	spire = Vector3.new(840, 0, -100),
}

WorldBuilder.Breakables = {} :: { [BasePart]: { zone: string, kind: string, hp: number, maxHp: number, respawnAt: number, basePos: Vector3 } }
WorldBuilder.Shrines = {} :: { [BasePart]: { zone: string, name: string } }
WorldBuilder.Portals = {} :: { { part: BasePart, targetZone: string, label: string } }
WorldBuilder.NPCs = {} :: { [string]: Model }
WorldBuilder.LeaderboardSurface = nil :: SurfaceGui?

local function tryCloneTemplate(name: string, targetPos: Vector3, yawRad: number, targetHeight: number?, parent: Instance): boolean
	local templates = ReplicatedStorage:FindFirstChild("AssetTemplates")
	if not templates then
		return false
	end
	local tpl = templates:FindFirstChild(name)
	if not tpl or not tpl:IsA("Model") then
		return false
	end
	local clone = tpl:Clone()
	for _, desc in ipairs(clone:GetDescendants()) do
		if desc:IsA("LuaSourceContainer") then
			desc:Destroy()
		elseif desc:IsA("BasePart") then
			desc.Anchored = true
			desc.Locked = true
			desc.CanCollide = false
		end
	end
	local _, size = clone:GetBoundingBox()
	if targetHeight and size.Y > 0.1 then
		local ratio = math.clamp(targetHeight / size.Y, 0.15, 4.0)
		pcall(function()
			clone:ScaleTo(clone:GetScale() * ratio)
		end)
		_, size = clone:GetBoundingBox()
	end
	clone:PivotTo(CFrame.new(targetPos + Vector3.new(0, size.Y * 0.5, 0)) * CFrame.Angles(0, yawRad, 0))
	clone.Parent = parent
	return true
end

local function makePart(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Locked = true
	p.CanCollide = if props.CanCollide ~= nil then props.CanCollide else true
	p.Size = props.Size or Vector3.new(4, 1, 4)
	p.Color = props.Color or Color3.fromRGB(160, 160, 160)
	p.Material = props.Material or Enum.Material.SmoothPlastic
	p.Shape = props.Shape or Enum.PartType.Block
	p.Transparency = props.Transparency or 0
	p.Name = props.Name or "Part"
	if props.CFrame then
		p.CFrame = props.CFrame
	elseif props.Position then
		p.Position = props.Position
	end
	if props.Parent then
		p.Parent = props.Parent
	end
	return p
end

local function createPortal(parent: Instance, pos: Vector3, color: Color3, label: string, targetZone: string)
	local base = makePart({
		Name = "PortalBase_" .. targetZone,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.2, 10, 10),
		Color = GameConfig.PALETTE.SlateNight,
		Material = Enum.Material.Marble,
		CFrame = CFrame.new(pos + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Parent = parent,
	})

	local ring = makePart({
		Name = "PortalGate_" .. targetZone,
		Size = Vector3.new(7.5, 9.5, 0.8),
		Color = color,
		Material = Enum.Material.Neon,
		Transparency = 0.25,
		CanCollide = false,
		CFrame = CFrame.new(pos + Vector3.new(0, 5.2, 0)),
		Parent = parent,
	})
	ring:SetAttribute("TargetZone", targetZone)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Warp"
	prompt.ObjectText = label
	prompt.MaxActivationDistance = 12
	prompt.HoldDuration = 0
	prompt.RequiresLineOfSight = false
	prompt.Parent = ring

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(6.0, 1.4)
	gui.StudsOffset = Vector3.new(0, 6.2, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 50
	gui.LightInfluence = 0
	gui.Parent = ring

	local txt = Instance.new("TextLabel")
	txt.Size = UDim2.fromScale(1, 1)
	txt.BackgroundColor3 = GameConfig.PALETTE.DeepObsidian
	txt.BackgroundTransparency = 0.25
	txt.TextColor3 = GameConfig.PALETTE.BrightGold
	txt.TextScaled = true
	txt.Font = Enum.Font.GothamBold
	txt.Text = label
	txt.Parent = gui
	Instance.new("UICorner", txt).CornerRadius = UDim.new(0, 6)
	local st = Instance.new("UIStroke", txt)
	st.Color = color
	st.Thickness = 1.5

	table.insert(WorldBuilder.Portals, { part = ring, targetZone = targetZone, label = label })
	return base
end

local function createSpringShrine(parent: Instance, pos: Vector3, zone: string, name: string)
	local ped = makePart({
		Name = "ShrinePedestal",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.5, 8, 8),
		Color = Color3.fromRGB(220, 224, 232),
		Material = Enum.Material.Marble,
		CFrame = CFrame.new(pos + Vector3.new(0, 0.75, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Parent = parent,
	})
	local crystal = makePart({
		Name = "ShrineCrystal_" .. zone,
		Size = Vector3.new(2.2, 4.4, 2.2),
		Color = Color3.fromRGB(76, 209, 124),
		Material = Enum.Material.Neon,
		CanCollide = false,
		CFrame = CFrame.new(pos + Vector3.new(0, 4.2, 0)) * CFrame.Angles(math.rad(15), math.rad(45), 0),
		Parent = parent,
	})
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(76, 209, 124)
	light.Brightness = 2
	light.Range = 18
	light.Parent = crystal

	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = name
	prompt.ActionText = "Heal & Bless"
	prompt.MaxActivationDistance = 12
	prompt.HoldDuration = 0
	prompt.RequiresLineOfSight = false
	prompt.Parent = crystal

	WorldBuilder.Shrines[crystal] = { zone = zone, name = name }
	return ped
end

local function createBreakable(parent: Instance, pos: Vector3, zone: string, kind: string)
	local isPot = kind == "pot"
	local p = makePart({
		Name = "Breakable_" .. kind,
		Shape = if isPot then Enum.PartType.Cylinder else Enum.PartType.Block,
		Size = if isPot then Vector3.new(2.6, 2.2, 2.2) else Vector3.new(2.8, 2.8, 2.8),
		Color = if isPot then Color3.fromRGB(178, 108, 66) elseif zone == "spire" then Color3.fromRGB(255, 118, 46) else Color3.fromRGB(142, 98, 56),
		Material = if zone == "spire" then Enum.Material.Neon elseif isPot then Enum.Material.Sandstone else Enum.Material.WoodPlanks,
		CFrame = CFrame.new(pos + Vector3.new(0, 1.4, 0)) * (if isPot then CFrame.Angles(0, 0, math.rad(90)) else CFrame.identity),
		Parent = parent,
	})
	p:SetAttribute("Breakable", true)
	p:SetAttribute("Zone", zone)
	WorldBuilder.Breakables[p] = {
		zone = zone,
		kind = kind,
		hp = 1,
		maxHp = 1,
		respawnAt = 0,
		basePos = p.Position,
	}
	return p
end

local function buildLeaderboardPodium(parent: Instance, pos: Vector3)
	local model = Instance.new("Model")
	model.Name = "Top3CPLeaderboard"
	model.Parent = parent

	makePart({
		Name = "PodiumBase",
		Size = Vector3.new(18, 2, 6),
		Color = GameConfig.PALETTE.SlateNight,
		Material = Enum.Material.Marble,
		Position = pos + Vector3.new(0, 1, 0),
		Parent = model,
	})

	local board = makePart({
		Name = "Board",
		Size = Vector3.new(16, 10, 0.8),
		Color = GameConfig.PALETTE.DeepObsidian,
		Material = Enum.Material.SmoothPlastic,
		Position = pos + Vector3.new(0, 7.5, -2.2),
		Parent = model,
	})

	local sGui = Instance.new("SurfaceGui")
	sGui.Name = "LeaderboardGui"
	sGui.Face = Enum.NormalId.Front
	sGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sGui.PixelsPerStud = 32
	sGui.Parent = board

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0.22, 0)
	title.BackgroundTransparency = 1
	title.Text = "★ TOP 3 COMBAT POWER ★"
	title.TextColor3 = GameConfig.PALETTE.BrightGold
	title.TextScaled = true
	title.Font = Enum.Font.GothamBold
	title.Parent = sGui

	for i = 1, 3 do
		local row = Instance.new("TextLabel")
		row.Name = "Rank" .. i
		row.Size = UDim2.new(0.92, 0, 0.22, 0)
		row.Position = UDim2.new(0.04, 0, 0.22 + (i - 1) * 0.24, 0)
		row.BackgroundColor3 = GameConfig.PALETTE.SlateNight
		row.BorderSizePixel = 0
		row.TextColor3 = GameConfig.PALETTE.Cream
		row.TextScaled = true
		row.Font = Enum.Font.GothamMedium
		row.Text = string.format("#%d  —  Waiting for heroes...", i)
		row.Parent = sGui
		Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)
	end

	WorldBuilder.LeaderboardSurface = sGui
end

function WorldBuilder.updateLeaderboard(entries: { { name: string, cp: number, level: number } })
	local sGui = WorldBuilder.LeaderboardSurface
	if not sGui then
		return
	end
	for i = 1, 3 do
		local row = sGui:FindFirstChild("Rank" .. i) :: TextLabel?
		if row then
			local e = entries[i]
			if e then
				row.Text = string.format("#%d  %s  (Lv.%d)  •  CP %d", i, e.name, e.level, e.cp)
			else
				row.Text = string.format("#%d  —  Waiting for heroes...", i)
			end
		end
	end
end

local function buildTownHub(worldFolder: Folder)
	local f = Instance.new("Folder")
	f.Name = "Town_SunhavenPlaza"
	f.Parent = worldFolder
	local c = WorldBuilder.ZONE_CENTERS.town

	-- Cobblestone plaza floor
	makePart({
		Name = "PlazaFloor",
		Size = Vector3.new(130, 2, 130),
		Color = Color3.fromRGB(92, 98, 112),
		Material = Enum.Material.Cobblestone,
		Position = c + Vector3.new(0, -1, 0),
		Parent = f,
	})

	-- Inner golden compass trim
	makePart({
		Name = "InnerTrim",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.2, 44, 44),
		Color = GameConfig.PALETTE.SunGold,
		Material = Enum.Material.Marble,
		CFrame = CFrame.new(c + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Parent = f,
	})

	-- Central Fountain
	makePart({
		Name = "FountainBasin",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(2.4, 16, 16),
		Color = Color3.fromRGB(190, 198, 212),
		Material = Enum.Material.Marble,
		CFrame = CFrame.new(c + Vector3.new(0, 1.2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Parent = f,
	})
	makePart({
		Name = "FountainWater",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.6, 13.5, 13.5),
		Color = Color3.fromRGB(74, 163, 255),
		Material = Enum.Material.Glass,
		Transparency = 0.25,
		CFrame = CFrame.new(c + Vector3.new(0, 2.2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Parent = f,
	})

	-- SpawnLocation
	local existingSpawn = workspace:FindFirstChildOfClass("SpawnLocation")
	if existingSpawn then
		existingSpawn.CFrame = CFrame.new(c + Vector3.new(0, 0.6, 22))
		existingSpawn.Neutral = true
	else
		local sp = Instance.new("SpawnLocation")
		sp.Size = Vector3.new(10, 1, 10)
		sp.Anchored = true
		sp.Neutral = true
		sp.Transparency = 0.6
		sp.CFrame = CFrame.new(c + Vector3.new(0, 0.6, 22))
		sp.Parent = f
	end

	-- Blacksmith Gorin's Forge (with 4 timber support pillars so roof never floats)
	local forgePos = c + Vector3.new(-32, 0, -10)
	makePart({ Name = "ForgeRoof", Size = Vector3.new(16, 1, 14), Color = Color3.fromRGB(78, 46, 36), Material = Enum.Material.WoodPlanks, Position = forgePos + Vector3.new(0, 10, 0), Parent = f })
	for _, ox in ipairs({ -7, 7 }) do
		for _, oz in ipairs({ -6, 6 }) do
			makePart({ Name = "ForgePillar", Size = Vector3.new(1.2, 10, 1.2), Color = Color3.fromRGB(92, 62, 42), Material = Enum.Material.Wood, Position = forgePos + Vector3.new(ox, 5, oz), Parent = f })
		end
	end
	local anvil = makePart({ Name = "Anvil", Size = Vector3.new(3.5, 2.4, 2), Color = Color3.fromRGB(58, 62, 72), Material = Enum.Material.Metal, Position = forgePos + Vector3.new(-3, 1.2, 2), Parent = f })
	local fireBox = makePart({ Name = "ForgeFire", Size = Vector3.new(3.2, 2.2, 3.2), Color = Color3.fromRGB(255, 118, 40), Material = Enum.Material.Neon, Position = forgePos + Vector3.new(3, 1.1, -2), Parent = f })
	local fireEmit = Instance.new("ParticleEmitter", fireBox)
	fireEmit.Color = ColorSequence.new(Color3.fromRGB(255, 200, 60), Color3.fromRGB(255, 65, 20))
	fireEmit.Size = NumberSequence.new(0.8, 0.1)
	fireEmit.Lifetime = NumberRange.new(0.4, 0.9)
	fireEmit.Rate = 20
	fireEmit.Speed = NumberRange.new(2, 5)
	local fireLight = Instance.new("PointLight", anvil)
	fireLight.Color = Color3.fromRGB(255, 140, 48)
	fireLight.Brightness = 2.5
	fireLight.Range = 22

	-- Merchant Stall (with 4 corner support posts)
	local stallPos = c + Vector3.new(-30, 0, 18)
	makePart({ Name = "MerchantCounter", Size = Vector3.new(10, 2.8, 3.5), Color = Color3.fromRGB(132, 92, 56), Material = Enum.Material.WoodPlanks, Position = stallPos + Vector3.new(0, 1.4, 0), Parent = f })
	makePart({ Name = "MerchantCanopy", Size = Vector3.new(12, 0.8, 6), Color = Color3.fromRGB(212, 166, 74), Material = Enum.Material.Fabric, Position = stallPos + Vector3.new(0, 7.2, 0), Parent = f })
	for _, ox in ipairs({ -5.2, 5.2 }) do
		for _, oz in ipairs({ -2.4, 2.4 }) do
			makePart({ Name = "StallPost", Size = Vector3.new(0.65, 7.2, 0.65), Color = Color3.fromRGB(102, 70, 44), Material = Enum.Material.Wood, Position = stallPos + Vector3.new(ox, 3.6, oz), Parent = f })
		end
	end

	-- Perimeter Stone Border Walls & Corner Pillars
	local half = 64
	makePart({ Name = "PlazaWallNorth", Size = Vector3.new(130, 4, 2), Color = Color3.fromRGB(76, 82, 98), Material = Enum.Material.Cobblestone, Position = c + Vector3.new(0, 2, -half), Parent = f })
	makePart({ Name = "PlazaWallSouth", Size = Vector3.new(130, 4, 2), Color = Color3.fromRGB(76, 82, 98), Material = Enum.Material.Cobblestone, Position = c + Vector3.new(0, 2, half), Parent = f })
	makePart({ Name = "PlazaWallWest", Size = Vector3.new(2, 4, 130), Color = Color3.fromRGB(76, 82, 98), Material = Enum.Material.Cobblestone, Position = c + Vector3.new(-half, 2, 0), Parent = f })
	makePart({ Name = "PlazaWallEast", Size = Vector3.new(2, 4, 130), Color = Color3.fromRGB(76, 82, 98), Material = Enum.Material.Cobblestone, Position = c + Vector3.new(half, 2, 0), Parent = f })
	for _, sx in ipairs({ -half, half }) do
		for _, sz in ipairs({ -half, half }) do
			makePart({ Name = "CornerPillar", Size = Vector3.new(4.5, 9, 4.5), Color = Color3.fromRGB(118, 124, 140), Material = Enum.Material.Marble, Position = c + Vector3.new(sx, 4.5, sz), Parent = f })
			local cap = makePart({ Name = "CornerGlow", Size = Vector3.new(2.2, 1.8, 2.2), Color = GameConfig.PALETTE.BrightGold, Material = Enum.Material.Neon, Position = c + Vector3.new(sx, 9.8, sz), Parent = f })
			local cl = Instance.new("PointLight", cap)
			cl.Color = GameConfig.PALETTE.BrightGold
			cl.Brightness = 1.6
			cl.Range = 20
		end
	end

	-- Layered cobblestone walkways radiating from the fountain to NPCs & portals
	makePart({ Name = "WalkwayEastWest", Size = Vector3.new(84, 0.14, 10), Color = Color3.fromRGB(118, 122, 134), Material = Enum.Material.Cobblestone, Position = c + Vector3.new(0, 0.05, 0), Parent = f })
	makePart({ Name = "WalkwayNorthSouth", Size = Vector3.new(10, 0.14, 72), Color = Color3.fromRGB(118, 122, 134), Material = Enum.Material.Cobblestone, Position = c + Vector3.new(0, 0.05, 0), Parent = f })

	-- Warm Glowing Lantern Posts around Plaza Perimeter (uses Creator Store MedievalLantern when present)
	for i = 1, 8 do
		local ang = (i / 8) * math.pi * 2
		local lp = c + Vector3.new(math.cos(ang) * 48, 0, math.sin(ang) * 48)
		if tryCloneTemplate("MedievalLantern", lp, -ang, 10.5, f) then
			local bulb = makePart({ Name = "LanternGlow", Shape = Enum.PartType.Ball, Size = Vector3.new(1.1, 1.1, 1.1), Color = Color3.fromRGB(255, 214, 120), Material = Enum.Material.Neon, Transparency = 0.25, CanCollide = false, Position = lp + Vector3.new(0, 8.6, 0), Parent = f })
			local ll = Instance.new("PointLight", bulb)
			ll.Color = Color3.fromRGB(255, 198, 96)
			ll.Brightness = 2.2
			ll.Shadows = true
			ll.Range = 26
		else
			makePart({ Name = "LanternPole", Size = Vector3.new(0.7, 9, 0.7), Color = Color3.fromRGB(48, 52, 64), Material = Enum.Material.Metal, Position = lp + Vector3.new(0, 4.5, 0), Parent = f })
			local bulb = makePart({ Name = "LanternBulb", Shape = Enum.PartType.Ball, Size = Vector3.new(1.8, 1.8, 1.8), Color = Color3.fromRGB(255, 214, 120), Material = Enum.Material.Neon, Position = lp + Vector3.new(0, 9.5, 0), Parent = f })
			local ll = Instance.new("PointLight", bulb)
			ll.Color = Color3.fromRGB(255, 200, 100)
			ll.Brightness = 2.0
			ll.Shadows = true
			ll.Range = 24
		end
	end

	-- Mage Tower
	local towerPos = c + Vector3.new(30, 0, -24)
	makePart({
		Name = "MageTower",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(26, 14, 14),
		Color = Color3.fromRGB(58, 66, 98),
		Material = Enum.Material.Slate,
		CFrame = CFrame.new(towerPos + Vector3.new(0, 13, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Parent = f,
	})
	makePart({
		Name = "TowerCrystal",
		Size = Vector3.new(3, 5, 3),
		Color = Color3.fromRGB(127, 227, 240),
		Material = Enum.Material.Neon,
		CFrame = CFrame.new(towerPos + Vector3.new(0, 29, 0)) * CFrame.Angles(math.rad(20), math.rad(45), 0),
		Parent = f,
	})

	-- Healing Spring Shrine
	createSpringShrine(f, c + Vector3.new(24, 0, 18), "town", "Sunhaven Spring Shrine")

	-- Top 3 CP Leaderboard Podium
	buildLeaderboardPodium(f, c + Vector3.new(0, 0, -40))

	-- NPCs
	WorldBuilder.NPCs.valeria = ModelFactory.createNPC({
		id = "valeria",
		name = "Captain Valeria",
		role = "Guild & Quests",
		actionText = "Quests / Class",
		cframe = CFrame.new(c + Vector3.new(0, 0, -18)),
		bodyColor = Color3.fromRGB(185, 58, 46),
		accentColor = GameConfig.PALETTE.SunGold,
		hatColor = GameConfig.PALETTE.SunGold,
		parent = f,
	})
	WorldBuilder.NPCs.gorin = ModelFactory.createNPC({
		id = "gorin",
		name = "Blacksmith Gorin",
		role = "Forge & Enchant",
		actionText = "Open Forge",
		cframe = CFrame.new(forgePos + Vector3.new(0, 0, 6)) * CFrame.Angles(0, math.rad(-90), 0),
		bodyColor = Color3.fromRGB(66, 52, 46),
		accentColor = Color3.fromRGB(255, 138, 61),
		parent = f,
	})
	WorldBuilder.NPCs.mira = ModelFactory.createNPC({
		id = "mira",
		name = "Merchant Mira",
		role = "Shop & Sell",
		actionText = "Open Shop",
		cframe = CFrame.new(stallPos + Vector3.new(0, 0, 4)) * CFrame.Angles(0, math.rad(-180), 0),
		bodyColor = Color3.fromRGB(64, 148, 92),
		accentColor = GameConfig.PALETTE.BrightGold,
		parent = f,
	})
	WorldBuilder.NPCs.elara = ModelFactory.createNPC({
		id = "elara",
		name = "Mage Elara",
		role = "Pets & Portals",
		actionText = "Warp / Pets",
		cframe = CFrame.new(towerPos + Vector3.new(-6, 0, 12)) * CFrame.Angles(0, math.rad(40), 0),
		bodyColor = Color3.fromRGB(64, 88, 178),
		accentColor = Color3.fromRGB(127, 227, 240),
		hatColor = Color3.fromRGB(185, 103, 255),
		parent = f,
	})

	-- Zone Warp Portals
	createPortal(f, c + Vector3.new(38, 0, -2), Color3.fromRGB(76, 209, 124), "Verdant Meadow (Lv.1-5)", "meadow")
	createPortal(f, c + Vector3.new(38, 0, 12), Color3.fromRGB(127, 227, 240), "Moonlit Ruins (Lv.5-10)", "ruins")
	createPortal(f, c + Vector3.new(38, 0, 26), Color3.fromRGB(255, 107, 44), "Ember Spire (Lv.10+)", "spire")
end

local function buildCombatZone(worldFolder: Folder, zoneId: string, floorColor: Color3, mat: Enum.Material, accentColor: Color3, propKind: string)
	local f = Instance.new("Folder")
	f.Name = "Zone_" .. zoneId
	f.Parent = worldFolder
	local c = WorldBuilder.ZONE_CENTERS[zoneId]
	local arenaPos = WorldBuilder.BOSS_ARENAS[zoneId]

	-- Main field floor
	makePart({
		Name = "FieldFloor",
		Size = Vector3.new(170, 2, 160),
		Color = floorColor,
		Material = mat,
		Position = c + Vector3.new(0, -1, 0),
		Parent = f,
	})

	-- Invisible perimeter boundary walls so players cannot walk off into the void
	makePart({ Name = "ZoneWallSouth", Size = Vector3.new(174, 24, 2), Transparency = 1, CanCollide = true, Position = c + Vector3.new(0, 12, 80), Parent = f })
	makePart({ Name = "ZoneWallWest", Size = Vector3.new(2, 24, 280), Transparency = 1, CanCollide = true, Position = c + Vector3.new(-85, 12, -20), Parent = f })
	makePart({ Name = "ZoneWallEast", Size = Vector3.new(2, 24, 280), Transparency = 1, CanCollide = true, Position = c + Vector3.new(85, 12, -20), Parent = f })
	makePart({ Name = "ZoneWallNorth", Size = Vector3.new(174, 24, 2), Transparency = 1, CanCollide = true, Position = c + Vector3.new(0, 12, -145), Parent = f })

	-- Boss Raid Arena Platform (north side)
	makePart({
		Name = "BossArena_" .. zoneId,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(2.2, 74, 74),
		Color = floorColor:Lerp(Color3.fromRGB(20, 22, 30), 0.35),
		Material = Enum.Material.Slate,
		CFrame = CFrame.new(arenaPos + Vector3.new(0, -0.5, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Parent = f,
	})
	makePart({
		Name = "BossArenaRing_" .. zoneId,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.25, 68, 68),
		Color = accentColor,
		Material = Enum.Material.Neon,
		Transparency = 0.5,
		CanCollide = false,
		CFrame = CFrame.new(arenaPos + Vector3.new(0, 0.72, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Parent = f,
	})

	-- Return Portal back to Sunhaven Plaza
	createPortal(f, c + Vector3.new(0, 0, 62), GameConfig.PALETTE.BrightGold, "Return to Sunhaven Plaza", "town")

	-- Zone Spring Shrine
	createSpringShrine(f, c + Vector3.new(-32, 0, 42), zoneId, GameConfig.ZONES[zoneId].name .. " Shrine")

	-- Decorative Props (Creator Store templates when available + rich multi-part fallbacks)
	for i = 1, 14 do
		local ang = (i / 14) * math.pi * 2
		local r = 60 + (i % 3) * 8
		local p = c + Vector3.new(math.cos(ang) * r, 0, math.sin(ang) * r * 0.85)
		if propKind == "tree" then
			if not tryCloneTemplate("FantasyTree", p, ang, 24 + (i % 3) * 4, f) then
				makePart({ Name = "Trunk", Size = Vector3.new(2, 8, 2), Color = Color3.fromRGB(102, 72, 46), Material = Enum.Material.Wood, Position = p + Vector3.new(0, 4, 0), Parent = f })
				makePart({ Name = "CanopyMain", Shape = Enum.PartType.Ball, Size = Vector3.new(7.5, 6.2, 7.5), Color = Color3.fromRGB(64, 152, 72), Material = Enum.Material.Grass, Position = p + Vector3.new(0, 9.2, 0), Parent = f })
				makePart({ Name = "CanopySide", Shape = Enum.PartType.Ball, Size = Vector3.new(5.2, 4.6, 5.2), Color = Color3.fromRGB(84, 178, 86), Material = Enum.Material.Grass, Position = p + Vector3.new(2.6, 8.2, 1.4), Parent = f })
			end
		elseif propKind == "pillar" then
			if not tryCloneTemplate("RuinsPillar", p, ang, 18 + (i % 3) * 4, f) then
				makePart({ Name = "RuinPillar", Size = Vector3.new(3.5, 12 + (i % 4) * 3, 3.5), Color = Color3.fromRGB(88, 96, 118), Material = Enum.Material.Cobblestone, Position = p + Vector3.new(0, 6, 0), Parent = f })
				makePart({ Name = "RuneBand", Size = Vector3.new(3.7, 0.8, 3.7), Color = accentColor, Material = Enum.Material.Neon, Position = p + Vector3.new(0, 4, 0), Parent = f })
			end
			local glow = makePart({ Name = "RuinGlow", Shape = Enum.PartType.Ball, Size = Vector3.new(1.0, 1.0, 1.0), Color = accentColor, Material = Enum.Material.Neon, CanCollide = false, Position = p + Vector3.new(0, 3.5, 0), Parent = f })
			local pl = Instance.new("PointLight", glow)
			pl.Color = accentColor
			pl.Brightness = 1.6
			pl.Shadows = true
			pl.Range = 20
		else
			makePart({ Name = "ObsidianSpire", Size = Vector3.new(4, 14 + (i % 3) * 5, 4), Color = Color3.fromRGB(38, 32, 42), Material = Enum.Material.Basalt, Position = p + Vector3.new(0, 6, 0), Parent = f })
			local crack = makePart({ Name = "LavaCrack", Size = Vector3.new(13, 0.3, 1.6), Color = Color3.fromRGB(255, 102, 32), Material = Enum.Material.Neon, CanCollide = false, CFrame = CFrame.new(p + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, ang, 0), Parent = f })
			local pl = Instance.new("PointLight", crack)
			pl.Color = Color3.fromRGB(255, 96, 32)
			pl.Brightness = 1.8
			pl.Range = 22
		end
	end

	-- Breakable Crates & Pots
	for i = 1, 8 do
		local ang = (i / 8) * math.pi * 2 + 0.3
		local bp = c + Vector3.new(math.cos(ang) * 34, 0, math.sin(ang) * 28 + 10)
		createBreakable(f, bp, zoneId, if i % 2 == 0 then "pot" else "crate")
	end
end

function WorldBuilder.buildAll()
	-- Remove default Baseplate so its Y = 0 surface never Z-fights with PlazaFloor / FieldFloor
	local defaultBaseplate = workspace:FindFirstChild("Baseplate")
	if defaultBaseplate then
		defaultBaseplate:Destroy()
	end
	for _, child in ipairs(workspace:GetChildren()) do
		if child:IsA("BasePart") and string.lower(child.Name) == "baseplate" then
			child:Destroy()
		end
	end

	-- PoE-2 / Torchlight Future Lighting & Tilt-Shift Post-Processing
	pcall(function()
		Lighting.Technology = Enum.Technology.Future
	end)
	Lighting.GlobalShadows = true
	Lighting.Brightness = 2.2
	Lighting.EnvironmentDiffuseScale = 0.8
	Lighting.EnvironmentSpecularScale = 0.9
	Lighting.ClockTime = 16.5
	Lighting.Ambient = Color3.fromRGB(68, 74, 96)
	Lighting.OutdoorAmbient = Color3.fromRGB(115, 110, 128)

	local function refreshEffect(className: string, name: string): any
		local oldEff = Lighting:FindFirstChild(name)
		if oldEff then
			oldEff:Destroy()
		end
		local eff = Instance.new(className)
		eff.Name = name
		eff.Parent = Lighting
		return eff
	end

	local atmo = refreshEffect("Atmosphere", "SunhavenAtmosphere") :: Atmosphere
	atmo.Density = 0.26
	atmo.Offset = 0.2
	atmo.Color = Color3.fromRGB(210, 185, 165)
	atmo.Decay = Color3.fromRGB(92, 82, 110)
	atmo.Glare = 0.25
	atmo.Haze = 1.4

	local bloom = refreshEffect("BloomEffect", "SunhavenBloom") :: BloomEffect
	bloom.Intensity = 0.8
	bloom.Size = 28
	bloom.Threshold = 1.1

	local cc = refreshEffect("ColorCorrectionEffect", "SunhavenColorCorrection") :: ColorCorrectionEffect
	cc.Contrast = 0.12
	cc.Saturation = 0.18
	cc.TintColor = Color3.fromRGB(255, 248, 240)

	local dof = refreshEffect("DepthOfFieldEffect", "SunhavenDOF") :: DepthOfFieldEffect
	dof.FarIntensity = 0.22
	dof.FocusDistance = 52
	dof.InFocusRadius = 28
	dof.NearIntensity = 0.15

	-- Preserve persistent Studio diorama if present (bind interactive props & spawn dynamic NPCs)
	local existingWorld = workspace:FindFirstChild("World")
	if existingWorld and existingWorld:GetAttribute("PersistentStudioMap") == true then
		local lbBoard = existingWorld:FindFirstChild("LeaderboardGui", true)
		if lbBoard and lbBoard:IsA("SurfaceGui") then
			WorldBuilder.LeaderboardSurface = lbBoard
		end
		for _, desc in ipairs(existingWorld:GetDescendants()) do
			if desc:IsA("BasePart") then
				desc.Locked = true
				local tz = desc:GetAttribute("TargetZone")
				if type(tz) == "string" then
					table.insert(WorldBuilder.Portals, { part = desc, targetZone = tz, label = desc.Name })
				end
				if desc:GetAttribute("Breakable") == true then
					local z = desc:GetAttribute("Zone") or "meadow"
					WorldBuilder.Breakables[desc] = {
						zone = tostring(z),
						kind = if string.find(desc.Name, "pot") then "pot" else "crate",
						hp = 1,
						maxHp = 1,
						respawnAt = 0,
						basePos = desc.Position,
					}
				end
				if string.sub(desc.Name, 1, 14) == "ShrineCrystal_" then
					local z = string.sub(desc.Name, 15)
					WorldBuilder.Shrines[desc] = { zone = z, name = GameConfig.ZONES[z] and GameConfig.ZONES[z].name or "Spring Shrine" }
				end
			end
		end
		-- Spawn dynamic NPCs onto Sunhaven Plaza if not already present
		local townFolder = existingWorld:FindFirstChild("Town_SunhavenPlaza") or existingWorld
		local c = WorldBuilder.ZONE_CENTERS.town
		if not townFolder:FindFirstChild("NPC_valeria") then
			WorldBuilder.NPCs.valeria = ModelFactory.createNPC({ id = "valeria", name = "Captain Valeria", role = "Guild & Quests", actionText = "Quests / Class", cframe = CFrame.new(c + Vector3.new(0, 3, -18)), bodyColor = Color3.fromRGB(185, 58, 46), accentColor = GameConfig.PALETTE.SunGold, hatColor = GameConfig.PALETTE.SunGold, parent = townFolder })
			WorldBuilder.NPCs.gorin = ModelFactory.createNPC({ id = "gorin", name = "Blacksmith Gorin", role = "Forge & Enchant", actionText = "Open Forge", cframe = CFrame.new(c + Vector3.new(-32, 0, -6)) * CFrame.Angles(0, math.rad(-90), 0), bodyColor = Color3.fromRGB(66, 52, 46), accentColor = Color3.fromRGB(255, 138, 61), parent = townFolder })
			WorldBuilder.NPCs.mira = ModelFactory.createNPC({ id = "mira", name = "Merchant Mira", role = "Shop & Sell", actionText = "Open Shop", cframe = CFrame.new(c + Vector3.new(-30, 0, 18)) * CFrame.Angles(0, math.rad(-180), 0), bodyColor = Color3.fromRGB(64, 148, 92), accentColor = GameConfig.PALETTE.BrightGold, parent = townFolder })
			WorldBuilder.NPCs.elara = ModelFactory.createNPC({ id = "elara", name = "Mage Elara", role = "Pets & Portals", actionText = "Warp / Pets", cframe = CFrame.new(c + Vector3.new(24, 0, -14)) * CFrame.Angles(0, math.rad(40), 0), bodyColor = Color3.fromRGB(64, 88, 178), accentColor = Color3.fromRGB(127, 227, 240), hatColor = Color3.fromRGB(185, 103, 255), parent = townFolder })
		end
		return existingWorld
	end

	local old = workspace:FindFirstChild("World")
	if old then
		old:Destroy()
	end
	local worldFolder = Instance.new("Folder")
	worldFolder.Name = "World"
	worldFolder.Parent = workspace

	buildTownHub(worldFolder)
	buildCombatZone(worldFolder, "meadow", Color3.fromRGB(76, 138, 68), Enum.Material.Grass, Color3.fromRGB(76, 209, 124), "tree")
	buildCombatZone(worldFolder, "ruins", Color3.fromRGB(62, 68, 92), Enum.Material.Slate, Color3.fromRGB(127, 227, 240), "pillar")
	buildCombatZone(worldFolder, "spire", Color3.fromRGB(48, 38, 42), Enum.Material.Basalt, Color3.fromRGB(255, 107, 44), "spire")

	return worldFolder
end

return WorldBuilder
]==]
SERVER_MOD_SOURCES.PlayerDataManager = [==[
--!strict
-- PlayerDataManager.luau
-- Safe DataStore wrapper with automatic in-memory fallback for unpublished Roblox Studio testing.

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local ClassData = require(Shared:WaitForChild("ClassData"))
local ItemDatabase = require(Shared:WaitForChild("ItemDatabase"))

local PlayerDataManager = {}

local DATASTORE_NAME = "SunhavenChronicles_v1"
local dataStore: DataStore? = nil
local useMemoryFallback = false

do
	local ok, ds = pcall(function()
		return DataStoreService:GetDataStore(DATASTORE_NAME)
	end)
	if ok and ds then
		dataStore = ds
	else
		useMemoryFallback = true
		warn("[PlayerDataManager] DataStoreService unavailable; using in-memory fallback profile storage.")
	end
end

local profiles: { [Player]: any } = {}
local runtimeStats: { [Player]: any } = {}

local function makeStarterWeapon(classId: string)
	local names = ItemDatabase.WEAPON_NAMES
	return {
		uid = "starter_" .. classId,
		slot = "weapon",
		kind = "weapon",
		name = names[classId] or "Sunsteel Blade",
		rarity = "common",
		level = 1,
		forge = 0,
		trait = nil,
		stats = { atk = 8 },
		sell = 15,
	}
end

function PlayerDataManager.createDefaultProfile(classId: string?)
	local cid = if classId and ClassData.CLASSES[classId] then classId else "knight"
	local skillLevels = {}
	for _, sId in ipairs(ClassData.CLASSES[cid].skills) do
		skillLevels[sId] = if sId == ClassData.CLASSES[cid].skills[1] then 1 else 0
	end

	return {
		version = GameConfig.SAVE_VERSION,
		classId = cid,
		subclassId = nil,
		level = 1,
		exp = 0,
		statPoints = 0,
		skillPoints = 0,
		gold = 100,
		shards = 2,
		potions = 3,
		stats = { str = 0, agi = 0, int = 0, vit = 0 },
		skillLevels = skillLevels,
		equipment = {
			weapon = makeStarterWeapon(cid),
			armor = nil,
			ring = nil,
		},
		inventory = {},
		unlockedPets = { "moss_sprite" },
		equippedPet = nil,
		relics = {},
		activeRelic = nil,
		activeQuest = { id = "mq1", counts = { 0 } },
		completedQuests = {},
		activeBounty = nil,
		unlockedZones = { "town", "meadow" },
		bossKills = {},
		bestCP = 0,
		zone = "town",
	}
end

function PlayerDataManager.recomputeStats(player: Player)
	local p = profiles[player]
	if not p then
		return nil
	end
	local cls = ClassData.CLASSES[p.classId] or ClassData.CLASSES.knight
	local awk = if p.subclassId then ClassData.AWAKENINGS[p.subclassId] else nil

	-- Auto-unlock class skills once player reaches sk.unlock (fixes Luau truthy-0 bug)
	p.skillLevels = p.skillLevels or {}
	for _, sId in ipairs(cls.skills) do
		local sk = ClassData.SKILLS[sId]
		if sk and p.level >= (sk.unlock or 1) and (p.skillLevels[sId] or 0) <= 0 then
			p.skillLevels[sId] = 1
		end
	end
	if awk and awk.signatureSkill and (p.skillLevels[awk.signatureSkill] or 0) <= 0 then
		p.skillLevels[awk.signatureSkill] = 1
	end

	local eq = { atk = 0, maxHp = 0, def = 0, crit = 0, str = 0, agi = 0, int = 0, vit = 0 }
	for _, slot in ipairs({ "weapon", "armor", "ring" }) do
		local it = p.equipment and p.equipment[slot]
		if it then
			local st = ItemDatabase.itemStats(it)
			for k, v in pairs(st) do
				if eq[k] ~= nil then
					eq[k] += v
				end
			end
		end
	end

	-- Weapon enchant trait bonuses
	local traitId = p.equipment.weapon and p.equipment.weapon.trait
	local trait = if traitId then ItemDatabase.ENCHANT_TRAITS[traitId] else nil
	local atkPct = 0
	local critExtra = 0
	local cdReduction = 0
	local staggerBonus = 0
	local lifeSteal = 0
	if trait then
		if trait.stats then
			for k, v in pairs(trait.stats) do
				if eq[k] ~= nil then
					eq[k] += v
				end
			end
		end
		atkPct += trait.atkPct or 0
		critExtra += trait.stats and trait.stats.crit or 0
		cdReduction += trait.cdReduction or 0
		staggerBonus += trait.staggerBonus or 0
		lifeSteal += trait.lifeSteal or 0
	end

	-- Pet bonuses
	local pet = if p.equippedPet then ItemDatabase.PETS[p.equippedPet] else nil
	local maxHpPct = 0
	if pet and pet.bonus then
		atkPct += pet.bonus.atkPct or 0
		maxHpPct += pet.bonus.maxHpPct or 0
		critExtra += pet.bonus.crit or 0
		cdReduction += pet.bonus.cdReduction or 0
		eq.str += pet.bonus.str or 0
		eq.agi += pet.bonus.agi or 0
		eq.int += pet.bonus.int or 0
		eq.vit += pet.bonus.vit or 0
	end

	-- Boss Relic bonuses
	local relic = p.activeRelic
	if relic == "moss_crown" then
		maxHpPct += 0.15
	elseif relic == "aether_core" then
		cdReduction += 0.15
	elseif relic == "ignis_fang" then
		critExtra += 0.12
	end

	local totalStats = {
		str = 4 + cls.bonus.str + (awk and awk.bonus.str or 0) + p.stats.str + eq.str,
		agi = 4 + cls.bonus.agi + (awk and awk.bonus.agi or 0) + p.stats.agi + eq.agi,
		int = 4 + cls.bonus.int + (awk and awk.bonus.int or 0) + p.stats.int + eq.int,
		vit = 4 + cls.bonus.vit + (awk and awk.bonus.vit or 0) + p.stats.vit + eq.vit,
	}

	local lv = p.level
	local wp = eq.atk
	local baseAtk: number
	if p.classId == "knight" then
		baseAtk = wp + totalStats.str * 2.4 + lv * 1.6
	elseif p.classId == "mage" then
		baseAtk = wp + totalStats.int * 2.5 + lv * 1.5
	else
		baseAtk = wp + totalStats.agi * 1.7 + totalStats.str * 0.8 + lv * 1.5
	end

	local atk = math.round(baseAtk * (1 + atkPct))
	local skillAtk = math.round(atk * (1 + totalStats.int * 0.012))
	local maxHp = math.round((cls.hpBase + totalStats.vit * 14 + lv * 10 + eq.maxHp) * (1 + maxHpPct))
	local maxMp = math.round(cls.mpBase + totalStats.int * 7 + lv * 3)
	local def = math.round((cls.defBase + totalStats.vit * 1.4 + lv * 0.8 + eq.def) * 10) / 10
	local crit = math.min(GameConfig.COMBAT.MaxCritChance, 0.05 + totalStats.agi * 0.007 + (if p.classId == "ranger" then 0.06 else 0) + eq.crit + critExtra)
	local critMult = GameConfig.COMBAT.CritMultBase + (if relic == "ignis_fang" then 0.2 else 0)
	local cp = GameConfig.calculateCP(atk, maxHp, def, crit, lv)

	p.bestCP = math.max(p.bestCP or 0, cp)

	local derived = {
		stats = totalStats,
		atk = atk,
		skillAtk = skillAtk,
		maxHp = maxHp,
		maxMp = maxMp,
		def = def,
		crit = crit,
		critMult = critMult,
		cdMult = math.max(0.45, 1 - cdReduction),
		atkSpeed = 1 + totalStats.agi * 0.018,
		moveSpeed = 16 * (1 + math.min(0.35, totalStats.agi * 0.006)),
		mpRegen = (1.2 + totalStats.int * 0.12) * (if relic == "aether_core" then 1.2 else 1.0),
		staggerBonus = staggerBonus,
		lifeSteal = lifeSteal,
		cp = cp,
	}
	runtimeStats[player] = derived
	return derived
end

function PlayerDataManager.loadProfile(player: Player)
	local loaded: any = nil
	if dataStore and not useMemoryFallback then
		local ok, result = pcall(function()
			return dataStore:GetAsync("u_" .. player.UserId)
		end)
		if ok and type(result) == "table" then
			loaded = result
		elseif not ok then
			useMemoryFallback = true
			warn("[PlayerDataManager] GetAsync failed (" .. tostring(result) .. "); falling back to in-memory session profile.")
		end
	end

	local profile = loaded or PlayerDataManager.createDefaultProfile("knight")
	-- Ensure critical tables exist after schema updates
	profile.stats = profile.stats or { str = 0, agi = 0, int = 0, vit = 0 }
	profile.equipment = profile.equipment or { weapon = makeStarterWeapon(profile.classId), armor = nil, ring = nil }
	profile.inventory = profile.inventory or {}
	profile.unlockedPets = profile.unlockedPets or { "moss_sprite" }
	profile.completedQuests = profile.completedQuests or {}
	profile.unlockedZones = profile.unlockedZones or { "town", "meadow" }
	profile.bossKills = profile.bossKills or {}
	profile.bestCP = profile.bestCP or 0

	profiles[player] = profile
	PlayerDataManager.recomputeStats(player)
	return profile
end

function PlayerDataManager.saveProfile(player: Player): boolean
	local p = profiles[player]
	if not p or not dataStore or useMemoryFallback then
		return false
	end
	local ok, err = pcall(function()
		dataStore:SetAsync("u_" .. player.UserId, p)
	end)
	if not ok then
		warn("[PlayerDataManager] SetAsync failed for " .. player.Name .. ": " .. tostring(err))
		return false
	end
	return true
end

function PlayerDataManager.getProfile(player: Player)
	return profiles[player]
end

function PlayerDataManager.getDerived(player: Player)
	return runtimeStats[player] or PlayerDataManager.recomputeStats(player)
end

function PlayerDataManager.removeProfile(player: Player)
	PlayerDataManager.saveProfile(player)
	profiles[player] = nil
	runtimeStats[player] = nil
end

function PlayerDataManager.getTopCPList(): { { name: string, cp: number, level: number } }
	local list = {}
	for plr, prof in pairs(profiles) do
		local d = runtimeStats[plr]
		table.insert(list, {
			name = plr.Name,
			cp = if d then d.cp else (prof.bestCP or 0),
			level = prof.level or 1,
		})
	end
	table.sort(list, function(a, b)
		return a.cp > b.cp
	end)
	return list
end

return PlayerDataManager
]==]
SERVER_MOD_SOURCES.ProgressionService = [==[
--!strict
-- ProgressionService.luau
-- Stat allocation, Skill leveling, Lv.15 Awakening, Inventory/Equip/Sell Common,
-- Blacksmith +1..+10 Forge & Trait Enchanting, Pets, Quests, and Server Announcements.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local ClassData = require(Shared:WaitForChild("ClassData"))
local ItemDatabase = require(Shared:WaitForChild("ItemDatabase"))
local QuestDatabase = require(Shared:WaitForChild("QuestDatabase"))

local ModelFactory = require(script.Parent:WaitForChild("ModelFactory"))
local WorldBuilder = require(script.Parent:WaitForChild("WorldBuilder"))
local PlayerDataManager = require(script.Parent:WaitForChild("PlayerDataManager"))

local ProgressionService = {}

local remotesRef: Folder? = nil
local itemUidSeq = 1

function ProgressionService.init(remotes: Folder)
	remotesRef = remotes
end

local function notify(player: Player, title: string, sub: string?, kind: string?)
	if not remotesRef then
		return
	end
	local ev = remotesRef:FindFirstChild("Notify") :: RemoteEvent?
	if ev then
		ev:FireClient(player, title, sub or "", kind or "info")
	end
end

local function announce(message: string, color: Color3?)
	if not remotesRef then
		return
	end
	local ev = remotesRef:FindFirstChild("ServerAnnouncement") :: RemoteEvent?
	if ev then
		ev:FireAllClients(message, color or GameConfig.PALETTE.BrightGold)
	end
end

function ProgressionService.syncPlayer(player: Player)
	if not remotesRef then
		return
	end
	local prof = PlayerDataManager.getProfile(player)
	local d = PlayerDataManager.recomputeStats(player)
	if not prof or not d then
		return
	end

	-- Apply speed & MaxHP to Roblox Humanoid
	local char = player.Character
	if char then
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			local ratio = if hum.MaxHealth > 0 then hum.Health / hum.MaxHealth else 1
			hum.MaxHealth = d.maxHp
			hum.Health = math.clamp(math.round(d.maxHp * ratio), 1, d.maxHp)
			hum.WalkSpeed = d.moveSpeed
		end
		local wep = prof.equipment and prof.equipment.weapon
		if wep then
			ModelFactory.attachWeapon(char, prof.classId, wep.rarity or "common", wep.forge or 0)
		end
		ModelFactory.attachPet(char, prof.equippedPet)
	end

	local ev = remotesRef:FindFirstChild("ProfileSync") :: RemoteEvent?
	if ev then
		ev:FireClient(player, prof, d)
	end

	-- Update Top 3 CP leaderboard in Sunhaven Plaza
	WorldBuilder.updateLeaderboard(PlayerDataManager.getTopCPList())
end

local CLASS_WEAPON_BASES = {
	knight = { "Blade", "Broadsword", "Claymore", "Sunblade" },
	mage = { "Staff", "Wand", "Scepter", "Starcaster" },
	ranger = { "Bow", "Longbow", "Recurve", "Galebow" },
}

local function rollGeneratedGear(slot: string, level: number, rarity: string, classId: string?)
	itemUidSeq += 1
	local rar = GameConfig.RARITIES[rarity] or GameConfig.RARITIES.common
	local stats: { [string]: any } = {}
	local name = ""

	if slot == "weapon" then
		stats.atk = math.round((14 + level * 1.2) * rar.mult)
		local bases = CLASS_WEAPON_BASES[classId or "knight"] or CLASS_WEAPON_BASES.knight
		local baseName = bases[math.random(1, #bases)]
		name = rar.label .. " " .. baseName .. " Lv." .. level
	elseif slot == "armor" then
		stats.maxHp = math.round((24 + level * 5) * rar.mult)
		stats.def = math.round((2 + level * 0.45) * rar.mult)
		name = rar.label .. " Cuirass Lv." .. level
	else
		slot = "ring"
		stats.crit = math.round((0.02 + rar.mult * 0.015) * 100) / 100
		stats.str = math.max(1, math.round((1 + level * 0.14) * rar.mult))
		name = rar.label .. " Signet Lv." .. level
	end

	return {
		uid = "it_" .. tostring(os.time()) .. "_" .. tostring(itemUidSeq),
		slot = slot,
		kind = slot,
		name = name,
		rarity = rarity,
		level = level,
		forge = 0,
		trait = nil,
		stats = stats,
		sell = math.round((14 + level * 4) * rar.sellMult),
	}
end

local function addExp(player: Player, amount: number)
	local prof = PlayerDataManager.getProfile(player)
	if not prof or prof.level >= GameConfig.MAX_LEVEL then
		return
	end
	prof.exp += amount
	local leveledUp = false
	while prof.level < GameConfig.MAX_LEVEL do
		local need = GameConfig.expToNext(prof.level)
		if prof.exp >= need then
			prof.exp -= need
			prof.level += 1
			prof.statPoints += 3
			prof.skillPoints += 1
			leveledUp = true
			if prof.level == GameConfig.AWAKENING_LEVEL then
				notify(player, "Lv.15 Awakening Ready!", "Speak with Captain Valeria to choose your Subclass!", "level")
			end
		else
			break
		end
	end
	if leveledUp then
		-- Auto-unlock newly eligible class skills (fixes Luau truthy-0 bug)
		local cls = ClassData.CLASSES[prof.classId]
		if cls then
			prof.skillLevels = prof.skillLevels or {}
			for _, sId in ipairs(cls.skills) do
				local sk = ClassData.SKILLS[sId]
				if sk and prof.level >= (sk.unlock or 1) and (prof.skillLevels[sId] or 0) <= 0 then
					prof.skillLevels[sId] = 1
					notify(player, "Skill Unlocked!", sk.name .. " is now ready to use!", "quest")
				end
			end
		end
		notify(player, "LEVEL UP! Lv." .. prof.level, "+3 Stat Points • +1 Skill Point", "level")
		if player.Character then
			local hum = player.Character:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.Health = hum.MaxHealth
			end
		end
	end
end

local function advanceQuestProgress(player: Player, enemyId: string, zoneId: string, isBoss: boolean)
	local prof = PlayerDataManager.getProfile(player)
	if not prof or not prof.activeQuest then
		return
	end
	local qDef = QuestDatabase.getMainQuestById(prof.activeQuest.id)
	if not qDef then
		return
	end
	for i, g in ipairs(qDef.goals) do
		local hit = (g.kind == "kill" and not isBoss and g.target == enemyId)
			or (g.kind == "boss" and isBoss and g.target == enemyId)
			or (g.kind == "zoneKill" and not isBoss and g.target == zoneId)
			or (g.kind == "level" and prof.level >= g.count)
		if hit then
			prof.activeQuest.counts[i] = math.min(g.count, (prof.activeQuest.counts[i] or 0) + 1)
		end
	end
end

local function emitLootBeam(player: Player, pos: Vector3, rarity: string, label: string)
	if not remotesRef then
		return
	end
	local ev = remotesRef:FindFirstChild("CombatVFX") :: RemoteEvent?
	if ev then
		ev:FireAllClients("lootDrop", {
			position = pos,
			rarity = rarity,
			label = label,
			userId = player.UserId,
		})
	end
end

function ProgressionService.grantCombatRewards(player: Player, enemyId: string, zoneId: string, isBoss: boolean, isElite: boolean, exp: number, gold: number, shards: number, enemyLv: number, dropPos: Vector3?)
	local prof = PlayerDataManager.getProfile(player)
	if not prof then
		return
	end
	local beamPos = dropPos or (player.Character and player.Character.PrimaryPart and player.Character.PrimaryPart.Position) or Vector3.zero
	prof.gold += gold
	prof.shards += shards
	addExp(player, exp)
	if shards > 0 then
		emitLootBeam(player, beamPos + Vector3.new(math.random(-2, 2), 0, math.random(-2, 2)), "rare", string.format("+%d Aether Shard", shards))
	end

	if isBoss then
		prof.bossKills[enemyId] = (prof.bossKills[enemyId] or 0) + 1
		announce(string.format("★ %s defeated %s (Lv.%d)! ★", player.Name, enemyId, enemyLv), GameConfig.PALETTE.BrightGold)
		-- Unlock next zone
		if enemyId == "mossking" and not table.find(prof.unlockedZones, "ruins") then
			table.insert(prof.unlockedZones, "ruins")
			notify(player, "Zone Unlocked!", "Moonlit Ruins is now accessible via Warp!", "quest")
		elseif enemyId == "malakor" and not table.find(prof.unlockedZones, "spire") then
			table.insert(prof.unlockedZones, "spire")
			notify(player, "Zone Unlocked!", "Ember Spire is now accessible via Warp!", "quest")
		end

		-- Grant Boss Relic on first kill (auto-equip if activeRelic is nil)
		prof.relics = prof.relics or {}
		local BOSS_RELICS = {
			mossking = "moss_crown",
			malakor = "aether_core",
			ignis = "ignis_fang",
		}
		local relicId = BOSS_RELICS[enemyId]
		if relicId and not table.find(prof.relics, relicId) then
			table.insert(prof.relics, relicId)
			if not prof.activeRelic then
				prof.activeRelic = relicId
			end
			local relDef = ItemDatabase.RELICS[relicId]
			if relDef then
				notify(player, "Boss Relic Obtained!", relDef.name .. " — " .. relDef.desc, "level")
				announce(string.format("👑 %s claimed the Boss Relic: %s! 👑", player.Name, relDef.name), relDef.color)
				emitLootBeam(player, beamPos + Vector3.new(0, 0, 2), "legendary", relDef.name)
			end
		end

		-- 35% chance to unlock the zone's Aether Spirit Pet
		local BOSS_PETS = {
			mossking = { "lunar_wisp", "ember_drake" },
			malakor = { "astral_phoenix" },
			ignis = { "sunhaven_seraph" },
		}
		local petPool = BOSS_PETS[enemyId]
		if petPool and math.random() < 0.35 then
			prof.unlockedPets = prof.unlockedPets or {}
			local petId = petPool[math.random(1, #petPool)]
			if not table.find(prof.unlockedPets, petId) then
				table.insert(prof.unlockedPets, petId)
				local pDef = ItemDatabase.PETS[petId]
				if pDef then
					notify(player, "Spirit Pet Unlocked!", pDef.name .. " (" .. pDef.desc .. ")", "level")
					announce(string.format("✦ %s bonded with Aether Pet: %s! ✦", player.Name, pDef.name), pDef.color)
					emitLootBeam(player, beamPos + Vector3.new(2, 0, -2), pDef.rarity or "epic", pDef.name)
				end
			end
		end
	end

	-- Loot drop roll (class-matched weapons)
	local dropChance = if isBoss then 1.0 elseif isElite then 0.65 else 0.16
	if math.random() < dropChance and #prof.inventory < GameConfig.INV_MAX then
		local src = if isBoss then "boss" elseif isElite then "elite" else "normal"
		local rar = ItemDatabase.rollRarity(src)
		local slot = ({ "weapon", "armor", "ring" })[math.random(1, 3)]
		local gear = rollGeneratedGear(slot, enemyLv, rar, prof.classId)
		table.insert(prof.inventory, gear)
		notify(player, "Loot: " .. gear.name, string.upper(rar), "loot")
		emitLootBeam(player, beamPos, rar, gear.name)
		if rar == "legendary" or rar == "mythic" then
			local rarColor = GameConfig.RARITIES[rar].color
			announce(string.format("✦ %s obtained a %s drop: %s! ✦", player.Name, string.upper(rar), gear.name), rarColor)
		end
	end

	advanceQuestProgress(player, enemyId, zoneId, isBoss)
	ProgressionService.syncPlayer(player)
end

function ProgressionService.grantBreakableLoot(player: Player, gold: number, shards: number)
	local prof = PlayerDataManager.getProfile(player)
	if not prof then
		return
	end
	prof.gold += gold
	prof.shards += shards
	ProgressionService.syncPlayer(player)
end

function ProgressionService.allocateStat(player: Player, statKey: string)
	local prof = PlayerDataManager.getProfile(player)
	if not prof or prof.statPoints <= 0 or prof.stats[statKey] == nil then
		return false
	end
	prof.statPoints -= 1
	prof.stats[statKey] += 1
	ProgressionService.syncPlayer(player)
	return true
end

function ProgressionService.upgradeSkill(player: Player, skillId: string)
	local prof = PlayerDataManager.getProfile(player)
	if not prof or prof.skillPoints <= 0 then
		return false
	end
	local cur = prof.skillLevels[skillId] or 0
	if cur >= GameConfig.MAX_SKILL_RANK then
		return false
	end
	prof.skillPoints -= 1
	prof.skillLevels[skillId] = cur + 1
	ProgressionService.syncPlayer(player)
	return true
end

function ProgressionService.selectClass(player: Player, classId: string)
	local prof = PlayerDataManager.getProfile(player)
	if not prof or not ClassData.CLASSES[classId] then
		return false
	end
	prof.classId = classId
	prof.subclassId = nil
	prof.skillLevels = {}
	local firstSkill = ClassData.CLASSES[classId].skills[1]
	for _, sId in ipairs(ClassData.CLASSES[classId].skills) do
		prof.skillLevels[sId] = if sId == firstSkill then 1 else 0
	end
	if prof.equipment.weapon then
		prof.equipment.weapon.name = ItemDatabase.WEAPON_NAMES[classId] or "Sunsteel Blade"
	end
	notify(player, "Class Changed!", "You are now a " .. ClassData.CLASSES[classId].name, "quest")
	ProgressionService.syncPlayer(player)
	return true
end

function ProgressionService.selectAwakening(player: Player, subclassId: string)
	local prof = PlayerDataManager.getProfile(player)
	local awk = ClassData.AWAKENINGS[subclassId]
	if not prof or not awk or prof.level < GameConfig.AWAKENING_LEVEL or awk.baseClass ~= prof.classId then
		return false
	end
	prof.subclassId = subclassId
	prof.skillLevels[awk.signatureSkill] = 1
	notify(player, "Awakened!", awk.name .. " unlocked!", "level")
	ProgressionService.syncPlayer(player)
	return true
end

function ProgressionService.equipItem(player: Player, uid: string)
	local prof = PlayerDataManager.getProfile(player)
	if not prof then
		return false
	end
	for i, it in ipairs(prof.inventory) do
		if it.uid == uid then
			local slot = it.slot
			local old = prof.equipment[slot]
			prof.equipment[slot] = it
			table.remove(prof.inventory, i)
			if old then
				table.insert(prof.inventory, old)
			end
			ProgressionService.syncPlayer(player)
			return true
		end
	end
	return false
end

function ProgressionService.sellCommon(player: Player)
	local prof = PlayerDataManager.getProfile(player)
	if not prof then
		return 0
	end
	local earned = 0
	local kept = {}
	for _, it in ipairs(prof.inventory) do
		if it.rarity == "common" and (it.forge or 0) == 0 then
			earned += it.sell or 15
		else
			table.insert(kept, it)
		end
	end
	prof.inventory = kept
	prof.gold += earned
	if earned > 0 then
		notify(player, "Sold Common Gear", "+" .. earned .. " Gold", "loot")
	end
	ProgressionService.syncPlayer(player)
	return earned
end

function ProgressionService.forgeWeapon(player: Player)
	local prof = PlayerDataManager.getProfile(player)
	if not prof or not prof.equipment or not prof.equipment.weapon then
		return { ok = false, msg = "No weapon equipped" }
	end
	local wep = prof.equipment.weapon
	local cur = wep.forge or 0
	if cur >= GameConfig.FORGE_MAX then
		return { ok = false, msg = "Already maxed at +10" }
	end
	local cost = GameConfig.forgeCost(cur)
	if prof.gold < cost.gold or prof.shards < cost.shards then
		return { ok = false, msg = string.format("Need %d Gold & %d Shards", cost.gold, cost.shards) }
	end

	prof.gold -= cost.gold
	prof.shards -= cost.shards
	local success = math.random() <= cost.rate
	if success then
		wep.forge = cur + 1
		notify(player, "FORGE SUCCESS!", wep.name .. " is now +" .. wep.forge, "level")
		if wep.forge >= 8 then
			announce(string.format("🔥 %s forged %s to +%d! 🔥", player.Name, wep.name, wep.forge), GameConfig.PALETTE.BrightGold)
		end
	else
		notify(player, "Forge Failed", "Weapon stayed at +" .. cur, "warn")
	end
	ProgressionService.syncPlayer(player)
	return { ok = true, success = success, forge = wep.forge }
end

function ProgressionService.rerollTrait(player: Player)
	local prof = PlayerDataManager.getProfile(player)
	if not prof or not prof.equipment or not prof.equipment.weapon then
		return { ok = false, msg = "No weapon equipped" }
	end
	local c = GameConfig.TRAIT_REROLL_COST
	if prof.gold < c.gold or prof.shards < c.shards then
		return { ok = false, msg = string.format("Need %d Gold & %d Shards", c.gold, c.shards) }
	end
	prof.gold -= c.gold
	prof.shards -= c.shards

	local keys = {}
	for k in pairs(ItemDatabase.ENCHANT_TRAITS) do
		table.insert(keys, k)
	end
	local picked = keys[math.random(1, #keys)]
	prof.equipment.weapon.trait = picked
	local tDef = ItemDatabase.ENCHANT_TRAITS[picked]
	notify(player, "Trait Enchanted!", tDef.name .. " (" .. tDef.desc .. ")", "quest")
	ProgressionService.syncPlayer(player)
	return { ok = true, trait = picked }
end

function ProgressionService.equipPet(player: Player, petId: string?)
	local prof = PlayerDataManager.getProfile(player)
	if not prof then
		return false
	end
	if petId and not table.find(prof.unlockedPets, petId) then
		return false
	end
	prof.equippedPet = petId
	ProgressionService.syncPlayer(player)
	return true
end

function ProgressionService.turnInQuest(player: Player)
	local prof = PlayerDataManager.getProfile(player)
	if not prof or not prof.activeQuest then
		return false
	end
	local qDef = QuestDatabase.getMainQuestById(prof.activeQuest.id)
	if not qDef then
		return false
	end
	for i, g in ipairs(qDef.goals) do
		if (prof.activeQuest.counts[i] or 0) < g.count then
			return false
		end
	end
	local r = qDef.reward
	prof.gold += r.gold or 0
	prof.shards += r.shards or 0
	addExp(player, r.exp or 0)
	table.insert(prof.completedQuests, qDef.id)
	notify(player, "Quest Complete!", qDef.title .. " (+" .. (r.gold or 0) .. "G)", "quest")

	-- Advance to next main quest
	local nextIdx = #prof.completedQuests + 1
	local nextQ = QuestDatabase.MAIN_QUESTS[nextIdx]
	if nextQ then
		local counts = {}
		for _ in ipairs(nextQ.goals) do
			table.insert(counts, 0)
		end
		prof.activeQuest = { id = nextQ.id, counts = counts }
	else
		prof.activeQuest = nil
	end
	ProgressionService.syncPlayer(player)
	return true
end

function ProgressionService.warpPlayer(player: Player, zoneId: string)
	local center = WorldBuilder.ZONE_CENTERS[zoneId]
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not center or not hrp then
		return false
	end
	local prof = PlayerDataManager.getProfile(player)
	if prof then
		prof.unlockedZones = prof.unlockedZones or { "town", "meadow" }
		if zoneId ~= "town" and not table.find(prof.unlockedZones, zoneId) then
			local reqMsg = if zoneId == "ruins"
				then "Defeat King Slime in Verdant Meadow to unlock!"
				elseif zoneId == "spire" then "Defeat Lich Lord Malakor in Moonlit Ruins to unlock!"
				else "Complete the previous zone first!"
			notify(player, "Zone Locked", reqMsg, "warn")
			return false
		end
		prof.zone = zoneId
	end
	local offset = if zoneId == "town" then Vector3.new(0, 4, 22) else Vector3.new(0, 4, 48)
	hrp.CFrame = CFrame.new(center + offset)
	if remotesRef then
		local zEv = remotesRef:FindFirstChild("ZoneChanged") :: RemoteEvent?
		if zEv then
			zEv:FireClient(player, zoneId, GameConfig.ZONES[zoneId].name)
		end
	end
	return true
end

return ProgressionService
]==]
SERVER_MOD_SOURCES.CombatAndAIService = [==[
--!strict
-- CombatAndAIService.luau
-- Server-authoritative combat, skills, dash i-frames, status effects, telegraphed monster/boss AI,
-- Boss Stagger gauge, breakable crates/pots, and Spring Shrines.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local ClassData = require(Shared:WaitForChild("ClassData"))
local ItemDatabase = require(Shared:WaitForChild("ItemDatabase"))
local MonsterDatabase = require(Shared:WaitForChild("MonsterDatabase"))

local ModelFactory = require(script.Parent:WaitForChild("ModelFactory"))
local WorldBuilder = require(script.Parent:WaitForChild("WorldBuilder"))
local PlayerDataManager = require(script.Parent:WaitForChild("PlayerDataManager"))

local CombatAndAIService = {}

type EnemyEntry = {
	model: Model,
	def: any,
	zone: string,
	isBoss: boolean,
	isElite: boolean,
	level: number,
	hp: number,
	maxHp: number,
	atk: number,
	exp: number,
	goldMin: number,
	goldMax: number,
	spawnPos: Vector3,
	stagger: number,
	staggerMax: number,
	staggeredUntil: number,
	attackCd: number,
	bobPhase: number,
	windupUntil: number,
	status: { [string]: number },
	hitters: { [Player]: number },
}

local enemies: { [Model]: EnemyEntry } = {}
local playerState: { [Player]: { mp: number, cooldowns: { [string]: number }, iframesUntil: number, shieldUntil: number, shieldMult: number, hasteUntil: number, basicCd: number } } = {}
local bossRespawnAt: { [string]: number } = { meadow = 0, ruins = 0, spire = 0 }
local remotesRef: Folder? = nil
local progressionRef: any = nil
local enemiesFolder: Folder? = nil

function CombatAndAIService.init(remotes: Folder, progressionService: any)
	remotesRef = remotes
	progressionRef = progressionService

	local old = workspace:FindFirstChild("Enemies")
	if old then
		old:Destroy()
	end
	local ef = Instance.new("Folder")
	ef.Name = "Enemies"
	ef.Parent = workspace
	enemiesFolder = ef

	-- Hook Spring Shrines ProximityPrompts
	for crystal, info in pairs(WorldBuilder.Shrines) do
		local prompt = crystal:FindFirstChildOfClass("ProximityPrompt")
		if prompt then
			prompt.Triggered:Connect(function(player)
				CombatAndAIService.useShrine(player, info.name)
			end)
		end
	end

	-- Start main AI & regen loop
	task.spawn(CombatAndAIService.aiLoop)
end

local function syncMP(player: Player)
	local st = playerState[player]
	local d = PlayerDataManager.getDerived(player)
	if not st or not d then
		return
	end
	player:SetAttribute("MP", math.round(st.mp))
	player:SetAttribute("MaxMP", d.maxMp)
end

function CombatAndAIService.ensurePlayerState(player: Player)
	if not playerState[player] then
		local d = PlayerDataManager.getDerived(player)
		playerState[player] = {
			mp = if d then d.maxMp else 40,
			cooldowns = {},
			iframesUntil = 0,
			shieldUntil = 0,
			shieldMult = 1.0,
			hasteUntil = 0,
			basicCd = 0,
		}
		syncMP(player)
	end
	return playerState[player]
end

function CombatAndAIService.removePlayer(player: Player)
	playerState[player] = nil
end

function CombatAndAIService.getPlayerMP(player: Player): number
	local st = playerState[player]
	return if st then st.mp else 0
end

local function fireVFX(eventName: string, payload: any)
	if not remotesRef then
		return
	end
	local ev = remotesRef:FindFirstChild("CombatVFX") :: RemoteEvent?
	if ev then
		ev:FireAllClients(eventName, payload)
	end
end

local function notifyPlayer(player: Player, title: string, sub: string?, kind: string?)
	if not remotesRef then
		return
	end
	local ev = remotesRef:FindFirstChild("Notify") :: RemoteEvent?
	if ev then
		ev:FireClient(player, title, sub or "", kind or "info")
	end
end

function CombatAndAIService.useShrine(player: Player, shrineName: string)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local d = PlayerDataManager.getDerived(player)
	if not hum or not d then
		return
	end
	hum.Health = hum.MaxHealth
	local st = CombatAndAIService.ensurePlayerState(player)
	st.mp = d.maxMp
	st.hasteUntil = os.clock() + 12
	syncMP(player)
	notifyPlayer(player, shrineName, "HP/MP restored! +Haste for 12s", "quest")
	fireVFX("shrineHeal", { position = char and char.PrimaryPart and char.PrimaryPart.Position or Vector3.zero })
end

-- Real consumable potion (8s cooldown, restores 40% MaxHP + 40% MaxMP)
function CombatAndAIService.usePotion(player: Player)
	local prof = PlayerDataManager.getProfile(player)
	local d = PlayerDataManager.getDerived(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not prof or not d or not hum or hum.Health <= 0 then
		return
	end
	local st = CombatAndAIService.ensurePlayerState(player)
	local now = os.clock()
	if (st.cooldowns["potion"] or 0) > now then
		return
	end
	if (prof.potions or 0) <= 0 then
		notifyPlayer(player, "No Potions Left!", "Visit a Spring Shrine or complete quests for potions.", "warn")
		return
	end

	prof.potions -= 1
	st.cooldowns["potion"] = now + 8.0
	local healHp = math.round(hum.MaxHealth * 0.40)
	local healMp = math.round(d.maxMp * 0.40)
	hum.Health = math.min(hum.MaxHealth, hum.Health + healHp)
	st.mp = math.min(d.maxMp, st.mp + healMp)
	syncMP(player)

	local pos = char and char.PrimaryPart and char.PrimaryPart.Position or Vector3.zero
	fireVFX("shrineHeal", { position = pos })
	notifyPlayer(player, "Potion Used!", string.format("+%d HP  +%d MP  (x%d left)", healHp, healMp, prof.potions), "loot")

	if remotesRef then
		local cdEv = remotesRef:FindFirstChild("SkillCooldown") :: RemoteEvent?
		if cdEv then
			cdEv:FireClient(player, "potion", 8.0)
		end
	end
	if progressionRef then
		progressionRef.syncPlayer(player)
	end
end

-- Spawn a growing ground Telegraph indicator (circle / line / cone)
local function spawnTelegraph(shape: string, origin: Vector3, dir: Vector3, windup: number, radiusOrLen: number, width: number?, color: Color3)
	local tele = Instance.new("Part")
	tele.Name = "Telegraph"
	tele.Anchored = true
	tele.CanCollide = false
	tele.Material = Enum.Material.Neon
	tele.Color = color
	tele.Transparency = 0.55

	local targetSize: Vector3
	if shape == "line" then
		local w = width or 5
		tele.Shape = Enum.PartType.Block
		tele.Size = Vector3.new(w, 0.25, 1)
		local look = if dir.Magnitude > 0.01 then dir.Unit else Vector3.new(0, 0, -1)
		tele.CFrame = CFrame.lookAt(origin + look * (radiusOrLen * 0.5) + Vector3.new(0, 0.2, 0), origin + look * radiusOrLen + Vector3.new(0, 0.2, 0))
		targetSize = Vector3.new(w, 0.25, radiusOrLen)
	else
		-- circle or cone simplified to expanding warning disc on ground
		local dia = radiusOrLen * 2
		tele.Shape = Enum.PartType.Cylinder
		tele.Size = Vector3.new(0.25, 2, 2)
		tele.CFrame = CFrame.new(origin + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90))
		targetSize = Vector3.new(0.25, dia, dia)
	end

	tele.Parent = workspace
	local tw = TweenService:Create(tele, TweenInfo.new(windup, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = targetSize,
		Transparency = 0.22,
	})
	tw:Play()
	task.delay(windup + 0.08, function()
		if tele.Parent then
			tele:Destroy()
		end
	end)
end

local function damagePlayer(player: Player, rawDmg: number)
	local st = CombatAndAIService.ensurePlayerState(player)
	local now = os.clock()
	if now < st.iframesUntil then
		return
	end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local d = PlayerDataManager.getDerived(player)
	if not hum or hum.Health <= 0 or not d then
		return
	end

	local mult = if now < st.shieldUntil then st.shieldMult else 1.0
	local mitigated = math.max(1, math.round((rawDmg - d.def * 0.45) * mult))
	hum:TakeDamage(mitigated)
	fireVFX("damageNumber", {
		position = (char.PrimaryPart and char.PrimaryPart.Position or Vector3.zero) + Vector3.new(0, 3.2, 0),
		amount = mitigated,
		isCrit = false,
		isPlayerHit = true,
	})
end

local function applyDamageToEnemy(player: Player, entry: EnemyEntry, baseDmg: number, staggerAmount: number, isHeavy: boolean)
	if not entry.model.Parent or entry.hp <= 0 then
		return
	end
	local prof = PlayerDataManager.getProfile(player)
	local d = PlayerDataManager.getDerived(player)
	if not prof or not d then
		return
	end

	local now = os.clock()
	local isCrit = math.random() < d.crit
	local dmg = baseDmg * (if isCrit then d.critMult else 1.0)
	if entry.isBoss and now < entry.staggeredUntil then
		dmg *= (entry.def.staggerDmgMult or 1.5)
	end
	dmg = math.max(1, math.round(dmg))

	entry.hp -= dmg
	entry.hitters[player] = (entry.hitters[player] or 0) + dmg

	-- Lifesteal trait
	if d.lifeSteal > 0 and player.Character then
		local hum = player.Character:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 then
			hum.Health = math.min(hum.MaxHealth, hum.Health + math.max(1, math.round(dmg * d.lifeSteal)))
		end
	end

	-- Boss Stagger buildup
	if entry.isBoss and now >= entry.staggeredUntil and entry.staggerMax > 0 then
		local stGain = staggerAmount * (1 + d.staggerBonus)
		entry.stagger = math.min(entry.staggerMax, entry.stagger + stGain)
		if entry.stagger >= entry.staggerMax then
			entry.staggeredUntil = now + (entry.def.staggerDuration or 4.0)
			entry.stagger = 0
			fireVFX("bossStagger", {
				bossName = entry.def.name,
				position = entry.model.PrimaryPart and entry.model.PrimaryPart.Position or Vector3.zero,
			})
		end
	end

	ModelFactory.updateEnemyHUD(entry.model, entry.hp, entry.maxHp, entry.stagger, entry.staggerMax)

	local hitPos = entry.model.PrimaryPart and entry.model.PrimaryPart.Position or Vector3.zero
	fireVFX("hitFlash", { model = entry.model, isHeavy = isHeavy or isCrit })
	fireVFX("damageNumber", {
		position = hitPos + Vector3.new((math.random() - 0.5) * 1.6, 3.8, (math.random() - 0.5) * 1.6),
		amount = dmg,
		isCrit = isCrit,
		isHeavy = isHeavy,
	})

	-- Push updated Boss HUD to players in range
	if entry.isBoss and remotesRef then
		local bossEv = remotesRef:FindFirstChild("BossHUD") :: RemoteEvent?
		if bossEv then
			bossEv:FireAllClients({
				active = entry.hp > 0,
				name = entry.def.name,
				level = entry.level,
				hp = math.max(0, entry.hp),
				maxHp = entry.maxHp,
				stagger = entry.stagger,
				staggerMax = entry.staggerMax,
				staggered = now < entry.staggeredUntil,
			})
		end
	end

	-- Enemy defeated
	if entry.hp <= 0 then
		enemies[entry.model] = nil
		if entry.isBoss then
			bossRespawnAt[entry.zone] = os.clock() + 35
			if remotesRef then
				local bossEv = remotesRef:FindFirstChild("BossHUD") :: RemoteEvent?
				if bossEv then
					bossEv:FireAllClients({ active = false })
				end
			end
		end

		if progressionRef then
			for hitter, _ in pairs(entry.hitters) do
				if hitter.Parent then
					local gold = math.random(entry.goldMin, entry.goldMax)
					local shards = if entry.isBoss then (entry.def.shards or 3) elseif entry.isElite then 1 else (if math.random() < 0.14 then 1 else 0)
					progressionRef.grantCombatRewards(hitter, entry.def.id, entry.zone, entry.isBoss, entry.isElite, entry.exp, gold, shards, entry.level, hitPos)
				end
			end
		end

		entry.model:Destroy()
	end
end

local function checkBreakables(player: Player, origin: Vector3, range: number)
	local now = os.clock()
	for part, info in pairs(WorldBuilder.Breakables) do
		if info.respawnAt == 0 and part.Parent and (part.Position - origin).Magnitude <= range then
			info.respawnAt = now + 25
			part.Transparency = 1
			part.CanCollide = false
			local gold = math.random(8, 22)
			local shards = if math.random() < 0.35 then 1 else 0
			if progressionRef then
				progressionRef.grantBreakableLoot(player, gold, shards)
			end
			fireVFX("damageNumber", { position = part.Position + Vector3.new(0, 2, 0), amount = gold, isGold = true })
			task.delay(25, function()
				info.respawnAt = 0
				if part.Parent then
					part.Transparency = 0
					part.CanCollide = true
				end
			end)
		end
	end
end

function CombatAndAIService.performBasicAttack(player: Player, aimDir: Vector3?)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local prof = PlayerDataManager.getProfile(player)
	local d = PlayerDataManager.getDerived(player)
	if not hrp or not prof or not d then
		return
	end

	local st = CombatAndAIService.ensurePlayerState(player)
	local now = os.clock()
	local cls = ClassData.CLASSES[prof.classId] or ClassData.CLASSES.knight
	local cd = (cls.attack.cd or 0.45) / math.max(0.5, d.atkSpeed)
	if now < st.basicCd then
		return
	end
	st.basicCd = now + cd

	local look = if aimDir and aimDir.Magnitude > 0.05 then Vector3.new(aimDir.X, 0, aimDir.Z).Unit else hrp.CFrame.LookVector
	local range = if prof.classId == "knight" then 13 else 36
	local width = if prof.classId == "knight" then 10 else 6

	fireVFX("basicAttack", {
		userId = player.UserId,
		classId = prof.classId,
		origin = hrp.Position,
		dir = look,
		range = range,
	})

	checkBreakables(player, hrp.Position + look * 4, if prof.classId == "knight" then 12 else 22)

	for _, entry in pairs(enemies) do
		if entry.model.PrimaryPart then
			local delta = entry.model.PrimaryPart.Position - hrp.Position
			local flat = Vector3.new(delta.X, 0, delta.Z)
			local dist = flat.Magnitude
			if dist <= range then
				local dot = if dist > 0.1 then flat.Unit:Dot(look) else 1
				if dot >= 0.25 or dist <= 7 then
					applyDamageToEnemy(player, entry, d.atk * (cls.attack.mult or 1.0), 8, false)
					if prof.classId ~= "knight" then
						break
					end
				end
			end
		end
	end
end

function CombatAndAIService.performSkill(player: Player, skillId: string, aimDir: Vector3?)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local prof = PlayerDataManager.getProfile(player)
	local d = PlayerDataManager.getDerived(player)
	if not hrp or not hum or not prof or not d then
		return
	end

	local sk = ClassData.SKILLS[skillId]
	if not sk then
		return
	end
	-- Fix Luau truthy-0 bug: treat 0 as locked unless player meets sk.unlock
	local rawRank = (prof.skillLevels and prof.skillLevels[skillId]) or 0
	local rank = if rawRank > 0 then rawRank elseif prof.level >= (sk.unlock or 1) then 1 else 0
	if rank <= 0 then
		notifyPlayer(player, "Skill Locked", string.format("Unlocks at Lv.%d", sk.unlock or 1), "warn")
		return
	end
	if rawRank <= 0 then
		prof.skillLevels = prof.skillLevels or {}
		prof.skillLevels[skillId] = 1
	end

	local st = CombatAndAIService.ensurePlayerState(player)
	local now = os.clock()
	if (st.cooldowns[skillId] or 0) > now then
		return
	end
	if st.mp < sk.mp then
		notifyPlayer(player, "Not enough MP!", string.format("Need %d MP", sk.mp), "warn")
		return
	end

	st.mp -= sk.mp
	syncMP(player)
	local cd = GameConfig.skillRankCd(sk.cd, rank) * d.cdMult
	st.cooldowns[skillId] = now + cd

	local mult = sk.power * GameConfig.skillRankPower(rank)
	local dmg = d.skillAtk * mult
	local radius = sk.radius or 16
	local look = if aimDir and aimDir.Magnitude > 0.05 then Vector3.new(aimDir.X, 0, aimDir.Z).Unit else hrp.CFrame.LookVector

	-- Ranged/targeted skills center AoE forward on nearest enemy in front within 34 studs
	local RANGED_SKILLS = {
		starfall = true,
		volley = true,
		windtrap = true,
		barrage = true,
		supernova = true,
		chrono_rift = true,
		sky_piercer = true,
		phantom_volley = true,
	}
	local castCenter = hrp.Position
	if RANGED_SKILLS[skillId] then
		local bestPos: Vector3? = nil
		local bestDist = 34
		for _, entry in pairs(enemies) do
			if entry.model.PrimaryPart then
				local delta = entry.model.PrimaryPart.Position - hrp.Position
				local flat = Vector3.new(delta.X, 0, delta.Z)
				if flat.Magnitude <= bestDist and (flat.Magnitude < 2 or flat.Unit:Dot(look) >= 0.15) then
					bestDist = flat.Magnitude
					bestPos = entry.model.PrimaryPart.Position
				end
			end
		end
		castCenter = bestPos or (hrp.Position + look * 18)
	end

	if skillId == "aegis" then
		st.shieldUntil = now + (sk.duration or 4)
		st.shieldMult = 1 - (sk.dmgReduction or 0.65)
		hum.Health = math.min(hum.MaxHealth, hum.Health + hum.MaxHealth * (sk.healPct or 0.12))
	elseif skillId == "blink" then
		st.iframesUntil = now + (sk.iframes or 0.5)
		hrp.CFrame = hrp.CFrame + look * (sk.distance or 18)
		castCenter = hrp.Position
	end

	fireVFX("skillCast", {
		userId = player.UserId,
		skillId = skillId,
		classId = prof.classId,
		origin = castCenter,
		radius = radius,
	})

	if sk.power > 0 then
		checkBreakables(player, castCenter, radius)
		for _, entry in pairs(enemies) do
			if entry.model.PrimaryPart then
				local dist = (entry.model.PrimaryPart.Position - castCenter).Magnitude
				if dist <= radius + (if entry.isBoss then 8 else 4) then
					applyDamageToEnemy(player, entry, dmg, sk.stagger or 18, sk.heavyHit == true)
					if skillId == "frostnova" or skillId == "chrono_rift" then
						entry.status.slow = now + 3.0
					elseif skillId == "sunbreaker" then
						entry.status.stun = now + 1.5
					end
				end
			end
		end
	end

	if remotesRef then
		local cdEv = remotesRef:FindFirstChild("SkillCooldown") :: RemoteEvent?
		if cdEv then
			cdEv:FireClient(player, skillId, cd)
		end
	end
end

function CombatAndAIService.performDash(player: Player)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hrp then
		return
	end
	local st = CombatAndAIService.ensurePlayerState(player)
	local now = os.clock()
	if (st.cooldowns["dash"] or 0) > now then
		return
	end
	st.cooldowns["dash"] = now + 1.8
	st.iframesUntil = now + 0.35

	local look = hrp.CFrame.LookVector
	hrp.CFrame = hrp.CFrame + Vector3.new(look.X, 0, look.Z).Unit * 14
	fireVFX("dash", { origin = hrp.Position })
	if remotesRef then
		local cdEv = remotesRef:FindFirstChild("SkillCooldown") :: RemoteEvent?
		if cdEv then
			cdEv:FireClient(player, "dash", 1.8)
		end
	end
end

local function spawnEnemyInZone(zoneId: string)
	local zone = GameConfig.ZONES[zoneId]
	if not zone or zone.safe or not zone.monsters or not enemiesFolder then
		return
	end
	local totalW = 0
	for _, m in ipairs(zone.monsters) do
		totalW += m.weight
	end
	local roll = math.random() * totalW
	local pickId = zone.monsters[1].id
	for _, m in ipairs(zone.monsters) do
		roll -= m.weight
		if roll <= 0 then
			pickId = m.id
			break
		end
	end

	local def = MonsterDatabase.MONSTERS[pickId]
	if not def then
		return
	end
	local lv = math.random(def.lvRange[1], def.lvRange[2])
	local isElite = math.random() < 0.12
	local stats = MonsterDatabase.getMonsterStats(pickId, lv)
	if not stats then
		return
	end

	local center = WorldBuilder.ZONE_CENTERS[zoneId]
	local pos = center + Vector3.new(math.random(-54, 54), 0, math.random(-36, 42))
	local model = ModelFactory.createEnemy(def, lv, pos, false, isElite, enemiesFolder)
	local hp = math.round(stats.hp * (if isElite then 2.2 else 1.0))

	enemies[model] = {
		model = model,
		def = def,
		zone = zoneId,
		isBoss = false,
		isElite = isElite,
		level = lv,
		hp = hp,
		maxHp = hp,
		atk = math.round(stats.atk * (if isElite then 1.35 else 1.0)),
		exp = math.round(stats.exp * (if isElite then 2.4 else 1.0)),
		goldMin = stats.goldMin,
		goldMax = stats.goldMax,
		spawnPos = pos,
		stagger = 0,
		staggerMax = 0,
		staggeredUntil = 0,
		attackCd = math.random() * 1.5,
		bobPhase = math.random() * 6.28,
		windupUntil = 0,
		status = {},
		hitters = {},
	}
end

local function spawnBossInZone(zoneId: string)
	local zone = GameConfig.ZONES[zoneId]
	if not zone or not zone.boss or not enemiesFolder then
		return
	end
	local def = MonsterDatabase.BOSSES[zone.boss]
	if not def then
		return
	end
	local stats = MonsterDatabase.getBossStats(zone.boss)
	if not stats then
		return
	end

	local pos = WorldBuilder.BOSS_ARENAS[zoneId]
	local model = ModelFactory.createEnemy(def, stats.level, pos, true, false, enemiesFolder)
	enemies[model] = {
		model = model,
		def = def,
		zone = zoneId,
		isBoss = true,
		isElite = false,
		level = stats.level,
		hp = stats.hp,
		maxHp = stats.hp,
		atk = stats.atk,
		exp = stats.exp,
		goldMin = stats.goldMin,
		goldMax = stats.goldMax,
		spawnPos = pos,
		stagger = 0,
		staggerMax = stats.staggerMax or 150,
		staggeredUntil = 0,
		attackCd = 2.0,
		bobPhase = 0,
		windupUntil = 0,
		status = {},
		hitters = {},
	}
end

function CombatAndAIService.aiLoop()
	local dt = 0.2
	while true do
		local now = os.clock()

		-- Ensure zone populations & boss spawns
		for _, zoneId in ipairs(GameConfig.ZONE_ORDER) do
			local count = 0
			local hasBoss = false
			for _, e in pairs(enemies) do
				if e.zone == zoneId then
					if e.isBoss then
						hasBoss = true
					else
						count += 1
					end
				end
			end
			if count < 8 then
				spawnEnemyInZone(zoneId)
			end
			if not hasBoss and now >= (bossRespawnAt[zoneId] or 0) then
				spawnBossInZone(zoneId)
			end
		end

		-- Player MP regen + live attribute sync
		for plr, st in pairs(playerState) do
			local d = PlayerDataManager.getDerived(plr)
			if d then
				if st.mp < d.maxMp then
					st.mp = math.min(d.maxMp, st.mp + d.mpRegen * dt)
				end
				syncMP(plr)
			end
		end

		-- Enemy & Boss AI step
		for model, entry in pairs(enemies) do
			local root = model.PrimaryPart
			if not root or entry.hp <= 0 then
				enemies[model] = nil
				continue
			end
			if (entry.status.stun or 0) > now or (entry.isBoss and now < entry.staggeredUntil) then
				continue
			end

			local nearestPlr: Player? = nil
			local nearestDist = if entry.isBoss then 58 else 38
			local nearestPos: Vector3? = nil

			for _, plr in ipairs(Players:GetPlayers()) do
				local char = plr.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if hrp and hum and hum.Health > 0 then
					local d = (hrp.Position - root.Position).Magnitude
					if d < nearestDist then
						nearestDist = d
						nearestPlr = plr
						nearestPos = hrp.Position
					end
				end
			end

			if nearestPlr and nearestPos then
				local dir = nearestPos - root.Position
				local flat = Vector3.new(dir.X, 0, dir.Z)
				local slowMult = if (entry.status.slow or 0) > now then 0.5 else 1.0
				local moveSpd = (entry.def.speed or 10) * slowMult

				if flat.Magnitude > (if entry.isBoss then 12 else 6) then
					local step = flat.Unit * moveSpd * dt
					local baseY = if entry.isBoss then (entry.model.PrimaryPart.Size.Y * 0.5) else (entry.model.PrimaryPart.Size.Y * 0.5)
					local bob = if now < entry.windupUntil
						then -0.45
						else math.abs(math.sin(now * 7 + entry.bobPhase)) * (if entry.isBoss then 1.05 else 0.65)
					local tilt = if now < entry.windupUntil then math.rad(14) else math.sin(now * 7 + entry.bobPhase) * math.rad(5)
					local nextPos = Vector3.new(root.Position.X + step.X, baseY + bob, root.Position.Z + step.Z)
					local lookTarget = Vector3.new(nearestPos.X, baseY + bob, nearestPos.Z)
					model:PivotTo(CFrame.lookAt(nextPos, lookTarget) * CFrame.Angles(tilt, 0, 0))
				end

				entry.attackCd -= dt
				if entry.attackCd <= 0 then
					local groundOrigin = Vector3.new(root.Position.X, 0.2, root.Position.Z)
					local targetGround = Vector3.new(nearestPos.X, 0.2, nearestPos.Z)

					if entry.isBoss and entry.def.patterns then
						local pat = entry.def.patterns[math.random(1, #entry.def.patterns)]
						local windup = pat.windup or 0.9
						local hitRadius = pat.radius or 14
						local hitOrigin = if pat.id == "circleRain" or pat.id == "jumpSlam" then targetGround else groundOrigin
						entry.windupUntil = now + windup
						spawnTelegraph(pat.shape or "circle", hitOrigin, flat, windup, pat.length or hitRadius, pat.width, pat.color or entry.def.color)
						entry.attackCd = windup + 1.9

						task.delay(windup, function()
							if entry.hp <= 0 or os.clock() < entry.staggeredUntil then
								return
							end
							for _, plr in ipairs(Players:GetPlayers()) do
								local ch = plr.Character
								local hpPart = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
								if hpPart then
									local dist = (Vector3.new(hpPart.Position.X, 0.2, hpPart.Position.Z) - hitOrigin).Magnitude
									if dist <= hitRadius then
										damagePlayer(plr, entry.atk * (pat.dmgMult or 1.3))
									end
								end
							end
						end)
					else
						local tg = entry.def.telegraph or { shape = "circle", windup = 0.6, radius = 6 }
						if nearestDist <= (tg.radius or 7) + 4 then
							local windup = tg.windup or 0.6
							entry.windupUntil = now + windup
							spawnTelegraph(tg.shape or "circle", targetGround, flat, windup, tg.radius or 6, tg.width, Color3.fromRGB(235, 72, 58))
							entry.attackCd = windup + 1.4
							task.delay(windup, function()
								if entry.hp <= 0 or not model.Parent then
									return
								end
								local ch = nearestPlr.Character
								local hpPart = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
								if hpPart and (Vector3.new(hpPart.Position.X, 0.2, hpPart.Position.Z) - targetGround).Magnitude <= (tg.radius or 6) + 1.5 then
									damagePlayer(nearestPlr, entry.atk)
								end
							end)
						end
					end
				end
			end
		end

		task.wait(dt)
	end
end

return CombatAndAIService
]==]

local SERVER_SCRIPT_SOURCES = {}
SERVER_SCRIPT_SOURCES.MainServer = [==[
--!strict
-- MainServer.server.luau
-- Server bootstrap: creates Remotes, builds the 3D World, wires NPCs/Portals, and initializes services.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Server = script.Parent
local WorldBuilder = require(Server:WaitForChild("WorldBuilder"))
local PlayerDataManager = require(Server:WaitForChild("PlayerDataManager"))
local ProgressionService = require(Server:WaitForChild("ProgressionService"))
local CombatAndAIService = require(Server:WaitForChild("CombatAndAIService"))

-- Ensure ReplicatedStorage.Remotes exists with all required events/functions
local remotes = ReplicatedStorage:FindFirstChild("Remotes")
if not remotes then
	remotes = Instance.new("Folder")
	remotes.Name = "Remotes"
	remotes.Parent = ReplicatedStorage
end

local function ensureRemote(className: "RemoteEvent" | "RemoteFunction", name: string)
	local existing = remotes:FindFirstChild(name)
	if existing and existing.ClassName == className then
		return existing
	end
	if existing then
		existing:Destroy()
	end
	local r = Instance.new(className)
	r.Name = name
	r.Parent = remotes
	return r
end

-- Client -> Server Events
local evAttack = ensureRemote("RemoteEvent", "BasicAttack") :: RemoteEvent
local evSkill = ensureRemote("RemoteEvent", "CastSkill") :: RemoteEvent
local evDash = ensureRemote("RemoteEvent", "Dash") :: RemoteEvent
local evPotion = ensureRemote("RemoteEvent", "UsePotion") :: RemoteEvent
local evWarp = ensureRemote("RemoteEvent", "RequestWarp") :: RemoteEvent
local evOpenUI = ensureRemote("RemoteEvent", "OpenUI") :: RemoteEvent

-- Server -> Client Events
ensureRemote("RemoteEvent", "ProfileSync")
ensureRemote("RemoteEvent", "CombatVFX")
ensureRemote("RemoteEvent", "BossHUD")
ensureRemote("RemoteEvent", "SkillCooldown")
ensureRemote("RemoteEvent", "Notify")
ensureRemote("RemoteEvent", "ServerAnnouncement")
ensureRemote("RemoteEvent", "ZoneChanged")

-- RemoteFunctions for progression actions
local rfAction = ensureRemote("RemoteFunction", "ProgressionAction") :: RemoteFunction

-- Build procedural 3D World (wrapped in xpcall so a map prop can never deadlock server init)
local worldOk, worldErr = xpcall(WorldBuilder.buildAll, function(err)
	return debug.traceback(tostring(err), 2)
end)
if not worldOk then
	warn("[Sunhaven Server] WorldBuilder.buildAll() error:\n" .. tostring(worldErr))
end

-- Initialize Services
ProgressionService.init(remotes)
CombatAndAIService.init(remotes, ProgressionService)

-- Wire NPC ProximityPrompts
for npcId, model in pairs(WorldBuilder.NPCs) do
	local hrp = model.PrimaryPart
	local prompt = hrp and hrp:FindFirstChildOfClass("ProximityPrompt")
	if prompt then
		prompt.Triggered:Connect(function(player)
			evOpenUI:FireClient(player, npcId)
		end)
	end
end

-- Wire Portal ProximityPrompts
for _, info in ipairs(WorldBuilder.Portals) do
	local prompt = info.part:FindFirstChildOfClass("ProximityPrompt")
	if prompt then
		prompt.Triggered:Connect(function(player)
			ProgressionService.warpPlayer(player, info.targetZone)
		end)
	end
end

-- Wire Combat RemoteEvents
evAttack.OnServerEvent:Connect(function(player, aimDir)
	CombatAndAIService.performBasicAttack(player, aimDir)
end)

evSkill.OnServerEvent:Connect(function(player, skillId, aimDir)
	if type(skillId) == "string" then
		CombatAndAIService.performSkill(player, skillId, aimDir)
	end
end)

evDash.OnServerEvent:Connect(function(player)
	CombatAndAIService.performDash(player)
end)

evPotion.OnServerEvent:Connect(function(player)
	CombatAndAIService.usePotion(player)
end)

evWarp.OnServerEvent:Connect(function(player, zoneId)
	if type(zoneId) == "string" then
		ProgressionService.warpPlayer(player, zoneId)
	end
end)

-- Wire Progression RemoteFunction
rfAction.OnServerInvoke = function(player: Player, action: string, arg: any)
	if action == "allocateStat" and type(arg) == "string" then
		return ProgressionService.allocateStat(player, arg)
	elseif action == "upgradeSkill" and type(arg) == "string" then
		return ProgressionService.upgradeSkill(player, arg)
	elseif action == "selectClass" and type(arg) == "string" then
		return ProgressionService.selectClass(player, arg)
	elseif action == "selectAwakening" and type(arg) == "string" then
		return ProgressionService.selectAwakening(player, arg)
	elseif action == "equipItem" and type(arg) == "string" then
		return ProgressionService.equipItem(player, arg)
	elseif action == "sellCommon" then
		return ProgressionService.sellCommon(player)
	elseif action == "forge" then
		return ProgressionService.forgeWeapon(player)
	elseif action == "rerollTrait" then
		return ProgressionService.rerollTrait(player)
	elseif action == "equipPet" then
		return ProgressionService.equipPet(player, if type(arg) == "string" then arg else nil)
	elseif action == "turnInQuest" then
		return ProgressionService.turnInQuest(player)
	elseif action == "getProfile" then
		return PlayerDataManager.getProfile(player), PlayerDataManager.getDerived(player)
	end
	return false
end

-- Player Lifecycle
local function onPlayerAdded(player: Player)
	PlayerDataManager.loadProfile(player)
	CombatAndAIService.ensurePlayerState(player)

	player.CharacterAdded:Connect(function(char)
		task.wait(0.25)
		local prof = PlayerDataManager.getProfile(player)
		local targetZone = (prof and prof.zone) or "town"
		if targetZone ~= "town" and WorldBuilder.ZONE_CENTERS[targetZone] then
			local hrp = char:FindFirstChild("HumanoidRootPart") :: BasePart?
			if hrp then
				hrp.CFrame = CFrame.new(WorldBuilder.ZONE_CENTERS[targetZone] + Vector3.new(0, 4, 48))
			end
		end
		local zEv = remotes:FindFirstChild("ZoneChanged") :: RemoteEvent?
		if zEv then
			local zName = if targetZone == "meadow"
				then "Verdant Meadow"
				elseif targetZone == "ruins" then "Moonlit Ruins"
				elseif targetZone == "spire" then "Ember Spire"
				else "Sunhaven Plaza"
			zEv:FireClient(player, targetZone, zName)
		end
		ProgressionService.syncPlayer(player)
	end)

	if player.Character then
		task.spawn(function()
			task.wait(0.25)
			ProgressionService.syncPlayer(player)
		end)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, plr in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, plr)
end

Players.PlayerRemoving:Connect(function(player)
	CombatAndAIService.removePlayer(player)
	PlayerDataManager.removeProfile(player)
end)

-- Autosave every 60s
task.spawn(function()
	while true do
		task.wait(60)
		for _, plr in ipairs(Players:GetPlayers()) do
			PlayerDataManager.saveProfile(plr)
		end
	end
end)

print("[Sunhaven Server] Phase 2 initialized — World, NPCs, Boss AI, Combat & Progression ready!")
]==]

local CLIENT_MOD_SOURCES = {}
CLIENT_MOD_SOURCES.VFXController = [==[
--!strict
-- VFXController.luau
-- PoE-2 style combat juice:
--   - Weapon blade Trails & subtle glowing class ground aura
--   - Procedural R15/R6 Motor6D combat animations (melee combos, staff cast, bow draw, dash lean + silhouette afterimages)
--   - Multi-layered top-down skill VFX (double crescent slashes, spinning cyclone blades, solar pillar + crack rings,
--     spinning geometric rune circles, frost crystal spikes, chain-lightning Beams, meteor/arrow streaks with Trails)
--   - PoE Rarity Loot Beams (0.7x24 studs + rising sparkles + pulsing ground ring + magnet-fly orb)
--   - Curved parabolic floating damage numbers with UIScale punch, Highlight hit-flash, shake offset, hitstop, and SFX.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local ClassData = require(Shared:WaitForChild("ClassData"))

local VFXController = {}

local localPlayer = Players.LocalPlayer
local shakeIntensity = 0
local shakeEnd = 0
local currentShakeOffset = Vector3.zero
local hitstopActive = false
local comboIndex = 0

local soundFolder: Folder? = nil
local sounds: { [string]: Sound } = {}

local SOUND_DEFS = {
	swing = { id = "rbxasset://sounds/swordslash.wav", vol = 0.35, speed = 1.15 },
	hit = { id = "rbxasset://sounds/swordlunge.wav", vol = 0.42, speed = 1.05 },
	crit = { id = "rbxasset://sounds/electronicpingshort.wav", vol = 0.5, speed = 1.25 },
	dash = { id = "rbxasset://sounds/swordlunge.wav", vol = 0.3, speed = 1.55 },
	skill = { id = "rbxasset://sounds/electronicpingshort.wav", vol = 0.45, speed = 0.9 },
	levelUp = { id = "rbxasset://sounds/victory.wav", vol = 0.55, speed = 1.0 },
	forgeOk = { id = "rbxasset://sounds/victory.wav", vol = 0.45, speed = 1.25 },
	forgeFail = { id = "rbxasset://sounds/uuhhh.wav", vol = 0.45, speed = 0.85 },
	bossRoar = { id = "rbxasset://sounds/bass.wav", vol = 0.6, speed = 0.65 },
	click = { id = "rbxasset://sounds/button.wav", vol = 0.3, speed = 1.0 },
	loot = { id = "rbxasset://sounds/electronicpingshort.wav", vol = 0.42, speed = 1.4 },
}

local function makeVFXPart(
	name: string,
	color: Color3,
	size: Vector3,
	cframe: CFrame,
	shape: Enum.PartType?,
	transparency: number?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Locked = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.Transparency = transparency or 0.2
	p.CFrame = cframe
	p.Parent = workspace
	return p
end

local function resolveClassColor(classId: string?, subclassId: string?): Color3
	if subclassId and ClassData.AWAKENINGS[subclassId] then
		return ClassData.AWAKENINGS[subclassId].color
	end
	if classId and ClassData.CLASSES[classId] then
		return ClassData.CLASSES[classId].color
	end
	return GameConfig.PALETTE.BrightGold
end

local function spawnLightFlash(position: Vector3, color: Color3, brightness: number, range: number, duration: number)
	local anchor = makeVFXPart("LightFlash", color, Vector3.new(0.2, 0.2, 0.2), CFrame.new(position), Enum.PartType.Ball, 1)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Brightness = brightness
	light.Range = range
	light.Parent = anchor
	TweenService:Create(light, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Brightness = 0,
	}):Play()
	Debris:AddItem(anchor, duration + 0.05)
end

local function spawnBurstParticles(position: Vector3, color: Color3, count: number, speedMax: number?)
	local anchor = makeVFXPart("SparkBurst", color, Vector3.new(0.2, 0.2, 0.2), CFrame.new(position), Enum.PartType.Ball, 1)
	local em = Instance.new("ParticleEmitter")
	em.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	em.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.35, color),
		ColorSequenceKeypoint.new(1, color),
	})
	em.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.55),
		NumberSequenceKeypoint.new(1, 0),
	})
	em.Lifetime = NumberRange.new(0.22, 0.52)
	local spd = speedMax or 19
	em.Speed = NumberRange.new(spd * 0.45, spd)
	em.SpreadAngle = Vector2.new(180, 180)
	em.Drag = 2.5
	em.LightEmission = 1
	em.Rate = 0
	em.Parent = anchor
	em:Emit(count)
	Debris:AddItem(anchor, 0.7)
end

-- Find the primary blade/weapon BasePart on a character model
local function findWeaponPart(char: Model): BasePart?
	local function pickLongestPart(container: Instance): BasePart?
		local bestPart: BasePart? = nil
		local bestLen = 0
		for _, desc in ipairs(container:GetDescendants()) do
			if desc:IsA("BasePart") then
				local s = desc.Size
				local len = math.max(s.X, s.Y, s.Z)
				if len > bestLen then
					bestLen = len
					bestPart = desc
				end
			end
		end
		if container:IsA("BasePart") then
			local s = container.Size
			local len = math.max(s.X, s.Y, s.Z)
			if len >= bestLen then
				return container
			end
		end
		return bestPart
	end

	-- Priority 1: Tool equipped on character
	local tool = char:FindFirstChildOfClass("Tool")
	if tool then
		local p = pickLongestPart(tool)
		if p then
			return p
		end
	end

	-- Priority 2: Child model or part named Weapon / Sword / Blade / Staff / Bow
	for _, child in ipairs(char:GetChildren()) do
		local low = string.lower(child.Name)
		if
			string.find(low, "weapon")
			or string.find(low, "sword")
			or string.find(low, "blade")
			or string.find(low, "staff")
			or string.find(low, "bow")
		then
			local p = pickLongestPart(child)
			if p then
				return p
			end
		end
	end

	-- Priority 3: Deep search for weapon-like model/part attached to hand
	for _, desc in ipairs(char:GetDescendants()) do
		if desc:IsA("Model") or desc:IsA("BasePart") then
			local low = string.lower(desc.Name)
			if
				string.find(low, "weapon")
				or string.find(low, "blade")
				or string.find(low, "sword")
				or string.find(low, "staff")
				or string.find(low, "bow")
			then
				local p = if desc:IsA("BasePart") then desc else pickLongestPart(desc)
				if p then
					return p
				end
			end
		end
	end

	return nil
end

-- Attach or update a luminous Roblox Trail between hilt & tip of the character's equipped 3D weapon
function VFXController.attachWeaponTrail(char: Model?, tintColor: Color3?)
	if not char or not char.Parent then
		return
	end
	local weaponPart = findWeaponPart(char)
	if not weaponPart then
		return
	end
	local color = tintColor or GameConfig.PALETTE.BrightGold

	local s = weaponPart.Size
	local hiltOffset: Vector3
	local tipOffset: Vector3
	if s.Y >= s.X and s.Y >= s.Z then
		hiltOffset = Vector3.new(0, -s.Y * 0.42, 0)
		tipOffset = Vector3.new(0, s.Y * 0.48, 0)
	elseif s.Z >= s.X and s.Z >= s.Y then
		hiltOffset = Vector3.new(0, 0, -s.Z * 0.42)
		tipOffset = Vector3.new(0, 0, s.Z * 0.48)
	else
		hiltOffset = Vector3.new(-s.X * 0.42, 0, 0)
		tipOffset = Vector3.new(s.X * 0.48, 0, 0)
	end

	local aHilt = weaponPart:FindFirstChild("WeaponTrailHilt") :: Attachment?
	if not aHilt then
		aHilt = Instance.new("Attachment")
		aHilt.Name = "WeaponTrailHilt"
		aHilt.Parent = weaponPart
	end
	aHilt.Position = hiltOffset

	local aTip = weaponPart:FindFirstChild("WeaponTrailTip") :: Attachment?
	if not aTip then
		aTip = Instance.new("Attachment")
		aTip.Name = "WeaponTrailTip"
		aTip.Parent = weaponPart
	end
	aTip.Position = tipOffset

	local trail = weaponPart:FindFirstChild("WeaponBladeTrail") :: Trail?
	if not trail then
		trail = Instance.new("Trail")
		trail.Name = "WeaponBladeTrail"
		trail.FaceCamera = true
		trail.Enabled = true
		trail.Parent = weaponPart
	end
	trail.Attachment0 = aHilt
	trail.Attachment1 = aTip
	trail.LightEmission = 1
	trail.Lifetime = 0.18
	trail.MinLength = 0.08
	trail.Transparency = NumberSequence.new(0.15, 1)
	trail.WidthScale = NumberSequence.new(1.0, 0.25)
	trail.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.25, color),
		ColorSequenceKeypoint.new(1, color),
	})
end

-- Attach or update a subtle glowing ground foot-ring / class aura under the player
function VFXController.ensureClassAura(char: Model?, classId: string?, subclassId: string?)
	if not char or not char.Parent then
		return
	end
	local hrp = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hrp then
		return
	end
	local color = resolveClassColor(classId, subclassId)

	local existing = char:FindFirstChild("ClassAuraRing") :: Part?
	if not existing then
		local ring = Instance.new("Part")
		ring.Name = "ClassAuraRing"
		ring.Shape = Enum.PartType.Cylinder
		ring.Material = Enum.Material.Neon
		ring.Color = color
		ring.Transparency = 0.72
		ring.Size = Vector3.new(0.08, 4.6, 4.6)
		ring.Anchored = false
		ring.Massless = true
		ring.Locked = true
		ring.CanCollide = false
		ring.CanQuery = false
		ring.CanTouch = false
		ring.CastShadow = false
		ring.CFrame = hrp.CFrame * CFrame.new(0, -2.72, 0) * CFrame.Angles(0, 0, math.rad(90))
		ring.Parent = char

		local weld = Instance.new("WeldConstraint")
		weld.Part0 = hrp
		weld.Part1 = ring
		weld.Parent = ring

		local light = Instance.new("PointLight")
		light.Name = "AuraLight"
		light.Color = color
		light.Brightness = 0.65
		light.Range = 9
		light.Parent = ring

		existing = ring

		-- Subtle pulsing halo loop tied to the aura part lifetime
		task.spawn(function()
			local t = 0
			while existing and existing.Parent do
				t += 0.05
				local pulse = 4.4 + math.sin(t * 2.2) * 0.35
				existing.Size = Vector3.new(0.08, pulse, pulse)
				existing.Transparency = 0.70 + math.sin(t * 2.2) * 0.08
				task.wait(0.05)
			end
		end)
	end

	existing.Color = color
	local light = existing:FindFirstChild("AuraLight") :: PointLight?
	if light then
		light.Color = color
	end
end

function VFXController.init()
	local old = SoundService:FindFirstChild("SunhavenSFX")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "SunhavenSFX"
	folder.Parent = SoundService
	soundFolder = folder

	for name, cfg in pairs(SOUND_DEFS) do
		local s = Instance.new("Sound")
		s.Name = name
		s.SoundId = cfg.id
		s.Volume = cfg.vol
		s.PlaybackSpeed = cfg.speed
		s.Parent = folder
		sounds[name] = s
	end

	-- Smooth shake offset loop (consumed by CombatController's scriptable isometric camera)
	task.spawn(function()
		while true do
			local now = os.clock()
			if now < shakeEnd and shakeIntensity > 0 then
				local rx = (math.random() - 0.5) * 2 * shakeIntensity
				local ry = (math.random() - 0.5) * 2 * shakeIntensity
				currentShakeOffset = Vector3.new(rx, ry, 0)
			else
				currentShakeOffset = currentShakeOffset:Lerp(Vector3.zero, 0.4)
				if currentShakeOffset.Magnitude < 0.01 then
					currentShakeOffset = Vector3.zero
				end
			end
			local char = localPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum and hum.CameraOffset.Magnitude > 0.001 then
				hum.CameraOffset = Vector3.zero
			end
			task.wait(0.016)
		end
	end)
end

function VFXController.getShakeOffset(): Vector3
	return currentShakeOffset
end

function VFXController.playSound(name: string)
	local s = sounds[name]
	if not s then
		return
	end
	local clone = s:Clone()
	clone.Parent = soundFolder or SoundService
	clone:Play()
	Debris:AddItem(clone, 2.5)
end

function VFXController.shake(intensity: number, duration: number)
	shakeIntensity = math.max(shakeIntensity, intensity)
	shakeEnd = math.max(shakeEnd, os.clock() + duration)
end

function VFXController.hitstop()
	local camera = workspace.CurrentCamera
	if hitstopActive or not camera then
		return
	end
	hitstopActive = true
	local baseFov = camera.FieldOfView
	camera.FieldOfView = baseFov - 2.6
	task.delay(GameConfig.COMBAT.HitstopHeavy, function()
		local camNow = workspace.CurrentCamera
		if camNow then
			TweenService:Create(camNow, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				FieldOfView = baseFov,
			}):Play()
		end
		hitstopActive = false
	end)
end

-- Procedural R15/R6 Motor6D Combat Animations
local function getJoint(char: Model, r15Name: string, r6Name: string): Motor6D?
	for _, desc in ipairs(char:GetDescendants()) do
		if desc:IsA("Motor6D") and (desc.Name == r15Name or desc.Name == r6Name) then
			return desc
		end
	end
	return nil
end

local function cacheBaseC0(joint: Motor6D): CFrame
	local cached = joint:GetAttribute("OrigC0")
	if typeof(cached) == "CFrame" then
		return cached
	end
	joint:SetAttribute("OrigC0", joint.C0)
	return joint.C0
end

local function tweenJoint(joint: Motor6D?, targetOffset: CFrame, inTime: number, outTime: number)
	if not joint then
		return
	end
	local base = cacheBaseC0(joint)
	local twIn = TweenService:Create(joint, TweenInfo.new(inTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		C0 = base * targetOffset,
	})
	twIn:Play()
	task.delay(inTime, function()
		if joint.Parent then
			TweenService:Create(joint, TweenInfo.new(outTime, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
				C0 = base,
			}):Play()
		end
	end)
end

-- Semi-transparent Neon silhouette afterimage clones of player's body parts fading out over 0.25s
local function spawnDashAfterimages(char: Model)
	local hrp = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hrp then
		return
	end

	local bodyParts: { BasePart } = {}
	for _, child in ipairs(char:GetChildren()) do
		if
			child:IsA("BasePart")
			and child.Name ~= "HumanoidRootPart"
			and child.Name ~= "ClassAuraRing"
			and child.Transparency < 0.9
		then
			table.insert(bodyParts, child)
		end
	end

	for i = 1, 3 do
		local color = if i == 1 then Color3.fromRGB(127, 227, 240) else GameConfig.PALETTE.BrightGold
		local fadeTime = 0.25 + (i - 1) * 0.04
		local baseTransparency = 0.42 + (i - 1) * 0.12
		local offset = CFrame.new(0, 0, i * 2.4)

		if #bodyParts > 0 then
			for _, bp in ipairs(bodyParts) do
				local ghost = makeVFXPart(
					"DashGhost",
					color,
					bp.Size,
					bp.CFrame * offset,
					Enum.PartType.Block,
					baseTransparency
				)
				TweenService:Create(ghost, TweenInfo.new(fadeTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Transparency = 1,
					Size = bp.Size * 0.9,
				}):Play()
				Debris:AddItem(ghost, fadeTime + 0.05)
			end
		else
			local ghost = makeVFXPart(
				"DashGhost",
				color,
				Vector3.new(2.0, 4.4, 1.2),
				hrp.CFrame * offset,
				Enum.PartType.Block,
				baseTransparency
			)
			TweenService:Create(ghost, TweenInfo.new(fadeTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Transparency = 1,
				Size = Vector3.new(1.5, 4.0, 0.8),
			}):Play()
			Debris:AddItem(ghost, fadeTime + 0.05)
		end
	end
end

function VFXController.playCharacterAnim(char: Model?, animKind: string)
	if not char then
		return
	end
	local rShoulder = getJoint(char, "RightShoulder", "Right Shoulder")
	local lShoulder = getJoint(char, "LeftShoulder", "Left Shoulder")
	local waist = getJoint(char, "Waist", "RootJoint")

	if animKind == "melee" then
		comboIndex = (comboIndex % 2) + 1
		if comboIndex == 1 then
			tweenJoint(rShoulder, CFrame.Angles(math.rad(65), math.rad(-55), math.rad(25)), 0.09, 0.18)
			tweenJoint(waist, CFrame.Angles(0, math.rad(-28), 0), 0.09, 0.18)
		else
			tweenJoint(rShoulder, CFrame.Angles(math.rad(135), 0, math.rad(12)), 0.11, 0.2)
			tweenJoint(waist, CFrame.Angles(math.rad(18), 0, 0), 0.11, 0.2)
		end
	elseif animKind == "cast" or animKind == "skill" then
		tweenJoint(rShoulder, CFrame.Angles(math.rad(115), 0, math.rad(-15)), 0.12, 0.26)
		tweenJoint(lShoulder, CFrame.Angles(math.rad(95), 0, math.rad(15)), 0.12, 0.26)
		tweenJoint(waist, CFrame.Angles(math.rad(-10), 0, 0), 0.12, 0.26)
	elseif animKind == "bow" then
		tweenJoint(lShoulder, CFrame.Angles(math.rad(88), math.rad(15), 0), 0.08, 0.18)
		tweenJoint(rShoulder, CFrame.Angles(math.rad(82), math.rad(-35), math.rad(-15)), 0.08, 0.18)
	elseif animKind == "dash" then
		tweenJoint(waist, CFrame.Angles(math.rad(28), 0, 0), 0.08, 0.22)
		spawnDashAfterimages(char)
	end
end

-- Curved parabolic floating damage / heal / gold popup with UIScale punch (1.4x -> 1.0x)
function VFXController.spawnPopup(position: Vector3, text: string, color: Color3, scaleMult: number?)
	local mult = scaleMult or 1.0
	local isCritStyle = mult >= 1.35 or string.find(text, "💥", 1, true) ~= nil
	local spread = Vector3.new((math.random() - 0.5) * 1.8, 0.4, (math.random() - 0.5) * 1.8)
	local startPos = position + spread
	local anchor = makeVFXPart("DmgPopup", color, Vector3.new(0.2, 0.2, 0.2), CFrame.new(startPos), Enum.PartType.Ball, 1)

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.new(0, math.round(150 * mult), 0, math.round(48 * mult))
	gui.AlwaysOnTop = true
	gui.MaxDistance = 130
	gui.Parent = anchor

	local uiScale = Instance.new("UIScale")
	uiScale.Scale = 1.4
	uiScale.Parent = gui

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.TextColor3 = color
	lbl.Font = Enum.Font.GothamBlack
	lbl.TextScaled = true
	lbl.Parent = gui

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(10, 12, 18)
	stroke.Thickness = if isCritStyle then 2.6 else 2.0
	stroke.Transparency = 0.05
	stroke.Parent = lbl

	-- Scale punch 1.4x -> 1.0x
	TweenService:Create(uiScale, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Scale = 1.0,
	}):Play()

	-- Parabolic arc via Heartbeat
	local duration = if isCritStyle then 0.92 else 0.78
	local angle = math.random() * math.pi * 2
	local horizSpeed = (if isCritStyle then 4.5 else 3.2) + math.random() * 2.5
	local vx = math.cos(angle) * horizSpeed
	local vz = math.sin(angle) * horizSpeed
	local vy = (if isCritStyle then 14.5 else 11.5) + math.random() * 2.0
	local gravity = 22.0
	local elapsed = 0

	local conn: RBXScriptConnection? = nil
	conn = RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		if not anchor.Parent or elapsed >= duration then
			if conn then
				conn:Disconnect()
				conn = nil
			end
			return
		end
		local x = startPos.X + vx * elapsed
		local z = startPos.Z + vz * elapsed
		local y = startPos.Y + vy * elapsed - 0.5 * gravity * elapsed * elapsed
		anchor.Position = Vector3.new(x, y, z)
	end)

	-- Fade out during second half of arc
	task.delay(duration * 0.45, function()
		if lbl.Parent then
			TweenService:Create(lbl, TweenInfo.new(duration * 0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				TextTransparency = 1,
			}):Play()
		end
		if stroke.Parent then
			TweenService:Create(stroke, TweenInfo.new(duration * 0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Transparency = 1,
			}):Play()
		end
	end)

	Debris:AddItem(anchor, duration + 0.08)
end

-- Brief white/gold Highlight hit-flash (0.09s) + spark burst on struck enemy model
function VFXController.hitFlash(model: Model?, isHeavy: boolean?)
	if not model or not model.Parent then
		return
	end
	local existing = model:FindFirstChild("HitFlash")
	if existing then
		existing:Destroy()
	end
	local hl = Instance.new("Highlight")
	hl.Name = "HitFlash"
	hl.FillColor = if isHeavy then GameConfig.PALETTE.BrightGold else Color3.new(1, 1, 1)
	hl.FillTransparency = if isHeavy then 0.2 else 0.35
	hl.OutlineColor = if isHeavy then GameConfig.PALETTE.SunGold else Color3.new(1, 1, 1)
	hl.OutlineTransparency = 0.05
	hl.Parent = model
	Debris:AddItem(hl, 0.09)

	local pp = model.PrimaryPart
	if pp then
		spawnBurstParticles(pp.Position + Vector3.new(0, 1.0, 0), if isHeavy then GameConfig.PALETTE.BrightGold else Color3.new(1, 1, 1), if isHeavy then 10 else 5, 16)
	end
end

-- Ground Y helper
local function getGroundY(origin: Vector3): number
	local gy = origin.Y - 2.0
	if gy < 0.15 then
		gy = 0.25
	end
	return gy
end

-- Expanding shockwave / spinning geometric rune circle on ground
local function spawnRing(origin: Vector3, radius: number, color: Color3, duration: number, withRuneSpin: boolean?)
	local groundY = getGroundY(origin)
	local ring = makeVFXPart(
		"SkillRing",
		color,
		Vector3.new(0.35, 2, 2),
		CFrame.new(origin.X, groundY, origin.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Enum.PartType.Cylinder,
		0.18
	)
	TweenService:Create(ring, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.10, radius * 2, radius * 2),
		Transparency = 1,
	}):Play()
	Debris:AddItem(ring, duration + 0.05)

	if withRuneSpin then
		-- Concentric inner ring + two counter-rotating rune square frames
		local innerRing = makeVFXPart(
			"RuneInnerRing",
			color:Lerp(Color3.new(1, 1, 1), 0.45),
			Vector3.new(0.18, radius * 0.65, radius * 0.65),
			CFrame.new(origin.X, groundY + 0.04, origin.Z) * CFrame.Angles(0, 0, math.rad(90)),
			Enum.PartType.Cylinder,
			0.35
		)
		TweenService:Create(innerRing, TweenInfo.new(duration * 1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(0.08, radius * 1.35, radius * 1.35),
			Transparency = 1,
		}):Play()
		Debris:AddItem(innerRing, duration * 1.15 + 0.05)

		for i = 1, 2 do
			local rune = makeVFXPart(
				"RuneSquare",
				if i == 1 then color:Lerp(Color3.new(1, 1, 1), 0.35) else color,
				Vector3.new(radius * (if i == 1 then 1.08 else 0.78), 0.14, radius * (if i == 1 then 1.08 else 0.78)),
				CFrame.new(origin.X, groundY + 0.06 + i * 0.02, origin.Z) * CFrame.Angles(0, math.rad(if i == 1 then 0 else 45), 0),
				Enum.PartType.Block,
				0.38
			)
			local rotDir = if i == 1 then 1 else -1
			TweenService:Create(rune, TweenInfo.new(duration * 1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CFrame = rune.CFrame * CFrame.Angles(0, math.rad(150 * rotDir), 0),
				Transparency = 1,
			}):Play()
			Debris:AddItem(rune, duration * 1.25 + 0.05)
		end
	end
end

-- Golden solar pillar + expanding radial ground crack ring (for slams/ultimates)
local function spawnSolarPillarAndCracks(origin: Vector3, radius: number, color: Color3, duration: number)
	local groundY = getGroundY(origin)
	local pillar = makeVFXPart(
		"SolarPillar",
		color,
		Vector3.new(44, radius * 0.55, radius * 0.55),
		CFrame.new(origin.X, groundY + 22, origin.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Enum.PartType.Cylinder,
		0.15
	)
	local core = makeVFXPart(
		"SolarPillarCore",
		Color3.new(1, 1, 1),
		Vector3.new(46, radius * 0.24, radius * 0.24),
		CFrame.new(origin.X, groundY + 23, origin.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Enum.PartType.Cylinder,
		0.08
	)
	TweenService:Create(pillar, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(44, radius * 1.35, radius * 1.35),
		Transparency = 1,
	}):Play()
	TweenService:Create(core, TweenInfo.new(duration * 0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(46, 0.2, 0.2),
		Transparency = 1,
	}):Play()
	Debris:AddItem(pillar, duration + 0.05)
	Debris:AddItem(core, duration + 0.05)

	-- Radial glowing ground crack spokes
	local crackCount = 8
	for i = 1, crackCount do
		local ang = (i / crackCount) * math.pi * 2 + (math.random() - 0.5) * 0.25
		local dir = Vector3.new(math.cos(ang), 0, math.sin(ang))
		local startPt = Vector3.new(origin.X, groundY + 0.08, origin.Z) + dir * 1.5
		local crack = makeVFXPart(
			"GroundCrack",
			if i % 2 == 0 then color else Color3.fromRGB(255, 235, 160),
			Vector3.new(0.45, 0.14, 1.0),
			CFrame.lookAt(startPt, startPt + dir),
			Enum.PartType.Block,
			0.12
		)
		local targetLen = radius * (0.85 + math.random() * 0.35)
		local endCenter = Vector3.new(origin.X, groundY + 0.08, origin.Z) + dir * (targetLen * 0.5)
		TweenService:Create(crack, TweenInfo.new(duration * 0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(0.65, 0.14, targetLen),
			CFrame = CFrame.lookAt(endCenter, endCenter + dir),
		}):Play()
		task.delay(duration * 0.55, function()
			if crack.Parent then
				TweenService:Create(crack, TweenInfo.new(duration * 0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					Transparency = 1,
				}):Play()
			end
		end)
		Debris:AddItem(crack, duration * 1.25 + 0.05)
	end
end

-- Spinning Cyclone wind/fire blades around the caster (Whirlwind / Cinder Cleave)
local function spawnCycloneBlades(origin: Vector3, radius: number, color: Color3, duration: number, bladeCount: number)
	local groundY = getGroundY(origin)
	local pivot = Vector3.new(origin.X, groundY + 2.0, origin.Z)

	for i = 1, bladeCount do
		local startAng = (i / bladeCount) * math.pi * 2
		local outer = makeVFXPart(
			"CycloneBladeOuter",
			color,
			Vector3.new(radius * 0.85, 0.28, 3.6),
			CFrame.new(pivot) * CFrame.Angles(0, startAng, 0) * CFrame.new(radius * 0.55, 0, 0),
			Enum.PartType.Block,
			0.18
		)
		local inner = makeVFXPart(
			"CycloneBladeInner",
			Color3.new(1, 1, 1),
			Vector3.new(radius * 0.6, 0.18, 1.8),
			CFrame.new(pivot) * CFrame.Angles(0, startAng, 0) * CFrame.new(radius * 0.5, 0.08, 0),
			Enum.PartType.Block,
			0.12
		)
		local elapsed = 0
		local conn: RBXScriptConnection? = nil
		conn = RunService.Heartbeat:Connect(function(dt: number)
			elapsed += dt
			if not outer.Parent or elapsed >= duration then
				if conn then
					conn:Disconnect()
					conn = nil
				end
				return
			end
			local t = elapsed / duration
			local curAng = startAng + elapsed * 14.0
			local curRad = radius * (0.45 + 0.55 * t)
			outer.CFrame = CFrame.new(pivot + Vector3.new(0, math.sin(elapsed * 12 + i) * 0.4, 0))
				* CFrame.Angles(0, curAng, math.rad(10))
				* CFrame.new(curRad * 0.55, 0, 0)
			inner.CFrame = CFrame.new(pivot + Vector3.new(0, math.sin(elapsed * 12 + i) * 0.4 + 0.08, 0))
				* CFrame.Angles(0, curAng, math.rad(10))
				* CFrame.new(curRad * 0.5, 0, 0)
			outer.Transparency = 0.18 + t * 0.82
			inner.Transparency = 0.12 + t * 0.88
		end)
		Debris:AddItem(outer, duration + 0.06)
		Debris:AddItem(inner, duration + 0.06)
	end
end

-- Frost crystal spikes erupting from the ground (Frost Nova)
local function spawnFrostSpikes(origin: Vector3, radius: number, color: Color3, count: number)
	local groundY = getGroundY(origin)
	for i = 1, count do
		local ang = (i / count) * math.pi * 2 + (math.random() - 0.5) * 0.2
		local dist = radius * (0.48 + math.random() * 0.35)
		local basePt = Vector3.new(origin.X + math.cos(ang) * dist, groundY - 0.8, origin.Z + math.sin(ang) * dist)
		local height = 3.8 + math.random() * 2.8
		local width = 1.0 + math.random() * 0.7
		local tilt = CFrame.Angles(math.sin(ang) * math.rad(18), ang, -math.cos(ang) * math.rad(18))
		local spike = makeVFXPart(
			"FrostSpike",
			if i % 2 == 0 then Color3.fromRGB(160, 238, 255) else color,
			Vector3.new(width, height, width),
			CFrame.new(basePt) * tilt,
			Enum.PartType.Block,
			0.18
		)
		spike.Material = Enum.Material.Neon
		local peakPt = Vector3.new(basePt.X, groundY + height * 0.42, basePt.Z)
		TweenService:Create(spike, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			CFrame = CFrame.new(peakPt) * tilt,
		}):Play()
		task.delay(0.45, function()
			if spike.Parent then
				TweenService:Create(spike, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					Transparency = 1,
					Size = Vector3.new(width * 0.4, height * 0.2, width * 0.4),
					CFrame = CFrame.new(basePt) * tilt,
				}):Play()
			end
		end)
		Debris:AddItem(spike, 0.85)
	end
end

-- Chain-lightning Beams connecting nearby targets or radiating outward
local function spawnChainLightning(origin: Vector3, radius: number, color: Color3, duration: number)
	local pts: { Vector3 } = { origin + Vector3.new(0, 1.5, 0) }
	local enemiesFolder = workspace:FindFirstChild("Enemies")
	if enemiesFolder then
		for _, child in ipairs(enemiesFolder:GetChildren()) do
			if child:IsA("Model") and child.PrimaryPart then
				local p = child.PrimaryPart.Position + Vector3.new(0, 1.5, 0)
				if (p - origin).Magnitude <= radius * 1.4 then
					table.insert(pts, p)
					if #pts >= 5 then
						break
					end
				end
			end
		end
	end

	-- Fallback: radiate outward if no nearby enemies
	if #pts == 1 then
		for i = 1, 4 do
			local ang = (i / 4) * math.pi * 2 + math.random() * 0.5
			table.insert(pts, origin + Vector3.new(math.cos(ang) * radius * 0.9, 1.2 + math.random() * 1.5, math.sin(ang) * radius * 0.9))
		end
	end

	for i = 2, #pts do
		local fromPt = if #pts <= 3 then pts[1] else pts[i - 1]
		local toPt = pts[i]
		local aStart = makeVFXPart("LightningA", color, Vector3.new(0.2, 0.2, 0.2), CFrame.new(fromPt), Enum.PartType.Ball, 1)
		local aEnd = makeVFXPart("LightningB", color, Vector3.new(0.2, 0.2, 0.2), CFrame.new(toPt), Enum.PartType.Ball, 1)
		local att0 = Instance.new("Attachment", aStart)
		local att1 = Instance.new("Attachment", aEnd)

		local beam = Instance.new("Beam")
		beam.Attachment0 = att0
		beam.Attachment1 = att1
		beam.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(0.4, color),
			ColorSequenceKeypoint.new(1, Color3.new(1, 1, 1)),
		})
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.Width0 = 0.75
		beam.Width1 = 0.45
		beam.Segments = 12
		beam.CurveSize0 = (math.random() - 0.5) * 6.0
		beam.CurveSize1 = (math.random() - 0.5) * 6.0
		beam.FaceCamera = true
		beam.Transparency = NumberSequence.new(0.05, 0.15)
		beam.Parent = aStart

		spawnBurstParticles(toPt, color, 8, 16)

		task.delay(duration * 0.4, function()
			if beam.Parent then
				beam.CurveSize0 = (math.random() - 0.5) * 5.0
				beam.CurveSize1 = (math.random() - 0.5) * 5.0
				beam.Width0 = 0.35
				beam.Width1 = 0.2
			end
		end)
		Debris:AddItem(aStart, duration + 0.05)
		Debris:AddItem(aEnd, duration + 0.05)
	end
end

-- Piercing energy Beam lance (Sky Piercer)
local function spawnPiercingBeam(origin: Vector3, dir: Vector3, color: Color3, length: number, duration: number)
	local flat = Vector3.new(dir.X, 0, dir.Z)
	if flat.Magnitude < 0.05 then
		flat = Vector3.new(0, 0, -1)
	else
		flat = flat.Unit
	end
	local p0 = origin + Vector3.new(0, 1.5, 0)
	local p1 = p0 + flat * length
	local aStart = makeVFXPart("PierceA", color, Vector3.new(0.2, 0.2, 0.2), CFrame.new(p0), Enum.PartType.Ball, 1)
	local aEnd = makeVFXPart("PierceB", color, Vector3.new(0.2, 0.2, 0.2), CFrame.new(p1), Enum.PartType.Ball, 1)
	local att0 = Instance.new("Attachment", aStart)
	local att1 = Instance.new("Attachment", aEnd)
	local beam = Instance.new("Beam")
	beam.Attachment0 = att0
	beam.Attachment1 = att1
	beam.LightEmission = 1
	beam.Width0 = 2.8
	beam.Width1 = 1.6
	beam.FaceCamera = true
	beam.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
	beam.Parent = aStart
	spawnBurstParticles(p0 + flat * (length * 0.5), color, 16, 22)
	spawnLightFlash(p0 + flat * 10, color, 4.0, 26, duration)
	Debris:AddItem(aStart, duration + 0.05)
	Debris:AddItem(aEnd, duration + 0.05)
end

-- Meteor / Arrow streak from sky with blazing Trail + PointLight
local function spawnSkyStreaks(center: Vector3, color: Color3, count: number, isArrow: boolean)
	for i = 1, count do
		local ang = (i / count) * math.pi * 2 + math.random() * 0.4
		local off = Vector3.new(math.cos(ang) * math.random(2, 9), 0, math.sin(ang) * math.random(2, 9))
		local hitPt = Vector3.new(center.X, 0.4, center.Z) + off
		local startPt = hitPt + Vector3.new(if isArrow then -8 else -12, if isArrow then 24 else 34, -6)

		local streak = makeVFXPart(
			"SkyStreak",
			color,
			if isArrow then Vector3.new(0.32, 0.32, 3.8) else Vector3.new(2.1, 2.1, 2.1),
			CFrame.lookAt(startPt, hitPt),
			if isArrow then Enum.PartType.Block else Enum.PartType.Ball,
			0.08
		)
		local a0 = Instance.new("Attachment", streak)
		a0.Position = Vector3.new(0, 0.45, 0)
		local a1 = Instance.new("Attachment", streak)
		a1.Position = Vector3.new(0, -0.45, 0)
		local trail = Instance.new("Trail", streak)
		trail.Attachment0 = a0
		trail.Attachment1 = a1
		trail.Lifetime = 0.3
		trail.LightEmission = 1
		trail.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
		trail.Transparency = NumberSequence.new(0.08, 1)

		local pl = Instance.new("PointLight", streak)
		pl.Color = color
		pl.Brightness = if isArrow then 1.6 else 3.2
		pl.Range = if isArrow then 10 else 18

		local delayTime = (i - 1) * 0.06
		task.delay(delayTime, function()
			if not streak.Parent then
				return
			end
			TweenService:Create(streak, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				CFrame = CFrame.lookAt(hitPt, hitPt + (hitPt - startPt).Unit),
			}):Play()
			task.delay(0.22, function()
				spawnBurstParticles(hitPt, color, if isArrow then 8 else 18, if isArrow then 16 else 24)
				spawnLightFlash(hitPt + Vector3.new(0, 1.5, 0), color, if isArrow then 1.8 else 3.6, if isArrow then 12 else 20, 0.3)
				if not isArrow then
					spawnRing(hitPt + Vector3.new(0, 2.0, 0), 6.5, color, 0.38, false)
				end
			end)
		end)
		Debris:AddItem(streak, delayTime + 0.38)
	end
end

-- Upgraded layered basic attack slash arcs / projectiles with Trails & PointLights
local function spawnBasicEffect(payload: any)
	local origin: Vector3 = payload.origin
	local dir: Vector3 = payload.dir or Vector3.new(0, 0, -1)
	local classId: string = payload.classId or "knight"
	local range: number = payload.range or 12

	if classId == "knight" then
		-- Double glowing crescent slash arcs (inner white-hot core + outer gold/crimson Neon wave) + sparks
		local tiltAngle = math.rad(if comboIndex == 1 then 14 else -22)
		local slashOuter = makeVFXPart(
			"SlashArcOuter",
			if comboIndex == 1 then GameConfig.PALETTE.BrightGold else Color3.fromRGB(255, 110, 62),
			Vector3.new(9.6, 0.34, 5.2),
			CFrame.lookAt(origin + dir * 5.2, origin + dir * 10) * CFrame.Angles(0, 0, tiltAngle),
			Enum.PartType.Block,
			0.16
		)
		local slashInner = makeVFXPart(
			"SlashArcInner",
			Color3.new(1, 1, 1),
			Vector3.new(7.2, 0.22, 3.4),
			slashOuter.CFrame * CFrame.new(0, 0.1, -0.6),
			Enum.PartType.Block,
			0.08
		)
		TweenService:Create(slashOuter, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(13.0, 0.08, 7.6),
			Transparency = 1,
		}):Play()
		TweenService:Create(slashInner, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(10.0, 0.05, 5.5),
			Transparency = 1,
		}):Play()
		spawnBurstParticles(origin + dir * 6.0, GameConfig.PALETTE.BrightGold, 12, 20)
		spawnLightFlash(origin + dir * 5.0, GameConfig.PALETTE.BrightGold, 3.2, 16, 0.22)
		Debris:AddItem(slashOuter, 0.24)
		Debris:AddItem(slashInner, 0.18)
	else
		local color = if classId == "mage" then Color3.fromRGB(74, 163, 255) else Color3.fromRGB(76, 209, 124)
		local bolt = makeVFXPart(
			"Projectile",
			color,
			if classId == "mage" then Vector3.new(1.3, 1.3, 1.3) else Vector3.new(0.32, 0.32, 3.4),
			CFrame.lookAt(origin, origin + dir * range),
			if classId == "mage" then Enum.PartType.Ball else Enum.PartType.Block,
			0.06
		)
		local a0 = Instance.new("Attachment", bolt)
		a0.Position = Vector3.new(0, 0.38, 0)
		local a1 = Instance.new("Attachment", bolt)
		a1.Position = Vector3.new(0, -0.38, 0)
		local trail = Instance.new("Trail", bolt)
		trail.Attachment0 = a0
		trail.Attachment1 = a1
		trail.Lifetime = 0.24
		trail.LightEmission = 1
		trail.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
		trail.Transparency = NumberSequence.new(0.12, 1)

		local pl = Instance.new("PointLight", bolt)
		pl.Color = color
		pl.Brightness = 2.4
		pl.Range = 14

		local dest = origin + dir * range
		TweenService:Create(bolt, TweenInfo.new(0.22, Enum.EasingStyle.Linear), {
			CFrame = CFrame.lookAt(dest, dest + dir * 5),
			Transparency = 0.85,
		}):Play()
		task.delay(0.2, function()
			spawnBurstParticles(dest, color, 8, 16)
		end)
		Debris:AddItem(bolt, 0.28)
	end
end

-- PoE-Style Vertical Loot Beam (0.7x24 studs + core + rising sparkles + pulsing ground ring + auto-magnet orb)
local function spawnLootBeam(payload: any)
	local pos: Vector3 = payload.position or Vector3.zero
	local rarity: string = payload.rarity or "common"
	local label: string = payload.label or "Loot"
	local targetUserId: number? = payload.userId
	local rarDef = GameConfig.RARITIES[rarity]
	local color = if rarDef then rarDef.color else GameConfig.PALETTE.BrightGold

	local beamPos = Vector3.new(pos.X, 12, pos.Z)
	local beam = makeVFXPart(
		"LootBeam",
		color,
		Vector3.new(24, 0.7, 0.7),
		CFrame.new(beamPos) * CFrame.Angles(0, 0, math.rad(90)),
		Enum.PartType.Cylinder,
		0.22
	)
	local coreBeam = makeVFXPart(
		"LootBeamCore",
		Color3.new(1, 1, 1),
		Vector3.new(24, 0.22, 0.22),
		CFrame.new(beamPos) * CFrame.Angles(0, 0, math.rad(90)),
		Enum.PartType.Cylinder,
		0.15
	)

	-- Expanding/pulsing ground ring colored by rarity
	local groundRing = makeVFXPart(
		"LootGroundRing",
		color,
		Vector3.new(0.16, 2.2, 2.2),
		CFrame.new(pos.X, 0.22, pos.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Enum.PartType.Cylinder,
		0.18
	)
	TweenService:Create(groundRing, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.12, 6.2, 6.2),
		Transparency = 0.42,
	}):Play()

	local pl = Instance.new("PointLight", beam)
	pl.Color = color
	pl.Brightness = 3.5
	pl.Range = 20

	local em = Instance.new("ParticleEmitter", groundRing)
	em.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	em.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
	em.Size = NumberSequence.new(0.45, 0)
	em.Lifetime = NumberRange.new(0.6, 1.1)
	em.Speed = NumberRange.new(4, 9)
	em.EmissionDirection = Enum.NormalId.Right -- Cylinder rotated 90° on Z -> +Right is world +Up
	em.SpreadAngle = Vector2.new(18, 18)
	em.Rate = 28
	em.LightEmission = 1

	local gui = Instance.new("BillboardGui", beam)
	gui.Size = UDim2.new(0, 180, 0, 34)
	gui.StudsOffset = Vector3.new(0, 4.2, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 90
	local txt = Instance.new("TextLabel", gui)
	txt.Size = UDim2.fromScale(1, 1)
	txt.BackgroundColor3 = GameConfig.PALETTE.DeepObsidian
	txt.BackgroundTransparency = 0.18
	txt.TextColor3 = color
	txt.Font = Enum.Font.GothamBold
	txt.TextScaled = true
	txt.Text = label
	Instance.new("UICorner", txt).CornerRadius = UDim.new(0, 5)
	local st = Instance.new("UIStroke", txt)
	st.Color = color
	st.Thickness = 2.0

	VFXController.playSound("loot")

	-- After 1.2s linger, fade beam & ring and magnet-fly glowing orb into player's chest (0.45s)
	task.delay(1.2, function()
		if beam.Parent then
			TweenService:Create(beam, TweenInfo.new(0.35), { Transparency = 1 }):Play()
		end
		if coreBeam.Parent then
			TweenService:Create(coreBeam, TweenInfo.new(0.35), { Transparency = 1 }):Play()
		end
		if groundRing.Parent then
			TweenService:Create(groundRing, TweenInfo.new(0.35), { Transparency = 1 }):Play()
			em.Rate = 0
		end
		local plr = if targetUserId then Players:GetPlayerByUserId(targetUserId) else localPlayer
		local hrp = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local orb = makeVFXPart("LootOrb", color, Vector3.new(1.15, 1.15, 1.15), CFrame.new(pos.X, 1.8, pos.Z), Enum.PartType.Ball, 0.05)
		local orbPl = Instance.new("PointLight", orb)
		orbPl.Color = color
		orbPl.Brightness = 2.4
		orbPl.Range = 12
		local dest = if hrp then hrp.Position else Vector3.new(pos.X, 3.0, pos.Z)
		TweenService:Create(orb, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = dest,
			Size = Vector3.new(0.3, 0.3, 0.3),
			Transparency = 0.8,
		}):Play()
		task.delay(0.45, function()
			if plr == localPlayer then
				VFXController.playSound("click")
			end
		end)
		Debris:AddItem(orb, 0.5)
	end)
	Debris:AddItem(beam, 1.85)
	Debris:AddItem(coreBeam, 1.85)
	Debris:AddItem(groundRing, 1.85)
end

function VFXController.handleCombatVFX(eventName: string, payload: any)
	if not payload then
		return
	end

	if eventName == "damageNumber" then
		local pos = payload.position or Vector3.zero
		local amt = payload.amount or 0
		if payload.isGold then
			VFXController.spawnPopup(pos, "+" .. tostring(amt) .. "G", GameConfig.PALETTE.BrightGold, 1.0)
		elseif payload.isPlayerHit then
			VFXController.spawnPopup(pos, "-" .. tostring(amt), Color3.fromRGB(255, 92, 92), 1.05)
			VFXController.shake(0.32, 0.14)
		elseif payload.isCrit then
			VFXController.spawnPopup(pos, "💥 " .. tostring(amt) .. "!", Color3.fromRGB(255, 192, 52), GameConfig.COMBAT.CritScale)
			VFXController.playSound("crit")
			VFXController.shake(GameConfig.COMBAT.ShakeHeavy, 0.18)
			VFXController.hitstop()
		else
			VFXController.spawnPopup(pos, tostring(amt), Color3.new(1, 1, 1), if payload.isHeavy then 1.2 else 1.0)
			VFXController.playSound("hit")
			if payload.isHeavy then
				VFXController.shake(GameConfig.COMBAT.ShakeLight, 0.12)
				VFXController.hitstop()
			end
		end
	elseif eventName == "hitFlash" then
		VFXController.hitFlash(payload.model, payload.isHeavy)
	elseif eventName == "basicAttack" then
		spawnBasicEffect(payload)
		local actor = if payload.userId then Players:GetPlayerByUserId(payload.userId) else nil
		if actor and actor.Character then
			local ak = if payload.classId == "mage" then "cast" elseif payload.classId == "ranger" then "bow" else "melee"
			VFXController.playCharacterAnim(actor.Character, ak)
		end
		if payload.userId == localPlayer.UserId then
			VFXController.playSound("swing")
		end
	elseif eventName == "skillCast" then
		local color = resolveClassColor(payload.classId, payload.subclassId)
		local origin = payload.origin or Vector3.zero
		local radius = payload.radius or 14
		local skId = payload.skillId or ""

		-- Base ground shockwave + spinning rune circle + light flash + spark burst
		spawnRing(origin, radius, color, 0.58, true)
		spawnLightFlash(origin + Vector3.new(0, 2.2, 0), color, 3.8, radius * 1.5, 0.45)
		spawnBurstParticles(origin + Vector3.new(0, 0.6, 0), color, 18, 22)

		-- Skill-specific multi-layered PoE VFX
		if skId == "whirlwind" then
			spawnCycloneBlades(origin, radius, Color3.fromRGB(255, 165, 62), 0.55, 3)
			spawnBurstParticles(origin + Vector3.new(0, 1.5, 0), GameConfig.PALETTE.BrightGold, 22, 24)
		elseif skId == "cinder_cleave" then
			spawnCycloneBlades(origin, radius * 1.1, Color3.fromRGB(255, 88, 38), 0.5, 4)
			spawnSolarPillarAndCracks(origin, radius, Color3.fromRGB(255, 102, 42), 0.55)
		elseif skId == "sunbreaker" or skId == "dawn_bastion" then
			spawnSolarPillarAndCracks(origin, radius, if skId == "dawn_bastion" then Color3.fromRGB(255, 225, 125) else GameConfig.PALETTE.BrightGold, 0.68)
			if payload.userId == localPlayer.UserId then
				VFXController.shake(GameConfig.COMBAT.ShakeHeavy, 0.25)
				VFXController.hitstop()
			end
		elseif skId == "aegis" then
			local dome = makeVFXPart("AegisDome", GameConfig.PALETTE.BrightGold, Vector3.new(4, 4, 4), CFrame.new(origin + Vector3.new(0, 1.2, 0)), Enum.PartType.Ball, 0.45)
			TweenService:Create(dome, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = Vector3.new(10.5, 10.5, 10.5),
				Transparency = 1,
			}):Play()
			Debris:AddItem(dome, 0.5)
		elseif skId == "frostnova" then
			spawnFrostSpikes(origin, radius, Color3.fromRGB(96, 204, 255), 8)
			spawnBurstParticles(origin + Vector3.new(0, 0.8, 0), Color3.fromRGB(165, 238, 255), 24, 22)
		elseif skId == "starfall" then
			spawnSkyStreaks(origin, Color3.fromRGB(255, 164, 64), 4, false)
			spawnChainLightning(origin, radius, Color3.fromRGB(127, 227, 240), 0.35)
		elseif skId == "supernova" then
			spawnSkyStreaks(origin, Color3.fromRGB(165, 110, 255), 6, false)
			spawnSolarPillarAndCracks(origin, radius * 1.1, Color3.fromRGB(130, 195, 255), 0.72)
			spawnChainLightning(origin, radius * 1.2, Color3.fromRGB(127, 227, 240), 0.45)
			if payload.userId == localPlayer.UserId then
				VFXController.shake(0.8, 0.28)
				VFXController.hitstop()
			end
		elseif skId == "blink" or skId == "chrono_rift" then
			spawnChainLightning(origin, radius, if skId == "chrono_rift" then Color3.fromRGB(185, 103, 255) else Color3.fromRGB(127, 227, 240), 0.38)
		elseif skId == "volley" or skId == "barrage" or skId == "phantom_volley" then
			spawnSkyStreaks(origin, if skId == "phantom_volley" then Color3.fromRGB(165, 130, 255) else Color3.fromRGB(76, 209, 124), 5, true)
		elseif skId == "windtrap" then
			spawnCycloneBlades(origin, radius * 0.7, Color3.fromRGB(76, 209, 124), 0.75, 2)
		elseif skId == "sky_piercer" then
			spawnPiercingBeam(origin, payload.dir or Vector3.new(0, 0, -1), Color3.fromRGB(76, 209, 124), 48, 0.38)
			if payload.userId == localPlayer.UserId then
				VFXController.shake(GameConfig.COMBAT.ShakeHeavy, 0.22)
				VFXController.hitstop()
			end
		end

		local actor = if payload.userId then Players:GetPlayerByUserId(payload.userId) else nil
		if actor and actor.Character then
			VFXController.playCharacterAnim(actor.Character, "skill")
		end
		VFXController.playSound("skill")
		if payload.userId == localPlayer.UserId then
			VFXController.shake(GameConfig.COMBAT.ShakeLight, 0.16)
		end
	elseif eventName == "dash" then
		local origin = payload.origin or Vector3.zero
		spawnRing(origin, 6.2, Color3.fromRGB(127, 227, 240), 0.3, false)
		spawnBurstParticles(origin + Vector3.new(0, 0.6, 0), Color3.fromRGB(127, 227, 240), 14, 18)
		if payload.userId then
			local actor = Players:GetPlayerByUserId(payload.userId)
			if actor and actor.Character then
				VFXController.playCharacterAnim(actor.Character, "dash")
			end
		else
			VFXController.playCharacterAnim(localPlayer.Character, "dash")
		end
		VFXController.playSound("dash")
	elseif eventName == "lootDrop" then
		spawnLootBeam(payload)
	elseif eventName == "shrineHeal" then
		spawnRing(payload.position or Vector3.zero, 12, Color3.fromRGB(76, 209, 124), 0.55, true)
		spawnLightFlash((payload.position or Vector3.zero) + Vector3.new(0, 2, 0), Color3.fromRGB(76, 209, 124), 3.0, 20, 0.45)
		VFXController.spawnPopup((payload.position or Vector3.zero) + Vector3.new(0, 3.5, 0), "HEALED!", Color3.fromRGB(76, 209, 124), 1.25)
		VFXController.playSound("levelUp")
	elseif eventName == "bossStagger" then
		spawnSolarPillarAndCracks(payload.position or Vector3.zero, 20, GameConfig.PALETTE.StaggerYellow, 0.65)
		spawnRing(payload.position or Vector3.zero, 20, GameConfig.PALETTE.StaggerYellow, 0.65, true)
		spawnLightFlash((payload.position or Vector3.zero) + Vector3.new(0, 4, 0), GameConfig.PALETTE.StaggerYellow, 4.5, 30, 0.5)
		VFXController.spawnPopup((payload.position or Vector3.zero) + Vector3.new(0, 6, 0), "STAGGER BREAK!", GameConfig.PALETTE.StaggerYellow, 1.55)
		VFXController.playSound("bossRoar")
		VFXController.shake(0.85, 0.3)
		VFXController.hitstop()
	end
end

return VFXController
]==]
CLIENT_MOD_SOURCES.CombatController = [==[
--!strict
-- CombatController.luau
-- PoE-2 / Torchlight style Isometric ARPG Camera (FOV 35, Yaw 45°, Pitch -50°, scroll zoom 38-68),
-- PC ground-plane cursor raycast aiming with soft enemy snap, and Mobile auto-aim lock-on.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local ClassData = require(Shared:WaitForChild("ClassData"))

local VFXController = require(script.Parent:WaitForChild("VFXController"))

local CombatController = {}

local localPlayer = Players.LocalPlayer
local remotesRef: Folder? = nil
local uiRef: any = nil
local currentProfile: any = nil
local targetModel: Model? = nil
local reticlePart: Part? = nil
local cursorRingPart: Part? = nil

-- Isometric ARPG Camera state
local CAM_YAW = math.rad(45)
local CAM_PITCH = math.rad(50)
local CAM_MIN_DIST = 38
local CAM_MAX_DIST = 68
local camDistance = 52
local currentCamPos: Vector3? = nil
local aimWorldPos: Vector3? = nil

local function makeGroundRing(name: string, color: Color3, dia: number, transparency: number): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Locked = true
	p.CanCollide = false
	p.CastShadow = false
	p.Shape = Enum.PartType.Cylinder
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = transparency
	p.Size = Vector3.new(0.18, dia, dia)
	p.Parent = workspace
	return p
end

local function ensureReticle(): Part
	if reticlePart and reticlePart.Parent then
		return reticlePart
	end
	reticlePart = makeGroundRing("AutoAimReticle", GameConfig.PALETTE.BrightGold, 6, 0.35)
	return reticlePart
end

local function ensureCursorRing(): Part
	if cursorRingPart and cursorRingPart.Parent then
		return cursorRingPart
	end
	cursorRingPart = makeGroundRing("AimCursorRing", GameConfig.PALETTE.SunGold, 3.2, 0.28)
	return cursorRingPart
end

local function findNearestEnemy(centerPos: Vector3, maxDist: number): (Model?, Vector3?)
	local enemiesFolder = workspace:FindFirstChild("Enemies")
	if not enemiesFolder then
		return nil, nil
	end
	local bestModel: Model? = nil
	local bestPos: Vector3? = nil
	local bestDist = maxDist
	for _, child in ipairs(enemiesFolder:GetChildren()) do
		if child:IsA("Model") and child.PrimaryPart then
			local pos = child.PrimaryPart.Position
			local d = Vector3.new(pos.X - centerPos.X, 0, pos.Z - centerPos.Z).Magnitude
			if d < bestDist then
				bestDist = d
				bestModel = child
				bestPos = pos
			end
		end
	end
	return bestModel, bestPos
end

-- Raycast mouse cursor onto horizontal ground plane Y = planeY
local function getMouseGroundPoint(planeY: number): Vector3?
	local cam = workspace.CurrentCamera
	if not cam then
		return nil
	end
	local mouseLoc = UserInputService:GetMouseLocation()
	local ray = cam:ViewportPointToRay(mouseLoc.X, mouseLoc.Y)
	if math.abs(ray.Direction.Y) < 0.001 then
		return nil
	end
	local t = (planeY - ray.Origin.Y) / ray.Direction.Y
	if t <= 0 then
		return nil
	end
	return ray.Origin + ray.Direction * t
end

local function getAimDirection(): Vector3?
	local char = localPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hrp then
		return nil
	end

	local aimTarget: Vector3? = nil
	if targetModel and targetModel.Parent and targetModel.PrimaryPart then
		aimTarget = targetModel.PrimaryPart.Position
	elseif not UserInputService.TouchEnabled and aimWorldPos then
		aimTarget = aimWorldPos
	end

	if aimTarget then
		local delta = aimTarget - hrp.Position
		local flat = Vector3.new(delta.X, 0, delta.Z)
		if flat.Magnitude > 0.1 then
			local unit = flat.Unit
			-- Smoothly orient player toward cursor/target when attacking or casting
			local desired = CFrame.lookAt(hrp.Position, hrp.Position + unit)
			hrp.CFrame = hrp.CFrame:Lerp(desired, 0.72)
			return unit
		end
	end
	return hrp.CFrame.LookVector
end

local function getProfileTrailTint(): Color3
	if not currentProfile then
		return GameConfig.PALETTE.BrightGold
	end
	if currentProfile.subclassId and ClassData.AWAKENINGS[currentProfile.subclassId] then
		return ClassData.AWAKENINGS[currentProfile.subclassId].color
	end
	local rarity = nil
	if currentProfile.equipped and currentProfile.equipped.weapon and currentProfile.equipped.weapon.rarity then
		rarity = currentProfile.equipped.weapon.rarity
	elseif currentProfile.weaponRarity then
		rarity = currentProfile.weaponRarity
	end
	if rarity and GameConfig.RARITIES[rarity] then
		return GameConfig.RARITIES[rarity].color
	end
	local cls = ClassData.CLASSES[currentProfile.classId]
	return if cls then cls.color else GameConfig.PALETTE.BrightGold
end

local function refreshCharacterVFX(char: Model?)
	if not char or not char.Parent then
		return
	end
	local classId = currentProfile and currentProfile.classId or "knight"
	local subclassId = currentProfile and currentProfile.subclassId or nil
	VFXController.attachWeaponTrail(char, getProfileTrailTint())
	VFXController.ensureClassAura(char, classId, subclassId)
end

local function hookCharacter(char: Model)
	refreshCharacterVFX(char)
	task.delay(0.4, function()
		refreshCharacterVFX(char)
	end)
	task.delay(1.2, function()
		refreshCharacterVFX(char)
	end)
	char.ChildAdded:Connect(function()
		task.defer(function()
			refreshCharacterVFX(char)
		end)
	end)
end

function CombatController.setProfile(profile: any)
	currentProfile = profile
	refreshCharacterVFX(localPlayer.Character)
end

function CombatController.getSkillIdForSlot(slotIndex: number): string?
	if not currentProfile then
		return nil
	end
	local cls = ClassData.CLASSES[currentProfile.classId] or ClassData.CLASSES.knight
	if slotIndex >= 1 and slotIndex <= 3 then
		return cls.skills[slotIndex]
	elseif slotIndex == 4 and currentProfile.subclassId then
		local awk = ClassData.AWAKENINGS[currentProfile.subclassId]
		return awk and awk.signatureSkill or nil
	end
	return nil
end

function CombatController.basicAttack()
	if not remotesRef then
		return
	end
	local ev = remotesRef:FindFirstChild("BasicAttack") :: RemoteEvent?
	if ev then
		ev:FireServer(getAimDirection())
	end
end

function CombatController.castSkillSlot(slotIndex: number)
	if not remotesRef then
		return
	end
	local skillId = CombatController.getSkillIdForSlot(slotIndex)
	if not skillId then
		return
	end
	local ev = remotesRef:FindFirstChild("CastSkill") :: RemoteEvent?
	if ev then
		ev:FireServer(skillId, getAimDirection())
	end
end

function CombatController.dash()
	if not remotesRef then
		return
	end
	local ev = remotesRef:FindFirstChild("Dash") :: RemoteEvent?
	if ev then
		ev:FireServer()
	end
end

function CombatController.usePotion()
	if not remotesRef then
		return
	end
	local ev = remotesRef:FindFirstChild("UsePotion") :: RemoteEvent?
	if ev then
		ev:FireServer()
	end
end

function CombatController.init(remotes: Folder, uiController: any)
	remotesRef = remotes
	uiRef = uiController

	if localPlayer.Character then
		hookCharacter(localPlayer.Character)
	end
	localPlayer.CharacterAdded:Connect(hookCharacter)

	local isoDir = Vector3.new(
		math.cos(CAM_YAW) * math.cos(CAM_PITCH),
		math.sin(CAM_PITCH),
		math.sin(CAM_YAW) * math.cos(CAM_PITCH)
	)

	-- Scroll wheel zoom (38 to 68 studs)
	UserInputService.InputChanged:Connect(function(input, gameProcessed)
		if gameProcessed then
			return
		end
		if uiRef and uiRef.isModalOpen and uiRef.isModalOpen() then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			camDistance = math.clamp(camDistance - input.Position.Z * 4, CAM_MIN_DIST, CAM_MAX_DIST)
		end
	end)

	-- Isometric Camera + Aiming Reticle RenderStepped loop
	RunService.RenderStepped:Connect(function(dt: number)
		local char = localPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local cam = workspace.CurrentCamera
		if not hrp or not cam then
			return
		end

		-- Scriptable Isometric ARPG Camera (FOV = 35 telephoto diorama look)
		if cam.CameraType ~= Enum.CameraType.Scriptable then
			cam.CameraType = Enum.CameraType.Scriptable
		end
		if math.abs(cam.FieldOfView - 35) > 0.1 then
			cam.FieldOfView = 35
		end

		local desiredCamPos = hrp.Position + isoDir * camDistance
		if not currentCamPos then
			currentCamPos = desiredCamPos
		else
			currentCamPos = currentCamPos:Lerp(desiredCamPos, math.clamp(dt * 10, 0, 1))
		end

		local shake = VFXController.getShakeOffset()
		local lookTarget = hrp.Position + Vector3.new(0, 1.5, 0) + shake * 0.35
		cam.CFrame = CFrame.lookAt(currentCamPos + shake, lookTarget)

		-- Aiming & Reticles
		local ret = ensureReticle()
		local curRing = ensureCursorRing()
		if UserInputService.TouchEnabled then
			curRing.Transparency = 1
			local model, pos = findNearestEnemy(hrp.Position, 48)
			targetModel = model
			if model and pos then
				local isBoss = model:GetAttribute("IsBoss") == true
				local dia = if isBoss then 15 else 6.5
				ret.Transparency = 0.35
				ret.Size = Vector3.new(0.18, dia, dia)
				ret.CFrame = CFrame.new(pos.X, 0.25, pos.Z) * CFrame.Angles(0, 0, math.rad(90))
			else
				ret.Transparency = 1
			end
		else
			local hitPt = getMouseGroundPoint(hrp.Position.Y)
			aimWorldPos = hitPt
			if hitPt and not (uiRef and uiRef.isModalOpen and uiRef.isModalOpen()) then
				curRing.Transparency = 0.28
				local pulse = 3.0 + math.sin(os.clock() * 6) * 0.3
				curRing.Size = Vector3.new(0.14, pulse, pulse)
				curRing.CFrame = CFrame.new(hitPt.X, 0.22, hitPt.Z) * CFrame.Angles(0, 0, math.rad(90))

				-- Soft snap to enemy within 8 studs of cursor
				local snapModel, snapPos = findNearestEnemy(hitPt, 8)
				targetModel = snapModel
				if snapModel and snapPos then
					local isBoss = snapModel:GetAttribute("IsBoss") == true
					local dia = if isBoss then 15 else 6.5
					ret.Transparency = 0.28
					ret.Size = Vector3.new(0.18, dia, dia)
					ret.CFrame = CFrame.new(snapPos.X, 0.25, snapPos.Z) * CFrame.Angles(0, 0, math.rad(90))
				else
					ret.Transparency = 1
				end
			else
				curRing.Transparency = 1
				targetModel = nil
				ret.Transparency = 1
			end
		end
	end)

	-- PC Input Bindings
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then
			return
		end

		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.F then
			if uiRef and uiRef.isModalOpen and uiRef.isModalOpen() then
				return
			end
			CombatController.basicAttack()
		elseif input.KeyCode == Enum.KeyCode.One then
			CombatController.castSkillSlot(1)
		elseif input.KeyCode == Enum.KeyCode.Two then
			CombatController.castSkillSlot(2)
		elseif input.KeyCode == Enum.KeyCode.Three then
			CombatController.castSkillSlot(3)
		elseif input.KeyCode == Enum.KeyCode.Four or input.KeyCode == Enum.KeyCode.G then
			CombatController.castSkillSlot(4)
		elseif input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.LeftShift then
			CombatController.dash()
		elseif input.KeyCode == Enum.KeyCode.R then
			CombatController.usePotion()
		elseif uiRef then
			if input.KeyCode == Enum.KeyCode.C then
				uiRef.toggleModal("stats")
			elseif input.KeyCode == Enum.KeyCode.I then
				uiRef.toggleModal("bag")
			elseif input.KeyCode == Enum.KeyCode.K then
				uiRef.toggleModal("forge")
			elseif input.KeyCode == Enum.KeyCode.P then
				uiRef.toggleModal("pets")
			elseif input.KeyCode == Enum.KeyCode.M then
				uiRef.toggleModal("warp")
			elseif input.KeyCode == Enum.KeyCode.J then
				uiRef.toggleModal("quest")
			elseif input.KeyCode == Enum.KeyCode.Escape then
				uiRef.closeModal()
			end
		end
	end)
end

return CombatController
]==]
CLIENT_MOD_SOURCES.UIFactory = [==[
--!strict
-- UIFactory.luau
-- Multi-layered, beveled Dark Obsidian & Sun-Gold ARPG UI builders (Path of Exile / Diablo inspired).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))

local UIFactory = {}

local P = GameConfig.PALETTE

local OBSIDIAN_BASE = Color3.fromRGB(14, 17, 26)
local OBSIDIAN_TOP = Color3.fromRGB(28, 34, 50)
local OBSIDIAN_BOT = Color3.fromRGB(9, 11, 18)
local ANTIQUE_GOLD = Color3.fromRGB(214, 168, 76)
local GOLD_SPECULAR = Color3.fromRGB(255, 232, 165)

function UIFactory.addCorner(parent: Instance, radius: number?): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 8)
	c.Parent = parent
	return c
end

function UIFactory.addStroke(parent: Instance, color: Color3?, thickness: number?, transparency: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color or ANTIQUE_GOLD
	s.Thickness = thickness or 1.6
	s.Transparency = transparency or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

function UIFactory.addGradient(parent: Instance, topColor: Color3, bottomColor: Color3, rotation: number?): UIGradient
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(topColor, bottomColor)
	g.Rotation = rotation or 90
	g.Parent = parent
	return g
end

-- Double-beveled Dark Obsidian panel with vertical gradient & inset specular gold border
function UIFactory.panel(parent: Instance, props: { [string]: any }): Frame
	local f = Instance.new("Frame")
	f.Name = props.Name or "Panel"
	f.Size = props.Size or UDim2.fromScale(0.2, 0.1)
	f.Position = props.Position or UDim2.fromScale(0, 0)
	f.AnchorPoint = props.AnchorPoint or Vector2.zero
	f.BackgroundColor3 = props.Color or OBSIDIAN_BASE
	f.BackgroundTransparency = if props.Transparency ~= nil then props.Transparency else 0.06
	f.BorderSizePixel = 0
	f.Visible = if props.Visible ~= nil then props.Visible else true
	if props.ZIndex then
		f.ZIndex = props.ZIndex
	end
	f.Parent = parent

	local radius = props.Radius or 10
	UIFactory.addCorner(f, radius)
	UIFactory.addGradient(f, props.GradTop or OBSIDIAN_TOP, props.GradBot or OBSIDIAN_BOT, 90)
	UIFactory.addStroke(f, props.BorderColor or ANTIQUE_GOLD, props.BorderThickness or 1.6, props.BorderTransparency or 0)

	-- Inner inset specular highlight frame (double-bevel RPG frame)
	if props.InnerBevel ~= false then
		local inner = Instance.new("Frame")
		inner.Name = "InnerBevel"
		inner.Position = UDim2.fromOffset(2, 2)
		inner.Size = UDim2.new(1, -4, 1, -4)
		inner.BackgroundTransparency = 1
		inner.BorderSizePixel = 0
		if props.ZIndex then
			inner.ZIndex = props.ZIndex
		end
		inner.Parent = f
		UIFactory.addCorner(inner, math.max(2, radius - 2))
		UIFactory.addStroke(inner, GOLD_SPECULAR, 1, 0.72)
	end
	return f
end

-- Crisp non-stretched label (defaults to TextScaled = false, TextSize = 13)
function UIFactory.label(parent: Instance, props: { [string]: any }): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = props.Name or "Label"
	l.Size = props.Size or UDim2.fromScale(1, 1)
	l.Position = props.Position or UDim2.fromScale(0, 0)
	l.AnchorPoint = props.AnchorPoint or Vector2.zero
	l.BackgroundTransparency = 1
	l.Text = props.Text or ""
	l.TextColor3 = props.Color or P.Cream
	l.Font = props.Font or Enum.Font.GothamBold

	local useScaled = props.TextScaled == true
	l.TextScaled = useScaled
	if not useScaled then
		l.TextSize = props.TextSize or 13
	end

	l.TextXAlignment = props.XAlign or Enum.TextXAlignment.Left
	l.TextYAlignment = props.YAlign or Enum.TextYAlignment.Center
	l.TextWrapped = if props.Wrapped ~= nil then props.Wrapped else false
	l.TextTruncate = props.TextTruncate or Enum.TextTruncate.None
	l.TextStrokeColor3 = Color3.fromRGB(6, 8, 14)
	l.TextStrokeTransparency = if props.Stroke == true then 0.25 else (props.StrokeTransparency or 1)
	if props.ZIndex then
		l.ZIndex = props.ZIndex
	end
	l.Parent = parent
	return l
end

-- Metallic beveled button with hover glow & click bounce (UIScale 0.95 -> 1.0)
function UIFactory.button(parent: Instance, props: { [string]: any }): TextButton
	local baseColor = props.Color or Color3.fromRGB(24, 30, 46)
	local borderColor = props.BorderColor or ANTIQUE_GOLD
	local b = Instance.new("TextButton")
	b.Name = props.Name or "Button"
	b.Size = props.Size or UDim2.fromOffset(100, 36)
	b.Position = props.Position or UDim2.fromScale(0, 0)
	b.AnchorPoint = props.AnchorPoint or Vector2.zero
	b.BackgroundColor3 = baseColor
	b.BackgroundTransparency = if props.Transparency ~= nil then props.Transparency else 0
	b.BorderSizePixel = 0
	b.AutoButtonColor = false
	b.Text = props.Text or ""
	b.TextColor3 = props.TextColor or P.Cream
	b.Font = props.Font or Enum.Font.GothamBold

	local useScaled = props.TextScaled == true
	b.TextScaled = useScaled
	if not useScaled then
		b.TextSize = props.TextSize or 13
	end
	b.TextTruncate = props.TextTruncate or Enum.TextTruncate.AtEnd
	if props.ZIndex then
		b.ZIndex = props.ZIndex
	end
	b.Parent = parent

	UIFactory.addCorner(b, props.Radius or 8)
	local topCol = props.GradTop or baseColor:Lerp(Color3.new(1, 1, 1), 0.16)
	local botCol = props.GradBot or baseColor:Lerp(Color3.new(0, 0, 0), 0.30)
	UIFactory.addGradient(b, topCol, botCol, 90)
	local stroke = UIFactory.addStroke(b, borderColor, props.BorderThickness or 1.6, 0)

	local scale = Instance.new("UIScale")
	scale.Scale = 1
	scale.Parent = b

	local hoverStrokeColor = Color3.fromRGB(255, 224, 138)
	local hoverBg = baseColor:Lerp(Color3.new(1, 1, 1), 0.14)

	b.MouseEnter:Connect(function()
		local curBorder = b:GetAttribute("RestBorderColor") :: Color3? or borderColor
		TweenService:Create(stroke, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Color = hoverStrokeColor,
			Thickness = (props.BorderThickness or 1.6) + 0.4,
		}):Play()
		TweenService:Create(b, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundColor3 = hoverBg,
		}):Play()
		if curBorder then
			-- keep attribute alive
		end
	end)
	b.MouseLeave:Connect(function()
		local restBorder = b:GetAttribute("RestBorderColor") :: Color3? or borderColor
		TweenService:Create(stroke, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Color = restBorder,
			Thickness = props.BorderThickness or 1.6,
		}):Play()
		TweenService:Create(b, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundColor3 = baseColor,
		}):Play()
		TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Scale = 1,
		}):Play()
	end)
	b.MouseButton1Down:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Scale = 0.95,
		}):Play()
	end)
	b.MouseButton1Up:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Scale = 1,
		}):Play()
	end)

	return b
end

function UIFactory.bar(
	parent: Instance,
	name: string,
	pos: UDim2,
	size: UDim2,
	fillColor: Color3,
	fillBottom: Color3?,
	textSize: number?
): (Frame, Frame, TextLabel)
	local back = Instance.new("Frame")
	back.Name = name
	back.Position = pos
	back.Size = size
	back.BackgroundColor3 = Color3.fromRGB(10, 12, 20)
	back.BorderSizePixel = 0
	back.ClipsDescendants = true
	back.Parent = parent
	UIFactory.addCorner(back, 5)
	UIFactory.addStroke(back, Color3.fromRGB(130, 102, 54), 1.2, 0.25)

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = fillColor
	fill.BorderSizePixel = 0
	fill.Parent = back
	UIFactory.addCorner(fill, 4)
	if fillBottom then
		UIFactory.addGradient(fill, fillColor, fillBottom, 90)
	end

	local txt = UIFactory.label(back, {
		Name = "Text",
		Size = UDim2.fromScale(0.96, 1),
		Position = UDim2.fromScale(0.02, 0),
		XAlign = Enum.TextXAlignment.Center,
		Color = P.Cream,
		Text = "",
		TextSize = textSize or 11,
		TextScaled = false,
		Stroke = true,
	})
	txt.ZIndex = 3
	return back, fill, txt
end

-- PoE / Diablo 104x104 circular liquid orb (Health / Mana Globe) with double gold rim & crest label
function UIFactory.globe(
	parent: Instance,
	name: string,
	pos: UDim2,
	anchor: Vector2,
	topColor: Color3,
	botColor: Color3,
	ringColor: Color3,
	crestText: string?
): (Frame, Frame, TextLabel)
	local outer = Instance.new("Frame")
	outer.Name = name
	outer.AnchorPoint = anchor
	outer.Position = pos
	outer.Size = UDim2.fromOffset(104, 104)
	outer.BackgroundColor3 = Color3.fromRGB(10, 12, 20)
	outer.BorderSizePixel = 0
	outer.Parent = parent

	local outerCorner = Instance.new("UICorner")
	outerCorner.CornerRadius = UDim.new(1, 0)
	outerCorner.Parent = outer
	UIFactory.addStroke(outer, ringColor, 2.5, 0)

	-- Inner glass socket with circular mask
	local innerRim = Instance.new("Frame")
	innerRim.Name = "GlassMask"
	innerRim.Position = UDim2.fromOffset(4, 4)
	innerRim.Size = UDim2.new(1, -8, 1, -8)
	innerRim.BackgroundColor3 = Color3.fromRGB(8, 10, 18)
	innerRim.BorderSizePixel = 0
	innerRim.ClipsDescendants = true
	innerRim.Parent = outer

	local innerCorner = Instance.new("UICorner")
	innerCorner.CornerRadius = UDim.new(1, 0)
	innerCorner.Parent = innerRim
	UIFactory.addStroke(innerRim, GOLD_SPECULAR, 1.2, 0.5)

	-- Bottom-anchored liquid fill
	local fill = Instance.new("Frame")
	fill.Name = "LiquidFill"
	fill.AnchorPoint = Vector2.new(0, 1)
	fill.Position = UDim2.fromScale(0, 1)
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.new(1, 1, 1)
	fill.BorderSizePixel = 0
	fill.Parent = innerRim
	UIFactory.addGradient(fill, topColor, botColor, 90)

	-- Subtle liquid meniscus shimmer line at top of fill
	local meniscus = Instance.new("Frame")
	meniscus.Name = "Meniscus"
	meniscus.Size = UDim2.new(1, 0, 0, 3)
	meniscus.Position = UDim2.fromScale(0, 0)
	meniscus.BackgroundColor3 = Color3.new(1, 1, 1)
	meniscus.BackgroundTransparency = 0.68
	meniscus.BorderSizePixel = 0
	meniscus.Parent = fill

	-- Glossy top-left white crescent highlight
	local gloss = Instance.new("Frame")
	gloss.Name = "GlassGloss"
	gloss.Position = UDim2.new(0.14, 0, 0.09, 0)
	gloss.Size = UDim2.new(0.42, 0, 0.25, 0)
	gloss.BackgroundColor3 = Color3.new(1, 1, 1)
	gloss.BackgroundTransparency = 0.78
	gloss.BorderSizePixel = 0
	gloss.Rotation = -28
	gloss.ZIndex = 3
	gloss.Parent = innerRim
	local glossCorner = Instance.new("UICorner")
	glossCorner.CornerRadius = UDim.new(1, 0)
	glossCorner.Parent = gloss

	-- Centered bold value text
	local txt = UIFactory.label(outer, {
		Name = "ValueText",
		Size = UDim2.new(0.9, 0, 0, 24),
		Position = UDim2.fromScale(0.5, 0.48),
		AnchorPoint = Vector2.new(0.5, 0.5),
		XAlign = Enum.TextXAlignment.Center,
		Color = P.Cream,
		Text = "—",
		TextSize = 14,
		TextScaled = false,
		Stroke = true,
	})
	txt.ZIndex = 5

	-- Small crest label ("HP" / "MP") at bottom rim in antique gold
	if crestText and crestText ~= "" then
		local crestBg = Instance.new("Frame")
		crestBg.Name = "CrestBadge"
		crestBg.AnchorPoint = Vector2.new(0.5, 1)
		crestBg.Position = UDim2.new(0.5, 0, 1, 4)
		crestBg.Size = UDim2.fromOffset(32, 16)
		crestBg.BackgroundColor3 = OBSIDIAN_BASE
		crestBg.BorderSizePixel = 0
		crestBg.ZIndex = 6
		crestBg.Parent = outer
		UIFactory.addCorner(crestBg, 6)
		UIFactory.addStroke(crestBg, ANTIQUE_GOLD, 1.2, 0.1)

		UIFactory.label(crestBg, {
			Name = "CrestText",
			Size = UDim2.fromScale(1, 1),
			XAlign = Enum.TextXAlignment.Center,
			Text = crestText,
			Color = ANTIQUE_GOLD,
			TextSize = 10,
			TextScaled = false,
			ZIndex = 7,
		})
	end

	return outer, fill, txt
end

return UIFactory
]==]
CLIENT_MOD_SOURCES.UIController = [==[
--!strict
-- UIController.luau
-- Path of Exile / Diablo-Grade Dark Obsidian & Sun-Gold ARPG HUD:
--   - Bottom-Center Action Dock (680x112) with 104x104 Crimson HP & Sapphire MP Globes,
--     444x110 beveled skill/flask tray, 6x 62x62 slots with emblems/keybinds/MP pills/timers,
--     status ribbon (Lv/Class + Gold/Shards/CP pills) & slim 8px Golden EXP bar
--   - Mobile/Tablet radial touch cluster preserved
--   - Top-Center Zone Pill (220x30) + segmented Boss HP & Stagger Bar (480x68)
--   - Top-Right Compact 38x38 RPG Icon Toolbar with corner keybinds & hover tooltips + Quest Tracker (230x68)
--   - Tabbed RPG Modal Window (640x460) with pop-in animation & Rarity-colored gradient item cards

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local ClassData = require(Shared:WaitForChild("ClassData"))
local ItemDatabase = require(Shared:WaitForChild("ItemDatabase"))
local QuestDatabase = require(Shared:WaitForChild("QuestDatabase"))

local UIFactory = require(script.Parent:WaitForChild("UIFactory"))
local VFXController = require(script.Parent:WaitForChild("VFXController"))

local UIController = {}

local P = GameConfig.PALETTE
local ANTIQUE_GOLD = Color3.fromRGB(214, 168, 76)
local localPlayer = Players.LocalPlayer
local remotesRef: Folder? = nil
local combatRef: any = nil

local screenGui: ScreenGui
local profile: any = nil
local derived: any = nil
local activeModal: string? = nil

-- HUD element references
local classBadgeLbl: TextLabel
local goldPillLbl: TextLabel
local shardPillLbl: TextLabel
local cpPillLbl: TextLabel
local hpFill: Frame
local hpTxt: TextLabel
local mpFill: Frame
local mpTxt: TextLabel
local expFill: Frame
local expTxt: TextLabel
local zoneLbl: TextLabel
local bossFrame: Frame
local bossNameLbl: TextLabel
local bossHpFill: Frame
local bossStaggerFill: Frame
local questTitleLbl: TextLabel
local questGoalLbl: TextLabel
local questProgFill: Frame
local announceFrame: Frame
local announceLbl: TextLabel
local notifyFrame: Frame
local notifyLbl: TextLabel
local modalBackdrop: Frame
local modalOverlay: Frame
local modalScale: UIScale
local modalTitleLbl: TextLabel
local modalScroll: ScrollingFrame
local modalTabs: { [string]: TextButton } = {}
local skillCooldownOverlays: { [string]: Frame } = {}
local skillCooldownTimers: { [string]: TextLabel } = {}
local skillCooldownTokens: { [string]: number } = {}
local skillButtons: { [number]: TextButton } = {}
local potionBtnRef: TextButton? = nil
local lastHpRatio = -1
local lastMpRatio = -1

-- Emblem icons for skills, classes, and actions
local SKILL_EMBLEMS: { [string]: string } = {
	-- Knight
	whirlwind = "⚔️",
	aegis = "🛡️",
	sunbreaker = "☀️",
	dawn_bastion = "👑",
	cinder_cleave = "🔥",
	-- Mage
	frostnova = "❄️",
	starfall = "☄️",
	blink = "✨",
	supernova = "🌟",
	chrono_rift = "🌀",
	-- Ranger
	volley = "🏹",
	windtrap = "🌪️",
	barrage = "⚡",
	sky_piercer = "💫",
	phantom_volley = "🗡️",
}

local CLASS_SLOT_TINTS: { [string]: { top: Color3, bot: Color3 } } = {
	knight = { top = Color3.fromRGB(78, 32, 28), bot = Color3.fromRGB(28, 12, 14) },
	mage = { top = Color3.fromRGB(28, 52, 92), bot = Color3.fromRGB(12, 20, 42) },
	ranger = { top = Color3.fromRGB(28, 68, 42), bot = Color3.fromRGB(12, 28, 18) },
}

local RARITY_CARD_GRADIENTS: { [string]: { top: Color3, bot: Color3 } } = {
	common = { top = Color3.fromRGB(44, 50, 64), bot = Color3.fromRGB(20, 24, 34) },
	uncommon = { top = Color3.fromRGB(26, 62, 42), bot = Color3.fromRGB(14, 28, 20) },
	rare = { top = Color3.fromRGB(24, 52, 88), bot = Color3.fromRGB(12, 24, 42) },
	epic = { top = Color3.fromRGB(62, 32, 92), bot = Color3.fromRGB(26, 14, 40) },
	legendary = { top = Color3.fromRGB(92, 66, 22), bot = Color3.fromRGB(36, 24, 10) },
	mythic = { top = Color3.fromRGB(98, 26, 36), bot = Color3.fromRGB(38, 10, 16) },
}

local function clearChildren(container: Instance)
	for _, c in ipairs(container:GetChildren()) do
		if not c:IsA("UIListLayout") and not c:IsA("UIPadding") and not c:IsA("UIGridLayout") then
			c:Destroy()
		end
	end
end

local function invokeAction(action: string, arg: any?)
	if not remotesRef then
		return nil
	end
	local rf = remotesRef:FindFirstChild("ProgressionAction") :: RemoteFunction?
	if not rf then
		return nil
	end
	local ok, r1, r2 = pcall(function()
		return rf:InvokeServer(action, arg)
	end)
	if not ok then
		UIController.showNotify("Action Failed", tostring(r1), "warn")
		return nil
	end
	return r1, r2
end

function UIController.showNotify(title: string, sub: string?, kind: string?)
	if not notifyFrame then
		return
	end
	local text = if sub and sub ~= "" then (title .. "\n" .. sub) else title
	notifyLbl.Text = text
	notifyFrame.Visible = true
	notifyLbl.TextColor3 = if kind == "warn"
		then Color3.fromRGB(255, 110, 110)
		elseif kind == "level" then P.BrightGold
		elseif kind == "loot" then Color3.fromRGB(76, 209, 124)
		else P.Cream

	local token = os.clock()
	notifyFrame:SetAttribute("Token", token)
	task.delay(2.8, function()
		if notifyFrame and notifyFrame:GetAttribute("Token") == token then
			notifyFrame.Visible = false
		end
	end)
end

function UIController.showAnnouncement(message: string, color: Color3?)
	if not announceFrame then
		return
	end
	announceLbl.Text = message
	announceLbl.TextColor3 = color or P.BrightGold
	announceFrame.Visible = true
	local token = os.clock()
	announceFrame:SetAttribute("Token", token)
	task.delay(4.8, function()
		if announceFrame and announceFrame:GetAttribute("Token") == token then
			announceFrame.Visible = false
		end
	end)
end

function UIController.setZone(zoneName: string)
	if zoneLbl then
		zoneLbl.Text = string.format("❖ %s ❖", zoneName)
	end
end

function UIController.updateBossHUD(data: any)
	if not bossFrame then
		return
	end
	if not data or not data.active then
		bossFrame.Visible = false
		return
	end
	bossFrame.Visible = true
	local tag = if data.staggered then "  [STAGGER BREAK!]" else ""
	bossNameLbl.Text = string.format("👑 %s  •  Lv.%d%s", data.name or "Boss", data.level or 1, tag)
	local hpRatio = math.clamp((data.hp or 0) / math.max(1, data.maxHp or 1), 0, 1)
	local stRatio = math.clamp((data.stagger or 0) / math.max(1, data.staggerMax or 1), 0, 1)
	TweenService:Create(bossHpFill, TweenInfo.new(0.15), { Size = UDim2.fromScale(hpRatio, 1) }):Play()
	TweenService:Create(bossStaggerFill, TweenInfo.new(0.12), { Size = UDim2.fromScale(stRatio, 1) }):Play()
end

function UIController.triggerCooldown(skillId: string, duration: number)
	local ov = skillCooldownOverlays[skillId]
	if not ov then
		return
	end
	local timerLbl = skillCooldownTimers[skillId]
	local token = (skillCooldownTokens[skillId] or 0) + 1
	skillCooldownTokens[skillId] = token

	ov.Size = UDim2.fromScale(1, 1)
	ov.Visible = true
	TweenService:Create(ov, TweenInfo.new(duration, Enum.EasingStyle.Linear), {
		Size = UDim2.fromScale(1, 0),
	}):Play()

	if timerLbl then
		timerLbl.Visible = true
		local endTime = os.clock() + duration
		task.spawn(function()
			while skillCooldownTokens[skillId] == token do
				local rem = endTime - os.clock()
				if rem <= 0 then
					break
				end
				timerLbl.Text = if rem >= 10 then string.format("%ds", math.ceil(rem)) else string.format("%.1fs", rem)
				task.wait(0.1)
			end
			if skillCooldownTokens[skillId] == token then
				timerLbl.Visible = false
				timerLbl.Text = ""
			end
		end)
	end

	task.delay(duration, function()
		if skillCooldownTokens[skillId] == token and ov.Parent then
			ov.Visible = false
		end
	end)
end

local function refreshSkillBarLabels()
	if not profile then
		return
	end
	local cls = ClassData.CLASSES[profile.classId] or ClassData.CLASSES.knight
	local tint = CLASS_SLOT_TINTS[profile.classId] or CLASS_SLOT_TINTS.knight

	for i = 1, 4 do
		local btn = skillButtons[i]
		if not btn then
			continue
		end
		local skillId: string? = nil
		if i <= 3 then
			skillId = cls.skills[i]
		elseif profile.subclassId and ClassData.AWAKENINGS[profile.subclassId] then
			skillId = ClassData.AWAKENINGS[profile.subclassId].signatureSkill
		end

		local titleLbl = btn:FindFirstChild("SlotTitle") :: TextLabel?
		local iconLbl = btn:FindFirstChild("SlotIcon") :: TextLabel?
		local mpLbl = btn:FindFirstChild("MpTag") :: TextLabel?
		local grad = btn:FindFirstChildOfClass("UIGradient")
		local stroke = btn:FindFirstChildOfClass("UIStroke")

		if i == 4 then
			-- Awakening ultimate slot styling
			local awkColor = if profile.subclassId and ClassData.AWAKENINGS[profile.subclassId]
				then ClassData.AWAKENINGS[profile.subclassId].color
				else Color3.fromRGB(190, 118, 255)
			if stroke then
				stroke.Color = awkColor
				btn:SetAttribute("RestBorderColor", awkColor)
			end
			if grad then
				grad.Color = ColorSequence.new(Color3.fromRGB(68, 36, 98), Color3.fromRGB(22, 12, 36))
			end
		elseif grad then
			grad.Color = ColorSequence.new(tint.top, tint.bot)
		end

		if skillId and ClassData.SKILLS[skillId] then
			local sk = ClassData.SKILLS[skillId]
			if titleLbl then
				titleLbl.Text = sk.name
			else
				btn.Text = sk.name
			end
			if iconLbl then
				iconLbl.Text = SKILL_EMBLEMS[skillId] or "⚔️"
			end
			if mpLbl then
				mpLbl.Text = tostring(sk.mp)
				mpLbl.Visible = true
			end
			local ov = btn:FindFirstChild("CooldownOverlay") :: Frame?
			if ov then
				skillCooldownOverlays[skillId] = ov
			end
			local tl = btn:FindFirstChild("CooldownTimer") :: TextLabel?
			if tl then
				skillCooldownTimers[skillId] = tl
			end
		else
			if titleLbl then
				titleLbl.Text = if i == 4 then "Lv.15" else "—"
			else
				btn.Text = if i == 4 then "Lv.15" else "—"
			end
			if iconLbl then
				iconLbl.Text = if i == 4 then "🔒" else "—"
			end
			if mpLbl then
				mpLbl.Text = ""
				mpLbl.Visible = false
			end
		end
	end
end

local function refreshHUD()
	if not profile or not derived then
		return
	end
	local cls = ClassData.CLASSES[profile.classId] or ClassData.CLASSES.knight
	if classBadgeLbl then
		local subTag = if profile.subclassId and ClassData.AWAKENINGS[profile.subclassId]
			then " • " .. ClassData.AWAKENINGS[profile.subclassId].name
			else ""
		classBadgeLbl.Text = string.format("[Lv.%d] %s%s", profile.level, cls.name, subTag)
	end

	local expNeed = GameConfig.expToNext(profile.level)
	local expRatio = math.clamp((profile.exp or 0) / math.max(1, expNeed), 0, 1)
	if expFill then
		TweenService:Create(expFill, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.fromScale(expRatio, 1),
		}):Play()
	end
	if expTxt then
		expTxt.Text = string.format("EXP %d / %d (%d%%)", profile.exp or 0, expNeed, math.round(expRatio * 100))
	end

	if goldPillLbl then
		goldPillLbl.Text = string.format("🪙 %d", profile.gold or 0)
	end
	if shardPillLbl then
		shardPillLbl.Text = string.format("💎 %d", profile.shards or 0)
	end
	if cpPillLbl then
		cpPillLbl.Text = string.format("⚡ %d", derived.cp or 0)
	end

	-- Quest tracker card
	if profile.activeQuest then
		local qDef = QuestDatabase.getMainQuestById(profile.activeQuest.id)
		if qDef then
			questTitleLbl.Text = "📜 " .. qDef.title
			local lines = {}
			local doneSum, totalSum = 0, 0
			for idx, g in ipairs(qDef.goals) do
				local cur = math.min(g.count, (profile.activeQuest.counts and profile.activeQuest.counts[idx]) or 0)
				doneSum += cur
				totalSum += g.count
				local labelName = g.target:gsub("^%l", string.upper)
				table.insert(lines, string.format("Defeat %s: %d / %d", labelName, cur, g.count))
			end
			questGoalLbl.Text = table.concat(lines, " • ")
			if questProgFill then
				TweenService:Create(questProgFill, TweenInfo.new(0.2), {
					Size = UDim2.fromScale(math.clamp(doneSum / math.max(1, totalSum), 0, 1), 1),
				}):Play()
			end
		end
	else
		questTitleLbl.Text = "📜 Quests Complete"
		questGoalLbl.Text = "Hunt bosses & forge +10!"
		if questProgFill then
			questProgFill.Size = UDim2.fromScale(1, 1)
		end
	end

	if potionBtnRef then
		local cnt = profile.potions or 0
		local stackLbl = potionBtnRef:FindFirstChild("StackBadge") :: TextLabel?
		if stackLbl then
			stackLbl.Text = string.format("x%d", cnt)
		else
			potionBtnRef.Text = string.format("POT\n(x%d)", cnt)
		end
	end

	refreshSkillBarLabels()
end

local function makeRow(height: number, borderColor: Color3?, rarityId: string?): Frame
	local f = Instance.new("Frame")
	f.Size = UDim2.new(1, -12, 0, height)
	local gradSet = if rarityId then RARITY_CARD_GRADIENTS[rarityId] else nil
	f.BackgroundColor3 = if gradSet then gradSet.top else Color3.fromRGB(22, 27, 42)
	f.BorderSizePixel = 0
	f.Parent = modalScroll
	UIFactory.addCorner(f, 8)
	UIFactory.addGradient(
		f,
		if gradSet then gradSet.top else Color3.fromRGB(30, 37, 56),
		if gradSet then gradSet.bot else Color3.fromRGB(14, 18, 28),
		90
	)
	UIFactory.addStroke(f, borderColor or Color3.fromRGB(88, 96, 122), 1.4, 0.08)
	return f
end

local function updateModalTabHighlight()
	for id, btn in pairs(modalTabs) do
		local st = btn:FindFirstChildOfClass("UIStroke")
		if id == activeModal then
			btn.TextColor3 = P.BrightGold
			btn:SetAttribute("RestBorderColor", P.BrightGold)
			if st then
				st.Color = P.BrightGold
				st.Thickness = 2
			end
		else
			btn.TextColor3 = Color3.fromRGB(185, 192, 210)
			btn:SetAttribute("RestBorderColor", Color3.fromRGB(96, 86, 62))
			if st then
				st.Color = Color3.fromRGB(96, 86, 62)
				st.Thickness = 1.2
			end
		end
	end
end

local function renderModalContent()
	clearChildren(modalScroll)
	updateModalTabHighlight()
	if not activeModal then
		return
	end
	if not profile or not derived then
		modalTitleLbl.Text = "Sunhaven Chronicles"
		local loadingRow = makeRow(60, P.SunGold)
		UIFactory.label(loadingRow, {
			Position = UDim2.new(0, 12, 0, 4),
			Size = UDim2.new(1, -24, 1, -8),
			XAlign = Enum.TextXAlignment.Center,
			Text = "Syncing player profile...",
			Color = P.BrightGold,
			TextSize = 14,
		})
		return
	end

	if activeModal == "class" then
		modalTitleLbl.Text = "⚔️  Class & Awakening"
		for _, cid in ipairs(ClassData.CLASS_ORDER) do
			local cls = ClassData.CLASSES[cid]
			local isActive = profile.classId == cid
			local row = makeRow(66, if isActive then P.BrightGold else cls.color)
			UIFactory.label(row, {
				Position = UDim2.new(0, 14, 0, 8),
				Size = UDim2.new(0.66, 0, 0, 22),
				Text = cls.name .. (if isActive then "  ★ ACTIVE" else ""),
				Color = if isActive then P.BrightGold else P.Cream,
				TextSize = 14,
			})
			UIFactory.label(row, {
				Position = UDim2.new(0, 14, 0, 32),
				Size = UDim2.new(0.68, 0, 0, 22),
				Text = cls.role,
				Color = Color3.fromRGB(185, 192, 208),
				Font = Enum.Font.Gotham,
				TextSize = 12,
			})
			local btn = UIFactory.button(row, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.fromOffset(108, 34),
				Text = if isActive then "Selected" else "Select",
				TextSize = 12,
				Color = if isActive then Color3.fromRGB(48, 86, 52) else Color3.fromRGB(36, 46, 72),
			})
			btn.Activated:Connect(function()
				invokeAction("selectClass", cid)
			end)
		end

		local curCls = ClassData.CLASSES[profile.classId]
		if curCls and curCls.awakenings then
			UIFactory.label(modalScroll, {
				Size = UDim2.new(1, -12, 0, 26),
				Text = string.format("Lv.%d Awakening Subclasses (%s)", GameConfig.AWAKENING_LEVEL, if profile.level >= GameConfig.AWAKENING_LEVEL then "UNLOCKED" else "LOCKED"),
				Color = P.BrightGold,
				TextSize = 13,
			})
			for _, subId in ipairs(curCls.awakenings) do
				local awk = ClassData.AWAKENINGS[subId]
				if awk then
					local row = makeRow(72, awk.color)
					UIFactory.label(row, {
						Position = UDim2.new(0, 14, 0, 8),
						Size = UDim2.new(0.68, 0, 0, 22),
						Text = awk.name .. (if profile.subclassId == subId then "  ★ ACTIVE" else ""),
						Color = awk.color,
						TextSize = 14,
					})
					UIFactory.label(row, {
						Position = UDim2.new(0, 14, 0, 32),
						Size = UDim2.new(0.7, 0, 0, 32),
						Text = awk.passive,
						Color = P.Cream,
						Font = Enum.Font.Gotham,
						TextSize = 12,
						Wrapped = true,
					})
					local btn = UIFactory.button(row, {
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.new(1, -12, 0.5, 0),
						Size = UDim2.fromOffset(108, 34),
						TextSize = 12,
						Text = if profile.level < GameConfig.AWAKENING_LEVEL then "Lv.15" elseif profile.subclassId == subId then "Active" else "Awaken",
					})
					btn.Activated:Connect(function()
						invokeAction("selectAwakening", subId)
					end)
				end
			end
		end

	elseif activeModal == "stats" then
		modalTitleLbl.Text = string.format("📊  Stats & Skills  (SP: %d  |  SKP: %d)", profile.statPoints or 0, profile.skillPoints or 0)
		for _, statKey in ipairs(GameConfig.STAT_ORDER) do
			local info = GameConfig.STAT_INFO[statKey]
			local row = makeRow(52, ANTIQUE_GOLD)
			local totalVal = derived.stats and derived.stats[statKey] or 0
			UIFactory.label(row, {
				Position = UDim2.new(0, 14, 0, 6),
				Size = UDim2.new(0.7, 0, 0, 20),
				Text = string.format("%s: %d", info.label, totalVal),
				Color = P.BrightGold,
				TextSize = 14,
			})
			UIFactory.label(row, {
				Position = UDim2.new(0, 14, 0, 26),
				Size = UDim2.new(0.72, 0, 0, 18),
				Text = info.desc,
				Color = Color3.fromRGB(185, 192, 208),
				Font = Enum.Font.Gotham,
				TextSize = 11,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			local plusBtn = UIFactory.button(row, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.fromOffset(72, 32),
				Text = "+1",
				TextSize = 13,
				Color = Color3.fromRGB(142, 102, 34),
			})
			plusBtn.Activated:Connect(function()
				invokeAction("allocateStat", statKey)
			end)
		end

		local cls = ClassData.CLASSES[profile.classId]
		if cls then
			for _, skId in ipairs(cls.skills) do
				local sk = ClassData.SKILLS[skId]
				if sk then
					local curLv = (profile.skillLevels and profile.skillLevels[skId]) or 0
					local row = makeRow(58)
					UIFactory.label(row, {
						Position = UDim2.new(0, 14, 0, 6),
						Size = UDim2.new(0.68, 0, 0, 22),
						Text = string.format("%s %s  (Lv.%d/%d)", SKILL_EMBLEMS[skId] or "⚔️", sk.name, curLv, GameConfig.MAX_SKILL_RANK),
						Color = P.Cream,
						TextSize = 13,
					})
					UIFactory.label(row, {
						Position = UDim2.new(0, 14, 0, 29),
						Size = UDim2.new(0.72, 0, 0, 20),
						Text = string.format("MP %d • CD %.1fs • %s", sk.mp, sk.cd, sk.desc),
						Color = Color3.fromRGB(180, 186, 198),
						Font = Enum.Font.Gotham,
						TextSize = 11,
						TextTruncate = Enum.TextTruncate.AtEnd,
					})
					local upBtn = UIFactory.button(row, {
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.new(1, -12, 0.5, 0),
						Size = UDim2.fromOffset(92, 32),
						TextSize = 12,
						Text = if curLv >= GameConfig.MAX_SKILL_RANK then "MAX" else "Upgrade",
					})
					upBtn.Activated:Connect(function()
						invokeAction("upgradeSkill", skId)
					end)
				end
			end
		end

	elseif activeModal == "bag" then
		modalTitleLbl.Text = string.format("🎒  Inventory & Gear  (%d/%d)", #(profile.inventory or {}), GameConfig.INV_MAX)
		local sellRow = makeRow(46)
		local sellBtn = UIFactory.button(sellRow, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(0.95, 0, 0, 32),
			Text = "Sell All Common Gear",
			TextSize = 12,
			Color = Color3.fromRGB(108, 46, 34),
		})
		sellBtn.Activated:Connect(function()
			invokeAction("sellCommon")
		end)

		for _, slot in ipairs({ "weapon", "armor", "ring" }) do
			local eq = profile.equipment and profile.equipment[slot]
			local rar = if eq then (GameConfig.RARITIES[eq.rarity] or GameConfig.RARITIES.common) else nil
			local row = makeRow(54, if rar then rar.color else nil, if eq then eq.rarity else "common")
			local traitTxt = if eq and eq.trait and ItemDatabase.ENCHANT_TRAITS[eq.trait]
				then " • " .. ItemDatabase.ENCHANT_TRAITS[eq.trait].name
				else ""
			local label = if eq
				then string.format("[%s] %s%s%s", string.upper(slot), eq.name, if (eq.forge or 0) > 0 then " +" .. eq.forge else "", traitTxt)
				else string.format("[%s] Empty", string.upper(slot))
			UIFactory.label(row, {
				Position = UDim2.new(0, 14, 0, 4),
				Size = UDim2.new(1, -28, 1, -8),
				Text = label,
				Color = if rar then rar.color else Color3.fromRGB(140, 146, 160),
				TextSize = 13,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
		end

		for _, it in ipairs(profile.inventory or {}) do
			local rar = GameConfig.RARITIES[it.rarity] or GameConfig.RARITIES.common
			local row = makeRow(54, rar.color, it.rarity)
			UIFactory.label(row, {
				Position = UDim2.new(0, 14, 0, 4),
				Size = UDim2.new(0.7, 0, 1, -8),
				Text = string.format("%s [%s] (%s)", it.name, string.upper(it.rarity), string.upper(it.slot)),
				Color = rar.color,
				TextSize = 13,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			local eqBtn = UIFactory.button(row, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.fromOffset(92, 32),
				Text = "Equip",
				TextSize = 12,
			})
			eqBtn.Activated:Connect(function()
				invokeAction("equipItem", it.uid)
			end)
		end

	elseif activeModal == "forge" then
		modalTitleLbl.Text = "🔨  Blacksmith Gorin — Forge & Enchant"
		local wep = profile.equipment and profile.equipment.weapon
		if wep then
			local cur = wep.forge or 0
			local cost = GameConfig.forgeCost(cur)
			local rar = GameConfig.RARITIES[wep.rarity] or GameConfig.RARITIES.common

			local anvilCard = makeRow(120, rar.color, wep.rarity)
			UIFactory.label(anvilCard, {
				Position = UDim2.new(0, 14, 0, 10),
				Size = UDim2.new(1, -28, 0, 22),
				XAlign = Enum.TextXAlignment.Center,
				Text = "⚒ MASTERWORK ANVIL ⚒",
				Color = P.BrightGold,
				TextSize = 14,
			})
			UIFactory.label(anvilCard, {
				Position = UDim2.new(0, 14, 0, 40),
				Size = UDim2.new(1, -28, 0, 28),
				XAlign = Enum.TextXAlignment.Center,
				Text = string.format("%s   +%d  →  +%d", wep.name, cur, math.min(GameConfig.FORGE_MAX, cur + 1)),
				Color = rar.color,
				TextSize = 16,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			UIFactory.label(anvilCard, {
				Position = UDim2.new(0, 14, 0, 76),
				Size = UDim2.new(1, -28, 0, 26),
				XAlign = Enum.TextXAlignment.Center,
				Text = if cur >= GameConfig.FORGE_MAX
					then "MAX FORGE REACHED (+10)!"
					else string.format("Success Rate: %d%%   |   🪙 %d Gold  •  💎 %d Shards", math.round(cost.rate * 100), cost.gold, cost.shards),
				Color = P.Cream,
				Font = Enum.Font.Gotham,
				TextSize = 12,
			})

			local forgeBtn = UIFactory.button(makeRow(56, Color3.fromRGB(255, 174, 72)), {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.new(0.94, 0, 0, 40),
				Text = if cur >= GameConfig.FORGE_MAX then "MAXED" else "FORGE WEAPON (+1)",
				TextSize = 14,
				Color = Color3.fromRGB(168, 92, 26),
			})
			forgeBtn.Activated:Connect(function()
				local res = invokeAction("forge")
				if type(res) == "table" and res.ok then
					VFXController.playSound(if res.success then "forgeOk" else "forgeFail")
				end
			end)

			local tDef = wep.trait and ItemDatabase.ENCHANT_TRAITS[wep.trait]
			local traitRow = makeRow(72, Color3.fromRGB(185, 103, 255), if tDef then tDef.rarity else "epic")
			UIFactory.label(traitRow, {
				Position = UDim2.new(0, 14, 0, 10),
				Size = UDim2.new(0.65, 0, 0, 22),
				Text = "Enchant Trait: " .. (if tDef then tDef.name else "None"),
				Color = Color3.fromRGB(215, 165, 255),
				TextSize = 14,
			})
			UIFactory.label(traitRow, {
				Position = UDim2.new(0, 14, 0, 36),
				Size = UDim2.new(0.65, 0, 0, 24),
				Text = if tDef then tDef.desc else string.format("Cost: %d Gold, %d Shards", GameConfig.TRAIT_REROLL_COST.gold, GameConfig.TRAIT_REROLL_COST.shards),
				Color = P.Cream,
				Font = Enum.Font.Gotham,
				TextSize = 12,
			})
			local rerollBtn = UIFactory.button(traitRow, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.fromOffset(120, 36),
				Text = "Reroll Trait",
				TextSize = 12,
				Color = Color3.fromRGB(88, 48, 138),
			})
			rerollBtn.Activated:Connect(function()
				invokeAction("rerollTrait")
			end)
		end

	elseif activeModal == "pets" then
		modalTitleLbl.Text = "🐾  Aether Spirit Pets"
		for _, petId in ipairs(ItemDatabase.PET_ORDER) do
			local pet = ItemDatabase.PETS[petId]
			local unlocked = table.find(profile.unlockedPets or {}, petId) ~= nil
			local equipped = profile.equippedPet == petId
			local row = makeRow(60, pet.color, pet.rarity)
			UIFactory.label(row, {
				Position = UDim2.new(0, 14, 0, 8),
				Size = UDim2.new(0.68, 0, 0, 22),
				Text = pet.name .. (if equipped then "  ★ EQUIPPED" else ""),
				Color = pet.color,
				TextSize = 14,
			})
			UIFactory.label(row, {
				Position = UDim2.new(0, 14, 0, 32),
				Size = UDim2.new(0.68, 0, 0, 20),
				Text = pet.desc,
				Color = P.Cream,
				Font = Enum.Font.Gotham,
				TextSize = 12,
			})
			local btn = UIFactory.button(row, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.fromOffset(100, 34),
				TextSize = 12,
				Text = if not unlocked then "Locked" elseif equipped then "Unequip" else "Equip",
			})
			btn.Activated:Connect(function()
				if unlocked then
					invokeAction("equipPet", if equipped then nil else petId)
				end
			end)
		end

	elseif activeModal == "warp" then
		modalTitleLbl.Text = "🌀  Zone Warp Portals"
		for _, zid in ipairs({ "town", "meadow", "ruins", "spire" }) do
			local z = GameConfig.ZONES[zid]
			local unlocked = zid == "town" or table.find(profile.unlockedZones or {}, zid) ~= nil
			local row = makeRow(58, if unlocked then ANTIQUE_GOLD else Color3.fromRGB(90, 96, 112))
			UIFactory.label(row, {
				Position = UDim2.new(0, 14, 0, 8),
				Size = UDim2.new(0.65, 0, 0, 22),
				Text = z.name .. (if unlocked then "" else "  [LOCKED]"),
				Color = if unlocked then P.BrightGold else Color3.fromRGB(140, 146, 162),
				TextSize = 14,
			})
			UIFactory.label(row, {
				Position = UDim2.new(0, 14, 0, 31),
				Size = UDim2.new(0.65, 0, 0, 20),
				Text = if z.safe then "Safe Town Hub" else string.format("Recommended Lv.%d", z.rec),
				Color = P.Cream,
				Font = Enum.Font.Gotham,
				TextSize = 12,
			})
			local btn = UIFactory.button(row, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.fromOffset(100, 34),
				TextSize = 12,
				Text = if unlocked then "Warp" else "Locked",
			})
			btn.Activated:Connect(function()
				if remotesRef then
					local ev = remotesRef:FindFirstChild("RequestWarp") :: RemoteEvent?
					if ev then
						ev:FireServer(zid)
					end
				end
				UIController.closeModal()
			end)
		end

	elseif activeModal == "quest" then
		modalTitleLbl.Text = "📜  Quests & Zone Bounties"
		if profile.activeQuest then
			local qDef = QuestDatabase.getMainQuestById(profile.activeQuest.id)
			if qDef then
				local row = makeRow(104, ANTIQUE_GOLD)
				UIFactory.label(row, {
					Position = UDim2.new(0, 14, 0, 8),
					Size = UDim2.new(0.68, 0, 0, 22),
					Text = "[MAIN] " .. qDef.title,
					Color = P.BrightGold,
					TextSize = 14,
				})
				local goalLines = { qDef.desc }
				local allDone = true
				for idx, g in ipairs(qDef.goals) do
					local cur = math.min(g.count, (profile.activeQuest.counts and profile.activeQuest.counts[idx]) or 0)
					if cur < g.count then
						allDone = false
					end
					table.insert(goalLines, string.format("• %s: %d / %d", g.target, cur, g.count))
				end
				UIFactory.label(row, {
					Position = UDim2.new(0, 14, 0, 32),
					Size = UDim2.new(0.68, 0, 0, 64),
					Text = table.concat(goalLines, "\n"),
					Color = P.Cream,
					Font = Enum.Font.Gotham,
					TextSize = 12,
					Wrapped = true,
				})
				local btn = UIFactory.button(row, {
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -12, 0.5, 0),
					Size = UDim2.fromOffset(108, 36),
					TextSize = 12,
					Text = if allDone then "Turn In!" else "In Progress",
					Color = if allDone then Color3.fromRGB(54, 140, 84) else Color3.fromRGB(36, 42, 62),
				})
				btn.Activated:Connect(function()
					invokeAction("turnInQuest")
				end)
			end
		end

		local bountyDef = QuestDatabase.getZoneBounty(profile.zone or "meadow", profile.level or 1)
		local bRow = makeRow(72, Color3.fromRGB(76, 209, 124), "uncommon")
		UIFactory.label(bRow, {
			Position = UDim2.new(0, 14, 0, 8),
			Size = UDim2.new(1, -28, 0, 22),
			Text = "[BOUNTY] " .. bountyDef.title,
			Color = Color3.fromRGB(76, 209, 124),
			TextSize = 13,
		})
		UIFactory.label(bRow, {
			Position = UDim2.new(0, 14, 0, 32),
			Size = UDim2.new(1, -28, 0, 32),
			Text = string.format("%s  •  Reward: %d EXP, %d Gold, %d Shards", bountyDef.desc, bountyDef.reward.exp, bountyDef.reward.gold, bountyDef.reward.shards),
			Color = P.Cream,
			Font = Enum.Font.Gotham,
			TextSize = 12,
			Wrapped = true,
		})
	end
end

function UIController.openModal(name: string)
	local wasHidden = not modalOverlay.Visible
	activeModal = name
	modalBackdrop.Visible = true
	modalOverlay.Visible = true
	if wasHidden and modalScale then
		modalScale.Scale = 0.92
		TweenService:Create(modalScale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Scale = 1.0,
		}):Play()
	end
	renderModalContent()
end

function UIController.closeModal()
	activeModal = nil
	modalBackdrop.Visible = false
	modalOverlay.Visible = false
end

function UIController.isModalOpen(): boolean
	return activeModal ~= nil
end

function UIController.toggleModal(name: string)
	if activeModal == name then
		UIController.closeModal()
	else
		UIController.openModal(name)
	end
end

function UIController.openNpcUI(npcId: string)
	if npcId == "gorin" then
		UIController.openModal("forge")
	elseif npcId == "mira" then
		UIController.openModal("bag")
	elseif npcId == "elara" then
		UIController.openModal("pets")
	elseif npcId == "valeria" then
		UIController.openModal("class")
	end
end

function UIController.setProfile(newProfile: any, newDerived: any)
	profile = newProfile
	derived = newDerived
	refreshHUD()
	if activeModal then
		renderModalContent()
	end
end

local function makeActionSlot(
	parent: Instance,
	keyText: string,
	defaultIcon: string,
	defaultTitle: string,
	kind: string
): TextButton
	local isFlask = kind == "flask"
	local isDash = kind == "dash"
	local isUlt = kind == "ult"

	local baseColor = if isFlask
		then Color3.fromRGB(78, 22, 32)
		elseif isUlt then Color3.fromRGB(54, 28, 82)
		elseif isDash then Color3.fromRGB(26, 46, 58)
		else Color3.fromRGB(26, 32, 50)

	local borderCol = if isFlask
		then Color3.fromRGB(224, 86, 92)
		elseif isUlt then Color3.fromRGB(190, 118, 255)
		else ANTIQUE_GOLD

	local b = UIFactory.button(parent, {
		Size = UDim2.fromOffset(62, 62),
		Text = "",
		Color = baseColor,
		BorderColor = borderCol,
		BorderThickness = if isUlt then 2.0 else 1.6,
		Radius = 8,
	})
	b:SetAttribute("RestBorderColor", borderCol)

	-- Top-left sleek keybind badge (20x16px)
	local pill = Instance.new("Frame")
	pill.Name = "KeyBadge"
	pill.Size = UDim2.fromOffset(20, 16)
	pill.Position = UDim2.fromOffset(3, 3)
	pill.BackgroundColor3 = Color3.fromRGB(12, 14, 22)
	pill.BorderSizePixel = 0
	pill.ZIndex = 4
	pill.Parent = b
	UIFactory.addCorner(pill, 4)
	UIFactory.addStroke(pill, ANTIQUE_GOLD, 1, 0.15)
	UIFactory.label(pill, {
		Size = UDim2.fromScale(1, 1),
		XAlign = Enum.TextXAlignment.Center,
		Text = keyText,
		Color = P.BrightGold,
		TextSize = 10,
		TextScaled = false,
		ZIndex = 5,
	})

	-- Top-right MP cost pill (hidden unless skill has MP cost)
	local mp = UIFactory.label(b, {
		Name = "MpTag",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -3, 0, 3),
		Size = UDim2.fromOffset(24, 14),
		XAlign = Enum.TextXAlignment.Right,
		Text = "",
		Color = Color3.fromRGB(115, 198, 255),
		TextSize = 9,
		TextScaled = false,
		Stroke = true,
		ZIndex = 4,
	})
	mp.Visible = false

	-- Center stylized emblem icon
	UIFactory.label(b, {
		Name = "SlotIcon",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.44, 0),
		Size = UDim2.fromOffset(36, 26),
		XAlign = Enum.TextXAlignment.Center,
		Text = defaultIcon,
		TextSize = 20,
		TextScaled = false,
		ZIndex = 3,
	})

	-- Compact non-stretched skill name at bottom
	UIFactory.label(b, {
		Name = "SlotTitle",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -3),
		Size = UDim2.new(1, -4, 0, 14),
		XAlign = Enum.TextXAlignment.Center,
		Text = defaultTitle,
		Color = P.Cream,
		TextSize = 10,
		TextScaled = false,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Stroke = true,
		ZIndex = 3,
	})

	-- Flask stack badge at bottom-right
	if isFlask then
		local stack = UIFactory.label(b, {
			Name = "StackBadge",
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -3, 1, -15),
			Size = UDim2.fromOffset(26, 14),
			XAlign = Enum.TextXAlignment.Right,
			Text = "x3",
			Color = Color3.fromRGB(255, 224, 138),
			TextSize = 10,
			TextScaled = false,
			Stroke = true,
			ZIndex = 5,
		})
		stack.Font = Enum.Font.GothamBold
	end

	-- Dark vertical CooldownOverlay + live countdown timer
	local ov = Instance.new("Frame")
	ov.Name = "CooldownOverlay"
	ov.AnchorPoint = Vector2.new(0, 1)
	ov.Position = UDim2.fromScale(0, 1)
	ov.Size = UDim2.fromScale(1, 0)
	ov.BackgroundColor3 = Color3.new(0, 0, 0)
	ov.BackgroundTransparency = 0.42
	ov.BorderSizePixel = 0
	ov.Visible = false
	ov.ZIndex = 6
	ov.Parent = b
	UIFactory.addCorner(ov, 8)

	local cdTimer = UIFactory.label(b, {
		Name = "CooldownTimer",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -4, 0, 22),
		XAlign = Enum.TextXAlignment.Center,
		Text = "",
		Color = Color3.fromRGB(255, 238, 190),
		TextSize = 13,
		TextScaled = false,
		Stroke = true,
		ZIndex = 7,
	})
	cdTimer.Visible = false

	return b
end

function UIController.init(remotes: Folder, combatController: any)
	remotesRef = remotes
	combatRef = combatController

	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local old = playerGui:FindFirstChild("SunhavenHUD")
	if old then
		old:Destroy()
	end

	screenGui = Instance.new("ScreenGui")
	screenGui.Name = "SunhavenHUD"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = true
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = playerGui

	local uiScale = Instance.new("UIScale")
	uiScale.Scale = if UserInputService.TouchEnabled then 0.88 else 1.0
	uiScale.Parent = screenGui

	-- 1. Top-Center Zone Pill (220x30px at Y = 10) & Boss Health/Stagger Bar (480x68px)
	local zonePanel = UIFactory.panel(screenGui, {
		Name = "ZonePanel",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 10),
		Size = UDim2.fromOffset(220, 30),
		Transparency = 0.2,
		Radius = 15,
	})
	zoneLbl = UIFactory.label(zonePanel, {
		Size = UDim2.fromScale(1, 1),
		XAlign = Enum.TextXAlignment.Center,
		Text = "❖ Sunhaven Plaza ❖",
		Color = P.BrightGold,
		Font = Enum.Font.Fantasy,
		TextSize = 14,
		TextScaled = false,
		Stroke = true,
	})

	bossFrame = UIFactory.panel(screenGui, {
		Name = "BossHUD",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 48),
		Size = UDim2.fromOffset(480, 68),
		Visible = false,
		BorderThickness = 2,
	})
	bossNameLbl = UIFactory.label(bossFrame, {
		Position = UDim2.new(0, 14, 0, 5),
		Size = UDim2.new(1, -28, 0, 20),
		XAlign = Enum.TextXAlignment.Center,
		Text = "Boss",
		Color = P.BrightGold,
		TextSize = 14,
		TextScaled = false,
		Stroke = true,
	})
	local _, bhf = UIFactory.bar(bossFrame, "BossHp", UDim2.new(0, 14, 0, 28), UDim2.new(1, -28, 0, 18), Color3.fromRGB(225, 42, 56), Color3.fromRGB(108, 14, 24), 11)
	bossHpFill = bhf
	local _, bsf = UIFactory.bar(bossFrame, "BossStagger", UDim2.new(0, 14, 0, 50), UDim2.new(1, -28, 0, 10), Color3.fromRGB(255, 220, 72), Color3.fromRGB(196, 134, 18), 9)
	bossStaggerFill = bsf

	-- 2. Top-Right Compact 38x38 RPG Icon Toolbar with Corner Keybinds & Hover Tooltips
	local nav = Instance.new("Frame")
	nav.Name = "NavBar"
	nav.AnchorPoint = Vector2.new(1, 0)
	nav.Position = UDim2.new(1, -14, 0, 12)
	nav.Size = UDim2.fromOffset(308, 40)
	nav.BackgroundTransparency = 1
	nav.Parent = screenGui

	local navLayout = Instance.new("UIListLayout", nav)
	navLayout.FillDirection = Enum.FillDirection.Horizontal
	navLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	navLayout.Padding = UDim.new(0, 6)

	local tooltipFrame = UIFactory.panel(screenGui, {
		Name = "ToolbarTooltip",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 56),
		Size = UDim2.fromOffset(118, 24),
		Visible = false,
		Radius = 6,
		BorderThickness = 1.2,
		ZIndex = 20,
	})
	local tooltipLbl = UIFactory.label(tooltipFrame, {
		Size = UDim2.fromScale(1, 1),
		XAlign = Enum.TextXAlignment.Center,
		Text = "",
		Color = P.BrightGold,
		TextSize = 11,
		TextScaled = false,
		ZIndex = 21,
	})

	local navDefs = {
		{ id = "class", icon = "⚔️", key = "", tip = "Class" },
		{ id = "stats", icon = "📊", key = "C", tip = "Stats [C]" },
		{ id = "bag", icon = "🎒", key = "I", tip = "Bag [I]" },
		{ id = "forge", icon = "🔨", key = "K", tip = "Forge [K]" },
		{ id = "quest", icon = "📜", key = "J", tip = "Quests [J]" },
		{ id = "pets", icon = "🐾", key = "P", tip = "Pets [P]" },
		{ id = "warp", icon = "🌀", key = "M", tip = "Warp [M]" },
	}
	for _, nd in ipairs(navDefs) do
		local b = UIFactory.button(nav, {
			Size = UDim2.fromOffset(38, 38),
			Text = nd.icon,
			TextSize = 18,
			TextScaled = false,
			Radius = 8,
		})
		if nd.key ~= "" then
			local keyTag = Instance.new("Frame")
			keyTag.AnchorPoint = Vector2.new(1, 1)
			keyTag.Position = UDim2.new(1, 2, 1, 2)
			keyTag.Size = UDim2.fromOffset(14, 14)
			keyTag.BackgroundColor3 = Color3.fromRGB(12, 14, 22)
			keyTag.BorderSizePixel = 0
			keyTag.ZIndex = 4
			keyTag.Parent = b
			UIFactory.addCorner(keyTag, 4)
			UIFactory.addStroke(keyTag, ANTIQUE_GOLD, 1, 0.2)
			UIFactory.label(keyTag, {
				Size = UDim2.fromScale(1, 1),
				XAlign = Enum.TextXAlignment.Center,
				Text = nd.key,
				Color = P.BrightGold,
				TextSize = 9,
				TextScaled = false,
				ZIndex = 5,
			})
		end
		b.MouseEnter:Connect(function()
			tooltipLbl.Text = nd.tip
			tooltipFrame.Visible = true
		end)
		b.MouseLeave:Connect(function()
			tooltipFrame.Visible = false
		end)
		b.Activated:Connect(function()
			UIController.toggleModal(nd.id)
		end)
	end

	-- Compact Quest Tracker (230x68px below toolbar)
	local questCard = UIFactory.panel(screenGui, {
		Name = "QuestTracker",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 60),
		Size = UDim2.fromOffset(230, 68),
		Transparency = 0.22,
		Radius = 8,
	})
	questTitleLbl = UIFactory.label(questCard, {
		Position = UDim2.new(0, 10, 0, 7),
		Size = UDim2.new(1, -20, 0, 18),
		Text = "📜 Slime Invasion",
		Color = P.BrightGold,
		TextSize = 13,
		TextScaled = false,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	questGoalLbl = UIFactory.label(questCard, {
		Position = UDim2.new(0, 10, 0, 28),
		Size = UDim2.new(1, -20, 0, 18),
		Text = "Defeat Slimes: 0 / 8",
		Color = P.Cream,
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextScaled = false,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local _, qpf = UIFactory.bar(questCard, "QuestProgress", UDim2.new(0, 10, 1, -14), UDim2.new(1, -20, 0, 6), Color3.fromRGB(76, 209, 124), Color3.fromRGB(214, 168, 76), 8)
	questProgFill = qpf
	questProgFill.Size = UDim2.fromScale(0, 1)

	local questClick = Instance.new("TextButton")
	questClick.Size = UDim2.fromScale(1, 1)
	questClick.BackgroundTransparency = 1
	questClick.Text = ""
	questClick.ZIndex = 4
	questClick.Parent = questCard
	questClick.Activated:Connect(function()
		UIController.toggleModal("quest")
	end)

	-- 3. Bottom Action Dock (PoE Dual-Globe Layout for PC, Radial Touch Cluster for Mobile)
	if UserInputService.TouchEnabled then
		local cluster = Instance.new("Frame")
		cluster.Name = "TouchCluster"
		cluster.AnchorPoint = Vector2.new(1, 1)
		cluster.Position = UDim2.new(1, -18, 1, -18)
		cluster.Size = UDim2.fromOffset(210, 210)
		cluster.BackgroundTransparency = 1
		cluster.Parent = screenGui

		local atkBtn = UIFactory.button(cluster, {
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.fromScale(1, 1),
			Size = UDim2.fromOffset(88, 88),
			Radius = 44,
			Text = "ATK",
			TextSize = 18,
			Color = Color3.fromRGB(168, 112, 30),
		})
		atkBtn.Activated:Connect(function()
			combatRef.basicAttack()
		end)

		local positions = {
			UDim2.new(0, 18, 1, -18),
			UDim2.new(0, 32, 0, 38),
			UDim2.new(1, -78, 0, 12),
		}
		for i = 1, 3 do
			local sb = UIFactory.button(cluster, {
				Position = positions[i],
				Size = UDim2.fromOffset(58, 58),
				Radius = 29,
				Text = "S" .. i,
				TextSize = 14,
			})
			sb.Activated:Connect(function()
				combatRef.castSkillSlot(i)
			end)
			skillButtons[i] = sb
		end

		local dashBtn = UIFactory.button(cluster, {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, -68, 1, -18),
			Size = UDim2.fromOffset(58, 58),
			Radius = 29,
			Text = "DASH",
			TextSize = 12,
		})
		dashBtn.Activated:Connect(function()
			combatRef.dash()
		end)

		local potBtn = UIFactory.button(cluster, {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, -68, 1, -86),
			Size = UDim2.fromOffset(58, 58),
			Radius = 29,
			Text = "POT\n(x3)",
			TextSize = 11,
			Color = Color3.fromRGB(128, 36, 44),
		})
		potBtn.Activated:Connect(function()
			combatRef.usePotion()
		end)
		potionBtnRef = potBtn

		-- Compact top-left HP/MP fallback on mobile
		local mHud = UIFactory.panel(screenGui, { Name = "MobileHUD", Position = UDim2.new(0, 12, 0, 52), Size = UDim2.fromOffset(224, 98) })
		classBadgeLbl = UIFactory.label(mHud, {
			Position = UDim2.new(0, 8, 0, 5),
			Size = UDim2.new(1, -16, 0, 18),
			Text = "[Lv.1] Hero",
			Color = P.BrightGold,
			TextSize = 12,
		})
		local _, hf, ht = UIFactory.bar(mHud, "Hp", UDim2.new(0, 8, 0, 27), UDim2.new(1, -16, 0, 18), Color3.fromRGB(235, 48, 62), Color3.fromRGB(105, 12, 22), 11)
		hpFill, hpTxt = hf, ht
		local _, mf, mt = UIFactory.bar(mHud, "Mp", UDim2.new(0, 8, 0, 49), UDim2.new(1, -16, 0, 16), Color3.fromRGB(70, 175, 255), Color3.fromRGB(20, 52, 140), 10)
		mpFill, mpTxt = mf, mt
		local _, ef, et = UIFactory.bar(mHud, "Exp", UDim2.new(0, 8, 0, 70), UDim2.new(1, -16, 0, 14), Color3.fromRGB(255, 224, 96), Color3.fromRGB(184, 126, 26), 9)
		expFill, expTxt = ef, et
	else
		local dock = Instance.new("Frame")
		dock.Name = "ActionDock"
		dock.AnchorPoint = Vector2.new(0.5, 1)
		dock.Position = UDim2.new(0.5, 0, 1, -10)
		dock.Size = UDim2.fromOffset(680, 112)
		dock.BackgroundTransparency = 1
		dock.Parent = screenGui

		-- Left Crimson Health Globe (104x104px)
		local _, hf, ht = UIFactory.globe(
			dock,
			"HealthGlobe",
			UDim2.new(0, 0, 0.5, 0),
			Vector2.new(0, 0.5),
			Color3.fromRGB(235, 48, 62),
			Color3.fromRGB(105, 12, 22),
			ANTIQUE_GOLD,
			"HP"
		)
		hpFill, hpTxt = hf, ht

		-- Right Sapphire Mana Globe (104x104px)
		local _, mf, mt = UIFactory.globe(
			dock,
			"ManaGlobe",
			UDim2.new(1, 0, 0.5, 0),
			Vector2.new(1, 0.5),
			Color3.fromRGB(70, 175, 255),
			Color3.fromRGB(20, 52, 140),
			ANTIQUE_GOLD,
			"MP"
		)
		mpFill, mpTxt = mf, mt

		-- Center Beveled Skill & Flask Tray (444x110px)
		local tray = UIFactory.panel(dock, {
			Name = "CenterTray",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(444, 110),
			Radius = 10,
		})

		-- Top Status Ribbon (24px tall)
		classBadgeLbl = UIFactory.label(tray, {
			Position = UDim2.new(0, 10, 0, 2),
			Size = UDim2.new(0.46, 0, 0, 22),
			Text = "[Lv.1] Aegis Knight",
			Color = P.BrightGold,
			TextSize = 13,
			TextScaled = false,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})

		local pills = Instance.new("Frame")
		pills.Name = "CurrencyPills"
		pills.AnchorPoint = Vector2.new(1, 0)
		pills.Position = UDim2.new(1, -10, 0, 2)
		pills.Size = UDim2.new(0.52, 0, 0, 22)
		pills.BackgroundTransparency = 1
		pills.Parent = tray

		local pLayout = Instance.new("UIListLayout", pills)
		pLayout.FillDirection = Enum.FillDirection.Horizontal
		pLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
		pLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		pLayout.Padding = UDim.new(0, 10)

		goldPillLbl = UIFactory.label(pills, {
			Size = UDim2.fromOffset(74, 20),
			XAlign = Enum.TextXAlignment.Right,
			Text = "🪙 0",
			Color = Color3.fromRGB(255, 212, 84),
			TextSize = 11,
			TextScaled = false,
		})
		shardPillLbl = UIFactory.label(pills, {
			Size = UDim2.fromOffset(58, 20),
			XAlign = Enum.TextXAlignment.Right,
			Text = "💎 0",
			Color = Color3.fromRGB(130, 215, 255),
			TextSize = 11,
			TextScaled = false,
		})
		cpPillLbl = UIFactory.label(pills, {
			Size = UDim2.fromOffset(72, 20),
			XAlign = Enum.TextXAlignment.Right,
			Text = "⚡ 0",
			Color = Color3.fromRGB(255, 164, 72),
			TextSize = 12,
			TextScaled = false,
		})

		-- 6 Square Beveled Action Slots (62x62px each)
		local slotRow = Instance.new("Frame")
		slotRow.Name = "SlotsRow"
		slotRow.Position = UDim2.new(0, 10, 0, 26)
		slotRow.Size = UDim2.new(1, -20, 0, 62)
		slotRow.BackgroundTransparency = 1
		slotRow.Parent = tray

		local sLayout = Instance.new("UIListLayout", slotRow)
		sLayout.FillDirection = Enum.FillDirection.Horizontal
		sLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		sLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		sLayout.Padding = UDim.new(0, 8)

		for i = 1, 4 do
			local sb = makeActionSlot(
				slotRow,
				tostring(i),
				if i == 4 then "🔒" else "⚔️",
				if i == 4 then "Lv.15" else "Skill " .. i,
				if i == 4 then "ult" else "skill"
			)
			sb.Activated:Connect(function()
				combatRef.castSkillSlot(i)
			end)
			skillButtons[i] = sb
		end

		local dashBtn = makeActionSlot(slotRow, "Q", "💨", "Dash", "dash")
		dashBtn.Activated:Connect(function()
			combatRef.dash()
		end)

		local potBtn = makeActionSlot(slotRow, "R", "🧪", "Ruby Flask", "flask")
		potBtn.Activated:Connect(function()
			combatRef.usePotion()
		end)
		potionBtnRef = potBtn

		-- Bottom Slim Golden EXP Bar (8px tall across full tray width)
		local _, ef, et = UIFactory.bar(
			tray,
			"ExpBar",
			UDim2.new(0, 10, 1, -13),
			UDim2.new(1, -20, 0, 8),
			Color3.fromRGB(255, 224, 96),
			Color3.fromRGB(184, 126, 26),
			9
		)
		expFill, expTxt = ef, et
	end

	-- Live Humanoid HP & replicated MP attribute globe updater with smooth tweening
	task.spawn(function()
		while screenGui.Parent do
			local char = localPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then
				local r = math.clamp(hum.Health / math.max(1, hum.MaxHealth), 0, 1)
				if math.abs(r - lastHpRatio) > 0.002 then
					lastHpRatio = r
					local target = if UserInputService.TouchEnabled then UDim2.fromScale(r, 1) else UDim2.fromScale(1, r)
					TweenService:Create(hpFill, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = target }):Play()
				end
				hpTxt.Text = string.format("%d / %d", math.round(hum.Health), math.round(hum.MaxHealth))
			end
			local curMp = localPlayer:GetAttribute("MP")
			local maxMp = localPlayer:GetAttribute("MaxMP")
			if type(curMp) == "number" and type(maxMp) == "number" and maxMp > 0 then
				local mr = math.clamp(curMp / maxMp, 0, 1)
				if math.abs(mr - lastMpRatio) > 0.002 then
					lastMpRatio = mr
					local target = if UserInputService.TouchEnabled then UDim2.fromScale(mr, 1) else UDim2.fromScale(1, mr)
					TweenService:Create(mpFill, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = target }):Play()
				end
				mpTxt.Text = string.format("%d / %d", math.round(curMp), math.round(maxMp))
			end
			task.wait(0.1)
		end
	end)

	-- 4. Server Announcement & Toast Notify
	announceFrame = UIFactory.panel(screenGui, {
		Name = "Announcement",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 122),
		Size = UDim2.fromOffset(520, 40),
		Visible = false,
		BorderThickness = 2,
	})
	announceLbl = UIFactory.label(announceFrame, {
		Size = UDim2.fromScale(0.96, 1),
		Position = UDim2.fromScale(0.02, 0),
		XAlign = Enum.TextXAlignment.Center,
		Color = P.BrightGold,
		TextSize = 15,
		TextScaled = false,
		Stroke = true,
	})

	notifyFrame = UIFactory.panel(screenGui, {
		Name = "NotifyToast",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -132),
		Size = UDim2.fromOffset(340, 50),
		Visible = false,
	})
	notifyLbl = UIFactory.label(notifyFrame, {
		Size = UDim2.fromScale(0.94, 0.9),
		Position = UDim2.fromScale(0.03, 0.05),
		XAlign = Enum.TextXAlignment.Center,
		TextSize = 13,
		TextScaled = false,
		Wrapped = true,
	})

	-- 5. Tabbed RPG Modal Window (640x460px) with smooth pop-in animation
	modalBackdrop = Instance.new("Frame")
	modalBackdrop.Name = "ModalBackdrop"
	modalBackdrop.Size = UDim2.fromScale(1, 1)
	modalBackdrop.BackgroundColor3 = Color3.new(0, 0, 0)
	modalBackdrop.BackgroundTransparency = 0.45
	modalBackdrop.BorderSizePixel = 0
	modalBackdrop.Visible = false
	modalBackdrop.Active = true
	modalBackdrop.Parent = screenGui

	modalOverlay = UIFactory.panel(screenGui, {
		Name = "ModalWindow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(640, 460),
		Visible = false,
		BorderThickness = 2,
	})
	modalOverlay.Active = true

	modalScale = Instance.new("UIScale")
	modalScale.Scale = 1
	modalScale.Parent = modalOverlay

	modalTitleLbl = UIFactory.label(modalOverlay, {
		Position = UDim2.new(0, 18, 0, 10),
		Size = UDim2.new(1, -80, 0, 28),
		Color = P.BrightGold,
		TextSize = 16,
		TextScaled = false,
		Stroke = true,
	})
	local closeBtn = UIFactory.button(modalOverlay, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 10),
		Size = UDim2.fromOffset(32, 28),
		Text = "✕",
		TextSize = 14,
		Color = Color3.fromRGB(112, 36, 36),
	})
	closeBtn.Activated:Connect(UIController.closeModal)

	-- 1-Click Category Tab Bar
	local tabBar = Instance.new("Frame")
	tabBar.Name = "ModalTabBar"
	tabBar.Position = UDim2.new(0, 14, 0, 44)
	tabBar.Size = UDim2.new(1, -28, 0, 32)
	tabBar.BackgroundTransparency = 1
	tabBar.Parent = modalOverlay
	local tLayout = Instance.new("UIListLayout", tabBar)
	tLayout.FillDirection = Enum.FillDirection.Horizontal
	tLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	tLayout.Padding = UDim.new(0, 6)

	for _, td in ipairs({
		{ id = "class", lbl = "Class" },
		{ id = "stats", lbl = "Stats" },
		{ id = "bag", lbl = "Bag" },
		{ id = "forge", lbl = "Forge" },
		{ id = "quest", lbl = "Quests" },
		{ id = "pets", lbl = "Pets" },
		{ id = "warp", lbl = "Warp" },
	}) do
		local tb = UIFactory.button(tabBar, {
			Size = UDim2.new(0, 82, 1, 0),
			Text = td.lbl,
			TextSize = 12,
			Radius = 6,
		})
		tb.Activated:Connect(function()
			UIController.openModal(td.id)
		end)
		modalTabs[td.id] = tb
	end

	modalScroll = Instance.new("ScrollingFrame")
	modalScroll.Position = UDim2.new(0, 14, 0, 84)
	modalScroll.Size = UDim2.new(1, -28, 1, -96)
	modalScroll.BackgroundTransparency = 1
	modalScroll.BorderSizePixel = 0
	modalScroll.ScrollBarThickness = 6
	modalScroll.ScrollBarImageColor3 = ANTIQUE_GOLD
	modalScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	modalScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	modalScroll.Parent = modalOverlay

	local list = Instance.new("UIListLayout", modalScroll)
	list.Padding = UDim.new(0, 8)
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
end

return UIController
]==]

local CLIENT_SCRIPT_SOURCES = {}
CLIENT_SCRIPT_SOURCES.MainClient = [==[
--!strict
-- MainClient.client.luau
-- Client bootstrap: initializes VFXController, UIController, CombatController,
-- binds all ReplicatedStorage.Remotes events, and requests initial profile sync.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = script.Parent
local VFXController = require(Client:WaitForChild("VFXController"))
local CombatController = require(Client:WaitForChild("CombatController"))
local UIController = require(Client:WaitForChild("UIController"))

local remotes = ReplicatedStorage:WaitForChild("Remotes")

-- Initialize systems
VFXController.init()
UIController.init(remotes, CombatController)
CombatController.init(remotes, UIController)

-- Bind Server -> Client RemoteEvents (exact names from MainServer.server.luau)
local evProfile = remotes:WaitForChild("ProfileSync") :: RemoteEvent
evProfile.OnClientEvent:Connect(function(profile, derived)
	CombatController.setProfile(profile)
	UIController.setProfile(profile, derived)
end)

local evVFX = remotes:WaitForChild("CombatVFX") :: RemoteEvent
evVFX.OnClientEvent:Connect(function(eventName, payload)
	VFXController.handleCombatVFX(eventName, payload)
end)

local evBoss = remotes:WaitForChild("BossHUD") :: RemoteEvent
evBoss.OnClientEvent:Connect(function(data)
	UIController.updateBossHUD(data)
end)

local evCd = remotes:WaitForChild("SkillCooldown") :: RemoteEvent
evCd.OnClientEvent:Connect(function(skillId, duration)
	UIController.triggerCooldown(skillId, duration)
end)

local evNotify = remotes:WaitForChild("Notify") :: RemoteEvent
evNotify.OnClientEvent:Connect(function(title, sub, kind)
	UIController.showNotify(title, sub, kind)
end)

local evAnnounce = remotes:WaitForChild("ServerAnnouncement") :: RemoteEvent
evAnnounce.OnClientEvent:Connect(function(message, color)
	UIController.showAnnouncement(message, color)
end)

local evZone = remotes:WaitForChild("ZoneChanged") :: RemoteEvent
evZone.OnClientEvent:Connect(function(_zoneId, zoneName)
	UIController.setZone(zoneName)
	UIController.showNotify("Entered Zone", zoneName, "info")
end)

local evOpenUI = remotes:WaitForChild("OpenUI") :: RemoteEvent
evOpenUI.OnClientEvent:Connect(function(npcId)
	UIController.openNpcUI(npcId)
end)

-- Request initial profile sync from server
task.spawn(function()
	local rf = remotes:WaitForChild("ProgressionAction") :: RemoteFunction
	local ok, prof, der = pcall(function()
		return rf:InvokeServer("getProfile")
	end)
	if ok and prof and der then
		CombatController.setProfile(prof)
		UIController.setProfile(prof, der)
	end
end)

print("[Sunhaven Client] Phase 3 initialized — HUD, Controls, VFX & Modals ready!")
]==]

for _, name in ipairs({ 'GameConfig', 'ClassData', 'ItemDatabase', 'MonsterDatabase', 'QuestDatabase' }) do
	ensureScript(sharedFolder, 'ModuleScript', name, SHARED_SOURCES[name])
end
for _, name in ipairs({ 'ModelFactory', 'WorldBuilder', 'PlayerDataManager', 'ProgressionService', 'CombatAndAIService' }) do
	ensureScript(serverFolder, 'ModuleScript', name, SERVER_MOD_SOURCES[name])
end
for _, name in ipairs({ 'MainServer' }) do
	ensureScript(serverFolder, 'Script', name, SERVER_SCRIPT_SOURCES[name])
end
for _, name in ipairs({ 'VFXController', 'CombatController', 'UIFactory', 'UIController' }) do
	ensureScript(clientFolder, 'ModuleScript', name, CLIENT_MOD_SOURCES[name])
end
for _, name in ipairs({ 'MainClient' }) do
	ensureScript(clientFolder, 'LocalScript', name, CLIENT_SCRIPT_SOURCES[name])
end

print('[Sunhaven Installer] Successfully installed all 16 scripts (PoE Diorama + Dual-Globe ARPG UI + Overhauled VFX)!')
