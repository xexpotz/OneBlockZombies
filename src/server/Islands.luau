-- Builds the islands you can see in Workspace.Islands. Run once in Edit mode; after that the
-- models are normal parts you can move and edit. Attributes the game reads:
--   Solid = true      zombies and players can stand on it, cannot be broken
--   Block = "log"     a normal breakable block
--   Use = "trader"    gets an interaction prompt
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local C = require(Shared.Config)
local Look = require(Shared.Look)
local Set = require(Shared.BlockSet)
local M = Enum.Material
local B = C.Block
local Islands = {}

local GROUND = {
	castle = { "5b3a86", "3b2a55", "2a2140" },
	dead = { "6d6a3c", "5a4430", "3c3a3a" },
	ruin = { "53703f", "5a4430", "45484c" },
	mushroom = { "7fb54a", "8a4a34", "54443d" },
	skydock = { "7d9a5a", "6b4d36", "5c5550" },
	wreck = { "8a7a4e", "6a4c34", "4a4442" },
}

local function at(x, y, z)
	return Vector3.new(x * B, C.BaseY + y * B, z * B)
end

function Islands.build(def)
	local model = Instance.new("Model")
	model.Name = def.id
	model:SetAttribute("Title", def.name)
	local rng = Random.new(#def.id * 97 + def.x * 7 + def.z)
	local seed = rng:NextNumber(0, 500)
	local ground = GROUND[def.id] or { "6aa63a", "6b4d36", "55595e" }

	local function put(size, pos, color, mat, props)
		local p = Look.part({ size.X, size.Y, size.Z, 0, 0, 0, color, mat })
		p.Position = pos
		for k, v in props or {} do
			if k == "CanCollide" or k == "CanQuery" or k == "CastShadow" or k == "Name" or k == "Transparency" then
				(p :: any)[k] = v
			elseif k == "CFrame" then
				p.CFrame = v
			else
				p:SetAttribute(k, v)
			end
		end
		p.Parent = model
		return p
	end
	-- box of whole cells
	local function box(x, y, z, w, h, d, color, mat)
		return put(
			Vector3.new(w, h, d) * B,
			at(def.x + x + (w - 1) / 2, y + (h - 1) / 2, def.z + z + (d - 1) / 2),
			color,
			mat,
			{ Solid = true }
		)
	end
	local function deco(sx, sy, sz, x, y, z, color, mat, props)
		return put(Vector3.new(sx, sy, sz), at(def.x, 0, def.z) + Vector3.new(x, y + B / 2, z), color, mat, props)
	end
	local function block(id, x, y, z, yaw)
		local p = Look.block(id, CFrame.new(at(def.x + x, y, def.z + z)) * CFrame.Angles(0, math.rad(yaw or 0), 0))
		p:SetAttribute("Block", id)
		p.Parent = model
		return p
	end
	local function inside(x, z, shrink)
		local d = math.sqrt(x * x + z * z)
		local wobble = math.noise(x * 0.45 + seed, z * 0.45, seed) * 1.6
		return d <= def.r + 0.35 + wobble * (def.r > 7 and 0.6 or 1) - shrink
	end
	-- ground: strips of cells, narrower and rockier the deeper it goes
	for layer = 0, 5 do
		local shrink = layer <= 1 and 0 or (layer - 1) * def.r / 4.6
		for z = -def.r - 2, def.r + 2 do
			local start
			for x = -def.r - 2, def.r + 3 do
				local solid = inside(x, z, shrink)
				if solid and not start then
					start = x
				elseif not solid and start then
					local w = x - start
					local pos = at(def.x + start + (w - 1) / 2, -layer, def.z + z)
					if layer == 0 then
						put(
							Vector3.new(w * B, B - 0.9, B),
							pos - Vector3.new(0, 0.45, 0),
							ground[2],
							M.Ground,
							{ Solid = true }
						)
						put(Vector3.new(w * B + 0.24, 0.9, B + 0.1), pos + Vector3.new(0, 1.55, 0), ground[1], M.Grass)
					elseif layer == 1 then
						put(Vector3.new(w * B, B, B), pos, ground[2], M.Ground)
					else
						put(Vector3.new(w * B, B, B), pos, ground[3], layer % 2 == 0 and M.Rock or M.Slate)
					end
					start = nil
				end
			end
		end
	end

	local function tree(x, z, height, leaf)
		for y = 1, height do
			block("log", x, y, z)
		end
		if not leaf then
			return
		end
		for dy = 0, 2 do
			local r = dy == 2 and 1 or 2
			for dx = -r, r do
				for dz = -r, r do
					local corner = math.abs(dx) == r and math.abs(dz) == r
					local trunk = dx == 0 and dz == 0 and dy == 0
					if not corner and not trunk and rng:NextNumber() < 0.93 then
						block(leaf, x + dx, height + dy, z + dz)
					end
				end
			end
		end
	end
	local function chest(x, z, yaw)
		local p = Look.block("chest", CFrame.new(at(def.x + x, 1, def.z + z)) * CFrame.Angles(0, math.rad(yaw or 0), 0))
		p:SetAttribute("Solid", true)
		p:SetAttribute("Use", "loot")
		p.Name = "LootChest"
		p.Parent = model
	end
	local function torch(x, z, y)
		block("torch", x, y or 1, z)
	end
	local function flowers(n, colors)
		for _ = 1, n do
			local x, z = rng:NextNumber(-def.r, def.r) * 0.7, rng:NextNumber(-def.r, def.r) * 0.7
			local color = colors[rng:NextInteger(1, #colors)]
			local loose = { CanCollide = false, CanQuery = false }
			deco(0.2, 1, 0.2, x * B, 0.5, z * B, "3f8a34", M.Grass, loose)
			deco(0.7, 0.5, 0.7, x * B, 1.1, z * B, color, M.SmoothPlastic, loose)
		end
	end
	local function mushroom(x, z, h, r, color)
		put(
			Vector3.new(3, h * B, 3),
			at(def.x + x, (h + 1) / 2, def.z + z),
			"efe6d0",
			M.SmoothPlastic,
			{ Solid = true }
		)
		local top = at(def.x + x, h + 1, def.z + z)
		put(Vector3.new(r * 2 * B, 3, r * 2 * B), top, color, M.SmoothPlastic)
		put(Vector3.new((r * 2 - 1.6) * B, 3, (r * 2 - 1.6) * B), top + Vector3.new(0, 2.6, 0), color, M.SmoothPlastic)
		put(
			Vector3.new((r * 2 - 0.6) * B, 1, (r * 2 - 0.6) * B),
			top - Vector3.new(0, 1.9, 0),
			"f6d9b8",
			M.SmoothPlastic
		)
		for i = 1, 5 do
			local a = i * 1.25
			local off = Vector3.new(math.cos(a), 0, math.sin(a)) * (r - 0.45) * B
			put(Vector3.new(1.4, 0.4, 1.4), top + off + Vector3.new(0, 1.6, 0), "fff4e2", M.SmoothPlastic)
		end
	end

	local id = def.id
	if id == "oak" then
		tree(0, 1, 4, "leaves")
		tree(-2, -2, 3, "leaves")
		chest(2, 0, 0)
		torch(2, -2)
		flowers(8, { "ffd54a", "f25f5c", "ffffff" })
		-- a survivor's camp: fire ring, split-log seats and a canvas lean-to
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2
			deco(
				0.9,
				0.7,
				0.9,
				7 + math.cos(a) * 1.8,
				0.3,
				8 + math.sin(a) * 1.8,
				i % 2 == 0 and "7a7f82" or "5f6466",
				M.Slate
			)
		end
		deco(1.8, 0.4, 0.4, 7, 0.4, 8, "4a2d18", M.Wood)
		deco(0.4, 0.4, 1.8, 7, 0.6, 8, "4a2d18", M.Wood)
		local fire = deco(0.8, 1, 0.8, 7, 1.1, 8, "ff9a3c", M.Neon, { CanCollide = false })
		local warm = Instance.new("PointLight")
		warm.Color, warm.Range, warm.Brightness = Color3.fromHex("ff9d3c"), 22, 1.6
		warm.Parent = fire
		deco(4, 1.1, 1.3, 7, 0.5, 12, "7a5230", M.Wood)
		deco(1.3, 1.1, 4, 11, 0.5, 8, "7a5230", M.Wood)
		local canvas = deco(6, 0.3, 6, -8, 2.6, 7, "c9b48a", M.Fabric)
		canvas.CFrame *= CFrame.Angles(0, 0, math.rad(35))
		deco(0.4, 4.6, 0.4, -5.6, 2.3, 4.4, "6a4322", M.Wood)
		deco(0.4, 4.6, 0.4, -5.6, 2.3, 9.6, "6a4322", M.Wood)
		deco(3, 0.5, 5, -8, 0.25, 7, "8a3f34", M.Fabric)
	elseif id == "farm" then
		tree(-3, 2, 3, "leaves")
		-- wheat field
		put(Vector3.new(4 * B, 0.3, 3 * B), at(def.x + 2.5, 0, def.z - 2) + Vector3.new(0, 2.1, 0), "4d3220", M.Mud)
		for gx = 0, 15 do
			for gz = 0, 5 do
				local loose = { CanCollide = false, CanQuery = false, CastShadow = false }
				deco(
					0.35,
					rng:NextNumber(1.8, 2.8),
					0.35,
					(1.15 + gx * 0.24) * B,
					1.2,
					(-3.2 + gz * 0.48) * B,
					"e0b64a",
					M.Grass,
					loose
				)
			end
		end
		-- fence
		for i = -3, 3 do
			deco(0.6, 3, 0.6, i * B, 1.5, 3.6 * B, "a9743f", M.Wood)
		end
		deco(6 * B, 0.4, 0.3, 0, 2.4, 3.6 * B, "c0894c", M.Wood)
		deco(6 * B, 0.4, 0.3, 0, 1.2, 3.6 * B, "c0894c", M.Wood)
		chest(-2, -2, 180)
		torch(-1, -3)
		torch(3, 1)
		-- windmill
		for i = 0, 5 do
			local w = 6 - i * 0.55
			local color = i % 2 == 0 and "d9cdb2" or "cbbd9e"
			deco(w, 2.6, w, -15, 1.3 + i * 2.6, 0, color, M.WoodPlanks)
		end
		deco(4.4, 1, 4.4, -15, 16, 0, "8a3f34", M.Slate)
		deco(2.8, 1, 2.8, -15, 17, 0, "8a3f34", M.Slate)
		deco(1.6, 3.2, 0.3, -15, 1.6, -3, "5d3a1c", M.Wood)
		deco(0.8, 0.8, 2.4, -15, 13.2, -2.6, "5d3a1c", M.Wood)
		for i = 0, 3 do
			local turn = CFrame.Angles(0, 0, math.rad(20 + i * 90))
			local hub = CFrame.new(at(def.x, 0, def.z) + Vector3.new(-15, 13.2 + B / 2, -3.8)) * turn
			put(Vector3.new(0.4, 9, 0.3), Vector3.zero, "5d3a1c", M.Wood, { CFrame = hub * CFrame.new(0, 4.5, 0) })
			put(Vector3.new(2, 6.6, 0.15), Vector3.zero, "efe6d0", M.Fabric, { CFrame = hub * CFrame.new(1, 5.4, 0.1) })
		end
		-- scarecrow
		deco(0.4, 5, 0.4, 10, 2.5, 2, "6a4322", M.Wood)
		deco(4.4, 0.4, 0.4, 10, 3.6, 2, "6a4322", M.Wood)
		deco(1.8, 2, 0.9, 10, 3, 2, "4f7f7c", M.Fabric)
		deco(1.3, 1.3, 1.3, 10, 5.1, 2, "d9b56a", M.Fabric)
		deco(2.4, 0.25, 2.4, 10, 5.8, 2, "8a6a3a", M.Fabric)
		deco(1.2, 0.8, 1.2, 10, 6.2, 2, "8a6a3a", M.Fabric)
	elseif id == "skydock" then
		-- mooring mast
		for i = 0, 6 do
			deco(
				2.6 - i * 0.25,
				3.4,
				2.6 - i * 0.25,
				-8,
				1.7 + i * 3.4,
				6,
				i % 2 == 0 and "8a4f2c" or "5d6b70",
				M.Metal
			)
		end
		deco(7, 0.5, 0.8, -5, 22, 6, "5d6b70", M.Metal)
		local beacon = deco(1.4, 1.6, 1.4, -8, 24.6, 6, "ffc145", M.Neon)
		local glow = Instance.new("PointLight")
		glow.Color, glow.Range, glow.Brightness = Color3.fromHex("ffc97a"), 50, 2
		glow.Parent = beacon
		-- pier that hangs over the edge
		for i = 0, 5 do
			box(5 + i, 0, 0, 1, 1, 1, i % 2 == 0 and "9a6233" or "8a552b", M.WoodPlanks)
		end
		for _, x in { 22, 30, 38 } do
			deco(0.6, 3.4, 0.6, x, 1.7, -1.7, "5d3a1c", M.Wood)
			deco(0.6, 3.4, 0.6, x, 1.7, 1.7, "5d3a1c", M.Wood)
		end
		-- the gun drum: a big upright cylinder in a frame
		deco(9, 0.6, 5, 0, 0.3, -4, "5d6b70", M.DiamondPlate)
		deco(0.9, 9, 1.4, -4, 4.8, -4, "8a4f2c", M.CorrodedMetal)
		deco(0.9, 9, 1.4, 4, 4.8, -4, "8a4f2c", M.CorrodedMetal)
		deco(9.4, 0.9, 1.8, 0, 9.6, -4, "8a4f2c", M.CorrodedMetal)
		local mid = at(def.x, 0, def.z) + Vector3.new(0, 5 + B / 2, -4)
		local function round(d, len, x, y, z, color, mat)
			local p = Look.part({ d, d, len, 0, 0, 0, color, mat, shape = "cyl" })
			p.CFrame = CFrame.new(mid + Vector3.new(x, y, z)) * CFrame.Angles(0, math.pi / 2, 0)
			p.Parent = model
			return p
		end
		local wheel = round(7, 2, 0, 0, 0, "3d5a5c", M.Metal)
		wheel:SetAttribute("Use", "armory")
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2
			round(1.7, 2.2, math.cos(a) * 2.4, math.sin(a) * 2.4, 0, "14161a", M.Metal)
		end
		round(1.6, 2.5, 0, 0, 0, "ffc145", M.Neon)
		deco(0.8, 1.4, 0.8, 0, 9.4, -5.2, "ffc145", M.Neon)
		block("crate", 3, 1, 2)
		block("crate", 3, 2, 2)
		block("crate", 2, 1, 3)
		tree(-3, -3, 3, "leaves")
		torch(3, -2)
		torch(-2, 3)
	elseif id == "wreck" then
		-- an old airship that never made it: bare ribs, torn canvas, spilled hull plates
		for i = 0, 4 do
			local r = 7 + math.sin((i + 0.6) / 5 * math.pi) * 3
			for k = 0, 6 do
				local a = k / 6 * math.pi
				local cf = CFrame.new(
					at(def.x, 0, def.z) + Vector3.new(math.cos(a) * r, math.sin(a) * r + B / 2, -14 + i * 6.5)
				)
				put(
					Vector3.new(0.8, r * 0.56, 0.8),
					Vector3.zero,
					"8a4f2c",
					M.CorrodedMetal,
					{ CFrame = cf * CFrame.Angles(0, 0, a) }
				)
				if i < 4 and k > 0 and k < 5 and rng:NextNumber() < 0.55 then
					local torn = cf * CFrame.Angles(0, 0, a) * CFrame.new(-0.3, 0, 3.2)
					put(
						Vector3.new(0.3, r * 0.5, 6),
						Vector3.zero,
						k % 2 == 0 and "2f6f6b" or "c9b48a",
						M.Fabric,
						{ CFrame = torn }
					)
				end
			end
		end
		block("plate", 4, 1, 1)
		block("plate", 4, 1, 2)
		block("plate", 4, 2, 1)
		block("plate", -4, 1, -1)
		block("plate", -3, 1, 3)
		block("plate", 1, 1, -4)
		deco(7, 0.8, 1.2, -4, 0.6, 10, "d9c08a", M.Wood)
		deco(1.2, 0.8, 7, -4, 0.7, 10, "d9c08a", M.Wood)
		chest(0, 2, 0)
		torch(1, 3)
		torch(-1, -2)
	elseif id == "trader" then
		-- striped market stall
		for _, p in { { -5, -4 }, { 5, -4 }, { -5, 4 }, { 5, 4 } } do
			deco(1, 10, 1, p[1], 5, p[2], "b98a55", M.Wood)
		end
		for i = 0, 6 do
			local color = i % 2 == 0 and "d3323a" or "f4efe6"
			deco(1.9, 0.6, 11, -5.7 + i * 1.9, 10.4, 0, color, M.Fabric)
			deco(1.9, 1.3, 0.4, -5.7 + i * 1.9, 9.8, -5.4, color, M.Fabric)
			deco(1.9, 0.6, 6, -5.7 + i * 1.9, 11, 0, color, M.Fabric)
		end
		local counter = deco(10, 3, 2, 0, 1.5, -3.4, "9a6233", M.WoodPlanks)
		counter:SetAttribute("Use", "trader")
		deco(10.6, 0.4, 2.6, 0, 3.2, -3.4, "c0894c", M.Wood)
		deco(1.4, 0.9, 1.1, -3, 3.8, -3.4, "d08a3c", M.Sand)
		deco(0.9, 1.4, 0.6, 3, 4.1, -3.4, "7dffab", M.Neon)
		-- the trader: a masked survivor
		deco(2, 2.4, 1.2, 0, 3.6, 0, "4d5b3a", M.Fabric)
		deco(1.8, 2.4, 1, 0, 1.2, 0, "2f3138", M.Fabric)
		deco(1.7, 1.6, 1.7, 0, 5.6, 0, "d9a77c", M.SmoothPlastic)
		deco(1.75, 0.6, 0.3, 0, 5.2, -0.8, "2f3138", M.Fabric)
		deco(2.4, 0.4, 2.4, 0, 6.5, 0, "6a4322", M.Fabric)
		deco(1.6, 0.8, 1.6, 0, 7, 0, "6a4322", M.Fabric)
		deco(0.8, 2.2, 0.8, -1.4, 3.6, -0.3, "4d5b3a", M.Fabric)
		deco(0.8, 2.2, 0.8, 1.4, 3.6, -0.3, "4d5b3a", M.Fabric)
		block("crate", 2, 1, 1)
		tree(-2, 2, 3, "leaves")
		torch(2, -2)
		torch(-2, -2)
	elseif id == "mushroom" then
		mushroom(-3, 2, 4, 2, "c9362f")
		mushroom(3, 3, 3, 1.7, "7cc043")
		mushroom(3, -3, 5, 2.1, "e0702c")
		mushroom(-1, 4, 2, 1.2, "c9362f")
		mushroom(-4, -2, 2, 1.3, "7cc043")
		-- pond and path
		put(Vector3.new(11, 0.3, 8), at(def.x + 0.2, 0, def.z + 1) + Vector3.new(0, 2.05, 0), "8f8a7a", M.Pebble)
		put(Vector3.new(9.5, 0.36, 6.5), at(def.x + 0.2, 0, def.z + 1) + Vector3.new(0, 2.1, 0), "4aa3e0", M.Glass)
		for i = 0, 4 do
			put(
				Vector3.new(3.4, 0.3, 3.4),
				at(def.x - 4 + i, 0, def.z - 1 - i * 0.4) + Vector3.new(0, 2.05, 0),
				"c0894c",
				M.WoodPlanks
			)
		end
		flowers(18, { "ff6f61", "ffd54a", "f4efe6" })
		chest(1, -4, 180)
		torch(-1, -3)
	elseif id == "vending" then
		-- stone pad and the machine
		put(Vector3.new(5 * B, 0.3, 5 * B), at(def.x, 0, def.z) + Vector3.new(0, 2.05, 0), "8c9198", M.Concrete)
		local case = deco(7, 13, 4.4, 0, 6.5, 2, "c4212f", M.Metal)
		case:SetAttribute("Use", "vending")
		deco(5, 7.6, 0.3, -0.8, 6.1, -0.25, "1c2a4a", M.Glass)
		for row = 0, 2 do
			for col = 0, 3 do
				local color = ({ "4ac3ff", "ffc83d", "ff5fa2" })[row + 1]
				deco(0.8, 1.5, 0.3, -2.7 + col * 1.25, 8.3 - row * 2.4, -0.45, color, M.Neon)
			end
			deco(4.8, 0.25, 0.4, -0.8, 7.3 - row * 2.4, -0.5, "d6d9de", M.Metal)
		end
		deco(6.4, 1.9, 0.3, 0, 11.6, -0.25, "f4efe6", M.SmoothPlastic)
		deco(0.8, 1.7, 0.4, 0, 11.6, -0.4, "ffc83d", M.Neon)
		deco(1.2, 2.2, 0.3, 2.6, 7, -0.3, "2f3138", M.Metal)
		deco(4.6, 1.1, 0.3, -0.8, 1.3, -0.3, "17181c", M.Metal)
		local glow = Instance.new("PointLight")
		glow.Color, glow.Range, glow.Brightness = Color3.fromHex("ff8a8a"), 26, 1.6
		glow.Parent = case
		tree(-2, 2, 3, "leaves")
		torch(2, -2)
		torch(-2, -2)
	elseif id == "dead" then
		tree(-2, 2, 5)
		block("log", -1, 5, 2)
		block("log", -3, 4, 2)
		tree(2, 3, 4)
		block("log", 2, 4, 2)
		tree(3, -2, 3)
		for _, p in { { -3, -2 }, { 0, 3 }, { -1, -3 } } do
			box(p[1], 1, p[2], 1, 1, 1, "6b6f74", M.Rock)
		end
		chest(0, 0, 0)
	elseif id == "ruin" then
		-- broken chapel
		for _, w in { { -3, -3, 3 }, { -3, 3, 2 }, { 3, -3, 1 }, { 3, 3, 4 } } do
			box(w[1], 1, w[2], 1, w[3], 1, "7a8078", M.Cobblestone)
		end
		box(-2, 1, 3, 2, 1, 1, "6d7a63", M.Cobblestone)
		box(2, 1, 3, 1, 3, 1, "7a8078", M.Cobblestone)
		box(3, 1, 1, 1, 2, 2, "6d7a63", M.Cobblestone)
		box(-3, 1, 0, 1, 1, 2, "7a8078", M.Cobblestone)
		-- graves
		for _, g in { { -1.5, -3.6 }, { 0.6, -3.9 }, { 4.4, -1.4 }, { -4.6, 1.2 }, { -4.4, -1.6 } } do
			deco(2, 2.6, 0.7, g[1] * B, 1.3, g[2] * B, "8b9096", M.Slate)
			deco(1.2, 0.4, 0.75, g[1] * B, 1.7, g[2] * B, "4f5357", M.Slate)
			deco(2.4, 0.4, 3.6, g[1] * B, 0.15, (g[2] + 0.6) * B, "4a3524", M.Mud)
		end
		chest(0, 2, 0)
		torch(-2, -2)
		torch(2, -2)
	elseif id == "castle" then
		local WALL, TRIM = "43306e", "2c2050"
		-- floor
		put(Vector3.new(11 * B, 0.3, 9 * B), at(def.x, 0, def.z + 1) + Vector3.new(0, 2.05, 0), "332653", M.Brick)
		-- walls: 11 wide, 9 deep, 6 high, with a 3 wide gate in the front
		box(-5, 1, -3, 4, 6, 1, WALL, M.Brick)
		box(2, 1, -3, 4, 6, 1, WALL, M.Brick)
		box(-1, 5, -3, 3, 2, 1, WALL, M.Brick)
		box(-5, 1, 5, 11, 6, 1, WALL, M.Brick)
		box(-5, 1, -2, 1, 6, 7, WALL, M.Brick)
		box(5, 1, -2, 1, 6, 7, WALL, M.Brick)
		box(-5, 7, -3, 11, 1, 9, TRIM, M.Brick)
		for i = -5, 5, 2 do
			box(i, 8, -3, 1, 1, 1, WALL, M.Brick)
			box(i, 8, 5, 1, 1, 1, WALL, M.Brick)
		end
		-- towers
		for _, t in { { -6, -4 }, { 5, -4 } } do
			box(t[1], 1, t[2], 2, 9, 2, "38285e", M.Brick)
			put(Vector3.new(2.6 * B, 3, 2.6 * B), at(def.x + t[1] + 0.5, 10, def.z + t[2] + 0.5), TRIM, M.Brick)
			put(Vector3.new(1.4 * B, 4, 1.4 * B), at(def.x + t[1] + 0.5, 11, def.z + t[2] + 0.5), "7a3fb0", M.Slate)
		end
		-- gate
		local gate = box(-1, 1, -3, 3, 4, 1, "241a3c", M.Metal)
		gate.Name, gate.Transparency = "Gate", 1
		gate:SetAttribute("Use", "gate")
		for i = 0, 5 do
			local bar = deco(0.6, 4 * B, 0.6, -B * 1.25 + i * 2, 2 * B, -3 * B, "15101f", M.Metal)
			bar.Parent = gate
		end
		for _, h in { 3, 8, 13 } do
			deco(3 * B, 0.7, 0.7, 0, h, -3 * B, "15101f", M.Metal).Parent = gate
		end
		deco(2, 1.8, 0.9, 0, 6.4, -3 * B - 0.7, "f5c542", M.Metal).Parent = gate
		deco(1.2, 1.2, 0.5, 0, 7.8, -3 * B - 0.7, "c9ced6", M.Metal).Parent = gate
		-- throne room
		box(-1, 1, 4, 3, 1, 1, "5b3a86", M.Brick)
		box(0, 2, 4, 1, 2, 1, "8a1f4a", M.Fabric)
		chest(3, 3, 0)
		for _, l in { { -4, 1, -1 }, { 4, 1, -1 }, { -4, 1, 4 }, { 4, 1, 4 } } do
			box(l[1], l[2], l[3], 1, 1, 1, "ff7ad9", M.Neon)
			local light = Instance.new("PointLight")
			light.Color, light.Range, light.Brightness = Color3.fromHex("ff7ad9"), 26, 1.4
			light.Shadows = true
			light.Parent = model:GetChildren()[#model:GetChildren()]
		end
		tree(-7, 1, 3, "purpleleaf")
		tree(7, 2, 3, "purpleleaf")
		torch(2, -5)
		torch(-1, -5)
	end
	Islands.skin(model)
	return model
end

-- Dress an island in the block models. The strips and boxes stay as unseen collision, so everything
-- you walk on, shoot at or dig round is exactly where it was. Only blocks with an open side are made.
local SKIN = { -- top, one below, everything deeper
	castle = { "CrimsonNylium", "Deepslate", "Bedrock" },
	dead = { "Podzol", "CoarseDirt", "Tuff" },
	ruin = { "GrassBlock", "CoarseDirt", "CobbledDeepslate" },
	mushroom = { "WarpedNylium", "Dirt", "Stone" },
	skydock = { "GrassBlock", "Dirt", "Andesite" },
	wreck = { "RedSand", "CoarseDirt", "Granite" },
}
local BOXES = { -- colours of single boxes that become blocks
	["7a8078"] = "Cobblestone",
	["6d7a63"] = "Cobblestone",
	["6b6f74"] = "Andesite",
	["9a6233"] = "SprucePlanks",
	["8a552b"] = "DarkOakPlanks",
}
local SIDES = {
	Vector3.new(1, 0, 0),
	Vector3.new(-1, 0, 0),
	Vector3.new(0, 1, 0),
	Vector3.new(0, -1, 0),
	Vector3.new(0, 0, 1),
	Vector3.new(0, 0, -1),
}
function Islands.skin(model)
	if model:FindFirstChild("Skin") then
		return 0
	end
	local ground = GROUND[model.Name] or { "6aa63a", "6b4d36", "55595e" }
	local look = SKIN[model.Name] or { "GrassBlock", "Dirt", "Stone" }
	local cells, origin = {}, nil
	local function fill(part, name, lift)
		local wide, high, deep = math.round(part.Size.X / B), math.max(math.round(part.Size.Y / B), 1), math.round(part.Size.Z / B)
		local low = part.Position + Vector3.new(0, lift, 0) - Vector3.new(wide, high, deep) * B / 2 + Vector3.one * B / 2
		origin = origin or low
		for x = 0, wide - 1 do
			for y = 0, high - 1 do
				for z = 0, deep - 1 do
					local pos = low + Vector3.new(x, y, z) * B
					local cell = (pos - origin) / B
					cell = Vector3.new(math.round(cell.X), math.round(cell.Y), math.round(cell.Z))
					cells[cell] = { name = name, pos = pos }
				end
			end
		end
		part.Name, part.Transparency = "Ground", 1
	end
	for _, p in model:GetChildren() do
		if p.Name == "Part" and p.ClassName == "Part" and p.Transparency == 0 then
			local color, mat, size = p.Color:ToHex(), p.Material, p.Size
			local strip = math.abs(size.Z - B) < 0.2
			if strip and mat == M.Grass and color == ground[1] and math.abs(size.Y - 0.9) < 0.01 then
				p.Name, p.Transparency = "Ground", 1 -- the lip of the strip below it
			elseif strip and mat == M.Ground and color == ground[2] then
				local top = size.Y < B - 0.1
				fill(p, top and look[1] or look[2], top and 0.45 or 0)
			elseif strip and (mat == M.Rock or mat == M.Slate) and color == ground[3] then
				fill(p, look[3], 0)
			elseif BOXES[color] and p:GetAttribute("Solid") and not p:GetAttribute("Use") then
				fill(p, BOXES[color], 0)
			end
		end
	end
	local folder, count = Instance.new("Folder"), 0
	folder.Name = "Skin"
	for cell, c in cells do
		for _, side in SIDES do
			if not cells[cell + side] then
				local p = Set.mesh(c.name)
				p.CFrame = CFrame.new(c.pos)
				p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
				p.Parent = folder
				count += 1
				break
			end
		end
	end
	folder.Parent = model
	return count
end

return Islands
