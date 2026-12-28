--!strict
-- VFXController.luau
-- PoE-2 style combat juice:
--   - Procedural R15/R6 Motor6D combat animations (melee combos, staff cast, bow draw, dash lean + afterimages)
--   - Layered top-down skill VFX (double crescent slashes, arcane rune rings, meteor/arrow streaks with Trails, PointLight flashes)
--   - Vertical rarity-colored PoE Loot Beams with auto-magnet pickup into the player
--   - 3D floating BillboardGui popups, hit-flash Highlights, shake offset getter, hitstop, and built-in engine SFX.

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

local function makeVFXPart(name: string, color: Color3, size: Vector3, cframe: CFrame, shape: Enum.PartType?, transparency: number?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Locked = true
	p.CanCollide = false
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

local function spawnBurstParticles(position: Vector3, color: Color3, count: number)
	local anchor = makeVFXPart("SparkBurst", color, Vector3.new(0.2, 0.2, 0.2), CFrame.new(position), Enum.PartType.Ball, 1)
	local em = Instance.new("ParticleEmitter")
	em.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	em.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	em.Size = NumberSequence.new(0.45, 0)
	em.Lifetime = NumberRange.new(0.22, 0.5)
	em.Speed = NumberRange.new(8, 18)
	em.SpreadAngle = Vector2.new(180, 180)
	em.LightEmission = 1
	em.Rate = 0
	em.Parent = anchor
	em:Emit(count)
	Debris:AddItem(anchor, 0.65)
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

	-- Compute smooth shake offset (consumed by CombatController's scriptable isometric camera)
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
			-- Ensure Humanoid.CameraOffset stays neutral under the scriptable isometric camera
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

-- Procedural R15/R6 Motor6D Combat Animations (caches original C0 so idle always restores cleanly)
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

local function spawnDashAfterimages(char: Model)
	local hrp = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hrp then
		return
	end
	for i = 1, 3 do
		local ghost = makeVFXPart(
			"DashGhost",
			if i == 1 then Color3.fromRGB(127, 227, 240) else GameConfig.PALETTE.BrightGold,
			Vector3.new(2.0, 4.4, 1.2),
			hrp.CFrame * CFrame.new(0, 0, i * 3.0),
			Enum.PartType.Block,
			0.45 + i * 0.1
		)
		TweenService:Create(ghost, TweenInfo.new(0.28 + i * 0.05, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Transparency = 1,
			Size = Vector3.new(1.5, 4.0, 0.8),
		}):Play()
		Debris:AddItem(ghost, 0.45)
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
			-- Wide horizontal cleave
			tweenJoint(rShoulder, CFrame.Angles(math.rad(65), math.rad(-55), math.rad(25)), 0.09, 0.18)
			tweenJoint(waist, CFrame.Angles(0, math.rad(-28), 0), 0.09, 0.18)
		else
			-- Heavy overhead slam
			tweenJoint(rShoulder, CFrame.Angles(math.rad(135), 0, math.rad(12)), 0.11, 0.2)
			tweenJoint(waist, CFrame.Angles(math.rad(18), 0, 0), 0.11, 0.2)
		end
	elseif animKind == "cast" or animKind == "skill" then
		-- Staff / arcane raise
		tweenJoint(rShoulder, CFrame.Angles(math.rad(115), 0, math.rad(-15)), 0.12, 0.26)
		tweenJoint(lShoulder, CFrame.Angles(math.rad(95), 0, math.rad(15)), 0.12, 0.26)
		tweenJoint(waist, CFrame.Angles(math.rad(-10), 0, 0), 0.12, 0.26)
	elseif animKind == "bow" then
		-- Bow arm extended forward, draw arm pulled back
		tweenJoint(lShoulder, CFrame.Angles(math.rad(88), math.rad(15), 0), 0.08, 0.18)
		tweenJoint(rShoulder, CFrame.Angles(math.rad(82), math.rad(-35), math.rad(-15)), 0.08, 0.18)
	elseif animKind == "dash" then
		tweenJoint(waist, CFrame.Angles(math.rad(28), 0, 0), 0.08, 0.22)
		spawnDashAfterimages(char)
	end
end

-- 3D floating BillboardGui damage / heal / gold popup
function VFXController.spawnPopup(position: Vector3, text: string, color: Color3, scaleMult: number?)
	local spread = Vector3.new((math.random() - 0.5) * 2.2, 0, (math.random() - 0.5) * 2.2)
	local anchor = makeVFXPart("DmgPopup", color, Vector3.new(0.2, 0.2, 0.2), CFrame.new(position + spread), Enum.PartType.Ball, 1)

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

	local endPos = anchor.Position + Vector3.new((math.random() - 0.5) * 1.4, 4.4, 0)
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

-- Expanding shockwave / spinning arcane rune ring on ground
local function spawnRing(origin: Vector3, radius: number, color: Color3, duration: number, withRuneSpin: boolean?)
	local groundY = origin.Y - 2.0
	if groundY < 0.15 then
		groundY = 0.25
	end
	local ring = makeVFXPart(
		"SkillRing",
		color,
		Vector3.new(0.35, 2, 2),
		CFrame.new(origin.X, groundY, origin.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Enum.PartType.Cylinder,
		0.22
	)
	TweenService:Create(ring, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.12, radius * 2, radius * 2),
		Transparency = 1,
	}):Play()
	Debris:AddItem(ring, duration + 0.05)

	if withRuneSpin then
		local rune = makeVFXPart(
			"RuneSquare",
			color:Lerp(Color3.new(1, 1, 1), 0.3),
			Vector3.new(radius * 1.1, 0.16, radius * 1.1),
			CFrame.new(origin.X, groundY + 0.06, origin.Z),
			Enum.PartType.Block,
			0.38
		)
		TweenService:Create(rune, TweenInfo.new(duration * 1.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = rune.CFrame * CFrame.Angles(0, math.rad(140), 0),
			Transparency = 1,
		}):Play()
		Debris:AddItem(rune, duration * 1.2 + 0.05)
	end
end

-- Meteor / Arrow streak from sky with Trail
local function spawnSkyStreaks(center: Vector3, color: Color3, count: number, isArrow: boolean)
	for i = 1, count do
		local ang = (i / count) * math.pi * 2 + math.random() * 0.4
		local off = Vector3.new(math.cos(ang) * math.random(2, 9), 0, math.sin(ang) * math.random(2, 9))
		local hitPt = Vector3.new(center.X, 0.4, center.Z) + off
		local startPt = hitPt + Vector3.new(if isArrow then -8 else -12, if isArrow then 24 else 32, -6)

		local streak = makeVFXPart(
			"SkyStreak",
			color,
			if isArrow then Vector3.new(0.28, 0.28, 3.4) else Vector3.new(1.9, 1.9, 1.9),
			CFrame.lookAt(startPt, hitPt),
			if isArrow then Enum.PartType.Block else Enum.PartType.Ball,
			0.1
		)
		local a0 = Instance.new("Attachment", streak)
		a0.Position = Vector3.new(0, 0.4, 0)
		local a1 = Instance.new("Attachment", streak)
		a1.Position = Vector3.new(0, -0.4, 0)
		local trail = Instance.new("Trail", streak)
		trail.Attachment0 = a0
		trail.Attachment1 = a1
		trail.Lifetime = 0.28
		trail.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
		trail.Transparency = NumberSequence.new(0.1, 1)

		local delayTime = (i - 1) * 0.06
		task.delay(delayTime, function()
			if not streak.Parent then
				return
			end
			TweenService:Create(streak, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				CFrame = CFrame.lookAt(hitPt, hitPt + (hitPt - startPt).Unit),
			}):Play()
			task.delay(0.22, function()
				spawnBurstParticles(hitPt, color, if isArrow then 6 else 14)
				spawnLightFlash(hitPt + Vector3.new(0, 1.5, 0), color, if isArrow then 1.5 else 3.2, if isArrow then 10 else 18, 0.28)
			end)
		end)
		Debris:AddItem(streak, delayTime + 0.35)
	end
end

-- Upgraded layered basic attack slash arcs / projectiles with Trails & PointLights
local function spawnBasicEffect(payload: any)
	local origin: Vector3 = payload.origin
	local dir: Vector3 = payload.dir or Vector3.new(0, 0, -1)
	local classId: string = payload.classId or "knight"
	local range: number = payload.range or 12

	if classId == "knight" then
		-- Double layered glowing crescent slash arcs + sparks + floor light flash
		local slash1 = makeVFXPart(
			"SlashArcOuter",
			GameConfig.PALETTE.BrightGold,
			Vector3.new(9.0, 0.32, 4.8),
			CFrame.lookAt(origin + dir * 5.2, origin + dir * 10) * CFrame.Angles(0, 0, math.rad(if comboIndex == 1 then 12 else -20)),
			Enum.PartType.Block,
			0.18
		)
		local slash2 = makeVFXPart(
			"SlashArcInner",
			Color3.new(1, 1, 1),
			Vector3.new(6.8, 0.22, 3.2),
			slash1.CFrame * CFrame.new(0, 0.1, -0.6),
			Enum.PartType.Block,
			0.12
		)
		TweenService:Create(slash1, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(12, 0.08, 7.0),
			Transparency = 1,
		}):Play()
		TweenService:Create(slash2, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(9.5, 0.05, 5.2),
			Transparency = 1,
		}):Play()
		spawnBurstParticles(origin + dir * 6, GameConfig.PALETTE.BrightGold, 8)
		spawnLightFlash(origin + dir * 5, GameConfig.PALETTE.BrightGold, 2.8, 16, 0.2)
		Debris:AddItem(slash1, 0.22)
		Debris:AddItem(slash2, 0.18)
	else
		local color = if classId == "mage" then Color3.fromRGB(74, 163, 255) else Color3.fromRGB(76, 209, 124)
		local bolt = makeVFXPart(
			"Projectile",
			color,
			if classId == "mage" then Vector3.new(1.2, 1.2, 1.2) else Vector3.new(0.28, 0.28, 3.0),
			CFrame.lookAt(origin, origin + dir * range),
			if classId == "mage" then Enum.PartType.Ball else Enum.PartType.Block,
			0.08
		)
		local a0 = Instance.new("Attachment", bolt)
		a0.Position = Vector3.new(0, 0.35, 0)
		local a1 = Instance.new("Attachment", bolt)
		a1.Position = Vector3.new(0, -0.35, 0)
		local trail = Instance.new("Trail", bolt)
		trail.Attachment0 = a0
		trail.Attachment1 = a1
		trail.Lifetime = 0.22
		trail.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
		trail.Transparency = NumberSequence.new(0.15, 1)

		local pl = Instance.new("PointLight", bolt)
		pl.Color = color
		pl.Brightness = 2.0
		pl.Range = 12

		local dest = origin + dir * range
		TweenService:Create(bolt, TweenInfo.new(0.22, Enum.EasingStyle.Linear), {
			CFrame = CFrame.lookAt(dest, dest + dir * 5),
			Transparency = 0.85,
		}):Play()
		task.delay(0.2, function()
			spawnBurstParticles(dest, color, 6)
		end)
		Debris:AddItem(bolt, 0.28)
	end
end

-- PoE-Style Vertical Loot Beam with 1.2s linger + auto-magnet flight into player's chest
local function spawnLootBeam(payload: any)
	local pos: Vector3 = payload.position or Vector3.zero
	local rarity: string = payload.rarity or "common"
	local label: string = payload.label or "Loot"
	local targetUserId: number? = payload.userId
	local rarDef = GameConfig.RARITIES[rarity]
	local color = if rarDef then rarDef.color else GameConfig.PALETTE.BrightGold

	local beamPos = Vector3.new(pos.X, 11, pos.Z)
	local beam = makeVFXPart(
		"LootBeam",
		color,
		Vector3.new(22, 0.7, 0.7),
		CFrame.new(beamPos) * CFrame.Angles(0, 0, math.rad(90)),
		Enum.PartType.Cylinder,
		0.25
	)

	local pl = Instance.new("PointLight", beam)
	pl.Color = color
	pl.Brightness = 3.2
	pl.Range = 18

	local em = Instance.new("ParticleEmitter", beam)
	em.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	em.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	em.Size = NumberSequence.new(0.4, 0)
	em.Lifetime = NumberRange.new(0.5, 1.0)
	em.Speed = NumberRange.new(2, 6)
	em.Rate = 22
	em.LightEmission = 1

	local gui = Instance.new("BillboardGui", beam)
	gui.Size = UDim2.new(0, 170, 0, 32)
	gui.StudsOffset = Vector3.new(0, 4, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 80
	local txt = Instance.new("TextLabel", gui)
	txt.Size = UDim2.fromScale(1, 1)
	txt.BackgroundColor3 = GameConfig.PALETTE.DeepObsidian
	txt.BackgroundTransparency = 0.25
	txt.TextColor3 = color
	txt.Font = Enum.Font.GothamBold
	txt.TextScaled = true
	txt.Text = label
	Instance.new("UICorner", txt).CornerRadius = UDim.new(0, 5)
	local st = Instance.new("UIStroke", txt)
	st.Color = color
	st.Thickness = 1.5

	VFXController.playSound("loot")

	-- After 1.2s, fade beam and magnet-fly glowing orb into player's chest
	task.delay(1.2, function()
		if beam.Parent then
			TweenService:Create(beam, TweenInfo.new(0.35), { Transparency = 1 }):Play()
			em.Rate = 0
		end
		local plr = if targetUserId then Players:GetPlayerByUserId(targetUserId) else localPlayer
		local hrp = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local orb = makeVFXPart("LootOrb", color, Vector3.new(1.1, 1.1, 1.1), CFrame.new(pos.X, 1.8, pos.Z), Enum.PartType.Ball, 0.05)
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
			VFXController.spawnPopup(pos, tostring(amt) .. "!", GameConfig.PALETTE.BrightGold, GameConfig.COMBAT.CritScale)
			VFXController.playSound("crit")
			VFXController.shake(GameConfig.COMBAT.ShakeHeavy, 0.18)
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
		local actor = if payload.userId then Players:GetPlayerByUserId(payload.userId) else nil
		if actor and actor.Character then
			local ak = if payload.classId == "mage" then "cast" elseif payload.classId == "ranger" then "bow" else "melee"
			VFXController.playCharacterAnim(actor.Character, ak)
		end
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
		local origin = payload.origin or Vector3.zero
		local radius = payload.radius or 14
		local skId = payload.skillId or ""

		spawnRing(origin, radius, color, 0.55, true)
		spawnLightFlash(origin + Vector3.new(0, 2, 0), color, 3.6, radius * 1.4, 0.4)
		spawnBurstParticles(origin, color, 16)

		if skId == "starfall" or skId == "supernova" then
			spawnSkyStreaks(origin, Color3.fromRGB(255, 164, 64), 4, false)
		elseif skId == "volley" or skId == "barrage" or skId == "phantom_volley" then
			spawnSkyStreaks(origin, Color3.fromRGB(76, 209, 124), 5, true)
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
		spawnRing(payload.origin or Vector3.zero, 5.5, Color3.fromRGB(127, 227, 240), 0.3, false)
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
		spawnRing(payload.position or Vector3.zero, 20, GameConfig.PALETTE.StaggerYellow, 0.65, true)
		spawnLightFlash((payload.position or Vector3.zero) + Vector3.new(0, 4, 0), GameConfig.PALETTE.StaggerYellow, 4.5, 30, 0.5)
		VFXController.spawnPopup((payload.position or Vector3.zero) + Vector3.new(0, 6, 0), "STAGGER BREAK!", GameConfig.PALETTE.StaggerYellow, 1.55)
		VFXController.playSound("bossRoar")
		VFXController.shake(0.85, 0.3)
		VFXController.hitstop()
	end
end

return VFXController
