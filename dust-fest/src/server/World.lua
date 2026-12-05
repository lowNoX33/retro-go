-- Living world stuff: Medic Tents, the Chill Tent, crazy art bikes,
-- and keeping non-VIPs out of the VIP Lounge.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(script.Parent.Util)
local Effects = require(script.Parent.Effects)
local PlayerData = require(script.Parent.PlayerData)
local Festival = require(script.Parent.Festival)
local Remotes = require(script.Parent.Remotes)

local World = {}

local CHILL_LINES = {
	"Come chill, maaaan...",
	"The show's not for HOURS, bro.",
	"Time is, like, a construct.",
	"Sit. Stay. Vibe.",
	"Shhh... listen to the sand.",
	"Bro what time even is it?",
	"Beanbag's open, dude.",
}

local function spawnChillers()
	local c = Config.ChillTent.pos
	local chillers = {}
	for i = 1, 5 do
		local a = i / 5 * math.pi * 2
		local pos = c + Vector3.new(math.cos(a) * 9, 0, math.sin(a) * 9)
		local model, hum, root = Util.makeNPC({
			name = "Chiller",
			displayName = Util.pick({ "Sleepy Steve", "Mellow Mel", "Breezy", "Couch Carl", "Dreamy Dee" }),
			skin = Util.pick({ Color3.fromRGB(234, 184, 146), Color3.fromRGB(160, 110, 80), Color3.fromRGB(100, 65, 45) }),
			shirt = Color3.fromHSV(math.random(), 0.4, 0.9),
			pants = Color3.fromRGB(90, 80, 70),
			cframe = CFrame.lookAt(pos + Vector3.new(0, 3, 0), c + Vector3.new(0, 3, 0)),
			health = 100,
			speed = 0,
		})
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		hum.Sit = true
		table.insert(chillers, model)
		task.delay(1, function()
			if root.Parent then
				root.Anchored = true
			end
		end)
	end
	-- One "greeter" at the tent's entrance trying to lure you in.
	local door = c + Vector3.new(Config.ChillTent.tentRadius + 4, 0, 0)
	local greeter = Util.makeNPC({
		name = "ChillGreeter",
		displayName = "Chill Tent Greeter",
		skin = Color3.fromRGB(200, 150, 110),
		shirt = Color3.fromRGB(120, 200, 180),
		pants = Color3.fromRGB(90, 80, 70),
		cframe = CFrame.lookAt(door + Vector3.new(0, 3, 0), door + Vector3.new(10, 3, 0)),
		health = 100,
		speed = 0,
	})
	table.insert(chillers, greeter)
	task.spawn(function()
		while true do
			task.wait(5 + math.random() * 4)
			local m = Util.pick(chillers)
			if m.Parent and #Util.playersNear(c, Config.ChillTent.pullRadius + 20) > 0 then
				Util.say(m, Util.pick(CHILL_LINES), 3.5)
			end
		end
	end)
end

function World.start()
	spawnChillers()

	-- Tents + VIP (twice a second)
	task.spawn(function()
		while true do
			task.wait(0.5)
			for _, player in ipairs(Players:GetPlayers()) do
				local char = player.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if hrp and hum and hum.Health > 0 then
					local pos = hrp.Position
					-- Medic tents heal fast
					for _, tent in ipairs(Config.MedicTents) do
						if Util.flatDist(pos, tent.pos) <= tent.radius and hum.Health < hum.MaxHealth then
							hum.Health = math.min(hum.MaxHealth, hum.Health + Config.MedicHealPerSecond * 0.5)
						end
					end
					-- Chill tent: slow + time flies
					local cd = Util.flatDist(pos, Config.ChillTent.pos)
					local inside = cd <= Config.ChillTent.tentRadius
					if inside then
						Effects.setChill(player, Config.ChillTent.slow)
					elseif cd <= Config.ChillTent.pullRadius then
						Effects.setChill(player, math.floor(Config.ChillTent.slow * 0.4))
					else
						Effects.setChill(player, 0)
					end
					Festival.setChill(player, inside)
					-- VIP lounge
					if Util.flatDist(pos, Config.Points.VIPLounge) <= 24 and not PlayerData.isVIP(player) then
						char:PivotTo(CFrame.new(Config.Points.VIPLounge + Vector3.new(-38, 4, 0)))
						PlayerData.notify(player, "VIP Lounge is for VIP Pass holders! (Check the shop)", "info")
					end
				end
			end
		end
	end)

	-- Bike hit checks (bikes are drawn on each client using the same formula)
	local lastHit = {}
	task.spawn(function()
		while true do
			task.wait(0.1)
			local t = workspace:GetServerTimeNow()
			local positions = {}
			for i, bike in ipairs(Config.Bikes) do
				positions[i] = Config.bikeCFrame(bike, t)
			end
			for _, player in ipairs(Players:GetPlayers()) do
				local char = player.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if hrp and hum and hum.Health > 0 and os.clock() - (lastHit[player] or 0) > 2 then
					for i, cf in ipairs(positions) do
						if Util.flatDist(hrp.Position, cf.Position) < 5 and hrp.Position.Y < 12 then
							lastHit[player] = os.clock()
							local away = hrp.Position - cf.Position
							away = Vector3.new(away.X, 0, away.Z)
							if away.Magnitude < 0.1 then
								away = cf.RightVector
							end
							local push = cf.LookVector * 25 + away.Unit * 20 + Vector3.new(0, 20, 0)
							hum:TakeDamage(Config.BikeHitDamage * Effects.damageTakenMult(player))
							Remotes.Knockback:FireClient(player, push, Config.Knockback.bikeKnocksDown)
							local noise = Util.hitSound("Bike", hrp)
							Remotes.Hurt:FireClient(player, Config.BikeHitDamage, Config.Bikes[i].rider .. ": " .. (noise or "BEEP BEEP!"), nil)
							PlayerData.notify(
								player,
								Config.Bikes[i].rider .. ": " .. Util.pick({ "WATCH IT!!", "BIKE LANE, BUDDY!!", "BEEP BEEP!!", "SORRY NOT SORRY!!" }),
								"bad"
							)
							break
						end
					end
				end
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastHit[player] = nil
	end)
end

return World
