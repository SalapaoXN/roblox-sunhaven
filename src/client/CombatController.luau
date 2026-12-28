--!strict
-- CombatController.luau
-- PoE-2 / Torchlight style Isometric ARPG Camera (FOV 35, Yaw 45°, Pitch -50°, scroll zoom 38-68),
-- PC ground-plane cursor raycast aiming with soft enemy snap, and Mobile auto-aim lock-on.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local ClassData = require(Shared:WaitForChild("ClassData"))

local VFXController = require(script.Parent:WaitForChild("VFXController"))

local CombatController = {}

local localPlayer = Players.LocalPlayer
local remotesRef: Folder? = nil
local uiRef: any = nil
local currentProfile: any = nil
local targetModel: Model? = nil
local reticlePart: Part? = nil
local cursorRingPart: Part? = nil

-- Isometric ARPG Camera state
local CAM_YAW = math.rad(45)
local CAM_PITCH = math.rad(50)
local CAM_MIN_DIST = 38
local CAM_MAX_DIST = 68
local camDistance = 52
local currentCamPos: Vector3? = nil
local aimWorldPos: Vector3? = nil

local function makeGroundRing(name: string, color: Color3, dia: number, transparency: number): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Locked = true
	p.CanCollide = false
	p.CastShadow = false
	p.Shape = Enum.PartType.Cylinder
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = transparency
	p.Size = Vector3.new(0.18, dia, dia)
	p.Parent = workspace
	return p
end

local function ensureReticle(): Part
	if reticlePart and reticlePart.Parent then
		return reticlePart
	end
	reticlePart = makeGroundRing("AutoAimReticle", GameConfig.PALETTE.BrightGold, 6, 0.35)
	return reticlePart
end

local function ensureCursorRing(): Part
	if cursorRingPart and cursorRingPart.Parent then
		return cursorRingPart
	end
	cursorRingPart = makeGroundRing("AimCursorRing", GameConfig.PALETTE.SunGold, 3.2, 0.28)
	return cursorRingPart
end

local function findNearestEnemy(centerPos: Vector3, maxDist: number): (Model?, Vector3?)
	local enemiesFolder = workspace:FindFirstChild("Enemies")
	if not enemiesFolder then
		return nil, nil
	end
	local bestModel: Model? = nil
	local bestPos: Vector3? = nil
	local bestDist = maxDist
	for _, child in ipairs(enemiesFolder:GetChildren()) do
		if child:IsA("Model") and child.PrimaryPart then
			local pos = child.PrimaryPart.Position
			local d = Vector3.new(pos.X - centerPos.X, 0, pos.Z - centerPos.Z).Magnitude
			if d < bestDist then
				bestDist = d
				bestModel = child
				bestPos = pos
			end
		end
	end
	return bestModel, bestPos
end

-- Raycast mouse cursor onto horizontal ground plane Y = planeY
local function getMouseGroundPoint(planeY: number): Vector3?
	local cam = workspace.CurrentCamera
	if not cam then
		return nil
	end
	local mouseLoc = UserInputService:GetMouseLocation()
	local ray = cam:ViewportPointToRay(mouseLoc.X, mouseLoc.Y)
	if math.abs(ray.Direction.Y) < 0.001 then
		return nil
	end
	local t = (planeY - ray.Origin.Y) / ray.Direction.Y
	if t <= 0 then
		return nil
	end
	return ray.Origin + ray.Direction * t
end

local function getAimDirection(): Vector3?
	local char = localPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hrp then
		return nil
	end

	local aimTarget: Vector3? = nil
	if targetModel and targetModel.Parent and targetModel.PrimaryPart then
		aimTarget = targetModel.PrimaryPart.Position
	elseif not UserInputService.TouchEnabled and aimWorldPos then
		aimTarget = aimWorldPos
	end

	if aimTarget then
		local delta = aimTarget - hrp.Position
		local flat = Vector3.new(delta.X, 0, delta.Z)
		if flat.Magnitude > 0.1 then
			local unit = flat.Unit
			-- Smoothly orient player toward cursor/target when attacking or casting
			local desired = CFrame.lookAt(hrp.Position, hrp.Position + unit)
			hrp.CFrame = hrp.CFrame:Lerp(desired, 0.72)
			return unit
		end
	end
	return hrp.CFrame.LookVector
end

local function getProfileTrailTint(): Color3
	if not currentProfile then
		return GameConfig.PALETTE.BrightGold
	end
	if currentProfile.subclassId and ClassData.AWAKENINGS[currentProfile.subclassId] then
		return ClassData.AWAKENINGS[currentProfile.subclassId].color
	end
	local rarity = nil
	if currentProfile.equipped and currentProfile.equipped.weapon and currentProfile.equipped.weapon.rarity then
		rarity = currentProfile.equipped.weapon.rarity
	elseif currentProfile.weaponRarity then
		rarity = currentProfile.weaponRarity
	end
	if rarity and GameConfig.RARITIES[rarity] then
		return GameConfig.RARITIES[rarity].color
	end
	local cls = ClassData.CLASSES[currentProfile.classId]
	return if cls then cls.color else GameConfig.PALETTE.BrightGold
end

local function refreshCharacterVFX(char: Model?)
	if not char or not char.Parent then
		return
	end
	local classId = currentProfile and currentProfile.classId or "knight"
	local subclassId = currentProfile and currentProfile.subclassId or nil
	VFXController.attachWeaponTrail(char, getProfileTrailTint())
	VFXController.ensureClassAura(char, classId, subclassId)
end

local function hookCharacter(char: Model)
	refreshCharacterVFX(char)
	task.delay(0.4, function()
		refreshCharacterVFX(char)
	end)
	task.delay(1.2, function()
		refreshCharacterVFX(char)
	end)
	char.ChildAdded:Connect(function()
		task.defer(function()
			refreshCharacterVFX(char)
		end)
	end)
end

function CombatController.setProfile(profile: any)
	currentProfile = profile
	refreshCharacterVFX(localPlayer.Character)
end

function CombatController.getSkillIdForSlot(slotIndex: number): string?
	if not currentProfile then
		return nil
	end
	local cls = ClassData.CLASSES[currentProfile.classId] or ClassData.CLASSES.knight
	if slotIndex >= 1 and slotIndex <= 3 then
		return cls.skills[slotIndex]
	elseif slotIndex == 4 and currentProfile.subclassId then
		local awk = ClassData.AWAKENINGS[currentProfile.subclassId]
		return awk and awk.signatureSkill or nil
	end
	return nil
end

function CombatController.basicAttack()
	if not remotesRef then
		return
	end
	local ev = remotesRef:FindFirstChild("BasicAttack") :: RemoteEvent?
	if ev then
		ev:FireServer(getAimDirection())
	end
end

function CombatController.castSkillSlot(slotIndex: number)
	if not remotesRef then
		return
	end
	local skillId = CombatController.getSkillIdForSlot(slotIndex)
	if not skillId then
		return
	end
	local ev = remotesRef:FindFirstChild("CastSkill") :: RemoteEvent?
	if ev then
		ev:FireServer(skillId, getAimDirection())
	end
end

function CombatController.dash()
	if not remotesRef then
		return
	end
	local ev = remotesRef:FindFirstChild("Dash") :: RemoteEvent?
	if ev then
		ev:FireServer()
	end
end

function CombatController.usePotion()
	if not remotesRef then
		return
	end
	local ev = remotesRef:FindFirstChild("UsePotion") :: RemoteEvent?
	if ev then
		ev:FireServer()
	end
end

function CombatController.init(remotes: Folder, uiController: any)
	remotesRef = remotes
	uiRef = uiController

	if localPlayer.Character then
		hookCharacter(localPlayer.Character)
	end
	localPlayer.CharacterAdded:Connect(hookCharacter)

	local isoDir = Vector3.new(
		math.cos(CAM_YAW) * math.cos(CAM_PITCH),
		math.sin(CAM_PITCH),
		math.sin(CAM_YAW) * math.cos(CAM_PITCH)
	)

	-- Scroll wheel zoom (38 to 68 studs)
	UserInputService.InputChanged:Connect(function(input, gameProcessed)
		if gameProcessed then
			return
		end
		if uiRef and uiRef.isModalOpen and uiRef.isModalOpen() then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			camDistance = math.clamp(camDistance - input.Position.Z * 4, CAM_MIN_DIST, CAM_MAX_DIST)
		end
	end)

	-- Isometric Camera + Aiming Reticle RenderStepped loop
	RunService.RenderStepped:Connect(function(dt: number)
		local char = localPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local cam = workspace.CurrentCamera
		if not hrp or not cam then
			return
		end

		-- Scriptable Isometric ARPG Camera (FOV = 35 telephoto diorama look)
		if cam.CameraType ~= Enum.CameraType.Scriptable then
			cam.CameraType = Enum.CameraType.Scriptable
		end
		if math.abs(cam.FieldOfView - 35) > 0.1 then
			cam.FieldOfView = 35
		end

		local desiredCamPos = hrp.Position + isoDir * camDistance
		if not currentCamPos then
			currentCamPos = desiredCamPos
		else
			currentCamPos = currentCamPos:Lerp(desiredCamPos, math.clamp(dt * 10, 0, 1))
		end

		local shake = VFXController.getShakeOffset()
		local lookTarget = hrp.Position + Vector3.new(0, 1.5, 0) + shake * 0.35
		cam.CFrame = CFrame.lookAt(currentCamPos + shake, lookTarget)

		-- Aiming & Reticles
		local ret = ensureReticle()
		local curRing = ensureCursorRing()
		if UserInputService.TouchEnabled then
			curRing.Transparency = 1
			local model, pos = findNearestEnemy(hrp.Position, 48)
			targetModel = model
			if model and pos then
				local isBoss = model:GetAttribute("IsBoss") == true
				local dia = if isBoss then 15 else 6.5
				ret.Transparency = 0.35
				ret.Size = Vector3.new(0.18, dia, dia)
				ret.CFrame = CFrame.new(pos.X, 0.25, pos.Z) * CFrame.Angles(0, 0, math.rad(90))
			else
				ret.Transparency = 1
			end
		else
			local hitPt = getMouseGroundPoint(hrp.Position.Y)
			aimWorldPos = hitPt
			if hitPt and not (uiRef and uiRef.isModalOpen and uiRef.isModalOpen()) then
				curRing.Transparency = 0.28
				local pulse = 3.0 + math.sin(os.clock() * 6) * 0.3
				curRing.Size = Vector3.new(0.14, pulse, pulse)
				curRing.CFrame = CFrame.new(hitPt.X, 0.22, hitPt.Z) * CFrame.Angles(0, 0, math.rad(90))

				-- Soft snap to enemy within 8 studs of cursor
				local snapModel, snapPos = findNearestEnemy(hitPt, 8)
				targetModel = snapModel
				if snapModel and snapPos then
					local isBoss = snapModel:GetAttribute("IsBoss") == true
					local dia = if isBoss then 15 else 6.5
					ret.Transparency = 0.28
					ret.Size = Vector3.new(0.18, dia, dia)
					ret.CFrame = CFrame.new(snapPos.X, 0.25, snapPos.Z) * CFrame.Angles(0, 0, math.rad(90))
				else
					ret.Transparency = 1
				end
			else
				curRing.Transparency = 1
				targetModel = nil
				ret.Transparency = 1
			end
		end
	end)

	-- PC Input Bindings
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then
			return
		end

		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.F then
			if uiRef and uiRef.isModalOpen and uiRef.isModalOpen() then
				return
			end
			CombatController.basicAttack()
		elseif input.KeyCode == Enum.KeyCode.One then
			CombatController.castSkillSlot(1)
		elseif input.KeyCode == Enum.KeyCode.Two then
			CombatController.castSkillSlot(2)
		elseif input.KeyCode == Enum.KeyCode.Three then
			CombatController.castSkillSlot(3)
		elseif input.KeyCode == Enum.KeyCode.Four or input.KeyCode == Enum.KeyCode.G then
			CombatController.castSkillSlot(4)
		elseif input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.LeftShift then
			CombatController.dash()
		elseif input.KeyCode == Enum.KeyCode.R then
			CombatController.usePotion()
		elseif uiRef then
			if input.KeyCode == Enum.KeyCode.C then
				uiRef.toggleModal("stats")
			elseif input.KeyCode == Enum.KeyCode.I then
				uiRef.toggleModal("bag")
			elseif input.KeyCode == Enum.KeyCode.K then
				uiRef.toggleModal("forge")
			elseif input.KeyCode == Enum.KeyCode.P then
				uiRef.toggleModal("pets")
			elseif input.KeyCode == Enum.KeyCode.M then
				uiRef.toggleModal("warp")
			elseif input.KeyCode == Enum.KeyCode.J then
				uiRef.toggleModal("quest")
			elseif input.KeyCode == Enum.KeyCode.Escape then
				uiRef.closeModal()
			end
		end
	end)
end

return CombatController
