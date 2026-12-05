-- THE MARKET: Good Vibes Only (hippie/spiritual), Kandi Kid Corner (scene kids),
-- and Mr. Bartholomew's Typewritten Fortunes. Also handles using carried items.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(script.Parent.Util)
local PlayerData = require(script.Parent.PlayerData)
local Effects = require(script.Parent.Effects)
local PowerUps = require(script.Parent.PowerUps)
local Clingers = require(script.Parent.Clingers)
local Shop = require(script.Parent.Shop)
local Remotes = require(script.Parent.Remotes)

local Market = {}

local folder

local function P(props)
	props.Parent = props.Parent or folder
	return Util.part(props)
end

local function signPart(text, cf, size, bg, fg, font)
	local part = P({ Size = size, CFrame = cf, Color = bg, Material = Enum.Material.SmoothPlastic })
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back -- faces +Z, toward the entrance
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = fg
	label.Font = font or Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextWrapped = true
	label.Parent = gui
	gui.Parent = part
	return part
end

-- Basic stall: four poles, a roof, a counter. Front faces +Z.
local function stall(pos, roofColor, counterColor)
	for _, x in ipairs({ -7, 7 }) do
		for _, z in ipairs({ -5, 5 }) do
			P({
				Size = Vector3.new(0.6, 10, 0.6),
				CFrame = CFrame.new(pos + Vector3.new(x, 5, z)),
				Color = Color3.fromRGB(110, 80, 55),
				Material = Enum.Material.Wood,
			})
		end
	end
	P({
		Size = Vector3.new(16, 0.4, 12),
		CFrame = CFrame.new(pos + Vector3.new(0, 10.6, 0)) * CFrame.Angles(math.rad(-10), 0, 0),
		Color = roofColor,
		Material = Enum.Material.Fabric,
	})
	P({ Size = Vector3.new(13, 3.5, 2), CFrame = CFrame.new(pos + Vector3.new(0, 1.75, 4)), Color = counterColor, Material = Enum.Material.WoodPlanks })
end

local function buildGoodVibes(v)
	local pos = v.pos
	stall(pos, Color3.fromRGB(210, 120, 70), Color3.fromRGB(160, 110, 70))
	signPart(
		v.name,
		CFrame.new(pos + Vector3.new(0, 12.6, 6.2)),
		Vector3.new(14, 2.4, 0.3),
		Color3.fromRGB(245, 230, 200),
		Color3.fromRGB(120, 60, 120),
		Enum.Font.Fondamento
	)
	-- macrame hangings along the front of the roof
	for i = 0, 12 do
		local x = -6 + i
		local len = 2 + (i % 3) * 0.8
		P({
			Size = Vector3.new(0.15, len, 0.15),
			CFrame = CFrame.new(pos + Vector3.new(x, 10 - len / 2, 5.6)),
			Color = Color3.fromRGB(240, 225, 195),
			Material = Enum.Material.Fabric,
			CanCollide = false,
		})
		P({
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(0.4, 0.4, 0.4),
			CFrame = CFrame.new(pos + Vector3.new(x, 10 - len * 0.6, 5.6)),
			Color = Color3.fromRGB(230, 210, 170),
			CanCollide = false,
		})
	end
	-- crystals on the counter
	for i, c in ipairs({ Color3.fromRGB(180, 100, 255), Color3.fromRGB(80, 230, 210), Color3.fromRGB(255, 150, 220), Color3.fromRGB(150, 200, 255) }) do
		P({
			Size = Vector3.new(0.7, 1.6, 0.7),
			CFrame = CFrame.new(pos + Vector3.new(-5 + i * 2, 4.3, 4)) * CFrame.Angles(0.2 * i, 0.5 * i, 0.15),
			Color = c,
			Material = Enum.Material.Glass,
			Transparency = 0.2,
			CanCollide = false,
		})
	end
	-- incense with smoke
	local stick =
		P({ Size = Vector3.new(0.1, 1.4, 0.1), CFrame = CFrame.new(pos + Vector3.new(5, 4.2, 4)), Color = Color3.fromRGB(90, 50, 30), CanCollide = false })
	local smoke = Instance.new("Smoke")
	smoke.Color = Color3.fromRGB(230, 220, 255)
	smoke.Opacity = 0.08
	smoke.RiseVelocity = 3
	smoke.Size = 0.5
	smoke.Parent = stick
	-- dreamcatcher
	local dc = pos + Vector3.new(-9, 6.5, 5.2)
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2
		P({
			Size = Vector3.new(0.2, 0.55, 0.2),
			CFrame = CFrame.new(dc + Vector3.new(math.cos(a) * 1.4, math.sin(a) * 1.4, 0)) * CFrame.Angles(0, 0, a),
			Color = Color3.fromRGB(150, 100, 60),
			CanCollide = false,
		})
	end
	for _, x in ipairs({ -0.8, 0, 0.8 }) do
		P({ Size = Vector3.new(0.3, 1.6, 0.1), CFrame = CFrame.new(dc + Vector3.new(x, -2.4, 0)), Color = Color3.fromRGB(250, 250, 250), CanCollide = false })
	end
end

local function buildKandiKid(v)
	local pos = v.pos
	stall(pos, Color3.fromRGB(25, 20, 30), Color3.fromRGB(20, 20, 20))
	signPart(v.name, CFrame.new(pos + Vector3.new(0, 12.6, 6.2)), Vector3.new(14, 2.4, 0.3), Color3.fromRGB(15, 10, 20), Color3.fromRGB(255, 80, 220))
	-- checkerboard front of the counter
	for ix = 0, 12 do
		for iy = 0, 2 do
			P({
				Size = Vector3.new(1, 1, 0.1),
				CFrame = CFrame.new(pos + Vector3.new(-6 + ix, 0.6 + iy * 1.1, 5.05)),
				Color = (ix + iy) % 2 == 0 and Color3.fromRGB(240, 240, 240) or Color3.fromRGB(15, 15, 15),
				CanCollide = false,
			})
		end
	end
	-- kandi strands
	for i = 0, 6 do
		for b = 0, 7 do
			P({
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(0.35, 0.35, 0.35),
				CFrame = CFrame.new(pos + Vector3.new(-6 + i * 2, 9.8 - b * 0.38, 5.6)),
				Color = Color3.fromHSV(((i + b) % 7) / 7, 0.8, 1),
				Material = Enum.Material.Neon,
				CanCollide = false,
			})
		end
	end
	-- neon roof trim + a glowing heart
	P({
		Size = Vector3.new(16.2, 0.3, 0.3),
		CFrame = CFrame.new(pos + Vector3.new(0, 10, 6)),
		Color = Color3.fromRGB(80, 255, 230),
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
	for _, x in ipairs({ -0.5, 0.5 }) do
		P({
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(1.2, 1.2, 0.4),
			CFrame = CFrame.new(pos + Vector3.new(x * 1.2, 5.4, 4)),
			Color = Color3.fromRGB(255, 60, 160),
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
	end
	P({
		Size = Vector3.new(1.2, 1.2, 0.4),
		CFrame = CFrame.new(pos + Vector3.new(0, 4.6, 4)) * CFrame.Angles(0, 0, math.rad(45)),
		Color = Color3.fromRGB(255, 60, 160),
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 80, 220)
	light.Range = 18
	light.Brightness = 2
	light.Parent = P({ Size = Vector3.new(0.2, 0.2, 0.2), CFrame = CFrame.new(pos + Vector3.new(0, 8, 2)), Transparency = 1, CanCollide = false })
end

local function oddsText()
	local lines = { "THE ODDS (posted by law)" }
	for _, o in ipairs(Config.Fortune.outcomes) do
		table.insert(lines, o.weight .. "%  " .. o.label)
	end
	return table.concat(lines, "\n")
end

local function buildFortuneBooth()
	local f = Config.Fortune
	local pos = f.pos
	local wood = Color3.fromRGB(90, 55, 35)
	P({ Size = Vector3.new(12, 11, 0.6), CFrame = CFrame.new(pos + Vector3.new(0, 5.5, -5)), Color = wood, Material = Enum.Material.WoodPlanks })
	for _, x in ipairs({ -6, 6 }) do
		P({ Size = Vector3.new(0.6, 11, 10), CFrame = CFrame.new(pos + Vector3.new(x, 5.5, 0)), Color = wood, Material = Enum.Material.WoodPlanks })
		-- red curtains, pulled back
		P({
			Size = Vector3.new(1.6, 9, 0.4),
			CFrame = CFrame.new(pos + Vector3.new(x * 0.85, 5.5, 4.8)),
			Color = Color3.fromRGB(130, 15, 30),
			Material = Enum.Material.Fabric,
			CanCollide = false,
		})
	end
	P({
		Size = Vector3.new(13, 0.6, 11),
		CFrame = CFrame.new(pos + Vector3.new(0, 11.2, 0)),
		Color = Color3.fromRGB(60, 30, 20),
		Material = Enum.Material.WoodPlanks,
	})
	signPart(
		"MR. BARTHOLOMEW'S\nTYPEWRITTEN FORTUNES",
		CFrame.new(pos + Vector3.new(0, 13, 5.2)),
		Vector3.new(13, 3, 0.3),
		Color3.fromRGB(20, 12, 10),
		Color3.fromRGB(240, 200, 110),
		Enum.Font.Fondamento
	)
	-- little table + typewriter
	P({ Size = Vector3.new(6, 3, 3), CFrame = CFrame.new(pos + Vector3.new(0, 1.5, 2)), Color = Color3.fromRGB(70, 40, 25), Material = Enum.Material.Wood })
	P({
		Size = Vector3.new(2.4, 0.8, 1.6),
		CFrame = CFrame.new(pos + Vector3.new(0, 3.4, 2)),
		Color = Color3.fromRGB(40, 40, 45),
		Material = Enum.Material.Metal,
	})
	P({
		Size = Vector3.new(1.6, 1.2, 0.05),
		CFrame = CFrame.new(pos + Vector3.new(0, 4.2, 1.4)) * CFrame.Angles(math.rad(-15), 0, 0),
		Color = Color3.fromRGB(250, 245, 230),
		CanCollide = false,
	})
	for row = 0, 2 do
		for k = 0, 5 do
			P({
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(0.22, 0.22, 0.22),
				CFrame = CFrame.new(pos + Vector3.new(-0.75 + k * 0.3, 3.85, 2.3 + row * 0.25)),
				Color = Color3.fromRGB(230, 230, 220),
				CanCollide = false,
			})
		end
	end
	-- the odds board (Roblox requires odds be shown for paid random rolls)
	signPart(
		oddsText(),
		CFrame.new(pos + Vector3.new(10, 5, 2)) * CFrame.Angles(0, math.rad(-20), 0),
		Vector3.new(7, 9, 0.3),
		Color3.fromRGB(245, 235, 210),
		Color3.fromRGB(40, 25, 20),
		Enum.Font.SourceSansBold
	)
	signPart(
		f.price .. " COINS\nTYPED WHILE U WAIT",
		CFrame.new(pos + Vector3.new(0, 1.5, 3.6)),
		Vector3.new(5.5, 2.2, 0.2),
		Color3.fromRGB(240, 200, 110),
		Color3.fromRGB(40, 20, 10)
	)
end

----------------------------------------------------------------------
-- Shopkeepers
----------------------------------------------------------------------
local function keeper(name, pos, colors, dress, actionText, onTrigger)
	local cf = CFrame.lookAt(pos + Vector3.new(0, 3, 0), pos + Vector3.new(0, 3, 10))
	local model, hum, root = Util.makeNPC({
		name = "Keeper",
		displayName = name,
		skin = colors.skin,
		shirt = colors.shirt,
		pants = colors.pants,
		cframe = cf,
		health = 100,
		speed = 0,
	})
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	dress(model)
	task.delay(1, function()
		if root.Parent then
			root.Anchored = true
		end
	end)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = name
	prompt.ActionText = actionText
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = root
	prompt.Triggered:Connect(function(player)
		onTrigger(player, model)
	end)
	return model
end

local function dressMoonbeam(model)
	local head = model:FindFirstChild("Head")
	local torso = model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso")
	local k = head.Size.Y
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		Util.attach(
			head,
			{ Shape = Enum.PartType.Ball, Size = Vector3.new(0.3, 0.3, 0.3) * k, Color = Color3.fromHSV(i / 8, 0.5, 1), Parent = model },
			CFrame.new(math.cos(a) * 0.56 * k, 0.5 * k, math.sin(a) * 0.56 * k)
		)
	end
	Util.attach(head, { Size = Vector3.new(1.2, 1.6, 0.3) * k, Color = Color3.fromRGB(150, 100, 60), Parent = model }, CFrame.new(0, -0.2 * k, 0.5 * k))
	Util.attach(torso, {
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(0.4, 0.4, 0.4) * k,
		Color = Color3.fromRGB(180, 100, 255),
		Material = Enum.Material.Neon,
		Parent = model,
	}, CFrame.new(0, 0.1, -torso.Size.Z / 2 - 0.1))
end

local function dressPixel(model)
	local head = model:FindFirstChild("Head")
	local k = head.Size.Y
	-- side-swept black hair with a pink streak + cat ears
	Util.attach(head, { Size = Vector3.new(1.15, 0.5, 1.15) * k, Color = Color3.fromRGB(15, 15, 20), Parent = model }, CFrame.new(0, 0.48 * k, 0.05 * k))
	Util.attach(
		head,
		{ Size = Vector3.new(0.7, 0.55, 0.15) * k, Color = Color3.fromRGB(15, 15, 20), Parent = model },
		CFrame.new(-0.2 * k, 0.15 * k, -0.55 * k) * CFrame.Angles(0, 0, math.rad(-20))
	)
	Util.attach(
		head,
		{ Size = Vector3.new(0.15, 0.55, 0.16) * k, Color = Color3.fromRGB(255, 60, 170), Material = Enum.Material.Neon, Parent = model },
		CFrame.new(-0.45 * k, 0.2 * k, -0.56 * k) * CFrame.Angles(0, 0, math.rad(-20))
	)
	for _, x in ipairs({ -1, 1 }) do
		Util.attach(
			head,
			{ Size = Vector3.new(0.35, 0.45, 0.12) * k, Color = Color3.fromRGB(255, 60, 170), Parent = model },
			CFrame.new(x * 0.35 * k, 0.82 * k, 0) * CFrame.Angles(0, 0, x * math.rad(-20))
		)
	end
end

local function dressBartholomew(model)
	local head = model:FindFirstChild("Head")
	local torso = model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso")
	local k = head.Size.Y
	local black = Color3.fromRGB(20, 20, 22)
	-- bowler hat: round crown + brim
	Util.attach(head, { Shape = Enum.PartType.Ball, Size = Vector3.new(1.2, 1.2, 1.2) * k, Color = black, Parent = model }, CFrame.new(0, 0.62 * k, 0))
	Util.attach(
		head,
		{ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.08, 1.7, 1.7) * k, Color = black, Parent = model },
		CFrame.new(0, 0.5 * k, 0) * Util.UPRIGHT
	)
	Util.attach(head, { Size = Vector3.new(1.21, 0.15, 1.21) * k, Color = Color3.fromRGB(120, 20, 30), Parent = model }, CFrame.new(0, 0.6 * k, 0))
	-- handlebar mustache
	for _, x in ipairs({ -1, 1 }) do
		Util.attach(
			head,
			{ Size = Vector3.new(0.4, 0.1, 0.1) * k, Color = Color3.fromRGB(60, 40, 30), Parent = model },
			CFrame.new(x * 0.2 * k, -0.12 * k, -0.6 * k) * CFrame.Angles(0, 0, x * math.rad(15))
		)
	end
	-- vest
	Util.attach(
		torso,
		{ Size = torso.Size * Vector3.new(1.05, 0.9, 1.1), Color = Color3.fromRGB(90, 25, 35), Material = Enum.Material.Fabric, Parent = model },
		CFrame.new(0, -0.05, 0)
	)
end

----------------------------------------------------------------------
-- Fortunes
----------------------------------------------------------------------
local FORTUNE_TEXT = {
	FastFeet = { "Your feet are hungry for distance. Feed them.", "The wind owes you a favor. Collect it now." },
	TrueStrike = { "Your noodle shall strike true and often.", "Today, the foam is mightier than the sword." },
	GoldTouch = { "Gold follows you like a lost dog. Pet it.", "Every coin you touch shall bring a friend." },
	TimeBends = { "Time will bend kindly around you. Briefly. Do not waste it.", "The clock respects you now. Act accordingly." },
	FreeItem = { "A small gift awaits. Check your pockets.", "Generosity finds you. It is in your pocket." },
	Jackpot = { "THE STARS ALIGN. I have never typed this before.", "Fortune smiles upon you. Widely. Suspiciously." },
	HeavyFeet = { "Your shoes are filled with regret. And sand.", "The ground loves you. It will not let go easily." },
	LightPockets = { "Your pockets have a hole in them. Metaphorically.", "Money flees from you like a startled pigeon." },
	OldFriends = { "Someone from your past searches for you. Many someones.", "An old friend recognizes you from afar. Run." },
}

local lastFortune = {}

local function rollFortune()
	local roll = math.random() * 100
	local acc = 0
	for _, o in ipairs(Config.Fortune.outcomes) do
		acc += o.weight
		if roll <= acc then
			return o
		end
	end
	return Config.Fortune.outcomes[#Config.Fortune.outcomes]
end

local bartholomew

local function getFortune(player)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not hrp or (hrp.Position - Config.Fortune.pos).Magnitude > 22 then
		return false, "Visit Mr. Bartholomew's booth in the Market!"
	end
	local now = os.clock()
	if now - (lastFortune[player] or -math.huge) < Config.Fortune.cooldown then
		return false, "Mr. Bartholomew is changing his ribbon. Try again in a moment."
	end
	if not PlayerData.spendCoins(player, Config.Fortune.price) then
		return false, "Not enough coins (" .. Config.Fortune.price .. " needed)"
	end
	lastFortune[player] = now

	local o = rollFortune()
	local text = Util.pick(FORTUNE_TEXT[o.id])
	local result = o.label
	if o.duration then
		Effects.addMod(player, o.id, o.duration)
	elseif o.id == "FreeItem" then
		local items = PlayerData.get(player).data.items
		local choices = {}
		for _, id in ipairs(Config.ItemOrder) do
			if (items[id] or 0) < Config.Items[id].max then
				table.insert(choices, id)
			end
		end
		if #choices > 0 then
			local id = Util.pick(choices)
			items[id] = (items[id] or 0) + 1
			result = "A Small Gift: 1 " .. Config.Items[id].name .. "!"
		else
			PlayerData.addCoins(player, 75, false)
			result = "A Small Gift: your pockets were full, so +75 coins!"
		end
	elseif o.coins then
		PlayerData.addCoins(player, o.coins, false)
	end
	PlayerData.push(player)
	if bartholomew then
		Util.say(bartholomew, "*clack clack clack... DING*", 3)
	end
	return true, result, { text = text, result = result, good = o.good }
end

----------------------------------------------------------------------
-- Using carried items
----------------------------------------------------------------------
local lastUse = {}

local function useItem(player, id)
	if type(id) ~= "string" or not Config.Items[id] then
		return
	end
	local profile = PlayerData.get(player)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not profile or not hrp or not hum or hum.Health <= 0 then
		return
	end
	local now = os.clock()
	if now - (lastUse[player] or 0) < 0.5 then
		return
	end
	local items = profile.data.items
	if (items[id] or 0) <= 0 then
		return
	end
	lastUse[player] = now
	items[id] -= 1
	if items[id] <= 0 then
		items[id] = nil
	end

	if Config.PowerUps[id] then
		PowerUps.apply(id, player, hrp.Position)
	elseif id == "Crystal" then
		hum.Health = math.min(hum.MaxHealth, hum.Health + Config.CrystalHeal)
		Util.ring(hrp.Position - Vector3.new(0, 2.5, 0), Color3.fromRGB(180, 100, 255), 14, 0.6)
		PlayerData.notify(player, "HEALING CRYSTAL! So calming.", "power")
	elseif id == "Sage" then
		Effects.addMod(player, "Sage", Config.SageDuration)
		Clingers.shakeAll(player)
		local smoke = Instance.new("Smoke")
		smoke.Color = Color3.fromRGB(220, 230, 220)
		smoke.Opacity = 0.25
		smoke.Size = 4
		smoke.Parent = hrp
		Debris:AddItem(smoke, 3)
		PlayerData.notify(player, "SAGE! Old friends can't find you for " .. Config.SageDuration .. "s.", "power")
	elseif id == "Macrame" then
		Effects.addMod(player, "Macrame", Config.MacrameDuration)
		PlayerData.notify(player, "MACRAME SHIELD! -35% damage for " .. Config.MacrameDuration .. "s.", "power")
	end
	PlayerData.push(player)
end

----------------------------------------------------------------------
function Market.start()
	folder = Instance.new("Folder")
	folder.Name = "Market"
	folder.Parent = workspace:WaitForChild("Festival")

	-- Market sign by the main path
	P({ Size = Vector3.new(0.5, 9, 0.5), CFrame = CFrame.new(-22, 4.5, -42), Color = Color3.fromRGB(90, 60, 40) })
	signPart("THE MARKET  <--", CFrame.new(-22, 9.5, -42), Vector3.new(12, 2.5, 0.4), Color3.fromRGB(255, 205, 60), Color3.fromRGB(60, 20, 60))

	local gv = Config.Vendors.GoodVibes
	buildGoodVibes(gv)
	local moonbeam
	moonbeam = keeper(
		gv.keeper,
		gv.pos + Vector3.new(0, 0, 1),
		{
			skin = Color3.fromRGB(210, 160, 120),
			shirt = Color3.fromRGB(230, 200, 140),
			pants = Color3.fromRGB(120, 80, 140),
		},
		dressMoonbeam,
		"Browse",
		function(player)
			Util.say(moonbeam, Util.pick(gv.greeting), 3)
			Remotes.OpenVendor:FireClient(player, "GoodVibes")
		end
	)

	local kk = Config.Vendors.KandiKid
	buildKandiKid(kk)
	local pixel
	pixel = keeper(
		kk.keeper,
		kk.pos + Vector3.new(0, 0, 1),
		{
			skin = Color3.fromRGB(240, 205, 180),
			shirt = Color3.fromRGB(20, 20, 25),
			pants = Color3.fromRGB(40, 20, 60),
		},
		dressPixel,
		"Browse",
		function(player)
			Util.say(pixel, Util.pick(kk.greeting), 3)
			Remotes.OpenVendor:FireClient(player, "KandiKid")
		end
	)

	buildFortuneBooth()
	bartholomew = keeper(
		Config.Fortune.keeper,
		Config.Fortune.pos + Vector3.new(0, 0, -1),
		{
			skin = Color3.fromRGB(225, 190, 160),
			shirt = Color3.fromRGB(240, 240, 235),
			pants = Color3.fromRGB(40, 40, 45),
		},
		dressBartholomew,
		"Get your fortune (" .. Config.Fortune.price .. " coins)",
		function(player)
			Util.say(bartholomew, "Ah. A seeker. Sit, sit.", 3)
			Remotes.OpenVendor:FireClient(player, "Fortune")
		end
	)

	Shop.register("fortune", getFortune)
	Remotes.UseItem.OnServerEvent:Connect(useItem)
end

Players.PlayerRemoving:Connect(function(player)
	lastFortune[player] = nil
	lastUse[player] = nil
end)

return Market
