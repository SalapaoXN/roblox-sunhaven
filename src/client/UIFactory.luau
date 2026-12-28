--!strict
-- UIFactory.luau
-- Multi-layered, beveled Dark Obsidian & Sun-Gold ARPG UI builders (Path of Exile / Diablo inspired).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))

local UIFactory = {}

local P = GameConfig.PALETTE

function UIFactory.addCorner(parent: Instance, radius: number?): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 8)
	c.Parent = parent
	return c
end

function UIFactory.addStroke(parent: Instance, color: Color3?, thickness: number?, transparency: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color or P.SunGold
	s.Thickness = thickness or 1.8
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
	f.BackgroundColor3 = props.Color or Color3.fromRGB(16, 20, 32)
	f.BackgroundTransparency = if props.Transparency ~= nil then props.Transparency else 0.06
	f.BorderSizePixel = 0
	f.Visible = if props.Visible ~= nil then props.Visible else true
	f.Parent = parent

	local radius = props.Radius or 10
	UIFactory.addCorner(f, radius)
	UIFactory.addGradient(f, Color3.fromRGB(28, 34, 52), Color3.fromRGB(11, 14, 22), 90)
	UIFactory.addStroke(f, props.BorderColor or Color3.fromRGB(212, 166, 74), props.BorderThickness or 1.8, 0)

	-- Inner inset specular highlight frame (double-bevel RPG frame)
	if props.InnerBevel ~= false then
		local inner = Instance.new("Frame")
		inner.Name = "InnerBevel"
		inner.Position = UDim2.fromOffset(2, 2)
		inner.Size = UDim2.new(1, -4, 1, -4)
		inner.BackgroundTransparency = 1
		inner.BorderSizePixel = 0
		inner.Parent = f
		UIFactory.addCorner(inner, math.max(2, radius - 2))
		UIFactory.addStroke(inner, Color3.fromRGB(255, 232, 165), 1, 0.72)
	end
	return f
end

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
	l.TextScaled = if props.TextScaled ~= nil then props.TextScaled else true
	l.TextXAlignment = props.XAlign or Enum.TextXAlignment.Left
	l.TextYAlignment = props.YAlign or Enum.TextYAlignment.Center
	l.TextWrapped = if props.Wrapped ~= nil then props.Wrapped else false
	l.TextStrokeColor3 = Color3.fromRGB(8, 10, 16)
	l.TextStrokeTransparency = if props.Stroke == true then 0.35 else 1
	l.Parent = parent
	return l
end

-- Metallic beveled button with hover highlight & press scale feedback
function UIFactory.button(parent: Instance, props: { [string]: any }): TextButton
	local baseColor = props.Color or Color3.fromRGB(28, 35, 54)
	local b = Instance.new("TextButton")
	b.Name = props.Name or "Button"
	b.Size = props.Size or UDim2.fromOffset(100, 36)
	b.Position = props.Position or UDim2.fromScale(0, 0)
	b.AnchorPoint = props.AnchorPoint or Vector2.zero
	b.BackgroundColor3 = baseColor
	b.BorderSizePixel = 0
	b.AutoButtonColor = false
	b.Text = props.Text or ""
	b.TextColor3 = props.TextColor or P.Cream
	b.Font = props.Font or Enum.Font.GothamBold
	b.TextScaled = if props.TextScaled ~= nil then props.TextScaled else true
	b.Parent = parent

	UIFactory.addCorner(b, props.Radius or 8)
	local topCol = baseColor:Lerp(Color3.new(1, 1, 1), 0.16)
	local botCol = baseColor:Lerp(Color3.new(0, 0, 0), 0.28)
	UIFactory.addGradient(b, topCol, botCol, 90)
	local stroke = UIFactory.addStroke(b, props.BorderColor or Color3.fromRGB(212, 166, 74), props.BorderThickness or 1.5, 0)

	local scale = Instance.new("UIScale")
	scale.Scale = 1
	scale.Parent = b

	b.MouseEnter:Connect(function()
		TweenService:Create(stroke, TweenInfo.new(0.12), { Color = Color3.fromRGB(255, 224, 138) }):Play()
		TweenService:Create(b, TweenInfo.new(0.12), { BackgroundColor3 = baseColor:Lerp(Color3.new(1, 1, 1), 0.12) }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(stroke, TweenInfo.new(0.12), { Color = props.BorderColor or Color3.fromRGB(212, 166, 74) }):Play()
		TweenService:Create(b, TweenInfo.new(0.12), { BackgroundColor3 = baseColor }):Play()
		TweenService:Create(scale, TweenInfo.new(0.1), { Scale = 1 }):Play()
	end)
	b.MouseButton1Down:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.06), { Scale = 0.94 }):Play()
	end)
	b.MouseButton1Up:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.08), { Scale = 1 }):Play()
	end)

	return b
end

function UIFactory.bar(parent: Instance, name: string, pos: UDim2, size: UDim2, fillColor: Color3, fillBottom: Color3?): (Frame, Frame, TextLabel)
	local back = Instance.new("Frame")
	back.Name = name
	back.Position = pos
	back.Size = size
	back.BackgroundColor3 = Color3.fromRGB(14, 18, 28)
	back.BorderSizePixel = 0
	back.Parent = parent
	UIFactory.addCorner(back, 5)
	UIFactory.addStroke(back, Color3.fromRGB(120, 98, 56), 1.2, 0.25)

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
		Stroke = true,
	})
	return back, fill, txt
end

-- PoE / Diablo circular liquid orb (Health / Mana Globe)
function UIFactory.globe(parent: Instance, name: string, pos: UDim2, anchor: Vector2, topColor: Color3, botColor: Color3, ringColor: Color3): (Frame, Frame, TextLabel)
	local outer = Instance.new("Frame")
	outer.Name = name
	outer.AnchorPoint = anchor
	outer.Position = pos
	outer.Size = UDim2.fromOffset(102, 102)
	outer.BackgroundColor3 = Color3.fromRGB(12, 14, 22)
	outer.BorderSizePixel = 0
	outer.Parent = parent
	UIFactory.addCorner(outer, 51)
	UIFactory.addStroke(outer, ringColor, 2.5, 0)

	local innerRim = Instance.new("Frame")
	innerRim.Position = UDim2.fromOffset(3, 3)
	innerRim.Size = UDim2.new(1, -6, 1, -6)
	innerRim.BackgroundColor3 = Color3.fromRGB(8, 10, 18)
	innerRim.BorderSizePixel = 0
	innerRim.ClipsDescendants = true
	innerRim.Parent = outer
	UIFactory.addCorner(innerRim, 48)
	UIFactory.addStroke(innerRim, Color3.fromRGB(255, 232, 165), 1, 0.55)

	local fill = Instance.new("Frame")
	fill.Name = "LiquidFill"
	fill.AnchorPoint = Vector2.new(0, 1)
	fill.Position = UDim2.fromScale(0, 1)
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.new(1, 1, 1)
	fill.BorderSizePixel = 0
	fill.Parent = innerRim
	UIFactory.addGradient(fill, topColor, botColor, 90)

	-- Glossy specular highlight crescent at top-left
	local gloss = Instance.new("Frame")
	gloss.Name = "GlassGloss"
	gloss.Position = UDim2.new(0.14, 0, 0.1, 0)
	gloss.Size = UDim2.new(0.38, 0, 0.24, 0)
	gloss.BackgroundColor3 = Color3.new(1, 1, 1)
	gloss.BackgroundTransparency = 0.78
	gloss.BorderSizePixel = 0
	gloss.Rotation = -28
	gloss.ZIndex = 3
	gloss.Parent = innerRim
	UIFactory.addCorner(gloss, 20)

	local txt = UIFactory.label(outer, {
		Name = "ValueText",
		Size = UDim2.new(0.88, 0, 0.36, 0),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		XAlign = Enum.TextXAlignment.Center,
		Color = P.Cream,
		Text = "—",
		Stroke = true,
	})
	txt.ZIndex = 5
	return outer, fill, txt
end

return UIFactory
