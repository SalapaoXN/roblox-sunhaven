--!strict
-- UIController.luau
-- 100% code-generated Dark Obsidian & Sun Gold HUD, Boss Bar + Yellow Stagger Gauge,
-- PC Skill Bar / Mobile Radial Touch Cluster, Quest Tracker, Announcements, and Interactive Modals.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local ClassData = require(Shared:WaitForChild("ClassData"))
local ItemDatabase = require(Shared:WaitForChild("ItemDatabase"))
local QuestDatabase = require(Shared:WaitForChild("QuestDatabase"))

local UIFactory = require(script.Parent:WaitForChild("UIFactory"))
local VFXController = require(script.Parent:WaitForChild("VFXController"))

local UIController = {}

local P = GameConfig.PALETTE
local localPlayer = Players.LocalPlayer
local remotesRef: Folder? = nil
local combatRef: any = nil

local screenGui: ScreenGui
local profile: any = nil
local derived: any = nil
local activeModal: string? = nil

-- HUD element references
local classBadgeLbl: TextLabel
local hpFill: Frame
local hpTxt: TextLabel
local mpFill: Frame
local mpTxt: TextLabel
local expFill: Frame
local expTxt: TextLabel
local currencyLbl: TextLabel
local zoneLbl: TextLabel
local bossFrame: Frame
local bossNameLbl: TextLabel
local bossHpFill: Frame
local bossStaggerFill: Frame
local questTitleLbl: TextLabel
local questGoalLbl: TextLabel
local announceFrame: Frame
local announceLbl: TextLabel
local notifyFrame: Frame
local notifyLbl: TextLabel
local modalOverlay: Frame
local modalTitleLbl: TextLabel
local modalScroll: ScrollingFrame
local skillCooldownOverlays: { [string]: Frame } = {}
local skillButtons: { [number]: TextButton } = {}
local potionBtnRef: TextButton? = nil

local function clearChildren(container: Instance)
	for _, c in ipairs(container:GetChildren()) do
		if not c:IsA("UIListLayout") and not c:IsA("UIPadding") and not c:IsA("UIGridLayout") then
			c:Destroy()
		end
	end
end

local function invokeAction(action: string, arg: any?)
	if not remotesRef then
		return nil
	end
	local rf = remotesRef:FindFirstChild("ProgressionAction") :: RemoteFunction?
	if not rf then
		return nil
	end
	local ok, r1, r2 = pcall(function()
		return rf:InvokeServer(action, arg)
	end)
	if not ok then
		UIController.showNotify("Action Failed", tostring(r1), "warn")
		return nil
	end
	return r1, r2
end

function UIController.showNotify(title: string, sub: string?, kind: string?)
	if not notifyFrame then
		return
	end
	local text = if sub and sub ~= "" then (title .. "\n" .. sub) else title
	notifyLbl.Text = text
	notifyFrame.Visible = true
	notifyLbl.TextColor3 = if kind == "warn"
		then Color3.fromRGB(255, 110, 110)
		elseif kind == "level" then P.BrightGold
		elseif kind == "loot" then Color3.fromRGB(76, 209, 124)
		else P.Cream

	local token = os.clock()
	notifyFrame:SetAttribute("Token", token)
	task.delay(2.8, function()
		if notifyFrame and notifyFrame:GetAttribute("Token") == token then
			notifyFrame.Visible = false
		end
	end)
end

function UIController.showAnnouncement(message: string, color: Color3?)
	if not announceFrame then
		return
	end
	announceLbl.Text = message
	announceLbl.TextColor3 = color or P.BrightGold
	announceFrame.Visible = true
	local token = os.clock()
	announceFrame:SetAttribute("Token", token)
	task.delay(4.8, function()
		if announceFrame and announceFrame:GetAttribute("Token") == token then
			announceFrame.Visible = false
		end
	end)
end

function UIController.setZone(zoneName: string)
	if zoneLbl then
		zoneLbl.Text = zoneName
	end
end

function UIController.updateBossHUD(data: any)
	if not bossFrame then
		return
	end
	if not data or not data.active then
		bossFrame.Visible = false
		return
	end
	bossFrame.Visible = true
	local tag = if data.staggered then "  [STAGGERED!]" else ""
	bossNameLbl.Text = string.format("%s  Lv.%d%s", data.name or "Boss", data.level or 1, tag)
	local hpRatio = math.clamp((data.hp or 0) / math.max(1, data.maxHp or 1), 0, 1)
	local stRatio = math.clamp((data.stagger or 0) / math.max(1, data.staggerMax or 1), 0, 1)
	TweenService:Create(bossHpFill, TweenInfo.new(0.15), { Size = UDim2.fromScale(hpRatio, 1) }):Play()
	TweenService:Create(bossStaggerFill, TweenInfo.new(0.12), { Size = UDim2.fromScale(stRatio, 1) }):Play()
end

function UIController.triggerCooldown(skillId: string, duration: number)
	local ov = skillCooldownOverlays[skillId]
	if not ov then
		return
	end
	ov.Size = UDim2.fromScale(1, 1)
	ov.Visible = true
	TweenService:Create(ov, TweenInfo.new(duration, Enum.EasingStyle.Linear), {
		Size = UDim2.fromScale(1, 0),
	}):Play()
	task.delay(duration, function()
		if ov.Parent then
			ov.Visible = false
		end
	end)
end

local function refreshSkillBarLabels()
	if not profile then
		return
	end
	local cls = ClassData.CLASSES[profile.classId] or ClassData.CLASSES.knight
	for i = 1, 4 do
		local btn = skillButtons[i]
		if not btn then
			continue
		end
		local skillId: string? = nil
		if i <= 3 then
			skillId = cls.skills[i]
		elseif profile.subclassId and ClassData.AWAKENINGS[profile.subclassId] then
			skillId = ClassData.AWAKENINGS[profile.subclassId].signatureSkill
		end
		if skillId and ClassData.SKILLS[skillId] then
			local sk = ClassData.SKILLS[skillId]
			local key = if i == 4 then "4/G" else tostring(i)
			btn.Text = string.format("[%s]\n%s", key, sk.name)
			local ov = btn:FindFirstChild("CooldownOverlay") :: Frame?
			if ov then
				skillCooldownOverlays[skillId] = ov
			end
		else
			btn.Text = if i == 4 then "[4/G]\nLv.15\nAwaken" else "—"
		end
	end
end

local function refreshHUD()
	if not profile or not derived then
		return
	end
	local cls = ClassData.CLASSES[profile.classId] or ClassData.CLASSES.knight
	local subName = if profile.subclassId and ClassData.AWAKENINGS[profile.subclassId]
		then " • " .. ClassData.AWAKENINGS[profile.subclassId].name
		else ""
	classBadgeLbl.Text = string.format("Lv.%d %s%s", profile.level, cls.name, subName)

	local expNeed = GameConfig.expToNext(profile.level)
	local expRatio = math.clamp((profile.exp or 0) / math.max(1, expNeed), 0, 1)
	TweenService:Create(expFill, TweenInfo.new(0.2), { Size = UDim2.fromScale(expRatio, 1) }):Play()
	expTxt.Text = string.format("EXP %d / %d", profile.exp or 0, expNeed)

	currencyLbl.Text = string.format("Gold: %d  |  Shards: %d  |  CP: %d", profile.gold or 0, profile.shards or 0, derived.cp or 0)

	-- Quest tracker
	if profile.activeQuest then
		local qDef = QuestDatabase.getMainQuestById(profile.activeQuest.id)
		if qDef then
			questTitleLbl.Text = qDef.title
			local lines = {}
			for idx, g in ipairs(qDef.goals) do
				local cur = math.min(g.count, (profile.activeQuest.counts and profile.activeQuest.counts[idx]) or 0)
				table.insert(lines, string.format("%s: %d / %d", g.target, cur, g.count))
			end
			questGoalLbl.Text = table.concat(lines, "\n")
		end
	else
		questTitleLbl.Text = "All Main Quests Done!"
		questGoalLbl.Text = "Hunt bosses or forge to +10!"
	end

	-- Live potion button counter
	if potionBtnRef then
		local cnt = profile.potions or 0
		potionBtnRef.Text = if UserInputService.TouchEnabled
			then string.format("POT\n(x%d)", cnt)
			else string.format("[R]\nPotion\n(x%d)", cnt)
	end

	refreshSkillBarLabels()
end

local function makeRow(height: number): Frame
	local f = Instance.new("Frame")
	f.Size = UDim2.new(1, -12, 0, height)
	f.BackgroundColor3 = P.SlateNight
	f.BorderSizePixel = 0
	f.Parent = modalScroll
	UIFactory.addCorner(f, 8)
	UIFactory.addStroke(f, Color3.fromRGB(68, 76, 98), 1.2)
	return f
end

local function renderModalContent()
	clearChildren(modalScroll)
	if not activeModal then
		return
	end
	if not profile or not derived then
		modalTitleLbl.Text = "Sunhaven Chronicles"
		local loadingRow = makeRow(60)
		UIFactory.label(loadingRow, {
			Position = UDim2.new(0, 12, 0, 4),
			Size = UDim2.new(1, -24, 1, -8),
			XAlign = Enum.TextXAlignment.Center,
			Text = "Syncing player profile...",
			Color = P.BrightGold,
		})
		return
	end

	if activeModal == "class" then
		modalTitleLbl.Text = "Captain Valeria — Class & Awakening"
		local qSwitchRow = makeRow(46)
		local qSwitchBtn = UIFactory.button(qSwitchRow, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(0.92, 0, 0, 32),
			Text = "Open Quests & Turn In (J)",
			Color = Color3.fromRGB(58, 78, 122),
		})
		qSwitchBtn.Activated:Connect(function()
			UIController.openModal("quest")
		end)

		for _, cid in ipairs(ClassData.CLASS_ORDER) do
			local cls = ClassData.CLASSES[cid]
			local row = makeRow(68)
			UIFactory.label(row, {
				Position = UDim2.new(0, 12, 0, 6),
				Size = UDim2.new(0.65, 0, 0, 28),
				Text = cls.name .. (if profile.classId == cid then "  [ACTIVE]" else ""),
				Color = if profile.classId == cid then P.BrightGold else P.Cream,
			})
			UIFactory.label(row, {
				Position = UDim2.new(0, 12, 0, 34),
				Size = UDim2.new(0.68, 0, 0, 24),
				Text = cls.role,
				Color = Color3.fromRGB(180, 186, 198),
				Font = Enum.Font.Gotham,
			})
			local btn = UIFactory.button(row, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.fromOffset(110, 38),
				Text = if profile.classId == cid then "Selected" else "Select",
			})
			btn.Activated:Connect(function()
				invokeAction("selectClass", cid)
			end)
		end

		-- Awakening section
		local curCls = ClassData.CLASSES[profile.classId]
		if curCls and curCls.awakenings then
			local hdr = UIFactory.label(modalScroll, {
				Size = UDim2.new(1, -12, 0, 30),
				Text = string.format("Lv.%d Awakening Subclasses (%s)", GameConfig.AWAKENING_LEVEL, if profile.level >= GameConfig.AWAKENING_LEVEL then "UNLOCKED" else "LOCKED"),
				Color = P.BrightGold,
			})
			hdr.LayoutOrder = 10
			for _, subId in ipairs(curCls.awakenings) do
				local awk = ClassData.AWAKENINGS[subId]
				if awk then
					local row = makeRow(74)
					UIFactory.label(row, {
						Position = UDim2.new(0, 12, 0, 6),
						Size = UDim2.new(0.68, 0, 0, 26),
						Text = awk.name .. (if profile.subclassId == subId then "  [ACTIVE]" else ""),
						Color = awk.color,
					})
					UIFactory.label(row, {
						Position = UDim2.new(0, 12, 0, 34),
						Size = UDim2.new(0.7, 0, 0, 32),
						Text = awk.passive,
						Color = P.Cream,
						Font = Enum.Font.Gotham,
						Wrapped = true,
					})
					local btn = UIFactory.button(row, {
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.new(1, -12, 0.5, 0),
						Size = UDim2.fromOffset(110, 38),
						Text = if profile.level < GameConfig.AWAKENING_LEVEL then "Lv.15" elseif profile.subclassId == subId then "Active" else "Awaken",
					})
					btn.Activated:Connect(function()
						invokeAction("selectAwakening", subId)
					end)
				end
			end
		end

	elseif activeModal == "stats" then
		modalTitleLbl.Text = string.format("Character Stats & Skills  (SP: %d | SKP: %d)", profile.statPoints or 0, profile.skillPoints or 0)
		for _, statKey in ipairs(GameConfig.STAT_ORDER) do
			local info = GameConfig.STAT_INFO[statKey]
			local row = makeRow(54)
			local totalVal = derived.stats and derived.stats[statKey] or 0
			UIFactory.label(row, {
				Position = UDim2.new(0, 12, 0, 6),
				Size = UDim2.new(0.7, 0, 0, 22),
				Text = string.format("%s: %d", info.label, totalVal),
				Color = P.BrightGold,
			})
			UIFactory.label(row, {
				Position = UDim2.new(0, 12, 0, 28),
				Size = UDim2.new(0.72, 0, 0, 20),
				Text = info.desc,
				Color = Color3.fromRGB(180, 186, 198),
				Font = Enum.Font.Gotham,
			})
			local plusBtn = UIFactory.button(row, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.fromOffset(72, 34),
				Text = "+1",
			})
			plusBtn.Activated:Connect(function()
				invokeAction("allocateStat", statKey)
			end)
		end

		local cls = ClassData.CLASSES[profile.classId]
		if cls then
			for _, skId in ipairs(cls.skills) do
				local sk = ClassData.SKILLS[skId]
				if sk then
					local curLv = (profile.skillLevels and profile.skillLevels[skId]) or 0
					local row = makeRow(58)
					UIFactory.label(row, {
						Position = UDim2.new(0, 12, 0, 6),
						Size = UDim2.new(0.68, 0, 0, 24),
						Text = string.format("%s  (Lv.%d/%d)", sk.name, curLv, GameConfig.MAX_SKILL_RANK),
						Color = P.Cream,
					})
					UIFactory.label(row, {
						Position = UDim2.new(0, 12, 0, 30),
						Size = UDim2.new(0.7, 0, 0, 22),
						Text = string.format("MP %d • CD %.1fs • %s", sk.mp, sk.cd, sk.desc),
						Color = Color3.fromRGB(180, 186, 198),
						Font = Enum.Font.Gotham,
					})
					local upBtn = UIFactory.button(row, {
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.new(1, -12, 0.5, 0),
						Size = UDim2.fromOffset(92, 34),
						Text = if curLv >= GameConfig.MAX_SKILL_RANK then "MAX" else "Upgrade",
					})
					upBtn.Activated:Connect(function()
						invokeAction("upgradeSkill", skId)
					end)
				end
			end
		end

	elseif activeModal == "bag" then
		modalTitleLbl.Text = string.format("Inventory & Equipment  (%d/%d)", #(profile.inventory or {}), GameConfig.INV_MAX)
		local sellRow = makeRow(46)
		local sellBtn = UIFactory.button(sellRow, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(0.92, 0, 0, 32),
			Text = "Sell All Common Gear",
			Color = Color3.fromRGB(68, 42, 34),
		})
		sellBtn.Activated:Connect(function()
			invokeAction("sellCommon")
		end)

		for _, slot in ipairs({ "weapon", "armor", "ring" }) do
			local eq = profile.equipment and profile.equipment[slot]
			local row = makeRow(56)
			local rar = if eq then (GameConfig.RARITIES[eq.rarity] or GameConfig.RARITIES.common) else nil
			UIFactory.addStroke(row, if rar then rar.color else Color3.fromRGB(68, 76, 98), 1.6)
			local traitTxt = if eq and eq.trait and ItemDatabase.ENCHANT_TRAITS[eq.trait]
				then " • Trait: " .. ItemDatabase.ENCHANT_TRAITS[eq.trait].name
				else ""
			local label = if eq
				then string.format("[EQUIPPED %s] %s%s%s", string.upper(slot), eq.name, if (eq.forge or 0) > 0 then " +" .. eq.forge else "", traitTxt)
				else string.format("[EQUIPPED %s] Empty", string.upper(slot))
			UIFactory.label(row, {
				Position = UDim2.new(0, 12, 0, 4),
				Size = UDim2.new(1, -24, 1, -8),
				Text = label,
				Color = if rar then rar.color else Color3.fromRGB(140, 146, 160),
			})
		end

		for _, it in ipairs(profile.inventory or {}) do
			local rar = GameConfig.RARITIES[it.rarity] or GameConfig.RARITIES.common
			local row = makeRow(56)
			UIFactory.addStroke(row, rar.color, 1.5)
			UIFactory.label(row, {
				Position = UDim2.new(0, 12, 0, 4),
				Size = UDim2.new(0.68, 0, 1, -8),
				Text = string.format("%s [%s] (%s)", it.name, string.upper(it.rarity), string.upper(it.slot)),
				Color = rar.color,
			})
			local eqBtn = UIFactory.button(row, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.fromOffset(96, 34),
				Text = "Equip",
			})
			eqBtn.Activated:Connect(function()
				invokeAction("equipItem", it.uid)
			end)
		end

	elseif activeModal == "forge" then
		modalTitleLbl.Text = "Blacksmith Gorin — Forge & Enchant"
		local wep = profile.equipment and profile.equipment.weapon
		if wep then
			local cur = wep.forge or 0
			local cost = GameConfig.forgeCost(cur)
			local rar = GameConfig.RARITIES[wep.rarity] or GameConfig.RARITIES.common
			local infoRow = makeRow(82)
			UIFactory.addStroke(infoRow, rar.color, 2)
			UIFactory.label(infoRow, {
				Position = UDim2.new(0, 14, 0, 8),
				Size = UDim2.new(1, -28, 0, 30),
				Text = string.format("%s  +%d  →  +%d", wep.name, cur, math.min(GameConfig.FORGE_MAX, cur + 1)),
				Color = P.BrightGold,
			})
			UIFactory.label(infoRow, {
				Position = UDim2.new(0, 14, 0, 42),
				Size = UDim2.new(1, -28, 0, 28),
				Text = if cur >= GameConfig.FORGE_MAX
					then "MAX FORGE REACHED (+10)!"
					else string.format("Success: %d%%  |  Cost: %d Gold, %d Shards", math.round(cost.rate * 100), cost.gold, cost.shards),
				Color = P.Cream,
				Font = Enum.Font.Gotham,
			})

			local forgeBtn = UIFactory.button(makeRow(56), {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.new(0.9, 0, 0, 40),
				Text = if cur >= GameConfig.FORGE_MAX then "MAXED" else "FORGE WEAPON (+1)",
				Color = Color3.fromRGB(168, 98, 32),
			})
			forgeBtn.Activated:Connect(function()
				local res = invokeAction("forge")
				if type(res) == "table" and res.ok then
					VFXController.playSound(if res.success then "forgeOk" else "forgeFail")
				end
			end)

			local tDef = wep.trait and ItemDatabase.ENCHANT_TRAITS[wep.trait]
			local traitRow = makeRow(74)
			UIFactory.label(traitRow, {
				Position = UDim2.new(0, 14, 0, 8),
				Size = UDim2.new(0.65, 0, 0, 28),
				Text = "Trait: " .. (if tDef then tDef.name else "None"),
				Color = P.BrightGold,
			})
			UIFactory.label(traitRow, {
				Position = UDim2.new(0, 14, 0, 38),
				Size = UDim2.new(0.65, 0, 0, 26),
				Text = if tDef then tDef.desc else string.format("Cost: %d Gold, %d Shards", GameConfig.TRAIT_REROLL_COST.gold, GameConfig.TRAIT_REROLL_COST.shards),
				Color = P.Cream,
				Font = Enum.Font.Gotham,
			})
			local rerollBtn = UIFactory.button(traitRow, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.fromOffset(124, 38),
				Text = "Reroll Trait",
			})
			rerollBtn.Activated:Connect(function()
				invokeAction("rerollTrait")
			end)
		end

	elseif activeModal == "pets" then
		modalTitleLbl.Text = "Aether Spirit Pets"
		for _, petId in ipairs(ItemDatabase.PET_ORDER) do
			local pet = ItemDatabase.PETS[petId]
			local unlocked = table.find(profile.unlockedPets or {}, petId) ~= nil
			local equipped = profile.equippedPet == petId
			local row = makeRow(62)
			UIFactory.addStroke(row, pet.color, 1.5)
			UIFactory.label(row, {
				Position = UDim2.new(0, 12, 0, 6),
				Size = UDim2.new(0.68, 0, 0, 24),
				Text = pet.name .. (if equipped then "  [EQUIPPED]" else ""),
				Color = pet.color,
			})
			UIFactory.label(row, {
				Position = UDim2.new(0, 12, 0, 32),
				Size = UDim2.new(0.68, 0, 0, 22),
				Text = pet.desc,
				Color = P.Cream,
				Font = Enum.Font.Gotham,
			})
			local btn = UIFactory.button(row, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.fromOffset(104, 34),
				Text = if not unlocked then "Locked" elseif equipped then "Unequip" else "Equip",
			})
			btn.Activated:Connect(function()
				if unlocked then
					invokeAction("equipPet", if equipped then nil else petId)
				end
			end)
		end

	elseif activeModal == "warp" then
		modalTitleLbl.Text = "Zone Warp Portals"
		for _, zid in ipairs({ "town", "meadow", "ruins", "spire" }) do
			local z = GameConfig.ZONES[zid]
			local row = makeRow(60)
			UIFactory.label(row, {
				Position = UDim2.new(0, 12, 0, 8),
				Size = UDim2.new(0.65, 0, 0, 24),
				Text = z.name,
				Color = P.BrightGold,
			})
			UIFactory.label(row, {
				Position = UDim2.new(0, 12, 0, 32),
				Size = UDim2.new(0.65, 0, 0, 22),
				Text = if z.safe then "Safe Town Hub" else string.format("Recommended Lv.%d", z.rec),
				Color = P.Cream,
				Font = Enum.Font.Gotham,
			})
			local btn = UIFactory.button(row, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.fromOffset(104, 36),
				Text = "Warp",
			})
			btn.Activated:Connect(function()
				if remotesRef then
					local ev = remotesRef:FindFirstChild("RequestWarp") :: RemoteEvent?
					if ev then
						ev:FireServer(zid)
					end
				end
				UIController.closeModal()
			end)
		end

	elseif activeModal == "quest" then
		modalTitleLbl.Text = "Captain Valeria — Quests & Bounties"
		if profile.activeQuest then
			local qDef = QuestDatabase.getMainQuestById(profile.activeQuest.id)
			if qDef then
				local row = makeRow(104)
				UIFactory.label(row, {
					Position = UDim2.new(0, 12, 0, 8),
					Size = UDim2.new(0.66, 0, 0, 26),
					Text = "[MAIN] " .. qDef.title,
					Color = P.BrightGold,
				})
				local goalLines = { qDef.desc }
				local allDone = true
				for idx, g in ipairs(qDef.goals) do
					local cur = math.min(g.count, (profile.activeQuest.counts and profile.activeQuest.counts[idx]) or 0)
					if cur < g.count then
						allDone = false
					end
					table.insert(goalLines, string.format("• %s: %d / %d", g.target, cur, g.count))
				end
				UIFactory.label(row, {
					Position = UDim2.new(0, 12, 0, 34),
					Size = UDim2.new(0.66, 0, 0, 62),
					Text = table.concat(goalLines, "\n"),
					Color = P.Cream,
					Font = Enum.Font.Gotham,
					Wrapped = true,
				})
				local btn = UIFactory.button(row, {
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -12, 0.5, 0),
					Size = UDim2.fromOffset(112, 38),
					Text = if allDone then "Turn In!" else "In Progress",
					Color = if allDone then Color3.fromRGB(64, 148, 92) else P.SlateNight,
				})
				btn.Activated:Connect(function()
					invokeAction("turnInQuest")
				end)
			end
		else
			local doneRow = makeRow(54)
			UIFactory.label(doneRow, {
				Position = UDim2.new(0, 12, 0, 4),
				Size = UDim2.new(1, -24, 1, -8),
				Text = "All Main Quests Completed! Defeat bosses & forge to +10.",
				Color = P.BrightGold,
			})
		end

		-- Repeatable zone bounty info card
		local bountyDef = QuestDatabase.getZoneBounty(profile.zone or "meadow", profile.level or 1)
		local bRow = makeRow(74)
		UIFactory.label(bRow, {
			Position = UDim2.new(0, 12, 0, 8),
			Size = UDim2.new(1, -24, 0, 24),
			Text = "[BOUNTY] " .. bountyDef.title,
			Color = Color3.fromRGB(76, 209, 124),
		})
		UIFactory.label(bRow, {
			Position = UDim2.new(0, 12, 0, 34),
			Size = UDim2.new(1, -24, 0, 32),
			Text = string.format("%s  •  Reward: %d EXP, %d Gold, %d Shards", bountyDef.desc, bountyDef.reward.exp, bountyDef.reward.gold, bountyDef.reward.shards),
			Color = P.Cream,
			Font = Enum.Font.Gotham,
			Wrapped = true,
		})
	end
end

function UIController.openModal(name: string)
	activeModal = name
	modalOverlay.Visible = true
	renderModalContent()
end

function UIController.closeModal()
	activeModal = nil
	modalOverlay.Visible = false
end

function UIController.isModalOpen(): boolean
	return activeModal ~= nil
end

function UIController.toggleModal(name: string)
	if activeModal == name then
		UIController.closeModal()
	else
		UIController.openModal(name)
	end
end

function UIController.openNpcUI(npcId: string)
	if npcId == "gorin" then
		UIController.openModal("forge")
	elseif npcId == "mira" then
		UIController.openModal("bag")
	elseif npcId == "elara" then
		UIController.openModal("pets")
	elseif npcId == "valeria" then
		UIController.openModal("class")
	end
end

function UIController.setProfile(newProfile: any, newDerived: any)
	profile = newProfile
	derived = newDerived
	refreshHUD()
	if activeModal then
		renderModalContent()
	end
end

function UIController.init(remotes: Folder, combatController: any)
	remotesRef = remotes
	combatRef = combatController

	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local old = playerGui:FindFirstChild("SunhavenHUD")
	if old then
		old:Destroy()
	end

	screenGui = Instance.new("ScreenGui")
	screenGui.Name = "SunhavenHUD"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = true
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = playerGui

	-- Responsive UIScale
	local uiScale = Instance.new("UIScale")
	uiScale.Scale = if UserInputService.TouchEnabled then 0.9 else 1.0
	uiScale.Parent = screenGui

	-- 1. Top-Left Player HUD (offset below Roblox CoreGui top-left buttons)
	local hud = UIFactory.panel(screenGui, {
		Name = "PlayerHUD",
		Position = UDim2.new(0, 14, 0, 58),
		Size = UDim2.fromOffset(290, 128),
	})
	classBadgeLbl = UIFactory.label(hud, {
		Position = UDim2.new(0, 10, 0, 6),
		Size = UDim2.new(1, -20, 0, 22),
		Text = "Lv.1 Aegis Knight",
		Color = P.BrightGold,
	})
	local _, hf, ht = UIFactory.bar(hud, "HpBar", UDim2.new(0, 10, 0, 32), UDim2.new(1, -20, 0, 20), P.HpRed)
	hpFill, hpTxt = hf, ht
	local _, mf, mt = UIFactory.bar(hud, "MpBar", UDim2.new(0, 10, 0, 56), UDim2.new(1, -20, 0, 18), P.MpBlue)
	mpFill, mpTxt = mf, mt
	mpTxt.Text = "MP"
	local _, ef, et = UIFactory.bar(hud, "ExpBar", UDim2.new(0, 10, 0, 78), UDim2.new(1, -20, 0, 16), P.ExpGold)
	expFill, expTxt = ef, et
	currencyLbl = UIFactory.label(hud, {
		Position = UDim2.new(0, 10, 0, 99),
		Size = UDim2.new(1, -20, 0, 20),
		Text = "Gold: 0  |  Shards: 0  |  CP: 0",
		Color = P.Cream,
	})

	-- Live Humanoid HP & replicated MP attribute bar updater
	task.spawn(function()
		while screenGui.Parent do
			local char = localPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then
				local r = math.clamp(hum.Health / math.max(1, hum.MaxHealth), 0, 1)
				hpFill.Size = UDim2.fromScale(r, 1)
				hpTxt.Text = string.format("HP %d / %d", math.round(hum.Health), math.round(hum.MaxHealth))
			end
			local curMp = localPlayer:GetAttribute("MP")
			local maxMp = localPlayer:GetAttribute("MaxMP")
			if type(curMp) == "number" and type(maxMp) == "number" and maxMp > 0 then
				local mr = math.clamp(curMp / maxMp, 0, 1)
				mpFill.Size = UDim2.fromScale(mr, 1)
				mpTxt.Text = string.format("MP %d / %d", math.round(curMp), math.round(maxMp))
			end
			task.wait(0.1)
		end
	end)

	-- 2. Top-Center Zone Label & Dynamic Boss Bar (+ Yellow Stagger Gauge)
	local zonePanel = UIFactory.panel(screenGui, {
		Name = "ZonePanel",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 14),
		Size = UDim2.fromOffset(260, 34),
	})
	zoneLbl = UIFactory.label(zonePanel, {
		Size = UDim2.fromScale(1, 1),
		XAlign = Enum.TextXAlignment.Center,
		Text = "Sunhaven Plaza",
		Color = P.BrightGold,
	})

	bossFrame = UIFactory.panel(screenGui, {
		Name = "BossHUD",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 56),
		Size = UDim2.fromOffset(420, 62),
		Visible = false,
		BorderThickness = 2,
	})
	bossNameLbl = UIFactory.label(bossFrame, {
		Position = UDim2.new(0, 10, 0, 4),
		Size = UDim2.new(1, -20, 0, 20),
		XAlign = Enum.TextXAlignment.Center,
		Text = "Boss",
		Color = P.BrightGold,
	})
	local _, bhf = UIFactory.bar(bossFrame, "BossHp", UDim2.new(0, 12, 0, 26), UDim2.new(1, -24, 0, 16), P.HpRed)
	bossHpFill = bhf
	local _, bsf = UIFactory.bar(bossFrame, "BossStagger", UDim2.new(0, 12, 0, 46), UDim2.new(1, -24, 0, 10), P.StaggerYellow)
	bossStaggerFill = bsf

	-- 3. Top-Right Navigation Bar & Quest Tracker
	local nav = Instance.new("Frame")
	nav.Name = "NavBar"
	nav.AnchorPoint = Vector2.new(1, 0)
	nav.Position = UDim2.new(1, -14, 0, 14)
	nav.Size = UDim2.fromOffset(384, 36)
	nav.BackgroundTransparency = 1
	nav.Parent = screenGui

	local navLayout = Instance.new("UIListLayout", nav)
	navLayout.FillDirection = Enum.FillDirection.Horizontal
	navLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	navLayout.Padding = UDim.new(0, 6)

	local navDefs = {
		{ id = "class", lbl = "Class" },
		{ id = "stats", lbl = "C" },
		{ id = "bag", lbl = "I" },
		{ id = "forge", lbl = "K" },
		{ id = "quest", lbl = "J" },
		{ id = "pets", lbl = "P" },
		{ id = "warp", lbl = "M" },
	}
	for _, nd in ipairs(navDefs) do
		local b = UIFactory.button(nav, {
			Size = UDim2.fromOffset(if nd.id == "class" then 66 else 44, 34),
			Text = nd.lbl,
		})
		b.Activated:Connect(function()
			UIController.toggleModal(nd.id)
		end)
	end

	local questCard = UIFactory.panel(screenGui, {
		Name = "QuestTracker",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 58),
		Size = UDim2.fromOffset(250, 74),
	})
	questTitleLbl = UIFactory.label(questCard, {
		Position = UDim2.new(0, 10, 0, 6),
		Size = UDim2.new(1, -20, 0, 22),
		Text = "Slime Invasion",
		Color = P.BrightGold,
	})
	questGoalLbl = UIFactory.label(questCard, {
		Position = UDim2.new(0, 10, 0, 30),
		Size = UDim2.new(1, -20, 0, 36),
		Text = "slime: 0 / 8",
		Color = P.Cream,
		Font = Enum.Font.Gotham,
		Wrapped = true,
	})
	-- Make QuestTracker card clickable to open the Quest modal
	local questClick = Instance.new("TextButton")
	questClick.Name = "QuestClickOverlay"
	questClick.Size = UDim2.fromScale(1, 1)
	questClick.BackgroundTransparency = 1
	questClick.Text = ""
	questClick.Parent = questCard
	questClick.Activated:Connect(function()
		UIController.toggleModal("quest")
	end)

	-- 4. Bottom Action Controls (PC 6-slot bar OR Touch radial cluster)
	if UserInputService.TouchEnabled then
		local cluster = Instance.new("Frame")
		cluster.Name = "TouchCluster"
		cluster.AnchorPoint = Vector2.new(1, 1)
		cluster.Position = UDim2.new(1, -20, 1, -20)
		cluster.Size = UDim2.fromOffset(210, 210)
		cluster.BackgroundTransparency = 1
		cluster.Parent = screenGui

		local atkBtn = UIFactory.button(cluster, {
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.fromScale(1, 1),
			Size = UDim2.fromOffset(88, 88),
			Radius = 44,
			Text = "ATK",
			Color = Color3.fromRGB(168, 122, 36),
		})
		atkBtn.Activated:Connect(function()
			combatRef.basicAttack()
		end)

		local positions = {
			UDim2.new(0, 18, 1, -18),
			UDim2.new(0, 32, 0, 38),
			UDim2.new(1, -78, 0, 12),
		}
		for i = 1, 3 do
			local sb = UIFactory.button(cluster, {
				Position = positions[i],
				Size = UDim2.fromOffset(58, 58),
				Radius = 29,
				Text = "S" .. i,
			})
			sb.Activated:Connect(function()
				combatRef.castSkillSlot(i)
			end)
			skillButtons[i] = sb
		end

		local dashBtn = UIFactory.button(cluster, {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, -68, 1, -18),
			Size = UDim2.fromOffset(58, 58),
			Radius = 29,
			Text = "DASH",
		})
		dashBtn.Activated:Connect(function()
			combatRef.dash()
		end)

		local potBtn = UIFactory.button(cluster, {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, -68, 1, -86),
			Size = UDim2.fromOffset(58, 58),
			Radius = 29,
			Text = "POT\n(x3)",
			Color = Color3.fromRGB(48, 126, 72),
		})
		potBtn.Activated:Connect(function()
			combatRef.usePotion()
		end)
		potionBtnRef = potBtn
	else
		local bar = UIFactory.panel(screenGui, {
			Name = "SkillBar",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -18),
			Size = UDim2.fromOffset(472, 76),
		})
		local layout = Instance.new("UIListLayout", bar)
		layout.FillDirection = Enum.FillDirection.Horizontal
		layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		layout.VerticalAlignment = Enum.VerticalAlignment.Center
		layout.Padding = UDim.new(0, 8)

		for i = 1, 4 do
			local sb = UIFactory.button(bar, {
				Size = UDim2.fromOffset(78, 60),
				Text = "[" .. i .. "]",
			})
			local ov = Instance.new("Frame")
			ov.Name = "CooldownOverlay"
			ov.AnchorPoint = Vector2.new(0, 1)
			ov.Position = UDim2.fromScale(0, 1)
			ov.Size = UDim2.fromScale(1, 0)
			ov.BackgroundColor3 = Color3.new(0, 0, 0)
			ov.BackgroundTransparency = 0.45
			ov.BorderSizePixel = 0
			ov.Visible = false
			ov.Parent = sb
			UIFactory.addCorner(ov, 8)

			sb.Activated:Connect(function()
				combatRef.castSkillSlot(i)
			end)
			skillButtons[i] = sb
		end

		local dashBtn = UIFactory.button(bar, {
			Size = UDim2.fromOffset(62, 60),
			Text = "[Q]\nDash",
		})
		dashBtn.Activated:Connect(function()
			combatRef.dash()
		end)

		local potBtn = UIFactory.button(bar, {
			Size = UDim2.fromOffset(64, 60),
			Text = "[R]\nPotion\n(x3)",
			Color = Color3.fromRGB(48, 126, 72),
		})
		potBtn.Activated:Connect(function()
			combatRef.usePotion()
		end)
		potionBtnRef = potBtn
	end

	-- 5. Server Announcement & Toast Notify
	announceFrame = UIFactory.panel(screenGui, {
		Name = "Announcement",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 126),
		Size = UDim2.fromOffset(520, 42),
		Visible = false,
		BorderThickness = 2,
	})
	announceLbl = UIFactory.label(announceFrame, {
		Size = UDim2.fromScale(0.96, 1),
		Position = UDim2.fromScale(0.02, 0),
		XAlign = Enum.TextXAlignment.Center,
		Color = P.BrightGold,
	})

	notifyFrame = UIFactory.panel(screenGui, {
		Name = "NotifyToast",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -104),
		Size = UDim2.fromOffset(320, 54),
		Visible = false,
	})
	notifyLbl = UIFactory.label(notifyFrame, {
		Size = UDim2.fromScale(0.94, 0.9),
		Position = UDim2.fromScale(0.03, 0.05),
		XAlign = Enum.TextXAlignment.Center,
		Wrapped = true,
	})

	-- 6. Center Modal Window
	modalOverlay = UIFactory.panel(screenGui, {
		Name = "ModalWindow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(540, 430),
		Visible = false,
		BorderThickness = 2,
	})
	modalOverlay.Active = true
	modalTitleLbl = UIFactory.label(modalOverlay, {
		Position = UDim2.new(0, 16, 0, 10),
		Size = UDim2.new(1, -80, 0, 32),
		Color = P.BrightGold,
	})
	local closeBtn = UIFactory.button(modalOverlay, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 10),
		Size = UDim2.fromOffset(36, 32),
		Text = "X",
		Color = Color3.fromRGB(96, 36, 36),
	})
	closeBtn.Activated:Connect(UIController.closeModal)

	modalScroll = Instance.new("ScrollingFrame")
	modalScroll.Position = UDim2.new(0, 12, 0, 50)
	modalScroll.Size = UDim2.new(1, -24, 1, -62)
	modalScroll.BackgroundTransparency = 1
	modalScroll.BorderSizePixel = 0
	modalScroll.ScrollBarThickness = 6
	modalScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	modalScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	modalScroll.Parent = modalOverlay

	local list = Instance.new("UIListLayout", modalScroll)
	list.Padding = UDim.new(0, 8)
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
end

return UIController
