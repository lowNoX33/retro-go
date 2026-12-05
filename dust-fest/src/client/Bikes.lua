-- Draws the crazy art bikes. Their position comes from a shared formula
-- (Config.bikeCFrame) using server time, so every player sees them in the
-- same place and the server knows exactly when one runs you over.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local Bikes = {}

local YELLS = { "BEEP BEEP!!", "OUTTA THE WAY!!", "WOOOOO!!", "NO BRAKES!!", "SCENIC ROUTE!!", "HONK HONK!!" }

local function part(model, props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		p[k] = v
	end
	p.Parent = model
	return p
end

local UP = CFrame.Angles(0, 0, math.rad(90)) -- make a cylinder stand upright

local function buildBike(bike)
	local model = Instance.new("Model")
	model.Name = "ArtBike_" .. bike.style
	local neon = Color3.fromHSV(math.random(), 0.9, 1)

	-- the bike itself (front of the bike faces -Z)
	for _, z in ipairs({ -2.3, 2.3 }) do
		part(model, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 2.6, 2.6), CFrame = CFrame.new(0, 1.3, z), Color = Color3.fromRGB(20, 20, 20) })
	end
	part(model, { Size = Vector3.new(0.4, 0.4, 5), CFrame = CFrame.new(0, 2.4, 0), Color = neon, Material = Enum.Material.Neon })
	part(model, { Size = Vector3.new(2.2, 0.3, 0.3), CFrame = CFrame.new(0, 3.6, -2), Color = Color3.fromRGB(150, 150, 150), Material = Enum.Material.Metal })

	local riderY = 0
	if bike.style == "Duck" then
		riderY = 2.4
	end

	-- the rider
	local shirt = Color3.fromHSV(math.random(), 0.7, 1)
	local skin = ({ Color3.fromRGB(234, 184, 146), Color3.fromRGB(160, 110, 80), Color3.fromRGB(100, 65, 45) })[math.random(1, 3)]
	part(model, { Size = Vector3.new(1.8, 2, 1), CFrame = CFrame.new(0, 4.4 + riderY, 0.4) * CFrame.Angles(math.rad(-15), 0, 0), Color = shirt })
	local head =
		part(model, { Name = "Head", Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 1.4, 1.4), CFrame = CFrame.new(0, 6.1 + riderY, 0.1), Color = skin })
	for _, x in ipairs({ -0.7, 0.7 }) do
		part(model, { Size = Vector3.new(0.5, 0.5, 2.2), CFrame = CFrame.new(x, 4.6 + riderY, -1), Color = skin })
		part(model, {
			Size = Vector3.new(0.6, 0.6, 2),
			CFrame = CFrame.new(x * 0.6, 3.2 + riderY, -0.5) * CFrame.Angles(math.rad(-40), 0, 0),
			Color = Color3.fromRGB(40, 40, 60),
		})
	end
	part(model, { Size = Vector3.new(1.2, 0.35, 0.2), CFrame = CFrame.new(0, 6.2 + riderY, -0.55), Color = Color3.fromRGB(10, 10, 10), Reflectance = 0.4 })

	-- the art on top
	if bike.style == "Fish" then
		local orange = Color3.fromRGB(255, 130, 30)
		part(model, {
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(4, 4.5, 10),
			CFrame = CFrame.new(0, 9.5, 0),
			Color = orange,
			Material = Enum.Material.SmoothPlastic,
		})
		part(model, { Size = Vector3.new(0.4, 4, 3), CFrame = CFrame.new(0, 9.5, 6) * CFrame.Angles(math.rad(45), 0, 0), Color = orange })
		for _, x in ipairs({ -1.6, 1.6 }) do
			part(model, { Shape = Enum.PartType.Ball, Size = Vector3.new(1.1, 1.1, 1.1), CFrame = CFrame.new(x, 10.2, -3.4), Color = Color3.new(1, 1, 1) })
			part(
				model,
				{ Shape = Enum.PartType.Ball, Size = Vector3.new(0.5, 0.5, 0.5), CFrame = CFrame.new(x * 1.15, 10.2, -3.7), Color = Color3.new(0, 0, 0) }
			)
		end
		for _, z in ipairs({ -1.5, 0.5, 2.5 }) do
			part(model, { Size = Vector3.new(0.3, 7.5, 0.3), CFrame = CFrame.new(1.8, 6, z), Color = neon, Material = Enum.Material.Neon })
		end
	elseif bike.style == "Cupcake" then
		part(model, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(3, 7, 7), CFrame = CFrame.new(0, 2.2, 0) * UP, Color = Color3.fromRGB(255, 150, 190) })
		part(model, { Shape = Enum.PartType.Ball, Size = Vector3.new(7.6, 3.2, 7.6), CFrame = CFrame.new(0, 3.9, 0), Color = Color3.fromRGB(255, 245, 250) })
		part(model, { Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 1.4, 1.4), CFrame = CFrame.new(0, 8, 0), Color = Color3.fromRGB(220, 20, 40) })
		for i = 0, 9 do
			local a = i / 10 * math.pi * 2
			part(model, {
				Size = Vector3.new(0.3, 0.3, 0.8),
				CFrame = CFrame.new(math.cos(a) * 3, 5.3, math.sin(a) * 3) * CFrame.Angles(0, a, 0),
				Color = Color3.fromHSV(i / 10, 0.8, 1),
				Material = Enum.Material.Neon,
			})
		end
	elseif bike.style == "Duck" then
		local yellow = Color3.fromRGB(255, 220, 40)
		part(model, { Shape = Enum.PartType.Ball, Size = Vector3.new(6, 5, 9), CFrame = CFrame.new(0, 3.5, 0.5), Color = yellow })
		part(model, { Shape = Enum.PartType.Ball, Size = Vector3.new(3.6, 3.6, 3.6), CFrame = CFrame.new(0, 7, -4), Color = yellow })
		part(model, { Size = Vector3.new(1.8, 0.6, 2), CFrame = CFrame.new(0, 6.6, -6), Color = Color3.fromRGB(255, 130, 20) })
		for _, x in ipairs({ -1, 1 }) do
			part(model, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.6, 0.6, 0.6), CFrame = CFrame.new(x, 7.6, -5.6), Color = Color3.new(0, 0, 0) })
		end
		part(model, {
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(2.6, 2.6, 2.6),
			CFrame = CFrame.new(0, 11.5, 0.5),
			Color = Color3.fromRGB(230, 230, 240),
			Material = Enum.Material.Foil,
			Reflectance = 0.7,
		})
		part(model, { Size = Vector3.new(0.2, 3, 0.2), CFrame = CFrame.new(0, 9.5, 0.5), Color = Color3.fromRGB(80, 80, 80) })
	elseif bike.style == "Flower" then
		part(model, { Size = Vector3.new(0.6, 9, 0.6), CFrame = CFrame.new(0, 7, 2.5), Color = Color3.fromRGB(60, 170, 60) })
		local petal = Color3.fromHSV(math.random(), 0.6, 1)
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2
			part(model, {
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(2.4, 2.4, 1),
				CFrame = CFrame.new(math.cos(a) * 2.2, 12 + math.sin(a) * 2.2, 2.5),
				Color = petal,
			})
		end
		part(model, {
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(2.6, 2.6, 1.4),
			CFrame = CFrame.new(0, 12, 2.5),
			Color = Color3.fromRGB(255, 210, 40),
			Material = Enum.Material.Neon,
		})
	end

	local glow = part(model, { Size = Vector3.new(2, 0.2, 6), CFrame = CFrame.new(0, 0.2, 0), Color = neon, Material = Enum.Material.Neon, Transparency = 0.3 })
	local light = Instance.new("PointLight")
	light.Color = neon
	light.Range = 16
	light.Brightness = 2
	light.Parent = glow

	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.new(7, 0, 1.8, 0) -- studs
	bb.StudsOffset = Vector3.new(0, 3.5, 0)
	bb.MaxDistance = 70
	bb.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Name = "Yell"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = neon
	label.TextStrokeTransparency = 0.2
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.Text = bike.rider
	label.Parent = bb
	bb.Parent = head

	model.WorldPivot = CFrame.new()
	return model, label
end

function Bikes.start()
	local folder = Instance.new("Folder")
	folder.Name = "ArtBikes (local)"
	folder.Parent = workspace

	local entries = {}
	for _, bike in ipairs(Config.Bikes) do
		local model, label = buildBike(bike)
		model.Parent = folder
		table.insert(entries, { bike = bike, model = model, label = label, nextYell = os.clock() + math.random() * 8 })
	end

	RunService.RenderStepped:Connect(function()
		local t = workspace:GetServerTimeNow()
		local now = os.clock()
		for _, e in ipairs(entries) do
			local cf = Config.bikeCFrame(e.bike, t)
			local bob = math.sin(t * 9 + e.bike.phase) * 0.12
			e.model:PivotTo(cf + Vector3.new(0, bob, 0))
			if now > e.nextYell then
				e.nextYell = now + 5 + math.random() * 6
				e.label.Text = YELLS[math.random(1, #YELLS)]
				task.delay(2, function()
					e.label.Text = e.bike.rider
				end)
			end
		end
	end)
end

return Bikes
