-- Enemy NPCs: spawning, looks, AI, attacks, bosses and rewards.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(script.Parent.Util)
local PlayerData = require(script.Parent.PlayerData)
local Effects = require(script.Parent.Effects)
local Remotes = require(script.Parent.Remotes)

local Enemies = {}
Enemies.Defeated = Instance.new("BindableEvent") -- (enemyType, {players})

local folder = Instance.new("Folder")
folder.Name = "Enemies"
folder.Parent = workspace

local active = {} -- [model] = enemy record

-- Attack slots (see trySlot below).
local slots = {} -- [player] = { [enemyRecord] = true }

local function releaseSlot(e)
	if e.slotFor then
		local set = slots[e.slotFor]
		if set then
			set[e] = nil
		end
		e.slotFor = nil
	end
end

----------------------------------------------------------------------
-- Safe zones: enemies ignore players in medic tents / the VIP lounge
----------------------------------------------------------------------
function Enemies.isSafe(pos)
	for _, tent in ipairs(Config.MedicTents) do
		if Util.flatDist(pos, tent.pos) <= tent.radius then
			return true
		end
	end
	if Util.flatDist(pos, Config.Points.VIPLounge) <= 26 then
		return true
	end
	-- The market row is neutral ground.
	local m = Config.MarketArea
	if pos.X > m.minX and pos.X < m.maxX and pos.Z > m.minZ and pos.Z < m.maxZ then
		return true
	end
	return false
end

local function hurtPlayer(target, amount, knock, source)
	if Enemies.isSafe(target.root.Position) then
		return
	end
	amount *= Effects.damageTakenMult(target.player)
	target.hum:TakeDamage(amount)
	local label
	if source then
		local now = os.clock()
		-- One noise per attack (bongo waves can hit several people at once).
		if now - (source.lastNoise or 0) > 0.3 then
			source.lastNoise = now
			label = Util.hitSound(source.type, source.root)
			if source.type == "Robot" then
				-- the robot suit's... exhaust system
				local puff = Instance.new("Smoke")
				puff.Color = Color3.fromRGB(150, 200, 80)
				puff.Opacity = 0.3
				puff.RiseVelocity = 1
				puff.Size = 3
				local lower = source.model:FindFirstChild("LowerTorso") or source.root
				puff.Parent = lower
				Debris:AddItem(puff, 1.5)
			end
		else
			label = Config.HitSounds[source.type] and Config.HitSounds[source.type].label
		end
	end
	local name = source and (source.cfg.display .. (label and (": " .. label) or "")) or nil
	Remotes.Hurt:FireClient(target.player, amount, name, source and source.model)
	if knock then
		Remotes.Knockback:FireClient(target.player, knock)
	end
end

----------------------------------------------------------------------
-- Looks
----------------------------------------------------------------------
local function bodyPart(model, ...)
	for _, name in ipairs({ ... }) do
		local p = model:FindFirstChild(name)
		if p then
			return p
		end
	end
	return nil
end

local function deco(target, props, offset)
	if not target then
		return nil
	end
	props.Parent = target.Parent
	return Util.attach(target, props, offset)
end

local LOOKS = {}

function LOOKS.Hippie(model)
	local head = bodyPart(model, "Head")
	local k = head.Size.Y
	deco(head, { Size = Vector3.new(1.05, 0.18, 1.05) * k, Color = Color3.fromRGB(170, 60, 220) }, CFrame.new(0, 0.2 * k, 0))
	deco(head, { Size = Vector3.new(1.1, 1.3, 0.35) * k, Color = Color3.fromRGB(110, 70, 40) }, CFrame.new(0, -0.15 * k, 0.5 * k))
	local hip = bodyPart(model, "LowerTorso", "Torso")
	local drum = deco(hip, {
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.4, 1.2, 1.2) * k,
		Color = Color3.fromRGB(160, 100, 50),
		Material = Enum.Material.Wood,
	}, CFrame.new(0.9 * k, 0, -0.5 * k) * Util.UPRIGHT)
	if drum then
		drum.Name = "Bongo"
	end
end

function LOOKS.Raver(model)
	local head = bodyPart(model, "Head")
	local k = head.Size.Y
	local colors = { Color3.fromRGB(255, 60, 200), Color3.fromRGB(60, 255, 230), Color3.fromRGB(255, 240, 60) }
	local c = Util.pick(colors)
	deco(head, { Size = Vector3.new(1.05, 0.25, 0.2) * k, Color = c, Material = Enum.Material.Neon }, CFrame.new(0, 0.1 * k, -0.5 * k))
	for _, legName in ipairs({ "LeftLowerLeg", "RightLowerLeg", "Left Leg", "Right Leg" }) do
		local leg = model:FindFirstChild(legName)
		if leg then
			deco(
				leg,
				{ Size = Vector3.new(leg.Size.X * 1.5, leg.Size.Y * 0.8, leg.Size.Z * 1.5), Color = c, Material = Enum.Material.Neon },
				CFrame.new(0, -leg.Size.Y * 0.1, 0)
			)
		end
	end
	for _, handName in ipairs({ "LeftHand", "RightHand", "Left Arm", "Right Arm" }) do
		local hand = model:FindFirstChild(handName)
		if hand then
			deco(
				hand,
				{ Size = Vector3.new(0.15, 1.4, 0.15) * k, Color = Util.pick(colors), Material = Enum.Material.Neon },
				CFrame.new(0, -hand.Size.Y * 0.5, -0.2 * k)
			)
		end
	end
end

-- A guy in a homemade robot suit: cardboard box head with glowing eye
-- slits, dryer-duct arms, an antenna, and a control panel on his chest.
function LOOKS.Robot(model)
	local head = bodyPart(model, "Head")
	local torso = bodyPart(model, "UpperTorso", "Torso")
	local k = head.Size.Y
	local cardboard = Color3.fromRGB(190, 150, 100)
	deco(head, { Size = Vector3.new(1.7, 1.6, 1.7) * k, Color = cardboard, Material = Enum.Material.Cardboard }, CFrame.new(0, 0.15 * k, 0))
	for _, x in ipairs({ -0.35, 0.35 }) do
		deco(
			head,
			{ Size = Vector3.new(0.45, 0.15, 0.05) * k, Color = Color3.fromRGB(255, 60, 60), Material = Enum.Material.Neon },
			CFrame.new(x * k, 0.3 * k, -0.86 * k)
		)
	end
	deco(head, { Size = Vector3.new(0.8, 0.1, 0.05) * k, Color = Color3.fromRGB(40, 40, 40) }, CFrame.new(0, -0.2 * k, -0.86 * k))
	deco(head, { Size = Vector3.new(0.1, 0.9, 0.1) * k, Color = Color3.fromRGB(180, 180, 190), Material = Enum.Material.Metal }, CFrame.new(0, 1.35 * k, 0))
	deco(
		head,
		{ Shape = Enum.PartType.Ball, Size = Vector3.new(0.3, 0.3, 0.3) * k, Color = Color3.fromRGB(80, 200, 255), Material = Enum.Material.Neon },
		CFrame.new(0, 1.85 * k, 0)
	)
	-- cardboard body box + control panel
	deco(torso, { Size = torso.Size * Vector3.new(1.25, 1.1, 1.4), Color = cardboard, Material = Enum.Material.Cardboard }, CFrame.new())
	for i, c in ipairs({ Color3.fromRGB(255, 60, 60), Color3.fromRGB(60, 255, 120), Color3.fromRGB(255, 220, 60) }) do
		deco(torso, { Size = Vector3.new(0.22, 0.22, 0.05), Color = c, Material = Enum.Material.Neon }, CFrame.new((i - 2) * 0.35, 0.2, -torso.Size.Z * 0.72))
	end
	deco(torso, { Size = Vector3.new(0.9, 0.3, 0.05), Color = Color3.fromRGB(30, 30, 30) }, CFrame.new(0, -0.3, -torso.Size.Z * 0.72))
	-- dryer-duct arms (shiny silver tubes)
	for _, name in ipairs({ "LeftUpperArm", "LeftLowerArm", "RightUpperArm", "RightLowerArm", "Left Arm", "Right Arm" }) do
		local arm = model:FindFirstChild(name)
		if arm then
			deco(arm, {
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(arm.Size.Y * 0.95, arm.Size.X * 1.5, arm.Size.X * 1.5),
				Color = Color3.fromRGB(200, 200, 210),
				Material = Enum.Material.Foil,
			}, Util.UPRIGHT)
		end
	end
end

function LOOKS.MegaphoneGuy(model)
	local head = bodyPart(model, "Head")
	local k = head.Size.Y
	deco(head, { Size = Vector3.new(1.1, 0.4, 1.1) * k, Color = Color3.fromRGB(20, 20, 120) }, CFrame.new(0, 0.5 * k, 0))
	deco(head, { Size = Vector3.new(0.9, 0.1, 0.6) * k, Color = Color3.fromRGB(20, 20, 120) }, CFrame.new(0, 0.32 * k, 0.75 * k))
	local hand = bodyPart(model, "RightHand", "Right Arm")
	if hand then
		for i, d in ipairs({ 0.4, 0.8, 1.2 }) do
			deco(hand, {
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.45 * k, d * k, d * k),
				Color = i == 3 and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(240, 60, 40),
			}, CFrame.new(0, -0.3 * k, -(0.3 + i * 0.4) * k) * CFrame.Angles(0, math.rad(90), 0))
		end
	end
end

function LOOKS.Effigy(model)
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
			p.Material = Enum.Material.WoodPlanks
			p.Color = Color3.fromRGB(150, 105, 60)
		elseif p:IsA("Decal") then
			p.Transparency = 1
		elseif p:IsA("Accessory") or p:IsA("Clothing") then
			p:Destroy()
		end
	end
	local head = bodyPart(model, "Head")
	local k = head.Size.Y
	for _, x in ipairs({ -0.22, 0.22 }) do
		deco(
			head,
			{ Size = Vector3.new(0.2, 0.2, 0.1) * k, Color = Color3.fromRGB(255, 140, 20), Material = Enum.Material.Neon },
			CFrame.new(x * k, 0.1 * k, -0.5 * k)
		)
	end
	for _, name in ipairs({ "Head", "LeftHand", "RightHand", "Left Arm", "Right Arm" }) do
		local part = model:FindFirstChild(name)
		if part then
			local fire = Instance.new("Fire")
			fire.Size = 6
			fire.Heat = 12
			fire.Parent = part
		end
	end
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 150, 60)
	light.Range = 40
	light.Brightness = 2
	light.Parent = head
end

local COLORS = {
	Hippie = function()
		return {
			skin = Util.pick({ Color3.fromRGB(234, 184, 146), Color3.fromRGB(160, 110, 80), Color3.fromRGB(110, 70, 50) }),
			shirt = Util.pick({ Color3.fromRGB(255, 140, 40), Color3.fromRGB(90, 200, 120), Color3.fromRGB(240, 90, 160) }),
			pants = Color3.fromRGB(120, 90, 60),
		}
	end,
	Raver = function()
		return {
			skin = Util.pick({ Color3.fromRGB(234, 184, 146), Color3.fromRGB(160, 110, 80), Color3.fromRGB(90, 60, 45) }),
			shirt = Color3.fromRGB(25, 25, 30),
			pants = Color3.fromRGB(25, 25, 30),
		}
	end,
	Robot = function()
		return { skin = Color3.fromRGB(200, 200, 210), shirt = Color3.fromRGB(190, 150, 100), pants = Color3.fromRGB(110, 110, 120) }
	end,
	MegaphoneGuy = function()
		return { skin = Color3.fromRGB(234, 184, 146), shirt = Color3.fromRGB(220, 40, 40), pants = Color3.fromRGB(190, 170, 120) }
	end,
	Effigy = function()
		return { skin = Color3.fromRGB(150, 105, 60), shirt = Color3.fromRGB(150, 105, 60), pants = Color3.fromRGB(150, 105, 60) }
	end,
}

----------------------------------------------------------------------
-- Spawning
----------------------------------------------------------------------
local function spawnEnemy(enemyType, pos, group)
	-- Each enemy gets its own copy of its stats, tuned by its spawn group.
	local cfg = table.clone(Config.Enemies[enemyType])
	if group then
		cfg.health = math.floor(cfg.health * (group.hp or 1))
		cfg.damage = math.max(1, math.floor(cfg.damage * (group.dmg or 1) + 0.5))
		cfg.aggro = group.aggro or cfg.aggro
	end
	local colors = COLORS[enemyType]()
	local model, hum, root = Util.makeNPC({
		name = enemyType,
		displayName = cfg.display,
		skin = colors.skin,
		shirt = colors.shirt,
		pants = colors.pants,
		cframe = CFrame.new(pos + Vector3.new(0, 4 * (cfg.scale or 1), 0)) * CFrame.Angles(0, math.random() * 6.28, 0),
		scale = cfg.scale,
		health = cfg.health,
		speed = cfg.speed,
		parent = folder,
	})
	LOOKS[enemyType](model)
	if cfg.boss then
		model:SetAttribute("Boss", true)
		model:SetAttribute("BossName", cfg.display)
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	model:SetAttribute("EnemyType", enemyType)

	local e = {
		model = model,
		type = enemyType,
		cfg = cfg,
		hum = hum,
		root = root,
		home = pos,
		radius = group and group.radius or 20,
		group = group,
		lastAttack = 0,
		lastSpecial = os.clock(),
		lastSummon = os.clock(),
		damagers = {},
		wanderAt = 0,
	}
	active[model] = e

	hum.Died:Connect(function()
		Enemies._onDeath(e)
	end)
	return e
end

local function spawnFromGroup(group)
	local pos = Util.randomPointIn(group.center, group.radius)
	spawnEnemy(group.type, pos, group)
end

local function spawnBoss(enemyType)
	local home = enemyType == "MegaphoneGuy" and Config.Points.Megaphone or Config.Points.Effigy
	local e = spawnEnemy(enemyType, home, nil)
	e.radius = 10
	return e
end

function Enemies._onDeath(e)
	if e.dead then
		return
	end
	e.dead = true
	active[e.model] = nil
	releaseSlot(e)

	local t = os.clock()
	local winners = {}
	for player, at in pairs(e.damagers) do
		if player.Parent and t - at < 25 then
			table.insert(winners, player)
		end
	end
	for _, player in ipairs(winners) do
		PlayerData.addXP(player, e.cfg.xp)
		local got = PlayerData.addCoins(player, e.cfg.coins, true)
		Remotes.DamageNumber:FireClient(player, e.root.Position + Vector3.new(0, 3, 0), "+" .. got .. " coins", "coins")
	end
	if e.cfg.boss then
		for _, player in ipairs(winners) do
			PlayerData.notify(player, e.cfg.display .. " DEFEATED!", "boss")
		end
		Util.say(e.model, e.type == "Effigy" and "*crackle* ...the show... must... go on..." or "NOOO my BATTERIES!!", 3)
	end
	Enemies.Defeated:Fire(e.type, winners)

	Debris:AddItem(e.model, 3)
	local delay = e.cfg.respawn or Config.EnemyRespawn
	task.delay(delay, function()
		if e.group then
			spawnFromGroup(e.group)
		elseif e.cfg.boss then
			spawnBoss(e.type)
		end
	end)
end

----------------------------------------------------------------------
-- Damage (from players and companions)
----------------------------------------------------------------------
function Enemies.damage(model, amount, byPlayer, fromPos)
	local e = active[model]
	if not e or e.dead then
		return false
	end
	amount = math.floor(amount + 0.5)
	if byPlayer then
		e.damagers[byPlayer] = os.clock()
		Remotes.DamageNumber:FireClient(byPlayer, e.root.Position + Vector3.new(0, 2 * (e.cfg.scale or 1), 0), tostring(amount), "hit")
	end
	if fromPos and not e.cfg.boss then
		local dir = e.root.Position - fromPos
		dir = Vector3.new(dir.X, 0, dir.Z)
		if dir.Magnitude > 0.1 then
			e.root.AssemblyLinearVelocity = dir.Unit * 35 + Vector3.new(0, 18, 0)
		end
	end
	e.hum:TakeDamage(amount)
	return true
end

-- Swing hit-test: enemies in a cone in front of `cf`.
-- Returns how many were hit, plus the list of models hit.
function Enemies.hitInArc(player, cf, range, amount)
	local hits = 0
	local list = {}
	local fwd = cf.LookVector
	for model, e in pairs(active) do
		if not e.dead and e.root.Parent then
			local offset = e.root.Position - cf.Position
			local flat = Vector3.new(offset.X, 0, offset.Z)
			local reach = range + 1.5 * (e.cfg.scale or 1)
			if flat.Magnitude <= reach and math.abs(offset.Y) < 8 * (e.cfg.scale or 1) then
				local dot = flat.Magnitude > 0.01 and fwd:Dot(flat.Unit) or 1
				if dot > 0.15 or flat.Magnitude < 4 then
					Enemies.damage(model, amount, player, cf.Position)
					hits += 1
					table.insert(list, model)
				end
			end
		end
	end
	return hits, list
end

-- Freeze an enemy in a blue electric cage (LED Flow Staff zap).
-- Bosses only lock up for a moment.
function Enemies.stun(model, seconds, byPlayer)
	local e = active[model]
	if not e or e.dead or e.hum.Health <= 0 then
		return false
	end
	if e.cfg.boss then
		seconds = math.min(seconds, Config.FlowStaff.bossStunSeconds)
	end
	local now = os.clock()
	if (e.stunnedUntil or 0) <= now then
		e.speedBeforeStun = e.hum.WalkSpeed
	end
	e.stunnedUntil = math.max(e.stunnedUntil or 0, now + seconds)
	e.hum.WalkSpeed = 0
	e.hum:MoveTo(e.root.Position)

	local scale = e.cfg.scale or 1
	local old = model:FindFirstChild("StaffZap")
	if old then
		old:Destroy()
	end
	local cage = Util.part({
		Name = "StaffZap",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(7, 7, 7) * scale,
		CFrame = e.root.CFrame,
		Material = Enum.Material.ForceField,
		Color = Color3.fromRGB(60, 160, 255),
		Transparency = 0.1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Massless = true,
		Anchored = false,
		Parent = model,
	})
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = e.root
	weld.Part1 = cage
	weld.Parent = cage
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(80, 180, 255)
	light.Brightness = 3
	light.Range = 14
	light.Parent = cage
	Debris:AddItem(cage, seconds)
	Util.sound(e.root, "rbxasset://sounds/electronicpingshort.wav", 0.6, 0.8)

	if byPlayer then
		Remotes.DamageNumber:FireClient(byPlayer, e.root.Position + Vector3.new(0, 4 * scale, 0), "ZAPPED!", "zap")
	end
	task.delay(seconds, function()
		if active[model] and not e.dead and os.clock() >= (e.stunnedUntil or 0) and e.hum.WalkSpeed == 0 then
			e.hum.WalkSpeed = e.speedBeforeStun or e.cfg.speed
		end
	end)
	return true
end

-- Everything within `radius` (used by the Bass Cannon).
function Enemies.blast(player, pos, radius, amount)
	local hits = 0
	for model, e in pairs(active) do
		if not e.dead and (e.root.Position - pos).Magnitude <= radius + 2 * (e.cfg.scale or 1) then
			Enemies.damage(model, amount, player, pos)
			hits += 1
		end
	end
	return hits
end

function Enemies.nearest(pos, radius)
	local best, bestDist = nil, radius
	for model, e in pairs(active) do
		if not e.dead then
			local d = (e.root.Position - pos).Magnitude
			if d < bestDist then
				best, bestDist = model, d
			end
		end
	end
	return best, bestDist
end

----------------------------------------------------------------------
-- AI
----------------------------------------------------------------------
local LINES = {
	Hippie = { "Feel the RHYTHM, man!", "Join the circle, dude!", "Bongo vibes incoming!", "Peace, love, and PERCUSSION!" },
	Raver = { "PLUR, BRO!!", "You're blocking my vibe!", "UNTZ UNTZ UNTZ", "Get outta my glow zone!" },
	Robot = { "BEEP. BOOP. I AM A REAL ROBOT.", "DO NOT LOOK AT MY TAPE.", "INITIATING... DANCE MODE.", "MY MOM MADE THIS SUIT." },
	MegaphoneGuy = { "ATTENTION FESTIVAL GOERS!!", "THIS CAMPSITE IS RESERVED!!", "NOBODY LEAVES MY ZONE!!", "CAN EVERYONE HEAR ME?!" },
	Effigy = { "THE MAIN STAGE IS MINE...", "YOU... WILL... MISS... THE... SHOW...", "*ominous crackling*" },
}

local function maybeSay(e, chance)
	if math.random() < (chance or 0.25) then
		Util.say(e.model, Util.pick(LINES[e.type]), 2.5)
	end
end

local function nearestTarget(e)
	local aggro = e.cfg.aggro or 55
	local best, bestDist = nil, math.huge
	for _, t in ipairs(Util.playersNear(e.root.Position, aggro)) do
		if not Enemies.isSafe(t.root.Position) and t.dist < bestDist then
			best, bestDist = t, t.dist
		end
	end
	return best
end

local function face(e, target)
	local p = e.root.Position
	local tp = target.root.Position
	e.root.CFrame = CFrame.lookAt(p, Vector3.new(tp.X, p.Y, tp.Z))
end

local function meleeTick(e, target, now)
	e.hum:MoveTo(target.root.Position)
	local reach = e.cfg.range + 1.5 * (e.cfg.scale or 1)
	if target.dist <= reach and now - e.lastAttack >= e.cfg.cooldown then
		e.lastAttack = now
		local dir = (target.root.Position - e.root.Position)
		dir = Vector3.new(dir.X, 0, dir.Z)
		local knock = dir.Magnitude > 0.1 and dir.Unit * Config.Knockback.hit or nil
		hurtPlayer(target, e.cfg.damage, knock, e)
		Util.sound(e.root, "rbxasset://sounds/swordslash.wav", 0.5)
		maybeSay(e, 0.15)
	end
end

local BEHAVIOR = {}

BEHAVIOR.melee = meleeTick

-- Hippies keep their distance and stun you with bongo shockwaves.
function BEHAVIOR.bongo(e, target, now)
	if target.dist > 14 then
		e.hum:MoveTo(target.root.Position)
	elseif target.dist < 8 then
		local away = e.root.Position + (e.root.Position - target.root.Position).Unit * 10
		e.hum:MoveTo(away)
	else
		e.hum:MoveTo(e.root.Position)
		face(e, target)
	end
	if target.dist <= e.cfg.range and now - e.lastAttack >= e.cfg.cooldown then
		e.lastAttack = now
		Util.ring(e.root.Position - Vector3.new(0, 2.5, 0), Color3.fromRGB(255, 170, 60), e.cfg.range * 2, 0.6)
		Util.sound(e.root, "rbxasset://sounds/electronicpingshort.wav", 0.6)
		maybeSay(e, 0.2)
		for _, t in ipairs(Util.playersNear(e.root.Position, e.cfg.range)) do
			if not Enemies.isSafe(t.root.Position) then
				hurtPlayer(t, e.cfg.damage, nil, e)
				if Effects.stun(t.player, 1.2) then
					Remotes.Notify:FireClient(t.player, "Bongo'd! Stunned!", "bad")
				end
			end
		end
	end
end

-- Cardboard Bots zap you in an electric cage (then bonk you while you're stuck).
function BEHAVIOR.zap(e, target, now)
	e.hum:MoveTo(target.root.Position)
	if target.dist <= e.cfg.range and now - e.lastAttack >= e.cfg.cooldown and not Enemies.isSafe(target.root.Position) then
		e.lastAttack = now
		if not Effects.stun(target.player, 2.5) then
			return
		end
		Util.say(e.model, "*ZZZAP* SYSTEMS JAMMED!", 2.5)
		Remotes.Notify:FireClient(target.player, "ZAPPED! You're stuck in an electric cage!", "bad")
		local box = Instance.new("Model")
		box.Name = "ZapCage"
		local c = target.root.Position
		for _, side in ipairs({
			{ Vector3.new(0, 0, 3), Vector3.new(6, 7, 0.2) },
			{ Vector3.new(0, 0, -3), Vector3.new(6, 7, 0.2) },
			{ Vector3.new(3, 0, 0), Vector3.new(0.2, 7, 6) },
			{ Vector3.new(-3, 0, 0), Vector3.new(0.2, 7, 6) },
			{ Vector3.new(0, 3.5, 0), Vector3.new(6, 0.2, 6) },
		}) do
			Util.part({
				Size = side[2],
				CFrame = CFrame.new(c + side[1]),
				Material = Enum.Material.ForceField,
				Transparency = 0.2,
				Color = Color3.fromRGB(80, 200, 255),
				CanCollide = false,
				CanQuery = false,
				CanTouch = false,
				Parent = box,
			})
		end
		box.Parent = workspace
		Debris:AddItem(box, 2.5)
	elseif target.dist <= 5 and now - e.lastSpecial >= 1.4 then
		e.lastSpecial = now
		hurtPlayer(target, e.cfg.damage, nil, e)
	end
end

-- Boss: Megaphone Guy. Melee, SCREAM shockwave, and calls in raver backup.
local function countAdds(e)
	local n = 0
	for _, other in pairs(active) do
		if other.summoner == e and not other.dead then
			n += 1
		end
	end
	return n
end

function BEHAVIOR.megaphone(e, target, now)
	meleeTick(e, target, now)
	if now - e.lastSpecial >= 7 then
		e.lastSpecial = now
		Util.say(e.model, "LISTEN UP!!!!", 2)
		task.delay(0.8, function()
			if e.dead then
				return
			end
			Util.ring(e.root.Position - Vector3.new(0, 3, 0), Color3.fromRGB(255, 60, 60), 60, 0.5)
			Util.sound(e.root, "rbxasset://sounds/electronicpingshort.wav", 1)
			for _, t in ipairs(Util.playersNear(e.root.Position, 30)) do
				local dir = t.root.Position - e.root.Position
				dir = Vector3.new(dir.X, 0, dir.Z)
				local knock = (dir.Magnitude > 0.1 and dir.Unit or Vector3.new(0, 0, 1)) * Config.Knockback.bossShove
				hurtPlayer(t, 12, knock, e)
			end
		end)
	end
	if e.hum.Health < e.hum.MaxHealth * 0.6 and now - e.lastSummon >= 15 and countAdds(e) < 4 then
		e.lastSummon = now
		Util.say(e.model, "SECURITY!! I MEAN... RAVERS!!", 2.5)
		for _ = 1, 2 do
			-- No group + not a boss = these adds don't respawn.
			local add = spawnEnemy("Raver", Util.randomPointIn(e.root.Position, 12), nil)
			add.summoner = e
		end
	end
end

-- Boss: The Effigy. Ground slam + fire rain with warning circles.
function BEHAVIOR.effigy(e, target, now)
	meleeTick(e, target, now)
	local enraged = e.hum.Health < e.hum.MaxHealth * 0.5
	e.hum.WalkSpeed = enraged and e.cfg.speed * 1.5 or e.cfg.speed
	local every = enraged and 3.5 or 5.5
	if now - e.lastSpecial >= every then
		e.lastSpecial = now
		maybeSay(e, 0.6)
		for _, t in ipairs(Util.playersNear(e.root.Position, 90)) do
			local spot = t.root.Position - Vector3.new(0, 2.8, 0)
			local warn = Util.cylinder({
				Color = Color3.fromRGB(255, 80, 20),
				Material = Enum.Material.Neon,
				Transparency = 0.5,
				CanCollide = false,
				CanQuery = false,
				CanTouch = false,
				Parent = workspace,
			}, 0.2, 16, CFrame.new(spot))
			Debris:AddItem(warn, 1.4)
			task.delay(1.3, function()
				Util.ring(spot, Color3.fromRGB(255, 120, 20), 22, 0.4)
				local boom = Instance.new("Explosion")
				boom.Position = spot
				boom.BlastRadius = 0
				boom.BlastPressure = 0
				boom.DestroyJointRadiusPercent = 0
				boom.Parent = workspace
				for _, hit in ipairs(Util.playersNear(spot, 8)) do
					hurtPlayer(hit, 20, Vector3.new(0, Config.Knockback.slamPop, 0), e)
				end
			end)
		end
	end
end

local function wander(e, now)
	if (e.root.Position - e.home).Magnitude > e.radius + 25 then
		e.hum:MoveTo(e.home)
		return
	end
	if now >= e.wanderAt then
		e.wanderAt = now + 3 + math.random() * 5
		if math.random() < 0.6 then
			e.hum:MoveTo(Util.randomPointIn(e.home, e.radius))
		end
	end
end

----------------------------------------------------------------------
-- Attack slots: only a couple of enemies fight you at once. The rest
-- circle at a distance until a slot opens (bosses don't need a slot).
----------------------------------------------------------------------
-- (slots + releaseSlot are declared near the top of the file)

local function trySlot(e, player)
	if e.cfg.boss then
		return true
	end
	if e.slotFor == player then
		return true
	end
	releaseSlot(e)
	local set = slots[player]
	if not set then
		set = {}
		slots[player] = set
	end
	local count = 0
	for other in pairs(set) do
		if other.dead or not other.model.Parent then
			set[other] = nil
		else
			count += 1
		end
	end
	if count < Config.MaxAttackersPerPlayer then
		set[e] = true
		e.slotFor = player
		return true
	end
	return false
end

-- Wait your turn: hover in a ring around the target, facing them.
local function waitTurn(e, target)
	local offset = e.root.Position - target.root.Position
	offset = Vector3.new(offset.X, 0, offset.Z)
	if offset.Magnitude < 0.1 then
		offset = Vector3.new(1, 0, 0)
	end
	local want = 14
	if math.abs(offset.Magnitude - want) > 3 then
		e.hum:MoveTo(target.root.Position + offset.Unit * want)
	else
		e.hum:MoveTo(e.root.Position)
		face(e, target)
	end
end

Players.PlayerRemoving:Connect(function(player)
	slots[player] = nil
end)

local accumulator = 0
RunService.Heartbeat:Connect(function(dt)
	accumulator += dt
	if accumulator < 0.15 then
		return
	end
	accumulator = 0
	local now = os.clock()
	for _, e in pairs(active) do
		if not e.dead and e.root.Parent and e.hum.Health > 0 then
			local leash = e.cfg.boss and 70 or 120
			if (e.root.Position - e.home).Magnitude > leash then
				e.returning = true
			end
			if (e.stunnedUntil or 0) > now then
				-- Zapped: frozen, does nothing.
				e.hum:MoveTo(e.root.Position)
			elseif e.returning then
				releaseSlot(e)
				e.hum:MoveTo(e.home)
				if (e.root.Position - e.home).Magnitude < 15 then
					e.returning = false
					e.hum.Health = math.min(e.hum.MaxHealth, e.hum.Health + e.hum.MaxHealth * 0.25)
				end
			else
				local target = nearestTarget(e)
				if target and trySlot(e, target.player) then
					BEHAVIOR[e.cfg.attack](e, target, now)
				elseif target then
					waitTurn(e, target)
				else
					releaseSlot(e)
					wander(e, now)
				end
			end
		end
	end
end)

function Enemies.start()
	for _, group in ipairs(Config.EnemySpawns) do
		for _ = 1, group.count do
			spawnFromGroup(group)
			task.wait()
		end
	end
	spawnBoss("MegaphoneGuy")
	spawnBoss("Effigy")
end

return Enemies
