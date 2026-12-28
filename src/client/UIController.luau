--!strict
-- UIController.luau
-- Path of Exile / Diablo-Grade Dark Obsidian & Sun-Gold ARPG HUD:
--   - Bottom-Center Action Dock (680x112) with 104x104 Crimson HP & Sapphire MP Globes,
--     444x110 beveled skill/flask tray, 6x 62x62 slots with emblems/keybinds/MP pills/timers,
--     status ribbon (Lv/Class + Gold/Shards/CP pills) & slim 8px Golden EXP bar
--   - Mobile/Tablet radial touch cluster preserved
--   - Top-Center Zone Pill (220x30) + segmented Boss HP & Stagger Bar (480x68)
--   - Top-Right Compact 38x38 RPG Icon Toolbar with corner keybinds & hover tooltips + Quest Tracker (230x68)
--   - Tabbed RPG Modal Window (640x460) with pop-in animation & Rarity-colored gradient item cards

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
local ANTIQUE_GOLD = Color3.fromRGB(214, 168, 76)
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
local modalScale: UIScale
local modalTitleLbl: TextLabel
local modalScroll: ScrollingFrame
local modalTabs: { [string]: TextButton } = {}
local skillCooldownOverlays: { [string]: Frame } = {}
local skillCooldownTimers: { [string]: TextLabel } = {}
local skillCooldownTokens: { [string]: number } = {}
local skillButtons: { [number]: TextButton } = {}
local potionBtnRef: TextButton? = nil
local lastHpRatio = -1
local lastMpRatio = -1

-- Emblem icons for skills, classes, and actions
local SKILL_EMBLEMS: { [string]: string } = {
	-- Knight
	whirlwind = "⚔️",
	aegis = "🛡️",
	sunbreaker = "☀️",
	dawn_bastion = "👑",
	cinder_cleave = "🔥",
	-- Mage
	frostnova = "❄️",
	starfall = "☄️",
	blink = "✨",
	supernova = "🌟",
	chrono_rift = "🌀",
	-- Ranger
	volley = "🏹",
	windtrap = "🌪️",
	barrage = "⚡",
	sky_piercer = "💫",
	phantom_volley = "🗡️",
}

local CLASS_SLOT_TINTS: { [string]: { top: Color3, bot: Color3 } } = {
	knight = { top = Color3.fromRGB(78, 32, 28), bot = Color3.fromRGB(28, 12, 14) },
	mage = { top = Color3.fromRGB(28, 52, 92), bot = Color3.fromRGB(12, 20, 42) },
	ranger = { top = Color3.fromRGB(28, 68, 42), bot = Color3.fromRGB(12, 28, 18) },
}

local RARITY_CARD_GRADIENTS: { [string]: { top: Color3, bot: Color3 } } = {
	common = { top = Color3.fromRGB(44, 50, 64), bot = Color3.fromRGB(20, 24, 34) },
	uncommon = { top = Color3.fromRGB(26, 62, 42), bot = Color3.fromRGB(14, 28, 20) },
	rare = { top = Color3.fromRGB(24, 52, 88), bot = Color3.fromRGB(12, 24, 42) },
	epic = { top = Color3.fromRGB(62, 32, 92), bot = Color3.fromRGB(26, 14, 40) },
	legendary = { top = Color3.fromRGB(92, 66, 22), bot = Color3.fromRGB(36, 24, 10) },
	mythic = { top = Color3.fromRGB(98, 26, 36), bot = Color3.fromRGB(38, 10, 16) },
}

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
		zoneLbl.Text = string.format("❖ %s ❖", zoneName)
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
	local timerLbl = skillCooldownTimers[skillId]
	local token = (skillCooldownTokens[skillId] or 0) + 1
	skillCooldownTokens[skillId] = token

	ov.Size = UDim2.fromScale(1, 1)
	ov.Visible = true
	TweenService:Create(ov, TweenInfo.new(duration, Enum.EasingStyle.Linear), {
		Size = UDim2.fromScale(1, 0),
	}):Play()

	if timerLbl then
		timerLbl.Visible = true
		local endTime = os.clock() + duration
		task.spawn(function()
			while skillCooldownTokens[skillId] == token do
				local rem = endTime - os.clock()
				if rem <= 0 then
					break
				end
				timerLbl.Text = if rem >= 10 then string.format("%ds", math.ceil(rem)) else string.format("%.1fs", rem)
				task.wait(0.1)
			end
			if skillCooldownTokens[skillId] == token then
				timerLbl.Visible = false
				timerLbl.Text = ""
			end
		end)
	end

	task.delay(duration, function()
		if skillCooldownTokens[skillId] == token and ov.Parent then
			ov.Visible = false
		end
	end)
end

local function refreshSkillBarLabels()
	if not profile then
		return
	end
	local cls = ClassData.CLASSES[profile.classId] or ClassData.CLASSES.knight
	local tint = CLASS_SLOT_TINTS[profile.classId] or CLASS_SLOT_TINTS.knight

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
		local iconLbl = btn:FindFirstChild("SlotIcon") :: TextLabel?
		local mpLbl = btn:FindFirstChild("MpTag") :: TextLabel?
		local grad = btn:FindFirstChildOfClass("UIGradient")
		local stroke = btn:FindFirstChildOfClass("UIStroke")

		if i == 4 then
			-- Awakening ultimate slot styling
			local awkColor = if profile.subclassId and ClassData.AWAKENINGS[profile.subclassId]
				then ClassData.AWAKENINGS[profile.subclassId].color
				else Color3.fromRGB(190, 118, 255)
			if stroke then
				stroke.Color = awkColor
				btn:SetAttribute("RestBorderColor", awkColor)
			end
			if grad then
				grad.Color = ColorSequence.new(Color3.fromRGB(68, 36, 98), Color3.fromRGB(22, 12, 36))
			end
		elseif grad then
			grad.Color = ColorSequence.new(tint.top, tint.bot)
		end

		if skillId and ClassData.SKILLS[skillId] then
			local sk = ClassData.SKILLS[skillId]
			if titleLbl then
				titleLbl.Text = sk.name
			else
				btn.Text = sk.name
			end
			if iconLbl then
				iconLbl.Text = SKILL_EMBLEMS[skillId] or "⚔️"
			end
			if mpLbl then
				mpLbl.Text = tostring(sk.mp)
				mpLbl.Visible = true
			end
			local ov = btn:FindFirstChild("CooldownOverlay") :: Frame?
			if ov then
				skillCooldownOverlays[skillId] = ov
			end
			local tl = btn:FindFirstChild("CooldownTimer") :: TextLabel?
			if tl then
				skillCooldownTimers[skillId] = tl
			end
		else
			if titleLbl then
				titleLbl.Text = if i == 4 then "Lv.15" else "—"
			else
				btn.Text = if i == 4 then "Lv.15" else "—"
			end
			if iconLbl then
				iconLbl.Text = if i == 4 then "🔒" else "—"
			end
			if mpLbl then
				mpLbl.Text = ""
				mpLbl.Visible = false
			end
		end
	end
end

local function refreshHUD()
	if not profile or not derived then
		return
	end
	local cls = ClassData.CLASSES[profile.classId] or ClassData.CLASSES.knight
	if classBadgeLbl then
		local subTag = if profile.subclassId and ClassData.AWAKENINGS[profile.subclassId]
			then " • " .. ClassData.AWAKENINGS[profile.subclassId].name
			else ""
		classBadgeLbl.Text = string.format("[Lv.%d] %s%s", profile.level, cls.name, subTag)
	end

	local expNeed = GameConfig.expToNext(profile.level)
	local expRatio = math.clamp((profile.exp or 0) / math.max(1, expNeed), 0, 1)
	if expFill then
		TweenService:Create(expFill, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.fromScale(expRatio, 1),
		}):Play()
	end
	if expTxt then
		expTxt.Text = string.format("EXP %d / %d (%d%%)", profile.exp or 0, expNeed, math.round(expRatio * 100))
	end

	if goldPillLbl then
		goldPillLbl.Text = string.format("🪙 %d", profile.gold or 0)
	end
	if shardPillLbl then
		shardPillLbl.Text = string.format("💎 %d", profile.shards or 0)
	end
	if cpPillLbl then
		cpPillLbl.Text = string.format("⚡ %d", derived.cp or 0)
	end

	-- Quest tracker card
	if profile.activeQuest then
		local qDef = QuestDatabase.getMainQuestById(profile.activeQuest.id)
		if qDef then
			questTitleLbl.Text = "📜 " .. qDef.title
			local lines = {}
			local doneSum, totalSum = 0, 0
			for idx, g in ipairs(qDef.goals) do
				local cur = math.min(g.count, (profile.activeQuest.counts and profile.activeQuest.counts[idx]) or 0)
				doneSum += cur
				totalSum += g.count
				local labelName = g.target:gsub("^%l", string.upper)
				table.insert(lines, string.format("Defeat %s: %d / %d", labelName, cur, g.count))
			end
			questGoalLbl.Text = table.concat(lines, " • ")
			if questProgFill then
				TweenService:Create(questProgFill, TweenInfo.new(0.2), {
					Size = UDim2.fromScale(math.clamp(doneSum / math.max(1, totalSum), 0, 1), 1),
				}):Play()
			end
		end
	else
		questTitleLbl.Text = "📜 Quests Complete"
		questGoalLbl.Text = "Hunt bosses & forge +10!"
		if questProgFill then
			questProgFill.Size = UDim2.fromScale(1, 1)
		end
	end

	if potionBtnRef then
		local cnt = profile.potions or 0
		local stackLbl = potionBtnRef:FindFirstChild("StackBadge") :: TextLabel?
		if stackLbl then
			stackLbl.Text = string.format("x%d", cnt)
		else
			potionBtnRef.Text = string.format("POT\n(x%d)", cnt)
		end
	end

	refreshSkillBarLabels()
end

local function makeRow(height: number, borderColor: Color3?, rarityId: string?): Frame
	local f = Instance.new("Frame")
	f.Size = UDim2.new(1, -12, 0, height)
	local gradSet = if rarityId then RARITY_CARD_GRADIENTS[rarityId] else nil
	f.BackgroundColor3 = if gradSet then gradSet.top else Color3.fromRGB(22, 27, 42)
	f.BorderSizePixel = 0
	f.Parent = modalScroll
	UIFactory.addCorner(f, 8)
	UIFactory.addGradient(
		f,
		if gradSet then gradSet.top else Color3.fromRGB(30, 37, 56),
		if gradSet then gradSet.bot else Color3.fromRGB(14, 18, 28),
		90
	)
	UIFactory.addStroke(f, borderColor or Color3.fromRGB(88, 96, 122), 1.4, 0.08)
	return f
end

local function updateModalTabHighlight()
	for id, btn in pairs(modalTabs) do
		local st = btn:FindFirstChildOfClass("UIStroke")
		if id == activeModal then
			btn.TextColor3 = P.BrightGold
			btn:SetAttribute("RestBorderColor", P.BrightGold)
			if st then
				st.Color = P.BrightGold
				st.Thickness = 2
			end
		else
			btn.TextColor3 = Color3.fromRGB(185, 192, 210)
			btn:SetAttribute("RestBorderColor", Color3.fromRGB(96, 86, 62))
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
			TextSize = 14,
		})
		return
	end

	if activeModal == "class" then
		modalTitleLbl.Text = "⚔️  Class & Awakening"
		for _, cid in ipairs(ClassData.CLASS_ORDER) do
			local cls = ClassData.CLASSES[cid]
			local isActive = profile.classId == cid
			local row = makeRow(66, if isActive then P.BrightGold else cls.color)
			UIFactory.label(row, {
				Position = UDim2.new(0, 14, 0, 8),
				Size = UDim2.new(0.66, 0, 0, 22),
				Text = cls.name .. (if isActive then "  ★ ACTIVE" else ""),
				Color = if isActive then P.BrightGold else P.Cream,
				TextSize = 14,
			})
			UIFactory.label(row, {
				Position = UDim2.new(0, 14, 0, 32),
				Size = UDim2.new(0.68, 0, 0, 22),
				Text = cls.role,
				Color = Color3.fromRGB(185, 192, 208),
				Font = Enum.Font.Gotham,
				TextSize = 12,
			})
			local btn = UIFactory.button(row, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.fromOffset(108, 34),
				Text = if isActive then "Selected" else "Select",
				TextSize = 12,
				Color = if isActive then Color3.fromRGB(48, 86, 52) else Color3.fromRGB(36, 46, 72),
			})
			btn.Activated:Connect(function()
				invokeAction("selectClass", cid)
			end)
		end

		local curCls = ClassData.CLASSES[profile.classId]
		if curCls and curCls.awakenings then
			UIFactory.label(modalScroll, {
				Size = UDim2.new(1, -12, 0, 26),
				Text = string.format("Lv.%d Awakening Subclasses (%s)", GameConfig.AWAKENING_LEVEL, if profile.level >= GameConfig.AWAKENING_LEVEL then "UNLOCKED" else "LOCKED"),
				Color = P.BrightGold,
				TextSize = 13,
			})
			for _, subId in ipairs(curCls.awakenings) do
				local awk = ClassData.AWAKENINGS[subId]
				if awk then
					local row = makeRow(72, awk.color)
					UIFactory.label(row, {
						Position = UDim2.new(0, 14, 0, 8),
						Size = UDim2.new(0.68, 0, 0, 22),
						Text = awk.name .. (if profile.subclassId == subId then "  ★ ACTIVE" else ""),
						Color = awk.color,
						TextSize = 14,
					})
					UIFactory.label(row, {
						Position = UDim2.new(0, 14, 0, 32),
						Size = UDim2.new(0.7, 0, 0, 32),
						Text = awk.passive,
						Color = P.Cream,
						Font = Enum.Font.Gotham,
						TextSize = 12,
						Wrapped = true,
					})
					local btn = UIFactory.button(row, {
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.new(1, -12, 0.5, 0),
						Size = UDim2.fromOffset(108, 34),
						TextSize = 12,
						Text = if profile.level < GameConfig.AWAKENING_LEVEL then "Lv.15" elseif profile.subclassId == subId then "Active" else "Awaken",
					})
					btn.Activated:Connect(function()
						invokeAction("selectAwakening", subId)
					end)
				end
			end
		end

	elseif activeModal == "stats" then
		modalTitleLbl.Text = string.format("📊  Stats & Skills  (SP: %d  |  SKP: %d)", profile.statPoints or 0, profile.skillPoints or 0)
		for _, statKey in ipairs(GameConfig.STAT_ORDER) do
			local info = GameConfig.STAT_INFO[statKey]
			local row = makeRow(52, ANTIQUE_GOLD)
			local totalVal = derived.stats and derived.stats[statKey] or 0
			UIFactory.label(row, {
				Position = UDim2.new(0, 14, 0, 6),
				Size = UDim2.new(0.7, 0, 0, 20),
				Text = string.format("%s: %d", info.label, totalVal),
				Color = P.BrightGold,
				TextSize = 14,
			})
			UIFactory.label(row, {
				Position = UDim2.new(0, 14, 0, 26),
				Size = UDim2.new(0.72, 0, 0, 18),
				Text = info.desc,
				Color = Color3.fromRGB(185, 192, 208),
				Font = Enum.Font.Gotham,
				TextSize = 11,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			local plusBtn = UIFactory.button(row, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.fromOffset(72, 32),
				Text = "+1",
				TextSize = 13,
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
						Size = UDim2.new(0.68, 0, 0, 22),
						Text = string.format("%s %s  (Lv.%d/%d)", SKILL_EMBLEMS[skId] or "⚔️", sk.name, curLv, GameConfig.MAX_SKILL_RANK),
						Color = P.Cream,
						TextSize = 13,
					})
					UIFactory.label(row, {
						Position = UDim2.new(0, 14, 0, 29),
						Size = UDim2.new(0.72, 0, 0, 20),
						Text = string.format("MP %d • CD %.1fs • %s", sk.mp, sk.cd, sk.desc),
						Color = Color3.fromRGB(180, 186, 198),
						Font = Enum.Font.Gotham,
						TextSize = 11,
						TextTruncate = Enum.TextTruncate.AtEnd,
					})
					local upBtn = UIFactory.button(row, {
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.new(1, -12, 0.5, 0),
						Size = UDim2.fromOffset(92, 32),
						TextSize = 12,
						Text = if curLv >= GameConfig.MAX_SKILL_RANK then "MAX" else "Upgrade",
					})
					upBtn.Activated:Connect(function()
						invokeAction("upgradeSkill", skId)
					end)
				end
			end
		end

	elseif activeModal == "bag" then
		modalTitleLbl.Text = string.format("🎒  Inventory & Gear  (%d/%d)", #(profile.inventory or {}), GameConfig.INV_MAX)
		local sellRow = makeRow(46)
		local sellBtn = UIFactory.button(sellRow, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(0.95, 0, 0, 32),
			Text = "Sell All Common Gear",
			TextSize = 12,
			Color = Color3.fromRGB(108, 46, 34),
		})
		sellBtn.Activated:Connect(function()
			invokeAction("sellCommon")
		end)

		for _, slot in ipairs({ "weapon", "armor", "ring" }) do
			local eq = profile.equipment and profile.equipment[slot]
			local rar = if eq then (GameConfig.RARITIES[eq.rarity] or GameConfig.RARITIES.common) else nil
			local row = makeRow(54, if rar then rar.color else nil, if eq then eq.rarity else "common")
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
				TextSize = 13,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
		end

		for _, it in ipairs(profile.inventory or {}) do
			local rar = GameConfig.RARITIES[it.rarity] or GameConfig.RARITIES.common
			local row = makeRow(54, rar.color, it.rarity)
			UIFactory.label(row, {
				Position = UDim2.new(0, 14, 0, 4),
				Size = UDim2.new(0.7, 0, 1, -8),
				Text = string.format("%s [%s] (%s)", it.name, string.upper(it.rarity), string.upper(it.slot)),
				Color = rar.color,
				TextSize = 13,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			local eqBtn = UIFactory.button(row, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.fromOffset(92, 32),
				Text = "Equip",
				TextSize = 12,
			})
			eqBtn.Activated:Connect(function()
				invokeAction("equipItem", it.uid)
			end)
		end

	elseif activeModal == "forge" then
		modalTitleLbl.Text = "🔨  Blacksmith Gorin — Forge & Enchant"
		local wep = profile.equipment and profile.equipment.weapon
		if wep then
			local cur = wep.forge or 0
			local cost = GameConfig.forgeCost(cur)
			local rar = GameConfig.RARITIES[wep.rarity] or GameConfig.RARITIES.common

			local anvilCard = makeRow(120, rar.color, wep.rarity)
			UIFactory.label(anvilCard, {
				Position = UDim2.new(0, 14, 0, 10),
				Size = UDim2.new(1, -28, 0, 22),
				XAlign = Enum.TextXAlignment.Center,
				Text = "⚒ MASTERWORK ANVIL ⚒",
				Color = P.BrightGold,
				TextSize = 14,
			})
			UIFactory.label(anvilCard, {
				Position = UDim2.new(0, 14, 0, 40),
				Size = UDim2.new(1, -28, 0, 28),
				XAlign = Enum.TextXAlignment.Center,
				Text = string.format("%s   +%d  →  +%d", wep.name, cur, math.min(GameConfig.FORGE_MAX, cur + 1)),
				Color = rar.color,
				TextSize = 16,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			UIFactory.label(anvilCard, {
				Position = UDim2.new(0, 14, 0, 76),
				Size = UDim2.new(1, -28, 0, 26),
				XAlign = Enum.TextXAlignment.Center,
				Text = if cur >= GameConfig.FORGE_MAX
					then "MAX FORGE REACHED (+10)!"
					else string.format("Success Rate: %d%%   |   🪙 %d Gold  •  💎 %d Shards", math.round(cost.rate * 100), cost.gold, cost.shards),
				Color = P.Cream,
				Font = Enum.Font.Gotham,
				TextSize = 12,
			})

			local forgeBtn = UIFactory.button(makeRow(56, Color3.fromRGB(255, 174, 72)), {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.new(0.94, 0, 0, 40),
				Text = if cur >= GameConfig.FORGE_MAX then "MAXED" else "FORGE WEAPON (+1)",
				TextSize = 14,
				Color = Color3.fromRGB(168, 92, 26),
			})
			forgeBtn.Activated:Connect(function()
				local res = invokeAction("forge")
				if type(res) == "table" and res.ok then
					VFXController.playSound(if res.success then "forgeOk" else "forgeFail")
				end
			end)

			local tDef = wep.trait and ItemDatabase.ENCHANT_TRAITS[wep.trait]
			local traitRow = makeRow(72, Color3.fromRGB(185, 103, 255), if tDef then tDef.rarity else "epic")
			UIFactory.label(traitRow, {
				Position = UDim2.new(0, 14, 0, 10),
				Size = UDim2.new(0.65, 0, 0, 22),
				Text = "Enchant Trait: " .. (if tDef then tDef.name else "None"),
				Color = Color3.fromRGB(215, 165, 255),
				TextSize = 14,
			})
			UIFactory.label(traitRow, {
				Position = UDim2.new(0, 14, 0, 36),
				Size = UDim2.new(0.65, 0, 0, 24),
				Text = if tDef then tDef.desc else string.format("Cost: %d Gold, %d Shards", GameConfig.TRAIT_REROLL_COST.gold, GameConfig.TRAIT_REROLL_COST.shards),
				Color = P.Cream,
				Font = Enum.Font.Gotham,
				TextSize = 12,
			})
			local rerollBtn = UIFactory.button(traitRow, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.fromOffset(120, 36),
				Text = "Reroll Trait",
				TextSize = 12,
				Color = Color3.fromRGB(88, 48, 138),
			})
			rerollBtn.Activated:Connect(function()
				invokeAction("rerollTrait")
			end)
		end

	elseif activeModal == "pets" then
		modalTitleLbl.Text = "🐾  Aether Spirit Pets"
		for _, petId in ipairs(ItemDatabase.PET_ORDER) do
			local pet = ItemDatabase.PETS[petId]
			local unlocked = table.find(profile.unlockedPets or {}, petId) ~= nil
			local equipped = profile.equippedPet == petId
			local row = makeRow(60, pet.color, pet.rarity)
			UIFactory.label(row, {
				Position = UDim2.new(0, 14, 0, 8),
				Size = UDim2.new(0.68, 0, 0, 22),
				Text = pet.name .. (if equipped then "  ★ EQUIPPED" else ""),
				Color = pet.color,
				TextSize = 14,
			})
			UIFactory.label(row, {
				Position = UDim2.new(0, 14, 0, 32),
				Size = UDim2.new(0.68, 0, 0, 20),
				Text = pet.desc,
				Color = P.Cream,
				Font = Enum.Font.Gotham,
				TextSize = 12,
			})
			local btn = UIFactory.button(row, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.fromOffset(100, 34),
				TextSize = 12,
				Text = if not unlocked then "Locked" elseif equipped then "Unequip" else "Equip",
			})
			btn.Activated:Connect(function()
				if unlocked then
					invokeAction("equipPet", if equipped then nil else petId)
				end
			end)
		end

	elseif activeModal == "warp" then
		modalTitleLbl.Text = "🌀  Zone Warp Portals"
		for _, zid in ipairs({ "town", "meadow", "ruins", "spire" }) do
			local z = GameConfig.ZONES[zid]
			local unlocked = zid == "town" or table.find(profile.unlockedZones or {}, zid) ~= nil
			local row = makeRow(58, if unlocked then ANTIQUE_GOLD else Color3.fromRGB(90, 96, 112))
			UIFactory.label(row, {
				Position = UDim2.new(0, 14, 0, 8),
				Size = UDim2.new(0.65, 0, 0, 22),
				Text = z.name .. (if unlocked then "" else "  [LOCKED]"),
				Color = if unlocked then P.BrightGold else Color3.fromRGB(140, 146, 162),
				TextSize = 14,
			})
			UIFactory.label(row, {
				Position = UDim2.new(0, 14, 0, 31),
				Size = UDim2.new(0.65, 0, 0, 20),
				Text = if z.safe then "Safe Town Hub" else string.format("Recommended Lv.%d", z.rec),
				Color = P.Cream,
				Font = Enum.Font.Gotham,
				TextSize = 12,
			})
			local btn = UIFactory.button(row, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.fromOffset(100, 34),
				TextSize = 12,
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
		modalTitleLbl.Text = "📜  Quests & Zone Bounties"
		if profile.activeQuest then
			local qDef = QuestDatabase.getMainQuestById(profile.activeQuest.id)
			if qDef then
				local row = makeRow(104, ANTIQUE_GOLD)
				UIFactory.label(row, {
					Position = UDim2.new(0, 14, 0, 8),
					Size = UDim2.new(0.68, 0, 0, 22),
					Text = "[MAIN] " .. qDef.title,
					Color = P.BrightGold,
					TextSize = 14,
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
					Position = UDim2.new(0, 14, 0, 32),
					Size = UDim2.new(0.68, 0, 0, 64),
					Text = table.concat(goalLines, "\n"),
					Color = P.Cream,
					Font = Enum.Font.Gotham,
					TextSize = 12,
					Wrapped = true,
				})
				local btn = UIFactory.button(row, {
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -12, 0.5, 0),
					Size = UDim2.fromOffset(108, 36),
					TextSize = 12,
					Text = if allDone then "Turn In!" else "In Progress",
					Color = if allDone then Color3.fromRGB(54, 140, 84) else Color3.fromRGB(36, 42, 62),
				})
				btn.Activated:Connect(function()
					invokeAction("turnInQuest")
				end)
			end
		end

		local bountyDef = QuestDatabase.getZoneBounty(profile.zone or "meadow", profile.level or 1)
		local bRow = makeRow(72, Color3.fromRGB(76, 209, 124), "uncommon")
		UIFactory.label(bRow, {
			Position = UDim2.new(0, 14, 0, 8),
			Size = UDim2.new(1, -28, 0, 22),
			Text = "[BOUNTY] " .. bountyDef.title,
			Color = Color3.fromRGB(76, 209, 124),
			TextSize = 13,
		})
		UIFactory.label(bRow, {
			Position = UDim2.new(0, 14, 0, 32),
			Size = UDim2.new(1, -28, 0, 32),
			Text = string.format("%s  •  Reward: %d EXP, %d Gold, %d Shards", bountyDef.desc, bountyDef.reward.exp, bountyDef.reward.gold, bountyDef.reward.shards),
			Color = P.Cream,
			Font = Enum.Font.Gotham,
			TextSize = 12,
			Wrapped = true,
		})
	end
end

function UIController.openModal(name: string)
	local wasHidden = not modalOverlay.Visible
	activeModal = name
	modalBackdrop.Visible = true
	modalOverlay.Visible = true
	if wasHidden and modalScale then
		modalScale.Scale = 0.92
		TweenService:Create(modalScale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Scale = 1.0,
		}):Play()
	end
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

local function makeActionSlot(
	parent: Instance,
	keyText: string,
	defaultIcon: string,
	defaultTitle: string,
	kind: string
): TextButton
	local isFlask = kind == "flask"
	local isDash = kind == "dash"
	local isUlt = kind == "ult"

	local baseColor = if isFlask
		then Color3.fromRGB(78, 22, 32)
		elseif isUlt then Color3.fromRGB(54, 28, 82)
		elseif isDash then Color3.fromRGB(26, 46, 58)
		else Color3.fromRGB(26, 32, 50)

	local borderCol = if isFlask
		then Color3.fromRGB(224, 86, 92)
		elseif isUlt then Color3.fromRGB(190, 118, 255)
		else ANTIQUE_GOLD

	local b = UIFactory.button(parent, {
		Size = UDim2.fromOffset(62, 62),
		Text = "",
		Color = baseColor,
		BorderColor = borderCol,
		BorderThickness = if isUlt then 2.0 else 1.6,
		Radius = 8,
	})
	b:SetAttribute("RestBorderColor", borderCol)

	-- Top-left sleek keybind badge (20x16px)
	local pill = Instance.new("Frame")
	pill.Name = "KeyBadge"
	pill.Size = UDim2.fromOffset(20, 16)
	pill.Position = UDim2.fromOffset(3, 3)
	pill.BackgroundColor3 = Color3.fromRGB(12, 14, 22)
	pill.BorderSizePixel = 0
	pill.ZIndex = 4
	pill.Parent = b
	UIFactory.addCorner(pill, 4)
	UIFactory.addStroke(pill, ANTIQUE_GOLD, 1, 0.15)
	UIFactory.label(pill, {
		Size = UDim2.fromScale(1, 1),
		XAlign = Enum.TextXAlignment.Center,
		Text = keyText,
		Color = P.BrightGold,
		TextSize = 10,
		TextScaled = false,
		ZIndex = 5,
	})

	-- Top-right MP cost pill (hidden unless skill has MP cost)
	local mp = UIFactory.label(b, {
		Name = "MpTag",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -3, 0, 3),
		Size = UDim2.fromOffset(24, 14),
		XAlign = Enum.TextXAlignment.Right,
		Text = "",
		Color = Color3.fromRGB(115, 198, 255),
		TextSize = 9,
		TextScaled = false,
		Stroke = true,
		ZIndex = 4,
	})
	mp.Visible = false

	-- Center stylized emblem icon
	UIFactory.label(b, {
		Name = "SlotIcon",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.44, 0),
		Size = UDim2.fromOffset(36, 26),
		XAlign = Enum.TextXAlignment.Center,
		Text = defaultIcon,
		TextSize = 20,
		TextScaled = false,
		ZIndex = 3,
	})

	-- Compact non-stretched skill name at bottom
	UIFactory.label(b, {
		Name = "SlotTitle",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -3),
		Size = UDim2.new(1, -4, 0, 14),
		XAlign = Enum.TextXAlignment.Center,
		Text = defaultTitle,
		Color = P.Cream,
		TextSize = 10,
		TextScaled = false,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Stroke = true,
		ZIndex = 3,
	})

	-- Flask stack badge at bottom-right
	if isFlask then
		local stack = UIFactory.label(b, {
			Name = "StackBadge",
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -3, 1, -15),
			Size = UDim2.fromOffset(26, 14),
			XAlign = Enum.TextXAlignment.Right,
			Text = "x3",
			Color = Color3.fromRGB(255, 224, 138),
			TextSize = 10,
			TextScaled = false,
			Stroke = true,
			ZIndex = 5,
		})
		stack.Font = Enum.Font.GothamBold
	end

	-- Dark vertical CooldownOverlay + live countdown timer
	local ov = Instance.new("Frame")
	ov.Name = "CooldownOverlay"
	ov.AnchorPoint = Vector2.new(0, 1)
	ov.Position = UDim2.fromScale(0, 1)
	ov.Size = UDim2.fromScale(1, 0)
	ov.BackgroundColor3 = Color3.new(0, 0, 0)
	ov.BackgroundTransparency = 0.42
	ov.BorderSizePixel = 0
	ov.Visible = false
	ov.ZIndex = 6
	ov.Parent = b
	UIFactory.addCorner(ov, 8)

	local cdTimer = UIFactory.label(b, {
		Name = "CooldownTimer",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -4, 0, 22),
		XAlign = Enum.TextXAlignment.Center,
		Text = "",
		Color = Color3.fromRGB(255, 238, 190),
		TextSize = 13,
		TextScaled = false,
		Stroke = true,
		ZIndex = 7,
	})
	cdTimer.Visible = false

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

	-- 1. Top-Center Zone Pill (220x30px at Y = 10) & Boss Health/Stagger Bar (480x68px)
	local zonePanel = UIFactory.panel(screenGui, {
		Name = "ZonePanel",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 10),
		Size = UDim2.fromOffset(220, 30),
		Transparency = 0.2,
		Radius = 15,
	})
	zoneLbl = UIFactory.label(zonePanel, {
		Size = UDim2.fromScale(1, 1),
		XAlign = Enum.TextXAlignment.Center,
		Text = "❖ Sunhaven Plaza ❖",
		Color = P.BrightGold,
		Font = Enum.Font.Fantasy,
		TextSize = 14,
		TextScaled = false,
		Stroke = true,
	})

	bossFrame = UIFactory.panel(screenGui, {
		Name = "BossHUD",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 48),
		Size = UDim2.fromOffset(480, 68),
		Visible = false,
		BorderThickness = 2,
	})
	bossNameLbl = UIFactory.label(bossFrame, {
		Position = UDim2.new(0, 14, 0, 5),
		Size = UDim2.new(1, -28, 0, 20),
		XAlign = Enum.TextXAlignment.Center,
		Text = "Boss",
		Color = P.BrightGold,
		TextSize = 14,
		TextScaled = false,
		Stroke = true,
	})
	local _, bhf = UIFactory.bar(bossFrame, "BossHp", UDim2.new(0, 14, 0, 28), UDim2.new(1, -28, 0, 18), Color3.fromRGB(225, 42, 56), Color3.fromRGB(108, 14, 24), 11)
	bossHpFill = bhf
	local _, bsf = UIFactory.bar(bossFrame, "BossStagger", UDim2.new(0, 14, 0, 50), UDim2.new(1, -28, 0, 10), Color3.fromRGB(255, 220, 72), Color3.fromRGB(196, 134, 18), 9)
	bossStaggerFill = bsf

	-- 2. Top-Right Compact 38x38 RPG Icon Toolbar with Corner Keybinds & Hover Tooltips
	local nav = Instance.new("Frame")
	nav.Name = "NavBar"
	nav.AnchorPoint = Vector2.new(1, 0)
	nav.Position = UDim2.new(1, -14, 0, 12)
	nav.Size = UDim2.fromOffset(308, 40)
	nav.BackgroundTransparency = 1
	nav.Parent = screenGui

	local navLayout = Instance.new("UIListLayout", nav)
	navLayout.FillDirection = Enum.FillDirection.Horizontal
	navLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	navLayout.Padding = UDim.new(0, 6)

	local tooltipFrame = UIFactory.panel(screenGui, {
		Name = "ToolbarTooltip",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 56),
		Size = UDim2.fromOffset(118, 24),
		Visible = false,
		Radius = 6,
		BorderThickness = 1.2,
		ZIndex = 20,
	})
	local tooltipLbl = UIFactory.label(tooltipFrame, {
		Size = UDim2.fromScale(1, 1),
		XAlign = Enum.TextXAlignment.Center,
		Text = "",
		Color = P.BrightGold,
		TextSize = 11,
		TextScaled = false,
		ZIndex = 21,
	})

	local navDefs = {
		{ id = "class", icon = "⚔️", key = "", tip = "Class" },
		{ id = "stats", icon = "📊", key = "C", tip = "Stats [C]" },
		{ id = "bag", icon = "🎒", key = "I", tip = "Bag [I]" },
		{ id = "forge", icon = "🔨", key = "K", tip = "Forge [K]" },
		{ id = "quest", icon = "📜", key = "J", tip = "Quests [J]" },
		{ id = "pets", icon = "🐾", key = "P", tip = "Pets [P]" },
		{ id = "warp", icon = "🌀", key = "M", tip = "Warp [M]" },
	}
	for _, nd in ipairs(navDefs) do
		local b = UIFactory.button(nav, {
			Size = UDim2.fromOffset(38, 38),
			Text = nd.icon,
			TextSize = 18,
			TextScaled = false,
			Radius = 8,
		})
		if nd.key ~= "" then
			local keyTag = Instance.new("Frame")
			keyTag.AnchorPoint = Vector2.new(1, 1)
			keyTag.Position = UDim2.new(1, 2, 1, 2)
			keyTag.Size = UDim2.fromOffset(14, 14)
			keyTag.BackgroundColor3 = Color3.fromRGB(12, 14, 22)
			keyTag.BorderSizePixel = 0
			keyTag.ZIndex = 4
			keyTag.Parent = b
			UIFactory.addCorner(keyTag, 4)
			UIFactory.addStroke(keyTag, ANTIQUE_GOLD, 1, 0.2)
			UIFactory.label(keyTag, {
				Size = UDim2.fromScale(1, 1),
				XAlign = Enum.TextXAlignment.Center,
				Text = nd.key,
				Color = P.BrightGold,
				TextSize = 9,
				TextScaled = false,
				ZIndex = 5,
			})
		end
		b.MouseEnter:Connect(function()
			tooltipLbl.Text = nd.tip
			tooltipFrame.Visible = true
		end)
		b.MouseLeave:Connect(function()
			tooltipFrame.Visible = false
		end)
		b.Activated:Connect(function()
			UIController.toggleModal(nd.id)
		end)
	end

	-- Compact Quest Tracker (230x68px below toolbar)
	local questCard = UIFactory.panel(screenGui, {
		Name = "QuestTracker",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 60),
		Size = UDim2.fromOffset(230, 68),
		Transparency = 0.22,
		Radius = 8,
	})
	questTitleLbl = UIFactory.label(questCard, {
		Position = UDim2.new(0, 10, 0, 7),
		Size = UDim2.new(1, -20, 0, 18),
		Text = "📜 Slime Invasion",
		Color = P.BrightGold,
		TextSize = 13,
		TextScaled = false,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	questGoalLbl = UIFactory.label(questCard, {
		Position = UDim2.new(0, 10, 0, 28),
		Size = UDim2.new(1, -20, 0, 18),
		Text = "Defeat Slimes: 0 / 8",
		Color = P.Cream,
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextScaled = false,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local _, qpf = UIFactory.bar(questCard, "QuestProgress", UDim2.new(0, 10, 1, -14), UDim2.new(1, -20, 0, 6), Color3.fromRGB(76, 209, 124), Color3.fromRGB(214, 168, 76), 8)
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
			TextSize = 18,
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
				TextSize = 14,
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
			TextSize = 12,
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
			TextSize = 11,
			Color = Color3.fromRGB(128, 36, 44),
		})
		potBtn.Activated:Connect(function()
			combatRef.usePotion()
		end)
		potionBtnRef = potBtn

		-- Compact top-left HP/MP fallback on mobile
		local mHud = UIFactory.panel(screenGui, { Name = "MobileHUD", Position = UDim2.new(0, 12, 0, 52), Size = UDim2.fromOffset(224, 98) })
		classBadgeLbl = UIFactory.label(mHud, {
			Position = UDim2.new(0, 8, 0, 5),
			Size = UDim2.new(1, -16, 0, 18),
			Text = "[Lv.1] Hero",
			Color = P.BrightGold,
			TextSize = 12,
		})
		local _, hf, ht = UIFactory.bar(mHud, "Hp", UDim2.new(0, 8, 0, 27), UDim2.new(1, -16, 0, 18), Color3.fromRGB(235, 48, 62), Color3.fromRGB(105, 12, 22), 11)
		hpFill, hpTxt = hf, ht
		local _, mf, mt = UIFactory.bar(mHud, "Mp", UDim2.new(0, 8, 0, 49), UDim2.new(1, -16, 0, 16), Color3.fromRGB(70, 175, 255), Color3.fromRGB(20, 52, 140), 10)
		mpFill, mpTxt = mf, mt
		local _, ef, et = UIFactory.bar(mHud, "Exp", UDim2.new(0, 8, 0, 70), UDim2.new(1, -16, 0, 14), Color3.fromRGB(255, 224, 96), Color3.fromRGB(184, 126, 26), 9)
		expFill, expTxt = ef, et
	else
		local dock = Instance.new("Frame")
		dock.Name = "ActionDock"
		dock.AnchorPoint = Vector2.new(0.5, 1)
		dock.Position = UDim2.new(0.5, 0, 1, -10)
		dock.Size = UDim2.fromOffset(680, 112)
		dock.BackgroundTransparency = 1
		dock.Parent = screenGui

		-- Left Crimson Health Globe (104x104px)
		local _, hf, ht = UIFactory.globe(
			dock,
			"HealthGlobe",
			UDim2.new(0, 0, 0.5, 0),
			Vector2.new(0, 0.5),
			Color3.fromRGB(235, 48, 62),
			Color3.fromRGB(105, 12, 22),
			ANTIQUE_GOLD,
			"HP"
		)
		hpFill, hpTxt = hf, ht

		-- Right Sapphire Mana Globe (104x104px)
		local _, mf, mt = UIFactory.globe(
			dock,
			"ManaGlobe",
			UDim2.new(1, 0, 0.5, 0),
			Vector2.new(1, 0.5),
			Color3.fromRGB(70, 175, 255),
			Color3.fromRGB(20, 52, 140),
			ANTIQUE_GOLD,
			"MP"
		)
		mpFill, mpTxt = mf, mt

		-- Center Beveled Skill & Flask Tray (444x110px)
		local tray = UIFactory.panel(dock, {
			Name = "CenterTray",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(444, 110),
			Radius = 10,
		})

		-- Top Status Ribbon (24px tall)
		classBadgeLbl = UIFactory.label(tray, {
			Position = UDim2.new(0, 10, 0, 2),
			Size = UDim2.new(0.46, 0, 0, 22),
			Text = "[Lv.1] Aegis Knight",
			Color = P.BrightGold,
			TextSize = 13,
			TextScaled = false,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})

		local pills = Instance.new("Frame")
		pills.Name = "CurrencyPills"
		pills.AnchorPoint = Vector2.new(1, 0)
		pills.Position = UDim2.new(1, -10, 0, 2)
		pills.Size = UDim2.new(0.52, 0, 0, 22)
		pills.BackgroundTransparency = 1
		pills.Parent = tray

		local pLayout = Instance.new("UIListLayout", pills)
		pLayout.FillDirection = Enum.FillDirection.Horizontal
		pLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
		pLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		pLayout.Padding = UDim.new(0, 10)

		goldPillLbl = UIFactory.label(pills, {
			Size = UDim2.fromOffset(74, 20),
			XAlign = Enum.TextXAlignment.Right,
			Text = "🪙 0",
			Color = Color3.fromRGB(255, 212, 84),
			TextSize = 11,
			TextScaled = false,
		})
		shardPillLbl = UIFactory.label(pills, {
			Size = UDim2.fromOffset(58, 20),
			XAlign = Enum.TextXAlignment.Right,
			Text = "💎 0",
			Color = Color3.fromRGB(130, 215, 255),
			TextSize = 11,
			TextScaled = false,
		})
		cpPillLbl = UIFactory.label(pills, {
			Size = UDim2.fromOffset(72, 20),
			XAlign = Enum.TextXAlignment.Right,
			Text = "⚡ 0",
			Color = Color3.fromRGB(255, 164, 72),
			TextSize = 12,
			TextScaled = false,
		})

		-- 6 Square Beveled Action Slots (62x62px each)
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
			local sb = makeActionSlot(
				slotRow,
				tostring(i),
				if i == 4 then "🔒" else "⚔️",
				if i == 4 then "Lv.15" else "Skill " .. i,
				if i == 4 then "ult" else "skill"
			)
			sb.Activated:Connect(function()
				combatRef.castSkillSlot(i)
			end)
			skillButtons[i] = sb
		end

		local dashBtn = makeActionSlot(slotRow, "Q", "💨", "Dash", "dash")
		dashBtn.Activated:Connect(function()
			combatRef.dash()
		end)

		local potBtn = makeActionSlot(slotRow, "R", "🧪", "Ruby Flask", "flask")
		potBtn.Activated:Connect(function()
			combatRef.usePotion()
		end)
		potionBtnRef = potBtn

		-- Bottom Slim Golden EXP Bar (8px tall across full tray width)
		local _, ef, et = UIFactory.bar(
			tray,
			"ExpBar",
			UDim2.new(0, 10, 1, -13),
			UDim2.new(1, -20, 0, 8),
			Color3.fromRGB(255, 224, 96),
			Color3.fromRGB(184, 126, 26),
			9
		)
		expFill, expTxt = ef, et
	end

	-- Live Humanoid HP & replicated MP attribute globe updater with smooth tweening
	task.spawn(function()
		while screenGui.Parent do
			local char = localPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then
				local r = math.clamp(hum.Health / math.max(1, hum.MaxHealth), 0, 1)
				if math.abs(r - lastHpRatio) > 0.002 then
					lastHpRatio = r
					local target = if UserInputService.TouchEnabled then UDim2.fromScale(r, 1) else UDim2.fromScale(1, r)
					TweenService:Create(hpFill, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = target }):Play()
				end
				hpTxt.Text = string.format("%d / %d", math.round(hum.Health), math.round(hum.MaxHealth))
			end
			local curMp = localPlayer:GetAttribute("MP")
			local maxMp = localPlayer:GetAttribute("MaxMP")
			if type(curMp) == "number" and type(maxMp) == "number" and maxMp > 0 then
				local mr = math.clamp(curMp / maxMp, 0, 1)
				if math.abs(mr - lastMpRatio) > 0.002 then
					lastMpRatio = mr
					local target = if UserInputService.TouchEnabled then UDim2.fromScale(mr, 1) else UDim2.fromScale(1, mr)
					TweenService:Create(mpFill, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = target }):Play()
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
		Position = UDim2.new(0.5, 0, 0, 122),
		Size = UDim2.fromOffset(520, 40),
		Visible = false,
		BorderThickness = 2,
	})
	announceLbl = UIFactory.label(announceFrame, {
		Size = UDim2.fromScale(0.96, 1),
		Position = UDim2.fromScale(0.02, 0),
		XAlign = Enum.TextXAlignment.Center,
		Color = P.BrightGold,
		TextSize = 15,
		TextScaled = false,
		Stroke = true,
	})

	notifyFrame = UIFactory.panel(screenGui, {
		Name = "NotifyToast",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -132),
		Size = UDim2.fromOffset(340, 50),
		Visible = false,
	})
	notifyLbl = UIFactory.label(notifyFrame, {
		Size = UDim2.fromScale(0.94, 0.9),
		Position = UDim2.fromScale(0.03, 0.05),
		XAlign = Enum.TextXAlignment.Center,
		TextSize = 13,
		TextScaled = false,
		Wrapped = true,
	})

	-- 5. Tabbed RPG Modal Window (640x460px) with smooth pop-in animation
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
		Size = UDim2.fromOffset(640, 460),
		Visible = false,
		BorderThickness = 2,
	})
	modalOverlay.Active = true

	modalScale = Instance.new("UIScale")
	modalScale.Scale = 1
	modalScale.Parent = modalOverlay

	modalTitleLbl = UIFactory.label(modalOverlay, {
		Position = UDim2.new(0, 18, 0, 10),
		Size = UDim2.new(1, -80, 0, 28),
		Color = P.BrightGold,
		TextSize = 16,
		TextScaled = false,
		Stroke = true,
	})
	local closeBtn = UIFactory.button(modalOverlay, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 10),
		Size = UDim2.fromOffset(32, 28),
		Text = "✕",
		TextSize = 14,
		Color = Color3.fromRGB(112, 36, 36),
	})
	closeBtn.Activated:Connect(UIController.closeModal)

	-- 1-Click Category Tab Bar
	local tabBar = Instance.new("Frame")
	tabBar.Name = "ModalTabBar"
	tabBar.Position = UDim2.new(0, 14, 0, 44)
	tabBar.Size = UDim2.new(1, -28, 0, 32)
	tabBar.BackgroundTransparency = 1
	tabBar.Parent = modalOverlay
	local tLayout = Instance.new("UIListLayout", tabBar)
	tLayout.FillDirection = Enum.FillDirection.Horizontal
	tLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	tLayout.Padding = UDim.new(0, 6)

	for _, td in ipairs({
		{ id = "class", lbl = "Class" },
		{ id = "stats", lbl = "Stats" },
		{ id = "bag", lbl = "Bag" },
		{ id = "forge", lbl = "Forge" },
		{ id = "quest", lbl = "Quests" },
		{ id = "pets", lbl = "Pets" },
		{ id = "warp", lbl = "Warp" },
	}) do
		local tb = UIFactory.button(tabBar, {
			Size = UDim2.new(0, 82, 1, 0),
			Text = td.lbl,
			TextSize = 12,
			Radius = 6,
		})
		tb.Activated:Connect(function()
			UIController.openModal(td.id)
		end)
		modalTabs[td.id] = tb
	end

	modalScroll = Instance.new("ScrollingFrame")
	modalScroll.Position = UDim2.new(0, 14, 0, 84)
	modalScroll.Size = UDim2.new(1, -28, 1, -96)
	modalScroll.BackgroundTransparency = 1
	modalScroll.BorderSizePixel = 0
	modalScroll.ScrollBarThickness = 6
	modalScroll.ScrollBarImageColor3 = ANTIQUE_GOLD
	modalScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	modalScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	modalScroll.Parent = modalOverlay

	local list = Instance.new("UIListLayout", modalScroll)
	list.Padding = UDim.new(0, 8)
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
end

return UIController
