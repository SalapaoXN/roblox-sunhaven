--!strict
-- UIFactory.luau
-- Reusable Dark Obsidian & Sun Gold UI component builders following .agents/skills/roblox-design/SKILL.md.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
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

function UIFactory.addStroke(parent: Instance, color: Color3?, thickness: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color or P.SunGold
	s.Thickness = thickness or P.BorderThickness
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

function UIFactory.panel(parent: Instance, props: { [string]: any }): Frame
	local f = Instance.new("Frame")
	f.Name = props.Name or "Panel"
	f.Size = props.Size or UDim2.fromScale(0.2, 0.1)
	f.Position = props.Position or UDim2.fromScale(0, 0)
	f.AnchorPoint = props.AnchorPoint or Vector2.zero
	f.BackgroundColor3 = props.Color or P.DeepObsidian
	f.BackgroundTransparency = if props.Transparency ~= nil then props.Transparency else P.PanelTransparency
	f.BorderSizePixel = 0
	f.Visible = if props.Visible ~= nil then props.Visible else true
	f.Parent = parent
	UIFactory.addCorner(f, props.Radius or 10)
	UIFactory.addStroke(f, props.BorderColor or P.SunGold, props.BorderThickness or P.BorderThickness)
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
	l.Parent = parent
	return l
end

function UIFactory.button(parent: Instance, props: { [string]: any }): TextButton
	local b = Instance.new("TextButton")
	b.Name = props.Name or "Button"
	b.Size = props.Size or UDim2.fromOffset(100, 36)
	b.Position = props.Position or UDim2.fromScale(0, 0)
	b.AnchorPoint = props.AnchorPoint or Vector2.zero
	b.BackgroundColor3 = props.Color or P.SlateNight
	b.BorderSizePixel = 0
	b.AutoButtonColor = true
	b.Text = props.Text or ""
	b.TextColor3 = props.TextColor or P.Cream
	b.Font = props.Font or Enum.Font.GothamBold
	b.TextScaled = if props.TextScaled ~= nil then props.TextScaled else true
	b.Parent = parent
	UIFactory.addCorner(b, props.Radius or 8)
	UIFactory.addStroke(b, props.BorderColor or P.SunGold, props.BorderThickness or 1.5)
	return b
end

function UIFactory.bar(parent: Instance, name: string, pos: UDim2, size: UDim2, fillColor: Color3): (Frame, Frame, TextLabel)
	local back = Instance.new("Frame")
	back.Name = name
	back.Position = pos
	back.Size = size
	back.BackgroundColor3 = P.SlateNight
	back.BorderSizePixel = 0
	back.Parent = parent
	UIFactory.addCorner(back, 5)
	UIFactory.addStroke(back, Color3.fromRGB(60, 68, 88), 1)

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = fillColor
	fill.BorderSizePixel = 0
	fill.Parent = back
	UIFactory.addCorner(fill, 5)

	local txt = UIFactory.label(back, {
		Name = "Text",
		Size = UDim2.fromScale(0.96, 1),
		Position = UDim2.fromScale(0.02, 0),
		XAlign = Enum.TextXAlignment.Center,
		Color = P.Cream,
		Text = "",
	})
	return back, fill, txt
end

return UIFactory
