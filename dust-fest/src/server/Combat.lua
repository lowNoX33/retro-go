-- The player's weapons: a foam Pool Noodle for everyone, and the LED Flow
-- Staff for Game Pass owners. Hit detection is done on the server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local PlayerData = require(script.Parent.PlayerData)
local Effects = require(script.Parent.Effects)
local Enemies = require(script.Parent.Enemies)
local Util = require(script.Parent.Util)

local Combat = {}
Combat.Swung = Instance.new("BindableEvent") -- (player)

local NOODLE = "Pool Noodle"
local STAFF = "LED Flow Staff"

local lastSwing = {}

local function weld(a, b)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = b
end

local function addPart(tool, handle, props, offset)
	local p = Instance.new("Part")
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	for k, v in pairs(props) do
		p[k] = v
	end
	p.CFrame = handle.CFrame * offset
	weld(handle, p)
	p.Parent = tool
	return p
end

-- Shared swing logic. onHit(player, models) runs after the damage.
local function hookSwing(tool, handle, swingSound, onHit)
	tool.Activated:Connect(function()
		local char = tool.Parent
		local player = Players:GetPlayerFromCharacter(char)
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not player or not hrp or not hum or hum.Health <= 0 then
			return
		end
		local now = os.clock()
		if now - (lastSwing[player] or 0) < Config.Player.AttackCooldown then
			return
		end
		lastSwing[player] = now

		-- Default Roblox "Animate" script plays a slash when it sees this.
		local anim = Instance.new("StringValue")
		anim.Name = "toolanim"
		anim.Value = "Slash"
		anim.Parent = tool

		Util.sound(handle, swingSound, 0.4)
		local dmg = PlayerData.damageFor(player) * Effects.damageMult(player)
		local _, models = Enemies.hitInArc(player, hrp.CFrame, Config.Player.AttackRange, dmg)
		if onHit and #models > 0 then
			onHit(player, models)
		end
		Combat.Swung:Fire(player)
	end)
end

local function newTool(name, tip, grip)
	local tool = Instance.new("Tool")
	tool.Name = name
	tool.ToolTip = tip
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.Grip = grip
	return tool
end

local function makeNoodle()
	local tool = newTool(NOODLE, "Click / tap to bonk", CFrame.new(0, 0, -1.6))

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.7, 0.7, 5)
	handle.Color = Color3.fromRGB(255, 80, 190)
	handle.Material = Enum.Material.SmoothPlastic
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool

	addPart(tool, handle, {
		Name = "Glow",
		Size = Vector3.new(0.75, 0.75, 0.4),
		Color = Color3.fromRGB(80, 255, 220),
		Material = Enum.Material.Neon,
	}, CFrame.new(0, 0, 2.3))

	hookSwing(tool, handle, "rbxasset://sounds/swordslash.wav")
	return tool
end

-- LED Flow Staff: long, glowing electric blue, leaves a light trail.
-- Every enemy hit has a chance to get zapped and frozen.
local function makeFlowStaff()
	local tool = newTool(STAFF, "Click / tap to swing. 15% chance to ZAP!", CFrame.new()) -- held in the middle
	local blue = Color3.fromRGB(40, 150, 255)
	local ice = Color3.fromRGB(170, 235, 255)

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.35, 0.35, 7) -- runs along Z, same as the noodle
	handle.Color = blue
	handle.Material = Enum.Material.Neon
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool
	-- Grip wraps in the middle.
	addPart(tool, handle, {
		Name = "Grip",
		Size = Vector3.new(0.45, 0.45, 1.4),
		Color = Color3.fromRGB(25, 25, 35),
		Material = Enum.Material.Fabric,
	}, CFrame.new())

	-- Bright glowing tips on both ends.
	local tips = {}
	for _, z in ipairs({ -3.6, 3.6 }) do
		local tip = addPart(tool, handle, {
			Name = "Tip",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(0.75, 0.75, 0.75),
			Color = ice,
			Material = Enum.Material.Neon,
		}, CFrame.new(0, 0, z))
		table.insert(tips, tip)
		local sparkle = Instance.new("ParticleEmitter")
		sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sparkle.Color = ColorSequence.new(blue, ice)
		sparkle.LightEmission = 1
		sparkle.Size = NumberSequence.new(0.35, 0)
		sparkle.Lifetime = NumberRange.new(0.3, 0.6)
		sparkle.Rate = 12
		sparkle.Speed = NumberRange.new(1, 2)
		sparkle.SpreadAngle = Vector2.new(180, 180)
		sparkle.Parent = tip
	end

	-- Blue glow around you.
	local light = Instance.new("PointLight")
	light.Color = blue
	light.Brightness = 2
	light.Range = 12
	light.Parent = handle

	-- Light trail between the two tips when it moves.
	local a0 = Instance.new("Attachment")
	a0.Parent = tips[1]
	local a1 = Instance.new("Attachment")
	a1.Parent = tips[2]
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Color = ColorSequence.new(ice, blue)
	trail.Transparency = NumberSequence.new(0.2, 1)
	trail.LightEmission = 1
	trail.Lifetime = 0.25
	trail.MinLength = 0.05
	trail.FaceCamera = true
	trail.Parent = handle

	hookSwing(tool, handle, "rbxasset://sounds/swordslash.wav", function(player, models)
		for _, model in ipairs(models) do
			if math.random() < Config.FlowStaff.procChance then
				Enemies.stun(model, Config.FlowStaff.stunSeconds, player)
			end
		end
	end)
	return tool
end

local function give(player, name, maker)
	local backpack = player:FindFirstChild("Backpack")
	local char = player.Character
	if not backpack then
		return
	end
	if backpack:FindFirstChild(name) or (char and char:FindFirstChild(name)) then
		return
	end
	maker().Parent = backpack
end

function Combat.equip(player)
	if not player:WaitForChild("Backpack", 10) then
		return
	end
	give(player, NOODLE, makeNoodle)
	if PlayerData.hasPass(player, "FlowStaff") then
		give(player, STAFF, makeFlowStaff)
	end
end

-- Called when a pass is bought mid-game, so the staff shows up right away.
function Combat.onPassGranted(player, name)
	if name == "FlowStaff" then
		give(player, STAFF, makeFlowStaff)
	end
end

Players.PlayerRemoving:Connect(function(player)
	lastSwing[player] = nil
end)

return Combat
