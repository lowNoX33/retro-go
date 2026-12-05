-- Market windows (stalls + Mr. Bartholomew's fortunes) and the item bar.
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local UI = require(script.Parent.UI)
local T = UI.Theme

local MarketUI = {}

local ctx -- { gui, getState, toast, R }
local openVendor = nil -- vendor id currently shown
local window, title, list, closeButton
local fortuneFrame, paper, resultLabel, fortuneButton, oddsLabel
local itemBar
local typing = false

local function skinById(id)
	for _, s in ipairs(Config.Skins) do
		if s.id == id then
			return s
		end
	end
	return nil
end

local function invoke(action, arg)
	local ok, success, message, extra = pcall(function()
		return ctx.R("ShopAction"):InvokeServer(action, arg)
	end)
	if not ok then
		return false, "Couldn't reach the shop", nil
	end
	return success, message, extra
end

----------------------------------------------------------------------
-- Stall window
----------------------------------------------------------------------
local function row(titleText, desc, buttonText, buttonColor, onClick)
	local r = UI.new("Frame", { Size = UDim2.new(1, -10, 0, 64), BackgroundColor3 = T.Panel2, ZIndex = 6, Parent = list }, { UI.corner(10), UI.padding(8) })
	UI.label(titleText, { Size = UDim2.new(0.68, 0, 0, 24), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBlack, ZIndex = 6, Parent = r })
	UI.label(desc, {
		Size = UDim2.new(0.68, 0, 0, 20),
		Position = UDim2.fromOffset(0, 26),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = T.Dim,
		Font = Enum.Font.Gotham,
		ZIndex = 6,
		Parent = r,
	})
	local b = UI.button(buttonText, buttonColor, { Size = UDim2.new(0.3, 0, 1, 0), Position = UDim2.fromScale(0.7, 0), ZIndex = 6, Parent = r })
	b.MouseButton1Click:Connect(onClick)
end

function MarketUI.refresh()
	if not ctx then
		return -- state arrived before init; init refreshes later
	end
	MarketUI.refreshItemBar()
	if not openVendor or openVendor == "Fortune" or not window.Visible then
		return
	end
	local state = ctx.getState()
	if not state then
		return
	end
	for _, c in ipairs(list:GetChildren()) do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	local vendor = Config.Vendors[openVendor]
	title.Text = vendor.name
	local items = state.items or {}
	for _, id in ipairs(vendor.items) do
		local item = Config.Items[id]
		local have = items[id] or 0
		row(item.name .. "  (have " .. have .. "/" .. item.max .. ")", item.desc .. "  [key " .. item.key .. "]", item.price .. " coins", T.Gold, function()
			local success, message = invoke("buyItem", id)
			ctx.toast(message or "", success and "good" or "bad")
		end)
	end
	for _, skinId in ipairs(vendor.skins) do
		local skin = skinById(skinId)
		if skin then
			local owned = state.owned[skin.id]
			local text, color
			if state.equipped == skin.id then
				text, color = "WEARING", Color3.fromRGB(70, 70, 90)
			elseif owned then
				text, color = "WEAR", T.Cyan
			else
				text, color = skin.price .. " coins", T.Pink
			end
			row("SKIN: " .. skin.name, skin.desc, text, color, function()
				if state.equipped == skin.id then
					return
				end
				local success, message = invoke(owned and "equip" or "buySkin", skin.id)
				ctx.toast(message or "", success and "good" or "bad")
			end)
		end
	end
end

----------------------------------------------------------------------
-- Fortune booth
----------------------------------------------------------------------
local function typeOut(label, text)
	label.Text = ""
	local click = Instance.new("Sound")
	click.SoundId = "rbxasset://sounds/clickfast.wav"
	click.Volume = 0.3
	click.Parent = SoundService
	for i = 1, #text do
		if not fortuneFrame.Visible then
			label.Text = text
			break
		end
		label.Text = string.sub(text, 1, i)
		if i % 2 == 0 and string.sub(text, i, i) ~= " " then
			click:Play()
		end
		task.wait(0.045)
	end
	click:Destroy()
end

local function oddsText()
	local lines = {}
	for _, o in ipairs(Config.Fortune.outcomes) do
		table.insert(lines, o.weight .. "%  " .. o.label)
	end
	return "THE ODDS:\n" .. table.concat(lines, "\n")
end

local function getFortune()
	if typing then
		return
	end
	local success, message, extra = invoke("fortune", "")
	if not success then
		ctx.toast(message or "", "bad")
		return
	end
	typing = true
	fortuneButton.Text = "*clack clack clack*"
	resultLabel.Text = ""
	typeOut(paper, extra.text)
	task.wait(0.3)
	resultLabel.TextColor3 = extra.good and T.Green or T.Red
	resultLabel.Text = (extra.good and "BLESSING: " or "CURSE: ") .. extra.result
	ctx.toast(extra.result, extra.good and "good" or "bad")
	fortuneButton.Text = "ANOTHER (" .. Config.Fortune.price .. " coins)"
	typing = false
end

local function showVendor(id)
	openVendor = id
	window.Visible = true
	if id == "Fortune" then
		title.Text = "MR. BARTHOLOMEW'S FORTUNES"
		list.Visible = false
		fortuneFrame.Visible = true
		if not typing then
			paper.Text = "Sit. Pay the man. The typewriter does not lie.\n\nIt does, however, have a sense of humor."
			resultLabel.Text = ""
			fortuneButton.Text = "GET MY FORTUNE (" .. Config.Fortune.price .. " coins)"
		end
	else
		list.Visible = true
		fortuneFrame.Visible = false
		MarketUI.refresh()
	end
end

----------------------------------------------------------------------
-- Item bar (bottom-left) + hotkeys
----------------------------------------------------------------------
local function useItem(id)
	local state = ctx.getState()
	if state and state.items and (state.items[id] or 0) > 0 then
		ctx.R("UseItem"):FireServer(id)
	end
end

function MarketUI.refreshItemBar()
	local state = ctx.getState()
	for _, c in ipairs(itemBar:GetChildren()) do
		if c:IsA("TextButton") then
			c:Destroy()
		end
	end
	if not state or not state.items then
		return
	end
	for i, id in ipairs(Config.ItemOrder) do
		local count = state.items[id] or 0
		if count > 0 then
			local item = Config.Items[id]
			local b = UI.button("[" .. item.key .. "] " .. item.name .. " x" .. count, T.Panel2, {
				Size = UDim2.fromOffset(200, 30),
				LayoutOrder = i,
				Font = Enum.Font.GothamBold,
				Parent = itemBar,
			})
			UI.stroke(T.Cyan, 1).Parent = b
			b.MouseButton1Click:Connect(function()
				useItem(id)
			end)
		end
	end
end

function MarketUI.init(context)
	ctx = context
	local gui = ctx.gui

	window = UI.new("Frame", {
		Size = UDim2.fromOffset(540, 420),
		Position = UDim2.new(0.5, -270, 0.5, -210),
		BackgroundColor3 = T.Panel,
		Visible = false,
		ZIndex = 6,
		Parent = gui,
	}, { UI.corner(16), UI.stroke(T.Gold, 3), UI.padding(12) })
	title = UI.label("", { Size = UDim2.new(1, -60, 0, 36), Font = Enum.Font.GothamBlack, TextColor3 = T.Gold, ZIndex = 6, Parent = window })
	closeButton = UI.button("X", T.Red, { Size = UDim2.fromOffset(40, 36), Position = UDim2.new(1, -40, 0, 0), ZIndex = 6, Parent = window })
	closeButton.MouseButton1Click:Connect(function()
		window.Visible = false
		openVendor = nil
	end)
	list = UI.new("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, -48),
		Position = UDim2.fromOffset(0, 46),
		BackgroundTransparency = 1,
		ScrollBarThickness = 6,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		ZIndex = 6,
		Parent = window,
	}, { UI.new("UIListLayout", { Padding = UDim.new(0, 8) }) })

	fortuneFrame = UI.new("Frame", {
		Size = UDim2.new(1, 0, 1, -48),
		Position = UDim2.fromOffset(0, 46),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 6,
		Parent = window,
	})
	local paperBg = UI.new("Frame", {
		Size = UDim2.new(0.62, 0, 0, 230),
		BackgroundColor3 = Color3.fromRGB(250, 244, 225),
		ZIndex = 6,
		Parent = fortuneFrame,
	}, { UI.corner(4), UI.padding(12) })
	paper = UI.label("", {
		Size = UDim2.new(1, 0, 0.62, 0),
		TextScaled = false,
		TextSize = 20,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Font = Enum.Font.Code,
		TextColor3 = Color3.fromRGB(30, 25, 20),
		ZIndex = 6,
		Parent = paperBg,
	})
	resultLabel = UI.label("", {
		Size = UDim2.new(1, 0, 0.36, 0),
		Position = UDim2.fromScale(0, 0.64),
		TextWrapped = true,
		Font = Enum.Font.GothamBlack,
		ZIndex = 6,
		Parent = paperBg,
	})
	oddsLabel = UI.label(oddsText(), {
		Size = UDim2.new(0.36, 0, 0, 230),
		Position = UDim2.fromScale(0.64, 0),
		TextScaled = true,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = T.Dim,
		Font = Enum.Font.Gotham,
		ZIndex = 6,
		Parent = fortuneFrame,
	})
	fortuneButton = UI.button("", T.Pink, { Size = UDim2.new(1, 0, 0, 56), Position = UDim2.new(0, 0, 1, -60), ZIndex = 6, Parent = fortuneFrame })
	fortuneButton.MouseButton1Click:Connect(function()
		task.spawn(getFortune)
	end)
	local _ = oddsLabel

	-- Right side, under the SHOP/VIP buttons (keeps clear of the phone joystick).
	itemBar = UI.new("Frame", {
		Size = UDim2.fromOffset(210, 240),
		Position = UDim2.new(1, -222, 0.4, 104),
		BackgroundTransparency = 1,
		Parent = gui,
	}, {
		UI.new("UIListLayout", {
			Padding = UDim.new(0, 4),
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			VerticalAlignment = Enum.VerticalAlignment.Top,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})

	ctx.R("OpenVendor").OnClientEvent:Connect(showVendor)
	MarketUI.refresh()

	local keyToItem = {}
	for id, item in pairs(Config.Items) do
		keyToItem[Enum.KeyCode[item.key]] = id
	end
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		local id = keyToItem[input.KeyCode]
		if id then
			useItem(id)
		end
	end)

	-- Close the stall window if you walk away.
	task.spawn(function()
		while true do
			task.wait(0.5)
			if window.Visible and openVendor then
				local player = game:GetService("Players").LocalPlayer
				local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				local pos = openVendor == "Fortune" and Config.Fortune.pos or Config.Vendors[openVendor].pos
				if hrp and (hrp.Position - pos).Magnitude > 30 then
					window.Visible = false
					openVendor = nil
				end
			end
		end
	end)
end

return MarketUI
