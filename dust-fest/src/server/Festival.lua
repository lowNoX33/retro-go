-- The run: festival clock, checkpoints, deaths/revives, and the big finish
-- (the headliner show + your timing score).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local PlayerData = require(script.Parent.PlayerData)
local Companions = require(script.Parent.Companions)
local Remotes = require(script.Parent.Remotes)
local Effects = require(script.Parent.Effects)

local Festival = {}

local inChill = {} -- [player] = bool, set by World
local reviveAt = {} -- [player] = CFrame
local deathAt = {} -- [player] = CFrame
local showing = {} -- [player] = true while their show plays

local function run(player)
	local profile = PlayerData.get(player)
	if not profile then
		return nil
	end
	local d = profile.data
	if type(d.run) ~= "table" then
		d.run = { started = false, minutes = 0, finished = false }
	end
	return d.run
end

function Festival.setChill(player, on)
	inChill[player] = on
end

local function rate(player)
	return (1 / Config.Clock.RealSecondsPerGameMinute) * (inChill[player] and Config.Clock.ChillTentMultiplier or 1) * Effects.clockMult(player)
end

local function pushClock(player)
	local r = run(player)
	if r then
		Remotes.Clock:FireClient(player, {
			started = r.started,
			finished = r.finished,
			minutes = r.minutes,
			rate = (r.started and not r.finished) and rate(player) or 0,
			chill = inChill[player] == true,
		})
	end
end

Remotes.StartRun.OnServerEvent:Connect(function(player)
	local r = run(player)
	if r and not r.started then
		r.started = true
		pushClock(player)
	end
end)

----------------------------------------------------------------------
-- Score
----------------------------------------------------------------------
local function grade(delta)
	local a = math.abs(delta)
	if a <= 5 then
		return "PERFECT TIMING!!"
	elseif a <= 15 then
		return delta < 0 and "Great! Got there right before the drop." or "Great! Just a little late."
	elseif a <= 45 then
		return delta < 0 and "A bit early. Some awkward standing around." or "A bit late. You missed the intro."
	elseif delta < 0 then
		return "WAY too early. You stood in an empty field for ages."
	end
	return "WAY too late. You missed the opener!"
end

local function fmtDuration(minutes)
	minutes = math.floor(math.abs(minutes) + 0.5)
	local h, m = math.floor(minutes / 60), minutes % 60
	if h > 0 then
		return string.format("%dh %02dm", h, m)
	end
	return m .. " min"
end

local function setLeaderstats(player)
	local profile = PlayerData.get(player)
	if not profile then
		return
	end
	local ls = player:FindFirstChild("leaderstats")
	if not ls then
		ls = Instance.new("Folder")
		ls.Name = "leaderstats"
		local lvl = Instance.new("IntValue")
		lvl.Name = "Level"
		lvl.Parent = ls
		local best = Instance.new("IntValue")
		best.Name = "Best Score"
		best.Parent = ls
		ls.Parent = player
	end
	ls.Level.Value = profile.data.level
	ls["Best Score"].Value = profile.data.bestScore or 0
end
Festival.setLeaderstats = setLeaderstats
PlayerData.LeveledUp.Event:Connect(setLeaderstats)

function Festival.readyForShow(player)
	return PlayerData.hasFlag(player, "hasBoo") and PlayerData.hasFlag(player, "hasCousin") and PlayerData.hasFlag(player, "beatEffigy")
end

local function startShow(player)
	local r = run(player)
	if not r or r.finished or showing[player] then
		return
	end
	showing[player] = true
	r.finished = true
	local profile = PlayerData.get(player)
	local d = profile.data

	local arrival = Config.Clock.StartMinutes + r.minutes
	local delta = arrival - Config.Clock.ShowMinutes
	local score = math.max(Config.Clock.MinScore, math.floor(Config.Clock.MaxScore - math.abs(delta) * Config.Clock.PointsLostPerMinute))
	local firstTime = (d.completions or 0) == 0
	local coins = math.floor(score / 2) + (firstTime and 250 or 0)
	d.completions = (d.completions or 0) + 1
	local newBest = score > (d.bestScore or 0)
	if newBest then
		d.bestScore = score
	end
	coins = PlayerData.addCoins(player, coins, true)
	PlayerData.addXP(player, 150)
	setLeaderstats(player)
	PlayerData.save(player)
	pushClock(player)

	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if hrp then
		Companions.gather(player, hrp.CFrame)
	end
	Companions.dance(player)

	local timingNote
	if math.abs(delta) <= 5 then
		timingNote = "You walked in right as " .. Config.Headliner .. " dropped the first beat."
	elseif delta < 0 then
		timingNote = "You showed up " .. fmtDuration(delta) .. " early."
	else
		timingNote = "You showed up " .. fmtDuration(delta) .. " late."
	end

	Remotes.Show:FireClient(player, {
		headliner = Config.Headliner,
		arrival = arrival,
		delta = delta,
		grade = grade(delta),
		timingNote = timingNote,
		score = score,
		best = d.bestScore,
		newBest = newBest,
		coins = coins,
		completions = d.completions,
		firstTime = firstTime,
	})
	task.delay(10, function()
		showing[player] = nil
	end)
end

Remotes.Replay.OnServerEvent:Connect(function(player)
	local r = run(player)
	if not r or not r.finished then
		return
	end
	PlayerData.resetRun(player)
	PlayerData.get(player).data.run = { started = true, minutes = 0, finished = false }
	Companions.despawnAll(player)
	reviveAt[player] = nil
	player:LoadCharacter()
	pushClock(player)
	PlayerData.notify(player, "NEW RUN! It's 6:00 PM. Show starts at midnight.", "good")
end)

----------------------------------------------------------------------
-- Spawning, checkpoints, deaths, revives
----------------------------------------------------------------------
function Festival.spawnCFrame(player)
	if reviveAt[player] then
		local cf = reviveAt[player]
		reviveAt[player] = nil
		return cf, true
	end
	if PlayerData.hasFlag(player, "hasCousin") then
		return CFrame.new(Config.Points.Cousin + Vector3.new(15, 4, 10)), false
	elseif PlayerData.hasFlag(player, "beatMegaphone") or PlayerData.hasFlag(player, "hasBoo") then
		return CFrame.new(Config.Points.CampCheckpoint), false
	end
	return nil, false
end

function Festival.onCharacter(player, char)
	local hum = char:WaitForChild("Humanoid", 10)
	if not hum then
		return
	end
	hum.Died:Connect(function()
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if hrp then
			deathAt[player] = hrp.CFrame
		end
		Remotes.Died:FireClient(player)
	end)
end

-- Revive purchase (or free Studio test): respawn where you went down.
function Festival.revive(player)
	local cf = deathAt[player]
	if not cf then
		return true
	end
	reviveAt[player] = cf + Vector3.new(0, 3, 0)
	player:LoadCharacter()
	PlayerData.notify(player, "REVIVED! Back in the action.", "good")
	return true
end

----------------------------------------------------------------------
-- Clock tick + "did you reach the dance floor?" check
----------------------------------------------------------------------
task.spawn(function()
	while true do
		task.wait(1)
		for _, player in ipairs(Players:GetPlayers()) do
			local r = run(player)
			if r and r.started and not r.finished then
				r.minutes += rate(player)
				pushClock(player)
				local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if hrp and Festival.readyForShow(player) then
					local p = hrp.Position
					local floor = Config.Points.DanceFloor
					if math.abs(p.X - floor.X) < 32 and math.abs(p.Z - floor.Z) < 26 then
						startShow(player)
					end
				end
			end
		end
	end
end)

function Festival.onJoin(player)
	run(player)
	setLeaderstats(player)
	pushClock(player)
end

Players.PlayerRemoving:Connect(function(player)
	inChill[player] = nil
	reviveAt[player] = nil
	deathAt[player] = nil
	showing[player] = nil
end)

return Festival
