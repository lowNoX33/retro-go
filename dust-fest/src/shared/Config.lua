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
}

Config.DevProducts = {
	Revive = 0, -- revive right where you got knocked out
	CoinPack = 0, -- bag of coins
}
Config.CoinPackAmount = 1000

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
	Mime = {
		display = "Menacing Mime",
		health = 55,
		damage = 5,
		speed = 13,
		xp = 18,
		coins = 7,
		attack = "box",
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
Config.EnemySpawns = {
	{ type = "Hippie", count = 5, center = Vector3.new(70, 0, -230), radius = 30 },
	{ type = "Raver", count = 4, center = Vector3.new(-60, 0, -210), radius = 40 },
	{ type = "Raver", count = 5, center = Vector3.new(-50, 0, -440), radius = 55 },
	{ type = "Mime", count = 4, center = Vector3.new(55, 0, -420), radius = 50 },
	{ type = "Hippie", count = 3, center = Vector3.new(-40, 0, -560), radius = 30 },
	{ type = "Mime", count = 2, center = Vector3.new(40, 0, -590), radius = 25 },
}
Config.EnemyRespawn = 15

Config.ClingerSpawns = {
	{ count = 3, center = Vector3.new(0, 0, -150), radius = 60 },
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
