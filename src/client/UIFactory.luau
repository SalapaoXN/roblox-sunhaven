--!strict
-- UIFactory.luau
-- Multi-layered, beveled Dark Obsidian & Sun-Gold ARPG UI builders (Path of Exile / Diablo inspired).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))

local UIFactory = {}

local P = GameConfig.PALETTE

local OBSIDIAN_BASE = Color3.fromRGB(14, 17, 26)
local OBSIDIAN_TOP = Color3.fromRGB(28, 34, 50)
local OBSIDIAN_BOT = Color3.fromRGB(9, 11, 18)
local ANTIQUE_GOLD = Color3.fromRGB(214, 168, 76)
local GOLD_SPECULAR = Color3.fromRGB(255, 232, 165)

function UIFactory.addCorner(parent: Instance, radius: number?): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 8)
	c.Parent = parent
	return c
end

function UIFactory.addStroke(parent: Instance, color: Color3?, thickness: number?, transparency: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color or ANTIQUE_GOLD
	s.Thickness = thickness or 1.6
	s.Transparency = transparency or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

function UIFactory.addGradient(parent: Instance, topColor: Color3, bottomColor: Color3, rotation: number?): UIGradient
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(topColor, bottomColor)
	g.Rotation = rotation or 90
	g.Parent = parent
	return g
end

-- Double-beveled Dark Obsidian panel with vertical gradient & inset specular gold border
function UIFactory.panel(parent: Instance, props: { [string]: any }): Frame
	local f = Instance.new("Frame")
	f.Name = props.Name or "Panel"
	f.Size = props.Size or UDim2.fromScale(0.2, 0.1)
	f.Position = props.Position or UDim2.fromScale(0, 0)
	f.AnchorPoint = props.AnchorPoint or Vector2.zero
	f.BackgroundColor3 = props.Color or OBSIDIAN_BASE
	f.BackgroundTransparency = if props.Transparency ~= nil then props.Transparency else 0.06
	f.BorderSizePixel = 0
	f.Visible = if props.Visible ~= nil then props.Visible else true
	if props.ZIndex then
		f.ZIndex = props.ZIndex
	end
	f.Parent = parent

	local radius = props.Radius or 10
	UIFactory.addCorner(f, radius)
	UIFactory.addGradient(f, props.GradTop or OBSIDIAN_TOP, props.GradBot or OBSIDIAN_BOT, 90)
	UIFactory.addStroke(f, props.BorderColor or ANTIQUE_GOLD, props.BorderThickness or 1.6, props.BorderTransparency or 0)

	-- Inner inset specular highlight frame (double-bevel RPG frame)
	if props.InnerBevel ~= false then
		local inner = Instance.new("Frame")
		inner.Name = "InnerBevel"
		inner.Position = UDim2.fromOffset(2, 2)
		inner.Size = UDim2.new(1, -4, 1, -4)
		inner.BackgroundTransparency = 1
		inner.BorderSizePixel = 0
		if props.ZIndex then
			inner.ZIndex = props.ZIndex
		end
		inner.Parent = f
		UIFactory.addCorner(inner, math.max(2, radius - 2))
		UIFactory.addStroke(inner, GOLD_SPECULAR, 1, 0.72)
	end
	return f
end

-- Crisp non-stretched label (defaults to TextScaled = false, TextSize = 13)
function UIFactory.label(parent: Instance, props: { [string]: any }): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = props.Name or "Label"
	l.Size = props.Size or UDim2.fromScale(1, 1)
	l.Position = props.Position or UDim2.fromScale(0, 0)
	l.AnchorPoint = props.AnchorPoint or Vector2.zero
	l.BackgroundTransparency = 1
	l.Text = props.Text or ""
	l.TextColor3 = props.Color or P.Cream
	l.Font = props.Font or Enum.Font.GothamBold

	local useScaled = props.TextScaled == true
	l.TextScaled = useScaled
	if not useScaled then
		l.TextSize = props.TextSize or 13
	end

	l.TextXAlignment = props.XAlign or Enum.TextXAlignment.Left
	l.TextYAlignment = props.YAlign or Enum.TextYAlignment.Center
	l.TextWrapped = if props.Wrapped ~= nil then props.Wrapped else false
	l.TextTruncate = props.TextTruncate or Enum.TextTruncate.None
	l.TextStrokeColor3 = Color3.fromRGB(6, 8, 14)
	l.TextStrokeTransparency = if props.Stroke == true then 0.25 else (props.StrokeTransparency or 1)
	if props.ZIndex then
		l.ZIndex = props.ZIndex
	end
	l.Parent = parent
	return l
end

-- Metallic beveled button with hover glow & click bounce (UIScale 0.95 -> 1.0)
function UIFactory.button(parent: Instance, props: { [string]: any }): TextButton
	local baseColor = props.Color or Color3.fromRGB(24, 30, 46)
	local borderColor = props.BorderColor or ANTIQUE_GOLD
	local b = Instance.new("TextButton")
	b.Name = props.Name or "Button"
	b.Size = props.Size or UDim2.fromOffset(100, 36)
	b.Position = props.Position or UDim2.fromScale(0, 0)
	b.AnchorPoint = props.AnchorPoint or Vector2.zero
	b.BackgroundColor3 = baseColor
	b.BackgroundTransparency = if props.Transparency ~= nil then props.Transparency else 0
	b.BorderSizePixel = 0
	b.AutoButtonColor = false
	b.Text = props.Text or ""
	b.TextColor3 = props.TextColor or P.Cream
	b.Font = props.Font or Enum.Font.GothamBold

	local useScaled = props.TextScaled == true
	b.TextScaled = useScaled
	if not useScaled then
		b.TextSize = props.TextSize or 13
	end
	b.TextTruncate = props.TextTruncate or Enum.TextTruncate.AtEnd
	if props.ZIndex then
		b.ZIndex = props.ZIndex
	end
	b.Parent = parent

	UIFactory.addCorner(b, props.Radius or 8)
	local topCol = props.GradTop or baseColor:Lerp(Color3.new(1, 1, 1), 0.16)
	local botCol = props.GradBot or baseColor:Lerp(Color3.new(0, 0, 0), 0.30)
	UIFactory.addGradient(b, topCol, botCol, 90)
	local stroke = UIFactory.addStroke(b, borderColor, props.BorderThickness or 1.6, 0)

	local scale = Instance.new("UIScale")
	scale.Scale = 1
	scale.Parent = b

	local hoverStrokeColor = Color3.fromRGB(255, 224, 138)
	local hoverBg = baseColor:Lerp(Color3.new(1, 1, 1), 0.14)

	b.MouseEnter:Connect(function()
		local curBorder = b:GetAttribute("RestBorderColor") :: Color3? or borderColor
		TweenService:Create(stroke, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Color = hoverStrokeColor,
			Thickness = (props.BorderThickness or 1.6) + 0.4,
		}):Play()
		TweenService:Create(b, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundColor3 = hoverBg,
		}):Play()
		if curBorder then
			-- keep attribute alive
		end
	end)
	b.MouseLeave:Connect(function()
		local restBorder = b:GetAttribute("RestBorderColor") :: Color3? or borderColor
		TweenService:Create(stroke, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Color = restBorder,
			Thickness = props.BorderThickness or 1.6,
		}):Play()
		TweenService:Create(b, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundColor3 = baseColor,
		}):Play()
		TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Scale = 1,
		}):Play()
	end)
	b.MouseButton1Down:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Scale = 0.95,
		}):Play()
	end)
	b.MouseButton1Up:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Scale = 1,
		}):Play()
	end)

	return b
end

function UIFactory.bar(
	parent: Instance,
	name: string,
	pos: UDim2,
	size: UDim2,
	fillColor: Color3,
	fillBottom: Color3?,
	textSize: number?
): (Frame, Frame, TextLabel)
	local back = Instance.new("Frame")
	back.Name = name
	back.Position = pos
	back.Size = size
	back.BackgroundColor3 = Color3.fromRGB(10, 12, 20)
	back.BorderSizePixel = 0
	back.ClipsDescendants = true
	back.Parent = parent
	UIFactory.addCorner(back, 5)
	UIFactory.addStroke(back, Color3.fromRGB(130, 102, 54), 1.2, 0.25)

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = fillColor
	fill.BorderSizePixel = 0
	fill.Parent = back
	UIFactory.addCorner(fill, 4)
	if fillBottom then
		UIFactory.addGradient(fill, fillColor, fillBottom, 90)
	end

	local txt = UIFactory.label(back, {
		Name = "Text",
		Size = UDim2.fromScale(0.96, 1),
		Position = UDim2.fromScale(0.02, 0),
		XAlign = Enum.TextXAlignment.Center,
		Color = P.Cream,
		Text = "",
		TextSize = textSize or 11,
		TextScaled = false,
		Stroke = true,
	})
	txt.ZIndex = 3
	return back, fill, txt
end

-- PoE / Diablo 104x104 circular liquid orb (Health / Mana Globe) with double gold rim & crest label
function UIFactory.globe(
	parent: Instance,
	name: string,
	pos: UDim2,
	anchor: Vector2,
	topColor: Color3,
	botColor: Color3,
	ringColor: Color3,
	crestText: string?
): (Frame, Frame, TextLabel)
	local outer = Instance.new("Frame")
	outer.Name = name
	outer.AnchorPoint = anchor
	outer.Position = pos
	outer.Size = UDim2.fromOffset(104, 104)
	outer.BackgroundColor3 = Color3.fromRGB(10, 12, 20)
	outer.BorderSizePixel = 0
	outer.Parent = parent

	local outerCorner = Instance.new("UICorner")
	outerCorner.CornerRadius = UDim.new(1, 0)
	outerCorner.Parent = outer
	UIFactory.addStroke(outer, ringColor, 2.5, 0)

	-- Inner glass socket with circular mask
	local innerRim = Instance.new("Frame")
	innerRim.Name = "GlassMask"
	innerRim.Position = UDim2.fromOffset(4, 4)
	innerRim.Size = UDim2.new(1, -8, 1, -8)
	innerRim.BackgroundColor3 = Color3.fromRGB(8, 10, 18)
	innerRim.BorderSizePixel = 0
	innerRim.ClipsDescendants = true
	innerRim.Parent = outer

	local innerCorner = Instance.new("UICorner")
	innerCorner.CornerRadius = UDim.new(1, 0)
	innerCorner.Parent = innerRim
	UIFactory.addStroke(innerRim, GOLD_SPECULAR, 1.2, 0.5)

	-- Bottom-anchored liquid fill
	local fill = Instance.new("Frame")
	fill.Name = "LiquidFill"
	fill.AnchorPoint = Vector2.new(0, 1)
	fill.Position = UDim2.fromScale(0, 1)
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.new(1, 1, 1)
	fill.BorderSizePixel = 0
	fill.Parent = innerRim
	UIFactory.addGradient(fill, topColor, botColor, 90)

	-- Subtle liquid meniscus shimmer line at top of fill
	local meniscus = Instance.new("Frame")
	meniscus.Name = "Meniscus"
	meniscus.Size = UDim2.new(1, 0, 0, 3)
	meniscus.Position = UDim2.fromScale(0, 0)
	meniscus.BackgroundColor3 = Color3.new(1, 1, 1)
	meniscus.BackgroundTransparency = 0.68
	meniscus.BorderSizePixel = 0
	meniscus.Parent = fill

	-- Glossy top-left white crescent highlight
	local gloss = Instance.new("Frame")
	gloss.Name = "GlassGloss"
	gloss.Position = UDim2.new(0.14, 0, 0.09, 0)
	gloss.Size = UDim2.new(0.42, 0, 0.25, 0)
	gloss.BackgroundColor3 = Color3.new(1, 1, 1)
	gloss.BackgroundTransparency = 0.78
	gloss.BorderSizePixel = 0
	gloss.Rotation = -28
	gloss.ZIndex = 3
	gloss.Parent = innerRim
	local glossCorner = Instance.new("UICorner")
	glossCorner.CornerRadius = UDim.new(1, 0)
	glossCorner.Parent = gloss

	-- Centered bold value text
	local txt = UIFactory.label(outer, {
		Name = "ValueText",
		Size = UDim2.new(0.9, 0, 0, 24),
		Position = UDim2.fromScale(0.5, 0.48),
		AnchorPoint = Vector2.new(0.5, 0.5),
		XAlign = Enum.TextXAlignment.Center,
		Color = P.Cream,
		Text = "—",
		TextSize = 14,
		TextScaled = false,
		Stroke = true,
	})
	txt.ZIndex = 5

	-- Small crest label ("HP" / "MP") at bottom rim in antique gold
	if crestText and crestText ~= "" then
		local crestBg = Instance.new("Frame")
		crestBg.Name = "CrestBadge"
		crestBg.AnchorPoint = Vector2.new(0.5, 1)
		crestBg.Position = UDim2.new(0.5, 0, 1, 4)
		crestBg.Size = UDim2.fromOffset(32, 16)
		crestBg.BackgroundColor3 = OBSIDIAN_BASE
		crestBg.BorderSizePixel = 0
		crestBg.ZIndex = 6
		crestBg.Parent = outer
		UIFactory.addCorner(crestBg, 6)
		UIFactory.addStroke(crestBg, ANTIQUE_GOLD, 1.2, 0.1)

		UIFactory.label(crestBg, {
			Name = "CrestText",
			Size = UDim2.fromScale(1, 1),
			XAlign = Enum.TextXAlignment.Center,
			Text = crestText,
			Color = ANTIQUE_GOLD,
			TextSize = 10,
			TextScaled = false,
			ZIndex = 7,
		})
	end

	return outer, fill, txt
end

return UIFactory
