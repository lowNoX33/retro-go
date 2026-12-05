-- DUST FEST client: HUD, festival clock, objectives, shop, clingers,
-- revive screen, the Chill Tent's pull, and the headliner show.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")
local SoundService = game:GetService("SoundService")
local TextChatService = game:GetService("TextChatService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local RemotesFolder = ReplicatedStorage:WaitForChild("Remotes")
local function R(name)
	return RemotesFolder:WaitForChild(name)
end
local UI = require(script.UI)
local Bikes = require(script.Bikes)
local MarketUI = require(script.MarketUI)
local T = UI.Theme

local state = nil -- latest snapshot from the server
local clock = { started = false, finished = false, minutes = 0, rate = 0, at = os.clock(), chill = false }
local buffs = { speedUntil = 0, powerUntil = 0, stunUntil = 0 }
local cling = { count = 0, names = {}, progress = 0, needed = Config.Clinger.ShakesNeeded }
local introShown = false

-- Short names for timed effects from items and fortunes (shown under your health).
local MOD_LABELS = {
	FastFeet = "FAST FEET",
	TrueStrike = "TRUE STRIKE",
	GoldTouch = "2x COINS",
	TimeBends = "TIME BENDS",
	HeavyFeet = "HEAVY FEET",
	LightPockets = "LIGHT POCKETS",
	OldFriends = "OLD FRIENDS SEEK YOU",
	Sage = "SAGE",
	Macrame = "SHIELD",
}

local gui = UI.new("ScreenGui", {
	Name = "DustFestHUD",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})

----------------------------------------------------------------------
-- Helpers
----------------------------------------------------------------------
local function fmtClock(totalMinutes)
	local m = math.floor(totalMinutes) % (24 * 60)
	local h = math.floor(m / 60)
	local mm = m % 60
	local suffix = h >= 12 and "PM" or "AM"
	local h12 = h % 12
	if h12 == 0 then
		h12 = 12
	end
	return string.format("%d:%02d %s", h12, mm, suffix)
end

local function fmtDuration(minutes)
	minutes = math.max(0, math.floor(minutes + 0.5))
	return string.format("%dh %02dm", math.floor(minutes / 60), minutes % 60)
end

local function currentMinutes()
	return clock.minutes + clock.rate * (os.clock() - clock.at)
end

local function tween(inst, time, props, style)
	local tw = TweenService:Create(inst, TweenInfo.new(time, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

----------------------------------------------------------------------
-- Toasts
----------------------------------------------------------------------
local toastHolder = UI.new("Frame", {
	Size = UDim2.new(0, 360, 0, 100),
	Position = UDim2.new(0.5, -180, 0, 84),
	BackgroundTransparency = 1,
	Parent = gui,
}, {
	UI.new("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center }),
})

local TOAST_COLORS = {
	info = T.Panel2,
	good = Color3.fromRGB(30, 120, 70),
	bad = Color3.fromRGB(150, 30, 50),
	level = Color3.fromRGB(150, 100, 10),
	coins = Color3.fromRGB(150, 110, 10),
	power = Color3.fromRGB(90, 40, 160),
	boss = Color3.fromRGB(180, 40, 120),
}

local function toast(text, kind)
	local frame = UI.label(text, {
		Size = UDim2.new(1, 0, 0, 26),
		BackgroundTransparency = 0.25,
		BackgroundColor3 = TOAST_COLORS[kind] or T.Panel2,
		TextSize = 15,
		TextScaled = false,
		TextWrapped = true,
		Font = Enum.Font.GothamBold,
		Parent = toastHolder,
	})
	UI.corner(10).Parent = frame
	-- Only keep the 3 newest messages on screen.
	if #toastHolder:GetChildren() > 4 then
		for _, c in ipairs(toastHolder:GetChildren()) do
			if c:IsA("TextLabel") then
				c:Destroy()
				break
			end
		end
	end
	task.delay(2.5, function()
		if frame.Parent then
			tween(frame, 0.4, { BackgroundTransparency = 1, TextTransparency = 1 })
			Debris:AddItem(frame, 0.45)
		end
	end)
end

R("Notify").OnClientEvent:Connect(toast)

----------------------------------------------------------------------
-- Stats panel: bottom-center, just above the tool hotbar
-- (top-left is where Roblox's own menu and chat live)
----------------------------------------------------------------------
local stats = UI.new("Frame", {
	Size = UDim2.fromOffset(320, 86),
	Position = UDim2.new(0.5, -160, 1, -158),
	BackgroundColor3 = T.Panel,
	BackgroundTransparency = 0.25,
	Parent = gui,
}, { UI.corner(10), UI.stroke(T.Pink, 1.5), UI.padding(6) })
local levelLabel =
	UI.label("LV 1", { Size = UDim2.new(0.5, 0, 0, 18), Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left, Parent = stats })
local coinLabel = UI.label(
	"0 coins",
	{ Size = UDim2.new(0.5, 0, 0, 18), Position = UDim2.fromScale(0.5, 0), TextColor3 = T.Gold, TextXAlignment = Enum.TextXAlignment.Right, Parent = stats }
)
local _, hpFill, hpText = UI.bar(T.Green, { Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 22), Parent = stats })
local _, xpFill, xpText = UI.bar(T.Cyan, { Size = UDim2.new(1, 0, 0, 12), Position = UDim2.fromOffset(0, 44), Parent = stats })
local buffLabel = UI.label(
	"",
	{ Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, 60), TextColor3 = T.Cyan, TextXAlignment = Enum.TextXAlignment.Left, Parent = stats }
)

----------------------------------------------------------------------
-- Objective: a small strip at the top-center
----------------------------------------------------------------------
local objectiveLabel = UI.label("", {
	Size = UDim2.fromOffset(440, 26),
	Position = UDim2.new(0.5, -220, 0, 6),
	BackgroundColor3 = T.Panel,
	BackgroundTransparency = 0.35,
	TextColor3 = T.Gold,
	Font = Enum.Font.GothamBold,
	Parent = gui,
}, nil)
UI.corner(8).Parent = objectiveLabel
UI.padding(4).Parent = objectiveLabel

----------------------------------------------------------------------
-- Festival clock: shows BIG in the middle when a run starts, then
-- bounces down into the bottom-right corner as a small timer.
----------------------------------------------------------------------
local touchOnly = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local CLOCK_BIG = { size = UDim2.fromOffset(360, 100), pos = UDim2.new(0.5, -180, 0.3, 0) }
local CLOCK_SMALL = {
	size = UDim2.fromOffset(170, 56),
	-- on phones, sit above the jump button
	pos = touchOnly and UDim2.new(1, -182, 1, -240) or UDim2.new(1, -182, 1, -68),
}
local clockPanel = UI.new("Frame", {
	Size = CLOCK_SMALL.size,
	Position = CLOCK_SMALL.pos,
	BackgroundColor3 = T.Panel,
	BackgroundTransparency = 0.2,
	Parent = gui,
}, { UI.corner(12), UI.stroke(T.Cyan, 2), UI.padding(6) })
local clockLabel = UI.label("6:00 PM", { Size = UDim2.fromScale(1, 0.62), Font = Enum.Font.GothamBlack, Parent = clockPanel })
local clockSub = UI.label("", { Size = UDim2.fromScale(1, 0.38), Position = UDim2.fromScale(0, 0.62), TextColor3 = T.Dim, Parent = clockPanel })
local clockIsBig = false

local function showClockBig(seconds)
	clockIsBig = true
	clockPanel.Size = CLOCK_BIG.size
	clockPanel.Position = CLOCK_BIG.pos
	task.delay(seconds or 2.5, function()
		clockIsBig = false
		local info = TweenInfo.new(0.9, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out)
		TweenService:Create(clockPanel, info, { Size = CLOCK_SMALL.size, Position = CLOCK_SMALL.pos }):Play()
	end)
end

-- Boss health bar
local bossFrame = UI.new("Frame", {
	Size = UDim2.fromOffset(420, 40),
	Position = UDim2.new(0.5, -210, 0, 38),
	BackgroundTransparency = 1,
	Visible = false,
	Parent = gui,
})
local bossName = UI.label("", { Size = UDim2.new(1, 0, 0, 16), Font = Enum.Font.GothamBlack, TextColor3 = T.Red, Parent = bossFrame })
local _, bossFill = UI.bar(T.Red, { Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 18), Parent = bossFrame })

----------------------------------------------------------------------
-- Right-side buttons
----------------------------------------------------------------------
local shopButton = UI.button("SHOP", T.Pink, { Size = UDim2.fromOffset(110, 44), Position = UDim2.new(1, -122, 0.4, 0), Parent = gui })
local vipButton =
	UI.button("VIP", T.Gold, { Size = UDim2.fromOffset(110, 44), Position = UDim2.new(1, -122, 0.4, 52), TextColor3 = Color3.fromRGB(40, 20, 0), Parent = gui })

----------------------------------------------------------------------
-- Clinger meter
----------------------------------------------------------------------
local clingFrame = UI.new("Frame", {
	Size = UDim2.fromOffset(340, 90),
	Position = UDim2.new(0.5, -170, 0.62, 0),
	BackgroundColor3 = Color3.fromRGB(120, 20, 50),
	BackgroundTransparency = 0.1,
	Visible = false,
	Parent = gui,
}, { UI.corner(12), UI.stroke(T.Gold, 3), UI.padding(8) })
local clingTitle = UI.label("", { Size = UDim2.new(1, 0, 0, 24), Font = Enum.Font.GothamBlack, Parent = clingFrame })
UI.label(
	"MASH JUMP (or tap SHAKE!) to shake 'em off!",
	{ Size = UDim2.new(0.7, 0, 0, 20), Position = UDim2.fromOffset(0, 28), TextColor3 = T.Gold, Parent = clingFrame }
)
local _, clingFill, clingText = UI.bar(T.Gold, { Size = UDim2.new(0.7, 0, 0, 22), Position = UDim2.fromOffset(0, 52), Parent = clingFrame })
local shakeButton = UI.button(
	"SHAKE!",
	T.Gold,
	{ Size = UDim2.new(0.28, 0, 0, 74), Position = UDim2.new(0.72, 0, 0, 0), TextColor3 = Color3.fromRGB(60, 10, 20), Parent = clingFrame }
)

local function refreshCling()
	clingFrame.Visible = cling.count > 0
	if cling.count > 0 then
		local who = cling.names[#cling.names] or "Someone from high school"
		clingTitle.Text = cling.count > 1 and (who .. " + " .. (cling.count - 1) .. " more are clinging to you!") or (who .. " is clinging to you!")
		clingFill.Size = UDim2.fromScale(math.clamp(cling.progress / cling.needed, 0, 1), 1)
		clingText.Text = cling.progress .. " / " .. cling.needed
	end
end

R("Clinged").OnClientEvent:Connect(function(info)
	cling = info
	refreshCling()
end)

local lastJumpRequest = 0
UserInputService.JumpRequest:Connect(function()
	local now = os.clock()
	-- Holding jump fires this every frame; only count new presses.
	if now - lastJumpRequest > 0.12 and cling.count > 0 then
		R("ShakeOff"):FireServer()
	end
	lastJumpRequest = now
end)
shakeButton.MouseButton1Click:Connect(function()
	if cling.count > 0 then
		R("ShakeOff"):FireServer()
	end
end)

----------------------------------------------------------------------
-- Hurt flash, damage numbers, knockback
----------------------------------------------------------------------
local flash = UI.new("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = T.Red,
	BackgroundTransparency = 1,
	ZIndex = 0,
	Parent = gui,
})
local damageNumber -- defined below
R("Hurt").OnClientEvent:Connect(function(amount, attackerName, attackerModel)
	flash.BackgroundTransparency = 0.8
	tween(flash, 0.3, { BackgroundTransparency = 1 })
	-- "-7 Rogue Raver" pops over your head...
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if hrp then
		local text = "-" .. math.floor((amount or 0) + 0.5) .. (attackerName and ("  " .. attackerName) or "")
		damageNumber(hrp.Position + Vector3.new(0, 3.5, 0), text, "ouch")
	end
	-- ...and whoever hit you flashes red, even through walls.
	if attackerModel and attackerModel.Parent then
		local hl = attackerModel:FindFirstChild("HitByHighlight")
		if not hl then
			hl = Instance.new("Highlight")
			hl.Name = "HitByHighlight"
			hl.FillColor = Color3.fromRGB(255, 40, 40)
			hl.OutlineColor = Color3.fromRGB(255, 255, 255)
			hl.FillTransparency = 0.4
			hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			hl.Parent = attackerModel
		end
		hl.Enabled = true
		local token = (hl:GetAttribute("T") or 0) + 1
		hl:SetAttribute("T", token)
		task.delay(0.6, function()
			if hl.Parent and hl:GetAttribute("T") == token then
				hl.Enabled = false
			end
		end)
	end
end)

function damageNumber(pos, text, kind)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.CFrame = CFrame.new(pos + Vector3.new(math.random(-10, 10) / 10, 0, math.random(-10, 10) / 10))
	anchor.Parent = workspace
	local bb = UI.new(
		"BillboardGui",
		{ Size = UDim2.fromOffset(kind == "ouch" and 230 or 100, 26), AlwaysOnTop = true, LightInfluence = 0, MaxDistance = 120, Parent = anchor }
	)
	local label = UI.label(text, {
		Size = UDim2.fromScale(1, 1),
		Font = Enum.Font.GothamBlack,
		TextColor3 = kind == "coins" and T.Gold
			or (kind == "ouch" and Color3.fromRGB(255, 90, 90) or (kind == "zap" and Color3.fromRGB(90, 200, 255) or Color3.fromRGB(255, 255, 255))),
		TextStrokeTransparency = 0,
		Parent = bb,
	})
	tween(anchor, 0.8, { CFrame = anchor.CFrame + Vector3.new(0, 4, 0) })
	tween(label, 0.8, { TextTransparency = 1, TextStrokeTransparency = 1 }, Enum.EasingStyle.Quint)
	Debris:AddItem(anchor, 0.9)
end
R("DamageNumber").OnClientEvent:Connect(damageNumber)

-- Getting hit gives you a small shove. Only big hits (like getting run
-- over by an art bike) knock you down, and only for a moment.
R("Knockback").OnClientEvent:Connect(function(velocity, knockDown)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hrp and hum and hum.Health > 0 then
		if knockDown then
			hum:ChangeState(Enum.HumanoidStateType.FallingDown)
			task.delay(0.35, function()
				if hum.Parent and hum.Health > 0 then
					hum:ChangeState(Enum.HumanoidStateType.GettingUp)
				end
			end)
		end
		hrp.AssemblyLinearVelocity = hrp.AssemblyLinearVelocity + velocity
	end
end)

----------------------------------------------------------------------
-- Shop
----------------------------------------------------------------------
local shop = UI.new("Frame", {
	Size = UDim2.fromOffset(560, 420),
	Position = UDim2.new(0.5, -280, 0.5, -210),
	BackgroundColor3 = T.Panel,
	Visible = false,
	ZIndex = 5,
	Parent = gui,
}, { UI.corner(16), UI.stroke(T.Pink, 3), UI.padding(12) })
UI.label("FESTIVAL SHOP", { Size = UDim2.new(1, -60, 0, 36), Font = Enum.Font.GothamBlack, TextColor3 = T.Pink, ZIndex = 5, Parent = shop })
local closeShop = UI.button("X", T.Red, { Size = UDim2.fromOffset(40, 36), Position = UDim2.new(1, -40, 0, 0), ZIndex = 5, Parent = shop })
local tabSkins = UI.button("SKINS", T.Pink, { Size = UDim2.fromOffset(130, 34), Position = UDim2.fromOffset(0, 44), ZIndex = 5, Parent = shop })
local tabPasses = UI.button("PASSES & MORE", T.Panel2, { Size = UDim2.fromOffset(170, 34), Position = UDim2.fromOffset(140, 44), ZIndex = 5, Parent = shop })
local list = UI.new("ScrollingFrame", {
	Size = UDim2.new(1, 0, 1, -90),
	Position = UDim2.fromOffset(0, 88),
	BackgroundTransparency = 1,
	ScrollBarThickness = 6,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	ZIndex = 5,
	Parent = shop,
}, { UI.new("UIListLayout", { Padding = UDim.new(0, 8) }) })

local currentTab = "skins"
local priceCache = {}

local function robuxPrice(id, infoType)
	if not id or id == 0 then
		return nil
	end
	if priceCache[id] == nil then
		priceCache[id] = false
		task.spawn(function()
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfo(id, infoType)
			end)
			if ok and info and info.PriceInRobux then
				priceCache[id] = info.PriceInRobux
			end
		end)
	end
	return priceCache[id] or nil
end

local function shopAction(action, arg)
	local ok, success, message = pcall(function()
		return R("ShopAction"):InvokeServer(action, arg)
	end)
	if ok and message then
		toast(message, success and "good" or "bad")
	end
end

local function row(title, desc, buttonText, buttonColor, onClick)
	local r = UI.new("Frame", {
		Size = UDim2.new(1, -10, 0, 64),
		BackgroundColor3 = T.Panel2,
		ZIndex = 5,
		Parent = list,
	}, { UI.corner(10), UI.padding(8) })
	UI.label(title, { Size = UDim2.new(0.7, 0, 0, 24), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBlack, ZIndex = 5, Parent = r })
	UI.label(desc, {
		Size = UDim2.new(0.7, 0, 0, 20),
		Position = UDim2.fromOffset(0, 26),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = T.Dim,
		Font = Enum.Font.Gotham,
		ZIndex = 5,
		Parent = r,
	})
	local b = UI.button(buttonText, buttonColor, { Size = UDim2.new(0.28, 0, 1, 0), Position = UDim2.fromScale(0.72, 0), ZIndex = 5, Parent = r })
	b.MouseButton1Click:Connect(onClick)
	return r
end

local function refreshShop()
	for _, c in ipairs(list:GetChildren()) do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	if not state then
		return
	end
	tabSkins.BackgroundColor3 = currentTab == "skins" and T.Pink or T.Panel2
	tabPasses.BackgroundColor3 = currentTab == "passes" and T.Pink or T.Panel2
	if currentTab == "skins" then
		for _, skin in ipairs(Config.Skins) do
			local owned = state.owned[skin.id]
			local text, color
			if state.equipped == skin.id then
				text, color = "EQUIPPED", Color3.fromRGB(70, 70, 90)
			elseif owned then
				text, color = "EQUIP", T.Cyan
			elseif skin.market then
				text, color = "AT MARKET", Color3.fromRGB(110, 80, 40)
			elseif skin.gamePass ~= nil then
				local price = robuxPrice(skin.gamePass, Enum.InfoType.GamePass)
				text, color = price and ("R$ " .. price) or "ROBUX", T.Green
			else
				text, color = skin.price .. " coins", T.Gold
			end
			row(skin.name, skin.desc, text, color, function()
				if state.equipped == skin.id then
					return
				end
				if not owned and skin.market then
					toast(skin.name .. " is sold at " .. Config.Vendors[skin.market].name .. " in the Market!", "info")
					return
				end
				shopAction(owned and "equip" or "buySkin", skin.id)
			end)
		end
	else
		local vipPrice = robuxPrice(Config.GamePasses.VIP, Enum.InfoType.GamePass)
		row(
			"VIP Backstage Pass",
			"VIP Lounge access, gold [VIP] tag, +25% coins forever.",
			state.vip and "OWNED" or (vipPrice and ("R$ " .. vipPrice) or "BUY"),
			state.vip and Color3.fromRGB(70, 70, 90) or T.Gold,
			function()
				if not state.vip then
					shopAction("buyPass", "VIP")
				end
			end
		)
		local xpPrice = robuxPrice(Config.GamePasses.DoubleXP, Enum.InfoType.GamePass)
		row(
			"2x XP",
			"Level up twice as fast. Forever.",
			state.doubleXP and "OWNED" or (xpPrice and ("R$ " .. xpPrice) or "BUY"),
			state.doubleXP and Color3.fromRGB(70, 70, 90) or T.Cyan,
			function()
				if not state.doubleXP then
					shopAction("buyPass", "DoubleXP")
				end
			end
		)
		local staffPrice = robuxPrice(Config.GamePasses.FlowStaff, Enum.InfoType.GamePass)
		row(
			"LED Flow Staff",
			"Glowing blue staff. Every hit has a 15% chance to ZAP an enemy frozen for 2s.",
			state.flowStaff and "OWNED" or (staffPrice and ("R$ " .. staffPrice) or "BUY"),
			state.flowStaff and Color3.fromRGB(70, 70, 90) or Color3.fromRGB(60, 150, 255),
			function()
				if not state.flowStaff then
					shopAction("buyPass", "FlowStaff")
				end
			end
		)
		local coinPrice = robuxPrice(Config.DevProducts.CoinPack, Enum.InfoType.Product)
		row("Bag of Coins", "+" .. Config.CoinPackAmount .. " coins for skins.", coinPrice and ("R$ " .. coinPrice) or "BUY", T.Green, function()
			shopAction("buyProduct", "CoinPack")
		end)
	end
end

local function openShop(tab)
	currentTab = tab or currentTab
	shop.Visible = true
	refreshShop()
end
shopButton.MouseButton1Click:Connect(function()
	if shop.Visible then
		shop.Visible = false
	else
		openShop("skins")
	end
end)
vipButton.MouseButton1Click:Connect(function()
	openShop("passes")
end)
closeShop.MouseButton1Click:Connect(function()
	shop.Visible = false
end)
tabSkins.MouseButton1Click:Connect(function()
	openShop("skins")
end)
tabPasses.MouseButton1Click:Connect(function()
	openShop("passes")
end)

----------------------------------------------------------------------
-- Death / revive screen
----------------------------------------------------------------------
local deathFrame = UI.new("Frame", {
	Size = UDim2.fromOffset(380, 170),
	Position = UDim2.new(0.5, -190, 0.5, -85),
	BackgroundColor3 = T.Panel,
	Visible = false,
	ZIndex = 6,
	Parent = gui,
}, { UI.corner(16), UI.stroke(T.Red, 3), UI.padding(12) })
UI.label("KNOCKED OUT!", { Size = UDim2.new(1, 0, 0, 40), Font = Enum.Font.GothamBlack, TextColor3 = T.Red, ZIndex = 6, Parent = deathFrame })
local deathSub = UI.label(
	"Respawning at your checkpoint...",
	{ Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 44), TextColor3 = T.Dim, ZIndex = 6, Parent = deathFrame }
)
local reviveButton =
	UI.button("REVIVE RIGHT HERE", T.Green, { Size = UDim2.new(1, 0, 0, 50), Position = UDim2.fromOffset(0, 80), ZIndex = 6, Parent = deathFrame })
reviveButton.MouseButton1Click:Connect(function()
	R("RequestRevive"):FireServer()
end)

R("Died").OnClientEvent:Connect(function()
	local price = robuxPrice(Config.DevProducts.Revive, Enum.InfoType.Product)
	reviveButton.Text = price and ("REVIVE RIGHT HERE (R$ " .. price .. ")") or "REVIVE RIGHT HERE"
	deathFrame.Visible = true
	local t0 = os.clock()
	task.spawn(function()
		while deathFrame.Visible do
			local left = math.max(0, math.ceil(Players.RespawnTime - (os.clock() - t0)))
			deathSub.Text = "Respawning at your checkpoint in " .. left .. "..."
			task.wait(0.25)
		end
	end)
end)

----------------------------------------------------------------------
-- Intro screen
----------------------------------------------------------------------
local intro = UI.new("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.fromRGB(15, 8, 25),
	BackgroundTransparency = 0.1,
	Visible = false,
	ZIndex = 10,
	Parent = gui,
})
local introBox = UI.new("Frame", {
	Size = UDim2.fromOffset(600, 400),
	Position = UDim2.new(0.5, -300, 0.5, -200),
	BackgroundTransparency = 1,
	ZIndex = 10,
	Parent = intro,
})
UI.label(Config.GameName, { Size = UDim2.new(1, 0, 0, 90), Font = Enum.Font.GothamBlack, TextColor3 = T.Pink, ZIndex = 10, Parent = introBox })
local introText = UI.label("", {
	Size = UDim2.new(1, 0, 0, 190),
	Position = UDim2.fromOffset(0, 96),
	TextScaled = false,
	TextSize = 20,
	TextWrapped = true,
	TextYAlignment = Enum.TextYAlignment.Top,
	Font = Enum.Font.GothamBold,
	TextColor3 = T.Text,
	ZIndex = 10,
	Parent = introBox,
})
local goButton = UI.button("LET'S GO", T.Pink, { Size = UDim2.fromOffset(260, 64), Position = UDim2.new(0.5, -130, 0, 300), ZIndex = 10, Parent = introBox })

local STORY = "It's the LAST NIGHT of Dust Fest. "
	.. Config.Headliner
	.. " goes on at MIDNIGHT.\n\n"
	.. "Your boo "
	.. Config.BooName
	.. " wandered off in Camp Village. Your cousin "
	.. Config.CousinName
	.. " is lost somewhere in the Art Desert. "
	.. "And a 50-foot Effigy is blocking the Main Stage.\n\n"
	.. "Round up your crew. Dodge the people from high school. Don't get run over by the art bikes. "
	.. "Get to the dance floor RIGHT when the show starts: not too early, not too late."

local function showIntro()
	if introShown then
		return
	end
	introShown = true
	if clock.started and not clock.finished then
		introText.Text = "Welcome back! It's " .. fmtClock(Config.Clock.StartMinutes + currentMinutes()) .. ". The show starts at midnight. Keep moving!"
		goButton.Text = "CONTINUE"
	elseif clock.finished then
		introText.Text = "You already made it to the show this run! Party on, or hit RUN IT BACK under the clock to start a new run."
		goButton.Text = "PARTY ON"
	else
		introText.Text = STORY
		goButton.Text = "LET'S GO"
	end
	intro.Visible = true
end

goButton.MouseButton1Click:Connect(function()
	intro.Visible = false
	showClockBig(2.5)
	if not clock.started then
		R("StartRun"):FireServer()
	end
end)

----------------------------------------------------------------------
-- Show + results
----------------------------------------------------------------------
local results = UI.new("Frame", {
	Size = UDim2.fromOffset(520, 380),
	Position = UDim2.new(0.5, -260, 0.5, -190),
	BackgroundColor3 = T.Panel,
	Visible = false,
	ZIndex = 8,
	Parent = gui,
}, { UI.corner(18), UI.stroke(T.Cyan, 4), UI.padding(14) })
local resTitle = UI.label("YOU MADE IT!", { Size = UDim2.new(1, 0, 0, 50), Font = Enum.Font.GothamBlack, TextColor3 = T.Cyan, ZIndex = 8, Parent = results })
local resGrade = UI.label(
	"",
	{ Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 56), Font = Enum.Font.GothamBlack, TextColor3 = T.Gold, ZIndex = 8, Parent = results }
)
local resNote = UI.label("", { Size = UDim2.new(1, 0, 0, 44), Position = UDim2.fromOffset(0, 94), TextColor3 = T.Text, ZIndex = 8, Parent = results })
local resScore = UI.label(
	"",
	{ Size = UDim2.new(1, 0, 0, 56), Position = UDim2.fromOffset(0, 144), Font = Enum.Font.GothamBlack, TextColor3 = T.Pink, ZIndex = 8, Parent = results }
)
local resExtra = UI.label("", { Size = UDim2.new(1, 0, 0, 50), Position = UDim2.fromOffset(0, 204), TextColor3 = T.Dim, ZIndex = 8, Parent = results })
local keepButton = UI.button(
	"KEEP PARTYING",
	T.Cyan,
	{ Size = UDim2.new(0.48, 0, 0, 56), Position = UDim2.new(0, 0, 1, -56), TextColor3 = Color3.fromRGB(10, 30, 40), ZIndex = 8, Parent = results }
)
local replayButton = UI.button("RUN IT BACK", T.Pink, { Size = UDim2.new(0.48, 0, 0, 56), Position = UDim2.new(0.52, 0, 1, -56), ZIndex = 8, Parent = results })
-- After the show you can start a new run any time from under the clock.
local newRunButton = UI.button("RUN IT BACK (new run)", T.Pink, {
	Size = UDim2.fromOffset(240, 30),
	Position = UDim2.new(0.5, -120, 0, 38),
	Visible = false,
	Parent = gui,
})
newRunButton.MouseButton1Click:Connect(function()
	newRunButton.Visible = false
	showClockBig(2.5)
	R("Replay"):FireServer()
end)

keepButton.MouseButton1Click:Connect(function()
	results.Visible = false
end)
replayButton.MouseButton1Click:Connect(function()
	results.Visible = false
	showClockBig(2.5)
	R("Replay"):FireServer()
end)

local banner = UI.label("", {
	Size = UDim2.new(1, 0, 0, 90),
	Position = UDim2.new(0, 0, 0.18, 0),
	Font = Enum.Font.GothamBlack,
	TextColor3 = T.Cyan,
	TextStrokeTransparency = 0,
	TextStrokeColor3 = T.Pink,
	TextTransparency = 1,
	ZIndex = 7,
	Parent = gui,
})

local function firework(center)
	local colors = { T.Pink, T.Cyan, T.Gold, T.Green, Color3.fromRGB(180, 90, 255) }
	local color = colors[math.random(1, #colors)]
	local start = center + Vector3.new(math.random(-50, 50), 0, math.random(-10, 10))
	local rocket = Instance.new("Part")
	rocket.Anchored = true
	rocket.CanCollide = false
	rocket.CanQuery = false
	rocket.CanTouch = false
	rocket.Material = Enum.Material.Neon
	rocket.Color = color
	rocket.Shape = Enum.PartType.Ball
	rocket.Size = Vector3.new(1, 1, 1)
	rocket.CFrame = CFrame.new(start)
	rocket.Parent = workspace
	local top = start + Vector3.new(0, math.random(50, 80), 0)
	tween(rocket, 0.9, { CFrame = CFrame.new(top) })
	task.delay(0.9, function()
		rocket:Destroy()
		for _ = 1, 16 do
			local spark = rocket:Clone()
			spark.Size = Vector3.new(0.7, 0.7, 0.7)
			spark.CFrame = CFrame.new(top)
			spark.Parent = workspace
			local dir = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5).Unit
			tween(spark, 1.2, { CFrame = CFrame.new(top + dir * 22), Transparency = 1 })
			Debris:AddItem(spark, 1.3)
		end
	end)
end

local showMusic
R("Show").OnClientEvent:Connect(function(data)
	shop.Visible = false
	banner.Text = data.headliner .. " IS LIVE!!"
	banner.TextTransparency = 1
	tween(banner, 0.6, { TextTransparency = 0 }, Enum.EasingStyle.Back)
	if Config.Music.Show ~= 0 then
		if not showMusic then
			showMusic = UI.new("Sound", { SoundId = "rbxassetid://" .. Config.Music.Show, Volume = 0.6, Parent = SoundService })
		end
		showMusic:Play()
	end
	-- Confetti over the dance floor
	local df = Config.Points.DanceFloor
	local holder = Instance.new("Part")
	holder.Anchored = true
	holder.CanCollide = false
	holder.Transparency = 1
	holder.Size = Vector3.new(70, 1, 50)
	holder.CFrame = CFrame.new(df + Vector3.new(0, 40, 0))
	holder.Parent = workspace
	local confetti = UI.new("ParticleEmitter", {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, T.Pink),
			ColorSequenceKeypoint.new(0.5, T.Cyan),
			ColorSequenceKeypoint.new(1, T.Gold),
		}),
		Rate = 120,
		Lifetime = NumberRange.new(4, 6),
		Speed = NumberRange.new(4, 10),
		SpreadAngle = Vector2.new(40, 40),
		EmissionDirection = Enum.NormalId.Bottom,
		Acceleration = Vector3.new(0, -6, 0),
		Size = NumberSequence.new(0.6),
		Parent = holder,
	})
	task.spawn(function()
		for _ = 1, 30 do
			firework(Vector3.new(0, 10, -850))
			task.wait(0.35)
		end
	end)
	task.delay(14, function()
		confetti.Enabled = false
		Debris:AddItem(holder, 7)
		tween(banner, 1, { TextTransparency = 1 })
	end)

	task.delay(5, function()
		resTitle.Text = data.firstTime and "YOU MADE IT! (FIRST TIME!)" or "YOU MADE IT!"
		resGrade.Text = data.grade
		resNote.Text = data.timingNote .. "  (Arrived " .. fmtClock(data.arrival) .. ")"
		resScore.Text = "SCORE: " .. data.score .. (data.newBest and "  NEW BEST!" or "")
		resExtra.Text = "+" .. data.coins .. " coins   |   Best: " .. tostring(data.best) .. "   |   Shows seen: " .. data.completions
		results.Visible = true
	end)
end)

----------------------------------------------------------------------
-- State updates
----------------------------------------------------------------------
local function objective()
	if not state or not clock.started then
		return nil, nil
	end
	local f = state.flags or {}
	if not f.hasBoo then
		return "Find your boo " .. Config.BooName .. " in Camp Village", Config.Points.Boo
	elseif not f.beatMegaphone then
		return "Cousin's trapped in the Art Desert. Beat MEGAPHONE GUY!", Config.Points.Megaphone
	elseif not f.hasCousin then
		return "Grab " .. Config.CousinName .. " at Lost & Found", Config.Points.Cousin
	elseif not f.beatEffigy then
		return "Main Stage! Take down THE EFFIGY!", Config.Points.Effigy
	elseif not clock.finished then
		return "Hit the DANCE FLOOR. Timing is everything!", Config.Points.DanceFloor
	end
	return "You made it! Party on, or RUN IT BACK.", nil
end

local function refreshStats()
	if not state then
		return
	end
	levelLabel.Text = "LV " .. state.level
	coinLabel.Text = state.coins .. " coins"
	xpFill.Size = UDim2.fromScale(math.clamp(state.xp / state.xpNext, 0, 1), 1)
	xpText.Text = "XP " .. state.xp .. " / " .. state.xpNext .. (state.doubleXP and "  (2x)" or "")
	vipButton.Text = state.vip and "VIP *" or "VIP"
end

R("State").OnClientEvent:Connect(function(snap)
	state = snap
	refreshStats()
	MarketUI.refresh()
	if shop.Visible then
		refreshShop()
	end
end)

R("Buffs").OnClientEvent:Connect(function(b)
	buffs = b
end)

R("Clock").OnClientEvent:Connect(function(c)
	clock.started = c.started
	clock.finished = c.finished
	clock.minutes = c.minutes
	clock.rate = c.rate
	clock.chill = c.chill
	clock.at = os.clock()
	if not introShown and state then
		showIntro()
	end
end)

----------------------------------------------------------------------
-- Waypoint marker
----------------------------------------------------------------------
local waypoint = Instance.new("Part")
waypoint.Name = "Waypoint (local)"
waypoint.Anchored = true
waypoint.CanCollide = false
waypoint.CanQuery = false
waypoint.CanTouch = false
waypoint.Transparency = 1
waypoint.Size = Vector3.new(1, 1, 1)
waypoint.Parent = workspace
local wpGui =
	UI.new("BillboardGui", { Size = UDim2.fromOffset(120, 44), AlwaysOnTop = true, LightInfluence = 0, StudsOffset = Vector3.new(0, 14, 0), Parent = waypoint })
local wpLabel = UI.label("", { Size = UDim2.fromScale(1, 1), Font = Enum.Font.GothamBlack, TextColor3 = T.Gold, TextStrokeTransparency = 0, Parent = wpGui })

----------------------------------------------------------------------
-- Gates & crew prompts (unlocked just for you, on your screen)
----------------------------------------------------------------------
local function setLocalGate(part, open)
	if part then
		part.CanCollide = not open
		part.LocalTransparencyModifier = open and 0.85 or 0
	end
end

local function hideLost(name, hide)
	local model = workspace:FindFirstChild(name)
	if not model then
		return
	end
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = hide and 1 or 0
		elseif d:IsA("ProximityPrompt") then
			d.Enabled = not hide
		elseif d:IsA("Decal") then
			d.Transparency = hide and 1 or 0
		end
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = hide and Enum.HumanoidDisplayDistanceType.None or Enum.HumanoidDisplayDistanceType.Viewer
	end
end

local festival = workspace:WaitForChild("Festival", 30)
local stageGate = festival and festival:WaitForChild("MainStage", 30) and festival.MainStage:WaitForChild("StageGate", 10)
local vipGate = festival and festival:WaitForChild("VIPLounge", 30) and festival.VIPLounge:WaitForChild("VIPGate", 10)

task.spawn(function()
	while true do
		task.wait(0.5)
		if state then
			local f = state.flags or {}
			setLocalGate(stageGate, f.hasBoo and f.hasCousin)
			setLocalGate(vipGate, state.vip)
			hideLost("LostBoo", f.hasBoo)
			hideLost("LostCousin", f.hasCousin)
		end
	end
end)

----------------------------------------------------------------------
-- Per-frame updates: HUD, clock, chill pull, power-up spin
----------------------------------------------------------------------
local spinBase = {}
local powerFolder = workspace:WaitForChild("PowerUps", 30)
local enemyFolder = workspace:WaitForChild("Enemies", 30)
local bossCheckAt = 0
local bossTarget = nil

RunService.RenderStepped:Connect(function(dt)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local serverNow = workspace:GetServerTimeNow()

	-- Health
	if hum then
		local ratio = hum.MaxHealth > 0 and math.clamp(hum.Health / hum.MaxHealth, 0, 1) or 0
		hpFill.Size = UDim2.fromScale(ratio, 1)
		hpFill.BackgroundColor3 = ratio > 0.5 and T.Green or (ratio > 0.25 and T.Gold or T.Red)
		hpText.Text = math.ceil(hum.Health) .. " / " .. math.floor(hum.MaxHealth)
		if hum.Health > 0 and deathFrame.Visible then
			deathFrame.Visible = false
		end
	end

	-- Buffs
	local parts = {}
	if (buffs.speedUntil or 0) > serverNow then
		table.insert(parts, "SPEED " .. math.ceil(buffs.speedUntil - serverNow) .. "s")
	end
	if (buffs.powerUntil or 0) > serverNow then
		table.insert(parts, "2x DMG " .. math.ceil(buffs.powerUntil - serverNow) .. "s")
	end
	if (buffs.stunUntil or 0) > serverNow then
		table.insert(parts, "STUNNED!")
	end
	for name, untilT in pairs(buffs.mods or {}) do
		if untilT > serverNow then
			table.insert(parts, (MOD_LABELS[name] or name) .. " " .. math.ceil(untilT - serverNow) .. "s")
		end
	end
	buffLabel.Text = table.concat(parts, "   ")

	-- Clock
	if clock.started then
		local mins = currentMinutes()
		local now = Config.Clock.StartMinutes + mins
		local toGo = Config.Clock.ShowMinutes - now
		clockLabel.Text = fmtClock(now)
		newRunButton.Visible = clock.finished and not results.Visible and not bossFrame.Visible
		-- Long text while the clock is big, short text once it's in the corner.
		if clock.finished then
			clockSub.Text = "AT THE SHOW!"
			clockSub.TextColor3 = T.Cyan
		elseif clock.chill then
			clockSub.Text = clockIsBig and ("TIME FLIES IN THE CHILL TENT (" .. Config.Clock.ChillTentMultiplier .. "x)")
				or ("TIME FLYING " .. Config.Clock.ChillTentMultiplier .. "x")
			clockSub.TextColor3 = Color3.fromRGB(200, 170, 255)
		elseif toGo > 0 then
			clockSub.Text = clockIsBig and ("Show at 12:00 AM  |  " .. fmtDuration(toGo) .. " to go") or (fmtDuration(toGo) .. " to show")
			clockSub.TextColor3 = toGo < 30 and T.Gold or T.Dim
		else
			clockSub.Text = clockIsBig and ("THE SHOW STARTED " .. fmtDuration(-toGo) .. " AGO! HURRY!") or ("LATE " .. fmtDuration(-toGo) .. "!")
			clockSub.TextColor3 = T.Red
		end
	else
		clockLabel.Text = "6:00 PM"
		clockSub.Text = "Show at 12:00 AM"
	end
	local text, target = objective()
	objectiveLabel.Text = text or ""
	objectiveLabel.Visible = text ~= nil
	if target and hrp then
		waypoint.CFrame = CFrame.new(target)
		local d = (hrp.Position - target).Magnitude
		wpLabel.Text = "* " .. math.floor(d) .. "m"
		wpGui.Enabled = d > 25
	else
		wpGui.Enabled = false
	end

	-- Chill Tent pull: the vibes drag you in (you can always walk out)
	if hrp and hum and hum.Health > 0 then
		local c = Config.ChillTent
		local offset = c.pos - hrp.Position
		local flat = Vector3.new(offset.X, 0, offset.Z)
		local d = flat.Magnitude
		if d < c.pullRadius and d > 4 then
			local speed = d <= c.tentRadius and c.pullStrength or c.pullStrength * 0.66
			hrp.CFrame += flat.Unit * speed * dt
		end
	end

	-- Spin + bob power-ups
	if powerFolder then
		local t = os.clock()
		for _, model in ipairs(powerFolder:GetChildren()) do
			if model:IsA("Model") then
				local base = spinBase[model]
				if not base then
					base = model:GetPivot()
					spinBase[model] = base
				end
				model:PivotTo(base * CFrame.new(0, math.sin(t * 2 + base.X) * 0.6, 0) * CFrame.Angles(0, t * 1.5, 0))
			end
		end
	end

	-- Boss bar
	if os.clock() > bossCheckAt and enemyFolder then
		bossCheckAt = os.clock() + 0.3
		bossTarget = nil
		if hrp then
			for _, m in ipairs(enemyFolder:GetChildren()) do
				if m:GetAttribute("Boss") then
					local h = m:FindFirstChildOfClass("Humanoid")
					if h and h.Health > 0 and (m:GetPivot().Position - hrp.Position).Magnitude < 110 then
						bossTarget = m
					end
				end
			end
		end
	end
	if bossTarget and bossTarget.Parent then
		local h = bossTarget:FindFirstChildOfClass("Humanoid")
		if h then
			bossFrame.Visible = true
			bossName.Text = bossTarget:GetAttribute("BossName") or "BOSS"
			bossFill.Size = UDim2.fromScale(math.clamp(h.Health / h.MaxHealth, 0, 1), 1)
		end
	else
		bossFrame.Visible = false
	end
end)

----------------------------------------------------------------------
-- VIP chat tag + music + bikes
----------------------------------------------------------------------
pcall(function()
	TextChatService.OnIncomingMessage = function(message)
		local props = Instance.new("TextChatMessageProperties")
		local source = message.TextSource
		if source then
			local p = Players:GetPlayerByUserId(source.UserId)
			if p and p:GetAttribute("VIP") then
				props.PrefixText = "<font color='#FFD700'>[VIP]</font> " .. message.PrefixText
			end
		end
		return props
	end
end)

if Config.Music.Festival ~= 0 then
	UI.new("Sound", {
		SoundId = "rbxassetid://" .. Config.Music.Festival,
		Volume = 0.3,
		Looped = true,
		Playing = true,
		Parent = SoundService,
	})
end

Bikes.start()
MarketUI.init({
	gui = gui,
	getState = function()
		return state
	end,
	toast = toast,
	R = R,
})

player.CharacterAdded:Connect(function()
	deathFrame.Visible = false
end)

-- If the clock arrived before our first state, show the intro once both are in.
task.spawn(function()
	local t0 = os.clock()
	while not state and os.clock() - t0 < 30 do
		task.wait(0.2)
	end
	task.wait(0.5)
	showIntro()
end)
