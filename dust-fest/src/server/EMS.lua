-- EMS Eddie: runs over when you're low on health, patches you up,
-- says something weird, and leaves. His outfit gets crazier every visit.
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")

local Util = require(script.Parent.Util)
local PlayerData = require(script.Parent.PlayerData)

local EMS = {}

local COOLDOWN = 60 -- seconds between visits for the same player
local LOW_HEALTH = 0.25
local HEAL_FRACTION = 0.6

local LINES = {
	{ "EMS! Don't move. Actually, do move, you're in the bike lane.", "You're gonna be fine. Probably. I'm a volunteer." },
	{ "I've been awake for 31 hours. Here's a bandage.", "Wow, okay, that's a lot of glitter in that wound." },
	{ "Got this tutu off a guy who didn't need it anymore. Don't ask.", "Say 'ahh'. Cool. Now say it like you MEAN it." },
	{ "I can see sound now. Anyway, you're healed!", "The wings? Medical. Don't worry about it." },
	{ "THE DISCO BALL CHOSE ME. Hold still.", "Your aura is a solid 6. I'm bumping it to an 8." },
	{ "I have become one with the festival. Also here's a Band-Aid.", "Follow my finger. No, my OTHER finger. The dinosaur one." },
	{ "I don't work for EMS anymore. I work for the VIBES.", "Rawr means 'you're cleared for activity' in dinosaur." },
}

local LEAVE_LINES = { "Hydrate!!", "Stay safe out there!!", "WOOOOO!!!", "I gotta go, a guy fell in the porta-potty!!", "*runs off at full speed*" }

-- Outfit pieces, added one more per visit (visit 1 = plain EMS uniform).
local function dress(model, tier)
	local head = model:FindFirstChild("Head")
	local torso = model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso")
	local lower = model:FindFirstChild("LowerTorso") or torso
	if not head or not torso then
		return
	end
	local k = head.Size.Y
	local function add(target, props, offset)
		props.Parent = model
		return Util.attach(target, props, offset)
	end

	-- 1: cap + medic cross
	add(head, { Size = Vector3.new(1.1, 0.35, 1.1) * k, Color = Color3.fromRGB(30, 60, 160) }, CFrame.new(0, 0.5 * k, 0))
	add(torso, { Size = Vector3.new(0.6, 0.18, 0.05) * k, Color = Color3.fromRGB(255, 255, 255) }, CFrame.new(0, 0.1 * k, -torso.Size.Z / 2 - 0.03))
	add(torso, { Size = Vector3.new(0.18, 0.6, 0.05) * k, Color = Color3.fromRGB(255, 255, 255) }, CFrame.new(0, 0.1 * k, -torso.Size.Z / 2 - 0.04))
	if tier >= 2 then -- reflective vest + shades
		add(torso, {
			Size = torso.Size * Vector3.new(1.08, 0.9, 1.15),
			Color = Color3.fromRGB(200, 255, 40),
			Material = Enum.Material.Neon,
			Transparency = 0.2,
		}, CFrame.new())
		add(head, { Size = Vector3.new(1.0, 0.22, 0.12) * k, Color = Color3.fromRGB(10, 10, 10), Reflectance = 0.4 }, CFrame.new(0, 0.08 * k, -0.52 * k))
	end
	if tier >= 3 then -- LED tutu
		local tutu = add(lower, {
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.5 * k, 2.6 * k, 2.6 * k),
			Color = Color3.fromRGB(255, 80, 200),
			Material = Enum.Material.Neon,
			Transparency = 0.25,
		}, CFrame.new(0, -0.1 * k, 0) * Util.UPRIGHT)
		local light = Instance.new("PointLight")
		light.Color = tutu.Color
		light.Range = 10
		light.Parent = tutu
	end
	if tier >= 4 then -- fairy wings + flower crown
		for _, side in ipairs({ -1, 1 }) do
			add(torso, {
				Size = Vector3.new(1.6, 2.2, 0.08) * k,
				Color = Color3.fromRGB(150, 230, 255),
				Material = Enum.Material.Glass,
				Transparency = 0.4,
			}, CFrame.new(side * 0.9 * k, 0.3 * k, torso.Size.Z / 2 + 0.2) * CFrame.Angles(0, side * math.rad(25), side * math.rad(-15)))
		end
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			add(head, {
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(0.3, 0.3, 0.3) * k,
				Color = Color3.fromHSV(i / 6, 0.7, 1),
			}, CFrame.new(math.cos(a) * 0.55 * k, 0.72 * k, math.sin(a) * 0.55 * k))
		end
	end
	if tier >= 5 then -- disco ball helmet
		add(head, {
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(1.9, 1.9, 1.9) * k,
			Color = Color3.fromRGB(220, 220, 230),
			Material = Enum.Material.Foil,
			Reflectance = 0.6,
			Transparency = 0.15,
		}, CFrame.new(0, 0.1 * k, 0))
		local sparkles = Instance.new("Sparkles")
		sparkles.Parent = head
	end
	if tier >= 6 then -- inflatable dinosaur tail + spikes
		for i = 1, 4 do
			add(lower, {
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(1.3, 1.3, 1.3) * k * (1 - i * 0.15),
				Color = Color3.fromRGB(70, 200, 90),
			}, CFrame.new(0, -0.2 * k - i * 0.15 * k, lower.Size.Z / 2 + i * 0.8 * k))
		end
		for i = 0, 3 do
			add(torso, {
				Size = Vector3.new(0.15, 0.6, 0.6) * k,
				Color = Color3.fromRGB(40, 150, 60),
			}, CFrame.new(0, (0.7 - i * 0.45) * k, torso.Size.Z / 2 + 0.25) * CFrame.Angles(math.rad(45), 0, 0))
		end
	end
	if tier >= 7 then -- he's on fire now (cosmetically)
		local fire = Instance.new("Fire")
		fire.Color = Color3.fromRGB(120, 80, 255)
		fire.SecondaryColor = Color3.fromRGB(255, 80, 200)
		fire.Heat = 4
		fire.Parent = torso
	end
end

local lastVisit = {}
local busy = {}

local function visit(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local profile = PlayerData.get(player)
	if not hum or not hrp or not profile then
		return
	end
	busy[player] = true
	lastVisit[player] = os.clock()

	profile.data.emsVisits = (profile.data.emsVisits or 0) + 1
	local tier = math.min(profile.data.emsVisits, #LINES)

	local start = hrp.Position + hrp.CFrame.LookVector * -25 + hrp.CFrame.RightVector * 8
	local eddie, eHum, eRoot = Util.makeNPC({
		name = "EMSEddie",
		displayName = "EMS Eddie" .. (tier > 1 and (" (visit #" .. profile.data.emsVisits .. ")") or ""),
		skin = Color3.fromRGB(200, 150, 110),
		shirt = Color3.fromRGB(30, 60, 160),
		pants = Color3.fromRGB(20, 30, 70),
		cframe = CFrame.new(start + Vector3.new(0, 3, 0)),
		health = 1e6,
		speed = 32,
	})
	eHum.MaxHealth = math.huge
	eHum.Health = math.huge
	dress(eddie, tier)
	Util.say(eddie, "MEDIC!! COMING THROUGH!!", 2)

	-- Run to the player (give up after 5s and just pop in).
	local t0 = os.clock()
	while os.clock() - t0 < 5 do
		if not hrp.Parent or hum.Health <= 0 then
			break
		end
		eHum:MoveTo(hrp.Position)
		if (eRoot.Position - hrp.Position).Magnitude < 6 then
			break
		end
		task.wait(0.2)
	end
	if hrp.Parent and hum.Health > 0 then
		if (eRoot.Position - hrp.Position).Magnitude > 8 then
			eddie:PivotTo(hrp.CFrame * CFrame.new(3, 0, -4))
		end
		hum.Health = math.min(hum.MaxHealth, hum.Health + hum.MaxHealth * HEAL_FRACTION)
		Util.say(eddie, Util.pick(LINES[tier]), 4)
		PlayerData.notify(player, "EMS Eddie patched you up! (+" .. math.floor(HEAL_FRACTION * 100) .. "% health)", "good")
		local cross = Instance.new("ParticleEmitter")
		cross.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		cross.Color = ColorSequence.new(Color3.fromRGB(120, 255, 140))
		cross.Rate = 40
		cross.Lifetime = NumberRange.new(0.6, 1)
		cross.Speed = NumberRange.new(4, 8)
		cross.Parent = hrp
		Debris:AddItem(cross, 1.2)
	end
	task.wait(4)
	Util.say(eddie, Util.pick(LEAVE_LINES), 2)
	eHum:MoveTo(eRoot.Position + Vector3.new(math.random(-60, 60), 0, math.random(-60, 60)))
	Debris:AddItem(eddie, 4)
	busy[player] = nil
end

function EMS.watch(player, character)
	local hum = character:WaitForChild("Humanoid", 10)
	if not hum then
		return
	end
	hum.HealthChanged:Connect(function(health)
		if busy[player] or health <= 0 then
			return
		end
		if health / hum.MaxHealth > LOW_HEALTH then
			return
		end
		if os.clock() - (lastVisit[player] or -math.huge) < COOLDOWN then
			return
		end
		task.spawn(visit, player)
	end)
end

Players.PlayerRemoving:Connect(function(player)
	lastVisit[player] = nil
	busy[player] = nil
end)

return EMS
