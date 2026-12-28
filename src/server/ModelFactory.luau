--!strict
-- ModelFactory.luau
-- Procedural 3D voxel/blocky rigs for NPCs, Monsters, Bosses, Held Weapons (with Forge VFX), and Aether Spirit Pets.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local ItemDatabase = require(Shared:WaitForChild("ItemDatabase"))

local ModelFactory = {}

local function makePart(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = if props.Anchored ~= nil then props.Anchored else false
	p.Locked = true
	p.CanCollide = if props.CanCollide ~= nil then props.CanCollide else false
	p.Massless = if props.Massless ~= nil then props.Massless else true
	p.CastShadow = if props.CastShadow ~= nil then props.CastShadow else true
	p.Size = props.Size or Vector3.new(1, 1, 1)
	p.Color = props.Color or Color3.fromRGB(200, 200, 200)
	p.Material = props.Material or Enum.Material.SmoothPlastic
	p.Shape = props.Shape or Enum.PartType.Block
	p.Transparency = props.Transparency or 0
	p.Name = props.Name or "Part"
	if props.CFrame then
		p.CFrame = props.CFrame
	end
	if props.Parent then
		p.Parent = props.Parent
	end
	return p
end

local function weld(a: BasePart, b: BasePart): WeldConstraint
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = a
	return w
end

-- Overhead BillboardGui for NPCs
local function attachNpcTag(head: BasePart, name: string, role: string, accent: Color3)
	local gui = Instance.new("BillboardGui")
	gui.Name = "NameTag"
	gui.Size = UDim2.fromScale(5.5, 1.35)
	gui.StudsOffset = Vector3.new(0, 3.8, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 42
	gui.LightInfluence = 0
	gui.Parent = head

	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = GameConfig.PALETTE.DeepObsidian
	frame.BackgroundTransparency = 0.25
	frame.BorderSizePixel = 0
	frame.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = frame

	local stroke = Instance.new("UIStroke")
	stroke.Color = accent
	stroke.Thickness = 1.5
	stroke.Parent = frame

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(1, -8, 0.56, 0)
	nameLbl.Position = UDim2.new(0, 4, 0.04, 0)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Text = name
	nameLbl.TextColor3 = GameConfig.PALETTE.Cream
	nameLbl.TextScaled = true
	nameLbl.Font = Enum.Font.GothamBold
	nameLbl.Parent = frame

	local roleLbl = Instance.new("TextLabel")
	roleLbl.Size = UDim2.new(1, -8, 0.36, 0)
	roleLbl.Position = UDim2.new(0, 4, 0.58, 0)
	roleLbl.BackgroundTransparency = 1
	roleLbl.Text = role
	roleLbl.TextColor3 = GameConfig.PALETTE.BrightGold
	roleLbl.TextScaled = true
	roleLbl.Font = Enum.Font.GothamMedium
	roleLbl.Parent = frame
end

-- Procedural NPC Rig with idle breathing, ProximityPrompt, and overhead tag
function ModelFactory.createNPC(config: {
	id: string,
	name: string,
	role: string,
	actionText: string,
	cframe: CFrame,
	bodyColor: Color3,
	accentColor: Color3,
	skinColor: Color3?,
	hatColor: Color3?,
	parent: Instance,
}): Model
	local model = Instance.new("Model")
	model.Name = "NPC_" .. config.id
	model:SetAttribute("NpcId", config.id)

	local hrp = makePart({
		Name = "HumanoidRootPart",
		Size = Vector3.new(2, 2, 1),
		Transparency = 1,
		Anchored = true,
		CanCollide = false,
		CFrame = config.cframe + Vector3.new(0, 3, 0),
		Parent = model,
	})
	model.PrimaryPart = hrp

	local torso = makePart({
		Name = "Torso",
		Size = Vector3.new(2, 2.2, 1.1),
		Color = config.bodyColor,
		Anchored = true,
		CanCollide = true,
		CFrame = hrp.CFrame,
		Parent = model,
	})

	local head = makePart({
		Name = "Head",
		Size = Vector3.new(1.4, 1.4, 1.4),
		Color = config.skinColor or Color3.fromRGB(238, 206, 178),
		Anchored = true,
		CFrame = hrp.CFrame * CFrame.new(0, 1.85, 0),
		Parent = model,
	})

	-- Simple voxel eyes
	for _, xOff in ipairs({ -0.32, 0.32 }) do
		makePart({
			Name = "Eye",
			Size = Vector3.new(0.22, 0.24, 0.1),
			Color = Color3.fromRGB(20, 24, 34),
			Anchored = true,
			CFrame = head.CFrame * CFrame.new(xOff, 0.1, -0.7),
			Parent = model,
		})
	end

	-- Optional hat/crown/hood
	if config.hatColor then
		makePart({
			Name = "Hat",
			Size = Vector3.new(1.6, 0.55, 1.6),
			Color = config.hatColor,
			Material = Enum.Material.Fabric,
			Anchored = true,
			CFrame = head.CFrame * CFrame.new(0, 0.85, 0),
			Parent = model,
		})
	end

	-- Legs
	for _, xOff in ipairs({ -0.5, 0.5 }) do
		makePart({
			Name = "Leg",
			Size = Vector3.new(0.85, 1.9, 0.9),
			Color = Color3.fromRGB(36, 40, 52),
			Anchored = true,
			CFrame = hrp.CFrame * CFrame.new(xOff, -2.0, 0),
			Parent = model,
		})
	end

	-- Arms
	for _, xOff in ipairs({ -1.4, 1.4 }) do
		makePart({
			Name = "Arm",
			Size = Vector3.new(0.75, 1.9, 0.8),
			Color = config.bodyColor:Lerp(config.accentColor, 0.25),
			Anchored = true,
			CFrame = hrp.CFrame * CFrame.new(xOff, 0.05, 0),
			Parent = model,
		})
	end

	-- Accent mantle/trim
	makePart({
		Name = "Sash",
		Size = Vector3.new(2.1, 0.4, 1.2),
		Color = config.accentColor,
		Material = Enum.Material.Neon,
		Anchored = true,
		CFrame = hrp.CFrame * CFrame.new(0, 0.95, 0),
		Parent = model,
	})

	-- ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "InteractPrompt"
	prompt.ObjectText = config.name
	prompt.ActionText = config.actionText
	prompt.MaxActivationDistance = 12
	prompt.HoldDuration = 0
	prompt.RequiresLineOfSight = false
	prompt.Parent = hrp

	attachNpcTag(head, config.name, config.role, config.accentColor)
	model.Parent = config.parent

	-- Subtle idle breathing animation on torso/head
	task.spawn(function()
		local baseTorso = torso.CFrame
		local baseHead = head.CFrame
		local phase = math.random() * 6.28
		while model.Parent do
			local bob = math.sin(os.clock() * 2.1 + phase) * 0.1
			torso.CFrame = baseTorso * CFrame.new(0, bob, 0)
			head.CFrame = baseHead * CFrame.new(0, bob * 1.15, 0)
			task.wait(0.05)
		end
	end)

	return model
end

-- Overhead BillboardGui for Monsters & Bosses (includes Yellow Stagger Bar for bosses)
local function attachEnemyHUD(root: BasePart, name: string, level: number, isBoss: boolean, heightOffset: number)
	local gui = Instance.new("BillboardGui")
	gui.Name = "EnemyHUD"
	gui.Size = if isBoss then UDim2.fromScale(8.0, 1.9) else UDim2.fromScale(4.5, 1.2)
	gui.StudsOffset = Vector3.new(0, heightOffset, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 65
	gui.LightInfluence = 0
	gui.Parent = root

	local bg = Instance.new("Frame")
	bg.Name = "Container"
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = GameConfig.PALETTE.DeepObsidian
	bg.BackgroundTransparency = 0.25
	bg.BorderSizePixel = 0
	bg.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = bg

	local stroke = Instance.new("UIStroke")
	stroke.Color = if isBoss then GameConfig.PALETTE.SunGold else Color3.fromRGB(70, 78, 98)
	stroke.Thickness = if isBoss then 2 else 1.2
	stroke.Parent = bg

	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.Size = UDim2.new(1, -8, if isBoss then 0.38 else 0.5, 0)
	title.Position = UDim2.new(0, 4, 0.04, 0)
	title.BackgroundTransparency = 1
	title.Text = string.format("%s  [Lv.%d]", name, level)
	title.TextColor3 = if isBoss then GameConfig.PALETTE.BrightGold else GameConfig.PALETTE.Cream
	title.TextScaled = true
	title.Font = Enum.Font.GothamBold
	title.Parent = bg

	local hpBack = Instance.new("Frame")
	hpBack.Name = "HpBack"
	hpBack.Size = UDim2.new(1, -12, if isBoss then 0.24 else 0.3, 0)
	hpBack.Position = UDim2.new(0, 6, if isBoss then 0.44 else 0.58, 0)
	hpBack.BackgroundColor3 = GameConfig.PALETTE.SlateNight
	hpBack.BorderSizePixel = 0
	hpBack.Parent = bg

	local hpFill = Instance.new("Frame")
	hpFill.Name = "HpFill"
	hpFill.Size = UDim2.fromScale(1, 1)
	hpFill.BackgroundColor3 = if isBoss then Color3.fromRGB(235, 64, 52) else Color3.fromRGB(220, 74, 62)
	hpFill.BorderSizePixel = 0
	hpFill.Parent = hpBack

	if isBoss then
		local staggerBack = Instance.new("Frame")
		staggerBack.Name = "StaggerBack"
		staggerBack.Size = UDim2.new(1, -12, 0.16, 0)
		staggerBack.Position = UDim2.new(0, 6, 0.74, 0)
		staggerBack.BackgroundColor3 = GameConfig.PALETTE.SlateNight
		staggerBack.BorderSizePixel = 0
		staggerBack.Parent = bg

		local staggerFill = Instance.new("Frame")
		staggerFill.Name = "StaggerFill"
		staggerFill.Size = UDim2.fromScale(0, 1)
		staggerFill.BackgroundColor3 = GameConfig.PALETTE.StaggerYellow
		staggerFill.BorderSizePixel = 0
		staggerFill.Parent = staggerBack
	end

	return gui
end

-- Procedural Monster / Boss 3D Rig
function ModelFactory.createEnemy(def: any, level: number, position: Vector3, isBoss: boolean, isElite: boolean, parent: Instance): Model
	local scale = if isBoss then (def.scale or 2.8) elseif isElite then 1.35 else 1.0
	local color = def.color or Color3.fromRGB(140, 180, 120)
	local model = Instance.new("Model")
	model.Name = (if isBoss then "BOSS_" else "") .. def.id
	model:SetAttribute("EnemyId", def.id)
	model:SetAttribute("IsBoss", isBoss)
	model:SetAttribute("Level", level)
	model:SetAttribute("BaseName", def.name)

	local bodySize = Vector3.new(3, 2.6, 3) * scale
	local root = makePart({
		Name = "HumanoidRootPart",
		Size = bodySize,
		Color = color,
		Material = if def.id == "wisp" then Enum.Material.Neon else Enum.Material.SmoothPlastic,
		Anchored = true,
		CanCollide = false,
		CFrame = CFrame.new(position + Vector3.new(0, bodySize.Y * 0.5, 0)),
		Parent = model,
	})
	model.PrimaryPart = root

	-- Shape customization by archetype (all decorative parts Anchored = true so Model:PivotTo moves the whole rig cleanly)
	if def.id == "slime" or def.id == "mossking" then
		root.Shape = Enum.PartType.Ball
		root.Transparency = 0.15
		root.Material = Enum.Material.Glass
		makePart({
			Name = "SlimeCore",
			Shape = Enum.PartType.Ball,
			Size = bodySize * 0.55,
			Color = color:Lerp(Color3.new(1, 1, 1), 0.25),
			Material = Enum.Material.Neon,
			Anchored = true,
			CFrame = root.CFrame,
			Parent = model,
		})
		if isBoss then
			-- King Slime golden crown
			makePart({
				Name = "Crown",
				Size = Vector3.new(3.2, 1.4, 3.2),
				Color = GameConfig.PALETTE.BrightGold,
				Material = Enum.Material.Metal,
				Anchored = true,
				CFrame = root.CFrame * CFrame.new(0, bodySize.Y * 0.52, 0),
				Parent = model,
			})
		end
	elseif def.id == "bat" then
		root.Size = Vector3.new(1.8, 1.5, 1.8) * scale
		for _, side in ipairs({ -1, 1 }) do
			makePart({
				Name = "Wing",
				Size = Vector3.new(2.8, 0.35, 1.4) * scale,
				Color = color:Lerp(Color3.new(0, 0, 0), 0.25),
				Anchored = true,
				CFrame = root.CFrame * CFrame.new(side * 2.0 * scale, 0.2 * scale, 0),
				Parent = model,
			})
		end
	elseif def.id == "golem" or def.id == "malakor" then
		root.Size = Vector3.new(2.8, 3.6, 2.0) * scale
		root.Material = if isBoss then Enum.Material.Neon else Enum.Material.Slate
		for _, side in ipairs({ -1, 1 }) do
			makePart({
				Name = "Pauldron",
				Size = Vector3.new(1.5, 1.5, 1.6) * scale,
				Color = if isBoss then Color3.fromRGB(185, 103, 255) else color:Lerp(Color3.new(0, 0, 0), 0.2),
				Anchored = true,
				CFrame = root.CFrame * CFrame.new(side * 2.0 * scale, 1.1 * scale, 0),
				Parent = model,
			})
		end
		if isBoss then
			-- Malakor floating halo
			makePart({
				Name = "AetherHalo",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.4, 7.5, 7.5),
				Color = Color3.fromRGB(127, 227, 240),
				Material = Enum.Material.Neon,
				Anchored = true,
				CFrame = root.CFrame * CFrame.new(0, 6.2, 0) * CFrame.Angles(0, 0, math.rad(90)),
				Parent = model,
			})
		end
	elseif def.id == "ignis" then
		root.Size = Vector3.new(7.5, 6.5, 9.5)
		root.Color = Color3.fromRGB(185, 42, 24)
		root.Material = Enum.Material.Basalt
		-- Glowing lava chest & horns
		makePart({
			Name = "LavaCore",
			Size = Vector3.new(4.2, 4.0, 4.2),
			Color = Color3.fromRGB(255, 122, 44),
			Material = Enum.Material.Neon,
			Anchored = true,
			CFrame = root.CFrame * CFrame.new(0, 0.2, -3.0),
			Parent = model,
		})
		for _, side in ipairs({ -1, 1 }) do
			makePart({
				Name = "DragonWing",
				Size = Vector3.new(11, 0.8, 5.5),
				Color = Color3.fromRGB(255, 90, 32),
				Material = Enum.Material.Neon,
				Anchored = true,
				CFrame = root.CFrame * CFrame.new(side * 8.2, 2.5, 1.0) * CFrame.Angles(0, 0, math.rad(side * 22)),
				Parent = model,
			})
			makePart({
				Name = "Horn",
				Size = Vector3.new(1.0, 4.2, 1.0),
				Color = Color3.fromRGB(242, 207, 116),
				Material = Enum.Material.Metal,
				Anchored = true,
				CFrame = root.CFrame * CFrame.new(side * 2.2, 4.4, -3.2) * CFrame.Angles(math.rad(-25), 0, math.rad(side * 15)),
				Parent = model,
			})
		end
	else
		-- Quadruped / humanoid-ish glowing eyes
		for _, side in ipairs({ -1, 1 }) do
			makePart({
				Name = "Eye",
				Size = Vector3.new(0.4, 0.4, 0.2) * scale,
				Color = Color3.fromRGB(255, 240, 120),
				Material = Enum.Material.Neon,
				Anchored = true,
				CFrame = root.CFrame * CFrame.new(side * 0.65 * scale, 0.4 * scale, -bodySize.Z * 0.52),
				Parent = model,
			})
		end
	end

	-- Elite gold highlight
	if isElite then
		local hl = Instance.new("Highlight")
		hl.Name = "EliteGlow"
		hl.FillColor = GameConfig.PALETTE.BrightGold
		hl.FillTransparency = 0.78
		hl.OutlineColor = GameConfig.PALETTE.BrightGold
		hl.OutlineTransparency = 0.1
		hl.Parent = model
	end

	-- Boss ambient PointLight
	if isBoss then
		local light = Instance.new("PointLight")
		light.Color = color
		light.Brightness = 2.5
		light.Range = 28
		light.Parent = root
	end

	attachEnemyHUD(root, (if isElite then "★ " else "") .. def.name, level, isBoss, bodySize.Y * 0.78 + (if isBoss then 3.2 else 1.4))
	model.Parent = parent
	return model
end

-- Update Enemy/Boss overhead HP & Stagger bar
function ModelFactory.updateEnemyHUD(model: Model?, hp: number, maxHp: number, stagger: number?, staggerMax: number?)
	if not model or not model.PrimaryPart then
		return
	end
	local gui = model.PrimaryPart:FindFirstChild("EnemyHUD")
	if not gui then
		return
	end
	local bg = gui:FindFirstChild("Container")
	if not bg then
		return
	end
	local hpBack = bg:FindFirstChild("HpBack")
	if hpBack then
		local fill = hpBack:FindFirstChild("HpFill") :: Frame?
		if fill then
			fill.Size = UDim2.fromScale(math.clamp(hp / math.max(1, maxHp), 0, 1), 1)
		end
	end
	if stagger and staggerMax then
		local stBack = bg:FindFirstChild("StaggerBack")
		if stBack then
			local fill = stBack:FindFirstChild("StaggerFill") :: Frame?
			if fill then
				fill.Size = UDim2.fromScale(math.clamp(stagger / math.max(1, staggerMax), 0, 1), 1)
			end
		end
	end
end

-- Attach 3D Weapon to Player Right Hand/Arm with Rarity tint & Forge VFX (+5..+7 Gold Highlight+Trail, +8..+10 Particles+Light)
function ModelFactory.attachWeapon(character: Model, classId: string, rarityId: string, forgeLv: number)
	local existing = character:FindFirstChild("EquippedWeapon3D")
	if existing then
		existing:Destroy()
	end
	local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm") or character:FindFirstChild("HumanoidRootPart")
	if not hand or not hand:IsA("BasePart") then
		return
	end

	local rar = GameConfig.RARITIES[rarityId] or GameConfig.RARITIES.common
	local color = rar.color
	local f = math.max(0, forgeLv or 0)

	local wepModel = Instance.new("Model")
	wepModel.Name = "EquippedWeapon3D"

	local handle: Part
	local tipOffset: Vector3

	if classId == "mage" then
		handle = makePart({
			Name = "StaffShaft",
			Size = Vector3.new(0.28, 4.8, 0.28),
			Color = Color3.fromRGB(92, 62, 42),
			Material = Enum.Material.Wood,
			CFrame = hand.CFrame * CFrame.new(0, 0, -1.2) * CFrame.Angles(math.rad(-20), 0, 0),
			Parent = wepModel,
		})
		local orb = makePart({
			Name = "StaffOrb",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(0.85, 0.85, 0.85),
			Color = color,
			Material = Enum.Material.Neon,
			CFrame = handle.CFrame * CFrame.new(0, 2.7, 0),
			Parent = wepModel,
		})
		weld(handle, orb)
		tipOffset = Vector3.new(0, 2.8, 0)
	elseif classId == "ranger" then
		handle = makePart({
			Name = "BowGrip",
			Size = Vector3.new(0.26, 3.6, 0.26),
			Color = color:Lerp(Color3.fromRGB(110, 75, 45), 0.45),
			Material = Enum.Material.Wood,
			CFrame = hand.CFrame * CFrame.new(0, 0, -1.1) * CFrame.Angles(math.rad(15), 0, 0),
			Parent = wepModel,
		})
		local stringPart = makePart({
			Name = "BowString",
			Size = Vector3.new(0.06, 3.4, 0.06),
			Color = Color3.fromRGB(245, 238, 220),
			Material = Enum.Material.Neon,
			CFrame = handle.CFrame * CFrame.new(0, 0, 0.65),
			Parent = wepModel,
		})
		weld(handle, stringPart)
		tipOffset = Vector3.new(0, 1.8, 0)
	else
		-- Knight Sword + Offhand Shield
		handle = makePart({
			Name = "SwordBlade",
			Size = Vector3.new(0.32, 3.8, 0.72),
			Color = color,
			Material = if f >= 5 then Enum.Material.Neon else Enum.Material.Metal,
			CFrame = hand.CFrame * CFrame.new(0, -0.3, -1.9) * CFrame.Angles(math.rad(-85), 0, 0),
			Parent = wepModel,
		})
		local hilt = makePart({
			Name = "SwordHilt",
			Size = Vector3.new(0.45, 0.28, 1.35),
			Color = GameConfig.PALETTE.SunGold,
			Material = Enum.Material.Metal,
			CFrame = handle.CFrame * CFrame.new(0, -1.8, 0),
			Parent = wepModel,
		})
		weld(handle, hilt)
		tipOffset = Vector3.new(0, 1.9, 0)

		local leftArm = character:FindFirstChild("LeftHand") or character:FindFirstChild("Left Arm")
		if leftArm and leftArm:IsA("BasePart") then
			local shield = makePart({
				Name = "AegisShield",
				Size = Vector3.new(0.35, 2.4, 2.0),
				Color = GameConfig.PALETTE.SlateNight,
				Material = Enum.Material.Metal,
				CFrame = leftArm.CFrame * CFrame.new(-0.3, 0, -0.5),
				Parent = wepModel,
			})
			weld(leftArm, shield)
			local emblem = makePart({
				Name = "ShieldEmblem",
				Size = Vector3.new(0.4, 1.0, 1.0),
				Color = GameConfig.PALETTE.SunGold,
				Material = Enum.Material.Neon,
				CFrame = shield.CFrame,
				Parent = wepModel,
			})
			weld(shield, emblem)
		end
	end

	weld(hand, handle)
	wepModel.PrimaryPart = handle
	wepModel.Parent = character

	-- Forge Visual Progression: +5..+7 Gold Highlight + Trail
	if f >= 5 then
		local hl = Instance.new("Highlight")
		hl.Name = "ForgeHighlight"
		hl.FillColor = if f >= 8 then Color3.fromRGB(255, 190, 64) else GameConfig.PALETTE.BrightGold
		hl.FillTransparency = if f >= 8 then 0.45 else 0.65
		hl.OutlineColor = GameConfig.PALETTE.BrightGold
		hl.OutlineTransparency = 0
		hl.Parent = wepModel

		local att0 = Instance.new("Attachment")
		att0.Position = Vector3.new(0, 0, 0)
		att0.Parent = handle
		local att1 = Instance.new("Attachment")
		att1.Position = tipOffset
		att1.Parent = handle

		local trail = Instance.new("Trail")
		trail.Attachment0 = att0
		trail.Attachment1 = att1
		trail.Lifetime = if f >= 8 then 0.35 else 0.22
		trail.Color = ColorSequence.new(GameConfig.PALETTE.BrightGold, if f >= 8 then Color3.fromRGB(255, 75, 92) else color)
		trail.Transparency = NumberSequence.new(0.15, 1)
		trail.Parent = handle
	end

	-- Forge Visual Progression: +8..+10 ParticleEmitter + PointLight Aura
	if f >= 8 then
		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = "MasterworkAura"
		emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		emitter.Color = ColorSequence.new(GameConfig.PALETTE.BrightGold, Color3.fromRGB(255, 120, 60))
		emitter.Size = NumberSequence.new(0.35, 0.05)
		emitter.Lifetime = NumberRange.new(0.45, 0.85)
		emitter.Rate = if f >= 10 then 32 else 18
		emitter.Speed = NumberRange.new(1.5, 3.5)
		emitter.LightEmission = 1
		emitter.Parent = handle

		local light = Instance.new("PointLight")
		light.Color = if f >= 10 then Color3.fromRGB(255, 180, 64) else GameConfig.PALETTE.BrightGold
		light.Brightness = if f >= 10 then 3.0 else 1.8
		light.Range = if f >= 10 then 14 else 10
		light.Parent = handle
	end
end

-- Attach 3D Floating Aether Spirit Pet orbiting player's shoulder
function ModelFactory.attachPet(character: Model, petId: string?)
	local existing = character:FindFirstChild("EquippedPet3D")
	if existing then
		existing:Destroy()
	end
	if not petId then
		return
	end
	local petDef = ItemDatabase.PETS[petId]
	if not petDef then
		return
	end
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not hrp or not hrp:IsA("BasePart") then
		return
	end

	local pet = makePart({
		Name = "EquippedPet3D",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(1.2, 1.2, 1.2),
		Color = petDef.color,
		Material = Enum.Material.Neon,
		Anchored = true,
		CanCollide = false,
		CFrame = hrp.CFrame * CFrame.new(2.8, 2.5, 1.2),
		Parent = character,
	})

	local light = Instance.new("PointLight")
	light.Color = petDef.color
	light.Brightness = 1.4
	light.Range = 9
	light.Parent = pet

	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = ColorSequence.new(petDef.color)
	emitter.Size = NumberSequence.new(0.25, 0)
	emitter.Lifetime = NumberRange.new(0.3, 0.6)
	emitter.Rate = 10
	emitter.Speed = NumberRange.new(0.5, 1.5)
	emitter.Parent = pet

	task.spawn(function()
		local phase = 0
		while pet.Parent and hrp.Parent do
			phase += 0.08
			local offset = Vector3.new(2.8 + math.cos(phase) * 0.4, 2.6 + math.sin(phase * 1.8) * 0.45, 1.2 + math.sin(phase) * 0.4)
			pet.CFrame = CFrame.new(hrp.Position + offset)
			task.wait(0.03)
		end
	end)
end

return ModelFactory
