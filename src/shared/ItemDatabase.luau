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
