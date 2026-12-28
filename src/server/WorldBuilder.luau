--!strict
-- WorldBuilder.luau
-- Procedurally constructs all 4 connected 3D zones in Workspace.World:
-- Sunhaven Plaza (Town Hub), Verdant Meadow, Moonlit Ruins, and Ember Spire.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local ModelFactory = require(script.Parent:WaitForChild("ModelFactory"))

local WorldBuilder = {}

-- Zone anchor centers in 3D space (well-separated islands on a shared plane)
WorldBuilder.ZONE_CENTERS = {
	town = Vector3.new(0, 0, 0),
	meadow = Vector3.new(260, 0, 0),
	ruins = Vector3.new(540, 0, 0),
	spire = Vector3.new(840, 0, 0),
}

WorldBuilder.BOSS_ARENAS = {
	meadow = Vector3.new(260, 0, -90),
	ruins = Vector3.new(540, 0, -95),
	spire = Vector3.new(840, 0, -100),
}

WorldBuilder.Breakables = {} :: { [BasePart]: { zone: string, kind: string, hp: number, maxHp: number, respawnAt: number, basePos: Vector3 } }
WorldBuilder.Shrines = {} :: { [BasePart]: { zone: string, name: string } }
WorldBuilder.Portals = {} :: { { part: BasePart, targetZone: string, label: string } }
WorldBuilder.NPCs = {} :: { [string]: Model }
WorldBuilder.LeaderboardSurface = nil :: SurfaceGui?

local function tryCloneTemplate(name: string, targetPos: Vector3, yawRad: number, targetHeight: number?, parent: Instance): boolean
	local templates = ReplicatedStorage:FindFirstChild("AssetTemplates")
	if not templates then
		return false
	end
	local tpl = templates:FindFirstChild(name)
	if not tpl or not tpl:IsA("Model") then
		return false
	end
	local clone = tpl:Clone()
	for _, desc in ipairs(clone:GetDescendants()) do
		if desc:IsA("LuaSourceContainer") then
			desc:Destroy()
		elseif desc:IsA("BasePart") then
			desc.Anchored = true
			desc.Locked = true
			desc.CanCollide = false
		end
	end
	local _, size = clone:GetBoundingBox()
	if targetHeight and size.Y > 0.1 then
		local ratio = math.clamp(targetHeight / size.Y, 0.15, 4.0)
		pcall(function()
			clone:ScaleTo(clone:GetScale() * ratio)
		end)
		_, size = clone:GetBoundingBox()
	end
	clone:PivotTo(CFrame.new(targetPos + Vector3.new(0, size.Y * 0.5, 0)) * CFrame.Angles(0, yawRad, 0))
	clone.Parent = parent
	return true
end

local function makePart(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Locked = true
	p.CanCollide = if props.CanCollide ~= nil then props.CanCollide else true
	p.Size = props.Size or Vector3.new(4, 1, 4)
	p.Color = props.Color or Color3.fromRGB(160, 160, 160)
	p.Material = props.Material or Enum.Material.SmoothPlastic
	p.Shape = props.Shape or Enum.PartType.Block
	p.Transparency = props.Transparency or 0
	p.Name = props.Name or "Part"
	if props.CFrame then
		p.CFrame = props.CFrame
	elseif props.Position then
		p.Position = props.Position
	end
	if props.Parent then
		p.Parent = props.Parent
	end
	return p
end

local function createPortal(parent: Instance, pos: Vector3, color: Color3, label: string, targetZone: string)
	local base = makePart({
		Name = "PortalBase_" .. targetZone,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.2, 10, 10),
		Color = GameConfig.PALETTE.SlateNight,
		Material = Enum.Material.Marble,
		CFrame = CFrame.new(pos + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Parent = parent,
	})

	local ring = makePart({
		Name = "PortalGate_" .. targetZone,
		Size = Vector3.new(7.5, 9.5, 0.8),
		Color = color,
		Material = Enum.Material.Neon,
		Transparency = 0.25,
		CanCollide = false,
		CFrame = CFrame.new(pos + Vector3.new(0, 5.2, 0)),
		Parent = parent,
	})
	ring:SetAttribute("TargetZone", targetZone)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Warp"
	prompt.ObjectText = label
	prompt.MaxActivationDistance = 12
	prompt.HoldDuration = 0
	prompt.RequiresLineOfSight = false
	prompt.Parent = ring

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(6.0, 1.4)
	gui.StudsOffset = Vector3.new(0, 6.2, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 50
	gui.LightInfluence = 0
	gui.Parent = ring

	local txt = Instance.new("TextLabel")
	txt.Size = UDim2.fromScale(1, 1)
	txt.BackgroundColor3 = GameConfig.PALETTE.DeepObsidian
	txt.BackgroundTransparency = 0.25
	txt.TextColor3 = GameConfig.PALETTE.BrightGold
	txt.TextScaled = true
	txt.Font = Enum.Font.GothamBold
	txt.Text = label
	txt.Parent = gui
	Instance.new("UICorner", txt).CornerRadius = UDim.new(0, 6)
	local st = Instance.new("UIStroke", txt)
	st.Color = color
	st.Thickness = 1.5

	table.insert(WorldBuilder.Portals, { part = ring, targetZone = targetZone, label = label })
	return base
end

local function createSpringShrine(parent: Instance, pos: Vector3, zone: string, name: string)
	local ped = makePart({
		Name = "ShrinePedestal",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.5, 8, 8),
		Color = Color3.fromRGB(220, 224, 232),
		Material = Enum.Material.Marble,
		CFrame = CFrame.new(pos + Vector3.new(0, 0.75, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Parent = parent,
	})
	local crystal = makePart({
		Name = "ShrineCrystal_" .. zone,
		Size = Vector3.new(2.2, 4.4, 2.2),
		Color = Color3.fromRGB(76, 209, 124),
		Material = Enum.Material.Neon,
		CanCollide = false,
		CFrame = CFrame.new(pos + Vector3.new(0, 4.2, 0)) * CFrame.Angles(math.rad(15), math.rad(45), 0),
		Parent = parent,
	})
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(76, 209, 124)
	light.Brightness = 2
	light.Range = 18
	light.Parent = crystal

	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = name
	prompt.ActionText = "Heal & Bless"
	prompt.MaxActivationDistance = 12
	prompt.HoldDuration = 0
	prompt.RequiresLineOfSight = false
	prompt.Parent = crystal

	WorldBuilder.Shrines[crystal] = { zone = zone, name = name }
	return ped
end

local function createBreakable(parent: Instance, pos: Vector3, zone: string, kind: string)
	local isPot = kind == "pot"
	local p = makePart({
		Name = "Breakable_" .. kind,
		Shape = if isPot then Enum.PartType.Cylinder else Enum.PartType.Block,
		Size = if isPot then Vector3.new(2.6, 2.2, 2.2) else Vector3.new(2.8, 2.8, 2.8),
		Color = if isPot then Color3.fromRGB(178, 108, 66) elseif zone == "spire" then Color3.fromRGB(255, 118, 46) else Color3.fromRGB(142, 98, 56),
		Material = if zone == "spire" then Enum.Material.Neon elseif isPot then Enum.Material.Sandstone else Enum.Material.WoodPlanks,
		CFrame = CFrame.new(pos + Vector3.new(0, 1.4, 0)) * (if isPot then CFrame.Angles(0, 0, math.rad(90)) else CFrame.identity),
		Parent = parent,
	})
	p:SetAttribute("Breakable", true)
	p:SetAttribute("Zone", zone)
	WorldBuilder.Breakables[p] = {
		zone = zone,
		kind = kind,
		hp = 1,
		maxHp = 1,
		respawnAt = 0,
		basePos = p.Position,
	}
	return p
end

local function buildLeaderboardPodium(parent: Instance, pos: Vector3)
	local model = Instance.new("Model")
	model.Name = "Top3CPLeaderboard"
	model.Parent = parent

	makePart({
		Name = "PodiumBase",
		Size = Vector3.new(18, 2, 6),
		Color = GameConfig.PALETTE.SlateNight,
		Material = Enum.Material.Marble,
		Position = pos + Vector3.new(0, 1, 0),
		Parent = model,
	})

	local board = makePart({
		Name = "Board",
		Size = Vector3.new(16, 10, 0.8),
		Color = GameConfig.PALETTE.DeepObsidian,
		Material = Enum.Material.SmoothPlastic,
		Position = pos + Vector3.new(0, 7.5, -2.2),
		Parent = model,
	})

	local sGui = Instance.new("SurfaceGui")
	sGui.Name = "LeaderboardGui"
	sGui.Face = Enum.NormalId.Front
	sGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sGui.PixelsPerStud = 32
	sGui.Parent = board

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0.22, 0)
	title.BackgroundTransparency = 1
	title.Text = "★ TOP 3 COMBAT POWER ★"
	title.TextColor3 = GameConfig.PALETTE.BrightGold
	title.TextScaled = true
	title.Font = Enum.Font.GothamBold
	title.Parent = sGui

	for i = 1, 3 do
		local row = Instance.new("TextLabel")
		row.Name = "Rank" .. i
		row.Size = UDim2.new(0.92, 0, 0.22, 0)
		row.Position = UDim2.new(0.04, 0, 0.22 + (i - 1) * 0.24, 0)
		row.BackgroundColor3 = GameConfig.PALETTE.SlateNight
		row.BorderSizePixel = 0
		row.TextColor3 = GameConfig.PALETTE.Cream
		row.TextScaled = true
		row.Font = Enum.Font.GothamMedium
		row.Text = string.format("#%d  —  Waiting for heroes...", i)
		row.Parent = sGui
		Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)
	end

	WorldBuilder.LeaderboardSurface = sGui
end

function WorldBuilder.updateLeaderboard(entries: { { name: string, cp: number, level: number } })
	local sGui = WorldBuilder.LeaderboardSurface
	if not sGui then
		return
	end
	for i = 1, 3 do
		local row = sGui:FindFirstChild("Rank" .. i) :: TextLabel?
		if row then
			local e = entries[i]
			if e then
				row.Text = string.format("#%d  %s  (Lv.%d)  •  CP %d", i, e.name, e.level, e.cp)
			else
				row.Text = string.format("#%d  —  Waiting for heroes...", i)
			end
		end
	end
end

local function buildTownHub(worldFolder: Folder)
	local f = Instance.new("Folder")
	f.Name = "Town_SunhavenPlaza"
	f.Parent = worldFolder
	local c = WorldBuilder.ZONE_CENTERS.town

	-- Cobblestone plaza floor
	makePart({
		Name = "PlazaFloor",
		Size = Vector3.new(130, 2, 130),
		Color = Color3.fromRGB(92, 98, 112),
		Material = Enum.Material.Cobblestone,
		Position = c + Vector3.new(0, -1, 0),
		Parent = f,
	})

	-- Inner golden compass trim
	makePart({
		Name = "InnerTrim",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.2, 44, 44),
		Color = GameConfig.PALETTE.SunGold,
		Material = Enum.Material.Marble,
		CFrame = CFrame.new(c + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Parent = f,
	})

	-- Central Fountain
	makePart({
		Name = "FountainBasin",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(2.4, 16, 16),
		Color = Color3.fromRGB(190, 198, 212),
		Material = Enum.Material.Marble,
		CFrame = CFrame.new(c + Vector3.new(0, 1.2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Parent = f,
	})
	makePart({
		Name = "FountainWater",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.6, 13.5, 13.5),
		Color = Color3.fromRGB(74, 163, 255),
		Material = Enum.Material.Glass,
		Transparency = 0.25,
		CFrame = CFrame.new(c + Vector3.new(0, 2.2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Parent = f,
	})

	-- SpawnLocation
	local existingSpawn = workspace:FindFirstChildOfClass("SpawnLocation")
	if existingSpawn then
		existingSpawn.CFrame = CFrame.new(c + Vector3.new(0, 0.6, 22))
		existingSpawn.Neutral = true
	else
		local sp = Instance.new("SpawnLocation")
		sp.Size = Vector3.new(10, 1, 10)
		sp.Anchored = true
		sp.Neutral = true
		sp.Transparency = 0.6
		sp.CFrame = CFrame.new(c + Vector3.new(0, 0.6, 22))
		sp.Parent = f
	end

	-- Blacksmith Gorin's Forge (with 4 timber support pillars so roof never floats)
	local forgePos = c + Vector3.new(-32, 0, -10)
	makePart({ Name = "ForgeRoof", Size = Vector3.new(16, 1, 14), Color = Color3.fromRGB(78, 46, 36), Material = Enum.Material.WoodPlanks, Position = forgePos + Vector3.new(0, 10, 0), Parent = f })
	for _, ox in ipairs({ -7, 7 }) do
		for _, oz in ipairs({ -6, 6 }) do
			makePart({ Name = "ForgePillar", Size = Vector3.new(1.2, 10, 1.2), Color = Color3.fromRGB(92, 62, 42), Material = Enum.Material.Wood, Position = forgePos + Vector3.new(ox, 5, oz), Parent = f })
		end
	end
	local anvil = makePart({ Name = "Anvil", Size = Vector3.new(3.5, 2.4, 2), Color = Color3.fromRGB(58, 62, 72), Material = Enum.Material.Metal, Position = forgePos + Vector3.new(-3, 1.2, 2), Parent = f })
	local fireBox = makePart({ Name = "ForgeFire", Size = Vector3.new(3.2, 2.2, 3.2), Color = Color3.fromRGB(255, 118, 40), Material = Enum.Material.Neon, Position = forgePos + Vector3.new(3, 1.1, -2), Parent = f })
	local fireEmit = Instance.new("ParticleEmitter", fireBox)
	fireEmit.Color = ColorSequence.new(Color3.fromRGB(255, 200, 60), Color3.fromRGB(255, 65, 20))
	fireEmit.Size = NumberSequence.new(0.8, 0.1)
	fireEmit.Lifetime = NumberRange.new(0.4, 0.9)
	fireEmit.Rate = 20
	fireEmit.Speed = NumberRange.new(2, 5)
	local fireLight = Instance.new("PointLight", anvil)
	fireLight.Color = Color3.fromRGB(255, 140, 48)
	fireLight.Brightness = 2.5
	fireLight.Range = 22

	-- Merchant Stall (with 4 corner support posts)
	local stallPos = c + Vector3.new(-30, 0, 18)
	makePart({ Name = "MerchantCounter", Size = Vector3.new(10, 2.8, 3.5), Color = Color3.fromRGB(132, 92, 56), Material = Enum.Material.WoodPlanks, Position = stallPos + Vector3.new(0, 1.4, 0), Parent = f })
	makePart({ Name = "MerchantCanopy", Size = Vector3.new(12, 0.8, 6), Color = Color3.fromRGB(212, 166, 74), Material = Enum.Material.Fabric, Position = stallPos + Vector3.new(0, 7.2, 0), Parent = f })
	for _, ox in ipairs({ -5.2, 5.2 }) do
		for _, oz in ipairs({ -2.4, 2.4 }) do
			makePart({ Name = "StallPost", Size = Vector3.new(0.65, 7.2, 0.65), Color = Color3.fromRGB(102, 70, 44), Material = Enum.Material.Wood, Position = stallPos + Vector3.new(ox, 3.6, oz), Parent = f })
		end
	end

	-- Perimeter Stone Border Walls & Corner Pillars
	local half = 64
	makePart({ Name = "PlazaWallNorth", Size = Vector3.new(130, 4, 2), Color = Color3.fromRGB(76, 82, 98), Material = Enum.Material.Cobblestone, Position = c + Vector3.new(0, 2, -half), Parent = f })
	makePart({ Name = "PlazaWallSouth", Size = Vector3.new(130, 4, 2), Color = Color3.fromRGB(76, 82, 98), Material = Enum.Material.Cobblestone, Position = c + Vector3.new(0, 2, half), Parent = f })
	makePart({ Name = "PlazaWallWest", Size = Vector3.new(2, 4, 130), Color = Color3.fromRGB(76, 82, 98), Material = Enum.Material.Cobblestone, Position = c + Vector3.new(-half, 2, 0), Parent = f })
	makePart({ Name = "PlazaWallEast", Size = Vector3.new(2, 4, 130), Color = Color3.fromRGB(76, 82, 98), Material = Enum.Material.Cobblestone, Position = c + Vector3.new(half, 2, 0), Parent = f })
	for _, sx in ipairs({ -half, half }) do
		for _, sz in ipairs({ -half, half }) do
			makePart({ Name = "CornerPillar", Size = Vector3.new(4.5, 9, 4.5), Color = Color3.fromRGB(118, 124, 140), Material = Enum.Material.Marble, Position = c + Vector3.new(sx, 4.5, sz), Parent = f })
			local cap = makePart({ Name = "CornerGlow", Size = Vector3.new(2.2, 1.8, 2.2), Color = GameConfig.PALETTE.BrightGold, Material = Enum.Material.Neon, Position = c + Vector3.new(sx, 9.8, sz), Parent = f })
			local cl = Instance.new("PointLight", cap)
			cl.Color = GameConfig.PALETTE.BrightGold
			cl.Brightness = 1.6
			cl.Range = 20
		end
	end

	-- Layered cobblestone walkways radiating from the fountain to NPCs & portals
	makePart({ Name = "WalkwayEastWest", Size = Vector3.new(84, 0.14, 10), Color = Color3.fromRGB(118, 122, 134), Material = Enum.Material.Cobblestone, Position = c + Vector3.new(0, 0.05, 0), Parent = f })
	makePart({ Name = "WalkwayNorthSouth", Size = Vector3.new(10, 0.14, 72), Color = Color3.fromRGB(118, 122, 134), Material = Enum.Material.Cobblestone, Position = c + Vector3.new(0, 0.05, 0), Parent = f })

	-- Warm Glowing Lantern Posts around Plaza Perimeter (uses Creator Store MedievalLantern when present)
	for i = 1, 8 do
		local ang = (i / 8) * math.pi * 2
		local lp = c + Vector3.new(math.cos(ang) * 48, 0, math.sin(ang) * 48)
		if tryCloneTemplate("MedievalLantern", lp, -ang, 10.5, f) then
			local bulb = makePart({ Name = "LanternGlow", Shape = Enum.PartType.Ball, Size = Vector3.new(1.1, 1.1, 1.1), Color = Color3.fromRGB(255, 214, 120), Material = Enum.Material.Neon, Transparency = 0.25, CanCollide = false, Position = lp + Vector3.new(0, 8.6, 0), Parent = f })
			local ll = Instance.new("PointLight", bulb)
			ll.Color = Color3.fromRGB(255, 198, 96)
			ll.Brightness = 2.2
			ll.Shadows = true
			ll.Range = 26
		else
			makePart({ Name = "LanternPole", Size = Vector3.new(0.7, 9, 0.7), Color = Color3.fromRGB(48, 52, 64), Material = Enum.Material.Metal, Position = lp + Vector3.new(0, 4.5, 0), Parent = f })
			local bulb = makePart({ Name = "LanternBulb", Shape = Enum.PartType.Ball, Size = Vector3.new(1.8, 1.8, 1.8), Color = Color3.fromRGB(255, 214, 120), Material = Enum.Material.Neon, Position = lp + Vector3.new(0, 9.5, 0), Parent = f })
			local ll = Instance.new("PointLight", bulb)
			ll.Color = Color3.fromRGB(255, 200, 100)
			ll.Brightness = 2.0
			ll.Shadows = true
			ll.Range = 24
		end
	end

	-- Mage Tower
	local towerPos = c + Vector3.new(30, 0, -24)
	makePart({
		Name = "MageTower",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(26, 14, 14),
		Color = Color3.fromRGB(58, 66, 98),
		Material = Enum.Material.Slate,
		CFrame = CFrame.new(towerPos + Vector3.new(0, 13, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Parent = f,
	})
	makePart({
		Name = "TowerCrystal",
		Size = Vector3.new(3, 5, 3),
		Color = Color3.fromRGB(127, 227, 240),
		Material = Enum.Material.Neon,
		CFrame = CFrame.new(towerPos + Vector3.new(0, 29, 0)) * CFrame.Angles(math.rad(20), math.rad(45), 0),
		Parent = f,
	})

	-- Healing Spring Shrine
	createSpringShrine(f, c + Vector3.new(24, 0, 18), "town", "Sunhaven Spring Shrine")

	-- Top 3 CP Leaderboard Podium
	buildLeaderboardPodium(f, c + Vector3.new(0, 0, -40))

	-- NPCs
	WorldBuilder.NPCs.valeria = ModelFactory.createNPC({
		id = "valeria",
		name = "Captain Valeria",
		role = "Guild & Quests",
		actionText = "Quests / Class",
		cframe = CFrame.new(c + Vector3.new(0, 0, -18)),
		bodyColor = Color3.fromRGB(185, 58, 46),
		accentColor = GameConfig.PALETTE.SunGold,
		hatColor = GameConfig.PALETTE.SunGold,
		parent = f,
	})
	WorldBuilder.NPCs.gorin = ModelFactory.createNPC({
		id = "gorin",
		name = "Blacksmith Gorin",
		role = "Forge & Enchant",
		actionText = "Open Forge",
		cframe = CFrame.new(forgePos + Vector3.new(0, 0, 6)) * CFrame.Angles(0, math.rad(-90), 0),
		bodyColor = Color3.fromRGB(66, 52, 46),
		accentColor = Color3.fromRGB(255, 138, 61),
		parent = f,
	})
	WorldBuilder.NPCs.mira = ModelFactory.createNPC({
		id = "mira",
		name = "Merchant Mira",
		role = "Shop & Sell",
		actionText = "Open Shop",
		cframe = CFrame.new(stallPos + Vector3.new(0, 0, 4)) * CFrame.Angles(0, math.rad(-180), 0),
		bodyColor = Color3.fromRGB(64, 148, 92),
		accentColor = GameConfig.PALETTE.BrightGold,
		parent = f,
	})
	WorldBuilder.NPCs.elara = ModelFactory.createNPC({
		id = "elara",
		name = "Mage Elara",
		role = "Pets & Portals",
		actionText = "Warp / Pets",
		cframe = CFrame.new(towerPos + Vector3.new(-6, 0, 12)) * CFrame.Angles(0, math.rad(40), 0),
		bodyColor = Color3.fromRGB(64, 88, 178),
		accentColor = Color3.fromRGB(127, 227, 240),
		hatColor = Color3.fromRGB(185, 103, 255),
		parent = f,
	})

	-- Zone Warp Portals
	createPortal(f, c + Vector3.new(38, 0, -2), Color3.fromRGB(76, 209, 124), "Verdant Meadow (Lv.1-5)", "meadow")
	createPortal(f, c + Vector3.new(38, 0, 12), Color3.fromRGB(127, 227, 240), "Moonlit Ruins (Lv.5-10)", "ruins")
	createPortal(f, c + Vector3.new(38, 0, 26), Color3.fromRGB(255, 107, 44), "Ember Spire (Lv.10+)", "spire")
end

local function buildCombatZone(worldFolder: Folder, zoneId: string, floorColor: Color3, mat: Enum.Material, accentColor: Color3, propKind: string)
	local f = Instance.new("Folder")
	f.Name = "Zone_" .. zoneId
	f.Parent = worldFolder
	local c = WorldBuilder.ZONE_CENTERS[zoneId]
	local arenaPos = WorldBuilder.BOSS_ARENAS[zoneId]

	-- Main field floor
	makePart({
		Name = "FieldFloor",
		Size = Vector3.new(170, 2, 160),
		Color = floorColor,
		Material = mat,
		Position = c + Vector3.new(0, -1, 0),
		Parent = f,
	})

	-- Invisible perimeter boundary walls so players cannot walk off into the void
	makePart({ Name = "ZoneWallSouth", Size = Vector3.new(174, 24, 2), Transparency = 1, CanCollide = true, Position = c + Vector3.new(0, 12, 80), Parent = f })
	makePart({ Name = "ZoneWallWest", Size = Vector3.new(2, 24, 280), Transparency = 1, CanCollide = true, Position = c + Vector3.new(-85, 12, -20), Parent = f })
	makePart({ Name = "ZoneWallEast", Size = Vector3.new(2, 24, 280), Transparency = 1, CanCollide = true, Position = c + Vector3.new(85, 12, -20), Parent = f })
	makePart({ Name = "ZoneWallNorth", Size = Vector3.new(174, 24, 2), Transparency = 1, CanCollide = true, Position = c + Vector3.new(0, 12, -145), Parent = f })

	-- Boss Raid Arena Platform (north side)
	makePart({
		Name = "BossArena_" .. zoneId,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(2.2, 74, 74),
		Color = floorColor:Lerp(Color3.fromRGB(20, 22, 30), 0.35),
		Material = Enum.Material.Slate,
		CFrame = CFrame.new(arenaPos + Vector3.new(0, -0.5, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Parent = f,
	})
	makePart({
		Name = "BossArenaRing_" .. zoneId,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.25, 68, 68),
		Color = accentColor,
		Material = Enum.Material.Neon,
		Transparency = 0.5,
		CanCollide = false,
		CFrame = CFrame.new(arenaPos + Vector3.new(0, 0.72, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Parent = f,
	})

	-- Return Portal back to Sunhaven Plaza
	createPortal(f, c + Vector3.new(0, 0, 62), GameConfig.PALETTE.BrightGold, "Return to Sunhaven Plaza", "town")

	-- Zone Spring Shrine
	createSpringShrine(f, c + Vector3.new(-32, 0, 42), zoneId, GameConfig.ZONES[zoneId].name .. " Shrine")

	-- Decorative Props (Creator Store templates when available + rich multi-part fallbacks)
	for i = 1, 14 do
		local ang = (i / 14) * math.pi * 2
		local r = 60 + (i % 3) * 8
		local p = c + Vector3.new(math.cos(ang) * r, 0, math.sin(ang) * r * 0.85)
		if propKind == "tree" then
			if not tryCloneTemplate("FantasyTree", p, ang, 24 + (i % 3) * 4, f) then
				makePart({ Name = "Trunk", Size = Vector3.new(2, 8, 2), Color = Color3.fromRGB(102, 72, 46), Material = Enum.Material.Wood, Position = p + Vector3.new(0, 4, 0), Parent = f })
				makePart({ Name = "CanopyMain", Shape = Enum.PartType.Ball, Size = Vector3.new(7.5, 6.2, 7.5), Color = Color3.fromRGB(64, 152, 72), Material = Enum.Material.Grass, Position = p + Vector3.new(0, 9.2, 0), Parent = f })
				makePart({ Name = "CanopySide", Shape = Enum.PartType.Ball, Size = Vector3.new(5.2, 4.6, 5.2), Color = Color3.fromRGB(84, 178, 86), Material = Enum.Material.Grass, Position = p + Vector3.new(2.6, 8.2, 1.4), Parent = f })
			end
		elseif propKind == "pillar" then
			if not tryCloneTemplate("RuinsPillar", p, ang, 18 + (i % 3) * 4, f) then
				makePart({ Name = "RuinPillar", Size = Vector3.new(3.5, 12 + (i % 4) * 3, 3.5), Color = Color3.fromRGB(88, 96, 118), Material = Enum.Material.Cobblestone, Position = p + Vector3.new(0, 6, 0), Parent = f })
				makePart({ Name = "RuneBand", Size = Vector3.new(3.7, 0.8, 3.7), Color = accentColor, Material = Enum.Material.Neon, Position = p + Vector3.new(0, 4, 0), Parent = f })
			end
			local glow = makePart({ Name = "RuinGlow", Shape = Enum.PartType.Ball, Size = Vector3.new(1.0, 1.0, 1.0), Color = accentColor, Material = Enum.Material.Neon, CanCollide = false, Position = p + Vector3.new(0, 3.5, 0), Parent = f })
			local pl = Instance.new("PointLight", glow)
			pl.Color = accentColor
			pl.Brightness = 1.6
			pl.Shadows = true
			pl.Range = 20
		else
			makePart({ Name = "ObsidianSpire", Size = Vector3.new(4, 14 + (i % 3) * 5, 4), Color = Color3.fromRGB(38, 32, 42), Material = Enum.Material.Basalt, Position = p + Vector3.new(0, 6, 0), Parent = f })
			local crack = makePart({ Name = "LavaCrack", Size = Vector3.new(13, 0.3, 1.6), Color = Color3.fromRGB(255, 102, 32), Material = Enum.Material.Neon, CanCollide = false, CFrame = CFrame.new(p + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, ang, 0), Parent = f })
			local pl = Instance.new("PointLight", crack)
			pl.Color = Color3.fromRGB(255, 96, 32)
			pl.Brightness = 1.8
			pl.Range = 22
		end
	end

	-- Breakable Crates & Pots
	for i = 1, 8 do
		local ang = (i / 8) * math.pi * 2 + 0.3
		local bp = c + Vector3.new(math.cos(ang) * 34, 0, math.sin(ang) * 28 + 10)
		createBreakable(f, bp, zoneId, if i % 2 == 0 then "pot" else "crate")
	end
end

function WorldBuilder.buildAll()
	-- Remove default Baseplate so its Y = 0 surface never Z-fights with PlazaFloor / FieldFloor
	local defaultBaseplate = workspace:FindFirstChild("Baseplate")
	if defaultBaseplate then
		defaultBaseplate:Destroy()
	end
	for _, child in ipairs(workspace:GetChildren()) do
		if child:IsA("BasePart") and string.lower(child.Name) == "baseplate" then
			child:Destroy()
		end
	end

	-- PoE-2 / Torchlight Future Lighting & Tilt-Shift Post-Processing
	pcall(function()
		Lighting.Technology = Enum.Technology.Future
	end)
	Lighting.GlobalShadows = true
	Lighting.Brightness = 2.2
	Lighting.EnvironmentDiffuseScale = 0.8
	Lighting.EnvironmentSpecularScale = 0.9
	Lighting.ClockTime = 16.5
	Lighting.Ambient = Color3.fromRGB(68, 74, 96)
	Lighting.OutdoorAmbient = Color3.fromRGB(115, 110, 128)

	local function refreshEffect(className: string, name: string): any
		local oldEff = Lighting:FindFirstChild(name)
		if oldEff then
			oldEff:Destroy()
		end
		local eff = Instance.new(className)
		eff.Name = name
		eff.Parent = Lighting
		return eff
	end

	local atmo = refreshEffect("Atmosphere", "SunhavenAtmosphere") :: Atmosphere
	atmo.Density = 0.26
	atmo.Offset = 0.2
	atmo.Color = Color3.fromRGB(210, 185, 165)
	atmo.Decay = Color3.fromRGB(92, 82, 110)
	atmo.Glare = 0.25
	atmo.Haze = 1.4

	local bloom = refreshEffect("BloomEffect", "SunhavenBloom") :: BloomEffect
	bloom.Intensity = 0.8
	bloom.Size = 28
	bloom.Threshold = 1.1

	local cc = refreshEffect("ColorCorrectionEffect", "SunhavenColorCorrection") :: ColorCorrectionEffect
	cc.Contrast = 0.12
	cc.Saturation = 0.18
	cc.TintColor = Color3.fromRGB(255, 248, 240)

	local dof = refreshEffect("DepthOfFieldEffect", "SunhavenDOF") :: DepthOfFieldEffect
	dof.FarIntensity = 0.22
	dof.FocusDistance = 52
	dof.InFocusRadius = 28
	dof.NearIntensity = 0.15

	-- Preserve persistent Studio diorama if present (bind interactive props & spawn dynamic NPCs)
	local existingWorld = workspace:FindFirstChild("World")
	if existingWorld and existingWorld:GetAttribute("PersistentStudioMap") == true then
		local lbBoard = existingWorld:FindFirstChild("LeaderboardGui", true)
		if lbBoard and lbBoard:IsA("SurfaceGui") then
			WorldBuilder.LeaderboardSurface = lbBoard
		end
		for _, desc in ipairs(existingWorld:GetDescendants()) do
			if desc:IsA("BasePart") then
				desc.Locked = true
				local tz = desc:GetAttribute("TargetZone")
				if type(tz) == "string" then
					table.insert(WorldBuilder.Portals, { part = desc, targetZone = tz, label = desc.Name })
				end
				if desc:GetAttribute("Breakable") == true then
					local z = desc:GetAttribute("Zone") or "meadow"
					WorldBuilder.Breakables[desc] = {
						zone = tostring(z),
						kind = if string.find(desc.Name, "pot") then "pot" else "crate",
						hp = 1,
						maxHp = 1,
						respawnAt = 0,
						basePos = desc.Position,
					}
				end
				if string.sub(desc.Name, 1, 14) == "ShrineCrystal_" then
					local z = string.sub(desc.Name, 15)
					WorldBuilder.Shrines[desc] = { zone = z, name = GameConfig.ZONES[z] and GameConfig.ZONES[z].name or "Spring Shrine" }
				end
			end
		end
		-- Spawn dynamic NPCs onto Sunhaven Plaza if not already present
		local townFolder = existingWorld:FindFirstChild("Town_SunhavenPlaza") or existingWorld
		local c = WorldBuilder.ZONE_CENTERS.town
		if not townFolder:FindFirstChild("NPC_valeria") then
			WorldBuilder.NPCs.valeria = ModelFactory.createNPC({ id = "valeria", name = "Captain Valeria", role = "Guild & Quests", actionText = "Quests / Class", cframe = CFrame.new(c + Vector3.new(0, 3, -18)), bodyColor = Color3.fromRGB(185, 58, 46), accentColor = GameConfig.PALETTE.SunGold, hatColor = GameConfig.PALETTE.SunGold, parent = townFolder })
			WorldBuilder.NPCs.gorin = ModelFactory.createNPC({ id = "gorin", name = "Blacksmith Gorin", role = "Forge & Enchant", actionText = "Open Forge", cframe = CFrame.new(c + Vector3.new(-32, 0, -6)) * CFrame.Angles(0, math.rad(-90), 0), bodyColor = Color3.fromRGB(66, 52, 46), accentColor = Color3.fromRGB(255, 138, 61), parent = townFolder })
			WorldBuilder.NPCs.mira = ModelFactory.createNPC({ id = "mira", name = "Merchant Mira", role = "Shop & Sell", actionText = "Open Shop", cframe = CFrame.new(c + Vector3.new(-30, 0, 18)) * CFrame.Angles(0, math.rad(-180), 0), bodyColor = Color3.fromRGB(64, 148, 92), accentColor = GameConfig.PALETTE.BrightGold, parent = townFolder })
			WorldBuilder.NPCs.elara = ModelFactory.createNPC({ id = "elara", name = "Mage Elara", role = "Pets & Portals", actionText = "Warp / Pets", cframe = CFrame.new(c + Vector3.new(24, 0, -14)) * CFrame.Angles(0, math.rad(40), 0), bodyColor = Color3.fromRGB(64, 88, 178), accentColor = Color3.fromRGB(127, 227, 240), hatColor = Color3.fromRGB(185, 103, 255), parent = townFolder })
		end
		return existingWorld
	end

	local old = workspace:FindFirstChild("World")
	if old then
		old:Destroy()
	end
	local worldFolder = Instance.new("Folder")
	worldFolder.Name = "World"
	worldFolder.Parent = workspace

	buildTownHub(worldFolder)
	buildCombatZone(worldFolder, "meadow", Color3.fromRGB(76, 138, 68), Enum.Material.Grass, Color3.fromRGB(76, 209, 124), "tree")
	buildCombatZone(worldFolder, "ruins", Color3.fromRGB(62, 68, 92), Enum.Material.Slate, Color3.fromRGB(127, 227, 240), "pillar")
	buildCombatZone(worldFolder, "spire", Color3.fromRGB(48, 38, 42), Enum.Material.Basalt, Color3.fromRGB(255, 107, 44), "spire")

	return worldFolder
end

return WorldBuilder
