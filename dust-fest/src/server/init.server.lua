-- DUST FEST server entry point. Builds the world and wires every system together.
local Players = game:GetService("Players")

local Remotes = require(script.Remotes) -- create remotes first so clients can find them
local PlayerData = require(script.PlayerData)
local MapBuilder = require(script.MapBuilder)
local Enemies = require(script.Enemies)
local Combat = require(script.Combat)
local Clingers = require(script.Clingers)
local PowerUps = require(script.PowerUps)
local Companions = require(script.Companions)
local Skins = require(script.Skins)
local Shop = require(script.Shop)
local Festival = require(script.Festival)
local World = require(script.World)
local EMS = require(script.EMS)
local Market = require(script.Market)
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

local _ = Remotes

Players.RespawnTime = 6

MapBuilder.build()
Companions.start()
PowerUps.start()
World.start()
Market.start()
task.spawn(Enemies.start)
task.spawn(Clingers.start)

PowerUps.Clingers = Clingers
Combat.Swung.Event:Connect(Clingers.onSwing)
Shop.Revive = Festival.revive
Shop.PassGranted.Event:Connect(Combat.onPassGranted)

-- Story progress from boss kills
Enemies.Defeated.Event:Connect(function(enemyType, winners)
	for _, player in ipairs(winners) do
		if enemyType == "MegaphoneGuy" and not PlayerData.hasFlag(player, "beatMegaphone") then
			PlayerData.setFlag(player, "beatMegaphone")
			PlayerData.notify(player, "Megaphone Guy is down! Go grab " .. Config.CousinName .. " at Lost & Found!", "good")
		elseif enemyType == "Effigy" and not PlayerData.hasFlag(player, "beatEffigy") then
			PlayerData.setFlag(player, "beatEffigy")
			PlayerData.notify(player, "THE EFFIGY HAS FALLEN! Get to the dance floor!", "good")
		end
	end
end)

-- Overhead name tag: level + VIP badge
local function updateTag(player, char)
	local head = char and char:FindFirstChild("Head")
	if not head then
		return
	end
	local tag = head:FindFirstChild("LevelTag")
	if not tag then
		tag = Instance.new("BillboardGui")
		tag.Name = "LevelTag"
		tag.Size = UDim2.fromOffset(120, 24)
		tag.StudsOffset = Vector3.new(0, 2.6, 0)
		tag.MaxDistance = 70
		tag.LightInfluence = 0
		local label = Instance.new("TextLabel")
		label.Name = "Text"
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.GothamBlack
		label.TextScaled = true
		label.TextStrokeTransparency = 0.3
		label.Parent = tag
		tag.Parent = head
	end
	local vip = player:GetAttribute("VIP")
	tag.Text.Text = (vip and "VIP | " or "") .. "Lv " .. tostring(player:GetAttribute("Level") or 1)
	tag.Text.TextColor3 = vip and Color3.fromRGB(255, 215, 0) or Color3.new(1, 1, 1)
end

local function onCharacter(player, char)
	if not PlayerData.get(player) then
		return
	end
	local spawnCF = Festival.spawnCFrame(player)
	local hrp = char:WaitForChild("HumanoidRootPart", 10)
	local hum = char:WaitForChild("Humanoid", 10)
	if not hrp or not hum then
		return
	end
	while not char.Parent do
		task.wait()
	end
	if spawnCF then
		char:PivotTo(spawnCF)
	end
	PlayerData.applyStats(player)
	hum.Health = hum.MaxHealth
	Combat.equip(player)
	Festival.onCharacter(player, char)
	task.spawn(EMS.watch, player, char)
	Companions.sync(player)
	updateTag(player, char)

	-- Wait for their avatar to finish loading, then put the costume on.
	task.spawn(function()
		local t0 = os.clock()
		while not player:HasAppearanceLoaded() and os.clock() - t0 < 8 do
			task.wait(0.2)
		end
		if char.Parent and PlayerData.get(player) then
			Skins.apply(char, PlayerData.get(player).data.equipped)
		end
	end)
end

local function onPlayerAdded(player)
	PlayerData.load(player)
	if not player.Parent then
		return
	end
	Festival.onJoin(player)
	player.CharacterAdded:Connect(function(char)
		onCharacter(player, char)
	end)
	player:GetAttributeChangedSignal("Level"):Connect(function()
		updateTag(player, player.Character)
	end)
	player:GetAttributeChangedSignal("VIP"):Connect(function()
		updateTag(player, player.Character)
	end)
	if player.Character then
		task.spawn(onCharacter, player, player.Character)
	end
	PlayerData.push(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	PlayerData.unload(player)
end)
