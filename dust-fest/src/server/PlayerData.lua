-- Saves and loads player progress (level, XP, coins, skins, story progress)
-- and tells the client about it.
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(script.Parent.Remotes)
local Effects = require(script.Parent.Effects)

local PlayerData = {}

local store
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore("DustFest_v1")
	end)
	if ok then
		store = result
	end
end

local profiles = {}

-- Fired as (player, flagName) when a story flag turns on.
PlayerData.FlagChanged = Instance.new("BindableEvent")
PlayerData.LeveledUp = Instance.new("BindableEvent")

local function defaults()
	return {
		level = 1,
		xp = 0,
		coins = 0,
		owned = { Rookie = true },
		equipped = "Rookie",
		flags = {},
		completions = 0,
		items = {},
	}
end

local function reconcile(data)
	local d = defaults()
	if type(data) ~= "table" then
		return d
	end
	for k, v in pairs(d) do
		if data[k] == nil then
			data[k] = v
		end
	end
	return data
end

function PlayerData.get(player)
	return profiles[player]
end

-- Does the player own a game pass (by numeric ID)?
function PlayerData.ownsPass(player, passId)
	local profile = profiles[player]
	if not passId or passId == 0 then
		return false
	end
	if profile and profile.passes[passId] ~= nil then
		return profile.passes[passId]
	end
	local ok, owns = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId)
	end)
	owns = ok and owns or false
	if profile then
		profile.passes[passId] = owns
	end
	return owns
end

function PlayerData.setPassOwned(player, passId)
	local profile = profiles[player]
	if profile then
		profile.passes[passId] = true
	end
end

-- Owns a pass by name ("VIP", "DoubleXP"). Passes "bought" while testing
-- in Studio (before the real ID is set) count for that session only.
function PlayerData.hasPass(player, name)
	local profile = profiles[player]
	if profile and profile.studioPasses[name] then
		return true
	end
	return PlayerData.ownsPass(player, Config.GamePasses[name])
end

function PlayerData.grantStudioPass(player, name)
	local profile = profiles[player]
	if profile and RunService:IsStudio() then
		profile.studioPasses[name] = true
	end
end

function PlayerData.isVIP(player)
	return PlayerData.hasPass(player, "VIP")
end

function PlayerData.ownsSkin(player, skinId)
	local profile = profiles[player]
	if not profile then
		return false
	end
	if profile.data.owned[skinId] then
		return true
	end
	for _, skin in ipairs(Config.Skins) do
		if skin.id == skinId and skin.gamePass ~= nil and skin.gamePass ~= 0 then
			return PlayerData.ownsPass(player, skin.gamePass)
		end
	end
	return false
end

function PlayerData.snapshot(player)
	local profile = profiles[player]
	if not profile then
		return nil
	end
	local d = profile.data
	local owned = {}
	for _, skin in ipairs(Config.Skins) do
		owned[skin.id] = PlayerData.ownsSkin(player, skin.id)
	end
	return {
		level = d.level,
		xp = d.xp,
		xpNext = Config.xpToNext(d.level),
		coins = d.coins,
		owned = owned,
		items = d.items,
		equipped = d.equipped,
		flags = d.flags,
		completions = d.completions,
		vip = PlayerData.isVIP(player),
		doubleXP = PlayerData.hasPass(player, "DoubleXP"),
		flowStaff = PlayerData.hasPass(player, "FlowStaff"),
	}
end

function PlayerData.push(player)
	local snap = PlayerData.snapshot(player)
	if snap then
		Remotes.State:FireClient(player, snap)
	end
end

function PlayerData.notify(player, text, kind)
	Remotes.Notify:FireClient(player, text, kind or "info")
end

function PlayerData.maxHealthFor(player)
	local profile = profiles[player]
	local level = profile and profile.data.level or 1
	return Config.Player.BaseHealth + (level - 1) * Config.Player.HealthPerLevel
end

function PlayerData.damageFor(player)
	local profile = profiles[player]
	local level = profile and profile.data.level or 1
	return Config.Player.BaseDamage + (level - 1) * Config.Player.DamagePerLevel
end

function PlayerData.applyStats(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		local max = PlayerData.maxHealthFor(player)
		local ratio = hum.MaxHealth > 0 and hum.Health / hum.MaxHealth or 1
		hum.MaxHealth = max
		hum.Health = math.max(1, max * ratio)
	end
	local profile = profiles[player]
	if profile then
		player:SetAttribute("Level", profile.data.level)
	end
end

function PlayerData.addXP(player, amount)
	local profile = profiles[player]
	if not profile then
		return
	end
	local d = profile.data
	if PlayerData.hasPass(player, "DoubleXP") then
		amount *= 2
	end
	d.xp += amount
	local leveled = false
	while d.level < Config.MaxLevel and d.xp >= Config.xpToNext(d.level) do
		d.xp -= Config.xpToNext(d.level)
		d.level += 1
		leveled = true
	end
	if leveled then
		PlayerData.applyStats(player)
		-- level up = full heal
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.Health = hum.MaxHealth
		end
		PlayerData.notify(player, "LEVEL UP! You're level " .. d.level, "level")
		PlayerData.LeveledUp:Fire(player, d.level)
	end
	PlayerData.push(player)
end

-- `earned` = true for coins from gameplay (VIP bonus applies), false for purchases.
function PlayerData.addCoins(player, amount, earned)
	local profile = profiles[player]
	if not profile then
		return 0
	end
	if earned then
		local mult = Effects.coinMult(player)
		if PlayerData.isVIP(player) then
			mult *= Config.Player.VIPCoinBonus
		end
		amount = math.max(1, math.floor(amount * mult + 0.5))
	end
	profile.data.coins += amount
	PlayerData.push(player)
	return amount
end

function PlayerData.spendCoins(player, amount)
	local profile = profiles[player]
	if not profile or profile.data.coins < amount then
		return false
	end
	profile.data.coins -= amount
	PlayerData.push(player)
	return true
end

function PlayerData.hasFlag(player, flag)
	local profile = profiles[player]
	return profile ~= nil and profile.data.flags[flag] == true
end

function PlayerData.setFlag(player, flag, value)
	local profile = profiles[player]
	if not profile then
		return
	end
	if value == nil then
		value = true
	end
	local was = profile.data.flags[flag] == true
	profile.data.flags[flag] = value or nil
	PlayerData.push(player)
	if value and not was then
		PlayerData.FlagChanged:Fire(player, flag)
	end
end

function PlayerData.resetRun(player)
	local profile = profiles[player]
	if profile then
		profile.data.flags = {}
		PlayerData.push(player)
	end
end

function PlayerData.save(player)
	local profile = profiles[player]
	if not profile or not profile.canSave or not store then
		return
	end
	local ok, err = pcall(function()
		store:SetAsync("p_" .. player.UserId, profile.data)
	end)
	if not ok then
		warn("[DustFest] Save failed for", player.Name, err)
	end
end

function PlayerData.load(player)
	local data
	local canSave = false
	if store then
		for _ = 1, 3 do
			local ok, result = pcall(function()
				return store:GetAsync("p_" .. player.UserId)
			end)
			if ok then
				data = result
				canSave = true
				break
			end
			task.wait(1)
		end
	end
	if not canSave then
		-- Usually means Studio without "Enable Studio Access to API Services".
		-- Progress still works this session, it just won't be saved (so nothing gets overwritten).
		warn("[DustFest] Couldn't load saved data for", player.Name, "- progress won't save this session.")
	end
	profiles[player] = {
		data = reconcile(data),
		canSave = canSave,
		passes = {},
		studioPasses = {},
	}
	player:SetAttribute("Level", profiles[player].data.level)
	player:SetAttribute("VIP", PlayerData.isVIP(player))
	return profiles[player]
end

function PlayerData.unload(player)
	PlayerData.save(player)
	profiles[player] = nil
end

-- Autosave every 2 minutes, and on shutdown.
task.spawn(function()
	while true do
		task.wait(120)
		for _, player in ipairs(Players:GetPlayers()) do
			task.spawn(PlayerData.save, player)
		end
	end
end)

game:BindToClose(function()
	local pending = 0
	for _, player in ipairs(Players:GetPlayers()) do
		pending += 1
		task.spawn(function()
			PlayerData.save(player)
			pending -= 1
		end)
	end
	local start = os.clock()
	while pending > 0 and os.clock() - start < 25 do
		task.wait(0.2)
	end
end)

return PlayerData
