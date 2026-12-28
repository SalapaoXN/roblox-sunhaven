--!strict
-- CombatController.luau
-- Soft auto-aim target lock with golden ground reticle, PC keyboard/mouse controls,
-- and mobile touch action cluster bindings.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local ClassData = require(Shared:WaitForChild("ClassData"))

local CombatController = {}

local localPlayer = Players.LocalPlayer
local remotesRef: Folder? = nil
local uiRef: any = nil
local currentProfile: any = nil
local targetModel: Model? = nil
local reticlePart: Part? = nil

local function ensureReticle(): Part
	if reticlePart and reticlePart.Parent then
		return reticlePart
	end
	local p = Instance.new("Part")
	p.Name = "AutoAimReticle"
	p.Anchored = true
	p.Locked = true
	p.CanCollide = false
	p.Shape = Enum.PartType.Cylinder
	p.Material = Enum.Material.Neon
	p.Color = GameConfig.PALETTE.BrightGold
	p.Transparency = 0.35
	p.Size = Vector3.new(0.2, 6, 6)
	p.Parent = workspace
	reticlePart = p
	return p
end

local function findNearestEnemy(maxDist: number): (Model?, Vector3?)
	local char = localPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local enemiesFolder = workspace:FindFirstChild("Enemies")
	if not hrp or not enemiesFolder then
		return nil, nil
	end
	local bestModel: Model? = nil
	local bestPos: Vector3? = nil
	local bestDist = maxDist
	for _, child in ipairs(enemiesFolder:GetChildren()) do
		if child:IsA("Model") and child.PrimaryPart then
			local d = (child.PrimaryPart.Position - hrp.Position).Magnitude
			if d < bestDist then
				bestDist = d
				bestModel = child
				bestPos = child.PrimaryPart.Position
			end
		end
	end
	return bestModel, bestPos
end

local function getAimDirection(): Vector3?
	local char = localPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hrp then
		return nil
	end
	if targetModel and targetModel.Parent and targetModel.PrimaryPart then
		local delta = targetModel.PrimaryPart.Position - hrp.Position
		local flat = Vector3.new(delta.X, 0, delta.Z)
		if flat.Magnitude > 0.1 then
			return flat.Unit
		end
	end
	return hrp.CFrame.LookVector
end

function CombatController.setProfile(profile: any)
	currentProfile = profile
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

	-- Soft Auto-Aim Reticle updater
	RunService.RenderStepped:Connect(function()
		local model, pos = findNearestEnemy(48)
		targetModel = model
		local ret = ensureReticle()
		if model and pos then
			local isBoss = model:GetAttribute("IsBoss") == true
			local dia = if isBoss then 15 else 6.5
			ret.Transparency = 0.35
			ret.Size = Vector3.new(0.18, dia, dia)
			ret.CFrame = CFrame.new(pos.X, 0.25, pos.Z) * CFrame.Angles(0, 0, math.rad(90))
		else
			ret.Transparency = 1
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
