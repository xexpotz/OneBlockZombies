-- What everything looks like, as lists of simple parts.
-- One part = { sizeX, sizeY, sizeZ, x, y, z, color, material, light }. Blocks are 4 studs.
-- Optional names: shape = "cyl" (round, lies along Z) or "wedge", rot = { x, y, z } in degrees,
-- Guns are meshes instead, in ReplicatedStorage.Guns (built by guns/ in the project folder). They point
-- along -Z with the grip at the origin. "Slide" and "Mag" move, shots leave from "Muzzle".
local M = Enum.Material
local Guns = game:GetService("ReplicatedStorage"):WaitForChild("Guns")
local Set = require(script.Parent:WaitForChild("BlockSet"))
local Look = {}

local WOOD, DARK, STONE, IRON = "a9743f", "5d3a1c", "7c8085", "d6d9de"

Look.Blocks = {
	dirt = { { 4, 4, 4, 0, 0, 0, "6b4d36", M.Ground } },
	grass = { { 4, 4, 4, 0, 0, 0, "6b4d36", M.Ground }, { 4.08, 0.8, 4.08, 0, 1.64, 0, "6aa63a", M.Grass } },
	log = {
		{ 4, 4, 4, 0, 0, 0, "6b4526", M.Wood },
		{ 3.2, 4.06, 3.2, 0, 0, 0, "c79a5f", M.Wood },
		{ 1.8, 4.1, 1.8, 0, 0, 0, "a87842", M.Wood },
	},
	leaves = { { 4, 4, 4, 0, 0, 0, "3f8a34", M.LeafyGrass } },
	planks = { { 4, 4, 4, 0, 0, 0, "c0894c", M.WoodPlanks } },
	stone = { { 4, 4, 4, 0, 0, 0, STONE, M.Cobblestone } },
	rot = {
		{ 4, 4, 4, 0, 0, 0, "4b5a34", M.Ground },
		{ 4.06, 1.1, 1.3, 0, 0.9, -0.7, "8dbb45", M.Neon },
		{ 1.2, 1, 4.06, -0.6, -0.9, 0, "8dbb45", M.Neon },
	},
	crate = {
		{ 4, 4, 4, 0, 0, 0, "ffbd17", M.SmoothPlastic },
		{ 4.1, 0.5, 4.1, 0, 1.75, 0, "2f4322", M.Metal },
		{ 4.1, 0.5, 4.1, 0, -1.75, 0, "2f4322", M.Metal },
		{ 1.1, 1.4, 4.2, 0, 0.3, 0, "e8c64a", M.Metal },
		{ 4.2, 1.4, 1.1, 0, 0.3, 0, "e8c64a", M.Metal },
	},
	torch = {
		{ 0.6, 2.4, 0.6, 0, -0.8, 0, "5b2f1c", M.Wood },
		{ 0.8, 0.8, 0.8, 0, 0.7, 0, "ffc531", M.Neon, { 24, 1.6, "ff9d3c" } },
		{ 0.45, 0.6, 0.45, 0, 1.3, 0, "ff7a1f", M.Neon },
	},
	table = {
		{ 4, 4, 4, 0, 0, 0, "a8713c", M.WoodPlanks },
		{ 4.1, 0.7, 4.1, 0, 1.68, 0, "d99a55", M.Wood },
		{ 0.95, 0.12, 0.95, -1.05, 2.03, -1.05, "8f5b2d", M.Wood },
		{ 0.95, 0.12, 0.95, 0, 2.03, -1.05, "8f5b2d", M.Wood },
		{ 0.95, 0.12, 0.95, 1.05, 2.03, -1.05, "8f5b2d", M.Wood },
		{ 0.95, 0.12, 0.95, -1.05, 2.03, 0, "8f5b2d", M.Wood },
		{ 0.95, 0.12, 0.95, 0, 2.03, 0, "8f5b2d", M.Wood },
		{ 0.95, 0.12, 0.95, 1.05, 2.03, 0, "8f5b2d", M.Wood },
		{ 0.95, 0.12, 0.95, -1.05, 2.03, 1.05, "8f5b2d", M.Wood },
		{ 0.95, 0.12, 0.95, 0, 2.03, 1.05, "8f5b2d", M.Wood },
		{ 0.95, 0.12, 0.95, 1.05, 2.03, 1.05, "8f5b2d", M.Wood },
		{ 3, 1.1, 0.2, 0, 0.55, -2, "c98c4b", M.Wood },
		{ 3, 1.1, 0.2, 0, -0.8, -2, "c98c4b", M.Wood },
		{ 0.9, 0.25, 0.2, 0, 0.55, -2.12, DARK, M.Metal },
		{ 0.9, 0.25, 0.2, 0, -0.8, -2.12, DARK, M.Metal },
	},
	furnace = {
		{ 4, 4, 4, 0, 0, 0, "a8443a", M.Brick },
		{ 4.12, 0.5, 4.12, 0, 1.8, 0, "7e2f2a", M.Brick },
		{ 2.6, 2, 0.2, 0, -0.5, -2, "1a1212", M.SmoothPlastic },
		{ 3, 0.4, 0.35, 0, 0.7, -2.05, "d0695c", M.Brick },
		{ 3, 0.4, 0.35, 0, -1.6, -2.05, "d0695c", M.Brick },
		{ 1.6, 0.6, 0.25, 0, -1.1, -2.02, "ff8a2a", M.Neon, { 12, 1, "ff8a2a" } },
		{ 1.6, 0.1, 1.6, 0, 2.06, 0, "241616", M.SmoothPlastic },
	},
	-- Minecraft's size: 14 of a block's 16 pixels each way, standing on the floor of its cell; latch 2 x 4 x 1 pixels
	chest = {
		{3.5,3.5,3.5,0,-.25,0,"a56925"},
		{3.514,.21,3.514,0,.297,0,"261b0f"},
		{3.52,.21,3.52,0,1.395,0,"3c3020"},
		{3.52,.21,3.52,0,-1.895,0,"251b11"},
		{.5,1,.25,0,.205,-1.875,"747479"},
		{.46,.21,.27,0,.62,-1.88,"c7c6be"},
		{.21,.77,.03,.12,.13,-2.01,"a2a1a0"},
		{.23,.38,.03,-.12,-.05,-2.01,"545458"},
	},
	lamp = {
		{ 4, 4, 4, 0, 0, 0, "ffd87a", M.Neon, { 34, 1.6, "ffd08a" } },
		{ 4.1, 0.6, 4.1, 0, 1.75, 0, "4a4038", M.Slate },
		{ 4.1, 0.6, 4.1, 0, -1.75, 0, "4a4038", M.Slate },
	},
	-- the Scrap Vault: a riveted safe with a dial on every side
	vault = {
		{ 4, 4, 4, 0, 0, 0, "3d5a5c", M.DiamondPlate },
		{ 4.14, 0.55, 4.14, 0, 1.75, 0, "b56a35", M.CorrodedMetal },
		{ 4.14, 0.55, 4.14, 0, -1.75, 0, "b56a35", M.CorrodedMetal },
		{ 2.4, 2.4, 4.2, 0, 0, 0, "24383a", M.Metal, shape = "cyl" },
		{ 2.4, 2.4, 4.2, 0, 0, 0, "24383a", M.Metal, shape = "cyl", rot = { 0, 90, 0 } },
		{ 2.4, 2.4, 4.2, 0, 0, 0, "24383a", M.Metal, shape = "cyl", rot = { 90, 0, 0 } },
		{ 1.9, 0.3, 4.36, 0, 0, 0, "ffc145", M.Neon },
		{ 0.3, 1.9, 4.36, 0, 0, 0, "ffc145", M.Neon },
		{ 4.36, 0.3, 1.9, 0, 0, 0, "ffc145", M.Neon },
		{ 4.36, 1.9, 0.3, 0, 0, 0, "ffc145", M.Neon },
		{ 1.9, 4.36, 0.3, 0, 0, 0, "ffc145", M.Neon },
		{ 0.3, 4.36, 1.9, 0, 0, 0, "ffc145", M.Neon },
	},
	-- what the airship lowers
	supply = {}, -- built below
	ice = { { 4, 4, 4, 0, 0, 0, "a9d8ea", M.Ice }, { 4.06, 0.7, 4.06, 0, 1.68, 0, "eef7fa", M.Snow } },
	cinder = {
		{ 4, 4, 4, 0, 0, 0, "38302f", M.Basalt },
		{ 4.05, 0.25, 1.6, 0, 0.6, 0.5, "e2571f", M.Neon },
		{ 1.4, 0.25, 4.05, -0.5, -0.8, 0, "e2571f", M.Neon },
	},
	crystal = {
		{ 4, 4, 4, 0, 0, 0, "2b4a55", M.Slate },
		{ 1.1, 1.9, 4.2, 0.7, 0.4, 0, "66e0d0", M.Glass },
		{ 4.2, 1.6, 1, 0, -0.5, -0.8, "66e0d0", M.Glass },
		{ 1.2, 4.2, 1.2, -0.6, 0, 0.5, "9ff5e6", M.Neon },
	},
	plate = {
		{ 4, 4, 4, 0, 0, 0, "5d6b70", M.DiamondPlate },
		{ 4.08, 0.4, 4.08, 0, 1.7, 0, "8a4f2c", M.CorrodedMetal },
		{ 4.08, 0.4, 4.08, 0, -1.7, 0, "8a4f2c", M.CorrodedMetal },
	},
	-- island-only blocks
	bricks = { { 4, 4, 4, 0, 0, 0, "43306e", M.Brick } },
	pinklamp = { { 4, 4, 4, 0, 0, 0, "ff7ad9", M.Neon, { 30, 1.5, "ff7ad9" } } },
	mushcap = { { 4, 4, 4, 0, 0, 0, "c22a22", M.SmoothPlastic } },
	cryptbricks = { { 4, 4, 4, 0, 0, 0, "43306e", M.Brick } },
	prop = { { 4, 4, 4, 0, 0, 0, "a9743f", M.Wood } },
	purpleleaf = { { 4, 4, 4, 0, 0, 0, "7a3fb0", M.LeafyGrass } },
}

-- The airship's crate: planks in a dark iron frame, copper corners, a painted parachute on every side, a beacon.
-- Parts that show on two opposite sides are one bar through the middle.
do
	local list = { { 3, 3, 3, 0, 0, 0, "38210f", M.SmoothPlastic } }
	local function add(...)
		table.insert(list, { ... })
	end
	local function sides(w, h, deep, x, y, color, mat) -- the same on all four sides
		add(w, h, deep, x, y, 0, color, mat or M.SmoothPlastic)
		add(deep, h, w, 0, y, -x, color, mat or M.SmoothPlastic)
	end
	for n, tone in { "7d4e24", "8f5c2c", "71451f", "966331", "835327" } do
		add(3.1, 0.52, 3.1, 0, (n - 3) * 0.57, 0, tone, M.SmoothPlastic)
	end
	for _, x in { -1.45, 1.45 } do
		for _, z in { -1.45, 1.45 } do
			add(0.4, 3, 0.4, x, 0, z, "2c343b", M.Metal)
			for _, y in { -1.42, 1.42 } do
				add(0.66, 0.6, 0.66, x, y, z, "9a4a1c", M.Metal)
			end
		end
		for _, y in { -1.42, 1.42 } do
			add(3, 0.38, 0.4, 0, y, x, "2c343b", M.Metal)
			add(0.4, 0.38, 3, x, y, 0, "2c343b", M.Metal)
			sides(0.16, 0.16, 3.62, x, y, "d6a05c") -- rivets
		end
	end
	-- the painted sign
	sides(2.06, 1.86, 3.16, 0, 0, "c9b283")
	sides(1.86, 1.66, 3.2, 0, 0, "1a5a57")
	local px = 0.16
	for row, line in {
		"..ooooo..",
		".oowwwoo.",
		"ooowwwooo",
		"o.......o",
		".o.....o.",
		"..o...o..",
		"...bbb...",
		"...bbb...",
	} do
		local at = 1
		while at <= 9 do
			local c, last = line:sub(at, at), at
			while last < 9 and line:sub(last + 1, last + 1) == c do
				last += 1
			end
			if c ~= "." then
				local color = c == "w" and "dccba6" or c == "b" and "ffc145" or row > 3 and "c9b283" or "c44a1a"
				sides((last - at + 1) * px, px, 3.24, ((at + last) / 2 - 5) * px, (4.5 - row) * px, color)
			end
			at = last + 1
		end
	end
	-- lid, straps, latches
	add(3.04, 0.2, 3.04, 0, 1.6, 0, "1a5a57", M.SmoothPlastic)
	add(2.3, 0.08, 2.3, 0, 1.72, 0, "226d69", M.SmoothPlastic)
	sides(0.34, 0.5, 3.4, 0, 1.38, "ffc145", M.Metal)
	sides(0.14, 0.2, 3.46, 0, 1.32, "4a3410")
	-- beacon
	add(1, 0.16, 1, 0, 1.82, 0, "2c343b", M.Metal)
	add(0.5, 0.42, 0.5, 0, 2.1, 0, "ffc145", M.Neon, { 18, 1.4, "ffc145" })
	for _, x in { -0.32, 0.32 } do
		for _, z in { -0.32, 0.32 } do
			add(0.1, 0.46, 0.1, x, 2.1, z, "9a4a1c", M.Metal)
		end
	end
	add(0.78, 0.12, 0.78, 0, 2.37, 0, "9a4a1c", M.Metal)
	Look.Blocks.supply = list
end

local function ore(speck)
	local list = { { 4, 4, 4, 0, 0, 0, STONE, M.Slate } }
	for _, p in { { 1, 1 }, { -1.1, 0.5 }, { 0.3, -1.1 }, { -0.7, -0.4 } } do
		table.insert(list, { 0.8, 0.8, 4.1, p[1], p[2], 0, speck, M.SmoothPlastic })
		table.insert(list, { 4.1, 0.8, 0.8, 0, p[2], -p[1], speck, M.SmoothPlastic })
		table.insert(list, { 0.8, 4.1, 0.8, p[2], 0, p[1], speck, M.SmoothPlastic })
	end
	return list
end
Look.Blocks.coalore = ore("1d1f24")
Look.Blocks.ironore = ore("e2a77e")
Look.Blocks.emeraldore = ore("27d86a")
Look.Blocks.emberore = ore("ff7a2a")

-- Zombie bodies. Each limb: name = { list of parts }, with "pivot" where it swings.
-- Feet are at y = 0, the front is -Z.
local function body(o)
	local skin, shirt, pants = o.skin, o.shirt, o.pants
	local eye = o.eye or "ff3b30"
	return {
		torso = {
			{ 2, 2.2, 1.1, 0, 3.2, 0, shirt, M.Fabric },
			{ 0.7, 0.8, 1.14, 0.45, 2.8, 0, skin, M.SmoothPlastic },
			{ 2.04, 0.3, 1.14, 0, 2.15, 0, pants, M.Fabric },
		},
		head = {
			{ 1.6, 1.6, 1.6, 0, 5.1, 0, skin, M.SmoothPlastic },
			{ 0.36, 0.36, 0.1, -0.38, 5.2, -0.8, eye, M.Neon },
			{ 0.36, 0.36, 0.1, 0.38, 5.2, -0.8, eye, M.Neon },
			{ 0.8, 0.28, 0.1, 0.1, 4.62, -0.8, "2a0f10", M.SmoothPlastic },
			{ 1.68, 0.4, 1.68, 0, 5.8, 0.02, o.hair or "2b2620", M.Fabric },
		},
		armL = {
			{ 0.8, 0.9, 0.8, -1.42, 3.85, 0, shirt, M.Fabric },
			{ 0.75, 1.5, 0.75, -1.42, 2.7, 0, skin, M.SmoothPlastic },
		},
		armR = {
			{ 0.8, 0.9, 0.8, 1.42, 3.85, 0, shirt, M.Fabric },
			{ 0.75, 1.5, 0.75, 1.42, 2.7, 0, skin, M.SmoothPlastic },
		},
		legL = { { 0.92, 2.1, 0.95, -0.5, 1.05, 0, pants, M.Fabric } },
		legR = { { 0.92, 2.1, 0.95, 0.5, 1.05, 0, pants, M.Fabric } },
	}
end
Look.Pivots = {
	torso = Vector3.new(0, 2.2, 0),
	head = Vector3.new(0, 4.3, 0),
	armL = Vector3.new(-1.4, 4.1, 0),
	armR = Vector3.new(1.4, 4.1, 0),
	legL = Vector3.new(-0.5, 2.1, 0),
	legR = Vector3.new(0.5, 2.1, 0),
}
local function add(b, limb, ...)
	for _, p in { ... } do
		table.insert(b[limb], p)
	end
	return b
end
local function beast(coat, spot, snout)
	return {
		torso = { { 1.9, 1.7, 3.2, 0, 2.2, 0, coat, M.Fabric }, { 1.94, 0.9, 1, 0, 2.5, 0.5, spot, M.Fabric } },
		head = {
			{ 1.4, 1.4, 1.2, 0, 2.9, -2.1, coat, M.Fabric },
			{ 0.8, 0.5, 0.3, 0, 2.6, -2.75, snout, M.SmoothPlastic },
			{ 0.2, 0.25, 0.1, -0.4, 3.1, -2.72, "161616", M.SmoothPlastic },
			{ 0.2, 0.25, 0.1, 0.4, 3.1, -2.72, "161616", M.SmoothPlastic },
		},
		armL = { { 0.6, 1.4, 0.6, -0.6, 0.7, -1.1, coat, M.Fabric } },
		armR = { { 0.6, 1.4, 0.6, 0.6, 0.7, -1.1, coat, M.Fabric } },
		legL = { { 0.6, 1.4, 0.6, -0.6, 0.7, 1.1, coat, M.Fabric } },
		legR = { { 0.6, 1.4, 0.6, 0.6, 0.7, 1.1, coat, M.Fabric } },
	}
end
Look.Mobs = {
	Walker = body({ skin = "6f9a4e", shirt = "35506e", pants = "2d2f3a" }),
	Runner = body({ skin = "a3a06a", shirt = "8c2f2a", pants = "3a3230", eye = "ffd23b" }),
	Crawler = body({ skin = "7f8f5a", shirt = "5a4a33", pants = "33291f" }),
	Stalker = body({ skin = "2b2d33", shirt = "191a1f", pants = "131418", eye = "ffffff", hair = "101114" }),
	Brute = add(
		body({ skin = "5b7d43", shirt = "6b4a2a", pants = "2a2420" }),
		"torso",
		{ 2.8, 1.2, 1.7, 0, 3.9, 0, "5b7d43", M.SmoothPlastic },
		{ 2.9, 0.3, 1.8, 0, 3.4, 0, "8b8f96", M.Metal }
	),
	Sporeling = add(
		body({ skin = "e8dcc0", shirt = "d9cba8", pants = "b7a77f", eye = "59ff7a" }),
		"head",
		{ 3, 0.9, 3, 0, 6.1, 0, "c9362f", M.SmoothPlastic },
		{ 2, 0.7, 2, 0, 6.8, 0, "c9362f", M.SmoothPlastic },
		{ 0.7, 0.2, 0.7, 0.8, 6.6, -0.9, "fff4e2", M.SmoothPlastic },
		{ 0.7, 0.2, 0.7, -0.9, 6.6, 0.6, "fff4e2", M.SmoothPlastic }
	),
	Gravekeeper = add(
		add(
			body({ skin = "8c9a86", shirt = "23262b", pants = "17191c", eye = "5cf0ff" }),
			"head",
			{ 2.7, 0.25, 2.7, 0, 5.95, 0, "15161a", M.Fabric },
			{ 1.6, 1.3, 1.6, 0, 6.6, 0, "15161a", M.Fabric }
		),
		"armR",
		{ 0.3, 0.3, 5, 1.42, 1.9, -1.4, "6a4322", M.Wood },
		{ 1.2, 0.25, 1.5, 1.42, 1.9, -4.4, "8c9198", M.Metal },
		{ 0.4, 0.4, 0.4, 1.42, 1.5, 0.8, "f5c542", M.Neon }
	),
	King = add(
		add(
			body({ skin = "5a7a4a", shirt = "4a2a78", pants = "2a1a45", eye = "ff4fd8" }),
			"head",
			{ 1.9, 0.5, 1.9, 0, 6, 0, "f5c542", M.Metal },
			{ 0.4, 0.7, 0.4, -0.75, 6.5, -0.75, "f5c542", M.Metal },
			{ 0.4, 0.9, 0.4, 0, 6.6, -0.75, "ff4fd8", M.Neon },
			{ 0.4, 0.7, 0.4, 0.75, 6.5, -0.75, "f5c542", M.Metal },
			{ 0.4, 0.7, 0.4, -0.75, 6.5, 0.75, "f5c542", M.Metal },
			{ 0.4, 0.7, 0.4, 0.75, 6.5, 0.75, "f5c542", M.Metal }
		),
		"torso",
		{ 2.4, 3.6, 0.2, 0, 2.5, 0.75, "8a1f4a", M.Fabric },
		{ 3.2, 0.6, 1.5, 0, 4.2, 0, "f5c542", M.Metal }
	),
	Pig = beast("f0a6a0", "e2918b", "d97f7a"),
	Cow = beast("3a2b22", "efe8dc", "e0b6a4"),
}

function Look.color(hex)
	return Color3.fromHex(hex)
end

function Look.part(p, scale)
	scale = scale or 1
	local part: any = Instance.new(p.shape == "wedge" and "WedgePart" or "Part")
	if p.shape == "cyl" then
		part.Shape = Enum.PartType.Cylinder
		part.Size = Vector3.new(p[3], p[1], p[2]) * scale
	else
		part.Size = Vector3.new(p[1], p[2], p[3]) * scale
	end
	part.Name = p.tag or "Part"
	part.Color = Color3.fromHex(p[7])
	part.Material = p[8] or M.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Anchored = true
	if p[9] then
		local light = Instance.new("PointLight")
		light.Range, light.Brightness, light.Color = p[9][1], p[9][2], Color3.fromHex(p[9][3])
		light.Parent = part
	end
	return part
end

-- Where a listed part sits inside its model.
function Look.offset(p, scale)
	local cf = CFrame.new(Vector3.new(p[4], p[5], p[6]) * (scale or 1))
	if p.rot then
		cf *= CFrame.Angles(math.rad(p.rot[1]), math.rad(p.rot[2]), math.rad(p.rot[3]))
	end
	-- Roblox cylinders lie along X; ours lie along Z
	return p.shape == "cyl" and cf * CFrame.Angles(0, math.pi / 2, 0) or cf
end

-- Move a block together with the details hanging off it.
function Look.move(main, cf)
	local back = main.CFrame:Inverse()
	for _, p in main:GetChildren() do
		if p:IsA("BasePart") then
			p.CFrame = cf * (back * p.CFrame)
		end
	end
	main.CFrame = cf
end

-- A placeable block: the first part is the solid one, details hang off it.
function Look.block(id, cf)
	local main = Set.part(id) -- a real model, when there is one
	if main then
		local tuft = main:FindFirstChild("Tuft")
		if tuft then -- turn the sprays a different way in every spot
			local at = cf.Position
			local turn = math.noise(at.X * 0.37 + 0.5, at.Y * 0.41, at.Z * 0.39) * 9
			tuft.CFrame = main.CFrame * CFrame.Angles(0, turn, 0)
		end
		Look.move(main, cf)
		return main
	end
	for i, p in Look.Blocks[id] do
		local part = Look.part(p)
		part.CFrame = cf * Look.offset(p)
		if i == 1 then
			main = part
			main.Name = id
		else
			part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
			part.Parent = main
		end
	end
	return main
end

-- Any item as a loose model around its own origin (icons, hands, first person view).
local Art=require(script.Parent:WaitForChild("PixelArt"))
-- Like in Minecraft, anything that isn't a block is its picture, one pixel thick. So is the torch.
function Look.flat(id)
	return id == "torch" or not Look.Blocks[id] and not Guns:FindFirstChild(id)
end
local FLAT = 2.38 -- studs across the 16 pixels
local Skins = require(script.Parent:WaitForChild("GunSkins"))
function Look.item(id, scale, skin)
	scale = scale or 1
	local model = Instance.new("Model")
	model.Name = id
	local gun = Skins.model(id, skin) or Guns:FindFirstChild(id)
	if gun then
		for _, p in gun:GetChildren() do
			local part = p:Clone()
			part.Size *= scale
			part.CFrame = CFrame.new(p.Position * scale) * p.CFrame.Rotation
			part.Parent = model
		end
		model.WorldPivot = CFrame.new()
		return model
	end
	if Look.flat(id) then
		-- the picture's front faces +Z, its middle is the origin
		local px = FLAT * scale / 16
		for _, r in Art.runs(id) do
			local part = Instance.new("Part")
			part.Size = Vector3.new(r[3], 1, 1) * px
			part.CFrame = CFrame.new((r[1] + r[3] / 2 - 8) * px, (r[2] - 7.5) * px, 0)
			part.Color, part.Material = r[4], M.SmoothPlastic
			part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
			part.Anchored = true
			part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
			part.Parent = model
		end
		if id == "torch" then
			local light = Instance.new("PointLight")
			light.Range, light.Brightness, light.Color = 24, 1.6, Color3.fromHex("ff9d3c")
			light.Parent = model:FindFirstChildOfClass("Part")
		end
		model.WorldPivot = CFrame.new()
		return model
	end
	local shrink = 0.35
	local mesh = Set.part(id)
	if mesh then
		mesh.Size *= scale * shrink
		mesh:ClearAllChildren()
		mesh.CanCollide, mesh.CanQuery, mesh.CanTouch, mesh.CastShadow = false, false, false, false
		mesh.Parent = model
		model.WorldPivot = CFrame.new()
		return model
	end
	for idx, p in Look.Blocks[id] do
		local part = Look.part(p, scale * shrink)
		-- before the early exit below: a solid loose item shoves players off their island
		part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
		if idx==1 and Look.Blocks[id] and Art.block(part,id) and id~="chest" and id~="plate" then part.Parent=model break end
		part.CFrame = Look.offset(p, scale * shrink)
		part.Parent = model
	end
	model.WorldPivot = CFrame.new()
	return model
end

for id,m in require(script.Parent:WaitForChild("Materials")) do
 Look.Blocks[id]={{4,4,4,0,0,0,m.color,Enum.Material.SmoothPlastic}}
end
return Look

