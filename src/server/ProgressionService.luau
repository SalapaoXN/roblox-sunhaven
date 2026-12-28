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
