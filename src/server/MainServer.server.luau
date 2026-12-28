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
