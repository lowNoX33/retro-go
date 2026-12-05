-- Creates every RemoteEvent / RemoteFunction the client and server talk through.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local folder = Instance.new("Folder")
folder.Name = "Remotes"

local Remotes = {}

local EVENTS = {
	"State", -- S->C: level, coins, flags, skins...
	"Buffs", -- S->C: active power-up timers
	"Notify", -- S->C: toast message
	"DamageNumber", -- S->C: floating damage number
	"Hurt", -- S->C: red screen flash
	"Knockback", -- S->C: push the player's character
	"Clinged", -- S->C: clinger status
	"Died", -- S->C: show revive screen
	"Show", -- S->C: the headliner show starts
	"ShakeOff", -- C->S: player is mashing to shake a clinger
	"Replay", -- C->S: start a new run
	"RequestRevive", -- C->S
	"StartRun", -- C->S: player pressed LET'S GO on the intro screen
	"Clock", -- S->C: festival clock for this player's run
	"OpenVendor", -- S->C: open a market stall's window
	"UseItem", -- C->S: use an item from your pockets
}

for _, name in ipairs(EVENTS) do
	local e = Instance.new("RemoteEvent")
	e.Name = name
	e.Parent = folder
	Remotes[name] = e
end

local shop = Instance.new("RemoteFunction")
shop.Name = "ShopAction"
shop.Parent = folder
Remotes.ShopAction = shop

folder.Parent = ReplicatedStorage

return Remotes
