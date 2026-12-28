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
