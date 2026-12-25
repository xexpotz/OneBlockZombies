-- Bullets for the second set of skins; Tracers adds these to its own list and hands over its drawing tools.
-- add(name, { c, c2, path, head, hits, ... }): two colours, how it flies, what flies, and what happens where it lands.
return function(Styles, tools)
	local bit, line, ring, near, rnd, any, flash, chips =
		tools.bit, tools.line, tools.ring, tools.near, tools.rnd, tools.any, tools.flash, tools.chips
	local V, A, CF, ONE = Vector3.new, CFrame.Angles, CFrame.new, Vector3.one
	local sin, cos, abs, floor, PI, TAU = math.sin, math.cos, math.abs, math.floor, math.pi, math.pi * 2
	local hex = Color3.fromHex
	local WHITE, INK = hex("fff8ec"), hex("120a10")

	-- a piece of a shape: x, y, z from its middle, then how wide, tall and long, then its turn
	local function piece(f, k, x, y, z, w, h, l, color, clear, rx, ry, rz)
		bit(f * CF(x * k, y * k, z * k) * A(rx or 0, ry or 0, rz or 0), V(w, h, l), color, clear)
	end
	local function ball(f, k, x, y, z, size, color, clear)
		bit(f * CF(x * k, y * k, z * k), ONE * size, color, clear, true)
	end

	------------------------------------------------------------------ how they fly: sideways and up at p (1 is 40 studs)

	local Paths = {
		wave = function(s, p)
			return sin(p * 15 + s.seed) * 0.5, cos(p * 10 + s.seed) * 0.3
		end,
		helix = function(s, p)
			return cos(p * 22 + s.seed) * 0.45, sin(p * 22 + s.seed) * 0.45
		end,
		arc = function()
			return 0, 1.1
		end,
		zig = function(s, p)
			local h = floor(p * 12)
			return sin(h * 91.7 + s.seed) * 0.6, sin(h * 47.3 + s.seed * 2) * 0.6
		end,
		grid = function(s, p) -- square corners: across, then up
			local h, u = floor(p * 7), math.min((p * 7) % 1 * 4, 1)
			local function at(i)
				return sin(i * 77 + s.seed) > 0 and 0.6 or -0.6, cos(i * 53 + s.seed) > 0 and 0.5 or -0.5
			end
			local x0, y0 = at(h - 1)
			local x1, y1 = at(h)
			return x0 + (x1 - x0) * u, y0 + (y1 - y0) * math.clamp((p * 7) % 1 * 4 - 1, 0, 1)
		end,
	}
	-- the point d studs along the shot, bent by its path. Every path starts at the gun and ends on the target.
	local function along(s, path, d)
		d = math.max(d, 0)
		local at = s.from + s.dir * d
		if path then
			local p = d / s.long
			local x, y = Paths[path](s, d / 40) -- it turns with distance, so a short shot does not spin into a zigzag
			local k = math.min(sin(p * PI) * 1.4, 1) * near(at)
			at += s.frame.RightVector * (x * k) + s.frame.UpVector * (y * k)
		end
		return at
	end

	------------------------------------------------------------------ what happens to the target: u runs from 0 to 1

	local Hits = {}
	function Hits.burst(s, u, m)
		chips(s, u, 6, m.c, m.c2, 0.2, 2, 0.8)
	end
	function Hits.sparks(s, u, m)
		for i = 1, 8 do
			local d = (any(s, i) - s.dir * 0.7) * (1.2 + rnd(s, i))
			local function at(x)
				return s.to + d * (1 - (1 - x) ^ 2) * 1.5 - V(0, 1.4 * x * x, 0)
			end
			line(at(math.max(u - 0.14, 0)), at(u), 0.07, i % 2 == 0 and m.c or WHITE, u ^ 2)
		end
	end
	function Hits.ring(s, u, m)
		ring(s.facing, 0.3 + u * 1.3, 0.11, m.c, u, 12)
		ring(s.facing, 0.2 + u * 0.7, 0.08, m.c2, u, 8)
	end
	function Hits.spikes(s, u, m) -- they shoot out of the target, then sink back
		local long = math.min(u * 6, 1) * (1 - math.max(u - 0.6, 0) * 2.4)
		for i = 1, 6 do
			local d = (any(s, i) - s.dir * 0.8).Unit * (0.8 + rnd(s, i + 5) * 0.7) * long
			line(s.to, s.to + d * 0.65, 0.2, m.tip or m.c, 0.1)
			line(s.to + d * 0.6, s.to + d, 0.09, m.c2, 0.1)
		end
	end
	function Hits.slash(s, u, m)
		for i = -1, 1 do
			local x = math.clamp(u * 6 - (i + 1) * 0.5, 0, 1)
			if x > 0 then
				local f = s.facing * A(0, 0, -0.6)
				local k = near(f.Position)
				piece(f, k, i * 0.42, 0, 0, 0.2 * (1 - u), 2.1 * x, 0.08, m.c, u)
				piece(f, k, i * 0.42, 0, -0.03, 0.08 * (1 - u), 1.8 * x, 0.1, WHITE, u)
			end
		end
	end
	function Hits.vortex(s, u, m)
		local k = near(s.facing.Position)
		for i = 1, 8 do
			local a, r = i * TAU / 8 + u * 7, 1.3 * (1 - u) * (i % 2 == 0 and 1 or 0.7)
			ball(s.facing, k, cos(a) * r, sin(a) * r, 0, 0.2, i % 2 == 0 and m.c or m.c2, u * 0.4)
		end
		ball(s.facing, k, 0, 0, 0, 0.7 * (1 - u), INK, 0)
	end
	function Hits.swirl(s, u, m) -- they circle the target and climb
		local k = near(s.to)
		for i = 1, 5 do
			local a = i * TAU / 5 + u * 8
			local f = CF(s.to) * CF(cos(a) * 1.1 * k, (u * 1.6 - 0.4 + i * 0.08) * k, sin(a) * 1.1 * k)
			if m.small then
				m.small(f, k, 0.55, s, u)
			else
				ball(f, k, 0, 0, 0, 0.2, i % 2 == 0 and m.c or m.c2, u)
			end
		end
	end
	function Hits.pillar(s, u, m)
		local w = 0.6 * (1 - u) * math.min(u * 10, 1)
		line(s.to - V(0, 1.6, 0), s.to + V(0, 7, 0), w * 1.8, m.c, 0.6 + u * 0.4)
		line(s.to - V(0, 1.6, 0), s.to + V(0, 7, 0), w * 0.6, WHITE, 0.15 + u * 0.85)
	end
	function Hits.splat(s, u, m, color)
		local k, clear = near(s.facing.Position), math.max(u * 3 - 2, 0)
		local grow = math.min(u * 12, 1)
		color = color or m.c
		for i = 0, 2 do
			piece(s.facing, k, 0, -0.1 * u, 0, 0.9 * grow, 0.55 * grow, 0.06, color, clear, 0, 0, i * PI / 3 + s.seed)
		end
		for i = 1, 6 do
			local a, r = i * TAU / 6 + rnd(s, i), (0.6 + rnd(s, i + 3) * 0.5) * grow
			piece(s.facing, k, cos(a) * r, sin(a) * r - u * u * 0.5, 0, 0.2, 0.2 + u * 0.25, 0.06, color, clear, 0, 0, i < 4 and 0 or 0.7)
		end
	end
	function Hits.burn(s, u, m)
		for i = 1, 6 do
			local x = (u * 1.6 + rnd(s, i)) % 1
			local at = s.to + any(s, i) * 0.6 + V(0, x * 1.8 - 0.3, 0) - s.dir * 0.3
			bit(CF(at) * A(x * 4 + i, i, x * 3), ONE * 0.42 * (1 - x) * (1.2 - u), i % 2 == 0 and m.c2 or m.c, math.max(x * 0.6, u * u))
		end
	end
	function Hits.freeze(s, u, m)
		local clear = 0.45 + math.max(u - 0.6, 0) * 1.3
		local size = 1.5 * math.min(u * 10, 1)
		bit(CF(s.to) * s.frame.Rotation * A(0, 0, s.seed), V(size, size * 1.2, size * 0.8), m.c, clear)
		ring(s.facing, 0.9, 0.12, WHITE, u, 6)
	end
	function Hits.lift(s, u, m)
		for i = 0, 2 do
			local y = (u * 1.5 + i / 3) % 1
			ring(CF(s.to + V(0, y * 3.4 - 1.6, 0)) * A(PI / 2, 0, 0), 1.1 - y * 0.5, 0.09, i == 1 and m.c2 or m.c, math.max(y, u) * 0.9, 10)
		end
		line(s.to - V(0, 1.6, 0), s.to + V(0, 4, 0), 1.1 * (1 - u), m.c, 0.75 + u * 0.25)
	end
	function Hits.beat(s, u, m)
		local f = CFrame.lookAt(s.to - s.dir * 0.4, workspace.CurrentCamera.CFrame.Position)
		local beat = 1 + 0.5 * abs(sin(u * TAU))
		m.small(f, near(f.Position), 1.7 * beat, s, u, 0.1 + u * 0.8)
	end
	function Hits.arcs(s, u, m) -- lightning in a new shape every few frames
		for b = 1, 4 do
			local at, shape = s.to, b * 10 + floor(u * 9) * 3
			for i = 1, 3 do
				local to = at + (any(s, shape + i) - s.dir * 0.3) * 0.7
				line(at, to, 0.1, i == 1 and WHITE or m.c, u)
				at = to
			end
		end
	end
	function Hits.boom(s, u, m)
		ball(CF(s.to), near(s.to), 0, 0, 0, 0.6 + 2.2 * u, m.c, 0.3 + u * 0.7)
		ball(CF(s.to), near(s.to), 0, 0, 0, 0.4 + 1.2 * u, WHITE, u)
	end
	function Hits.rubble(s, u)
		chips(s, u, 5, hex("8d8a84"), hex("b9b4aa"), 0.32, 1.5, 2.2)
	end
	function Hits.grid(s, u, m)
		local k = near(s.facing.Position)
		for x = -1, 1 do
			for y = -1, 1 do
				local d = math.clamp(u * 5 - (abs(x) + abs(y)) * 0.5, 0, 1)
				if d > 0 then
					piece(s.facing, k, x * (0.42 + u * 0.4), y * (0.42 + u * 0.4), 0, 0.34 * d, 0.34 * d, 0.08, (x + y) % 2 == 0 and m.c or m.c2, u, 0, 0, u * PI / 2)
				end
			end
		end
	end
	function Hits.bloom(s, u, m)
		local open, k = math.min(u * 4, 1), near(s.facing.Position)
		for i = 0, 7 do
			local f = s.facing * A(0, 0, i * TAU / 8 + u)
			local r = (i % 2 == 0 and 0.75 or 0.45) * open
			piece(f, k, 0, r, 0, 0.32 * open, 0.75 * open, 0.07, i % 2 == 0 and m.c or m.c2, u ^ 2, -0.4)
		end
		ball(s.facing, k, 0, 0, -0.05, 0.32, m.c2, u)
	end

	------------------------------------------------------------------ putting one together

	local function add(name, m)
		m.c, m.c2 = hex(m.c), hex(m.c2)
		m.tip = m.tip and hex(m.tip)
		Styles[name] = {
			speed = m.speed or 230,
			big = m.big or 1.7,
			stay = m.stay or 0.36,
			light = m.c,
			draw = m.draw or function(s, t)
				flash(s, t, m.c, WHITE, m.flash or 0.5)
				local color = m.paint and m.paint(s) or m.c
				if not s.since then
					local at = along(s, m.path, s.gone)
					local k = near(at)
					m.head(CF(at) * s.frame.Rotation, k, s, t, color)
					local last = at
					for i = 1, 4 do
						local to = along(s, m.path, s.gone - i * 1.9)
						line(last, to, (m.w or 0.14) * (1.1 - i * 0.2), i == 1 and m.c2 or color, i * 0.2 - 0.1)
						last = to
					end
					for i = 1, m.puffs or 3 do -- bits that drift off the trail
						local drift = along(s, m.path, s.gone - i * 2.1) + any(s, i) * 0.45 * k
						bit(CF(drift) * A(t * 12 + i, i, 0), ONE * 0.17, i % 2 == 0 and m.c2 or color, i * 0.2)
					end
				elseif s.hit then
					local u = s.since / (m.stay or 0.36)
					for _, h in m.hits do
						Hits[h](s, u, m, color)
					end
					if m.land then
						m.land(s, u, m)
					end
				end
			end,
		}
		return m
	end

	------------------------------------------------------------------ pistol

	-- ice shards that freeze whatever they hit
	local m = add("Snowkeeper", { c = "9fe6ff", c2 = "ffffff", hits = { "freeze", "spikes" }, puffs = 5 })
	m.head = function(f, k, _, t)
		f *= A(0, 0, t * 14)
		piece(f, k, 0, 0, 0, 0.24, 0.24, 1.3, m.c2, 0, 0, 0, PI / 4)
		piece(f, k, 0.2, 0.06, 0.3, 0.14, 0.14, 0.8, m.c, 0, 0, 0.2, PI / 4)
		piece(f, k, -0.18, -0.1, 0.35, 0.12, 0.12, 0.7, m.c, 0, 0, -0.2, PI / 4)
	end
	-- spinning rings that open a tractor beam
	local m = add("Abductor", { c = "5cff8a", c2 = "6cc8ff", hits = { "lift", "ring" }, stay = 0.5 })
	m.head = function(f, k, _, t)
		ring(f * A(0.5, 0, 0), 0.55, 0.13, m.c, 0, 10, t * 20)
		ring(f * A(0.5, 0, 0), 0.3, 0.09, m.c2, 0, 7, -t * 20)
		ball(f, k, 0, 0, 0, 0.26, WHITE, 0)
	end
	-- three claws through the air, then a rift
	local m = add("Riftclaw", { c = "8a5cff", c2 = "5aa8ff", hits = { "slash", "vortex" }, w = 0.2 })
	m.head = function(f, k)
		for i = -1, 1 do
			ring(f * CF(i * 0.36 * k, -0.4 * k, 0.4 * k) * A(0, PI / 2, 0), 0.8, 0.15, i == 0 and m.c2 or m.c, 0, 4, PI * 0.2, PI * 0.6)
		end
	end

	------------------------------------------------------------------ revolver

	-- tumbling bones, and more bones break out where they land
	local m = add("Gravehand", { c = "efe4c8", c2 = "8fd06a", hits = { "spikes", "burst" }, big = 1.9 })
	m.head = function(f, k, _, t)
		f *= A(t * 26, 0, 0)
		piece(f, k, 0, 0, 0, 0.17, 0.75, 0.17, m.c, 0)
		for i = -1, 1, 2 do
			ball(f, k, -0.11, i * 0.4, 0, 0.26, m.c, 0)
			ball(f, k, 0.11, i * 0.4, 0, 0.26, m.c, 0)
		end
	end
	-- three spirit wisps that take three ways to the same target
	local m = add("Wishfire", { c = "5cc8ff", c2 = "d8f4ff", hits = { "burn", "swirl" }, stay = 0.45, puffs = 0, speed = 190 })
	m.head = function(_, _, s, t)
		for i = 0, 2 do
			local function at(d)
				d = math.max(d, 0)
				local p, a = d / s.long, s.seed + i * TAU / 3
				local e = sin(p * PI) * math.min(s.long * 0.12, 2.2)
				return s.from + s.dir * d + s.frame.RightVector * (cos(a) * e) + s.frame.UpVector * (abs(sin(a)) * e)
			end
			local spot = at(s.gone)
			bit(CF(spot), ONE * 0.5, m.c, 0.35, true)
			bit(CF(spot), ONE * 0.28, m.c2, 0, true)
			for j = 1, 3 do
				bit(CF(at(s.gone - j * 1.2)) * A(t * 9, j, 0), ONE * (0.34 - j * 0.07), m.c, j * 0.22)
			end
		end
	end
	-- a sun disc that calls down a pillar of light
	local m = add("Sunclaw", { c = "ffcf5a", c2 = "c8281e", hits = { "pillar", "burst", "ring" }, stay = 0.45, w = 0.22 })
	m.head = function(f, k, _, t)
		ring(f, 0.42, 0.12, m.c2, 0, 8, t * 12)
		ball(f, k, 0, 0, 0, 0.42, WHITE, 0)
		for i = 0, 3 do
			piece(f, k, 0, 0, 0.05, 0.13, 1.5, 0.08, m.c, 0, 0, 0, t * 12 + i * PI / 4)
		end
	end

	------------------------------------------------------------------ smg

	-- little bats that circle the target
	local m = add("Duskwing", { c = "ff5ae0", c2 = "7a3cff", path = "wave", hits = { "swirl", "ring" }, big = 1.8, puffs = 1 })
	m.small = function(f, k, size, _, u, clear)
		clear = clear or (u or 0) * 0.8
		k *= size
		piece(f, k, 0, 0, 0, 0.22 * size, 0.24 * size, 0.42 * size, m.c, clear)
		local flap = sin(os.clock() * 60) * 0.7
		for side = -1, 1, 2 do
			local wing = f * A(0, 0, side * flap)
			piece(wing, k, side * 0.36, 0, 0, 0.52 * size, 0.06 * size, 0.46 * size, m.c2, clear, 0, side * 0.25)
			piece(wing, k, side * 0.72, 0, 0.12, 0.36 * size, 0.06 * size, 0.24 * size, m.c, clear, 0, side * 0.6)
		end
	end
	m.head = function(f, k, s)
		m.small(f, k, 1, s, 0)
	end
	-- a hole in the light with green rings around it
	local m = add("Voidbloom", { c = "2ff0b0", c2 = "0c4a3a", path = "helix", hits = { "vortex", "ring" }, puffs = 2 })
	m.head = function(f, k, _, t)
		ball(f, k, 0, 0, 0, 0.5, INK, 0)
		ring(f * A(t * 15, 0.5, 0), 0.46, 0.09, m.c, 0, 7)
		ring(f * A(0.6, t * 15, 0), 0.46, 0.09, m.c, 0, 7)
	end
	-- paintballs in five colours; the paint stays a moment
	local PAINT = { hex("ff4cb4"), hex("5cff5a"), hex("ffd42a"), hex("ff8a2a"), hex("38c8ff") }
	local m = add("Splatter", { c = "ff4cb4", c2 = "ffffff", path = "arc", hits = { "splat" }, stay = 0.8, puffs = 3 })
	m.paint = function(s)
		return PAINT[floor(s.seed * 7) % 5 + 1]
	end
	m.head = function(f, k, _, _, color)
		ball(f, k, 0, 0, 0, 0.6, color, 0)
		ball(f, k, -0.12, 0.14, -0.16, 0.2, WHITE, 0.2)
	end

	------------------------------------------------------------------ shotgun

	-- a chord of music notes
	local m = add("Requiem", { c = "ffab3d", c2 = "ffe9b0", path = "wave", hits = { "ring", "burst" }, puffs = 1, w = 0.1, stay = 0.32 })
	m.head = function(f, k, _, t)
		f *= A(0, 0, sin(t * 18) * 0.4)
		piece(f, k, 0, 0, 0, 0.42, 0.3, 0.2, m.c, 0, 0, 0, 0.4)
		piece(f, k, 0.18, 0.42, 0, 0.09, 0.85, 0.09, m.c, 0)
		piece(f, k, 0.34, 0.74, 0, 0.36, 0.14, 0.09, m.c2, 0, 0, 0, -0.5)
	end
	-- red sap thorns that take root
	local m = add("Hexwood", { c = "e2402a", c2 = "ff8a5a", tip = "8a6238", hits = { "spikes" }, puffs = 1, stay = 0.5 })
	m.head = function(f, k, _, t)
		f *= A(0, 0, t * 9)
		piece(f, k, 0, 0, 0, 0.18, 0.18, 0.9, m.c, 0, 0, 0, PI / 4)
		piece(f, k, 0, 0, -0.55, 0.09, 0.09, 0.4, m.c2, 0)
		piece(f, k, 0, 0.16, 0.2, 0.08, 0.08, 0.42, m.tip, 0, 0.7)
		piece(f, k, 0, -0.16, 0, 0.08, 0.08, 0.42, m.tip, 0, -0.7)
	end
	-- hot hearts that beat twice on the target
	local m = add("Heartstoker", { c = "ff3a2a", c2 = "ffa040", hits = { "beat", "burn" }, puffs = 1, stay = 0.42 })
	m.small = function(f, k, size, _, _, clear)
		k *= size
		piece(f, k, 0, 0, 0, 0.42 * size, 0.42 * size, 0.2 * size, m.c, clear or 0, 0, 0, PI / 4)
		ball(f, k, -0.15, 0.15, 0, 0.42 * size, m.c, clear or 0)
		ball(f, k, 0.15, 0.15, 0, 0.42 * size, m.c, clear or 0)
	end
	m.head = function(f, k, s, t)
		m.small(f, k, 1 + 0.25 * sin(t * 50), s)
	end

	------------------------------------------------------------------ rifle

	-- white-hot rivets: welding sparks and chunks of concrete
	local m = add("Girder", { c = "ff8a1e", c2 = "fff0c0", hits = { "sparks", "rubble" }, w = 0.18 })
	m.head = function(f, k)
		piece(f, k, 0, 0, 0, 0.2, 0.2, 0.9, m.c2, 0)
		piece(f, k, 0, 0, 0.45, 0.42, 0.42, 0.18, m.c, 0)
		piece(f, k, 0, 0, 0.45, 0.42, 0.42, 0.18, m.c, 0, 0, 0, PI / 4)
	end
	-- jade pearls wrapped in gold open into a flower
	local m = add("JadeCourt", { c = "3cf0a8", c2 = "ffc24a", path = "helix", hits = { "bloom" }, stay = 0.42 })
	m.head = function(f, k, _, t)
		ball(f, k, 0, 0, 0, 0.5, m.c, 0)
		ring(f * A(0.8, 0, t * 20), 0.42, 0.09, m.c2, 0, 5, 0, PI * 1.4)
		ring(f * A(-0.8, 0, -t * 20), 0.42, 0.09, m.c2, 0, 5, 0, PI * 1.4)
	end
	-- cubes that turn square corners
	local m = add("Ciphercube", { c = "ff9a2c", c2 = "ffd890", path = "grid", hits = { "grid", "burst" }, puffs = 2 })
	m.head = function(f, k, _, t)
		f *= A(t * 10, t * 13, 0)
		piece(f, k, 0, 0, 0, 0.44, 0.44, 0.44, hex("3a2410"), 0)
		piece(f, k, 0, 0, 0, 0.26, 0.26, 0.5, m.c, 0)
		piece(f, k, 0, 0, 0, 0.5, 0.26, 0.26, m.c, 0)
		piece(f, k, 0, 0, 0, 0.26, 0.5, 0.26, m.c2, 0)
	end

	------------------------------------------------------------------ sniper

	-- a steel feather with a hot edge, then three talon cuts
	local m = add("Stormtalon", { c = "ffab55", c2 = "e8f0ff", hits = { "slash", "sparks", "ring" }, w = 0.26, speed = 330, stay = 0.45, flash = 1, puffs = 5 })
	m.head = function(f, k, _, t)
		f *= A(0, 0, t * 12)
		piece(f, k, 0, 0, 0, 0.44, 0.07, 1.3, m.c2, 0)
		piece(f, k, 0, 0, -0.85, 0.24, 0.07, 0.7, m.c2, 0)
		piece(f, k, 0, 0, 0.85, 0.2, 0.07, 0.6, m.c2, 0)
		piece(f, k, 0, 0, -0.1, 0.1, 0.14, 2.6, m.c, 0)
	end
	-- a golden arrow that sticks and calls down sunlight
	local m = add("Sunbow", { c = "ffd070", c2 = "4c8cff", hits = { "pillar", "ring" }, w = 0.22, speed = 300, stay = 0.7, flash = 0.9, puffs = 5 })
	local function arrow(f, k, clear)
		piece(f, k, 0, 0, 0, 0.1, 0.1, 2.2, m.c, clear)
		piece(f, k, 0, 0, -1.15, 0.3, 0.3, 0.3, WHITE, clear, 0.6, 0.78)
		piece(f, k, 0, 0, 0.95, 0.44, 0.05, 0.5, m.c2, clear)
		piece(f, k, 0, 0, 0.95, 0.05, 0.44, 0.5, m.c2, clear)
	end
	m.head = function(f, k)
		arrow(f, k, 0)
	end
	m.land = function(s, u)
		local shake = A(sin(u * 60) * 0.08 * (1 - u), 0, 0)
		arrow(CF(s.to - s.dir * 0.8) * s.frame.Rotation * shake, near(s.to), math.max(u * 3 - 2, 0))
	end
	-- forked lightning, there at once
	local volt
	volt = add("Voltstag", {
		c = "58c8ff", c2 = "ffffff", hits = {}, speed = 0, stay = 0.3, big = 1.6,
		draw = function(s, t)
			local u = t / 0.3
			flash(s, t, volt.c, WHITE, 1)
			local n, shape = math.clamp(math.ceil(s.long / 5), 4, 10), floor(t * 24) * 13
			local last = s.from
			for i = 1, n do
				local at = s.from + s.dir * (s.long * i / n)
				if i < n then
					at += any(s, i + shape) * 0.8 * near(at)
				end
				line(last, at, 0.26 * (1 - u) + 0.03, volt.c, 0.35 + u * 0.65)
				line(last, at, 0.1 * (1 - u) + 0.03, WHITE, u)
				if i % 2 == 0 and i < n then -- a branch
					local to = at + (any(s, i + shape + 40) + s.dir) * 1.4 * near(at)
					line(at, to, 0.08, volt.c, 0.2 + u * 0.8)
				end
				last = at
			end
			if s.hit then
				Hits.arcs(s, u, volt)
				Hits.ring(s, u, volt)
			end
		end,
	})

	------------------------------------------------------------------ machine gun

	-- tiny lanterns that burst into slime and thorny vines
	local m = add("Rotlantern", { c = "c8f020", c2 = "ff8a1e", tip = "5c8a28", hits = { "spikes", "splat" }, stay = 0.4, puffs = 2 })
	m.head = function(f, k, _, t)
		f *= A(0, 0, sin(t * 30) * 0.3)
		ball(f, k, -0.14, 0, 0, 0.46, m.c2, 0)
		ball(f, k, 0.14, 0, 0, 0.46, m.c2, 0)
		piece(f, k, 0, 0.3, 0, 0.1, 0.2, 0.1, m.tip, 0, 0, 0, 0.3)
		for side = -1, 1, 2 do -- it looks back at whoever fired it
			piece(f, k, side * 0.13, 0.07, 0.22, 0.12, 0.12, 0.06, m.c, 0, 0, 0, PI / 4)
		end
		piece(f, k, 0, -0.1, 0.22, 0.3, 0.07, 0.06, m.c, 0)
	end
	-- charged shots that crackle in and throw brass gears
	local m = add("Dynamo", { c = "38d8ff", c2 = "ffc850", path = "zig", hits = { "arcs", "burst" }, puffs = 2 })
	m.head = function(f, k, _, t)
		ball(f, k, 0, 0, 0, 0.36, WHITE, 0)
		ball(f, k, 0, 0, 0, 0.6, m.c, 0.5)
		for i = 0, 2 do
			piece(f, k, 0, 0, 0.1, 0.12, 0.95, 0.1, m.c2, 0, 0, 0, t * 18 + i * PI / 3)
		end
	end
	-- spinning saw blades that grind sparks off the target
	local m = add("Bonesaw", { c = "ff9a3a", c2 = "d8dde4", hits = { "sparks" }, puffs = 2, w = 0.12, stay = 0.32 })
	local function saw(f, k, spin, clear)
		for i = 0, 3 do
			piece(f, k, 0, 0, 0, 0.07, 0.95, 0.42, m.c2, clear, spin + i * PI / 4)
		end
		ball(f, k, 0, 0, 0, 0.3, m.c, clear)
	end
	m.head = function(f, k, _, t)
		saw(f, k, -t * 55, 0)
	end
	m.land = function(s, u)
		saw(CF(s.to - s.dir * 0.3) * s.frame.Rotation, near(s.to), -u * 16, u)
	end

	------------------------------------------------------------------ flamethrower: rolling fire with something in it

	local volley = 0
	local function fire(name, c, c2, dark, inside, land)
		c, c2, dark = hex(c), hex(c2), hex(dark)
		Styles[name] = {
			speed = 0, big = 1.2, stay = 0.3, light = c, own = true,
			start = function(s)
				volley += 1
				s.rider = volley % 4 == 1
			end,
			draw = function(s, t)
				local u = t / 0.3
				for i = 1, 5 do
					local x = u * (0.55 + rnd(s, i) * 0.5) + 0.05
					if x < 1 then
						local at = s.from + s.dir * (s.long * x)
						at += any(s, i) * (x * 1.7 * near(at)) + V(0, x * x * 0.9, 0)
						local size = (0.35 + x * 1.9) * (1 - 0.6 * u)
						bit(CF(at) * A(t * 9 + i, i * 2, t * 7), ONE * size, x < 0.25 and c2 or x < 0.65 and c or dark, 0.2 + x * 0.6)
						if i <= 2 then
							bit(CF(at) * A(i, t * 12, 0), ONE * size * 0.5, c2, 0.15 + x * 0.7)
						end
					end
				end
				if s.rider and u < 0.95 then
					local at = s.from + s.dir * (s.long * (0.12 + u * 0.8))
					local size = 0.8 + u * 0.6
					local f, k = CFrame.lookAt(at, workspace.CurrentCamera.CFrame.Position), near(at) * size
					inside(function(px, py, pz, w, h, l, color, turn)
						piece(f, k, px, py, pz, w * size, h * size, l * size, color, 0.05 + u * 0.7, 0, 0, turn)
					end, s, u)
				end
				if s.hit and s.first then
					ring(s.facing, 0.3 + u * 1.2, 0.14, c, 0.2 + u * 0.8, 8)
					if land then
						land(s, u, c, c2)
					end
				end
			end,
		}
	end
	local OXIDE, HORN, TOOTH = hex("8a1408"), hex("ffb02a"), hex("fff2d0")
	-- a horned demon mask rides the flames
	fire("Onifire", "ff3418", "ffb02a", "8a1408", function(put)
		put(0, 0, 0, 0.9, 0.8, 0.3, hex("ff3418"))
		put(0, -0.42, 0, 0.6, 0.3, 0.3, OXIDE)
		for side = -1, 1, 2 do
			put(side * 0.36, 0.62, 0, 0.16, 0.6, 0.16, HORN, side * -0.35)
			put(side * 0.22, 0.08, -0.17, 0.24, 0.12, 0.06, TOOTH, side * 0.4)
			put(side * 0.2, -0.36, -0.17, 0.09, 0.26, 0.06, TOOTH)
		end
	end)
	-- furnace fire that spits molten metal
	fire("Hellforge", "ff7a1c", "ffe07a", "7a2a10", function(put, s, u)
		for i = 1, 5 do
			put(rnd(s, i) * 1.8 - 0.9, rnd(s, i + 8) * 1.2 + 0.5 - u * u * 2.2, 0, 0.24, 0.3, 0.24, i % 2 == 0 and HORN or TOOTH, i)
		end
	end, function(s, u, c, c2)
		chips(s, u, 5, c2, c, 0.2, 1.4, 1.6)
	end)
	-- ghost fire that leaves paw prints
	local function paw(put, color)
		put(0, -0.18, 0, 0.6, 0.46, 0.1, color)
		for i = -1.5, 1.5 do
			put(i * 0.27, 0.28 - abs(i) * 0.12, 0, 0.2, 0.26, 0.1, color, i * -0.2)
		end
	end
	fire("Hexcat", "a44cff", "ff9a3a", "4a1c8a", function(put)
		paw(put, HORN)
	end, function(s, u, _, c2)
		if s.rider then
			local k = near(s.facing.Position)
			paw(function(x, y, z, w, h, l, color, turn)
				piece(s.facing, k, x, y, z, w, h, l, color, u, 0, 0, turn)
			end, c2)
		end
	end)
end
