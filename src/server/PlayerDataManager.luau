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
