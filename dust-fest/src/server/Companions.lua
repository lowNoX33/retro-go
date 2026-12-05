-- Your crew: your boo (Jordan) and your lost cousin (Lil Ricky).
-- Find them, and they follow you around and help fight.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(script.Parent.Util)
local PlayerData = require(script.Parent.PlayerData)
local Enemies = require(script.Parent.Enemies)

local Companions = {}

local folder = Instance.new("Folder")
folder.Name = "Companions"
folder.Parent = workspace

local LOOKS = {
	Boo = { skin = Color3.fromRGB(180, 125, 90), shirt = Color3.fromRGB(255, 120, 170), pants = Color3.fromRGB(60, 50, 90) },
	Cousin = { skin = Color3.fromRGB(234, 184, 146), shirt = Color3.fromRGB(255, 210, 40), pants = Color3.fromRGB(40, 110, 60) },
}

local IDLE_LINES = {
	Boo = {
		"We are SO getting front row.",
		"Hydrate, babe!",
		"Is that... a guy on stilts?",
		"If we miss the opener I'm blaming your cousin.",
		"Okay but this is kind of romantic?",
	},
	Cousin = {
		"Bro I lost my shoe like 3 hours ago.",
		"Cuz I'm STARVING.",
		"I swear I saw a guy dressed as a burrito.",
		"Don't tell my mom I was lost.",
		"That fish bike almost took me out, bro.",
	},
}

local followers = {} -- [player] = { Boo = record, Cousin = record }

local function decorate(model, who)
	local head = model:FindFirstChild("Head")
	if not head then
		return
	end
	local k = head.Size.Y
	if who == "Boo" then
		-- Flower crown
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2
			Util.attach(head, {
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(0.28, 0.28, 0.28) * k,
				Color = Color3.fromHSV(i / 8, 0.6, 1),
				Parent = model,
			}, CFrame.new(math.cos(a) * 0.55 * k, 0.55 * k, math.sin(a) * 0.55 * k))
		end
	else
		-- Backwards cap + one missing shoe (it's canon)
		Util.attach(head, { Size = Vector3.new(1.1, 0.35, 1.1) * k, Color = Color3.fromRGB(230, 60, 30), Parent = model }, CFrame.new(0, 0.5 * k, 0))
		Util.attach(head, { Size = Vector3.new(0.9, 0.1, 0.6) * k, Color = Color3.fromRGB(230, 60, 30), Parent = model }, CFrame.new(0, 0.33 * k, 0.75 * k))
	end
end

local function makeCompanion(who, displayName, cframe, parent)
	local look = LOOKS[who]
	local model, hum, root = Util.makeNPC({
		name = who,
		displayName = displayName,
		skin = look.skin,
		shirt = look.shirt,
		pants = look.pants,
		cframe = cframe,
		health = 100,
		speed = 22,
		parent = parent or folder,
	})
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.MaxHealth = math.huge
	hum.Health = math.huge
	decorate(model, who)
	return model, hum, root
end

local function spawnFollower(player, who)
	followers[player] = followers[player] or {}
	if followers[player][who] then
		return
	end
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local cf = hrp and hrp.CFrame * CFrame.new(who == "Boo" and -4 or 4, 0, 5) or CFrame.new(Config.Points.Spawn)
	local name = who == "Boo" and (Config.BooName .. " (" .. player.DisplayName .. "'s boo)")
		or (Config.CousinName .. " (" .. player.DisplayName .. "'s cousin)")
	local model, hum, root = makeCompanion(who, name, cf)
	followers[player][who] = {
		who = who,
		model = model,
		hum = hum,
		root = root,
		lastAttack = 0,
		nextLine = os.clock() + 15 + math.random() * 20,
		offset = who == "Boo" and CFrame.new(-4, 0, 4) or CFrame.new(4, 0, 4),
	}
end

function Companions.despawnAll(player)
	local f = followers[player]
	if f then
		for _, rec in pairs(f) do
			rec.model:Destroy()
		end
	end
	followers[player] = nil
end

function Companions.get(player)
	return followers[player]
end

function Companions.sync(player)
	if PlayerData.hasFlag(player, "hasBoo") then
		spawnFollower(player, "Boo")
	end
	if PlayerData.hasFlag(player, "hasCousin") then
		spawnFollower(player, "Cousin")
	end
end

-- Teleport companions next to the player (used for the show).
function Companions.gather(player, cframe)
	local f = followers[player]
	if not f then
		return {}
	end
	local list = {}
	for _, rec in pairs(f) do
		rec.model:PivotTo(cframe * rec.offset)
		table.insert(list, rec)
	end
	return list
end

function Companions.dance(player)
	local f = followers[player]
	if not f then
		return
	end
	for _, rec in pairs(f) do
		rec.dancing = true
		if not rec.danceTrack then
			rec.danceTrack = Util.dance(rec.hum)
		end
		Util.say(rec.model, rec.who == "Boo" and "THIS IS THE BEST NIGHT EVER!!" or "CUZ!! WE MADE IT!!", 4)
	end
end

-- Follow + fight loop
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.25 then
		return
	end
	acc = 0
	local now = os.clock()
	for player, f in pairs(followers) do
		local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		for _, rec in pairs(f) do
			if not hrp or not rec.root.Parent then
				continue
			end
			if rec.dancing then
				if (rec.root.Position - hrp.Position).Magnitude > 30 then
					rec.dancing = false
					if rec.danceTrack then
						rec.danceTrack:Stop()
						rec.danceTrack = nil
					end
				else
					continue
				end
			end
			local dist = (rec.root.Position - hrp.Position).Magnitude
			if dist > 90 then
				rec.model:PivotTo(hrp.CFrame * rec.offset)
				continue
			end
			-- Help fight anything near you.
			local enemy, edist = Enemies.nearest(rec.root.Position, 22)
			if enemy and (enemy:GetPivot().Position - hrp.Position).Magnitude < 35 then
				local epos = enemy:GetPivot().Position
				if edist > 6 then
					rec.hum:MoveTo(epos)
				elseif now - rec.lastAttack > 1.2 then
					rec.lastAttack = now
					local profile = PlayerData.get(player)
					local level = profile and profile.data.level or 1
					Enemies.damage(enemy, 5 + level, player, rec.root.Position)
				end
			else
				local goal = (hrp.CFrame * rec.offset).Position
				if (rec.root.Position - goal).Magnitude > 5 then
					rec.hum:MoveTo(goal)
				end
			end
			if now > rec.nextLine then
				rec.nextLine = now + 25 + math.random() * 25
				Util.say(rec.model, Util.pick(IDLE_LINES[rec.who]), 3.5)
			end
		end
	end
end)

----------------------------------------------------------------------
-- The "lost" versions of your crew out in the world
----------------------------------------------------------------------
local function worldNPC(who, pos, objectText, actionText, onTrigger)
	local model, hum, root = makeCompanion(who, objectText, CFrame.new(pos + Vector3.new(0, 4, 0)), workspace)
	model.Name = "Lost" .. who
	hum.WalkSpeed = 0
	task.delay(1, function()
		if root.Parent then
			root.Anchored = true
		end
	end)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "CrewPrompt"
	prompt.ObjectText = objectText
	prompt.ActionText = actionText
	prompt.HoldDuration = 0.4
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = root
	prompt.Triggered:Connect(function(player)
		onTrigger(player, model)
	end)
	return model
end

function Companions.start()
	worldNPC("Boo", Config.Points.Boo, Config.BooName .. " (your boo)", "Found you!", function(player, model)
		if PlayerData.hasFlag(player, "hasBoo") then
			return
		end
		Util.say(model, "FINALLY! I've been waiting forever! Let's go find your cousin.", 4)
		PlayerData.setFlag(player, "hasBoo")
		PlayerData.notify(player, Config.BooName .. " joined your crew!", "good")
		spawnFollower(player, "Boo")
	end)

	worldNPC("Cousin", Config.Points.Cousin, Config.CousinName .. " (your lost cousin)", "Cuz!!", function(player, model)
		if PlayerData.hasFlag(player, "hasCousin") then
			return
		end
		if not PlayerData.hasFlag(player, "beatMegaphone") then
			Util.say(model, "CUZ! That Megaphone dude won't let me leave! Take him OUT!", 4)
			PlayerData.notify(player, "Beat MEGAPHONE GUY to free your cousin!", "info")
			return
		end
		Util.say(model, "CUZ!!! You saved me!! I only lost one shoe!", 4)
		PlayerData.setFlag(player, "hasCousin")
		PlayerData.notify(player, Config.CousinName .. " joined your crew!", "good")
		spawnFollower(player, "Cousin")
	end)
end

Players.PlayerRemoving:Connect(Companions.despawnAll)

return Companions
