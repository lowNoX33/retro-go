-- DUST FEST: game settings.
-- Most things you'd want to tweak (prices, enemy stats, monetization IDs) live here.

local Config = {}

Config.GameName = "DUST FEST"
Config.Headliner = "DJ COSMIC WOMBAT"
Config.BooName = "Jordan"
Config.CousinName = "Lil Ricky"

----------------------------------------------------------------------
-- MONETIZATION
-- Create these on create.roblox.com (your experience > Monetization),
-- then paste the numeric IDs here. 0 = not set up yet.
-- While an ID is 0, testing in Roblox Studio grants the item for free
-- so you can try everything out. In the live game it shows "coming soon".
----------------------------------------------------------------------
Config.GamePasses = {
	VIP = 0, -- VIP Backstage Pass: VIP lounge, gold [VIP] chat tag, +25% coins
	DoubleXP = 0, -- 2x XP forever
	FlowStaff = 0, -- LED Flow Staff: glowing blue weapon that can ZAP (stun) enemies
}

-- LED Flow Staff (Game Pass weapon). Same damage as the Pool Noodle,
-- plus a chance on every hit to zap the enemy and freeze them.
Config.FlowStaff = {
	procChance = 0.15, -- 15% chance per enemy hit
	stunSeconds = 2,
	bossStunSeconds = 0.75, -- bosses shake it off faster
}

Config.DevProducts = {
	Revive = 0, -- revive right where you got knocked out
	CoinPack = 0, -- bag of coins
}
Config.CoinPackAmount = 1000

-- HIT SOUNDS: the noise each enemy makes when it hits you.
-- To pick sounds: in Studio open View > Toolbox, choose the Audio category,
-- search (e.g. "woo", "grunt", "fart"), click to preview, then right-click
-- a sound > "Copy Asset ID" and paste the number below. 0 = no sound yet
-- (the text label still shows). Tip: sounds made by "Roblox" always work.
Config.HitSounds = {
	Raver = { ids = { 95139591685380 }, label = "WOOOO!" },
	Hippie = { ids = { 90379926123523 }, label = "*GRUNT*" },
	Robot = { ids = { 136873378037145 }, label = "*pfffft*" },
	MegaphoneGuy = { ids = { 0 }, label = "HEY!!" },
	Effigy = { ids = { 0 }, label = "*CRACKLE*" },
	Bike = { ids = { 0 }, label = "BEEP BEEP!" },
}

-- Optional music. Find free tracks in the Creator Store (Audio) and paste IDs.
Config.Music = {
	Festival = 0,
	Show = 0,
}

----------------------------------------------------------------------
-- PLAYER
----------------------------------------------------------------------
Config.Player = {
	BaseSpeed = 16,
	BaseJump = 7.2,
	BaseHealth = 100,
	HealthPerLevel = 10,
	BaseDamage = 12,
	DamagePerLevel = 2,
	AttackCooldown = 0.45,
	AttackRange = 9,
	VIPCoinBonus = 1.25,
}
Config.MaxLevel = 50

function Config.xpToNext(level)
	return 40 + level * 30
end

-- Clingers (people from high school)
Config.Clinger = {
	Speed = 15, -- just under the player's 16: you can barely outrun them
	SlowPerClinger = 5,
	ShakesNeeded = 6, -- jumps/swings to shake one off
	MaxPerPlayer = 3,
}

----------------------------------------------------------------------
-- SKINS. price = coins. gamePass = Robux skin (paste game pass ID).
----------------------------------------------------------------------
Config.Skins = {
	{ id = "Rookie", name = "Festival Rookie", desc = "Bandana and a glow necklace. Everyone starts somewhere.", price = 0 },
	{ id = "PandaDJ", name = "Panda Head DJ", desc = "Giant panda head. Headphones. No thoughts.", price = 300 },
	{ id = "DiscoCowboy", name = "Disco Cowboy", desc = "Yeehaw, but make it shiny.", price = 600 },
	{ id = "TrashCan", name = "Trash Can Grump", desc = "Lives in a can. Hates everything. Still came to the festival.", price = 900 },
	{ id = "AstroRaver", name = "Astronaut Raver", desc = "Landed here by accident. Staying for the bass.", price = 1500 },
	{ id = "Banana", name = "Banana Suit Guy", desc = "A legend. A fruit. A Robux skin.", gamePass = 0 },
	{ id = "GlitterUnicorn", name = "Glitter Unicorn Bro", desc = "Leaves sparkles everywhere. Everywhere.", gamePass = 0 },
	-- Market exclusives: only sold at their stall (market = vendor id)
	{ id = "SceneKid", name = "Scene Kid", desc = "Side-swept hair, cat ears, kandi up to the elbows.", price = 400, market = "KandiKid" },
	{ id = "MacrameMystic", name = "Macrame Mystic", desc = "Hand-knotted vest. Crystal pendant. Knows your sign.", price = 450, market = "GoodVibes" },
}

----------------------------------------------------------------------
-- MAP LAYOUT (the festival runs north, toward negative Z)
----------------------------------------------------------------------
Config.Points = {
	Spawn = Vector3.new(0, 3, 40),
	CampCheckpoint = Vector3.new(0, 3, -170),
	ArtCheckpoint = Vector3.new(-30, 3, -380),
	Boo = Vector3.new(45, 0, -265),
	Cousin = Vector3.new(0, 0, -575),
	Megaphone = Vector3.new(0, 0, -530),
	StageGate = Vector3.new(0, 0, -630),
	Effigy = Vector3.new(0, 0, -700),
	DanceFloor = Vector3.new(0, 0, -790),
	VIPLounge = Vector3.new(150, 0, -220),
}

----------------------------------------------------------------------
-- ENEMIES
----------------------------------------------------------------------
Config.Enemies = {
	Hippie = {
		display = "Drum Circle Hippie",
		health = 45,
		damage = 6,
		speed = 11,
		xp = 15,
		coins = 6,
		attack = "bongo",
		range = 18,
		cooldown = 4,
	},
	Raver = {
		display = "Rogue Raver",
		health = 30,
		damage = 7,
		speed = 19,
		xp = 12,
		coins = 5,
		attack = "melee",
		range = 5,
		cooldown = 1.1,
	},
	Robot = { -- a guy in a homemade cardboard robot suit
		display = "Cardboard Bot",
		health = 55,
		damage = 5,
		speed = 13,
		xp = 18,
		coins = 7,
		attack = "zap",
		range = 7,
		cooldown = 7,
	},
	MegaphoneGuy = {
		display = "MEGAPHONE GUY",
		health = 600,
		damage = 14,
		speed = 12,
		xp = 200,
		coins = 150,
		attack = "megaphone",
		range = 7,
		cooldown = 1.6,
		boss = true,
		scale = 1.8,
		respawn = 45,
		aggro = 70,
	},
	Effigy = {
		display = "THE EFFIGY",
		health = 1500,
		damage = 22,
		speed = 9,
		xp = 500,
		coins = 400,
		attack = "effigy",
		range = 12,
		cooldown = 2.2,
		boss = true,
		scale = 3.5,
		respawn = 60,
		aggro = 90,
	},
}

-- Where regular enemies hang out. They respawn after being knocked out.
-- Difficulty ramps up as you go deeper. Optional per-group tuning:
--   hp / dmg = multipliers on the enemy's health and damage
--   aggro    = how close you have to get before they notice you
Config.EnemySpawns = {
	-- Camp Village (first area): a few weak stragglers to learn on
	{ type = "Raver", count = 2, center = Vector3.new(30, 0, -150), radius = 25, hp = 0.6, dmg = 0.5, aggro = 28 },
	{ type = "Hippie", count = 2, center = Vector3.new(70, 0, -230), radius = 15, hp = 0.8, dmg = 0.6, aggro = 32 },
	{ type = "Raver", count = 3, center = Vector3.new(-70, 0, -225), radius = 30, hp = 0.8, dmg = 0.7, aggro = 35 },
	-- Art Desert: real packs
	{ type = "Raver", count = 5, center = Vector3.new(-50, 0, -440), radius = 55 },
	{ type = "Robot", count = 3, center = Vector3.new(55, 0, -420), radius = 50 },
	{ type = "Hippie", count = 3, center = Vector3.new(-40, 0, -560), radius = 30 },
	-- Near the Main Stage: the toughest crowd
	{ type = "Robot", count = 2, center = Vector3.new(40, 0, -590), radius = 25, hp = 1.2, dmg = 1.2 },
}

-- Only this many enemies can attack you at once; the rest hang back
-- and wait their turn (no more getting mobbed).
-- How hard hits push you. Regular hits are just a shove (no falling down).
Config.Knockback = {
	hit = 14, -- regular enemy hits (sideways shove)
	bossShove = 35, -- Megaphone Guy's scream
	slamPop = 20, -- The Effigy's ground slam (small hop)
	bikeKnocksDown = true, -- getting run over by an art bike knocks you down briefly
}

Config.MaxAttackersPerPlayer = 2
-- After being stunned, you can't be stunned again for this long.
Config.StunImmunity = 2
Config.EnemyRespawn = 15

Config.ClingerSpawns = {
	{ count = 2, center = Vector3.new(0, 0, -185), radius = 50 },
	{ count = 3, center = Vector3.new(10, 0, -420), radius = 80 },
}

----------------------------------------------------------------------
-- FESTIVAL CLOCK + TIMING SCORE
-- Each run starts at 6:00 PM. The headliner goes on at midnight.
-- Score is based on how close to showtime you reach the dance floor.
----------------------------------------------------------------------
Config.Clock = {
	StartMinutes = 18 * 60, -- 6:00 PM
	ShowMinutes = 24 * 60, -- 12:00 AM
	RealSecondsPerGameMinute = 2.5, -- 6 hours of festival = 15 real minutes
	ChillTentMultiplier = 3, -- time flies in the Chill Tent
	MaxScore = 1000,
	PointsLostPerMinute = 8,
	MinScore = 50,
}

----------------------------------------------------------------------
-- TENTS
----------------------------------------------------------------------
Config.MedicTents = {
	{ pos = Vector3.new(-55, 0, -175), radius = 14 },
	{ pos = Vector3.new(-80, 0, -510), radius = 14 },
}
Config.MedicHealPerSecond = 20

Config.ChillTent = {
	pos = Vector3.new(-50, 0, -330),
	tentRadius = 20, -- inside the tent: slowed a lot, clock runs fast
	pullRadius = 48, -- vibes reach this far and gently drag you in
	pullStrength = 4.5, -- studs/sec drag toward the tent (you can always walk out)
	slow = 8,
}

----------------------------------------------------------------------
-- CRAZY ART BIKES (ride in loops; they knock you over)
-- route = ellipse around `center` with radii rx/rz.
----------------------------------------------------------------------
Config.BikeRoutes = {
	{ center = Vector3.new(0, 0, -220), rx = 115, rz = 75 },
	{ center = Vector3.new(0, 0, -450), rx = 125, rz = 95 },
	{ center = Vector3.new(0, 0, -330), rx = 92, rz = 230 },
}
Config.Bikes = {
	{ route = 1, style = "Fish", speed = 26, phase = 0, dir = 1, rider = "Captain Gill" },
	{ route = 1, style = "Cupcake", speed = 20, phase = math.pi, dir = 1, rider = "Frosting Fred" },
	{ route = 2, style = "Duck", speed = 24, phase = 1, dir = -1, rider = "Disco Duck Dave" },
	{ route = 2, style = "Flower", speed = 22, phase = 4, dir = -1, rider = "Petal Patty" },
	{ route = 3, style = "Fish", speed = 28, phase = 2, dir = 1, rider = "Big Tuna" },
	{ route = 3, style = "Duck", speed = 25, phase = 5, dir = -1, rider = "Quackers" },
}
Config.BikeHitDamage = 10

-- Position + facing of a bike at server time t. Shared so the client
-- (which draws the bikes) and server (which checks hits) agree exactly.
function Config.bikeCFrame(bike, t)
	local r = Config.BikeRoutes[bike.route]
	local avg = (r.rx + r.rz) / 2
	local theta = bike.phase + bike.dir * t * bike.speed / avg
	local pos = r.center + Vector3.new(math.cos(theta) * r.rx, 0, math.sin(theta) * r.rz)
	local tangent = Vector3.new(-math.sin(theta) * r.rx, 0, math.cos(theta) * r.rz) * bike.dir
	return CFrame.lookAt(pos, pos + tangent)
end

----------------------------------------------------------------------
-- THE MARKET: items you buy and carry, then use whenever you want.
-- key = keyboard shortcut. max = how many you can carry.
----------------------------------------------------------------------
Config.ItemOrder = { "Energy", "Nunchucks", "FunnelCake", "BassCannon", "Crystal", "Sage", "Macrame" }
Config.Items = {
	Energy = { name = "Energy Drink", desc = "Run 60% faster for 10s.", price = 40, key = "Z", max = 5 },
	Nunchucks = { name = "Glow Stick Nunchucks", desc = "2x damage for 15s.", price = 60, key = "X", max = 5 },
	FunnelCake = { name = "Funnel Cake", desc = "Heals 45 HP.", price = 30, key = "C", max = 5 },
	BassCannon = { name = "Bass Cannon", desc = "Blasts everything nearby. Shakes off clingers.", price = 90, key = "V", max = 3 },
	Crystal = { name = "Healing Crystal", desc = "Heals 80 HP. Very calming.", price = 55, key = "B", max = 5 },
	Sage = { name = "Sage Bundle", desc = "Old friends can't find you for 60s. Shakes off clingers.", price = 45, key = "N", max = 5 },
	Macrame = { name = "Macrame Shield", desc = "Take 35% less damage for 45s.", price = 70, key = "M", max = 3 },
}
Config.CrystalHeal = 80
Config.SageDuration = 60
Config.MacrameDuration = 45
Config.MacrameDamageTaken = 0.65

-- Safe zone around the market stalls (enemies and clingers leave you alone).
Config.MarketArea = { minX = -135, maxX = -25, minZ = -80, maxZ = -32 }

Config.Vendors = {
	GoodVibes = {
		name = "GOOD VIBES ONLY",
		keeper = "Moonbeam",
		pos = Vector3.new(-45, 0, -55),
		items = { "Crystal", "Sage", "Macrame", "FunnelCake" },
		skins = { "MacrameMystic" },
		greeting = { "Namaste, traveler.", "Your aura looks... crunchy. I can help.", "Crystals! Sage! Good energy, fair prices." },
	},
	KandiKid = {
		name = "KANDI KID CORNER",
		keeper = "Pixel",
		pos = Vector3.new(-80, 0, -55),
		items = { "Energy", "Nunchucks", "BassCannon" },
		skins = { "SceneKid" },
		greeting = { "omg hiiii", "PLUR!! wanna trade kandi??", "glow sticks are like 90% of my personality" },
	},
}

----------------------------------------------------------------------
-- MR. BARTHOLOMEW'S TYPEWRITTEN FORTUNES
-- Coins can be bought with Robux, so Roblox treats this as a "paid random
-- item": the odds MUST be shown to players. The booth shows this table.
-- Weights must add up to 100.
----------------------------------------------------------------------
Config.Fortune = {
	keeper = "Mr. Bartholomew",
	pos = Vector3.new(-112, 0, -55),
	price = 25,
	cooldown = 20,
	outcomes = {
		{ id = "FastFeet", weight = 14, good = true, label = "Fast Feet: +30% speed for 3 min", duration = 180 },
		{ id = "TrueStrike", weight = 14, good = true, label = "True Strike: +50% damage for 3 min", duration = 180 },
		{ id = "GoldTouch", weight = 13, good = true, label = "Golden Touch: 2x coins for 5 min", duration = 300 },
		{ id = "TimeBends", weight = 10, good = true, label = "Time Bends: the clock runs at half speed for 3 min", duration = 180 },
		{ id = "FreeItem", weight = 15, good = true, label = "A Small Gift: a free random market item" },
		{ id = "Jackpot", weight = 4, good = true, label = "THE STARS ALIGN: +500 coins", coins = 500 },
		{ id = "HeavyFeet", weight = 10, good = false, label = "Heavy Feet: -20% speed for 2 min", duration = 120 },
		{ id = "LightPockets", weight = 10, good = false, label = "Light Pockets: half coins for 3 min", duration = 180 },
		{ id = "OldFriends", weight = 10, good = false, label = "Old Friends Seek You: clingers spot you from twice as far for 3 min", duration = 180 },
	},
}

----------------------------------------------------------------------
-- POWER-UPS
----------------------------------------------------------------------
Config.PowerUps = {
	Energy = { label = "ENERGY DRINK", duration = 10, color = Color3.fromRGB(40, 170, 255) },
	Nunchucks = { label = "GLOW STICK NUNCHUCKS", duration = 15, color = Color3.fromRGB(80, 255, 120) },
	FunnelCake = { label = "FUNNEL CAKE", heal = 45, color = Color3.fromRGB(240, 200, 140) },
	BassCannon = { label = "BASS CANNON", damage = 45, radius = 24, color = Color3.fromRGB(200, 60, 255) },
}
Config.PowerUpRespawn = 25

Config.PowerUpSpots = {
	{ "Energy", Vector3.new(15, 0, -60) },
	{ "FunnelCake", Vector3.new(-25, 0, -110) },
	{ "Nunchucks", Vector3.new(30, 0, -200) },
	{ "Energy", Vector3.new(-30, 0, -250) },
	{ "BassCannon", Vector3.new(0, 0, -300) },
	{ "FunnelCake", Vector3.new(60, 0, -300) },
	{ "Energy", Vector3.new(-70, 0, -380) },
	{ "Nunchucks", Vector3.new(30, 0, -460) },
	{ "FunnelCake", Vector3.new(-20, 0, -500) },
	{ "BassCannon", Vector3.new(50, 0, -520) },
	{ "FunnelCake", Vector3.new(-30, 0, -650) },
	{ "Nunchucks", Vector3.new(35, 0, -660) },
	{ "BassCannon", Vector3.new(0, 0, -740) },
	-- VIP lounge bonus spawns
	{ "Nunchucks", Vector3.new(140, 0, -210) },
	{ "Energy", Vector3.new(160, 0, -230) },
}

return Config
