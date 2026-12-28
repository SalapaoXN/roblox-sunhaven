--!strict
-- UIController.luau
-- Path of Exile / Diablo-Grade Dark Obsidian & Sun-Gold ARPG HUD:
--   - Bottom-Center Action Dock with Crimson Health Globe (102x102), Sapphire Mana Globe (102x102),
--     6 beveled action slots (1-4, Q Dash, R Ruby Flask) with keybind pills, currency/CP ribbon & 8px Golden EXP bar
--   - Mobile/Tablet radial touch cluster preserved
--   - Top-Center tapered Zone Banner + 480x68 Boss HP & Yellow Stagger Gauge
--   - Top-Right menu pills + styled QuestTracker card
--   - Upgraded 620x470 ModalWindow with dark backdrop, 1-click category tabs & centerpiece Forge Anvil card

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
local goldPillLbl: TextLabel
local shardPillLbl: TextLabel
local cpPillLbl: TextLabel
local hpFill: Frame
local hpTxt: TextLabel
local mpFill: Frame
local mpTxt: TextLabel
local expFill: Frame
local expTxt: TextLabel
local zoneLbl: TextLabel
local bossFrame: Frame
local bossNameLbl: TextLabel
local bossHpFill: Frame
local bossStaggerFill: Frame
local questTitleLbl: TextLabel
local questGoalLbl: TextLabel
local questProgFill: Frame
local announceFrame: Frame
local announceLbl: TextLabel
local notifyFrame: Frame
local notifyLbl: TextLabel
local modalBackdrop: Frame
local modalOverlay: Frame
local modalTitleLbl: TextLabel
local modalScroll: ScrollingFrame
local modalTabs: { [string]: TextButton } = {}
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
		zoneLbl.Text = string.upper(zoneName)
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
	local tag = if data.staggered then "  [STAGGER BREAK!]" else ""
	bossNameLbl.Text = string.format("👑 %s  •  Lv.%d%s", data.name or "Boss", data.level or 1, tag)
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
		local titleLbl = btn:FindFirstChild("SlotTitle") :: TextLabel?
		local mpLbl = btn:FindFirstChild("MpTag") :: TextLabel?
		if skillId and ClassData.SKILLS[skillId] then
			local sk = ClassData.SKILLS[skillId]
			if titleLbl then
				titleLbl.Text = sk.name
			else
				btn.Text = sk.name
			end
			if mpLbl then
				mpLbl.Text = tostring(sk.mp) .. " MP"
			end
			local ov = btn:FindFirstChild("CooldownOverlay") :: Frame?
			if ov then
				skillCooldownOverlays[skillId] = ov
			end
		else
			if titleLbl then
				titleLbl.Text = if i == 4 then "Lv.15\nAwaken" else "—"
			else
				btn.Text = "—"
			end
			if mpLbl then
				mpLbl.Text = ""
			end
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
	if classBadgeLbl then
		classBadgeLbl.Text = string.format("Lv.%d  %s%s", profile.level, cls.name, subName)
	end

	local expNeed = GameConfig.expToNext(profile.level)
	local expRatio = math.clamp((profile.exp or 0) / math.max(1, expNeed), 0, 1)
	if expFill then
		TweenService:Create(expFill, TweenInfo.new(0.2), { Size = UDim2.fromScale(expRatio, 1) }):Play()
	end
	if expTxt then
		expTxt.Text = string.format("EXP %d / %d (%d%%)", profile.exp or 0, expNeed, math.round(expRatio * 100))
	end

	if goldPillLbl then
		goldPillLbl.Text = string.format("● %d G", profile.gold or 0)
	end
	if shardPillLbl then
		shardPillLbl.Text = string.format("◆ %d", profile.shards or 0)
	end
	if cpPillLbl then
		cpPillLbl.Text = string.format("⚡ CP %d", derived.cp or 0)
	end

	-- Quest tracker card
	if profile.activeQuest then
		local qDef = QuestDatabase.getMainQuestById(profile.activeQuest.id)
		if qDef then
			questTitleLbl.Text = qDef.title
			local lines = {}
			local doneSum, totalSum = 0, 0
			for idx, g in ipairs(qDef.goals) do
				local cur = math.min(g.count, (profile.activeQuest.counts and profile.activeQuest.counts[idx]) or 0)
				doneSum += cur
				totalSum += g.count
				table.insert(lines, string.format("%s: %d/%d", g.target, cur, g.count))
			end
			questGoalLbl.Text = table.concat(lines, " • ")
			if questProgFill then
				questProgFill.Size = UDim2.fromScale(math.clamp(doneSum / math.max(1, totalSum), 0, 1), 1)
			end
		end
	else
		questTitleLbl.Text = "All Main Quests Done!"
		questGoalLbl.Text = "Hunt bosses & forge +10!"
		if questProgFill then
			questProgFill.Size = UDim2.fromScale(1, 1)
		end
	end

	if potionBtnRef then
		local cnt = profile.potions or 0
		local titleLbl = potionBtnRef:FindFirstChild("SlotTitle") :: TextLabel?
		if titleLbl then
			titleLbl.Text = string.format("Ruby\nFlask\n(x%d)", cnt)
		else
			potionBtnRef.Text = string.format("POT\n(x%d)", cnt)
		end
	end

	refreshSkillBarLabels()
end

local function makeRow(height: number, borderColor: Color3?): Frame
	local f = Instance.new("Frame")
	f.Size = UDim2.new(1, -12, 0, height)
	f.BackgroundColor3 = Color3.fromRGB(22, 27, 42)
	f.BorderSizePixel = 0
	f.Parent = modalScroll
	UIFactory.addCorner(f, 8)
	UIFactory.addGradient(f, Color3.fromRGB(30, 37, 56), Color3.fromRGB(16, 20, 32), 90)
	UIFactory.addStroke(f, borderColor or Color3.fromRGB(88, 96, 122), 1.4, 0.1)
	return f
end

local function updateModalTabHighlight()
	for id, btn in pairs(modalTabs) do
		local st = btn:FindFirstChildOfClass("UIStroke")
		if id == activeModal then
			btn.TextColor3 = P.BrightGold
			if st then
				st.Color = P.BrightGold
				st.Thickness = 2
			end
		else
			btn.TextColor3 = Color3.fromRGB(185, 192, 210)
			if st then
				st.Color = Color3.fromRGB(96, 86, 62)
				st.Thickness = 1.2
			end
		end
	end
end

local function renderModalContent()
	clearChildren(modalScroll)
	updateModalTabHighlight()
	if not activeModal then
		return
	end
	if not profile or not derived then
		modalTitleLbl.Text = "Sunhaven Chronicles"
		local loadingRow = makeRow(60, P.SunGold)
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
		for _, cid in ipairs(ClassData.CLASS_ORDER) do
			local cls = ClassData.CLASSES[cid]
			local isActive = profile.classId == cid
			local row = makeRow(68, if isActive then P.BrightGold else cls.color)
			UIFactory.label(row, {
				Position = UDim2.new(0, 14, 0, 6),
				Size = UDim2.new(0.66, 0, 0, 26),
				Text = cls.name .. (if isActive then "  ★ ACTIVE" else ""),
				Color = if isActive then P.BrightGold else P.Cream,
			})
			UIFactory.label(row, {
				Position = UDim2.new(0, 14, 0, 34),
				Size = UDim2.new(0.68, 0, 0, 24),
				Text = cls.role,
				Color = Color3.fromRGB(185, 192, 208),
				Font = Enum.Font.Gotham,
			})
			local btn = UIFactory.button(row, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.fromOffset(112, 36),
				Text = if isActive then "Selected" else "Select",
				Color = if isActive then Color3.fromRGB(58, 92, 56) else Color3.fromRGB(36, 46, 72),
			})
			btn.Activated:Connect(function()
				invokeAction("selectClass", cid)
			end)
		end

		local curCls = ClassData.CLASSES[profile.classId]
		if curCls and curCls.awakenings then
			UIFactory.label(modalScroll, {
				Size = UDim2.new(1, -12, 0, 28),
				Text = string.format("Lv.%d Awakening Subclasses (%s)", GameConfig.AWAKENING_LEVEL, if profile.level >= GameConfig.AWAKENING_LEVEL then "UNLOCKED" else "LOCKED"),
				Color = P.BrightGold,
			})
			for _, subId in ipairs(curCls.awakenings) do
				local awk = ClassData.AWAKENINGS[subId]
				if awk then
					local row = makeRow(74, awk.color)
					UIFactory.label(row, {
						Position = UDim2.new(0, 14, 0, 6),
						Size = UDim2.new(0.68, 0, 0, 26),
						Text = awk.name .. (if profile.subclassId == subId then "  ★ ACTIVE" else ""),
						Color = awk.color,
					})
					UIFactory.label(row, {
						Position = UDim2.new(0, 14, 0, 34),
						Size = UDim2.new(0.7, 0, 0, 32),
						Text = awk.passive,
						Color = P.Cream,
						Font = Enum.Font.Gotham,
						Wrapped = true,
					})
					local btn = UIFactory.button(row, {
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.new(1, -12, 0.5, 0),
						Size = UDim2.fromOffset(112, 36),
						Text = if profile.level < GameConfig.AWAKENING_LEVEL then "Lv.15" elseif profile.subclassId == subId then "Active" else "Awaken",
					})
					btn.Activated:Connect(function()
						invokeAction("selectAwakening", subId)
					end)
				end
			end
		end

	elseif activeModal == "stats" then
		modalTitleLbl.Text = string.format("Stats & Skills  (SP: %d  |  SKP: %d)", profile.statPoints or 0, profile.skillPoints or 0)
		for _, statKey in ipairs(GameConfig.STAT_ORDER) do
			local info = GameConfig.STAT_INFO[statKey]
			local row = makeRow(54, P.SunGold)
			local totalVal = derived.stats and derived.stats[statKey] or 0
			UIFactory.label(row, {
				Position = UDim2.new(0, 14, 0, 6),
				Size = UDim2.new(0.7, 0, 0, 22),
				Text = string.format("%s: %d", info.label, totalVal),
				Color = P.BrightGold,
			})
			UIFactory.label(row, {
				Position = UDim2.new(0, 14, 0, 28),
				Size = UDim2.new(0.72, 0, 0, 20),
				Text = info.desc,
				Color = Color3.fromRGB(185, 192, 208),
				Font = Enum.Font.Gotham,
			})
			local plusBtn = UIFactory.button(row, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.fromOffset(74, 34),
				Text = "+1",
				Color = Color3.fromRGB(142, 102, 34),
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
						Position = UDim2.new(0, 14, 0, 6),
						Size = UDim2.new(0.68, 0, 0, 24),
						Text = string.format("%s  (Lv.%d/%d)", sk.name, curLv, GameConfig.MAX_SKILL_RANK),
						Color = P.Cream,
					})
					UIFactory.label(row, {
						Position = UDim2.new(0, 14, 0, 30),
						Size = UDim2.new(0.7, 0, 0, 22),
						Text = string.format("MP %d • CD %.1fs • %s", sk.mp, sk.cd, sk.desc),
						Color = Color3.fromRGB(180, 186, 198),
						Font = Enum.Font.Gotham,
					})
					local upBtn = UIFactory.button(row, {
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.new(1, -12, 0.5, 0),
						Size = UDim2.fromOffset(96, 34),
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
			Size = UDim2.new(0.94, 0, 0, 32),
			Text = "Sell All Common Gear",
			Color = Color3.fromRGB(108, 46, 34),
		})
		sellBtn.Activated:Connect(function()
			invokeAction("sellCommon")
		end)

		for _, slot in ipairs({ "weapon", "armor", "ring" }) do
			local eq = profile.equipment and profile.equipment[slot]
			local rar = if eq then (GameConfig.RARITIES[eq.rarity] or GameConfig.RARITIES.common) else nil
			local row = makeRow(56, if rar then rar.color else nil)
			local traitTxt = if eq and eq.trait and ItemDatabase.ENCHANT_TRAITS[eq.trait]
				then " • " .. ItemDatabase.ENCHANT_TRAITS[eq.trait].name
				else ""
			local label = if eq
				then string.format("[%s] %s%s%s", string.upper(slot), eq.name, if (eq.forge or 0) > 0 then " +" .. eq.forge else "", traitTxt)
				else string.format("[%s] Empty", string.upper(slot))
			UIFactory.label(row, {
				Position = UDim2.new(0, 14, 0, 4),
				Size = UDim2.new(1, -28, 1, -8),
				Text = label,
				Color = if rar then rar.color else Color3.fromRGB(140, 146, 160),
			})
		end

		for _, it in ipairs(profile.inventory or {}) do
			local rar = GameConfig.RARITIES[it.rarity] or GameConfig.RARITIES.common
			local row = makeRow(56, rar.color)
			UIFactory.label(row, {
				Position = UDim2.new(0, 14, 0, 4),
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

			-- Centerpiece Anvil Forge Card
			local anvilCard = makeRow(124, rar.color)
			UIFactory.label(anvilCard, {
				Position = UDim2.new(0, 14, 0, 8),
				Size = UDim2.new(1, -28, 0, 26),
				XAlign = Enum.TextXAlignment.Center,
				Text = "⚒ MASTERWORK ANVIL ⚒",
				Color = P.BrightGold,
			})
			UIFactory.label(anvilCard, {
				Position = UDim2.new(0, 14, 0, 38),
				Size = UDim2.new(1, -28, 0, 30),
				XAlign = Enum.TextXAlignment.Center,
				Text = string.format("%s   +%d  →  +%d", wep.name, cur, math.min(GameConfig.FORGE_MAX, cur + 1)),
				Color = rar.color,
			})
			UIFactory.label(anvilCard, {
				Position = UDim2.new(0, 14, 0, 74),
				Size = UDim2.new(1, -28, 0, 34),
				XAlign = Enum.TextXAlignment.Center,
				Text = if cur >= GameConfig.FORGE_MAX
					then "MAX FORGE REACHED (+10)!"
					else string.format("Success Rate: %d%%   |   Cost: %d Gold  •  %d Aether Shards", math.round(cost.rate * 100), cost.gold, cost.shards),
				Color = P.Cream,
				Font = Enum.Font.Gotham,
			})

			local forgeBtn = UIFactory.button(makeRow(56, Color3.fromRGB(255, 174, 72)), {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.new(0.92, 0, 0, 40),
				Text = if cur >= GameConfig.FORGE_MAX then "MAXED" else "FORGE WEAPON (+1)",
				Color = Color3.fromRGB(168, 92, 26),
			})
			forgeBtn.Activated:Connect(function()
				local res = invokeAction("forge")
				if type(res) == "table" and res.ok then
					VFXController.playSound(if res.success then "forgeOk" else "forgeFail")
				end
			end)

			local tDef = wep.trait and ItemDatabase.ENCHANT_TRAITS[wep.trait]
			local traitRow = makeRow(74, Color3.fromRGB(185, 103, 255))
			UIFactory.label(traitRow, {
				Position = UDim2.new(0, 14, 0, 8),
				Size = UDim2.new(0.65, 0, 0, 26),
				Text = "Enchant Trait: " .. (if tDef then tDef.name else "None"),
				Color = Color3.fromRGB(215, 165, 255),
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
				Color = Color3.fromRGB(88, 48, 138),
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
			local row = makeRow(62, pet.color)
			UIFactory.label(row, {
				Position = UDim2.new(0, 14, 0, 6),
				Size = UDim2.new(0.68, 0, 0, 24),
				Text = pet.name .. (if equipped then "  ★ EQUIPPED" else ""),
				Color = pet.color,
			})
			UIFactory.label(row, {
				Position = UDim2.new(0, 14, 0, 32),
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
			local unlocked = zid == "town" or table.find(profile.unlockedZones or {}, zid) ~= nil
			local row = makeRow(60, if unlocked then P.SunGold else Color3.fromRGB(90, 96, 112))
			UIFactory.label(row, {
				Position = UDim2.new(0, 14, 0, 8),
				Size = UDim2.new(0.65, 0, 0, 24),
				Text = z.name .. (if unlocked then "" else "  [LOCKED]"),
				Color = if unlocked then P.BrightGold else Color3.fromRGB(140, 146, 162),
			})
			UIFactory.label(row, {
				Position = UDim2.new(0, 14, 0, 32),
				Size = UDim2.new(0.65, 0, 0, 22),
				Text = if z.safe then "Safe Town Hub" else string.format("Recommended Lv.%d", z.rec),
				Color = P.Cream,
				Font = Enum.Font.Gotham,
			})
			local btn = UIFactory.button(row, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.fromOffset(104, 36),
				Text = if unlocked then "Warp" else "Locked",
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
		modalTitleLbl.Text = "Quests & Zone Bounties"
		if profile.activeQuest then
			local qDef = QuestDatabase.getMainQuestById(profile.activeQuest.id)
			if qDef then
				local row = makeRow(104, P.SunGold)
				UIFactory.label(row, {
					Position = UDim2.new(0, 14, 0, 8),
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
					Position = UDim2.new(0, 14, 0, 34),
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
					Color = if allDone then Color3.fromRGB(64, 148, 92) else Color3.fromRGB(36, 42, 62),
				})
				btn.Activated:Connect(function()
					invokeAction("turnInQuest")
				end)
			end
		end

		local bountyDef = QuestDatabase.getZoneBounty(profile.zone or "meadow", profile.level or 1)
		local bRow = makeRow(74, Color3.fromRGB(76, 209, 124))
		UIFactory.label(bRow, {
			Position = UDim2.new(0, 14, 0, 8),
			Size = UDim2.new(1, -28, 0, 24),
			Text = "[BOUNTY] " .. bountyDef.title,
			Color = Color3.fromRGB(76, 209, 124),
		})
		UIFactory.label(bRow, {
			Position = UDim2.new(0, 14, 0, 34),
			Size = UDim2.new(1, -28, 0, 32),
			Text = string.format("%s  •  Reward: %d EXP, %d Gold, %d Shards", bountyDef.desc, bountyDef.reward.exp, bountyDef.reward.gold, bountyDef.reward.shards),
			Color = P.Cream,
			Font = Enum.Font.Gotham,
			Wrapped = true,
		})
	end
end

function UIController.openModal(name: string)
	activeModal = name
	modalBackdrop.Visible = true
	modalOverlay.Visible = true
	renderModalContent()
end

function UIController.closeModal()
	activeModal = nil
	modalBackdrop.Visible = false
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

local function makeActionSlot(parent: Instance, keyText: string, defaultTitle: string, isFlask: boolean?): TextButton
	local b = UIFactory.button(parent, {
		Size = UDim2.fromOffset(62, 62),
		Text = "",
		Color = if isFlask then Color3.fromRGB(88, 28, 36) else Color3.fromRGB(26, 32, 50),
		BorderColor = if isFlask then Color3.fromRGB(235, 92, 92) else P.SunGold,
		BorderThickness = 1.6,
	})

	-- Keybind pill badge (20x16px) at top-left
	local pill = Instance.new("Frame")
	pill.Size = UDim2.fromOffset(20, 16)
	pill.Position = UDim2.fromOffset(3, 3)
	pill.BackgroundColor3 = Color3.fromRGB(16, 18, 26)
	pill.BorderSizePixel = 0
	pill.ZIndex = 4
	pill.Parent = b
	UIFactory.addCorner(pill, 4)
	UIFactory.addStroke(pill, P.SunGold, 1, 0.2)
	UIFactory.label(pill, {
		Size = UDim2.fromScale(1, 1),
		XAlign = Enum.TextXAlignment.Center,
		Text = keyText,
		Color = P.BrightGold,
	}).ZIndex = 5

	local title = UIFactory.label(b, {
		Name = "SlotTitle",
		Position = UDim2.new(0, 3, 0, 18),
		Size = UDim2.new(1, -6, 0, 28),
		XAlign = Enum.TextXAlignment.Center,
		Text = defaultTitle,
		Color = P.Cream,
		Wrapped = true,
	})
	title.ZIndex = 3

	local mp = UIFactory.label(b, {
		Name = "MpTag",
		Position = UDim2.new(0, 2, 1, -14),
		Size = UDim2.new(1, -4, 0, 12),
		XAlign = Enum.TextXAlignment.Center,
		Text = "",
		Color = Color3.fromRGB(120, 192, 255),
		Font = Enum.Font.Gotham,
	})
	mp.ZIndex = 3

	local ov = Instance.new("Frame")
	ov.Name = "CooldownOverlay"
	ov.AnchorPoint = Vector2.new(0, 1)
	ov.Position = UDim2.fromScale(0, 1)
	ov.Size = UDim2.fromScale(1, 0)
	ov.BackgroundColor3 = Color3.new(0, 0, 0)
	ov.BackgroundTransparency = 0.45
	ov.BorderSizePixel = 0
	ov.Visible = false
	ov.ZIndex = 6
	ov.Parent = b
	UIFactory.addCorner(ov, 8)
	return b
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

	local uiScale = Instance.new("UIScale")
	uiScale.Scale = if UserInputService.TouchEnabled then 0.88 else 1.0
	uiScale.Parent = screenGui

	-- 1. Top-Center Tapered Zone Banner & Wide Boss Health Bar (480x68px)
	local zonePanel = UIFactory.panel(screenGui, {
		Name = "ZonePanel",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 12),
		Size = UDim2.fromOffset(290, 34),
		Radius = 16,
	})
	zoneLbl = UIFactory.label(zonePanel, {
		Size = UDim2.fromScale(1, 1),
		XAlign = Enum.TextXAlignment.Center,
		Text = "SUNHAVEN PLAZA",
		Color = P.BrightGold,
		Stroke = true,
	})

	bossFrame = UIFactory.panel(screenGui, {
		Name = "BossHUD",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 52),
		Size = UDim2.fromOffset(480, 68),
		Visible = false,
		BorderThickness = 2,
	})
	bossNameLbl = UIFactory.label(bossFrame, {
		Position = UDim2.new(0, 14, 0, 5),
		Size = UDim2.new(1, -28, 0, 22),
		XAlign = Enum.TextXAlignment.Center,
		Text = "Boss",
		Color = P.BrightGold,
		Stroke = true,
	})
	local _, bhf = UIFactory.bar(bossFrame, "BossHp", UDim2.new(0, 14, 0, 29), UDim2.new(1, -28, 0, 18), Color3.fromRGB(225, 42, 56), Color3.fromRGB(108, 14, 24))
	bossHpFill = bhf
	local _, bsf = UIFactory.bar(bossFrame, "BossStagger", UDim2.new(0, 14, 0, 51), UDim2.new(1, -28, 0, 10), Color3.fromRGB(255, 220, 72), Color3.fromRGB(196, 134, 18))
	bossStaggerFill = bsf

	-- 2. Top-Right Menu Pills & Quest Tracker Card
	local nav = Instance.new("Frame")
	nav.Name = "NavBar"
	nav.AnchorPoint = Vector2.new(1, 0)
	nav.Position = UDim2.new(1, -14, 0, 12)
	nav.Size = UDim2.fromOffset(468, 34)
	nav.BackgroundTransparency = 1
	nav.Parent = screenGui

	local navLayout = Instance.new("UIListLayout", nav)
	navLayout.FillDirection = Enum.FillDirection.Horizontal
	navLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	navLayout.Padding = UDim.new(0, 5)

	local navDefs = {
		{ id = "class", lbl = "Class", w = 62 },
		{ id = "stats", lbl = "Stats [C]", w = 70 },
		{ id = "bag", lbl = "Bag [I]", w = 58 },
		{ id = "forge", lbl = "Forge [K]", w = 68 },
		{ id = "quest", lbl = "Quest [J]", w = 68 },
		{ id = "pets", lbl = "Pets [P]", w = 60 },
		{ id = "warp", lbl = "Warp [M]", w = 66 },
	}
	for _, nd in ipairs(navDefs) do
		local b = UIFactory.button(nav, {
			Size = UDim2.fromOffset(nd.w, 32),
			Text = nd.lbl,
			Radius = 6,
		})
		b.Activated:Connect(function()
			UIController.toggleModal(nd.id)
		end)
	end

	local questCard = UIFactory.panel(screenGui, {
		Name = "QuestTracker",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 54),
		Size = UDim2.fromOffset(270, 74),
	})
	questTitleLbl = UIFactory.label(questCard, {
		Position = UDim2.new(0, 12, 0, 6),
		Size = UDim2.new(1, -24, 0, 22),
		Text = "Slime Invasion",
		Color = P.BrightGold,
	})
	questGoalLbl = UIFactory.label(questCard, {
		Position = UDim2.new(0, 12, 0, 29),
		Size = UDim2.new(1, -24, 0, 22),
		Text = "slime: 0/8",
		Color = P.Cream,
		Font = Enum.Font.Gotham,
	})
	local _, qpf = UIFactory.bar(questCard, "QuestProgress", UDim2.new(0, 12, 0, 54), UDim2.new(1, -24, 0, 10), Color3.fromRGB(242, 207, 116), Color3.fromRGB(168, 118, 32))
	questProgFill = qpf
	questProgFill.Size = UDim2.fromScale(0, 1)

	local questClick = Instance.new("TextButton")
	questClick.Size = UDim2.fromScale(1, 1)
	questClick.BackgroundTransparency = 1
	questClick.Text = ""
	questClick.ZIndex = 4
	questClick.Parent = questCard
	questClick.Activated:Connect(function()
		UIController.toggleModal("quest")
	end)

	-- 3. Bottom Action Dock (PoE Dual-Globe Layout for PC, Radial Touch Cluster for Mobile)
	if UserInputService.TouchEnabled then
		local cluster = Instance.new("Frame")
		cluster.Name = "TouchCluster"
		cluster.AnchorPoint = Vector2.new(1, 1)
		cluster.Position = UDim2.new(1, -18, 1, -18)
		cluster.Size = UDim2.fromOffset(210, 210)
		cluster.BackgroundTransparency = 1
		cluster.Parent = screenGui

		local atkBtn = UIFactory.button(cluster, {
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.fromScale(1, 1),
			Size = UDim2.fromOffset(88, 88),
			Radius = 44,
			Text = "ATK",
			Color = Color3.fromRGB(168, 112, 30),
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
			Color = Color3.fromRGB(128, 36, 44),
		})
		potBtn.Activated:Connect(function()
			combatRef.usePotion()
		end)
		potionBtnRef = potBtn

		-- Compact top-left HP/MP fallback on mobile
		local mHud = UIFactory.panel(screenGui, { Name = "MobileHUD", Position = UDim2.new(0, 12, 0, 56), Size = UDim2.fromOffset(220, 96) })
		classBadgeLbl = UIFactory.label(mHud, { Position = UDim2.new(0, 8, 0, 4), Size = UDim2.new(1, -16, 0, 18), Text = "Lv.1 Hero", Color = P.BrightGold })
		local _, hf, ht = UIFactory.bar(mHud, "Hp", UDim2.new(0, 8, 0, 26), UDim2.new(1, -16, 0, 18), Color3.fromRGB(225, 42, 56))
		hpFill, hpTxt = hf, ht
		local _, mf, mt = UIFactory.bar(mHud, "Mp", UDim2.new(0, 8, 0, 48), UDim2.new(1, -16, 0, 16), Color3.fromRGB(68, 168, 255))
		mpFill, mpTxt = mf, mt
		local _, ef, et = UIFactory.bar(mHud, "Exp", UDim2.new(0, 8, 0, 68), UDim2.new(1, -16, 0, 14), P.ExpGold)
		expFill, expTxt = ef, et
	else
		local dock = Instance.new("Frame")
		dock.Name = "ActionDock"
		dock.AnchorPoint = Vector2.new(0.5, 1)
		dock.Position = UDim2.new(0.5, 0, 1, -12)
		dock.Size = UDim2.fromOffset(660, 108)
		dock.BackgroundTransparency = 1
		dock.Parent = screenGui

		-- Left Crimson Health Globe (102x102px)
		local _, hf, ht = UIFactory.globe(
			dock,
			"HealthGlobe",
			UDim2.new(0, 0, 0.5, 0),
			Vector2.new(0, 0.5),
			Color3.fromRGB(225, 42, 56),
			Color3.fromRGB(108, 12, 24),
			Color3.fromRGB(212, 166, 74)
		)
		hpFill, hpTxt = hf, ht

		-- Right Sapphire Mana Globe (102x102px)
		local _, mf, mt = UIFactory.globe(
			dock,
			"ManaGlobe",
			UDim2.new(1, 0, 0.5, 0),
			Vector2.new(1, 0.5),
			Color3.fromRGB(68, 168, 255),
			Color3.fromRGB(20, 52, 138),
			Color3.fromRGB(212, 166, 74)
		)
		mpFill, mpTxt = mf, mt

		-- Center Skill & Flask Tray
		local tray = UIFactory.panel(dock, {
			Name = "CenterTray",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(442, 106),
			Radius = 10,
		})

		-- Top info ribbon (Class left, Gold/Shards/CP pills right)
		classBadgeLbl = UIFactory.label(tray, {
			Position = UDim2.new(0, 10, 0, 4),
			Size = UDim2.new(0.46, 0, 0, 18),
			Text = "Lv.1 Aegis Knight",
			Color = P.BrightGold,
		})
		goldPillLbl = UIFactory.label(tray, {
			Position = UDim2.new(0.48, 0, 0, 4),
			Size = UDim2.new(0.18, 0, 0, 18),
			XAlign = Enum.TextXAlignment.Right,
			Text = "● 0 G",
			Color = Color3.fromRGB(255, 212, 86),
		})
		shardPillLbl = UIFactory.label(tray, {
			Position = UDim2.new(0.67, 0, 0, 4),
			Size = UDim2.new(0.13, 0, 0, 18),
			XAlign = Enum.TextXAlignment.Right,
			Text = "◆ 0",
			Color = Color3.fromRGB(127, 227, 240),
		})
		cpPillLbl = UIFactory.label(tray, {
			Position = UDim2.new(0.81, 0, 0, 4),
			Size = UDim2.new(0.17, 0, 0, 18),
			XAlign = Enum.TextXAlignment.Right,
			Text = "⚡ CP 0",
			Color = Color3.fromRGB(255, 168, 72),
		})

		-- 6 Square Beveled Action Slots
		local slotRow = Instance.new("Frame")
		slotRow.Name = "SlotsRow"
		slotRow.Position = UDim2.new(0, 10, 0, 26)
		slotRow.Size = UDim2.new(1, -20, 0, 62)
		slotRow.BackgroundTransparency = 1
		slotRow.Parent = tray

		local sLayout = Instance.new("UIListLayout", slotRow)
		sLayout.FillDirection = Enum.FillDirection.Horizontal
		sLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		sLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		sLayout.Padding = UDim.new(0, 8)

		for i = 1, 4 do
			local sb = makeActionSlot(slotRow, tostring(i), "Skill " .. i, false)
			sb.Activated:Connect(function()
				combatRef.castSkillSlot(i)
			end)
			skillButtons[i] = sb
		end

		local dashBtn = makeActionSlot(slotRow, "Q", "Dash", false)
		dashBtn.Activated:Connect(function()
			combatRef.dash()
		end)

		local potBtn = makeActionSlot(slotRow, "R", "Ruby\nFlask\n(x3)", true)
		potBtn.Activated:Connect(function()
			combatRef.usePotion()
		end)
		potionBtnRef = potBtn

		-- Full-width 8px Golden EXP Bar along bottom edge of tray
		local _, ef, et = UIFactory.bar(tray, "ExpBar", UDim2.new(0, 10, 1, -12), UDim2.new(1, -20, 0, 8), Color3.fromRGB(255, 224, 96), Color3.fromRGB(184, 126, 26))
		expFill, expTxt = ef, et
	end

	-- Live Humanoid HP & replicated MP attribute globe updater
	task.spawn(function()
		while screenGui.Parent do
			local char = localPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then
				local r = math.clamp(hum.Health / math.max(1, hum.MaxHealth), 0, 1)
				if UserInputService.TouchEnabled then
					hpFill.Size = UDim2.fromScale(r, 1)
				else
					hpFill.Size = UDim2.fromScale(1, r)
				end
				hpTxt.Text = string.format("%d / %d", math.round(hum.Health), math.round(hum.MaxHealth))
			end
			local curMp = localPlayer:GetAttribute("MP")
			local maxMp = localPlayer:GetAttribute("MaxMP")
			if type(curMp) == "number" and type(maxMp) == "number" and maxMp > 0 then
				local mr = math.clamp(curMp / maxMp, 0, 1)
				if UserInputService.TouchEnabled then
					mpFill.Size = UDim2.fromScale(mr, 1)
				else
					mpFill.Size = UDim2.fromScale(1, mr)
				end
				mpTxt.Text = string.format("%d / %d", math.round(curMp), math.round(maxMp))
			end
			task.wait(0.1)
		end
	end)

	-- 4. Server Announcement & Toast Notify
	announceFrame = UIFactory.panel(screenGui, {
		Name = "Announcement",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 126),
		Size = UDim2.fromOffset(540, 42),
		Visible = false,
		BorderThickness = 2,
	})
	announceLbl = UIFactory.label(announceFrame, {
		Size = UDim2.fromScale(0.96, 1),
		Position = UDim2.fromScale(0.02, 0),
		XAlign = Enum.TextXAlignment.Center,
		Color = P.BrightGold,
		Stroke = true,
	})

	notifyFrame = UIFactory.panel(screenGui, {
		Name = "NotifyToast",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -130),
		Size = UDim2.fromOffset(340, 52),
		Visible = false,
	})
	notifyLbl = UIFactory.label(notifyFrame, {
		Size = UDim2.fromScale(0.94, 0.9),
		Position = UDim2.fromScale(0.03, 0.05),
		XAlign = Enum.TextXAlignment.Center,
		Wrapped = true,
	})

	-- 5. Upgraded 620x470 Modal Window with Dark Backdrop & 1-Click Category Tab Bar
	modalBackdrop = Instance.new("Frame")
	modalBackdrop.Name = "ModalBackdrop"
	modalBackdrop.Size = UDim2.fromScale(1, 1)
	modalBackdrop.BackgroundColor3 = Color3.new(0, 0, 0)
	modalBackdrop.BackgroundTransparency = 0.45
	modalBackdrop.BorderSizePixel = 0
	modalBackdrop.Visible = false
	modalBackdrop.Active = true
	modalBackdrop.Parent = screenGui

	modalOverlay = UIFactory.panel(screenGui, {
		Name = "ModalWindow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(620, 470),
		Visible = false,
		BorderThickness = 2,
	})
	modalOverlay.Active = true

	modalTitleLbl = UIFactory.label(modalOverlay, {
		Position = UDim2.new(0, 18, 0, 10),
		Size = UDim2.new(1, -80, 0, 30),
		Color = P.BrightGold,
		Stroke = true,
	})
	local closeBtn = UIFactory.button(modalOverlay, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 10),
		Size = UDim2.fromOffset(34, 30),
		Text = "X",
		Color = Color3.fromRGB(112, 36, 36),
	})
	closeBtn.Activated:Connect(UIController.closeModal)

	-- 1-Click Category Tab Bar
	local tabBar = Instance.new("Frame")
	tabBar.Name = "ModalTabBar"
	tabBar.Position = UDim2.new(0, 14, 0, 46)
	tabBar.Size = UDim2.new(1, -28, 0, 32)
	tabBar.BackgroundTransparency = 1
	tabBar.Parent = modalOverlay
	local tLayout = Instance.new("UIListLayout", tabBar)
	tLayout.FillDirection = Enum.FillDirection.Horizontal
	tLayout.Padding = UDim.new(0, 6)

	for _, td in ipairs({
		{ id = "stats", lbl = "Stats" },
		{ id = "bag", lbl = "Bag" },
		{ id = "forge", lbl = "Forge" },
		{ id = "quest", lbl = "Quests" },
		{ id = "pets", lbl = "Pets" },
		{ id = "class", lbl = "Class" },
		{ id = "warp", lbl = "Warp" },
	}) do
		local tb = UIFactory.button(tabBar, {
			Size = UDim2.new(0, 78, 1, 0),
			Text = td.lbl,
			Radius = 6,
		})
		tb.Activated:Connect(function()
			UIController.openModal(td.id)
		end)
		modalTabs[td.id] = tb
	end

	modalScroll = Instance.new("ScrollingFrame")
	modalScroll.Position = UDim2.new(0, 14, 0, 86)
	modalScroll.Size = UDim2.new(1, -28, 1, -98)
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
