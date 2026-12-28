--!strict
-- VFXController.luau
-- PoE-2 style combat juice:
--   - Weapon blade Trails & subtle glowing class ground aura
--   - Procedural R15/R6 Motor6D combat animations (melee combos, staff cast, bow draw, dash lean + silhouette afterimages)
--   - Multi-layered top-down skill VFX (double crescent slashes, spinning cyclone blades, solar pillar + crack rings,
--     spinning geometric rune circles, frost crystal spikes, chain-lightning Beams, meteor/arrow streaks with Trails)
--   - PoE Rarity Loot Beams (0.7x24 studs + rising sparkles + pulsing ground ring + magnet-fly orb)
--   - Curved parabolic floating damage numbers with UIScale punch, Highlight hit-flash, shake offset, hitstop, and SFX.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local ClassData = require(Shared:WaitForChild("ClassData"))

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

local function makeVFXPart(
	name: string,
	color: Color3,
	size: Vector3,
	cframe: CFrame,
	shape: Enum.PartType?,
	transparency: number?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Locked = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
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

local function resolveClassColor(classId: string?, subclassId: string?): Color3
	if subclassId and ClassData.AWAKENINGS[subclassId] then
		return ClassData.AWAKENINGS[subclassId].color
	end
	if classId and ClassData.CLASSES[classId] then
		return ClassData.CLASSES[classId].color
	end
	return GameConfig.PALETTE.BrightGold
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

local function spawnBurstParticles(position: Vector3, color: Color3, count: number, speedMax: number?)
	local anchor = makeVFXPart("SparkBurst", color, Vector3.new(0.2, 0.2, 0.2), CFrame.new(position), Enum.PartType.Ball, 1)
	local em = Instance.new("ParticleEmitter")
	em.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	em.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.35, color),
		ColorSequenceKeypoint.new(1, color),
	})
	em.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.55),
		NumberSequenceKeypoint.new(1, 0),
	})
	em.Lifetime = NumberRange.new(0.22, 0.52)
	local spd = speedMax or 19
	em.Speed = NumberRange.new(spd * 0.45, spd)
	em.SpreadAngle = Vector2.new(180, 180)
	em.Drag = 2.5
	em.LightEmission = 1
	em.Rate = 0
	em.Parent = anchor
	em:Emit(count)
	Debris:AddItem(anchor, 0.7)
end

-- Find the primary blade/weapon BasePart on a character model
local function findWeaponPart(char: Model): BasePart?
	local function pickLongestPart(container: Instance): BasePart?
		local bestPart: BasePart? = nil
		local bestLen = 0
		for _, desc in ipairs(container:GetDescendants()) do
			if desc:IsA("BasePart") then
				local s = desc.Size
				local len = math.max(s.X, s.Y, s.Z)
				if len > bestLen then
					bestLen = len
					bestPart = desc
				end
			end
		end
		if container:IsA("BasePart") then
			local s = container.Size
			local len = math.max(s.X, s.Y, s.Z)
			if len >= bestLen then
				return container
			end
		end
		return bestPart
	end

	-- Priority 1: Tool equipped on character
	local tool = char:FindFirstChildOfClass("Tool")
	if tool then
		local p = pickLongestPart(tool)
		if p then
			return p
		end
	end

	-- Priority 2: Child model or part named Weapon / Sword / Blade / Staff / Bow
	for _, child in ipairs(char:GetChildren()) do
		local low = string.lower(child.Name)
		if
			string.find(low, "weapon")
			or string.find(low, "sword")
			or string.find(low, "blade")
			or string.find(low, "staff")
			or string.find(low, "bow")
		then
			local p = pickLongestPart(child)
			if p then
				return p
			end
		end
	end

	-- Priority 3: Deep search for weapon-like model/part attached to hand
	for _, desc in ipairs(char:GetDescendants()) do
		if desc:IsA("Model") or desc:IsA("BasePart") then
			local low = string.lower(desc.Name)
			if
				string.find(low, "weapon")
				or string.find(low, "blade")
				or string.find(low, "sword")
				or string.find(low, "staff")
				or string.find(low, "bow")
			then
				local p = if desc:IsA("BasePart") then desc else pickLongestPart(desc)
				if p then
					return p
				end
			end
		end
	end

	return nil
end

-- Attach or update a luminous Roblox Trail between hilt & tip of the character's equipped 3D weapon
function VFXController.attachWeaponTrail(char: Model?, tintColor: Color3?)
	if not char or not char.Parent then
		return
	end
	local weaponPart = findWeaponPart(char)
	if not weaponPart then
		return
	end
	local color = tintColor or GameConfig.PALETTE.BrightGold

	local s = weaponPart.Size
	local hiltOffset: Vector3
	local tipOffset: Vector3
	if s.Y >= s.X and s.Y >= s.Z then
		hiltOffset = Vector3.new(0, -s.Y * 0.42, 0)
		tipOffset = Vector3.new(0, s.Y * 0.48, 0)
	elseif s.Z >= s.X and s.Z >= s.Y then
		hiltOffset = Vector3.new(0, 0, -s.Z * 0.42)
		tipOffset = Vector3.new(0, 0, s.Z * 0.48)
	else
		hiltOffset = Vector3.new(-s.X * 0.42, 0, 0)
		tipOffset = Vector3.new(s.X * 0.48, 0, 0)
	end

	local aHilt = weaponPart:FindFirstChild("WeaponTrailHilt") :: Attachment?
	if not aHilt then
		aHilt = Instance.new("Attachment")
		aHilt.Name = "WeaponTrailHilt"
		aHilt.Parent = weaponPart
	end
	aHilt.Position = hiltOffset

	local aTip = weaponPart:FindFirstChild("WeaponTrailTip") :: Attachment?
	if not aTip then
		aTip = Instance.new("Attachment")
		aTip.Name = "WeaponTrailTip"
		aTip.Parent = weaponPart
	end
	aTip.Position = tipOffset

	local trail = weaponPart:FindFirstChild("WeaponBladeTrail") :: Trail?
	if not trail then
		trail = Instance.new("Trail")
		trail.Name = "WeaponBladeTrail"
		trail.FaceCamera = true
		trail.Enabled = true
		trail.Parent = weaponPart
	end
	trail.Attachment0 = aHilt
	trail.Attachment1 = aTip
	trail.LightEmission = 1
	trail.Lifetime = 0.18
	trail.MinLength = 0.08
	trail.Transparency = NumberSequence.new(0.15, 1)
	trail.WidthScale = NumberSequence.new(1.0, 0.25)
	trail.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.25, color),
		ColorSequenceKeypoint.new(1, color),
	})
end

-- Attach or update a subtle glowing ground foot-ring / class aura under the player
function VFXController.ensureClassAura(char: Model?, classId: string?, subclassId: string?)
	if not char or not char.Parent then
		return
	end
	local hrp = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hrp then
		return
	end
	local color = resolveClassColor(classId, subclassId)

	local existing = char:FindFirstChild("ClassAuraRing") :: Part?
	if not existing then
		local ring = Instance.new("Part")
		ring.Name = "ClassAuraRing"
		ring.Shape = Enum.PartType.Cylinder
		ring.Material = Enum.Material.Neon
		ring.Color = color
		ring.Transparency = 0.72
		ring.Size = Vector3.new(0.08, 4.6, 4.6)
		ring.Anchored = false
		ring.Massless = true
		ring.Locked = true
		ring.CanCollide = false
		ring.CanQuery = false
		ring.CanTouch = false
		ring.CastShadow = false
		ring.CFrame = hrp.CFrame * CFrame.new(0, -2.72, 0) * CFrame.Angles(0, 0, math.rad(90))
		ring.Parent = char

		local weld = Instance.new("WeldConstraint")
		weld.Part0 = hrp
		weld.Part1 = ring
		weld.Parent = ring

		local light = Instance.new("PointLight")
		light.Name = "AuraLight"
		light.Color = color
		light.Brightness = 0.65
		light.Range = 9
		light.Parent = ring

		existing = ring

		-- Subtle pulsing halo loop tied to the aura part lifetime
		task.spawn(function()
			local t = 0
			while existing and existing.Parent do
				t += 0.05
				local pulse = 4.4 + math.sin(t * 2.2) * 0.35
				existing.Size = Vector3.new(0.08, pulse, pulse)
				existing.Transparency = 0.70 + math.sin(t * 2.2) * 0.08
				task.wait(0.05)
			end
		end)
	end

	existing.Color = color
	local light = existing:FindFirstChild("AuraLight") :: PointLight?
	if light then
		light.Color = color
	end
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

	-- Smooth shake offset loop (consumed by CombatController's scriptable isometric camera)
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

-- Procedural R15/R6 Motor6D Combat Animations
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

-- Semi-transparent Neon silhouette afterimage clones of player's body parts fading out over 0.25s
local function spawnDashAfterimages(char: Model)
	local hrp = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hrp then
		return
	end

	local bodyParts: { BasePart } = {}
	for _, child in ipairs(char:GetChildren()) do
		if
			child:IsA("BasePart")
			and child.Name ~= "HumanoidRootPart"
			and child.Name ~= "ClassAuraRing"
			and child.Transparency < 0.9
		then
			table.insert(bodyParts, child)
		end
	end

	for i = 1, 3 do
		local color = if i == 1 then Color3.fromRGB(127, 227, 240) else GameConfig.PALETTE.BrightGold
		local fadeTime = 0.25 + (i - 1) * 0.04
		local baseTransparency = 0.42 + (i - 1) * 0.12
		local offset = CFrame.new(0, 0, i * 2.4)

		if #bodyParts > 0 then
			for _, bp in ipairs(bodyParts) do
				local ghost = makeVFXPart(
					"DashGhost",
					color,
					bp.Size,
					bp.CFrame * offset,
					Enum.PartType.Block,
					baseTransparency
				)
				TweenService:Create(ghost, TweenInfo.new(fadeTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Transparency = 1,
					Size = bp.Size * 0.9,
				}):Play()
				Debris:AddItem(ghost, fadeTime + 0.05)
			end
		else
			local ghost = makeVFXPart(
				"DashGhost",
				color,
				Vector3.new(2.0, 4.4, 1.2),
				hrp.CFrame * offset,
				Enum.PartType.Block,
				baseTransparency
			)
			TweenService:Create(ghost, TweenInfo.new(fadeTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Transparency = 1,
				Size = Vector3.new(1.5, 4.0, 0.8),
			}):Play()
			Debris:AddItem(ghost, fadeTime + 0.05)
		end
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
			tweenJoint(rShoulder, CFrame.Angles(math.rad(65), math.rad(-55), math.rad(25)), 0.09, 0.18)
			tweenJoint(waist, CFrame.Angles(0, math.rad(-28), 0), 0.09, 0.18)
		else
			tweenJoint(rShoulder, CFrame.Angles(math.rad(135), 0, math.rad(12)), 0.11, 0.2)
			tweenJoint(waist, CFrame.Angles(math.rad(18), 0, 0), 0.11, 0.2)
		end
	elseif animKind == "cast" or animKind == "skill" then
		tweenJoint(rShoulder, CFrame.Angles(math.rad(115), 0, math.rad(-15)), 0.12, 0.26)
		tweenJoint(lShoulder, CFrame.Angles(math.rad(95), 0, math.rad(15)), 0.12, 0.26)
		tweenJoint(waist, CFrame.Angles(math.rad(-10), 0, 0), 0.12, 0.26)
	elseif animKind == "bow" then
		tweenJoint(lShoulder, CFrame.Angles(math.rad(88), math.rad(15), 0), 0.08, 0.18)
		tweenJoint(rShoulder, CFrame.Angles(math.rad(82), math.rad(-35), math.rad(-15)), 0.08, 0.18)
	elseif animKind == "dash" then
		tweenJoint(waist, CFrame.Angles(math.rad(28), 0, 0), 0.08, 0.22)
		spawnDashAfterimages(char)
	end
end

-- Curved parabolic floating damage / heal / gold popup with UIScale punch (1.4x -> 1.0x)
function VFXController.spawnPopup(position: Vector3, text: string, color: Color3, scaleMult: number?)
	local mult = scaleMult or 1.0
	local isCritStyle = mult >= 1.35 or string.find(text, "💥", 1, true) ~= nil
	local spread = Vector3.new((math.random() - 0.5) * 1.8, 0.4, (math.random() - 0.5) * 1.8)
	local startPos = position + spread
	local anchor = makeVFXPart("DmgPopup", color, Vector3.new(0.2, 0.2, 0.2), CFrame.new(startPos), Enum.PartType.Ball, 1)

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.new(0, math.round(150 * mult), 0, math.round(48 * mult))
	gui.AlwaysOnTop = true
	gui.MaxDistance = 130
	gui.Parent = anchor

	local uiScale = Instance.new("UIScale")
	uiScale.Scale = 1.4
	uiScale.Parent = gui

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.TextColor3 = color
	lbl.Font = Enum.Font.GothamBlack
	lbl.TextScaled = true
	lbl.Parent = gui

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(10, 12, 18)
	stroke.Thickness = if isCritStyle then 2.6 else 2.0
	stroke.Transparency = 0.05
	stroke.Parent = lbl

	-- Scale punch 1.4x -> 1.0x
	TweenService:Create(uiScale, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Scale = 1.0,
	}):Play()

	-- Parabolic arc via Heartbeat
	local duration = if isCritStyle then 0.92 else 0.78
	local angle = math.random() * math.pi * 2
	local horizSpeed = (if isCritStyle then 4.5 else 3.2) + math.random() * 2.5
	local vx = math.cos(angle) * horizSpeed
	local vz = math.sin(angle) * horizSpeed
	local vy = (if isCritStyle then 14.5 else 11.5) + math.random() * 2.0
	local gravity = 22.0
	local elapsed = 0

	local conn: RBXScriptConnection? = nil
	conn = RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		if not anchor.Parent or elapsed >= duration then
			if conn then
				conn:Disconnect()
				conn = nil
			end
			return
		end
		local x = startPos.X + vx * elapsed
		local z = startPos.Z + vz * elapsed
		local y = startPos.Y + vy * elapsed - 0.5 * gravity * elapsed * elapsed
		anchor.Position = Vector3.new(x, y, z)
	end)

	-- Fade out during second half of arc
	task.delay(duration * 0.45, function()
		if lbl.Parent then
			TweenService:Create(lbl, TweenInfo.new(duration * 0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				TextTransparency = 1,
			}):Play()
		end
		if stroke.Parent then
			TweenService:Create(stroke, TweenInfo.new(duration * 0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Transparency = 1,
			}):Play()
		end
	end)

	Debris:AddItem(anchor, duration + 0.08)
end

-- Brief white/gold Highlight hit-flash (0.09s) + spark burst on struck enemy model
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
	hl.FillTransparency = if isHeavy then 0.2 else 0.35
	hl.OutlineColor = if isHeavy then GameConfig.PALETTE.SunGold else Color3.new(1, 1, 1)
	hl.OutlineTransparency = 0.05
	hl.Parent = model
	Debris:AddItem(hl, 0.09)

	local pp = model.PrimaryPart
	if pp then
		spawnBurstParticles(pp.Position + Vector3.new(0, 1.0, 0), if isHeavy then GameConfig.PALETTE.BrightGold else Color3.new(1, 1, 1), if isHeavy then 10 else 5, 16)
	end
end

-- Ground Y helper
local function getGroundY(origin: Vector3): number
	local gy = origin.Y - 2.0
	if gy < 0.15 then
		gy = 0.25
	end
	return gy
end

-- Expanding shockwave / spinning geometric rune circle on ground
local function spawnRing(origin: Vector3, radius: number, color: Color3, duration: number, withRuneSpin: boolean?)
	local groundY = getGroundY(origin)
	local ring = makeVFXPart(
		"SkillRing",
		color,
		Vector3.new(0.35, 2, 2),
		CFrame.new(origin.X, groundY, origin.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Enum.PartType.Cylinder,
		0.18
	)
	TweenService:Create(ring, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.10, radius * 2, radius * 2),
		Transparency = 1,
	}):Play()
	Debris:AddItem(ring, duration + 0.05)

	if withRuneSpin then
		-- Concentric inner ring + two counter-rotating rune square frames
		local innerRing = makeVFXPart(
			"RuneInnerRing",
			color:Lerp(Color3.new(1, 1, 1), 0.45),
			Vector3.new(0.18, radius * 0.65, radius * 0.65),
			CFrame.new(origin.X, groundY + 0.04, origin.Z) * CFrame.Angles(0, 0, math.rad(90)),
			Enum.PartType.Cylinder,
			0.35
		)
		TweenService:Create(innerRing, TweenInfo.new(duration * 1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(0.08, radius * 1.35, radius * 1.35),
			Transparency = 1,
		}):Play()
		Debris:AddItem(innerRing, duration * 1.15 + 0.05)

		for i = 1, 2 do
			local rune = makeVFXPart(
				"RuneSquare",
				if i == 1 then color:Lerp(Color3.new(1, 1, 1), 0.35) else color,
				Vector3.new(radius * (if i == 1 then 1.08 else 0.78), 0.14, radius * (if i == 1 then 1.08 else 0.78)),
				CFrame.new(origin.X, groundY + 0.06 + i * 0.02, origin.Z) * CFrame.Angles(0, math.rad(if i == 1 then 0 else 45), 0),
				Enum.PartType.Block,
				0.38
			)
			local rotDir = if i == 1 then 1 else -1
			TweenService:Create(rune, TweenInfo.new(duration * 1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CFrame = rune.CFrame * CFrame.Angles(0, math.rad(150 * rotDir), 0),
				Transparency = 1,
			}):Play()
			Debris:AddItem(rune, duration * 1.25 + 0.05)
		end
	end
end

-- Golden solar pillar + expanding radial ground crack ring (for slams/ultimates)
local function spawnSolarPillarAndCracks(origin: Vector3, radius: number, color: Color3, duration: number)
	local groundY = getGroundY(origin)
	local pillar = makeVFXPart(
		"SolarPillar",
		color,
		Vector3.new(44, radius * 0.55, radius * 0.55),
		CFrame.new(origin.X, groundY + 22, origin.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Enum.PartType.Cylinder,
		0.15
	)
	local core = makeVFXPart(
		"SolarPillarCore",
		Color3.new(1, 1, 1),
		Vector3.new(46, radius * 0.24, radius * 0.24),
		CFrame.new(origin.X, groundY + 23, origin.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Enum.PartType.Cylinder,
		0.08
	)
	TweenService:Create(pillar, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(44, radius * 1.35, radius * 1.35),
		Transparency = 1,
	}):Play()
	TweenService:Create(core, TweenInfo.new(duration * 0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(46, 0.2, 0.2),
		Transparency = 1,
	}):Play()
	Debris:AddItem(pillar, duration + 0.05)
	Debris:AddItem(core, duration + 0.05)

	-- Radial glowing ground crack spokes
	local crackCount = 8
	for i = 1, crackCount do
		local ang = (i / crackCount) * math.pi * 2 + (math.random() - 0.5) * 0.25
		local dir = Vector3.new(math.cos(ang), 0, math.sin(ang))
		local startPt = Vector3.new(origin.X, groundY + 0.08, origin.Z) + dir * 1.5
		local crack = makeVFXPart(
			"GroundCrack",
			if i % 2 == 0 then color else Color3.fromRGB(255, 235, 160),
			Vector3.new(0.45, 0.14, 1.0),
			CFrame.lookAt(startPt, startPt + dir),
			Enum.PartType.Block,
			0.12
		)
		local targetLen = radius * (0.85 + math.random() * 0.35)
		local endCenter = Vector3.new(origin.X, groundY + 0.08, origin.Z) + dir * (targetLen * 0.5)
		TweenService:Create(crack, TweenInfo.new(duration * 0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(0.65, 0.14, targetLen),
			CFrame = CFrame.lookAt(endCenter, endCenter + dir),
		}):Play()
		task.delay(duration * 0.55, function()
			if crack.Parent then
				TweenService:Create(crack, TweenInfo.new(duration * 0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					Transparency = 1,
				}):Play()
			end
		end)
		Debris:AddItem(crack, duration * 1.25 + 0.05)
	end
end

-- Spinning Cyclone wind/fire blades around the caster (Whirlwind / Cinder Cleave)
local function spawnCycloneBlades(origin: Vector3, radius: number, color: Color3, duration: number, bladeCount: number)
	local groundY = getGroundY(origin)
	local pivot = Vector3.new(origin.X, groundY + 2.0, origin.Z)

	for i = 1, bladeCount do
		local startAng = (i / bladeCount) * math.pi * 2
		local outer = makeVFXPart(
			"CycloneBladeOuter",
			color,
			Vector3.new(radius * 0.85, 0.28, 3.6),
			CFrame.new(pivot) * CFrame.Angles(0, startAng, 0) * CFrame.new(radius * 0.55, 0, 0),
			Enum.PartType.Block,
			0.18
		)
		local inner = makeVFXPart(
			"CycloneBladeInner",
			Color3.new(1, 1, 1),
			Vector3.new(radius * 0.6, 0.18, 1.8),
			CFrame.new(pivot) * CFrame.Angles(0, startAng, 0) * CFrame.new(radius * 0.5, 0.08, 0),
			Enum.PartType.Block,
			0.12
		)
		local elapsed = 0
		local conn: RBXScriptConnection? = nil
		conn = RunService.Heartbeat:Connect(function(dt: number)
			elapsed += dt
			if not outer.Parent or elapsed >= duration then
				if conn then
					conn:Disconnect()
					conn = nil
				end
				return
			end
			local t = elapsed / duration
			local curAng = startAng + elapsed * 14.0
			local curRad = radius * (0.45 + 0.55 * t)
			outer.CFrame = CFrame.new(pivot + Vector3.new(0, math.sin(elapsed * 12 + i) * 0.4, 0))
				* CFrame.Angles(0, curAng, math.rad(10))
				* CFrame.new(curRad * 0.55, 0, 0)
			inner.CFrame = CFrame.new(pivot + Vector3.new(0, math.sin(elapsed * 12 + i) * 0.4 + 0.08, 0))
				* CFrame.Angles(0, curAng, math.rad(10))
				* CFrame.new(curRad * 0.5, 0, 0)
			outer.Transparency = 0.18 + t * 0.82
			inner.Transparency = 0.12 + t * 0.88
		end)
		Debris:AddItem(outer, duration + 0.06)
		Debris:AddItem(inner, duration + 0.06)
	end
end

-- Frost crystal spikes erupting from the ground (Frost Nova)
local function spawnFrostSpikes(origin: Vector3, radius: number, color: Color3, count: number)
	local groundY = getGroundY(origin)
	for i = 1, count do
		local ang = (i / count) * math.pi * 2 + (math.random() - 0.5) * 0.2
		local dist = radius * (0.48 + math.random() * 0.35)
		local basePt = Vector3.new(origin.X + math.cos(ang) * dist, groundY - 0.8, origin.Z + math.sin(ang) * dist)
		local height = 3.8 + math.random() * 2.8
		local width = 1.0 + math.random() * 0.7
		local tilt = CFrame.Angles(math.sin(ang) * math.rad(18), ang, -math.cos(ang) * math.rad(18))
		local spike = makeVFXPart(
			"FrostSpike",
			if i % 2 == 0 then Color3.fromRGB(160, 238, 255) else color,
			Vector3.new(width, height, width),
			CFrame.new(basePt) * tilt,
			Enum.PartType.Block,
			0.18
		)
		spike.Material = Enum.Material.Neon
		local peakPt = Vector3.new(basePt.X, groundY + height * 0.42, basePt.Z)
		TweenService:Create(spike, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			CFrame = CFrame.new(peakPt) * tilt,
		}):Play()
		task.delay(0.45, function()
			if spike.Parent then
				TweenService:Create(spike, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					Transparency = 1,
					Size = Vector3.new(width * 0.4, height * 0.2, width * 0.4),
					CFrame = CFrame.new(basePt) * tilt,
				}):Play()
			end
		end)
		Debris:AddItem(spike, 0.85)
	end
end

-- Chain-lightning Beams connecting nearby targets or radiating outward
local function spawnChainLightning(origin: Vector3, radius: number, color: Color3, duration: number)
	local pts: { Vector3 } = { origin + Vector3.new(0, 1.5, 0) }
	local enemiesFolder = workspace:FindFirstChild("Enemies")
	if enemiesFolder then
		for _, child in ipairs(enemiesFolder:GetChildren()) do
			if child:IsA("Model") and child.PrimaryPart then
				local p = child.PrimaryPart.Position + Vector3.new(0, 1.5, 0)
				if (p - origin).Magnitude <= radius * 1.4 then
					table.insert(pts, p)
					if #pts >= 5 then
						break
					end
				end
			end
		end
	end

	-- Fallback: radiate outward if no nearby enemies
	if #pts == 1 then
		for i = 1, 4 do
			local ang = (i / 4) * math.pi * 2 + math.random() * 0.5
			table.insert(pts, origin + Vector3.new(math.cos(ang) * radius * 0.9, 1.2 + math.random() * 1.5, math.sin(ang) * radius * 0.9))
		end
	end

	for i = 2, #pts do
		local fromPt = if #pts <= 3 then pts[1] else pts[i - 1]
		local toPt = pts[i]
		local aStart = makeVFXPart("LightningA", color, Vector3.new(0.2, 0.2, 0.2), CFrame.new(fromPt), Enum.PartType.Ball, 1)
		local aEnd = makeVFXPart("LightningB", color, Vector3.new(0.2, 0.2, 0.2), CFrame.new(toPt), Enum.PartType.Ball, 1)
		local att0 = Instance.new("Attachment", aStart)
		local att1 = Instance.new("Attachment", aEnd)

		local beam = Instance.new("Beam")
		beam.Attachment0 = att0
		beam.Attachment1 = att1
		beam.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(0.4, color),
			ColorSequenceKeypoint.new(1, Color3.new(1, 1, 1)),
		})
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.Width0 = 0.75
		beam.Width1 = 0.45
		beam.Segments = 12
		beam.CurveSize0 = (math.random() - 0.5) * 6.0
		beam.CurveSize1 = (math.random() - 0.5) * 6.0
		beam.FaceCamera = true
		beam.Transparency = NumberSequence.new(0.05, 0.15)
		beam.Parent = aStart

		spawnBurstParticles(toPt, color, 8, 16)

		task.delay(duration * 0.4, function()
			if beam.Parent then
				beam.CurveSize0 = (math.random() - 0.5) * 5.0
				beam.CurveSize1 = (math.random() - 0.5) * 5.0
				beam.Width0 = 0.35
				beam.Width1 = 0.2
			end
		end)
		Debris:AddItem(aStart, duration + 0.05)
		Debris:AddItem(aEnd, duration + 0.05)
	end
end

-- Piercing energy Beam lance (Sky Piercer)
local function spawnPiercingBeam(origin: Vector3, dir: Vector3, color: Color3, length: number, duration: number)
	local flat = Vector3.new(dir.X, 0, dir.Z)
	if flat.Magnitude < 0.05 then
		flat = Vector3.new(0, 0, -1)
	else
		flat = flat.Unit
	end
	local p0 = origin + Vector3.new(0, 1.5, 0)
	local p1 = p0 + flat * length
	local aStart = makeVFXPart("PierceA", color, Vector3.new(0.2, 0.2, 0.2), CFrame.new(p0), Enum.PartType.Ball, 1)
	local aEnd = makeVFXPart("PierceB", color, Vector3.new(0.2, 0.2, 0.2), CFrame.new(p1), Enum.PartType.Ball, 1)
	local att0 = Instance.new("Attachment", aStart)
	local att1 = Instance.new("Attachment", aEnd)
	local beam = Instance.new("Beam")
	beam.Attachment0 = att0
	beam.Attachment1 = att1
	beam.LightEmission = 1
	beam.Width0 = 2.8
	beam.Width1 = 1.6
	beam.FaceCamera = true
	beam.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
	beam.Parent = aStart
	spawnBurstParticles(p0 + flat * (length * 0.5), color, 16, 22)
	spawnLightFlash(p0 + flat * 10, color, 4.0, 26, duration)
	Debris:AddItem(aStart, duration + 0.05)
	Debris:AddItem(aEnd, duration + 0.05)
end

-- Meteor / Arrow streak from sky with blazing Trail + PointLight
local function spawnSkyStreaks(center: Vector3, color: Color3, count: number, isArrow: boolean)
	for i = 1, count do
		local ang = (i / count) * math.pi * 2 + math.random() * 0.4
		local off = Vector3.new(math.cos(ang) * math.random(2, 9), 0, math.sin(ang) * math.random(2, 9))
		local hitPt = Vector3.new(center.X, 0.4, center.Z) + off
		local startPt = hitPt + Vector3.new(if isArrow then -8 else -12, if isArrow then 24 else 34, -6)

		local streak = makeVFXPart(
			"SkyStreak",
			color,
			if isArrow then Vector3.new(0.32, 0.32, 3.8) else Vector3.new(2.1, 2.1, 2.1),
			CFrame.lookAt(startPt, hitPt),
			if isArrow then Enum.PartType.Block else Enum.PartType.Ball,
			0.08
		)
		local a0 = Instance.new("Attachment", streak)
		a0.Position = Vector3.new(0, 0.45, 0)
		local a1 = Instance.new("Attachment", streak)
		a1.Position = Vector3.new(0, -0.45, 0)
		local trail = Instance.new("Trail", streak)
		trail.Attachment0 = a0
		trail.Attachment1 = a1
		trail.Lifetime = 0.3
		trail.LightEmission = 1
		trail.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
		trail.Transparency = NumberSequence.new(0.08, 1)

		local pl = Instance.new("PointLight", streak)
		pl.Color = color
		pl.Brightness = if isArrow then 1.6 else 3.2
		pl.Range = if isArrow then 10 else 18

		local delayTime = (i - 1) * 0.06
		task.delay(delayTime, function()
			if not streak.Parent then
				return
			end
			TweenService:Create(streak, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				CFrame = CFrame.lookAt(hitPt, hitPt + (hitPt - startPt).Unit),
			}):Play()
			task.delay(0.22, function()
				spawnBurstParticles(hitPt, color, if isArrow then 8 else 18, if isArrow then 16 else 24)
				spawnLightFlash(hitPt + Vector3.new(0, 1.5, 0), color, if isArrow then 1.8 else 3.6, if isArrow then 12 else 20, 0.3)
				if not isArrow then
					spawnRing(hitPt + Vector3.new(0, 2.0, 0), 6.5, color, 0.38, false)
				end
			end)
		end)
		Debris:AddItem(streak, delayTime + 0.38)
	end
end

-- Upgraded layered basic attack slash arcs / projectiles with Trails & PointLights
local function spawnBasicEffect(payload: any)
	local origin: Vector3 = payload.origin
	local dir: Vector3 = payload.dir or Vector3.new(0, 0, -1)
	local classId: string = payload.classId or "knight"
	local range: number = payload.range or 12

	if classId == "knight" then
		-- Double glowing crescent slash arcs (inner white-hot core + outer gold/crimson Neon wave) + sparks
		local tiltAngle = math.rad(if comboIndex == 1 then 14 else -22)
		local slashOuter = makeVFXPart(
			"SlashArcOuter",
			if comboIndex == 1 then GameConfig.PALETTE.BrightGold else Color3.fromRGB(255, 110, 62),
			Vector3.new(9.6, 0.34, 5.2),
			CFrame.lookAt(origin + dir * 5.2, origin + dir * 10) * CFrame.Angles(0, 0, tiltAngle),
			Enum.PartType.Block,
			0.16
		)
		local slashInner = makeVFXPart(
			"SlashArcInner",
			Color3.new(1, 1, 1),
			Vector3.new(7.2, 0.22, 3.4),
			slashOuter.CFrame * CFrame.new(0, 0.1, -0.6),
			Enum.PartType.Block,
			0.08
		)
		TweenService:Create(slashOuter, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(13.0, 0.08, 7.6),
			Transparency = 1,
		}):Play()
		TweenService:Create(slashInner, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(10.0, 0.05, 5.5),
			Transparency = 1,
		}):Play()
		spawnBurstParticles(origin + dir * 6.0, GameConfig.PALETTE.BrightGold, 12, 20)
		spawnLightFlash(origin + dir * 5.0, GameConfig.PALETTE.BrightGold, 3.2, 16, 0.22)
		Debris:AddItem(slashOuter, 0.24)
		Debris:AddItem(slashInner, 0.18)
	else
		local color = if classId == "mage" then Color3.fromRGB(74, 163, 255) else Color3.fromRGB(76, 209, 124)
		local bolt = makeVFXPart(
			"Projectile",
			color,
			if classId == "mage" then Vector3.new(1.3, 1.3, 1.3) else Vector3.new(0.32, 0.32, 3.4),
			CFrame.lookAt(origin, origin + dir * range),
			if classId == "mage" then Enum.PartType.Ball else Enum.PartType.Block,
			0.06
		)
		local a0 = Instance.new("Attachment", bolt)
		a0.Position = Vector3.new(0, 0.38, 0)
		local a1 = Instance.new("Attachment", bolt)
		a1.Position = Vector3.new(0, -0.38, 0)
		local trail = Instance.new("Trail", bolt)
		trail.Attachment0 = a0
		trail.Attachment1 = a1
		trail.Lifetime = 0.24
		trail.LightEmission = 1
		trail.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
		trail.Transparency = NumberSequence.new(0.12, 1)

		local pl = Instance.new("PointLight", bolt)
		pl.Color = color
		pl.Brightness = 2.4
		pl.Range = 14

		local dest = origin + dir * range
		TweenService:Create(bolt, TweenInfo.new(0.22, Enum.EasingStyle.Linear), {
			CFrame = CFrame.lookAt(dest, dest + dir * 5),
			Transparency = 0.85,
		}):Play()
		task.delay(0.2, function()
			spawnBurstParticles(dest, color, 8, 16)
		end)
		Debris:AddItem(bolt, 0.28)
	end
end

-- PoE-Style Vertical Loot Beam (0.7x24 studs + core + rising sparkles + pulsing ground ring + auto-magnet orb)
local function spawnLootBeam(payload: any)
	local pos: Vector3 = payload.position or Vector3.zero
	local rarity: string = payload.rarity or "common"
	local label: string = payload.label or "Loot"
	local targetUserId: number? = payload.userId
	local rarDef = GameConfig.RARITIES[rarity]
	local color = if rarDef then rarDef.color else GameConfig.PALETTE.BrightGold

	local beamPos = Vector3.new(pos.X, 12, pos.Z)
	local beam = makeVFXPart(
		"LootBeam",
		color,
		Vector3.new(24, 0.7, 0.7),
		CFrame.new(beamPos) * CFrame.Angles(0, 0, math.rad(90)),
		Enum.PartType.Cylinder,
		0.22
	)
	local coreBeam = makeVFXPart(
		"LootBeamCore",
		Color3.new(1, 1, 1),
		Vector3.new(24, 0.22, 0.22),
		CFrame.new(beamPos) * CFrame.Angles(0, 0, math.rad(90)),
		Enum.PartType.Cylinder,
		0.15
	)

	-- Expanding/pulsing ground ring colored by rarity
	local groundRing = makeVFXPart(
		"LootGroundRing",
		color,
		Vector3.new(0.16, 2.2, 2.2),
		CFrame.new(pos.X, 0.22, pos.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Enum.PartType.Cylinder,
		0.18
	)
	TweenService:Create(groundRing, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.12, 6.2, 6.2),
		Transparency = 0.42,
	}):Play()

	local pl = Instance.new("PointLight", beam)
	pl.Color = color
	pl.Brightness = 3.5
	pl.Range = 20

	local em = Instance.new("ParticleEmitter", groundRing)
	em.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	em.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
	em.Size = NumberSequence.new(0.45, 0)
	em.Lifetime = NumberRange.new(0.6, 1.1)
	em.Speed = NumberRange.new(4, 9)
	em.EmissionDirection = Enum.NormalId.Right -- Cylinder rotated 90° on Z -> +Right is world +Up
	em.SpreadAngle = Vector2.new(18, 18)
	em.Rate = 28
	em.LightEmission = 1

	local gui = Instance.new("BillboardGui", beam)
	gui.Size = UDim2.new(0, 180, 0, 34)
	gui.StudsOffset = Vector3.new(0, 4.2, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 90
	local txt = Instance.new("TextLabel", gui)
	txt.Size = UDim2.fromScale(1, 1)
	txt.BackgroundColor3 = GameConfig.PALETTE.DeepObsidian
	txt.BackgroundTransparency = 0.18
	txt.TextColor3 = color
	txt.Font = Enum.Font.GothamBold
	txt.TextScaled = true
	txt.Text = label
	Instance.new("UICorner", txt).CornerRadius = UDim.new(0, 5)
	local st = Instance.new("UIStroke", txt)
	st.Color = color
	st.Thickness = 2.0

	VFXController.playSound("loot")

	-- After 1.2s linger, fade beam & ring and magnet-fly glowing orb into player's chest (0.45s)
	task.delay(1.2, function()
		if beam.Parent then
			TweenService:Create(beam, TweenInfo.new(0.35), { Transparency = 1 }):Play()
		end
		if coreBeam.Parent then
			TweenService:Create(coreBeam, TweenInfo.new(0.35), { Transparency = 1 }):Play()
		end
		if groundRing.Parent then
			TweenService:Create(groundRing, TweenInfo.new(0.35), { Transparency = 1 }):Play()
			em.Rate = 0
		end
		local plr = if targetUserId then Players:GetPlayerByUserId(targetUserId) else localPlayer
		local hrp = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local orb = makeVFXPart("LootOrb", color, Vector3.new(1.15, 1.15, 1.15), CFrame.new(pos.X, 1.8, pos.Z), Enum.PartType.Ball, 0.05)
		local orbPl = Instance.new("PointLight", orb)
		orbPl.Color = color
		orbPl.Brightness = 2.4
		orbPl.Range = 12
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
	Debris:AddItem(coreBeam, 1.85)
	Debris:AddItem(groundRing, 1.85)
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
			VFXController.spawnPopup(pos, "💥 " .. tostring(amt) .. "!", Color3.fromRGB(255, 192, 52), GameConfig.COMBAT.CritScale)
			VFXController.playSound("crit")
			VFXController.shake(GameConfig.COMBAT.ShakeHeavy, 0.18)
			VFXController.hitstop()
		else
			VFXController.spawnPopup(pos, tostring(amt), Color3.new(1, 1, 1), if payload.isHeavy then 1.2 else 1.0)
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
		local color = resolveClassColor(payload.classId, payload.subclassId)
		local origin = payload.origin or Vector3.zero
		local radius = payload.radius or 14
		local skId = payload.skillId or ""

		-- Base ground shockwave + spinning rune circle + light flash + spark burst
		spawnRing(origin, radius, color, 0.58, true)
		spawnLightFlash(origin + Vector3.new(0, 2.2, 0), color, 3.8, radius * 1.5, 0.45)
		spawnBurstParticles(origin + Vector3.new(0, 0.6, 0), color, 18, 22)

		-- Skill-specific multi-layered PoE VFX
		if skId == "whirlwind" then
			spawnCycloneBlades(origin, radius, Color3.fromRGB(255, 165, 62), 0.55, 3)
			spawnBurstParticles(origin + Vector3.new(0, 1.5, 0), GameConfig.PALETTE.BrightGold, 22, 24)
		elseif skId == "cinder_cleave" then
			spawnCycloneBlades(origin, radius * 1.1, Color3.fromRGB(255, 88, 38), 0.5, 4)
			spawnSolarPillarAndCracks(origin, radius, Color3.fromRGB(255, 102, 42), 0.55)
		elseif skId == "sunbreaker" or skId == "dawn_bastion" then
			spawnSolarPillarAndCracks(origin, radius, if skId == "dawn_bastion" then Color3.fromRGB(255, 225, 125) else GameConfig.PALETTE.BrightGold, 0.68)
			if payload.userId == localPlayer.UserId then
				VFXController.shake(GameConfig.COMBAT.ShakeHeavy, 0.25)
				VFXController.hitstop()
			end
		elseif skId == "aegis" then
			local dome = makeVFXPart("AegisDome", GameConfig.PALETTE.BrightGold, Vector3.new(4, 4, 4), CFrame.new(origin + Vector3.new(0, 1.2, 0)), Enum.PartType.Ball, 0.45)
			TweenService:Create(dome, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = Vector3.new(10.5, 10.5, 10.5),
				Transparency = 1,
			}):Play()
			Debris:AddItem(dome, 0.5)
		elseif skId == "frostnova" then
			spawnFrostSpikes(origin, radius, Color3.fromRGB(96, 204, 255), 8)
			spawnBurstParticles(origin + Vector3.new(0, 0.8, 0), Color3.fromRGB(165, 238, 255), 24, 22)
		elseif skId == "starfall" then
			spawnSkyStreaks(origin, Color3.fromRGB(255, 164, 64), 4, false)
			spawnChainLightning(origin, radius, Color3.fromRGB(127, 227, 240), 0.35)
		elseif skId == "supernova" then
			spawnSkyStreaks(origin, Color3.fromRGB(165, 110, 255), 6, false)
			spawnSolarPillarAndCracks(origin, radius * 1.1, Color3.fromRGB(130, 195, 255), 0.72)
			spawnChainLightning(origin, radius * 1.2, Color3.fromRGB(127, 227, 240), 0.45)
			if payload.userId == localPlayer.UserId then
				VFXController.shake(0.8, 0.28)
				VFXController.hitstop()
			end
		elseif skId == "blink" or skId == "chrono_rift" then
			spawnChainLightning(origin, radius, if skId == "chrono_rift" then Color3.fromRGB(185, 103, 255) else Color3.fromRGB(127, 227, 240), 0.38)
		elseif skId == "volley" or skId == "barrage" or skId == "phantom_volley" then
			spawnSkyStreaks(origin, if skId == "phantom_volley" then Color3.fromRGB(165, 130, 255) else Color3.fromRGB(76, 209, 124), 5, true)
		elseif skId == "windtrap" then
			spawnCycloneBlades(origin, radius * 0.7, Color3.fromRGB(76, 209, 124), 0.75, 2)
		elseif skId == "sky_piercer" then
			spawnPiercingBeam(origin, payload.dir or Vector3.new(0, 0, -1), Color3.fromRGB(76, 209, 124), 48, 0.38)
			if payload.userId == localPlayer.UserId then
				VFXController.shake(GameConfig.COMBAT.ShakeHeavy, 0.22)
				VFXController.hitstop()
			end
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
		local origin = payload.origin or Vector3.zero
		spawnRing(origin, 6.2, Color3.fromRGB(127, 227, 240), 0.3, false)
		spawnBurstParticles(origin + Vector3.new(0, 0.6, 0), Color3.fromRGB(127, 227, 240), 14, 18)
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
		spawnSolarPillarAndCracks(payload.position or Vector3.zero, 20, GameConfig.PALETTE.StaggerYellow, 0.65)
		spawnRing(payload.position or Vector3.zero, 20, GameConfig.PALETTE.StaggerYellow, 0.65, true)
		spawnLightFlash((payload.position or Vector3.zero) + Vector3.new(0, 4, 0), GameConfig.PALETTE.StaggerYellow, 4.5, 30, 0.5)
		VFXController.spawnPopup((payload.position or Vector3.zero) + Vector3.new(0, 6, 0), "STAGGER BREAK!", GameConfig.PALETTE.StaggerYellow, 1.55)
		VFXController.playSound("bossRoar")
		VFXController.shake(0.85, 0.3)
		VFXController.hitstop()
	end
end

return VFXController
