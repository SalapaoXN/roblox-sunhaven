--!strict
-- VFXController.luau
-- Combat juice: 3D floating BillboardGui damage numbers, hit-flash Highlights,
-- micro camera shake, 0.04s hitstop, dash afterimage, skill VFX, and SoundService audio.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))

local VFXController = {}

local localPlayer = Players.LocalPlayer
local shakeIntensity = 0
local shakeEnd = 0
local hitstopActive = false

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
}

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

	-- Micro camera shake via Humanoid.CameraOffset (never fights Roblox's default camera script)
	task.spawn(function()
		while true do
			local now = os.clock()
			local char = localPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then
				if now < shakeEnd and shakeIntensity > 0 then
					local rx = (math.random() - 0.5) * 2 * shakeIntensity
					local ry = (math.random() - 0.5) * 2 * shakeIntensity
					hum.CameraOffset = Vector3.new(rx, ry, 0)
				elseif hum.CameraOffset.Magnitude > 0.001 then
					hum.CameraOffset = hum.CameraOffset:Lerp(Vector3.zero, 0.35)
					if hum.CameraOffset.Magnitude <= 0.01 then
						hum.CameraOffset = Vector3.zero
					end
				end
			end
			task.wait(0.016)
		end
	end)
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

-- Brief 0.04s hitstop impact freeze feel (lightweight camera FOV punch)
function VFXController.hitstop()
	local camera = workspace.CurrentCamera
	if hitstopActive or not camera then
		return
	end
	hitstopActive = true
	local baseFov = camera.FieldOfView
	camera.FieldOfView = baseFov - 3.5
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

-- 3D floating BillboardGui damage / heal / gold popup
function VFXController.spawnPopup(position: Vector3, text: string, color: Color3, scaleMult: number?)
	local anchor = Instance.new("Part")
	anchor.Name = "DmgPopup"
	anchor.Anchored = true
	anchor.Locked = true
	anchor.CanCollide = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	local spread = Vector3.new((math.random() - 0.5) * 2.2, 0, (math.random() - 0.5) * 2.2)
	anchor.CFrame = CFrame.new(position + spread)
	anchor.Parent = workspace

	local mult = scaleMult or 1.0
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.new(0, math.round(130 * mult), 0, math.round(44 * mult))
	gui.AlwaysOnTop = true
	gui.MaxDistance = 120
	gui.Parent = anchor

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.TextColor3 = color
	lbl.TextStrokeColor3 = Color3.fromRGB(10, 12, 18)
	lbl.TextStrokeTransparency = 0.15
	lbl.Font = Enum.Font.GothamBlack
	lbl.TextScaled = true
	lbl.Parent = gui

	local endPos = anchor.Position + Vector3.new((math.random() - 0.5) * 1.4, 4.2, 0)
	TweenService:Create(anchor, TweenInfo.new(0.78, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), {
		Position = endPos,
	}):Play()
	TweenService:Create(lbl, TweenInfo.new(0.78, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()
	Debris:AddItem(anchor, 0.82)
end

-- Hit-flash Highlight on struck enemy model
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
	hl.FillTransparency = if isHeavy then 0.25 else 0.4
	hl.OutlineColor = if isHeavy then GameConfig.PALETTE.SunGold else Color3.new(1, 1, 1)
	hl.OutlineTransparency = 0.1
	hl.Parent = model
	Debris:AddItem(hl, GameConfig.COMBAT.HitFlashDuration)
end

-- Expanding shockwave / skill ring on ground
local function spawnRing(origin: Vector3, radius: number, color: Color3, duration: number)
	local ring = Instance.new("Part")
	ring.Name = "SkillRing"
	ring.Anchored = true
	ring.Locked = true
	ring.CanCollide = false
	ring.Material = Enum.Material.Neon
	ring.Color = color
	ring.Shape = Enum.PartType.Cylinder
	ring.Transparency = 0.25
	ring.Size = Vector3.new(0.35, 2, 2)
	ring.CFrame = CFrame.new(origin.X, origin.Y - 2.0, origin.Z) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = workspace

	TweenService:Create(ring, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.15, radius * 2, radius * 2),
		Transparency = 1,
	}):Play()
	Debris:AddItem(ring, duration + 0.05)
end

-- Basic attack slash arc / projectile
local function spawnBasicEffect(payload: any)
	local origin: Vector3 = payload.origin
	local dir: Vector3 = payload.dir or Vector3.new(0, 0, -1)
	local classId: string = payload.classId or "knight"
	local range: number = payload.range or 12

	if classId == "knight" then
		local slash = Instance.new("Part")
		slash.Name = "SlashArc"
		slash.Anchored = true
		slash.Locked = true
		slash.CanCollide = false
		slash.Material = Enum.Material.Neon
		slash.Color = GameConfig.PALETTE.BrightGold
		slash.Transparency = 0.2
		slash.Size = Vector3.new(8.5, 0.35, 4.5)
		slash.CFrame = CFrame.lookAt(origin + dir * 5.2, origin + dir * 10)
		slash.Parent = workspace
		TweenService:Create(slash, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(11, 0.1, 6.5),
			Transparency = 1,
		}):Play()
		Debris:AddItem(slash, 0.22)
	else
		local bolt = Instance.new("Part")
		bolt.Name = "Projectile"
		bolt.Anchored = true
		bolt.Locked = true
		bolt.CanCollide = false
		bolt.Material = Enum.Material.Neon
		bolt.Shape = if classId == "mage" then Enum.PartType.Ball else Enum.PartType.Block
		bolt.Color = if classId == "mage" then Color3.fromRGB(74, 163, 255) else Color3.fromRGB(76, 209, 124)
		bolt.Size = if classId == "mage" then Vector3.new(1.1, 1.1, 1.1) else Vector3.new(0.25, 0.25, 2.8)
		bolt.CFrame = CFrame.lookAt(origin, origin + dir * range)
		bolt.Parent = workspace
		TweenService:Create(bolt, TweenInfo.new(0.22, Enum.EasingStyle.Linear), {
			CFrame = CFrame.lookAt(origin + dir * range, origin + dir * (range + 5)),
			Transparency = 0.85,
		}):Play()
		Debris:AddItem(bolt, 0.25)
	end
end

-- Handle server CombatVFX RemoteEvent payloads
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
			VFXController.shake(0.25, 0.14)
		elseif payload.isCrit then
			VFXController.spawnPopup(pos, tostring(amt) .. "!", GameConfig.PALETTE.BrightGold, GameConfig.COMBAT.CritScale)
			VFXController.playSound("crit")
			VFXController.shake(GameConfig.COMBAT.ShakeHeavy, 0.16)
			VFXController.hitstop()
		else
			VFXController.spawnPopup(pos, tostring(amt), GameConfig.PALETTE.Cream, if payload.isHeavy then 1.2 else 1.0)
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
		if payload.userId == localPlayer.UserId then
			VFXController.playSound("swing")
		end
	elseif eventName == "skillCast" then
		local color = GameConfig.PALETTE.BrightGold
		if payload.classId == "mage" then
			color = Color3.fromRGB(74, 163, 255)
		elseif payload.classId == "ranger" then
			color = Color3.fromRGB(76, 209, 124)
		end
		spawnRing(payload.origin or Vector3.zero, payload.radius or 14, color, 0.45)
		VFXController.playSound("skill")
		if payload.userId == localPlayer.UserId then
			VFXController.shake(GameConfig.COMBAT.ShakeLight, 0.14)
		end
	elseif eventName == "dash" then
		spawnRing(payload.origin or Vector3.zero, 5.5, Color3.fromRGB(127, 227, 240), 0.28)
		VFXController.playSound("dash")
	elseif eventName == "shrineHeal" then
		spawnRing(payload.position or Vector3.zero, 12, Color3.fromRGB(76, 209, 124), 0.55)
		VFXController.spawnPopup((payload.position or Vector3.zero) + Vector3.new(0, 3.5, 0), "HEALED!", Color3.fromRGB(76, 209, 124), 1.25)
		VFXController.playSound("levelUp")
	elseif eventName == "bossStagger" then
		spawnRing(payload.position or Vector3.zero, 20, GameConfig.PALETTE.StaggerYellow, 0.6)
		VFXController.spawnPopup((payload.position or Vector3.zero) + Vector3.new(0, 6, 0), "STAGGER BREAK!", GameConfig.PALETTE.StaggerYellow, 1.55)
		VFXController.playSound("bossRoar")
		VFXController.shake(0.8, 0.28)
		VFXController.hitstop()
	end
end

return VFXController
