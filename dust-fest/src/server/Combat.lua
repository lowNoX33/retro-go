-- The player's weapon: a foam Pool Noodle. Hit detection is done on the server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local PlayerData = require(script.Parent.PlayerData)
local Effects = require(script.Parent.Effects)
local Enemies = require(script.Parent.Enemies)
local Util = require(script.Parent.Util)

local Combat = {}
Combat.Swung = Instance.new("BindableEvent") -- (player)

local lastSwing = {}

local function makeNoodle()
	local tool = Instance.new("Tool")
	tool.Name = "Pool Noodle"
	tool.ToolTip = "Click / tap to bonk"
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.Grip = CFrame.new(0, 0, -1.6)

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.7, 0.7, 5)
	handle.Color = Color3.fromRGB(255, 80, 190)
	handle.Material = Enum.Material.SmoothPlastic
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool

	local glow = Instance.new("Part")
	glow.Name = "Glow"
	glow.Size = Vector3.new(0.75, 0.75, 0.4)
	glow.Color = Color3.fromRGB(80, 255, 220)
	glow.Material = Enum.Material.Neon
	glow.CanCollide = false
	glow.Massless = true
	glow.CFrame = handle.CFrame * CFrame.new(0, 0, 2.3)
	local w = Instance.new("WeldConstraint")
	w.Part0 = handle
	w.Part1 = glow
	w.Parent = glow
	glow.Parent = tool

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

		Util.sound(handle, "rbxasset://sounds/swordslash.wav", 0.4)
		local dmg = PlayerData.damageFor(player) * Effects.damageMult(player)
		Enemies.hitInArc(player, hrp.CFrame, Config.Player.AttackRange, dmg)
		Combat.Swung:Fire(player)
	end)
	return tool
end

function Combat.equip(player)
	local backpack = player:WaitForChild("Backpack", 10)
	if backpack and not backpack:FindFirstChild("Pool Noodle") then
		makeNoodle().Parent = backpack
	end
end

Players.PlayerRemoving:Connect(function(player)
	lastSwing[player] = nil
end)

return Combat
