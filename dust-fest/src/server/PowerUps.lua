-- Power-up pickups scattered around the festival.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(script.Parent.Util)
local Effects = require(script.Parent.Effects)
local Enemies = require(script.Parent.Enemies)
local PlayerData = require(script.Parent.PlayerData)

local PowerUps = {}
PowerUps.Clingers = nil -- set by init (to shake clingers off with the Bass Cannon)

local folder = Instance.new("Folder")
folder.Name = "PowerUps"
folder.Parent = workspace

local function visual(kind, model, cf)
	local cfg = Config.PowerUps[kind]
	local function p(props)
		props.Anchored = true
		props.CanCollide = false
		props.CanQuery = false
		props.CanTouch = false
		props.Parent = model
		return Util.part(props)
	end
	if kind == "Energy" then
		Util.cylinder(
			{ Color = cfg.color, Material = Enum.Material.Metal, Anchored = true, CanCollide = false, CanTouch = false, Parent = model },
			1.8,
			1.1,
			cf
		)
		Util.cylinder(
			{ Color = Color3.fromRGB(230, 230, 230), Material = Enum.Material.Neon, Anchored = true, CanCollide = false, CanTouch = false, Parent = model },
			0.4,
			1.15,
			cf * CFrame.new(0, 0.3, 0)
		)
	elseif kind == "Nunchucks" then
		p({
			Size = Vector3.new(0.35, 1.8, 0.35),
			CFrame = cf * CFrame.new(-0.6, 0, 0) * CFrame.Angles(0, 0, 0.4),
			Color = cfg.color,
			Material = Enum.Material.Neon,
		})
		p({
			Size = Vector3.new(0.35, 1.8, 0.35),
			CFrame = cf * CFrame.new(0.6, 0, 0) * CFrame.Angles(0, 0, -0.4),
			Color = Color3.fromRGB(255, 80, 200),
			Material = Enum.Material.Neon,
		})
	elseif kind == "FunnelCake" then
		Util.cylinder({ Color = cfg.color, Material = Enum.Material.Sand, Anchored = true, CanCollide = false, CanTouch = false, Parent = model }, 0.5, 2.4, cf)
		Util.cylinder(
			{ Color = Color3.fromRGB(255, 255, 255), Material = Enum.Material.Snow, Anchored = true, CanCollide = false, CanTouch = false, Parent = model },
			0.15,
			2.2,
			cf * CFrame.new(0, 0.3, 0)
		)
	elseif kind == "BassCannon" then
		p({ Size = Vector3.new(1.8, 2.2, 1.4), CFrame = cf, Color = Color3.fromRGB(30, 30, 35) })
		Util.cylinder(
			{ Color = cfg.color, Material = Enum.Material.Neon, Anchored = true, CanCollide = false, CanTouch = false, Parent = model },
			0.1,
			1.2,
			cf * CFrame.new(0, 0.3, -0.72) * CFrame.Angles(math.rad(90), 0, 0)
		)
	end
end

function PowerUps.apply(kind, player, pos)
	local cfg = Config.PowerUps[kind]
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end
	if kind == "Energy" then
		Effects.addSpeed(player, cfg.duration)
	elseif kind == "Nunchucks" then
		Effects.addPower(player, cfg.duration)
	elseif kind == "FunnelCake" then
		hum.Health = math.min(hum.MaxHealth, hum.Health + cfg.heal)
	elseif kind == "BassCannon" then
		Util.ring(pos, cfg.color, cfg.radius * 2, 0.5)
		Util.sound(player.Character.HumanoidRootPart, "rbxasset://sounds/electronicpingshort.wav", 1)
		Enemies.blast(player, pos, cfg.radius, cfg.damage)
		if PowerUps.Clingers then
			PowerUps.Clingers.shakeAll(player)
		end
	end
	PlayerData.notify(player, cfg.label .. "!", "power")
end

local function makeSpot(kind, pos)
	local cfg = Config.PowerUps[kind]
	local model = Instance.new("Model")
	model.Name = kind
	local center = CFrame.new(pos + Vector3.new(0, 3, 0))
	local hitbox = Util.part({
		Name = "Hitbox",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(5, 5, 5),
		CFrame = center,
		Transparency = 1,
		CanCollide = false,
		Parent = model,
	})
	model.PrimaryPart = hitbox
	visual(kind, model, center)
	local light = Instance.new("PointLight")
	light.Color = cfg.color
	light.Range = 12
	light.Brightness = 2
	light.Parent = hitbox
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.new(6, 0, 1.1, 0) -- studs
	bb.StudsOffset = Vector3.new(0, 2.6, 0)
	bb.MaxDistance = 45
	bb.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = cfg.label
	label.TextColor3 = cfg.color
	label.TextStrokeTransparency = 0.3
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.Parent = bb
	bb.Parent = hitbox
	model:SetAttribute("Active", true)
	model.Parent = folder

	local function setVisible(on)
		model:SetAttribute("Active", on)
		bb.Enabled = on
		light.Enabled = on
		for _, p in ipairs(model:GetDescendants()) do
			if p:IsA("BasePart") and p ~= hitbox then
				p.Transparency = on and 0 or 1
			end
		end
	end

	hitbox.Touched:Connect(function(hit)
		if not model:GetAttribute("Active") then
			return
		end
		local player = Players:GetPlayerFromCharacter(hit.Parent)
		if not player then
			return
		end
		local hum = hit.Parent:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then
			return
		end
		setVisible(false)
		PowerUps.apply(kind, player, pos)
		task.delay(Config.PowerUpRespawn, function()
			setVisible(true)
		end)
	end)
end

function PowerUps.start()
	for _, spot in ipairs(Config.PowerUpSpots) do
		makeSpot(spot[1], spot[2])
	end
end

return PowerUps
