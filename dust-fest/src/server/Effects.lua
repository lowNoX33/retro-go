-- Temporary player effects: power-up buffs, stuns, and clinger slowdown.
-- One loop recomputes every player's speed so effects never fight each other.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(script.Parent.Remotes)

local Effects = {}

local state = {}

local function now()
	return workspace:GetServerTimeNow()
end

function Effects.get(player)
	local s = state[player]
	if not s then
		s = { speedUntil = 0, powerUntil = 0, stunUntil = 0, clingers = 0, chill = 0 }
		state[player] = s
	end
	return s
end

local function pushBuffs(player)
	local s = Effects.get(player)
	Remotes.Buffs:FireClient(player, {
		speedUntil = s.speedUntil,
		powerUntil = s.powerUntil,
		stunUntil = s.stunUntil,
	})
end

function Effects.addSpeed(player, duration)
	local s = Effects.get(player)
	s.speedUntil = math.max(s.speedUntil, now()) + duration
	pushBuffs(player)
end

function Effects.addPower(player, duration)
	local s = Effects.get(player)
	s.powerUntil = math.max(s.powerUntil, now()) + duration
	pushBuffs(player)
end

function Effects.stun(player, duration)
	local s = Effects.get(player)
	s.stunUntil = math.max(s.stunUntil, now() + duration)
	pushBuffs(player)
end

function Effects.isStunned(player)
	return Effects.get(player).stunUntil > now()
end

function Effects.setClingers(player, count)
	Effects.get(player).clingers = count
end

-- Slowdown from the Chill Tent's lazy vibes (0 = none).
function Effects.setChill(player, amount)
	Effects.get(player).chill = amount
end

function Effects.damageMult(player)
	return Effects.get(player).powerUntil > now() and 2 or 1
end

function Effects.clear(player)
	state[player] = nil
end

Players.PlayerRemoving:Connect(Effects.clear)

task.spawn(function()
	while true do
		task.wait(0.2)
		local t = now()
		for _, player in ipairs(Players:GetPlayers()) do
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then
				local s = Effects.get(player)
				local speed = Config.Player.BaseSpeed
				local jump = Config.Player.BaseJump
				if s.speedUntil > t then
					speed *= 1.6
				end
				speed -= s.clingers * Config.Clinger.SlowPerClinger
				speed -= s.chill
				speed = math.max(speed, 4)
				if s.stunUntil > t then
					speed = 0
					jump = 0
				end
				if hum.WalkSpeed ~= speed then
					hum.WalkSpeed = speed
				end
				hum.UseJumpPower = false
				if hum.JumpHeight ~= jump then
					hum.JumpHeight = jump
				end
			end
		end
	end
end)

return Effects
