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
