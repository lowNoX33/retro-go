-- Clingers: people from high school who spot you, chase you down, latch on
-- and slow you to a crawl until you mash JUMP (or swing) to shake them off.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(script.Parent.Util)
local PlayerData = require(script.Parent.PlayerData)
local Effects = require(script.Parent.Effects)
local Remotes = require(script.Parent.Remotes)
local Enemies = require(script.Parent.Enemies)

local Clingers = {}

local folder = Instance.new("Folder")
folder.Name = "Clingers"
folder.Parent = workspace

local NAMES = {
	"Brayden from Homeroom",
	"Ashleigh (Theater Kid)",
	"Kyle from Gym Class",
	"Madison (Yearbook Club)",
	"Tyler (Peaked in HS)",
	"Becca (Sells Leggings Now)",
	"Chad (Still Has the Letterman)",
	"Destiny (Remembers EVERYTHING)",
}
local SPOT = {
	"OMG is that YOU?!",
	"HEYYY remember me from 3rd period?!",
	"Wait wait wait, let's catch up!!",
	"DUDE! Mr. Henderson's class!!",
	"No WAY! Get over here!!",
}
local CLING = {
	"So anyway, I'm in crypto now...",
	"Let's take like 40 selfies",
	"Are you still talking to Taylor??",
	"I'm selling essential oils, wanna hear?",
	"Remember prom?? Let me tell you about prom.",
	"We should hang ALL night!!",
	"I have a podcast now. It's about me.",
	"Do you still have my calculator??",
}
local SHAKEN = { "Ok text me!!", "Let's do lunch sometime!!", "...rude.", "I'll find you later!!", "Wow. Ok. Wow." }
local GIVE_UP = { "Aww...", "They didn't see me...", "I'll catch 'em later!" }

local records = {} -- [model] = clinger record
local attached = {} -- [player] = { record, ... }
local shake = {} -- [player] = { count, lastAt, windowStart, windowCount }
local ignore = {} -- [record] = { [player] = until }

local SLOTS = {
	CFrame.new(0, 0, 2.2),
	CFrame.new(-1.8, 0, 1.2) * CFrame.Angles(0, math.rad(-40), 0),
	CFrame.new(1.8, 0, 1.2) * CFrame.Angles(0, math.rad(40), 0),
}

local function pushStatus(player)
	local list = attached[player] or {}
	local names = {}
	for _, r in ipairs(list) do
		table.insert(names, r.name)
	end
	local s = shake[player]
	Remotes.Clinged:FireClient(player, {
		count = #list,
		names = names,
		progress = s and s.count or 0,
		needed = Config.Clinger.ShakesNeeded,
	})
	Effects.setClingers(player, #list)
end

local function setGhost(r, on)
	for _, p in ipairs(r.model:GetDescendants()) do
		if p:IsA("BasePart") then
			if on then
				p:SetAttribute("WasCollide", p.CanCollide)
				p.CanCollide = false
			else
				local was = p:GetAttribute("WasCollide")
				if was ~= nil then
					p.CanCollide = was
				end
			end
		end
	end
end

local function spawnClinger(group)
	local name = Util.pick(NAMES)
	local pos = Util.randomPointIn(group.center, group.radius)
	local model, hum, root = Util.makeNPC({
		name = "Clinger",
		displayName = name,
		skin = Util.pick({ Color3.fromRGB(234, 184, 146), Color3.fromRGB(160, 110, 80), Color3.fromRGB(100, 65, 45) }),
		shirt = Util.pick({ Color3.fromRGB(200, 30, 50), Color3.fromRGB(30, 80, 200), Color3.fromRGB(255, 200, 220) }),
		arms = Color3.fromRGB(240, 240, 240),
		pants = Color3.fromRGB(70, 90, 140),
		cframe = CFrame.new(pos + Vector3.new(0, 4, 0)),
		health = 100,
		speed = Config.Clinger.Speed,
		parent = folder,
	})
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	-- Phone in hand, always ready for a selfie.
	local hand = model:FindFirstChild("RightHand") or model:FindFirstChild("Right Arm")
	if hand then
		Util.attach(hand, {
			Size = Vector3.new(0.15, 0.8, 0.45),
			Color = Color3.fromRGB(20, 20, 20),
			Parent = model,
		}, CFrame.new(0, -hand.Size.Y / 2 - 0.2, -0.2))
	end
	local r = {
		model = model,
		hum = hum,
		root = root,
		name = name,
		group = group,
		home = pos,
		state = "idle",
		wanderAt = 0,
	}
	records[model] = r
	ignore[r] = {}
	return r
end

local function release(r, launch)
	local player = r.target
	if player and attached[player] then
		local list = attached[player]
		for i, other in ipairs(list) do
			if other == r then
				table.remove(list, i)
				break
			end
		end
		pushStatus(player)
	end
	r.root.Anchored = false
	setGhost(r, false)
	pcall(function()
		r.root:SetNetworkOwner(nil)
	end)
	if launch and player and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
		local away = r.root.Position - player.Character.HumanoidRootPart.Position
		away = Vector3.new(away.X, 0, away.Z)
		if away.Magnitude < 0.1 then
			away = Vector3.new(1, 0, 0)
		end
		r.root.AssemblyLinearVelocity = away.Unit * 60 + Vector3.new(0, 40, 0)
	end
	if player then
		ignore[r][player] = os.clock() + 25
	end
	r.state = "dazed"
	r.dazedUntil = os.clock() + 6
	r.target = nil
end

local function attach(r, player)
	local list = attached[player] or {}
	attached[player] = list
	if #list >= Config.Clinger.MaxPerPlayer then
		return
	end
	table.insert(list, r)
	r.state = "cling"
	r.target = player
	r.slot = SLOTS[#list]
	r.nextLine = os.clock() + 2
	setGhost(r, true)
	r.root.Anchored = true
	Util.say(r.model, Util.pick(CLING), 3)
	PlayerData.notify(player, r.name .. " latched onto you! MASH JUMP to shake 'em off!", "bad")
	pushStatus(player)
end

function Clingers.shakeAll(player)
	local list = attached[player]
	if not list then
		return
	end
	for i = #list, 1, -1 do
		local r = list[i]
		Util.say(r.model, Util.pick(SHAKEN), 2.5)
		release(r, true)
	end
	shake[player] = nil
	pushStatus(player)
end

local function onShake(player)
	local list = attached[player]
	if not list or #list == 0 then
		return
	end
	local now = os.clock()
	local s = shake[player]
	if not s then
		s = { count = 0, windowStart = now, windowCount = 0 }
		shake[player] = s
	end
	-- Anti-spam: at most ~12 counted presses per second.
	if now - s.windowStart > 1 then
		s.windowStart = now
		s.windowCount = 0
	end
	s.windowCount += 1
	if s.windowCount > 12 then
		return
	end
	s.count += 1
	if s.count >= Config.Clinger.ShakesNeeded then
		s.count = 0
		local r = list[#list]
		Util.say(r.model, Util.pick(SHAKEN), 2.5)
		release(r, true)
		PlayerData.addXP(player, 5)
		PlayerData.notify(player, "Shook off " .. r.name .. "! (+5 XP)", "good")
	end
	pushStatus(player)
end

Remotes.ShakeOff.OnServerEvent:Connect(onShake)

function Clingers.onSwing(player)
	onShake(player)
end

-- Clingers stick to your back; reposition them every frame.
RunService.Heartbeat:Connect(function()
	for player, list in pairs(attached) do
		local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if not hrp or not hum or hum.Health <= 0 then
			for i = #list, 1, -1 do
				release(list[i], false)
			end
		else
			for _, r in ipairs(list) do
				if r.root.Parent then
					r.root.CFrame = hrp.CFrame * r.slot
				end
			end
		end
	end
end)

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.2 then
		return
	end
	acc = 0
	local now = os.clock()
	for _, r in pairs(records) do
		if not r.root.Parent then
			continue
		end
		if r.state == "idle" then
			-- Look for someone to "catch up" with.
			local best
			for _, t in ipairs(Util.playersNear(r.root.Position, 90)) do
				local ig = ignore[r][t.player]
				local count = attached[t.player] and #attached[t.player] or 0
				-- "Old Friends Seek You" fortune doubles how far they spot you; Sage hides you.
				local spotRange = Effects.hasMod(t.player, "OldFriends") and 90 or 45
				local hidden = Effects.hasMod(t.player, "Sage")
				if
					t.dist <= spotRange
					and not hidden
					and (not ig or ig < now)
					and count < Config.Clinger.MaxPerPlayer
					and not Enemies.isSafe(t.root.Position)
				then
					if not best or t.dist < best.dist then
						best = t
					end
				end
			end
			if best then
				r.state = "chase"
				r.target = best.player
				r.chaseStart = now
				Util.say(r.model, Util.pick(SPOT), 2.5)
			elseif now > r.wanderAt then
				r.wanderAt = now + 4 + math.random() * 4
				r.hum:MoveTo(Util.randomPointIn(r.home, r.group.radius))
			end
		elseif r.state == "chase" then
			local char = r.target and r.target.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if not hrp or not hum or hum.Health <= 0 then
				r.state = "idle"
				r.target = nil
			else
				local d = (hrp.Position - r.root.Position).Magnitude
				if d > 70 or now - r.chaseStart > 14 or Enemies.isSafe(hrp.Position) or Effects.hasMod(r.target, "Sage") then
					Util.say(r.model, Util.pick(GIVE_UP), 2)
					ignore[r][r.target] = now + 10
					r.state = "idle"
					r.target = nil
				elseif d < 4.5 then
					attach(r, r.target)
				else
					r.hum:MoveTo(hrp.Position)
				end
			end
		elseif r.state == "cling" then
			if now > r.nextLine then
				r.nextLine = now + 4 + math.random() * 3
				Util.say(r.model, Util.pick(CLING), 3)
			end
		elseif r.state == "dazed" then
			if now > r.dazedUntil then
				r.state = "idle"
				r.hum:MoveTo(r.home)
			end
		end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	local list = attached[player]
	if list then
		for i = #list, 1, -1 do
			release(list[i], false)
		end
	end
	attached[player] = nil
	shake[player] = nil
end)

function Clingers.start()
	for _, group in ipairs(Config.ClingerSpawns) do
		for _ = 1, group.count do
			spawnClinger(group)
			task.wait()
		end
	end
end

return Clingers
