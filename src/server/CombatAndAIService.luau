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
