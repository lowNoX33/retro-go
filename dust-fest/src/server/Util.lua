-- Small helpers shared by the server modules: parts, welds, NPC rigs,
-- animations and speech bubbles.
local Players = game:GetService("Players")

local Util = {}

-- Create an anchored part. Any property can be passed in `props`.
function Util.part(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	local parent = props.Parent
	for k, v in pairs(props) do
		if k ~= "Parent" then
			p[k] = v
		end
	end
	p.Parent = parent
	return p
end

-- A vertical cylinder (Roblox cylinders point along X, so rotate them).
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))
function Util.cylinder(props, height, diameter, cframe)
	props.Shape = Enum.PartType.Cylinder
	props.Size = Vector3.new(height, diameter, diameter)
	props.CFrame = cframe * UPRIGHT
	-- Play a hit sound from Config.HitSounds (random pick + random pitch so it
	-- doesn't get repetitive). Returns the text label to show.
	function Util.hitSound(kind, parent)
		local cfg = require(game:GetService("ReplicatedStorage").Shared.Config).HitSounds[kind]
		if not cfg then
			return nil
		end
		local ids = {}
		for _, id in ipairs(cfg.ids or {}) do
			if id ~= 0 then
				table.insert(ids, id)
			end
		end
		if #ids > 0 and parent then
			Util.sound(parent, "rbxassetid://" .. ids[math.random(1, #ids)], 0.8, 0.9 + math.random() * 0.25)
		end
		return cfg.label
	end

	return Util.part(props)
end
Util.UPRIGHT = UPRIGHT

-- Weld a cosmetic part onto `target` at `offset` (relative to target).
function Util.attach(target, props, offset)
	local parent = props.Parent or target.Parent
	props.Parent = nil
	local p = Util.part(props)
	p.Anchored = false
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CFrame = target.CFrame * offset
	local w = Instance.new("WeldConstraint")
	w.Part0 = target
	w.Part1 = p
	w.Parent = p
	p.Parent = parent
	return p
end

-- Default Roblox animations (made by Roblox, usable in any game).
local ANIMS = {
	R15 = {
		walk = "rbxassetid://507777826",
		idle = "rbxassetid://507766388",
		dance = { "rbxassetid://507771019", "rbxassetid://507776043", "rbxassetid://507777268" },
	},
	R6 = {
		walk = "rbxassetid://180426354",
		idle = "rbxassetid://180435571",
		dance = { "rbxassetid://182435998", "rbxassetid://182491037", "rbxassetid://182436842" },
	},
}

local function loadAnim(animator, id)
	local a = Instance.new("Animation")
	a.AnimationId = id
	local ok, track = pcall(function()
		return animator:LoadAnimation(a)
	end)
	if ok then
		return track
	end
	return nil
end

-- Make an NPC humanoid play walk/idle animations from the server.
function Util.animate(hum)
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = hum
	end
	local set = hum.RigType == Enum.HumanoidRigType.R15 and ANIMS.R15 or ANIMS.R6
	local walk = loadAnim(animator, set.walk)
	local idle = loadAnim(animator, set.idle)
	if idle then
		idle.Looped = true
		idle:Play()
	end
	hum.Running:Connect(function(speed)
		if not walk then
			return
		end
		if speed > 0.5 then
			if not walk.IsPlaying then
				walk:Play(0.2)
			end
			walk:AdjustSpeed(math.clamp(speed / 14, 0.5, 2))
		elseif walk.IsPlaying then
			walk:Stop(0.2)
		end
	end)
end

function Util.dance(hum)
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then
		return nil
	end
	local set = hum.RigType == Enum.HumanoidRigType.R15 and ANIMS.R15 or ANIMS.R6
	local track = loadAnim(animator, set.dance[math.random(1, #set.dance)])
	if track then
		track.Looped = true
		track.Priority = Enum.AnimationPriority.Action
		track:Play(0.3)
	end
	return track
end

-- Fallback blocky R6 rig, used only if Roblox can't build an R15 avatar.
local function buildBlockRig(opts)
	local model = Instance.new("Model")
	local function bp(name, size, color)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = color
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = model
		return p
	end
	local root = bp("HumanoidRootPart", Vector3.new(2, 2, 1), opts.shirt)
	root.Transparency = 1
	root.CanCollide = false
	local torso = bp("Torso", Vector3.new(2, 2, 1), opts.shirt)
	local head = bp("Head", Vector3.new(2, 1, 1), opts.skin)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Head
	mesh.Scale = Vector3.new(1.25, 1.25, 1.25)
	mesh.Parent = head
	local face = Instance.new("Decal")
	face.Name = "face"
	face.Texture = "rbxasset://textures/face.png"
	face.Parent = head
	local la = bp("Left Arm", Vector3.new(1, 2, 1), opts.skin)
	local ra = bp("Right Arm", Vector3.new(1, 2, 1), opts.skin)
	local ll = bp("Left Leg", Vector3.new(1, 2, 1), opts.pants)
	local rl = bp("Right Leg", Vector3.new(1, 2, 1), opts.pants)

	local function motor(name, p0, p1, c0, c1)
		local m = Instance.new("Motor6D")
		m.Name = name
		m.Part0 = p0
		m.Part1 = p1
		m.C0 = c0
		m.C1 = c1
		m.MaxVelocity = 0.1
		m.Parent = p0
	end
	local ang = CFrame.Angles
	motor("RootJoint", root, torso, CFrame.new(0, 0, 0) * ang(-math.pi / 2, 0, math.pi), CFrame.new(0, 0, 0) * ang(-math.pi / 2, 0, math.pi))
	motor("Neck", torso, head, CFrame.new(0, 1, 0) * ang(-math.pi / 2, 0, math.pi), CFrame.new(0, -0.5, 0) * ang(-math.pi / 2, 0, math.pi))
	motor("Left Shoulder", torso, la, CFrame.new(-1, 0.5, 0) * ang(0, -math.pi / 2, 0), CFrame.new(0.5, 0.5, 0) * ang(0, -math.pi / 2, 0))
	motor("Right Shoulder", torso, ra, CFrame.new(1, 0.5, 0) * ang(0, math.pi / 2, 0), CFrame.new(-0.5, 0.5, 0) * ang(0, math.pi / 2, 0))
	motor("Left Hip", torso, ll, CFrame.new(-1, -1, 0) * ang(0, -math.pi / 2, 0), CFrame.new(-0.5, 1, 0) * ang(0, -math.pi / 2, 0))
	motor("Right Hip", torso, rl, CFrame.new(1, -1, 0) * ang(0, math.pi / 2, 0), CFrame.new(0.5, 1, 0) * ang(0, math.pi / 2, 0))

	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R6
	hum.Parent = model
	model.PrimaryPart = root
	return model
end

--[[
	Build a humanoid NPC.
	opts = {
		name, displayName, skin, shirt, pants (Color3),
		cframe, scale, health, speed, parent
	}
]]
function Util.makeNPC(opts)
	local skin = opts.skin or Color3.fromRGB(234, 184, 146)
	local shirt = opts.shirt or Color3.fromRGB(200, 200, 200)
	local pants = opts.pants or Color3.fromRGB(60, 60, 80)
	opts.skin, opts.shirt, opts.pants = skin, shirt, pants

	local model
	local ok = pcall(function()
		local desc = Instance.new("HumanoidDescription")
		desc.HeadColor = skin
		desc.LeftArmColor = opts.arms or skin
		desc.RightArmColor = opts.arms or skin
		desc.TorsoColor = shirt
		desc.LeftLegColor = pants
		desc.RightLegColor = pants
		model = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	if not ok or not model then
		model = buildBlockRig(opts)
	end

	-- We drive animations from the server; remove client-only scripts.
	for _, d in ipairs(model:GetChildren()) do
		if d:IsA("LuaSourceContainer") then
			d:Destroy()
		end
	end

	model.Name = opts.name or "NPC"
	local hum = model:FindFirstChildOfClass("Humanoid")
	hum.DisplayName = opts.displayName or model.Name
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	hum.NameDisplayDistance = 60
	hum.HealthDisplayDistance = 60
	hum.MaxHealth = opts.health or 100
	hum.Health = hum.MaxHealth
	hum.WalkSpeed = opts.speed or 12
	model:PivotTo(opts.cframe or CFrame.new(0, 5, 0))
	if opts.scale and opts.scale ~= 1 then
		pcall(function()
			model:ScaleTo(opts.scale)
		end)
	end
	model.Parent = opts.parent or workspace
	local root = model:FindFirstChild("HumanoidRootPart")
	if root and not root.Anchored then
		pcall(function()
			root:SetNetworkOwner(nil)
		end)
	end
	Util.animate(hum)
	return model, hum, root
end

-- Show a speech bubble over an NPC's head for a few seconds.
function Util.say(model, text, duration)
	local head = model and model:FindFirstChild("Head")
	if not head then
		return
	end
	local bb = head:FindFirstChild("Speech")
	if not bb then
		bb = Instance.new("BillboardGui")
		bb.Name = "Speech"
		-- Sized in studs (not pixels) so bubbles shrink with distance instead of covering the screen.
		local k = head.Size.Y / 1.2
		bb.Size = UDim2.new(6.5 * k, 0, 1.7 * k, 0)
		bb.StudsOffsetWorldSpace = Vector3.new(0, 3.2 * (head.Size.Y / 1.2), 0)
		bb.MaxDistance = 45 * math.max(1, head.Size.Y / 1.2)
		bb.LightInfluence = 0
		local label = Instance.new("TextLabel")
		label.Name = "Text"
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundColor3 = Color3.new(1, 1, 1)
		label.BackgroundTransparency = 0.05
		label.TextColor3 = Color3.fromRGB(25, 25, 25)
		label.Font = Enum.Font.GothamBold
		label.TextScaled = true
		label.TextWrapped = true
		label.Parent = bb
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 12)
		corner.Parent = label
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 8)
		pad.PaddingRight = UDim.new(0, 8)
		pad.PaddingTop = UDim.new(0, 4)
		pad.PaddingBottom = UDim.new(0, 4)
		pad.Parent = label
		bb.Parent = head
	end
	bb.Text.Text = text
	bb.Enabled = true
	local token = (bb:GetAttribute("Token") or 0) + 1
	bb:SetAttribute("Token", token)
	task.delay(duration or 3, function()
		if bb.Parent and bb:GetAttribute("Token") == token then
			bb.Enabled = false
		end
	end)
end

function Util.pick(list)
	return list[math.random(1, #list)]
end

function Util.randomPointIn(center, radius)
	local a = math.random() * math.pi * 2
	local r = math.sqrt(math.random()) * radius
	return center + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
end

function Util.flatDist(a, b)
	local d = a - b
	return Vector3.new(d.X, 0, d.Z).Magnitude
end

-- Find living player characters within `radius` of `pos`.
function Util.playersNear(pos, radius)
	local found = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		local char = plr.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hum and hrp and hum.Health > 0 then
			local d = (hrp.Position - pos).Magnitude
			if d <= radius then
				table.insert(found, { player = plr, char = char, hum = hum, root = hrp, dist = d })
			end
		end
	end
	return found
end

-- A quick expanding ring effect (shockwaves, bongo waves, explosions).
function Util.ring(pos, color, maxSize, time)
	local TweenService = game:GetService("TweenService")
	local ring = Util.cylinder({
		Color = color,
		Material = Enum.Material.Neon,
		Transparency = 0.3,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Parent = workspace,
	}, 0.4, 2, CFrame.new(pos))
	local tween = TweenService:Create(ring, TweenInfo.new(time or 0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.4, maxSize, maxSize),
		Transparency = 1,
	})
	tween:Play()
	game:GetService("Debris"):AddItem(ring, (time or 0.5) + 0.1)
end

function Util.sound(parent, id, volume, speed)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume or 0.6
	s.PlaybackSpeed = speed or 1
	s.RollOffMaxDistance = 120
	s.Parent = parent
	s:Play()
	game:GetService("Debris"):AddItem(s, 4)
end

return Util
