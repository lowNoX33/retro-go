-- Tiny helpers for building GUI in code.
local UI = {}

UI.Theme = {
	Panel = Color3.fromRGB(28, 18, 44),
	Panel2 = Color3.fromRGB(45, 30, 70),
	Pink = Color3.fromRGB(255, 70, 170),
	Cyan = Color3.fromRGB(70, 240, 230),
	Gold = Color3.fromRGB(255, 205, 60),
	Green = Color3.fromRGB(90, 230, 120),
	Red = Color3.fromRGB(240, 60, 70),
	Text = Color3.fromRGB(255, 255, 255),
	Dim = Color3.fromRGB(190, 175, 210),
}

-- UI.new("Frame", { Size = ..., Parent = ... }, { child, child })
function UI.new(className, props, children)
	local inst = Instance.new(className)
	local parent = props and props.Parent
	if props then
		for k, v in pairs(props) do
			if k ~= "Parent" then
				inst[k] = v
			end
		end
	end
	if children then
		for _, child in ipairs(children) do
			child.Parent = inst
		end
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

function UI.corner(radius)
	return UI.new("UICorner", { CornerRadius = UDim.new(0, radius or 10) })
end

function UI.stroke(color, thickness)
	return UI.new("UIStroke", {
		Color = color or UI.Theme.Pink,
		Thickness = thickness or 2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

function UI.padding(px)
	return UI.new("UIPadding", {
		PaddingTop = UDim.new(0, px),
		PaddingBottom = UDim.new(0, px),
		PaddingLeft = UDim.new(0, px),
		PaddingRight = UDim.new(0, px),
	})
end

function UI.label(text, props)
	props = props or {}
	props.Text = text
	if props.BackgroundTransparency == nil then
		props.BackgroundTransparency = 1
	end
	props.TextColor3 = props.TextColor3 or UI.Theme.Text
	props.Font = props.Font or Enum.Font.GothamBold
	if props.TextScaled == nil then
		props.TextScaled = true
	end
	return UI.new("TextLabel", props)
end

function UI.button(text, color, props)
	props = props or {}
	props.Text = text
	props.BackgroundColor3 = color or UI.Theme.Pink
	props.TextColor3 = props.TextColor3 or UI.Theme.Text
	props.Font = props.Font or Enum.Font.GothamBlack
	if props.TextScaled == nil then
		props.TextScaled = true
	end
	props.AutoButtonColor = true
	local b = UI.new("TextButton", props, { UI.corner(10), UI.padding(6) })
	return b
end

-- A bar: returns (frame, fillFrame, label)
function UI.bar(color, props)
	local frame = UI.new("Frame", props, { UI.corner(6) })
	frame.BackgroundColor3 = Color3.fromRGB(15, 10, 25)
	local fill = UI.new("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = color,
		Parent = frame,
	}, { UI.corner(6) })
	local label = UI.label("", {
		Size = UDim2.fromScale(1, 1),
		ZIndex = 3,
		TextStrokeTransparency = 0.4,
		Parent = frame,
	})
	return frame, fill, label
end

return UI
