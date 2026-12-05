-- Builds the whole festival out of parts when the server starts.
-- The festival runs north (toward -Z): Parking Lot -> Camp Village ->
-- Art Desert -> Main Stage. Tweak positions in Config.Points.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(script.Parent.Util)

local MapBuilder = {}

local rng = Random.new(2026)
local map

local SAND = Color3.fromRGB(226, 196, 150)

local function P(props)
	props.Parent = props.Parent or map
	return Util.part(props)
end

local function cyl(props, h, d, cf)
	props.Parent = props.Parent or map
	return Util.cylinder(props, h, d, cf)
end

local function folderNamed(name)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = map
	return f
end

-- A sign with text. `face` = which side of the part the text is on.
local function sign(text, cf, size, bg, fg, face, parent)
	local part = P({
		Size = size,
		CFrame = cf,
		Color = bg,
		Material = Enum.Material.SmoothPlastic,
		Parent = parent,
	})
	local gui = Instance.new("SurfaceGui")
	gui.Face = face or Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 25
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = fg or Color3.new(1, 1, 1)
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.Parent = gui
	gui.Parent = part
	return part
end

local function billboard(part, text, color, offset)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.new(18, 0, 3.2, 0) -- studs, so it shrinks with distance
	bb.StudsOffset = offset or Vector3.new(0, 8, 0)
	bb.MaxDistance = 160
	bb.LightInfluence = 0
	bb.AlwaysOnTop = false
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.2
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.Parent = bb
	bb.Parent = part
	return bb
end

-- Areas decorations shouldn't be dropped into.
local EXCLUDE = {}
local function exclude(pos, radius)
	table.insert(EXCLUDE, { pos = pos, r = radius })
end
local function free(pos, pad)
	if math.abs(pos.X) < 16 + pad then
		return false -- main path
	end
	for _, z in ipairs(EXCLUDE) do
		if Util.flatDist(pos, z.pos) < z.r + pad then
			return false
		end
	end
	return true
end

----------------------------------------------------------------------
-- Pieces
----------------------------------------------------------------------
local function aFrameTent(pos, yaw, w, depth, h, color, parent)
	local base = CFrame.new(pos) * CFrame.Angles(0, yaw, 0)
	local slope = math.sqrt((w / 2) ^ 2 + h ^ 2)
	local ang = math.atan2(h, w / 2)
	for _, side in ipairs({ -1, 1 }) do
		P({
			Size = Vector3.new(slope, 0.3, depth),
			CFrame = base * CFrame.new(side * w / 4, h / 2, 0) * CFrame.Angles(0, 0, side * -ang),
			Color = color,
			Material = Enum.Material.Fabric,
			Parent = parent,
		})
	end
	return base
end

local function car(pos, yaw)
	local base = CFrame.new(pos) * CFrame.Angles(0, yaw, 0)
	local color = Color3.fromHSV(rng:NextNumber(), rng:NextNumber(0.3, 0.8), rng:NextNumber(0.5, 0.95))
	P({ Size = Vector3.new(6, 2.2, 11), CFrame = base * CFrame.new(0, 1.9, 0), Color = color, Material = Enum.Material.Metal })
	P({
		Size = Vector3.new(5.4, 1.8, 5.5),
		CFrame = base * CFrame.new(0, 3.9, 0.5),
		Color = Color3.fromRGB(60, 80, 100),
		Material = Enum.Material.Glass,
		Transparency = 0.3,
	})
	for _, x in ipairs({ -3, 3 }) do
		for _, z in ipairs({ -3.6, 3.6 }) do
			-- cylinders roll along their X axis, which is already sideways on the car
			P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 2.2, 2.2), CFrame = base * CFrame.new(x, 1.1, z), Color = Color3.fromRGB(25, 25, 25) })
		end
	end
end

local function flagPole(pos, color)
	P({ Size = Vector3.new(0.4, 16, 0.4), CFrame = CFrame.new(pos + Vector3.new(0, 8, 0)), Color = Color3.fromRGB(80, 80, 80), Material = Enum.Material.Metal })
	P({ Size = Vector3.new(0.1, 3, 5), CFrame = CFrame.new(pos + Vector3.new(0, 14.5, 2.6)), Color = color, Material = Enum.Material.Fabric })
end

local function lamp(pos, color)
	P({ Size = Vector3.new(0.5, 10, 0.5), CFrame = CFrame.new(pos + Vector3.new(0, 5, 0)), Color = Color3.fromRGB(50, 50, 50) })
	local bulb = P({
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(1.6, 1.6, 1.6),
		CFrame = CFrame.new(pos + Vector3.new(0, 10.5, 0)),
		Color = color,
		Material = Enum.Material.Neon,
	})
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 16
	light.Brightness = 0.9
	light.Shadows = false
	light.Parent = bulb
end

local function tubeMan(pos, color)
	local base = CFrame.new(pos)
	cyl({ Color = Color3.fromRGB(40, 40, 40) }, 2, 4, base * CFrame.new(0, 1, 0))
	for i = 0, 5 do
		cyl(
			{ Color = color, Material = Enum.Material.Fabric },
			3,
			2.6 - i * 0.12,
			base * CFrame.new(math.sin(i) * 0.4, 3.5 + i * 3, 0) * CFrame.Angles(0, 0, math.sin(i * 1.3) * 0.15)
		)
	end
	for _, side in ipairs({ -1, 1 }) do
		cyl({ Color = color }, 6, 1, base * CFrame.new(side * 3, 15, 0) * CFrame.Angles(0, 0, side * math.rad(60)))
	end
	P({ Shape = Enum.PartType.Ball, Size = Vector3.new(2.4, 2.4, 2.4), CFrame = base * CFrame.new(0.3, 22, 0), Color = color })
end

----------------------------------------------------------------------
-- Zones
----------------------------------------------------------------------
-- The ground is real Roblox terrain (textured sand that blends smoothly),
-- not a flat plastic slab.
local function buildGround()
	local terrain = workspace.Terrain
	terrain:SetMaterialColor(Enum.Material.Sand, SAND)
	terrain:SetMaterialColor(Enum.Material.Ground, Color3.fromRGB(176, 140, 100))
	terrain:SetMaterialColor(Enum.Material.Sandstone, Color3.fromRGB(205, 150, 105))
	terrain:FillBlock(CFrame.new(0, -6, -380), Vector3.new(680, 12, 1040), Enum.Material.Sand)
	-- Packed-dirt main path, worn into the sand.
	terrain:FillBlock(CFrame.new(0, -2, -270), Vector3.new(24, 4, 720), Enum.Material.Ground)
	-- Patches of cracked playa and footpath scuffs so the ground isn't one flat color.
	for _ = 1, 70 do
		local x = rng:NextNumber(-300, 300)
		local z = rng:NextNumber(-860, 100)
		if math.abs(x) > 18 then
			local w = rng:NextNumber(10, 30)
			terrain:FillBlock(
				CFrame.new(x, -2, z) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0),
				Vector3.new(w, 4, w * rng:NextNumber(0.4, 1)),
				rng:NextNumber() < 0.5 and Enum.Material.Sandstone or Enum.Material.Ground
			)
		end
	end
	for i = 0, 40 do
		local z = 80 - i * 17.5
		if z > -620 then
			lamp(Vector3.new(15, 0, z), Color3.fromHSV((i % 8) / 8, 0.6, 1))
			lamp(Vector3.new(-15, 0, z), Color3.fromHSV(((i + 4) % 8) / 8, 0.6, 1))
		end
	end
	-- Invisible walls at the edge of the world
	local walls = folderNamed("Bounds")
	for _, w in ipairs({
		{ Vector3.new(330, 60, -380), Vector3.new(2, 120, 1020) },
		{ Vector3.new(-330, 60, -380), Vector3.new(2, 120, 1020) },
		{ Vector3.new(0, 60, 130), Vector3.new(660, 120, 2) },
		{ Vector3.new(0, 60, -890), Vector3.new(660, 120, 2) },
	}) do
		P({ Size = w[2], CFrame = CFrame.new(w[1]), Transparency = 1, Parent = walls })
	end
	-- Distant dunes
	for _ = 1, 40 do
		local x = rng:NextNumber(-320, 320)
		local z = rng:NextNumber(-880, 120)
		if math.abs(x) > 200 then
			local s = rng:NextNumber(30, 80)
			workspace.Terrain:FillBall(Vector3.new(x, -s * 0.3, z), s / 2, Enum.Material.Sand)
		end
	end
end

local function buildParking()
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "FestivalSpawn"
	spawn.Size = Vector3.new(14, 1, 14)
	spawn.CFrame = CFrame.new(Config.Points.Spawn.X, 0.5, Config.Points.Spawn.Z)
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 3
	spawn.Color = Color3.fromRGB(230, 150, 190)
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.Parent = map

	for row = 0, 3 do
		for i = 0, 7 do
			for _, side in ipairs({ -1, 1 }) do
				local x = side * (40 + i * 12)
				local z = 95 - row * 22
				if rng:NextNumber() < 0.75 then
					car(Vector3.new(x + rng:NextNumber(-1, 1), 0, z), math.rad(rng:NextNumber(-8, 8)))
				end
			end
		end
	end

	-- Entry arch
	local archZ = -20
	for _, x in ipairs({ -18, 18 }) do
		P({ Size = Vector3.new(4, 24, 4), CFrame = CFrame.new(x, 12, archZ), Color = Color3.fromRGB(70, 40, 90), Material = Enum.Material.WoodPlanks })
	end
	sign(Config.GameName, CFrame.new(0, 26, archZ), Vector3.new(44, 7, 1.5), Color3.fromRGB(255, 70, 160), Color3.new(1, 1, 1))
	sign("THE LAST NIGHT", CFrame.new(0, 21.5, archZ), Vector3.new(24, 2.5, 1), Color3.fromRGB(30, 20, 50), Color3.fromRGB(255, 230, 120))
	-- Ticket booth
	P({ Size = Vector3.new(8, 8, 6), CFrame = CFrame.new(-28, 4, archZ + 4), Color = Color3.fromRGB(240, 220, 120), Material = Enum.Material.WoodPlanks })
	sign("TICKETS (SOLD OUT)", CFrame.new(-28, 9.5, archZ + 4), Vector3.new(10, 2, 0.5), Color3.fromRGB(200, 40, 40), nil)
	-- Story sign at spawn
	sign(
		"YOUR CREW IS SCATTERED.\nTHE SHOW STARTS AT MIDNIGHT.\nGO.",
		CFrame.new(0, 6, 18),
		Vector3.new(18, 6, 0.6),
		Color3.fromRGB(25, 20, 40),
		Color3.fromRGB(255, 230, 120)
	)
end

local function medicTent(tent)
	local pos = tent.pos
	local f = folderNamed("MedicTent")
	aFrameTent(pos, 0, 22, 20, 12, Color3.fromRGB(245, 245, 245), f)
	sign("+", CFrame.new(pos + Vector3.new(0, 13, 10.4)), Vector3.new(4, 4, 0.3), Color3.fromRGB(220, 30, 30), Color3.new(1, 1, 1), Enum.NormalId.Back, f)
	for i = -1, 1, 2 do
		P({ Size = Vector3.new(3, 1.2, 7), CFrame = CFrame.new(pos + Vector3.new(i * 4.5, 0.6, -2)), Color = Color3.fromRGB(80, 120, 200), Parent = f })
	end
	local pad = P({
		Size = Vector3.new(tent.radius * 2, 0.15, tent.radius * 2),
		CFrame = CFrame.new(pos + Vector3.new(0, 0.1, 0)),
		Color = Color3.fromRGB(120, 255, 140),
		Material = Enum.Material.Neon,
		Transparency = 0.8,
		CanCollide = false,
		Parent = f,
	})
	billboard(pad, "MEDIC TENT (heals you, safe zone)", Color3.fromRGB(255, 90, 90), Vector3.new(0, 16, 0))
	exclude(pos, tent.radius + 4)
end

local function chillTent()
	local c = Config.ChillTent
	local f = folderNamed("ChillTent")
	local dome = P({
		Name = "Dome",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(c.tentRadius * 2.2, c.tentRadius * 2.2, c.tentRadius * 2.2),
		CFrame = CFrame.new(c.pos),
		Color = Color3.fromRGB(190, 150, 255),
		Material = Enum.Material.Fabric,
		Transparency = 0.45,
		CanCollide = false,
		Parent = f,
	})
	billboard(dome, "THE CHILL TENT", Color3.fromRGB(200, 170, 255), Vector3.new(0, c.tentRadius + 6, 0))
	P({
		Size = Vector3.new(c.tentRadius * 1.8, 0.2, c.tentRadius * 1.8),
		CFrame = CFrame.new(c.pos + Vector3.new(0, 0.15, 0)),
		Color = Color3.fromRGB(150, 60, 60),
		Material = Enum.Material.Fabric,
		CanCollide = false,
		Parent = f,
	})
	for i = 1, 10 do
		local a = i / 10 * math.pi * 2
		P({
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(4, 2.6, 4),
			CFrame = CFrame.new(c.pos + Vector3.new(math.cos(a) * 12, 1, math.sin(a) * 12)),
			Color = Color3.fromHSV(i / 10, 0.5, 0.9),
			Material = Enum.Material.Fabric,
			CanCollide = false,
			Parent = f,
		})
	end
	-- Lava-lamp glow in the middle
	local lampPart = cyl(
		{ Color = Color3.fromRGB(255, 120, 200), Material = Enum.Material.Neon, Transparency = 0.2, Parent = f },
		5,
		1.6,
		CFrame.new(c.pos + Vector3.new(0, 2.5, 0))
	)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 140, 220)
	light.Range = 30
	light.Parent = lampPart
	sign(
		"STAY A WHILE :)",
		CFrame.new(c.pos + Vector3.new(c.tentRadius + 8, 5, 6)) * CFrame.Angles(0, math.rad(90), 0),
		Vector3.new(10, 3, 0.4),
		Color3.fromRGB(120, 200, 180),
		Color3.new(1, 1, 1),
		Enum.NormalId.Front,
		f
	)
	exclude(c.pos, c.tentRadius + 6)
end

local function vipLounge()
	local c = Config.Points.VIPLounge
	local f = folderNamed("VIPLounge")
	local half = 24
	local gold = { Color = Color3.fromRGB(240, 190, 50), Material = Enum.Material.Metal, Reflectance = 0.2 }
	local function wall(cf, size)
		local props = table.clone(gold)
		props.Size = size
		props.CFrame = cf
		props.Parent = f
		P(props)
	end
	wall(CFrame.new(c + Vector3.new(half, 5, 0)), Vector3.new(1, 10, half * 2))
	wall(CFrame.new(c + Vector3.new(0, 5, half)), Vector3.new(half * 2, 10, 1))
	wall(CFrame.new(c + Vector3.new(0, 5, -half)), Vector3.new(half * 2, 10, 1))
	wall(CFrame.new(c + Vector3.new(-half, 5, half / 2 + 4)), Vector3.new(1, 10, half - 8))
	wall(CFrame.new(c + Vector3.new(-half, 5, -half / 2 - 4)), Vector3.new(1, 10, half - 8))
	local gate = P({
		Name = "VIPGate",
		Size = Vector3.new(1, 10, 16),
		CFrame = CFrame.new(c + Vector3.new(-half, 5, 0)),
		Color = Color3.fromRGB(150, 20, 40),
		Material = Enum.Material.Neon,
		Transparency = 0.4,
		Parent = f,
	})
	billboard(gate, "VIP ONLY", Color3.fromRGB(255, 215, 0), Vector3.new(0, 8, 0))
	P({
		Size = Vector3.new(half * 2, 0.2, half * 2),
		CFrame = CFrame.new(c + Vector3.new(0, 0.12, 0)),
		Color = Color3.fromRGB(120, 10, 30),
		Material = Enum.Material.Fabric,
		CanCollide = false,
		Parent = f,
	})
	for i = -1, 1 do
		P({
			Size = Vector3.new(10, 2.5, 4),
			CFrame = CFrame.new(c + Vector3.new(14, 1.25, i * 12)),
			Color = Color3.fromRGB(30, 30, 30),
			Material = Enum.Material.Fabric,
			Parent = f,
		})
		P({
			Size = Vector3.new(10, 3, 1.5),
			CFrame = CFrame.new(c + Vector3.new(14, 3, i * 12 + 2.5)),
			Color = Color3.fromRGB(30, 30, 30),
			Material = Enum.Material.Fabric,
			Parent = f,
		})
	end
	local trophy = cyl({ Color = Color3.fromRGB(255, 215, 0), Material = Enum.Material.Neon, Parent = f }, 6, 3, CFrame.new(c + Vector3.new(0, 3, 0)))
	billboard(trophy, "VIP LOUNGE", Color3.fromRGB(255, 215, 0), Vector3.new(0, 7, 0))
	exclude(c, half + 10)
end

local function campVillage()
	local f = folderNamed("CampVillage")
	sign("CAMP VILLAGE", CFrame.new(-22, 8, -100), Vector3.new(16, 3, 0.5), Color3.fromRGB(60, 140, 80), Color3.new(1, 1, 1), Enum.NormalId.Back, f)
	P({ Size = Vector3.new(0.5, 8, 0.5), CFrame = CFrame.new(-22, 4, -100), Color = Color3.fromRGB(90, 60, 40), Parent = f })

	-- Drum circle (where the hippies hang)
	local dc = Config.EnemySpawns[1].center
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		cyl(
			{ Color = Color3.fromRGB(120, 80, 45), Material = Enum.Material.Wood, Parent = f },
			1.6,
			1.6,
			CFrame.new(dc + Vector3.new(math.cos(a) * 10, 0.8, math.sin(a) * 10))
		)
	end
	local pit = cyl({ Color = Color3.fromRGB(60, 50, 45), Material = Enum.Material.Slate, Parent = f }, 0.8, 5, CFrame.new(dc + Vector3.new(0, 0.4, 0)))
	local fire = Instance.new("Fire")
	fire.Size = 8
	fire.Parent = pit
	exclude(dc, 14)

	-- Porta-potty row
	for i = 0, 5 do
		local pos = Vector3.new(-100 + i * 7, 0, -120)
		P({ Size = Vector3.new(5, 9, 5), CFrame = CFrame.new(pos + Vector3.new(0, 4.5, 0)), Color = Color3.fromRGB(40, 110, 200), Parent = f })
		P({ Size = Vector3.new(5.4, 0.6, 5.4), CFrame = CFrame.new(pos + Vector3.new(0, 9.3, 0)), Color = Color3.fromRGB(230, 230, 230), Parent = f })
	end
	exclude(Vector3.new(-82, 0, -120), 24)

	-- Funnel cake truck
	local truck = Vector3.new(-40, 0, -290)
	P({ Size = Vector3.new(10, 9, 20), CFrame = CFrame.new(truck + Vector3.new(0, 5, 0)), Color = Color3.fromRGB(255, 200, 90), Parent = f })
	sign(
		"FUNNEL CAKE",
		CFrame.new(truck + Vector3.new(5.3, 7.5, 0)) * CFrame.Angles(0, math.rad(90), 0),
		Vector3.new(14, 2.5, 0.3),
		Color3.fromRGB(220, 60, 60),
		nil,
		Enum.NormalId.Front,
		f
	)
	exclude(truck, 14)

	-- Boo's campsite
	local boo = Config.Points.Boo
	aFrameTent(boo + Vector3.new(6, 0, -6), math.rad(30), 10, 10, 7, Color3.fromRGB(255, 140, 190), f)
	lamp(boo + Vector3.new(-5, 0, -4), Color3.fromRGB(255, 120, 200))
	exclude(boo, 14)

	-- Lots of tents
	local placed = 0
	for _ = 1, 400 do
		if placed >= 46 then
			break
		end
		local pos = Vector3.new(rng:NextNumber(-150, 150), 0, rng:NextNumber(-300, -105))
		if free(pos, 6) then
			placed += 1
			local color = Color3.fromHSV(rng:NextNumber(), rng:NextNumber(0.4, 0.8), rng:NextNumber(0.7, 1))
			aFrameTent(pos, rng:NextNumber(0, math.pi), rng:NextNumber(7, 11), rng:NextNumber(8, 12), rng:NextNumber(5, 8), color, f)
			exclude(pos, 6)
			if rng:NextNumber() < 0.25 then
				flagPole(pos + Vector3.new(5, 0, 3), Color3.fromHSV(rng:NextNumber(), 0.8, 1))
			end
		end
	end
end

local function artDesert()
	local f = folderNamed("ArtDesert")
	sign("ART DESERT", CFrame.new(22, 8, -330), Vector3.new(14, 3, 0.5), Color3.fromRGB(200, 80, 40), Color3.new(1, 1, 1), Enum.NormalId.Back, f)
	P({ Size = Vector3.new(0.5, 8, 0.5), CFrame = CFrame.new(22, 4, -330), Color = Color3.fromRGB(90, 60, 40), Parent = f })

	-- Giant neon rings
	for i, pos in ipairs({ Vector3.new(-110, 0, -400), Vector3.new(120, 0, -500), Vector3.new(-130, 0, -560) }) do
		local color = Color3.fromHSV(i / 3, 0.8, 1)
		for s = 0, 23 do
			local a = s / 24 * math.pi * 2
			P({
				Size = Vector3.new(2, 4.4, 2),
				CFrame = CFrame.new(pos + Vector3.new(math.cos(a) * 16, 17 + math.sin(a) * 16, 0)) * CFrame.Angles(0, 0, a),
				Color = color,
				Material = Enum.Material.Neon,
				Parent = f,
			})
		end
		exclude(pos, 20)
	end

	-- Mirror pyramid
	local pyr = Vector3.new(110, 0, -390)
	for layer = 0, 6 do
		local s = 30 - layer * 4
		P({
			Size = Vector3.new(s, 4, s),
			CFrame = CFrame.new(pyr + Vector3.new(0, 2 + layer * 4, 0)),
			Color = Color3.fromRGB(200, 210, 230),
			Material = Enum.Material.Foil,
			Reflectance = 0.5,
			Parent = f,
		})
	end
	exclude(pyr, 22)

	-- Giant disco ball on a pole
	local db = Vector3.new(-120, 0, -480)
	P({
		Size = Vector3.new(1.5, 40, 1.5),
		CFrame = CFrame.new(db + Vector3.new(0, 20, 0)),
		Color = Color3.fromRGB(60, 60, 60),
		Material = Enum.Material.Metal,
		Parent = f,
	})
	P({
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(16, 16, 16),
		CFrame = CFrame.new(db + Vector3.new(0, 46, 0)),
		Color = Color3.fromRGB(230, 230, 240),
		Material = Enum.Material.Foil,
		Reflectance = 0.7,
		Parent = f,
	})
	exclude(db, 10)

	-- Inflatable tube men
	for i, pos in ipairs({ Vector3.new(-60, 0, -350), Vector3.new(70, 0, -455), Vector3.new(-80, 0, -440), Vector3.new(90, 0, -560), Vector3.new(-30, 0, -600) }) do
		tubeMan(pos, Color3.fromHSV(i / 5, 0.9, 1))
		exclude(pos, 6)
	end

	-- Megaphone Guy's "reserved" zone: a ring of traffic cones
	local mg = Config.Points.Megaphone
	for i = 1, 20 do
		local a = i / 20 * math.pi * 2
		local p = mg + Vector3.new(math.cos(a) * 28, 0, math.sin(a) * 28)
		if math.abs(p.X) > 6 then
			cyl({ Color = Color3.fromRGB(255, 120, 20), Parent = f }, 3, 1.4, CFrame.new(p + Vector3.new(0, 1.5, 0)))
		end
	end
	sign(
		"RESERVED. NO VIBES.",
		CFrame.new(mg + Vector3.new(-14, 4, 29)),
		Vector3.new(12, 2.4, 0.4),
		Color3.fromRGB(240, 240, 240),
		Color3.fromRGB(200, 30, 30),
		Enum.NormalId.Back,
		f
	)
	exclude(mg, 32)

	-- Cousin's spot: "Lost & Found"
	local cz = Config.Points.Cousin
	sign(
		"LOST & FOUND",
		CFrame.new(cz + Vector3.new(0, 9, -6)),
		Vector3.new(12, 2.5, 0.5),
		Color3.fromRGB(40, 90, 200),
		Color3.new(1, 1, 1),
		Enum.NormalId.Back,
		f
	)
	P({ Size = Vector3.new(0.5, 9, 0.5), CFrame = CFrame.new(cz + Vector3.new(-5, 4.5, -6)), Color = Color3.fromRGB(90, 60, 40), Parent = f })
	P({ Size = Vector3.new(0.5, 9, 0.5), CFrame = CFrame.new(cz + Vector3.new(5, 4.5, -6)), Color = Color3.fromRGB(90, 60, 40), Parent = f })
	-- the one shoe
	P({
		Size = Vector3.new(1, 0.8, 2),
		CFrame = CFrame.new(cz + Vector3.new(4, 0.4, 3)) * CFrame.Angles(0, 0.7, 0),
		Color = Color3.fromRGB(240, 240, 240),
		Parent = f,
	})
	exclude(cz, 10)
end

local function mainStage()
	local f = folderNamed("MainStage")
	local gateZ = Config.Points.StageGate.Z
	local backZ = -885
	local half = 160
	local fence = { Color = Color3.fromRGB(50, 50, 60), Material = Enum.Material.DiamondPlate }
	local function wall(cf, size)
		local props = table.clone(fence)
		props.Size = size
		props.CFrame = cf
		props.Parent = f
		P(props)
	end
	local gap = 14
	local seg = half - gap
	wall(CFrame.new(-(gap + seg / 2), 9, gateZ), Vector3.new(seg, 18, 2))
	wall(CFrame.new(gap + seg / 2, 9, gateZ), Vector3.new(seg, 18, 2))
	wall(CFrame.new(-half, 9, (gateZ + backZ) / 2), Vector3.new(2, 18, math.abs(backZ - gateZ)))
	wall(CFrame.new(half, 9, (gateZ + backZ) / 2), Vector3.new(2, 18, math.abs(backZ - gateZ)))

	local gate = P({
		Name = "StageGate",
		Size = Vector3.new(gap * 2, 18, 1.5),
		CFrame = CFrame.new(0, 9, gateZ),
		Color = Color3.fromRGB(255, 40, 80),
		Material = Enum.Material.ForceField,
		Transparency = 0.2,
	})
	gate.Parent = f
	sign(
		"MAIN STAGE\nCREW REQUIRED: find your boo + cousin",
		CFrame.new(0, 22, gateZ),
		Vector3.new(34, 7, 1),
		Color3.fromRGB(20, 15, 35),
		Color3.fromRGB(255, 230, 120),
		Enum.NormalId.Back,
		f
	)
	exclude(Vector3.new(0, 0, gateZ), 20)

	-- The Effigy's platform
	local ef = Config.Points.Effigy
	cyl({ Color = Color3.fromRGB(110, 80, 50), Material = Enum.Material.WoodPlanks, Parent = f }, 1, 40, CFrame.new(ef + Vector3.new(0, 0.5, 0)))

	-- Stage
	local stageZ = -850
	P({ Size = Vector3.new(110, 8, 44), CFrame = CFrame.new(0, 4, stageZ), Color = Color3.fromRGB(25, 25, 30), Material = Enum.Material.Metal, Parent = f })
	for _, x in ipairs({ -54, 54 }) do
		P({
			Size = Vector3.new(3, 50, 3),
			CFrame = CFrame.new(x, 25, stageZ + 20),
			Color = Color3.fromRGB(60, 60, 70),
			Material = Enum.Material.Metal,
			Parent = f,
		})
		P({
			Size = Vector3.new(3, 50, 3),
			CFrame = CFrame.new(x, 25, stageZ - 20),
			Color = Color3.fromRGB(60, 60, 70),
			Material = Enum.Material.Metal,
			Parent = f,
		})
		-- speaker stacks
		for y = 0, 3 do
			local spk =
				P({ Size = Vector3.new(10, 6, 8), CFrame = CFrame.new(x * 1.25, 3 + y * 6.2, stageZ + 18), Color = Color3.fromRGB(15, 15, 15), Parent = f })
			cyl(
				{ Color = Color3.fromRGB(40, 40, 40), Material = Enum.Material.Metal, Parent = f },
				0.3,
				4.5,
				CFrame.new(spk.Position + Vector3.new(0, 0, 4.1)) * CFrame.Angles(math.rad(90), 0, 0)
			)
		end
	end
	P({ Size = Vector3.new(114, 3, 46), CFrame = CFrame.new(0, 51, stageZ), Color = Color3.fromRGB(50, 50, 60), Material = Enum.Material.Metal, Parent = f })
	-- Giant screen
	sign(
		Config.Headliner,
		CFrame.new(0, 30, stageZ - 21),
		Vector3.new(80, 28, 1),
		Color3.fromRGB(10, 5, 25),
		Color3.fromRGB(120, 255, 240),
		Enum.NormalId.Back,
		f
	)
	-- DJ booth
	P({
		Size = Vector3.new(16, 4, 6),
		CFrame = CFrame.new(0, 10, stageZ + 4),
		Color = Color3.fromRGB(240, 240, 240),
		Material = Enum.Material.SmoothPlastic,
		Parent = f,
	})

	-- Stage lights (colors cycled by the server)
	local lights = folderNamed("StageLights")
	for i = 0, 11 do
		local x = -50 + i * (100 / 11)
		local l = P({
			Name = "StageLight",
			Size = Vector3.new(3, 3, 3),
			CFrame = CFrame.new(x, 48, stageZ + 20),
			Color = Color3.fromHSV(i / 12, 1, 1),
			Material = Enum.Material.Neon,
			Parent = lights,
		})
		local spot = Instance.new("SpotLight")
		spot.Face = Enum.NormalId.Bottom
		spot.Range = 60
		spot.Angle = 50
		spot.Brightness = 4
		spot.Color = l.Color
		spot.Parent = l
	end

	-- Dance floor tiles
	local df = Config.Points.DanceFloor
	local tiles = folderNamed("DanceFloor")
	for ix = -3, 3 do
		for iz = -2, 2 do
			P({
				Name = "Tile",
				Size = Vector3.new(9.6, 0.3, 9.6),
				CFrame = CFrame.new(df + Vector3.new(ix * 10, 0.15, iz * 10)),
				Color = Color3.fromHSV(((ix + iz) % 6) / 6, 0.8, 1),
				Material = Enum.Material.Neon,
				Transparency = 0.15,
				Parent = tiles,
			})
		end
	end
	local marker = P({ Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(df + Vector3.new(0, 1, 30)), Transparency = 1, CanCollide = false, Parent = f })
	billboard(marker, "DANCE FLOOR", Color3.fromRGB(120, 255, 240), Vector3.new(0, 10, 0))

	return lights, tiles
end

local function setupLighting()
	-- Golden hour sunset: long shadows, warm light, neon starting to pop.
	Lighting.ClockTime = 18.2
	Lighting.GeographicLatitude = 35
	Lighting.Brightness = 2.6
	Lighting.Ambient = Color3.fromRGB(60, 45, 70)
	Lighting.OutdoorAmbient = Color3.fromRGB(140, 105, 120)
	Lighting.ColorShift_Top = Color3.fromRGB(255, 170, 110)
	Lighting.ShadowSoftness = 0.25
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	local atm = Instance.new("Atmosphere")
	atm.Density = 0.32
	atm.Offset = 0.1
	atm.Color = Color3.fromRGB(255, 200, 160)
	atm.Decay = Color3.fromRGB(170, 100, 120)
	atm.Glare = 0.4
	atm.Haze = 1.8
	atm.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.25
	bloom.Size = 18
	bloom.Threshold = 2.2
	bloom.Parent = Lighting
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Saturation = 0.15
	cc.Contrast = 0.12
	cc.TintColor = Color3.fromRGB(255, 244, 235)
	cc.Parent = Lighting
	local rays = Instance.new("SunRaysEffect")
	rays.Intensity = 0.06
	rays.Spread = 0.6
	rays.Parent = Lighting
	local dof = Instance.new("DepthOfFieldEffect")
	dof.FarIntensity = 0.15
	dof.FocusDistance = 60
	dof.InFocusRadius = 80
	dof.NearIntensity = 0
	dof.Parent = Lighting
end

----------------------------------------------------------------------
-- The headliner + "the squad" (your friends at the show)
----------------------------------------------------------------------
local function stageNPCs()
	local stageZ = -850
	local wombat = Util.makeNPC({
		name = "Headliner",
		displayName = Config.Headliner,
		skin = Color3.fromRGB(120, 90, 65),
		shirt = Color3.fromRGB(20, 20, 25),
		pants = Color3.fromRGB(20, 20, 25),
		cframe = CFrame.lookAt(Vector3.new(0, 14, stageZ - 2), Vector3.new(0, 14, stageZ + 30)),
		scale = 1.6,
		health = 100,
		speed = 0,
	})
	local head = wombat:FindFirstChild("Head")
	if head then
		local k = head.Size.Y
		for _, x in ipairs({ -1, 1 }) do
			Util.attach(
				head,
				{ Shape = Enum.PartType.Ball, Size = Vector3.new(0.6, 0.6, 0.3) * k, Color = Color3.fromRGB(100, 75, 55), Parent = wombat },
				CFrame.new(x * 0.55 * k, 0.55 * k, 0)
			)
		end
		Util.attach(
			head,
			{ Size = Vector3.new(1.05, 0.3, 0.2) * k, Color = Color3.fromRGB(80, 255, 230), Material = Enum.Material.Neon, Parent = wombat },
			CFrame.new(0, 0.12 * k, -0.52 * k)
		)
		Util.attach(
			head,
			{ Shape = Enum.PartType.Ball, Size = Vector3.new(0.45, 0.35, 0.35) * k, Color = Color3.fromRGB(30, 25, 25), Parent = wombat },
			CFrame.new(0, -0.15 * k, -0.6 * k)
		)
	end
	local hum = wombat:FindFirstChildOfClass("Humanoid")
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	task.delay(2, function()
		local root = wombat:FindFirstChild("HumanoidRootPart")
		if root then
			root.Anchored = true
		end
		Util.dance(hum)
	end)

	local df = Config.Points.DanceFloor
	for i, name in ipairs({ "Dev (the squad)", "Mo (the squad)", "Kat (the squad)", "Priya (the squad)" }) do
		local pos = df + Vector3.new(-18 + i * 7, 3, -8)
		local npc = Util.makeNPC({
			name = "Squad",
			displayName = name,
			skin = Util.pick({ Color3.fromRGB(234, 184, 146), Color3.fromRGB(160, 110, 80), Color3.fromRGB(100, 65, 45) }),
			shirt = Color3.fromHSV(i / 4, 0.7, 1),
			pants = Color3.fromRGB(40, 40, 60),
			cframe = CFrame.lookAt(pos, pos + Vector3.new(0, 0, -10)),
			health = 100,
			speed = 0,
		})
		local h = npc:FindFirstChildOfClass("Humanoid")
		h.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		task.delay(2 + i * 0.3, function()
			local root = npc:FindFirstChild("HumanoidRootPart")
			if root then
				root.Anchored = true
			end
			Util.dance(h)
		end)
	end
end

function MapBuilder.build()
	map = Instance.new("Folder")
	map.Name = "Festival"
	map.Parent = workspace

	setupLighting()
	buildGround()
	buildParking()
	for _, tent in ipairs(Config.MedicTents) do
		medicTent(tent)
	end
	chillTent()
	vipLounge()
	-- keep tents out of the bike loops' busiest crossing and enemy camps
	exclude(Config.EnemySpawns[2].center, 10)
	campVillage()
	artDesert()
	local lights, tiles = mainStage()
	stageNPCs()

	-- Party lights never stop.
	task.spawn(function()
		local t = 0
		while true do
			task.wait(0.4)
			t += 1
			for i, l in ipairs(lights:GetChildren()) do
				local c = Color3.fromHSV(((i + t) % 12) / 12, 1, 1)
				l.Color = c
				local spot = l:FindFirstChildOfClass("SpotLight")
				if spot then
					spot.Color = c
				end
			end
			for i, tile in ipairs(tiles:GetChildren()) do
				tile.Color = Color3.fromHSV(((i * 3 + t) % 9) / 9, 0.8, 1)
			end
		end
	end)
end

return MapBuilder
