-- The shop: coin skins, Robux skins (game passes), VIP, 2x XP, revives, coin packs.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local PlayerData = require(script.Parent.PlayerData)
local Skins = require(script.Parent.Skins)
local Remotes = require(script.Parent.Remotes)

local Shop = {}
Shop.Revive = nil -- function(player), set by init

local function skinById(id)
	for _, s in ipairs(Config.Skins) do
		if s.id == id then
			return s
		end
	end
	return nil
end

local function grantFree(player, what)
	PlayerData.notify(player, "(Studio test) " .. what .. " unlocked for free. Set the ID in Config to sell it for real.", "info")
end

local function onVIPChanged(player)
	player:SetAttribute("VIP", PlayerData.isVIP(player))
	PlayerData.push(player)
end

local ACTIONS = {}

-- Fires (player, passName) when a Game Pass is unlocked mid-game.
Shop.PassGranted = Instance.new("BindableEvent")

function ACTIONS.equip(player, id)
	if not skinById(id) then
		return false, "Unknown skin"
	end
	if not PlayerData.ownsSkin(player, id) then
		return false, "You don't own that yet"
	end
	PlayerData.get(player).data.equipped = id
	Skins.apply(player.Character, id)
	PlayerData.push(player)
	return true, "Equipped!"
end

function ACTIONS.buySkin(player, id)
	local skin = skinById(id)
	if not skin then
		return false, "Unknown skin"
	end
	if PlayerData.ownsSkin(player, id) then
		return ACTIONS.equip(player, id)
	end
	if skin.market and not Shop.nearVendor(player, skin.market) then
		return false, "Sold at " .. Config.Vendors[skin.market].name .. " in the Market!"
	end
	if skin.gamePass ~= nil then
		if skin.gamePass == 0 then
			if RunService:IsStudio() then
				PlayerData.get(player).data.owned[id] = true
				grantFree(player, skin.name)
				return ACTIONS.equip(player, id)
			end
			return false, "Coming soon!"
		end
		MarketplaceService:PromptGamePassPurchase(player, skin.gamePass)
		return true, "Opening purchase..."
	end
	if not PlayerData.spendCoins(player, skin.price) then
		return false, "Not enough coins"
	end
	PlayerData.get(player).data.owned[id] = true
	PlayerData.save(player)
	return ACTIONS.equip(player, id)
end

function ACTIONS.buyPass(player, name)
	local id = Config.GamePasses[name]
	if id == nil then
		return false, "Unknown pass"
	end
	if id == 0 then
		if RunService:IsStudio() then
			PlayerData.grantStudioPass(player, name)
			grantFree(player, name)
			onVIPChanged(player)
			Shop.PassGranted:Fire(player, name)
			return true, "Unlocked (Studio test)"
		end
		return false, "Coming soon!"
	end
	if PlayerData.hasPass(player, name) then
		return false, "You already own this!"
	end
	MarketplaceService:PromptGamePassPurchase(player, id)
	return true, "Opening purchase..."
end

function ACTIONS.buyProduct(player, name)
	local id = Config.DevProducts[name]
	if id == nil then
		return false, "Unknown product"
	end
	if id == 0 then
		if RunService:IsStudio() then
			grantFree(player, name)
			Shop.grantProduct(player, name)
			return true, "Granted (Studio test)"
		end
		return false, "Coming soon!"
	end
	MarketplaceService:PromptProductPurchase(player, id)
	return true, "Opening purchase..."
end

function Shop.grantProduct(player, name)
	if name == "CoinPack" then
		PlayerData.addCoins(player, Config.CoinPackAmount, false)
		PlayerData.save(player)
		PlayerData.notify(player, "+" .. Config.CoinPackAmount .. " coins! Thanks for the support!", "coins")
		return true
	elseif name == "Revive" then
		if Shop.Revive then
			return Shop.Revive(player)
		end
	end
	return false
end

-- Is the player standing at this market stall?
function Shop.nearVendor(player, vendorId)
	local vendor = Config.Vendors[vendorId]
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return vendor ~= nil and hrp ~= nil and (hrp.Position - vendor.pos).Magnitude < 28
end

-- Buy a carryable item. Must be at a stall that sells it.
function ACTIONS.buyItem(player, id)
	local item = Config.Items[id]
	if not item then
		return false, "Unknown item"
	end
	local soldHere = false
	for vendorId, vendor in pairs(Config.Vendors) do
		if table.find(vendor.items, id) and Shop.nearVendor(player, vendorId) then
			soldHere = true
		end
	end
	if not soldHere then
		return false, "Walk up to the stall to buy that!"
	end
	local items = PlayerData.get(player).data.items
	if (items[id] or 0) >= item.max then
		return false, "Your pockets are full of those!"
	end
	if not PlayerData.spendCoins(player, item.price) then
		return false, "Not enough coins"
	end
	items[id] = (items[id] or 0) + 1
	PlayerData.push(player)
	return true, "Bought " .. item.name .. "! Press " .. item.key .. " to use it."
end

-- Other modules (like the fortune teller) can add their own shop actions.
function Shop.register(name, fn)
	ACTIONS[name] = fn
end

Remotes.ShopAction.OnServerInvoke = function(player, action, arg)
	if type(action) ~= "string" or type(arg) ~= "string" then
		return false, "Bad request"
	end
	local fn = ACTIONS[action]
	if not fn or not PlayerData.get(player) then
		return false, "Bad request"
	end
	local ok, success, message, extra = pcall(fn, player, arg)
	if not ok then
		warn("[DustFest] Shop error:", success)
		return false, "Something went wrong"
	end
	return success, message, extra
end

Remotes.RequestRevive.OnServerEvent:Connect(function(player)
	ACTIONS.buyProduct(player, "Revive")
end)

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	if not purchased then
		return
	end
	PlayerData.setPassOwned(player, passId)
	if passId == Config.GamePasses.VIP then
		PlayerData.notify(player, "Welcome to VIP! The VIP Lounge is open to you.", "good")
		onVIPChanged(player)
	elseif passId == Config.GamePasses.DoubleXP then
		PlayerData.notify(player, "2x XP activated forever!", "good")
	elseif passId == Config.GamePasses.FlowStaff then
		PlayerData.notify(player, "LED Flow Staff unlocked! Check your hotbar.", "good")
	end
	for name, id in pairs(Config.GamePasses) do
		if id == passId then
			Shop.PassGranted:Fire(player, name)
		end
	end
	for _, skin in ipairs(Config.Skins) do
		if skin.gamePass == passId then
			PlayerData.get(player).data.owned[skin.id] = true
			ACTIONS.equip(player, skin.id)
		end
	end
	PlayerData.push(player)
end)

-- Developer products (can be bought many times). Roblox calls this and
-- retries until we say the purchase was granted.
local granted = {}
MarketplaceService.ProcessReceipt = function(info)
	if granted[info.PurchaseId] then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	local player = Players:GetPlayerByUserId(info.PlayerId)
	if not player or not PlayerData.get(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local name
	for n, id in pairs(Config.DevProducts) do
		if id == info.ProductId then
			name = n
		end
	end
	if not name then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local ok, result = pcall(Shop.grantProduct, player, name)
	if ok and result then
		granted[info.PurchaseId] = true
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

return Shop
