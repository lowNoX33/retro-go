-- Costume skins, built from parts and welded onto the player's avatar.
-- (Everything here is original, so nobody can take the game down over it.)
local Util = require(script.Parent.Util)

local Skins = {}

local HEAD_ACCESSORY_TYPES = {
	[Enum.AccessoryType.Hat] = true,
	[Enum.AccessoryType.Hair] = true,
	[Enum.AccessoryType.Face] = true,
	[Enum.AccessoryType.Eyebrow] = true,
	[Enum.AccessoryType.Eyelash] = true,
}

local function hideHeadStuff(char, hideHead)
	for _, acc in ipairs(char:GetChildren()) do
		if acc:IsA("Accessory") and HEAD_ACCESSORY_TYPES[acc.AccessoryType] then
			local handle = acc:FindFirstChild("Handle")
			if handle then
				if handle:GetAttribute("OrigT") == nil then
					handle:SetAttribute("OrigT", handle.Transparency)
				end
				handle.Transparency = 1
			end
		end
	end
	if hideHead then
		local head = char:FindFirstChild("Head")
		if head then
			if head:GetAttribute("OrigT") == nil then
				head:SetAttribute("OrigT", head.Transparency)
			end
			head.Transparency = 1
			for _, d in ipairs(head:GetChildren()) do
				if d:IsA("Decal") then
					if d:GetAttribute("OrigT") == nil then
						d:SetAttribute("OrigT", d.Transparency)
					end
					d.Transparency = 1
				end
			end
		end
	end
end

local function restore(char)
	for _, d in ipairs(char:GetDescendants()) do
		local orig = d:GetAttribute("OrigT")
		if orig ~= nil and (d:IsA("BasePart") or d:IsA("Decal")) then
			d.Transparency = orig
			d:SetAttribute("OrigT", nil)
		end
	end
	local old = char:FindFirstChild("SkinParts")
	if old then
		old:Destroy()
	end
	local root = char:FindFirstChild("HumanoidRootPart")
	local sparkles = root and root:FindFirstChild("SkinSparkles")
	if sparkles then
		sparkles:Destroy()
	end
end

local BUILD = {}

function BUILD.Rookie(char, add, k)
	local head = char:FindFirstChild("Head")
	local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
	add(head, { Size = Vector3.new(1.08, 0.22, 1.08) * k, Color = Color3.fromRGB(220, 40, 40) }, CFrame.new(0, 0.22 * k, 0))
	-- glow necklace
	for i = 0, 9 do
		local a = i / 10 * math.pi * 2
		add(torso, {
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(0.22, 0.22, 0.22),
			Color = Color3.fromHSV(i / 10, 0.8, 1),
			Material = Enum.Material.Neon,
		}, CFrame.new(math.cos(a) * 0.62 * k, torso.Size.Y / 2 - 0.05, math.sin(a) * 0.45 * k))
	end
end

function BUILD.PandaDJ(char, add, k)
	local head = char:FindFirstChild("Head")
	hideHeadStuff(char, true)
	local white, black = Color3.fromRGB(245, 245, 245), Color3.fromRGB(20, 20, 20)
	add(head, { Shape = Enum.PartType.Ball, Size = Vector3.new(2.1, 2.1, 2.1) * k, Color = white }, CFrame.new(0, 0.3 * k, 0))
	for _, x in ipairs({ -1, 1 }) do
		add(head, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.75, 0.75, 0.75) * k, Color = black }, CFrame.new(x * 0.75 * k, 1.2 * k, 0))
		add(head, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.55, 0.65, 0.3) * k, Color = black }, CFrame.new(x * 0.42 * k, 0.45 * k, -0.92 * k))
		add(
			head,
			{ Shape = Enum.PartType.Ball, Size = Vector3.new(0.18, 0.18, 0.1) * k, Color = white, Material = Enum.Material.Neon },
			CFrame.new(x * 0.42 * k, 0.5 * k, -1.06 * k)
		)
		-- headphone cups
		add(head, {
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.35, 0.9, 0.9) * k,
			Color = Color3.fromRGB(60, 255, 220),
			Material = Enum.Material.Neon,
		}, CFrame.new(x * 1.05 * k, 0.3 * k, 0))
	end
	add(head, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.3, 0.22, 0.2) * k, Color = black }, CFrame.new(0, 0.15 * k, -1.08 * k))
	add(head, { Size = Vector3.new(2.2, 0.2, 0.3) * k, Color = Color3.fromRGB(30, 30, 30) }, CFrame.new(0, 1.35 * k, 0))
end

function BUILD.DiscoCowboy(char, add, k)
	local head = char:FindFirstChild("Head")
	local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
	hideHeadStuff(char, false)
	local foil = { Color = Color3.fromRGB(225, 225, 235), Material = Enum.Material.Foil, Reflectance = 0.5 }
	local brim = table.clone(foil)
	brim.Shape = Enum.PartType.Cylinder
	brim.Size = Vector3.new(0.12, 2.8, 2.8) * k
	add(head, brim, CFrame.new(0, 0.55 * k, 0) * Util.UPRIGHT)
	local crown = table.clone(foil)
	crown.Size = Vector3.new(1.3, 0.9, 1.3) * k
	add(head, crown, CFrame.new(0, 1.0 * k, 0))
	add(head, { Size = Vector3.new(1.32, 0.18, 1.32) * k, Color = Color3.fromRGB(255, 60, 200), Material = Enum.Material.Neon }, CFrame.new(0, 0.7 * k, 0))
	-- sparkly vest
	add(torso, {
		Size = torso.Size * Vector3.new(1.06, 0.95, 1.12),
		Color = Color3.fromRGB(200, 200, 215),
		Material = Enum.Material.Foil,
		Reflectance = 0.4,
	}, CFrame.new())
end

function BUILD.TrashCan(char, add, k)
	local head = char:FindFirstChild("Head")
	local root = char:FindFirstChild("HumanoidRootPart")
	hideHeadStuff(char, false)
	local metal = Color3.fromRGB(140, 145, 150)
	add(root, {
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(3.4, 3.0, 3.0),
		Color = metal,
		Material = Enum.Material.DiamondPlate,
	}, CFrame.new(0, -1.2, 0) * Util.UPRIGHT)
	add(root, {
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.3, 3.3, 3.3),
		Color = Color3.fromRGB(110, 115, 120),
		Material = Enum.Material.Metal,
	}, CFrame.new(0, 0.5, 0) * Util.UPRIGHT)
	-- lid worn as a hat, tilted, with a handle
	add(head, {
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.18, 2.4, 2.4) * k,
		Color = metal,
		Material = Enum.Material.Metal,
	}, CFrame.new(0.2 * k, 0.75 * k, 0) * CFrame.Angles(0, 0, math.rad(18)) * Util.UPRIGHT)
	add(
		head,
		{ Size = Vector3.new(0.6, 0.2, 0.2) * k, Color = metal, Material = Enum.Material.Metal },
		CFrame.new(0.27 * k, 0.95 * k, 0) * CFrame.Angles(0, 0, math.rad(18))
	)
	-- grumpy eyebrows
	for _, x in ipairs({ -1, 1 }) do
		add(
			head,
			{ Size = Vector3.new(0.4, 0.1, 0.08) * k, Color = Color3.fromRGB(20, 20, 20) },
			CFrame.new(x * 0.22 * k, 0.28 * k, -0.6 * k) * CFrame.Angles(0, 0, x * math.rad(-25))
		)
	end
	-- a banana peel on the lid, for authenticity
	add(
		head,
		{ Size = Vector3.new(0.6, 0.12, 0.25) * k, Color = Color3.fromRGB(240, 220, 60) },
		CFrame.new(-0.3 * k, 0.9 * k, 0.3 * k) * CFrame.Angles(0, 0.6, math.rad(18))
	)
end

function BUILD.AstroRaver(char, add, k)
	local head = char:FindFirstChild("Head")
	local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
	hideHeadStuff(char, false)
	add(head, {
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(2.2, 2.2, 2.2) * k,
		Color = Color3.fromRGB(180, 220, 255),
		Material = Enum.Material.Glass,
		Transparency = 0.55,
	}, CFrame.new(0, 0.1 * k, 0))
	add(head, { Size = Vector3.new(0.1, 1.0, 0.1) * k, Color = Color3.fromRGB(200, 200, 200) }, CFrame.new(0.5 * k, 1.4 * k, 0))
	add(
		head,
		{ Shape = Enum.PartType.Ball, Size = Vector3.new(0.35, 0.35, 0.35) * k, Color = Color3.fromRGB(255, 50, 80), Material = Enum.Material.Neon },
		CFrame.new(0.5 * k, 1.95 * k, 0)
	)
	add(torso, { Size = Vector3.new(1.4, 1.6, 0.8) * k, Color = Color3.fromRGB(235, 235, 240) }, CFrame.new(0, 0, torso.Size.Z / 2 + 0.4 * k))
	for i, c in ipairs({ Color3.fromRGB(60, 255, 120), Color3.fromRGB(255, 60, 200), Color3.fromRGB(60, 200, 255) }) do
		add(
			torso,
			{ Size = Vector3.new(0.25, 0.25, 0.1) * k, Color = c, Material = Enum.Material.Neon },
			CFrame.new((i - 2) * 0.35 * k, 0.2 * k, torso.Size.Z / 2 + 0.82 * k)
		)
	end
end

function BUILD.Banana(char, add, k)
	local head = char:FindFirstChild("Head")
	local root = char:FindFirstChild("HumanoidRootPart")
	hideHeadStuff(char, false)
	local yellow = Color3.fromRGB(255, 225, 60)
	add(root, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(4.6, 2.7, 2.7), Color = yellow }, CFrame.new(0, -0.4, 0) * Util.UPRIGHT)
	add(head, { Shape = Enum.PartType.Ball, Size = Vector3.new(1.7, 1.9, 1.7) * k, Color = yellow }, CFrame.new(0, 0.45 * k, 0.25 * k))
	add(
		head,
		{ Size = Vector3.new(0.4, 0.7, 0.4) * k, Color = Color3.fromRGB(90, 60, 30) },
		CFrame.new(0, 1.55 * k, 0.4 * k) * CFrame.Angles(math.rad(20), 0, 0)
	)
	for _, z in ipairs({ -1.4, -0.2, 1.0 }) do
		add(root, { Size = Vector3.new(0.2, 0.15, 0.5), Color = Color3.fromRGB(110, 80, 30) }, CFrame.new(1.36, z, 0))
	end
end

function BUILD.GlitterUnicorn(char, add, k)
	local head = char:FindFirstChild("Head")
	local root = char:FindFirstChild("HumanoidRootPart")
	hideHeadStuff(char, false)
	local tilt = CFrame.new(0, 0.85 * k, -0.35 * k) * CFrame.Angles(math.rad(-25), 0, 0)
	for i, d in ipairs({ 0.45, 0.32, 0.2, 0.1 }) do
		add(head, {
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.35 * k, d * k, d * k),
			Color = Color3.fromRGB(255, 120, 220),
			Material = Enum.Material.Neon,
		}, tilt * CFrame.new(0, (i - 1) * 0.3 * k, 0) * Util.UPRIGHT)
	end
	for i = 0, 5 do
		add(head, {
			Size = Vector3.new(0.3, 0.5, 0.3) * k,
			Color = Color3.fromHSV(i / 6, 0.7, 1),
		}, CFrame.new(0, (0.55 - i * 0.2) * k, (0.55 + i * 0.03) * k) * CFrame.Angles(math.rad(-20), 0, 0))
	end
	local sparkles = Instance.new("Sparkles")
	sparkles.Name = "SkinSparkles"
	sparkles.SparkleColor = Color3.fromRGB(255, 150, 240)
	sparkles.Parent = root
end

function BUILD.SceneKid(char, add, k)
	local head = char:FindFirstChild("Head")
	hideHeadStuff(char, false)
	local black = Color3.fromRGB(15, 15, 20)
	local pink = Color3.fromRGB(255, 60, 170)
	-- side-swept hair over one eye, with a hot pink streak
	add(head, { Size = Vector3.new(1.15, 0.5, 1.15) * k, Color = black }, CFrame.new(0, 0.48 * k, 0.05 * k))
	add(head, { Size = Vector3.new(0.75, 0.6, 0.15) * k, Color = black }, CFrame.new(-0.2 * k, 0.15 * k, -0.55 * k) * CFrame.Angles(0, 0, math.rad(-20)))
	add(
		head,
		{ Size = Vector3.new(0.15, 0.6, 0.16) * k, Color = pink, Material = Enum.Material.Neon },
		CFrame.new(-0.47 * k, 0.2 * k, -0.56 * k) * CFrame.Angles(0, 0, math.rad(-20))
	)
	-- cat-ear headband
	for _, x in ipairs({ -1, 1 }) do
		add(head, { Size = Vector3.new(0.35, 0.45, 0.12) * k, Color = pink }, CFrame.new(x * 0.35 * k, 0.85 * k, 0) * CFrame.Angles(0, 0, x * math.rad(-20)))
	end
	-- kandi bracelets stacked up both forearms
	for _, armName in ipairs({ "LeftLowerArm", "RightLowerArm", "Left Arm", "Right Arm" }) do
		local arm = char:FindFirstChild(armName)
		if arm then
			for i = 0, 3 do
				add(arm, {
					Size = Vector3.new(arm.Size.X * 1.2, 0.18, arm.Size.Z * 1.2),
					Color = Color3.fromHSV(((i * 2) % 7) / 7, 0.8, 1),
					Material = Enum.Material.Neon,
				}, CFrame.new(0, arm.Size.Y * (0.3 - i * 0.2), 0))
			end
		end
	end
	-- studded belt
	local lower = char:FindFirstChild("LowerTorso") or char:FindFirstChild("Torso")
	if lower then
		add(lower, { Size = Vector3.new(lower.Size.X * 1.06, 0.3, lower.Size.Z * 1.08), Color = black }, CFrame.new(0, lower.Size.Y * 0.3, 0))
		for i = -2, 2 do
			add(
				lower,
				{ Shape = Enum.PartType.Ball, Size = Vector3.new(0.16, 0.16, 0.16), Color = Color3.fromRGB(220, 220, 230), Material = Enum.Material.Metal },
				CFrame.new(i * 0.3, lower.Size.Y * 0.3, -lower.Size.Z * 0.55)
			)
		end
	end
end

function BUILD.MacrameMystic(char, add, k)
	local head = char:FindFirstChild("Head")
	local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
	hideHeadStuff(char, false)
	local cream = Color3.fromRGB(240, 225, 195)
	-- feather headband + round sunglasses
	add(head, { Size = Vector3.new(1.08, 0.18, 1.08) * k, Color = Color3.fromRGB(150, 90, 50) }, CFrame.new(0, 0.3 * k, 0))
	add(
		head,
		{ Size = Vector3.new(0.12, 0.8, 0.25) * k, Color = Color3.fromRGB(240, 240, 240) },
		CFrame.new(0.4 * k, 0.65 * k, 0.4 * k) * CFrame.Angles(0, 0, math.rad(-15))
	)
	for _, x in ipairs({ -1, 1 }) do
		add(head, {
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.06, 0.32, 0.32) * k,
			Color = Color3.fromRGB(120, 60, 160),
			Material = Enum.Material.Glass,
			Reflectance = 0.3,
		}, CFrame.new(x * 0.2 * k, 0.08 * k, -0.6 * k) * CFrame.Angles(0, math.rad(90), 0))
	end
	-- macrame vest with fringe
	add(torso, { Size = torso.Size * Vector3.new(1.06, 0.85, 1.1), Color = cream, Material = Enum.Material.Fabric }, CFrame.new(0, 0.05, 0))
	for i = 0, 7 do
		local x = -torso.Size.X / 2 + 0.15 + i * (torso.Size.X - 0.3) / 7
		add(
			torso,
			{ Size = Vector3.new(0.1, 0.7, 0.1), Color = cream, Material = Enum.Material.Fabric },
			CFrame.new(x, -torso.Size.Y * 0.45 - 0.3, -torso.Size.Z * 0.56)
		)
	end
	-- crystal pendant
	add(torso, {
		Size = Vector3.new(0.25, 0.45, 0.25),
		Color = Color3.fromRGB(180, 100, 255),
		Material = Enum.Material.Neon,
	}, CFrame.new(0, 0.15, -torso.Size.Z * 0.6) * CFrame.Angles(0, math.rad(45), 0))
end

function Skins.apply(char, skinId)
	if not char or not char.Parent then
		return
	end
	local head = char:FindFirstChild("Head")
	if not head then
		return
	end
	restore(char)
	local holder = Instance.new("Folder")
	holder.Name = "SkinParts"
	holder.Parent = char
	local k = head.Size.Y
	local function add(target, props, offset)
		if not target then
			return nil
		end
		props.Parent = holder
		return Util.attach(target, props, offset)
	end
	local build = BUILD[skinId] or BUILD.Rookie
	local ok, err = pcall(build, char, add, k)
	if not ok then
		warn("[DustFest] Skin failed:", skinId, err)
	end
end

return Skins
