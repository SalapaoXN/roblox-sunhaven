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
