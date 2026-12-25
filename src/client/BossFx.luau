-- What every boss attack looks like. Each power has its own built shape: a warning that grows out of the ground or
-- the air, then a blow in four layers (flash, shape, debris, a scar that cools). Drawing only; the server does damage.
local Debris = game:GetService("Debris")
local Kits = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config")).Midnight
local BossFx = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local Y, ZERO = Vector3.yAxis, Vector3.zero
local BLACK, WHITE = Color3.new(), Color3.new(1, 1, 1)
local TAU, FAR = math.pi * 2, 150
local M = Enum.Material
local rnd = math.random

local folder = Instance.new("Folder")
folder.Name = "BossFx"
folder.Parent = workspace

-- Parts are lent out and handed back, so a long fight never keeps creating them.
local idle = { Block = {}, Ball = {}, Cylinder = {}, Wedge = {}, Glow = {} }
local AWAY = CF(0, 9000, 0)
local function take(shape, color, material)
	local p = table.remove(idle[shape])
	if not p then
		p = Instance.new("Part")
		if shape == "Ball" then -- a true ball part cannot be stretched; a sphere mesh can
			Instance.new("SpecialMesh", p).MeshType = Enum.MeshType.Sphere
		elseif shape ~= "Glow" then
			p.Shape = Enum.PartType[shape]
		end
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		if shape == "Glow" then
			Instance.new("PointLight", p).Shadows = false
		end
		p.Parent = folder
	end
	p.Color, p.Material, p.Transparency, p.CFrame = color, material or M.Neon, 1, AWAY
	return p
end

-- A set belongs to one effect; destroying it returns all its parts.
local Set = {}
Set.__index = Set
local function newSet()
	return setmetatable({ parts = {} }, Set)
end
function Set:add(shape, color, material)
	local p = take(shape, color, material)
	table.insert(self.parts, { p, shape })
	return p
end
-- Bosses come at night: every power lights up what it is made of.
-- Lights that overlap share one budget, so a many-part attack never bleaches the floor.
local lit = 0
local function share()
	return math.clamp(2 / math.max(lit, 1), 0.22, 1)
end
function Set:light(at, color, range)
	lit += 1
	local p = self:add("Glow", color)
	p.Size, p.CFrame = V(0.05, 0.05, 0.05), CF(at)
	local l = p.PointLight
	l.Color, l.Range, l.Brightness, l.Enabled = color, math.min(range, 32), 0, true
	return l
end
function Set:Destroy()
	for _, row in self.parts do
		local p, list = row[1], idle[row[2]]
		if row[2] == "Glow" then
			lit -= 1
		end
		if #list < 260 then
			p.CFrame, p.Transparency = AWAY, 1
			if row[2] == "Glow" then
				p.PointLight.Enabled = false
			end
			table.insert(list, p)
		else
			p:Destroy()
		end
	end
	table.clear(self.parts)
end

local function put(p, cf, x, y, z, see)
	p.Size, p.CFrame, p.Transparency = V(math.max(x, 0.05), math.max(y, 0.05), math.max(z, 0.05)), cf, math.clamp(see or 0, 0, 1)
end
local function ball(p, at, d, see)
	put(p, CF(at), d, d, d, see)
end
local function seg(p, a, b, w, h, see)
	if (b - a).Magnitude < 0.02 then
		p.Transparency = 1
		return
	end
	put(p, CFrame.lookAt((a + b) / 2, b), w, h, (b - a).Magnitude, see)
end
local function dir(a)
	return V(math.cos(a), 0, math.sin(a))
end
local function ease(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function out(x)
	return 1 - (1 - math.clamp(x, 0, 1)) ^ 3
end

-- A bending tube (root, limb, eel) from round sections with round joints.
local function tube(S, n, color, material, tip)
	local t = { n = n, rods = {}, knots = {} }
	for i = 1, n do
		local c = tip and color:Lerp(tip, i / n) or color
		t.rods[i], t.knots[i] = S:add("Cylinder", c, material), S:add("Ball", c, material)
	end
	return t
end
-- path(u) gives a point, thick(u) a width; u runs 0..grow along the tube
local function bend(t, path, thick, grow, see)
	local last = path(0)
	for i = 1, t.n do
		local u = i / t.n * grow
		local at, w = path(u), thick(i / t.n)
		local long = (at - last).Magnitude
		if long < 0.02 then
			t.rods[i].Transparency, t.knots[i].Transparency = 1, 1
		else
			put(t.rods[i], CFrame.lookAt((at + last) / 2, at) * A(0, math.pi / 2, 0), long, w, w, see)
			ball(t.knots[i], at, w * 0.98, see)
		end
		last = at
	end
end

-- A hand with jointed fingers. +Y is where the fingers point, -Z is the palm. curl 0 = open, 1 = fist.
local function hand(S, color, material, nail)
	local h = { palm = S:add("Block", color, material), rows = {} }
	for i = 1, 5 do
		h.rows[i] = { S:add("Block", color, material), S:add("Block", color:Lerp(nail or BLACK, 0.18), material), S:add("Ball", color, material) }
	end
	return h
end
local function pose(h, cf, s, curl, see)
	put(h.palm, cf, 1.7 * s, 1.7 * s, 0.6 * s, see)
	for i, f in h.rows do
		local root
		if i == 5 then
			root = cf * CF(0.95 * s, -0.35 * s, -0.05 * s) * A(-curl * 0.9, 0, -0.95 + curl * 0.5)
		else
			root = cf * CF((i - 2.5) * 0.44 * s, 0.82 * s, 0) * A(-curl * (1.25 + i * 0.05), 0, (2.5 - i) * 0.13 * (1 - curl))
		end
		local long = (i == 5 and 0.85 or 1.05 - 0.12 * math.abs(i - 2.4)) * s
		put(f[1], root * CF(0, long / 2, 0), 0.38 * s, long, 0.42 * s, see)
		local joint = root * CF(0, long, 0)
		ball(f[3], joint.Position, 0.43 * s, see)
		local tip = joint * A(-curl * 1.5 - 0.12, 0, 0)
		put(f[2], tip * CF(0, long * 0.44, 0), 0.32 * s, long * 0.92, 0.35 * s, see)
	end
end

-- Soft layers (smoke, flame, sparks): one burst from a hidden part.
local TEX = { smoke = "rbxasset://textures/particles/smoke_main.dds", fire = "rbxasset://textures/particles/fire_main.dds", spark = "rbxasset://textures/particles/sparkles_main.dds" }
local function puff(at, tex, colors, n, size, life, speed, wide)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency = true, false, false, false, 1
	p.Size, p.CFrame = V(wide or 1, 0.4, wide or 1), CF(at)
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Color, e.Enabled = TEX[tex], colors, false
	e.Size = tex == "spark" and NumberSequence.new(size, 0) or NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.45), NumberSequenceKeypoint.new(0.3, size), NumberSequenceKeypoint.new(1, size * 1.5) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, tex == "smoke" and 0.35 or 0), NumberSequenceKeypoint.new(0.5, tex == "smoke" and 0.6 or 0.25), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(life * 0.6, life), NumberRange.new(speed * 0.4, speed), Vector2.new(tex == "spark" and 70 or 38, tex == "spark" and 70 or 38)
	e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-70, 70)
	e.Drag, e.LightEmission = 2.4, tex == "smoke" and 0 or 0.8
	e.Acceleration = tex == "spark" and V(0, -30, 0) or V(0, 5, 0)
	e.Parent, p.Parent = p, folder
	e:Emit(n)
	Debris:AddItem(p, life + 0.2)
end

function BossFx.install(Draw, animate, Fx, Sound)
	local function run(time, S, fn)
		animate(time, { S }, fn)
	end

	-- The danger area is broken ground: a jagged rim exactly as wide as the blow, splits running in from it, and grit
	-- that shivers and lifts as the moment comes.
	local function ground(S, a, b, r, c, busy)
		local d = b - a
		local f = V(d.X, 0, d.Z)
		f = f.Magnitude > 0.1 and f.Unit or dir(rnd() * TAU)
		local s, long = f:Cross(Y), (b - a).Magnitude
		local pts, m = {}, busy and 5 or 7
		for half = 0, 1 do
			local center, sign = half == 0 and b or a, half == 0 and 1 or -1
			for i = 0, m - 1 do
				local t = (i / (m - 1) - 0.5) * math.pi
				table.insert(pts, center + (f * math.cos(t) + s * math.sin(t)) * sign * r * (0.9 + rnd() * 0.12))
			end
			if long > 4 then
				for i = 1, 3 do
					table.insert(pts, (half == 0 and b:Lerp(a, i / 4) or a:Lerp(b, i / 4)) + s * sign * r * (0.88 + rnd() * 0.14))
				end
			end
		end
		local rows = {}
		-- every split is a black gap with a thin line of the power's light down in it
		local function crack(p, q, w, from)
			local up = Y * (0.05 + rnd() * 0.02)
			table.insert(rows, { S:add("Block", BLACK, M.SmoothPlastic), p + up, q + up, w * 2.6, from })
			table.insert(rows, { S:add("Block", c), p + up * 1.8, q + up * 1.8, w * 0.8, from })
		end
		for i, p in pts do
			local after = pts[i % #pts + 1]
			local out = (p - a:Lerp(b, 0.5)) * 0.06
			if i % 3 ~= 0 then -- the rim is never whole
				local kink = p:Lerp(after, 0.35 + rnd() * 0.3) + V(rnd() - 0.5, 0, rnd() - 0.5) * r * 0.22
				crack(p, kink, 0.17, rnd() * 0.12)
				crack(kink, p:Lerp(after, 0.75 + rnd() * 0.2) - out, 0.12, 0.1 + rnd() * 0.12)
			end
			if i % 2 == 0 then
				local mid = p:Lerp(a:Lerp(b, long > 4 and math.clamp((p - a):Dot(d) / d:Dot(d), 0.1, 0.9) or 0.5), 0.35 + rnd() * 0.15) + dir(rnd() * TAU) * r * 0.16
				crack(p, mid, 0.13, 0.12 + rnd() * 0.2)
				crack(mid, mid + (mid - p) * (0.3 + rnd() * 0.4) + dir(rnd() * TAU) * r * 0.2, 0.08, 0.35 + rnd() * 0.25)
			end
		end
		local grit = {}
		for i = 1, busy and 4 or 9 do
			grit[i] = { S:add("Block", Color3.fromRGB(74, 68, 70), M.Slate), a:Lerp(b, rnd()) + dir(rnd() * TAU) * r * math.sqrt(rnd()) + Y * 0.15, 0.2 + rnd() * 0.35, rnd() * 6 }
		end
		return function(u)
			for _, k in rows do
				local g = ease((u - k[5]) / 0.22)
				seg(k[1], k[2], k[2]:Lerp(k[3], g), k[4] * (0.7 + 0.9 * u), 0.05, g <= 0 and 1 or 0.4 - 0.4 * u)
			end
			for _, g in grit do
				local j = 0.12 * u
				put(g[1], CF(g[2] + V((rnd() - 0.5) * j, u ^ 4 * 3.2, (rnd() - 0.5) * j)) * A(u * 4 + g[4], g[4], u * 3), g[3], g[3], g[3], 0)
			end
		end
	end

	-- Shared end of every blow: a two-frame flash with rays, rubble on real arcs, and a scar that glows then cools.
	local function impact(at, r, c, hot, chunk, material, n)
		local S = newSet()
		local core, rays, bits, scar = S:add("Ball", WHITE), {}, {}, {}
		for i = 1, 4 do
			local a = i * TAU / 4 + rnd() * 1.2
			rays[i] = { S:add("Block", i % 2 == 0 and hot or c), (dir(a) + Y * (0.15 + rnd() * 0.9)).Unit, r * (0.45 + rnd() * 0.5) }
		end
		for i = 1, n or 8 do
			local a = rnd() * TAU
			bits[i] = { S:add(i % 3 == 0 and "Wedge" or "Block", chunk:Lerp(BLACK, rnd() * 0.45), material or M.Slate), dir(a) * (r * 0.5 + rnd() * r * 2.2) + Y * (9 + rnd() * 13), 0.35 + rnd() * 0.75, rnd() * 6 }
		end
		for i = 1, 6 do
			local a = i * TAU / 6 + rnd() * 0.7
			local mid = at + dir(a) * r * 0.45 + Y * 0.06
			scar[i] = { S:add("Block", hot), at + Y * 0.06, mid, S:add("Block", hot), mid + dir(a + rnd() - 0.5) * r * 0.55 }
		end
		local ash, glow = c:Lerp(BLACK, 0.88), S:light(at + Y * 5, c:Lerp(WHITE, 0.1), r * 4 + 8)
		run(1.5, S, function(u)
			local t = u * 1.5
			glow.Brightness = 1.7 * share() * math.max(0, 1 - u * 1.15) ^ 1.5
			ball(core, at + Y * 1.2, r * (0.5 + t * 7), t < 0.07 and 0.05 or 1)
			for _, k in rays do
				local g = out(t / 0.13)
				local from = at + Y + k[2] * k[3] * math.max(0, t - 0.04) * 7
				local w = 0.32 * math.max(0, 1 - t / 0.15)
				seg(k[1], from, at + Y + k[2] * k[3] * (0.3 + g), w, w, t < 0.2 and 0 or 1)
			end
			for _, k in bits do
				local p = at + k[2] * t - Y * (24 * t * t)
				put(k[1], CF(V(p.X, math.max(p.Y, at.Y + k[3] * 0.3), p.Z)) * A(t * 9 + k[4], k[4], t * 6), k[3], k[3] * 0.8, k[3], math.max(0, u - 0.7) / 0.3)
			end
			for _, k in scar do
				local cool = hot:Lerp(c, math.min(u * 4, 1)):Lerp(ash, ease((u - 0.2) / 0.45))
				k[1].Color, k[4].Color = cool, cool
				seg(k[1], k[2], k[3], 0.42 * (1 - u * 0.4), 0.05, math.max(0, u - 0.75) / 0.25)
				seg(k[4], k[3], k[5], 0.22 * (1 - u * 0.4), 0.05, math.max(0, u - 0.75) / 0.25)
			end
		end)
	end

	local SMOKE = ColorSequence.new(Color3.fromRGB(92, 84, 88), Color3.fromRGB(34, 30, 38))
	local FLAME = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 240, 150)), ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 122, 24)), ColorSequenceKeypoint.new(1, Color3.fromRGB(120, 18, 8)) })
	local FLESH, SEAM = Color3.fromRGB(168, 160, 172), Color3.fromRGB(42, 36, 50)
	local BARK, PALE = Color3.fromRGB(82, 58, 44), Color3.fromRGB(196, 178, 140)
	local CRUST = Color3.fromRGB(30, 21, 22)

	-- Two-tone lightning: a dark sheath around a bright core.
	local function bolt(S, n, c, hot)
		local t = {}
		for i = 1, n do
			t[i] = { S:add("Block", c:Lerp(BLACK, 0.55)), S:add("Block", hot) }
		end
		return t
	end
	local function strike(t, a, b, wild, w, see)
		local last = a
		for i, k in t do
			local at = a:Lerp(b, i / #t)
			if i < #t then
				at += V(rnd() - 0.5, (rnd() - 0.5) * 0.6, rnd() - 0.5) * wild
			end
			seg(k[1], last, at, w * 2.4, w * 2.4, see + 0.35)
			seg(k[2], last, at, w, w, see)
			last = at
		end
	end

	-- A cut: tapered crescent with a black body, coloured edge and white lip.
	local function crescent(S, c, hot, n)
		local t = {}
		for i = 1, n do
			t[i] = { S:add("Block", c:Lerp(BLACK, 0.9), M.SmoothPlastic), S:add("Block", c), S:add("Block", hot) }
		end
		return t
	end
	local function sweep(t, cf, r, grow, see)
		local n = #t
		for i, k in t do
			local f = (i - 0.5) / n
			local a = (f - 0.5) * 2.5
			local fat = math.sin(f * math.pi) * (f < grow and 1 or 0)
			local at = cf * A(0, a, 0) * CF(0, 0, -r)
			local wide = 2.5 * r / n * 1.12
			local hide = fat <= 0.02 and 1 or see
			put(k[1], at * CF(0, 0, 0.75 * fat), wide, 0.12, 2.1 * fat, hide)
			put(k[2], at * CF(0, 0, -0.45 * fat), wide, 0.2, 0.8 * fat, hide)
			put(k[3], at * CF(0, 0, -0.9 * fat), wide, 0.24, 0.2 * fat, hide)
		end
	end

	-- Each power: warn(ctx) and hit(ctx) build their pieces and return run(u), u from 0 to 1.
	local Warn, Hit, Time = {}, {}, {}

	------------------------------------------------------------------ roots, seeds, flowers, spikes
	function Warn.root(x)
		-- the soil heaves where something is pushing up
		local lumps = {}
		for i = 1, x.busy and 4 or 7 do
			lumps[i] = { x.S:add("Ball", Color3.fromRGB(70, 56, 46), M.Slate), x.a:Lerp(x.b, rnd()) + dir(rnd() * TAU) * x.r * 0.6 * rnd(), 1 + rnd() * 1.6, rnd() * 6 }
		end
		return function(u)
			for _, k in lumps do
				local up = ease(u * 1.3 - 0.1) + 0.1 * math.sin(u * 24 + k[4]) * u
				put(k[1], CF(k[2] + Y * (up * 0.45 - 0.5)), k[3] * 1.5, k[3] * 0.9 * math.max(up, 0.05), k[3] * 1.3, 0)
			end
		end
	end
	Time.root = 1.15
	function Hit.root(x)
		local roots = {}
		for i = 1, x.long > 4 and 6 or 4 do
			local a = i * 2.4 + rnd()
			local base = x.long > 4 and x.a:Lerp(x.b, (i - 0.5) / 6) + dir(a) * rnd() or x.at + dir(a) * x.r * 0.7
			local lean, high = -dir(a) * x.r * (0.7 + rnd() * 0.6), x.r * (1.5 + rnd() * 1.3)
			local curl = dir(a + 1.6) * x.r * 0.5
			roots[i] = { tube(x.S, 6, i % 2 == 0 and BARK or BARK:Lerp(PALE, 0.25), M.Wood, PALE:Lerp(BARK, 0.35)), base, lean, high, curl, 0.9 + rnd() * 0.6, i * 0.025 }
		end
		impact(x.at, x.r, x.c, x.hot, Color3.fromRGB(88, 70, 56), M.Slate, x.busy and 5 or 9)
		return function(u)
			for _, k in roots do
				local t = u - k[7]
				local g = out(t / 0.16) * (1 - ease((t - 0.68) / 0.3))
				local sway = math.sin(u * 9 + k[6] * 7) * 0.25
				bend(k[1], function(v)
					return k[2] - Y * 0.6 + Y * (k[4] * math.sin(v * 2.1)) + k[3] * v * v * 1.3 + k[5] * math.sin(v * 3.6) * (1 + sway)
				end, function(v)
					return k[6] * (1.12 - v)
				end, math.max(g, 0.001), g <= 0.02 and 1 or 0)
			end
		end
	end

	function Warn.spike(x)
		return Warn.root(x)
	end
	Time.spike = 0.95
	function Hit.spike(x)
		local rows = {}
		for i = 1, 6 do
			local a = i * TAU / 6 + rnd()
			local far = i == 1 and 0 or x.r * 0.62
			rows[i] = { tube(x.S, 4, CRUST:Lerp(x.c, 0.18), M.Slate, x.c), x.at + dir(a) * far, (Y + dir(a) * (i == 1 and 0.05 or 0.38)).Unit, i == 1 and x.r * 2.6 or x.r * (1.2 + rnd() * 0.8), 1.1 + rnd() * 0.5, rnd() * 0.08 }
		end
		impact(x.at, x.r, x.c, x.hot, CRUST, M.Slate, 6)
		return function(u)
			for _, k in rows do
				local g = out((u - k[6]) / 0.1) * (1 - ease((u - 0.72) / 0.26))
				bend(k[1], function(v)
					return k[2] + k[3] * (v * k[4] - 0.4)
				end, function(v)
					return k[5] * (1.08 - v)
				end, math.max(g, 0.001), g <= 0.02 and 1 or 0)
			end
		end
	end

	function Warn.seed(x)
		-- a knot of wood swells on a hanging vine, then the vine lets go
		local S, top = x.S, x.at + Y * 24
		local vine, core, wraps = tube(S, 5, BARK, M.Wood), S:add("Ball", BARK, M.Wood), {}
		for i = 1, 6 do
			wraps[i] = S:add("Block", i % 2 == 0 and PALE:Lerp(BARK, 0.5) or BARK:Lerp(BLACK, 0.35), M.Wood)
		end
		return function(u)
			local drop = math.max(0, (u - 0.72) / 0.28) ^ 2
			local size = x.r * 1.15 * ease(u * 1.8)
			local swing = V(math.sin(u * 8), 0, math.cos(u * 6)) * (1 - drop) * 0.8
			local at = top - Y * 9 + swing - Y * (13.4 * drop)
			ball(core, at, size, 0)
			for i, p in wraps do
				put(p, CF(at) * A(i * 1.05, i * 0.7 + u, i * 0.5), size * 1.04, size * 0.13, size * 1.04 * 0.72, 0)
			end
			bend(vine, function(v)
				return top:Lerp(top - Y * 9 + swing, v)
			end, function()
				return 0.35
			end, 1 - drop, drop > 0.9 and 1 or 0)
		end
	end
	Time.seed = 0.5
	function Hit.seed(x)
		impact(x.at, x.r, x.c, x.hot, BARK, M.Wood, 13)
		puff(x.at + Y, "smoke", ColorSequence.new(Color3.fromRGB(150, 124, 96), Color3.fromRGB(70, 56, 48)), 8, 5, 0.9, 13, x.r)
		return function() end
	end

	function Warn.flower(x)
		local buds = {}
		for i = 1, x.busy and 2 or 3 do
			local at = x.at + dir(i * 2.4) * x.r * 0.45
			buds[i] = { tube(x.S, 3, Color3.fromRGB(62, 92, 58), M.Grass), x.S:add("Ball", x.c:Lerp(Color3.fromRGB(226, 70, 132), 0.45)), at, 1.6 + rnd() * 1.4 }
		end
		return function(u)
			for i, k in buds do
				local g = ease(u * 1.4 - i * 0.1)
				local lean = dir(i * 2.4 + u * 2) * 0.35
				bend(k[1], function(v)
					return k[3] + Y * k[4] * v + lean * v * v
				end, function()
					return 0.24
				end, math.max(g, 0.01), 0)
				local s = 0.3 + 1.1 * g * (1 + 0.12 * math.sin(u * 26) * u)
				put(k[2], CF(k[3] + Y * (k[4] * g + s * 0.4) + lean), s, s * 1.45, s, 0)
			end
		end
	end
	Time.flower = 1
	function Hit.flower(x)
		local petals, core = {}, x.S:add("Ball", Color3.fromRGB(255, 214, 92))
		for i = 1, 14 do
			petals[i] = x.S:add("Ball", i <= 8 and x.c:Lerp(Color3.fromRGB(214, 190, 200), 0.6) or x.c:Lerp(Color3.fromRGB(226, 70, 132), 0.7))
		end
		impact(x.at, x.r, x.c, x.hot, Color3.fromRGB(66, 96, 60), M.Grass, 5)
		puff(x.at + Y * 2, "spark", ColorSequence.new(Color3.fromRGB(255, 232, 150), x.c), 16, 0.7, 1, 15, x.r)
		return function(u)
			local g, fade = out(u / 0.2), math.max(0, u - 0.62) / 0.38
			ball(core, x.at + Y * (1.3 + g), 1.7 * g, fade)
			for i, p in petals do
				local inner = i > 8
				local a = inner and i * TAU / 6 + 0.4 or i * TAU / 8
				local open = inner and 0.95 - 0.5 * g or 1.45 - 1.1 * g
				local long = x.r * (inner and 0.75 or 1.12) * g
				put(p, CF(x.at + Y * (1 + g * 0.6)) * A(0, -a + u * 0.4, 0) * A(0, 0, open + fade * 0.5) * CF(long * 0.55, 0, 0), long, 0.22, long * 0.52, fade)
			end
		end
	end

	------------------------------------------------------------------ flesh
	function Warn.palm(x)
		-- a stitched arm feels its way out of the ground, fingers first
		local S = x.S
		local arm, h, seams = tube(S, 4, FLESH, M.SmoothPlastic), hand(S, FLESH, M.SmoothPlastic), {}
		for i = 1, 3 do
			seams[i] = S:add("Cylinder", SEAM, M.SmoothPlastic)
		end
		local turn = rnd() * TAU
		local foot = x.at + dir(turn) * x.r * 0.55
		local s = x.r * 0.42
		return function(u)
			local g = ease(u * 1.15)
			local top = foot + Y * (x.r * 1.75 * g - s) + dir(turn + 1.5) * math.sin(u * 7) * 0.5
			bend(arm, function(v)
				return foot:Lerp(top, v) + dir(turn + 1.5) * math.sin(v * 3) * 0.45 - Y * 0.5
			end, function(v)
				return s * (1.25 - 0.4 * v)
			end, 1, 0)
			for i, p in seams do
				put(p, CF(foot:Lerp(top, i / 4) + dir(turn + 1.5) * math.sin(i / 4 * 3) * 0.45 - Y * 0.4) * A(0, 0, math.pi / 2 + 0.2 * i), 0.1, s * 1.34, s * 1.34, 0)
			end
			local face = CFrame.lookAt(top, V(x.at.X, top.Y, x.at.Z)) * A(0.35 * u, 0, math.sin(u * 9) * 0.16)
			pose(h, face * CF(0, s * 0.7, 0), s, 0.5 - 0.5 * u + 0.12 * math.sin(u * 22), 0)
		end
	end
	Time.palm = 0.75
	function Hit.palm(x)
		-- the hands slam shut over the spot
		local S, s = x.S, x.r * 0.6
		local two, base = { hand(S, FLESH, M.SmoothPlastic), hand(S, FLESH, M.SmoothPlastic) }, rnd() * TAU
		local arms = { tube(S, 3, FLESH, M.SmoothPlastic), tube(S, 3, FLESH, M.SmoothPlastic) }
		impact(x.at, x.r, x.c, x.hot, FLESH, M.SmoothPlastic, 7)
		return function(u)
			local g, fade = out(u / 0.16), math.max(0, u - 0.7) / 0.3
			for i, h in two do
				local d = dir(base + i * math.pi)
				local at = x.at + d * (x.r * (1.25 - 1.02 * g)) + Y * (x.r * 0.75 - fade * x.r * 1.6)
				pose(h, CFrame.lookAt(at, V(x.at.X, at.Y, x.at.Z)) * A(-0.35 * g, 0, 0), s, 0.12 + 0.62 * g, fade)
				bend(arms[i], function(v)
					return at + d * v * x.r * 0.9 - Y * (0.5 + v * v * x.r * 1.1)
				end, function(v)
					return s * (0.95 + 0.35 * v)
				end, 1, fade)
			end
		end
	end

	function Warn.fist(x)
		local h, arm = hand(x.S, x.c:Lerp(BLACK, 0.72), M.SmoothPlastic, WHITE), tube(x.S, 4, x.c:Lerp(BLACK, 0.78), M.SmoothPlastic)
		local rim = {}
		for i = 1, 5 do
			rim[i] = x.S:add("Ball", x.c)
		end
		local s, turn = x.r * 0.72, rnd() * TAU
		return function(u)
			-- lifts, hangs, then drops in the last fifth
			local drop = math.max(0, (u - 0.8) / 0.2) ^ 2
			local high = x.r * (2.2 + 1.6 * ease(u * 1.4)) * (1 - drop) + s * 0.8 * drop
			local at = x.at + Y * high
			local cf = CF(at) * A(0, turn, 0) * A(math.pi, 0, math.sin(u * 30) * 0.05 * u)
			pose(h, cf, s, math.min(1, u * 2.2), 0)
			bend(arm, function(v)
				return at + Y * (s * 0.7 + v * 9) + dir(turn) * v * v * 5
			end, function(v)
				return s * (1.1 + 0.5 * v)
			end, 1, 0.05)
			for i, p in rim do
				ball(p, (cf * CF((i - 3) * 0.44 * s, 0.95 * s, 0.3 * s)).Position, 0.24 * s * u, 0.1)
			end
		end
	end
	Time.fist = 0.6
	function Hit.fist(x)
		local h, ring = hand(x.S, x.c:Lerp(BLACK, 0.72), M.SmoothPlastic, WHITE), {}
		for i = 1, 14 do
			ring[i] = { x.S:add("Wedge", Color3.fromRGB(78, 72, 78), M.Slate), i * TAU / 14, 1.2 + rnd() * 1.8 }
		end
		impact(x.at, x.r, x.c, x.hot, Color3.fromRGB(78, 72, 78), M.Slate, 9)
		puff(x.at + Y * 0.5, "smoke", SMOKE, 9, 5, 0.9, 16, x.r)
		return function(u)
			local fade = math.max(0, u - 0.55) / 0.45
			pose(h, CF(x.at + Y * (x.r * 0.55 + fade * 5)) * A(math.pi, 0, 0), x.r * 0.72, 1, fade)
			for _, k in ring do -- the floor buckles up around it
				local up = out(u / 0.15) * (1 - ease((u - 0.6) / 0.4))
				put(k[1], CF(x.at + dir(k[2]) * x.r * (0.8 + 0.2 * up) + Y * (k[3] * (up - 0.6))) * A(0, -k[2] + math.pi / 2, 0) * A(0.5, 0, 0), 1.7, k[3] * 1.3, 0.8, 0)
			end
		end
	end

	function Warn.bodies(x)
		-- soft shapes swell out of the floor, each on its own beat
		local rows = {}
		for i = 1, 6 do
			rows[i] = { x.S:add("Ball", FLESH:Lerp(x.c, 0.15 + rnd() * 0.2), M.SmoothPlastic), x.S:add("Block", SEAM, M.SmoothPlastic), dir(i * 2.4) * x.r * 0.17 * i ^ 0.7 * 1.4, 1.2 + rnd() * 1.7, rnd() * 6 }
		end
		return function(u)
			for _, k in rows do
				local s = k[4] * (0.25 + ease(u) * 1.15) * (1 + 0.13 * math.sin(u * u * 40 + k[5]))
				local cf = CF(x.at + k[3] + Y * s * 0.45) * A(k[5], k[5] * 2, 0)
				put(k[1], cf, s, s * 0.9, s * 1.05, 0)
				put(k[2], cf * CF(0, 0, -s * 0.46), s * 0.55, 0.09, 0.2, 0)
			end
		end
	end
	Time.bodies = 0.5
	function Hit.bodies(x)
		local gore = Color3.fromRGB(96, 34, 122)
		impact(x.at, x.r, gore, x.hot, gore, M.SmoothPlastic, 14)
		puff(x.at + Y, "smoke", ColorSequence.new(Color3.fromRGB(116, 78, 138), Color3.fromRGB(40, 24, 54)), 7, 4.5, 0.8, 12, x.r)
		local shells = {}
		for i = 1, 6 do
			shells[i] = { x.S:add("Ball", FLESH, M.SmoothPlastic), dir(i * TAU / 6) + Y * 0.6 }
		end
		return function(u)
			for _, k in shells do
				local s = x.r * 0.8 * (1 - u)
				put(k[1], CF(x.at + Y + k[2] * x.r * out(u) * 1.2) * A(u * 8, 0, 0), s, s * 0.25, s, u)
			end
		end
	end

	function Warn.needle(x)
		return Warn.bodies(x)
	end
	Time.needle = 0.6
	function Hit.needle(x)
		local rows = {}
		for i = 1, 18 do
			local d = (dir(i * 2.4) * (0.35 + rnd() * 0.8) + Y * (0.35 + rnd())).Unit
			rows[i] = { x.S:add("Block", i % 4 == 0 and x.hot or SEAM:Lerp(FLESH, rnd() * 0.6), M.SmoothPlastic), d, x.r * (1 + rnd() * 0.9), rnd() * 0.08 }
		end
		impact(x.at, x.r, x.c, x.hot, FLESH, M.SmoothPlastic, 4)
		return function(u)
			for _, k in rows do
				local g = out((u - k[4]) / 0.12) * (1 - ease((u - 0.6) / 0.35))
				seg(k[1], x.at + Y * 0.4, x.at + Y * 0.4 + k[2] * k[3] * g, 0.2, 0.2, g < 0.03 and 1 or 0)
			end
		end
	end

	------------------------------------------------------------------ fire
	local HOT, ORANGE, RED = Color3.fromRGB(255, 226, 120), Color3.fromRGB(255, 112, 14), Color3.fromRGB(158, 20, 4)
	-- a standing column of fire: yellow heart, orange body, red skin, each rising at its own pace
	local function column(S, n)
		local t = {}
		for i = 1, n do
			t[i] = { S:add("Ball", i % 3 == 0 and HOT or i % 3 == 1 and ORANGE or RED), rnd(), rnd() * TAU, i % 3 }
		end
		return t
	end
	local function burn(t, at, r, high, age, see)
		for _, k in t do
			local f = (k[2] + age * (k[4] == 0 and 2.2 or 1.6)) % 1
			local w = r * (k[4] == 0 and 0.55 or k[4] == 1 and 0.85 or 1.05) * (1.05 - f * 0.9) * (0.75 + 0.25 * math.sin(age * 20 + k[3]))
			put(k[1], CF(at + dir(k[3] + f * 3) * r * 0.28 * (k[4] == 0 and 0.3 or 1) + Y * high * f) * A(math.sin(age * 9 + k[3]) * 0.18, k[3], 0.12), w * 0.8, w * 1.5 + high * 0.34 * (1 - f * 0.5), w * 0.8, see + f * f * 0.6 + (k[4] == 0 and 0 or 0.12))
		end
	end

	function Warn.ember(x)
		-- small burning things with blinking mouths circle in from the boss
		local rows = {}
		for i = 1, 5 do
			rows[i] = { x.S:add("Ball", CRUST, M.Slate), x.S:add("Block", HOT), x.S:add("Wedge", ORANGE), x.S:add("Wedge", ORANGE), x.S:add("Block", RED), i * TAU / 5, rnd() * 0.12 }
		end
		return function(u)
			for _, k in rows do
				local function path(v)
					local t = ease(v - k[7] * (1 - v))
					return x.from:Lerp(x.at + Y, t) + (dir(k[6] + v * 7) + Y * math.sin(v * 9 + k[6]) * 0.7) * (4.5 * math.sin(math.pi * math.min(v, 1)) + 0.7) + Y * 5 * math.sin(math.pi * t)
				end
				local at, ahead = path(u), path(u + 0.02)
				local cf = (ahead - at).Magnitude > 0.01 and CFrame.lookAt(at, ahead) or CF(at)
				local flap = math.sin(u * 90 + k[6]) * 0.7
				ball(k[1], at, 1.15, 0)
				put(k[2], cf * CF(0, -0.08, -0.5), 0.75, 0.14 + 0.3 * math.abs(math.sin(u * 28 + k[6])), 0.25, 0)
				put(k[3], cf * CF(-0.75, 0.3, 0.2) * A(0, 0.4, flap), 1.1, 0.08, 0.7, 0.15)
				put(k[4], cf * CF(0.75, 0.3, 0.2) * A(0, -0.4, -flap), 1.1, 0.08, 0.7, 0.15)
				seg(k[5], at, path(u - 0.05), 0.3, 0.3, 0.3)
			end
		end
	end
	Time.ember = 0.55
	function Hit.ember(x)
		local t = column(x.S, 14)
		impact(x.at, x.r, ORANGE, HOT, CRUST, M.CrackedLava, 7)
		puff(x.at + Y, "fire", FLAME, 8, 4, 0.6, 14, x.r)
		return function(u)
			burn(t, x.at, x.r * 0.85, x.r * 1.7, u * 0.55, u * u)
		end
	end

	function Warn.lava(x)
		-- plates of crust tip up over a rising glow
		local plates, glow = {}, x.S:add("Ball", ORANGE)
		for i = 1, 8 do
			plates[i] = { x.S:add("Wedge", CRUST:Lerp(RED, rnd() * 0.12), M.Slate), i * TAU / 8 + rnd() * 0.3, x.r * (0.55 + rnd() * 0.35), 1.6 + rnd() * 1.2 }
		end
		return function(u)
			local g = ease(u)
			put(glow, CF(x.at + Y * (g * 0.8 - 0.6)), x.r * 1.3 * g, x.r * 0.7 * g * (1 + 0.1 * math.sin(u * 30)), x.r * 1.3 * g, 0.05)
			for _, k in plates do
				put(k[1], CF(x.at + dir(k[2]) * k[3] + Y * (g * 0.75 - 0.35)) * A(0, -k[2] - math.pi / 2, 0) * A(-0.2 - g * 0.75 + math.sin(u * 34 + k[2]) * 0.05 * u, 0, 0), x.r * 0.75, 0.6, k[4] * x.r * 0.3, 0)
			end
		end
	end
	Time.lava = 1
	function Hit.lava(x)
		local t, blobs = column(x.S, 22), {}
		for i = 1, 6 do
			blobs[i] = { tube(x.S, 3, ORANGE, M.Neon, RED), dir(i * TAU / 6 + rnd()) * (4 + rnd() * 6) + Y * (13 + rnd() * 9) }
		end
		impact(x.at, x.r, ORANGE, HOT, CRUST, M.CrackedLava, 12)
		puff(x.at + Y * 5, "smoke", SMOKE, 9, 6, 1.4, 13, x.r)
		puff(x.at + Y, "fire", FLAME, 9, 5, 0.7, 26, x.r)
		return function(u)
			local power = out(u / 0.14) * (1 - ease((u - 0.55) / 0.45))
			burn(t, x.at, x.r * 0.85 * (0.4 + 0.6 * power), x.r * 3.6 * power + 0.5, u, 1 - math.min(1, power * 3))
			for _, k in blobs do -- ropes of melt arc off it
				local function path(v)
					local s = math.max(0, u - v * 0.1)
					return x.at + k[2] * s - Y * 22 * s * s
				end
				bend(k[1], path, function(v)
					return 0.8 * (1.1 - v)
				end, 1, u > 0.8 and (u - 0.8) * 5 or 0)
			end
		end
	end

	function Warn.coil(x)
		local rows = {}
		for i = 1, 10 do
			rows[i] = { x.S:add("Block", i % 2 == 0 and HOT or ORANGE), i * TAU / 10 }
		end
		return function(u)
			for _, k in rows do -- sparks chase each other inward, faster and faster
				local a, r = k[2] + u * u * 9, x.r * (1.05 - 0.75 * u)
				seg(k[1], x.at + dir(a) * r + Y * (0.3 + u), x.at + dir(a - 0.35) * r * 1.04 + Y * 0.25, 0.2 + 0.2 * u, 0.2, 0.1)
			end
		end
	end
	Time.coil = 0.85
	function Hit.coil(x)
		local strands, t = {}, column(x.S, 6)
		for i = 1, 3 do
			strands[i] = tube(x.S, 13, i == 1 and HOT or i == 2 and ORANGE or RED, M.Neon, RED)
		end
		impact(x.at, x.r, ORANGE, HOT, CRUST, M.CrackedLava, 6)
		puff(x.at + Y * 2, "fire", FLAME, 7, 4, 0.6, 20, x.r)
		return function(u)
			local g, fade = out(u / 0.3), math.max(0, u - 0.6) / 0.4
			for i, s in strands do
				bend(s, function(v)
					return x.at + dir(i * TAU / 3 + v * 6.5 - u * 9) * x.r * (0.4 + v * 0.55) + Y * v * x.r * 3
				end, function(v)
					return 1.15 * math.sin((0.12 + v * 0.88) * math.pi) + 0.1
				end, math.max(g, 0.01), fade)
			end
			burn(t, x.at, x.r * 0.5, x.r * 2 * g, u * 0.85, fade)
		end
	end

	function Warn.meteor(x)
		local S, big = x.S, x.r * (x.slot == 3 and 1.5 or 0.85)
		local core, plates, tails = S:add("Ball", ORANGE), {}, {}
		for i = 1, 12 do
			plates[i] = { S:add("Wedge", CRUST:Lerp(BLACK, rnd() * 0.4), M.Slate), A(i * 1.9, i * 2.4, i * 0.8) }
		end
		for i = 1, 6 do
			tails[i] = { S:add("Ball", i % 2 == 0 and ORANGE or RED), rnd() * TAU, rnd() }
		end
		local start = x.at + Y * (x.slot == 3 and 62 or 40) + dir(rnd() * TAU) * 9
		return function(u)
			local at = start:Lerp(x.at + Y * big * 0.35, u ^ 2.2)
			local way = (start - x.at).Unit
			ball(core, at, big * 0.93, 0)
			for _, k in plates do
				put(k[1], CF(at) * A(u * 3, u * 2, 0) * k[2] * CF(0, big * 0.4, 0), big * 0.5, big * 0.24, big * 0.56, 0)
			end
			for _, k in tails do
				local f = (k[3] + u * 5) % 1
				put(k[1], CFrame.lookAt(at + way * big * (0.3 + f * 2.1) + dir(k[2]) * big * 0.22, at + way * 90), big * 0.6 * (1 - f), big * 0.6 * (1 - f), big * 1.3 * (1 - f * 0.5), 0.1 + f * 0.8)
			end
		end
	end
	Time.meteor = 0.95
	function Hit.meteor(x)
		local dome, inner, t = x.S:add("Ball", ORANGE), x.S:add("Ball", HOT), column(x.S, 9)
		impact(x.at, x.r, ORANGE, HOT, CRUST, M.CrackedLava, x.slot == 3 and 18 or 9)
		puff(x.at + Y, "smoke", SMOKE, x.slot == 3 and 6 or 5, x.r * 0.8, 1, 16, x.r)
		puff(x.at + Y, "fire", FLAME, 9, x.r, 0.7, 24, x.r)
		return function(u)
			local g = out(u / 0.3)
			ball(dome, x.at, x.r * 2 * g, 0.25 + u * 2)
			ball(inner, x.at, x.r * 1.5 * g, 0.1 + u * 3)
			burn(t, x.at, x.r * 0.7, x.r * 1.8, u, math.max(0, u - 0.45) / 0.55)
		end
	end

	------------------------------------------------------------------ blades
	function Warn.cut(x)
		-- hairlines in the air where the edge will pass, and nothing else moves
		local rows, d = {}, x.b - x.a
		local f = x.long > 4 and d.Unit or dir(rnd() * TAU)
		for i = 1, x.long > 4 and 4 or 3 do
			local mid = x.at + Y * (0.8 + i * 1.1)
			local tilt = f + Y * (rnd() - 0.5) * 0.35 + f:Cross(Y) * (rnd() - 0.5) * 0.35
			local half = x.long > 4 and x.long / 2 or x.r
			rows[i] = { x.S:add("Block", x.hot), x.S:add("Block", BLACK, M.SmoothPlastic), mid - tilt * half, mid + tilt * half, rnd() * 0.45 }
		end
		return function(u)
			for _, k in rows do
				local g = ease((u - k[5]) / 0.3)
				local flick = rnd() < 0.18 and 0.6 or 0
				seg(k[1], k[3], k[3]:Lerp(k[4], g), 0.05 + 0.06 * u, 0.05, g <= 0 and 1 or 0.35 - 0.3 * u + flick)
				seg(k[2], k[3] - Y * 0.1, k[3]:Lerp(k[4], g) - Y * 0.1, 0.04, 0.12 * u, g <= 0 and 1 or 0.2)
			end
		end
	end
	Time.cut = 0.5
	function Hit.cut(x)
		local rows, gashes, d = {}, {}, x.b - x.a
		local f = x.long > 4 and V(d.X, 0, d.Z).Unit or dir(rnd() * TAU)
		local n = x.long > 4 and math.clamp(math.floor(x.long / 6), 2, 4) or 3
		for i = 1, n do
			rows[i] = { crescent(x.S, x.c, x.hot, 12), (x.long > 4 and x.a:Lerp(x.b, (i - 0.5) / n) or x.at) + Y * 2.8, (i % 2 == 0 and 1 or -1) * (0.5 + rnd() * 0.9), (i - 1) * 0.08 }
		end
		for i = 1, 4 do -- clean gashes stay in the floor
			local at = x.a:Lerp(x.b, x.long > 4 and (i - 0.5) / 4 or 0.5) + f:Cross(Y) * (i - 2.5) * x.r * 0.35 + Y * 0.07
			gashes[i] = { x.S:add("Block", x.c), x.S:add("Block", BLACK, M.SmoothPlastic), at - f * x.r, at + f * x.r * (0.8 + rnd() * 0.6) }
		end
		impact(x.at, x.r * 0.8, x.c, x.hot, Color3.fromRGB(52, 46, 52), M.Slate, 6)
		return function(u)
			for _, k in rows do
				local t = (u - k[4]) / 0.45
				sweep(k[1], CFrame.lookAlong(k[2] - f * x.r * 0.9 + f * x.r * 0.5 * t, f) * A(0, 0, k[3]), x.r * (1.5 + x.r * 0.08), t * 5, t < 0 and 1 or math.max(0, t - 0.45) * 2.2)
			end
			for i, k in gashes do
				local g = out((u - i * 0.04) / 0.12)
				local fade = math.max(0, u - 0.7) / 0.3
				seg(k[2], k[3], k[3]:Lerp(k[4], g), 0.34, 0.05, fade)
				seg(k[1], k[3] + Y * 0.02, k[3]:Lerp(k[4], g) + Y * 0.02, 0.12 * (1 - u), 0.05, fade)
			end
		end
	end

	function Warn.sword(x)
		local rows, line = {}, Warn.cut(x)
		for i = 1, 9 do -- a blade grown from teeth, held high over the lane
			rows[i] = { x.S:add("Block", PALE:Lerp(x.c, 0.2), M.SmoothPlastic), x.S:add("Wedge", WHITE:Lerp(PALE, 0.6), M.SmoothPlastic) }
		end
		local f = x.long > 0.5 and (x.b - x.a).Unit or V(0, 0, 1)
		return function(u)
			line(u)
			local fall = math.max(0, (u - 0.82) / 0.18) ^ 2
			local cf = CFrame.lookAlong(x.a + Y * 1.5, f) * A(1.35 - 1.3 * fall + 0.15 * math.sin(u * 4), 0, 0)
			for i, k in rows do
				local z = -i * x.long / 9.5
				local pulse = 1 + 0.14 * math.sin(u * 20 - i)
				put(k[1], cf * CF(0, 0, z), 0.5, 1.4 * pulse, x.long / 9.2, i / 9 > u * 2 and 1 or 0)
				put(k[2], cf * CF(0, -1 * pulse, z) * A(0, 0, math.pi), 0.3, 0.9, 0.7, i / 9 > u * 2 and 1 or 0)
			end
		end
	end
	Time.sword = 0.5
	Hit.sword = Hit.cut

	function Warn.rush(x)
		local rows, f = {}, x.long > 4 and (x.b - x.a).Unit or dir(rnd() * TAU)
		local s = f:Cross(Y)
		for i = 1, 8 do
			rows[i] = { x.S:add("Block", i % 3 == 0 and x.hot or x.c), s * (i - 4.5) / 4 * x.r + Y * (0.5 + rnd() * 5), rnd() }
		end
		return function(u)
			for _, k in rows do -- wind already racing down the lane
				local t = (k[3] + u * (1.5 + u * 2.5)) % 1
				seg(k[1], x.a:Lerp(x.b, math.max(0, t - 0.22)) + k[2], x.a:Lerp(x.b, t) + k[2], 0.07, 0.07 + 0.1 * u, 0.55 - 0.4 * u)
			end
		end
	end
	Time.rush = 0.6
	function Hit.rush(x)
		local cones, lines, f = {}, {}, x.long > 4 and (x.b - x.a).Unit or dir(rnd() * TAU)
		for i = 1, 5 do
			local ring = {}
			for j = 1, 8 do
				ring[j] = x.S:add("Block", i % 2 == 0 and x.hot or x.c)
			end
			cones[i] = ring
		end
		for i = 1, 12 do
			local a = i * 2.4
			lines[i] = { x.S:add("Block", i % 3 == 0 and WHITE or x.c), f:Cross(Y) * math.cos(a) * x.r * 0.8 * rnd() + Y * (1 + math.abs(math.sin(a)) * 4) }
		end
		impact(x.b, x.r, x.c, x.hot, Color3.fromRGB(70, 68, 74), M.Slate, 8)
		return function(u)
			for i, ring in cones do -- shock hoops torn off by the speed
				local t = math.clamp((u - i * 0.05) / 0.5, 0, 1)
				local cf = CFrame.lookAlong(x.a:Lerp(x.b, i / 5.5) + Y * 2.6, f)
				local r = x.r * (0.3 + 0.95 * out(t))
				for j, p in ring do
					local a = j * TAU / 8
					put(p, cf * A(0, 0, a) * CF(0, r, 0), r * 0.84, 0.13 * (1 - t), 0.5 * (1 - t), t <= 0 and 1 or t)
				end
			end
			for _, k in lines do
				seg(k[1], x.a:Lerp(x.b, out(u) * 0.9) + k[2], x.a:Lerp(x.b, math.min(1, out(u * 3))) + k[2], 0.16 * (1 - u), 0.5 * (1 - u), u)
			end
		end
	end

	function Warn.frame(x)
		-- panes appear one drawn frame at a time
		local panes = {}
		for i = 1, x.long > 4 and 4 or 2 do
			local edge = {}
			for j = 1, 4 do
				edge[j] = x.S:add("Block", i % 2 == 0 and x.hot or x.c)
			end
			panes[i] = { edge, x.S:add("Block", x.c:Lerp(BLACK, 0.35), M.Glass), (x.long > 4 and x.a:Lerp(x.b, (i - 0.5) / 4) or x.at) + Y * 2.7, rnd() * TAU }
		end
		return function(u)
			local step = math.floor(u * 14) / 14
			for i, k in panes do
				local on = step >= (i - 1) * 0.12
				local s = x.r * (1.5 - 0.35 * step)
				local cf = CF(k[3]) * A(0, k[4] + math.floor(step * 14) * 0.45, math.floor(step * 7) * 0.12)
				put(k[2], cf, s, s, 0.06, on and 0.72 or 1)
				for j, p in k[1] do
					put(p, cf * A(0, 0, j * math.pi / 2) * CF(0, s / 2, 0), s + 0.12, 0.12, 0.12, on and 0 or 1)
				end
			end
		end
	end
	Time.frame = 0.65
	function Hit.frame(x)
		local rows = {}
		for i = 1, 20 do
			local d = V(rnd() - 0.5, rnd() * 0.8, rnd() - 0.5)
			rows[i] = { x.S:add("Wedge", i % 3 == 0 and x.hot or x.c, i % 3 == 0 and M.Neon or M.Glass), x.a:Lerp(x.b, rnd()) + Y * (1 + rnd() * 3.5), d * 15, 0.5 + rnd() * 1.3, rnd() * 6 }
		end
		impact(x.at, x.r, x.c, x.hot, x.c:Lerp(BLACK, 0.5), M.Glass, 4)
		return function(u)
			for _, k in rows do
				local t = u * 0.65
				put(k[1], CF(k[2] + k[3] * out(u) * 0.6 - Y * 9 * t * t) * A(k[5] + t * 8, k[5], t * 11), 0.07, k[4], k[4] * 0.8, 0.15 + u * u * 0.85)
			end
		end
	end

	------------------------------------------------------------------ water
	local function sea(c, i)
		return i % 3 == 0 and Color3.fromRGB(206, 236, 244) or i % 3 == 1 and c:Lerp(Color3.fromRGB(14, 74, 122), 0.72) or c:Lerp(Color3.fromRGB(8, 40, 84), 0.8)
	end
	function Warn.wave(x)
		local rows = {}
		for i = 1, 12 do
			rows[i] = { x.S:add("Ball", sea(x.c, i), M.Neon), (i - 0.5) / 12, rnd() * 6 }
		end
		return function(u)
			for _, k in rows do -- the water draws together before it stands up
				local swell = ease(u) * (0.8 + 0.4 * math.sin(u * 15 + k[3]))
				put(k[1], CF(x.a:Lerp(x.b, k[2]) + Y * swell * 0.4), 2.6, 0.5 + swell * 1.9, x.r * 1.5 * ease(u * 2), 0.25)
			end
		end
	end
	Time.wave = 1.05
	function Hit.wave(x)
		local cols, d = {}, x.b - x.a
		local f = x.long > 4 and V(d.X, 0, d.Z).Unit or V(1, 0, 0)
		local s = f:Cross(Y)
		if s:Dot(x.at - x.from) < 0 then
			s = -s
		end
		for i = 1, 11 do
			cols[i] = { tube(x.S, 5, sea(x.c, 1), M.Neon, sea(x.c, 2)), x.S:add("Ball", sea(x.c, 3), M.SmoothPlastic), (i - 0.5) / 11, rnd() * 0.5 }
		end
		impact(x.at, x.r, x.c, x.hot, sea(x.c, 1), M.Neon, 10)
		puff(x.at + Y * 2, "smoke", ColorSequence.new(Color3.fromRGB(226, 246, 252), x.c), 10, 4.5, 0.9, 13, x.long * 0.7 + 2)
		return function(u)
			for _, k in cols do -- stands, curls over, crashes
				local t = u + k[4] * 0.08
				local up = out(t / 0.22) * (1 - ease((t - 0.55) / 0.4))
				local curl = ease((t - 0.12) / 0.45)
				local high = x.r * (1.9 + 0.35 * math.sin(k[3] * 9))
				local function path(v)
					return x.a:Lerp(x.b, k[3]) + s * (x.r * (-0.7 + v * v * curl * 2) + curl * 1.2) + Y * (high * up * math.sin(v * (1.5 + curl * 0.9)) - 0.3)
				end
				bend(k[1], path, function(v)
					return (x.long / 11 + 0.8) * (1.15 - 0.5 * v)
				end, 1, 0.15 + math.max(0, u - 0.7) * 2.8)
				ball(k[2], path(1), 1.5 * up + 0.1, math.max(0, u - 0.7) * 3)
			end
		end
	end

	function Warn.fish(x)
		local rows = {}
		for i = 1, x.busy and 2 or 3 do
			local skin = x.c:Lerp(Color3.fromRGB(28, 34, 58), 0.45 + rnd() * 0.3)
			rows[i] = { x.S:add("Ball", skin, M.SmoothPlastic), x.S:add("Wedge", skin:Lerp(BLACK, 0.3), M.SmoothPlastic), x.S:add("Wedge", skin:Lerp(BLACK, 0.3), M.SmoothPlastic), x.S:add("Ball", WHITE, M.SmoothPlastic), x.S:add("Block", x.hot), x.S:add("Block", WHITE, M.SmoothPlastic), i * TAU / 3, (i - 1) * 0.07 }
		end
		return function(u)
			for _, k in rows do
				local function path(v)
					local t = math.clamp(v - k[8] * (1 - v), 0, 1.05)
					local wide = math.sin(math.pi * math.min(t, 1))
					return x.from:Lerp(x.at + Y * 1.2, t * t) + dir(k[7] + v * 4) * (6 * wide + 0.5) + Y * (4 * wide)
				end
				local at, ahead = path(u), path(u + 0.02)
				local cf = (ahead - at).Magnitude > 0.01 and CFrame.lookAt(at, ahead) or CF(at)
				local wag = math.sin(u * 44 + k[7]) * 0.5
				local bite = 0.25 + 0.5 * math.abs(math.sin(u * 17 + k[7]))
				put(k[1], cf, 1.1, 1.7, 3.4, 0)
				put(k[2], cf * CF(0, 0, 2.1) * A(0, wag, 0), 0.2, 2.1, 1.5, 0)
				put(k[3], cf * CF(0, 1.05, 0.3), 0.18, 0.9, 1.5, 0)
				ball(k[4], (cf * CF(0.45, 0.35, -1.05)).Position, 0.42, 0)
				put(k[5], cf * CF(0, -0.35, -1.45), 0.8, bite, 0.5, 0)
				put(k[6], cf * CF(0, -0.35 + bite * 0.5, -1.62), 0.72, 0.16, 0.12, 0)
			end
		end
	end
	local function splash(x, n)
		local rows = {}
		for i = 1, n do
			rows[i] = { tube(x.S, 3, sea(x.c, i), M.Neon, sea(x.c, 3)), dir(i * TAU / n + rnd() * 0.4), 5 + rnd() * 6, 9 + rnd() * 7 }
		end
		impact(x.at, x.r, x.c, x.hot, sea(x.c, 1), M.Neon, 5)
		puff(x.at + Y, "smoke", ColorSequence.new(Color3.fromRGB(226, 246, 252), x.c), 6, 3.6, 0.7, 13, x.r)
		return function(u)
			for _, k in rows do
				bend(k[1], function(v)
					local t = math.max(0, u * 0.75 - v * 0.09)
					return x.at + k[2] * (x.r * 0.3 + k[3] * t) + Y * (k[4] * t - 19 * t * t)
				end, function(v)
					return 1.1 * (1.15 - v) * (1 - u * 0.6)
				end, 1, 0.1 + u * u * 0.9)
			end
		end
	end
	Time.fish = 0.75
	function Hit.fish(x)
		return splash(x, 9)
	end

	function Warn.eel(x)
		local rows = {}
		for i = 1, 8 do
			rows[i] = { x.S:add("Ball", sea(x.c, i), M.Neon), i * TAU / 8 }
		end
		return function(u)
			for _, k in rows do -- a shape circles under the floor
				local a = k[2] * 0.45 + u * 9
				put(k[1], CF(x.at + dir(a) * x.r * 0.68 + Y * 0.05) * A(0, -a, 0), 1.3, 0.5 + 0.7 * u, 1.8, 0.15)
			end
		end
	end
	Time.eel = 1
	function Hit.eel(x)
		local skin = x.c:Lerp(Color3.fromRGB(20, 26, 48), 0.6)
		local body, fins, jaw, eyes, wet = tube(x.S, 10, skin, M.SmoothPlastic, x.c:Lerp(skin, 0.5)), {}, {}, {}, splash(x, 7)
		for i = 1, 6 do
			fins[i] = x.S:add("Wedge", x.c)
		end
		for i = 1, 2 do
			jaw[i], eyes[i] = x.S:add("Wedge", skin, M.SmoothPlastic), x.S:add("Ball", x.hot)
		end
		local d = dir(rnd() * TAU)
		local function path(v)
			return x.at + d * (v * 2 - 1) * x.r * 1.05 + Y * (x.r * 2.1 * math.sin(math.clamp(v, 0, 1) * math.pi) - 1.2)
		end
		return function(u)
			wet(math.min(u * 1.3, 1))
			local head = math.min(u * 2.1, 1.05)
			local tail = math.clamp(u * 2.1 - 0.95, 0, 1)
			local span = math.max(head - tail, 0.01)
			bend(body, function(v)
				return path(tail + span * v)
			end, function(v)
				return 0.5 + 1.8 * math.sin(math.min(v * 0.75 + 0.12, 1) * math.pi) ^ 0.7
			end, 1, u > 0.95 and 1 or 0)
			local at, back = path(head), path(head - 0.04)
			local cf = CFrame.lookAt(at, at + (at - back))
			for i = 1, 2 do
				local s = i == 1 and 1 or -1
				put(jaw[i], cf * CF(0, s * 0.45, -0.9) * A(s * 0.4, 0, i == 1 and 0 or math.pi), 1.5, 0.8, 2.2, u > 0.55 and 1 or 0)
				ball(eyes[i], (cf * CF(s * 0.65, 0.5, 0)).Position, 0.42, u > 0.55 and 1 or 0)
			end
			for i, p in fins do
				local v = tail + span * i / 7
				local here, nextAt = path(v), path(v + 0.03)
				put(p, CFrame.lookAt(here, nextAt) * CF(0, 1.25, 0), 0.14, 1.3, 1.2, u > 0.9 and 1 or 0.15)
			end
		end
	end

	function Warn.whirl(x)
		local rows = {}
		for i = 1, 28 do
			rows[i] = { x.S:add("Block", sea(x.c, i), M.Neon), i / 28, i % 4 * TAU / 4 }
		end
		return function(u)
			for _, k in rows do -- four arms of water wind down into the middle
				local f = (k[2] - u * 0.8) % 1
				local a = k[3] + f * 4.4 + u * 6
				local r = x.r * (0.12 + f * 0.9)
				put(k[1], CF(x.at + dir(a) * r + Y * (0.15 + f * 0.6)) * A(0, -a + 0.35, 0), 0.35 + 0.6 * f, 0.3, x.r * 0.42 * (0.3 + f), 0.1 + 0.6 * (1 - ease(u * 3)))
			end
		end
	end
	Time.whirl = 0.95
	function Hit.whirl(x)
		local spout, wet = {}, splash(x, 8)
		for i = 1, 3 do
			spout[i] = tube(x.S, 14, sea(x.c, i), M.Neon, sea(x.c, i + 1))
		end
		return function(u)
			wet(u)
			local g, fade = out(u / 0.25), math.max(0, u - 0.55) / 0.45
			for i, t in spout do
				bend(t, function(v)
					return x.at + dir(i * TAU / 3 + v * 8 - u * 13) * x.r * (0.14 + v * v * 0.5) + Y * v * x.r * 1.8
				end, function(v)
					return (0.35 + 1.1 * v) * (1.25 - v)
				end, math.max(g, 0.01), 0.1 + fade)
			end
		end
	end

	------------------------------------------------------------------ raw energy
	function Warn.orb(x)
		local S = x.S
		local core, shell, arcs, motes = S:add("Ball", x.hot), S:add("Ball", x.c:Lerp(BLACK, 0.5), M.ForceField), {}, {}
		for i = 1, 3 do
			arcs[i] = bolt(S, 3, x.c, x.hot)
		end
		for i = 1, 6 do
			motes[i] = { S:add("Block", x.c), rnd() * TAU, rnd() }
		end
		return function(u)
			-- swells at the hand, then is thrown in the last third
			local go = math.max(0, (u - 0.62) / 0.38)
			local at = x.from:Lerp(x.at + Y * 1.2, go * go) + Y * 7 * math.sin(go * math.pi)
			local s = x.r * 0.62 * ease(u * 1.7) * (1 + 0.09 * math.sin(u * 50))
			ball(core, at, s * 0.62, 0)
			ball(shell, at, s * 1.15, 0.1)
			for i, t in arcs do
				local d = V(math.sin(i * 2 + u * 31), math.cos(i * 3 + u * 23), math.sin(i + u * 27)).Unit
				strike(t, at + d * s * 0.3, at + d * s * 1.5, 0.9, 0.09, 0)
			end
			for _, k in motes do
				local f = (k[3] + u * 3) % 1
				local d = (dir(k[2]) + Y * math.sin(k[2] * 3)).Unit
				seg(k[1], at + d * s * (3 - 2.5 * f), at + d * s * (3.7 - 2.5 * f), 0.1, 0.1, go > 0 and 1 or 1 - f)
			end
		end
	end
	Time.orb = 0.7
	function Hit.orb(x)
		local S = x.S
		local core, shell, arcs = S:add("Ball", x.hot), S:add("Ball", x.c), {}
		for i = 1, 6 do
			arcs[i] = { bolt(S, 5, x.c, x.hot), dir(i * TAU / 6 + rnd()) }
		end
		impact(x.at, x.r, x.c, x.hot, Color3.fromRGB(64, 58, 66), M.Slate, 9)
		puff(x.at + Y, "spark", ColorSequence.new(x.hot, x.c), 18, 0.9, 0.7, 26, 2)
		return function(u)
			ball(core, x.at + Y, x.r * 1.2 * out(u / 0.2), 0.05 + u * 4)
			ball(shell, x.at + Y, x.r * 2 * out(u / 0.3), 0.35 + u * 1.7)
			for _, k in arcs do
				strike(k[1], x.at + Y + k[2] * x.r * u, x.at + k[2] * x.r * (0.8 + u * 0.5) + Y * 0.3, 1.8, 0.16 * (1 - u), rnd() < 0.3 and 1 or u * u)
			end
		end
	end

	function Warn.bolt(x)
		local rows = {}
		for i = 1, 4 do
			rows[i] = { bolt(x.S, 3, x.c, x.hot), rnd() * TAU }
		end
		return function(u)
			for _, k in rows do -- static crawls over the spot, reaching higher each time
				local p = x.at + dir(k[2] + math.floor(u * 11) * 2.1) * x.r * 0.75
				strike(k[1], p, x.at + Y * (0.4 + u * 4.5), 0.9, 0.05 + 0.05 * u, rnd() < 0.55 - 0.4 * u and 1 or 0.1)
			end
		end
	end
	Time.bolt = 0.5
	function Hit.bolt(x)
		local main, forks = bolt(x.S, 9, x.c, x.hot), {}
		for i = 1, 4 do
			forks[i] = { bolt(x.S, 4, x.c, x.hot), dir(i * TAU / 4 + rnd()) }
		end
		impact(x.at, x.r, x.c, x.hot, Color3.fromRGB(64, 58, 66), M.Slate, 7)
		puff(x.at + Y, "spark", ColorSequence.new(x.hot, x.c), 12, 0.8, 0.6, 24, 2)
		return function(u)
			local see = (u > 0.3 and u < 0.42) and 1 or math.max(0, u - 0.5) * 2 -- one blink, one afterstroke
			strike(main, x.at + Y * 34, x.at, 3.4, 0.5 * (1 - u * 0.7), see)
			for _, k in forks do
				strike(k[1], x.at + Y * 7, x.at + k[2] * x.r, 1.6, 0.16, see)
			end
		end
	end

	function Warn.pulse(x)
		local rows = {}
		for i = 1, x.long > 4 and 7 or 4 do
			rows[i] = { bolt(x.S, 3, x.c, x.hot), (i - 0.5) / 7, rnd() * 6 }
		end
		return function(u)
			for i, k in rows do -- posts of force thicken along the line
				local at = x.long > 4 and x.a:Lerp(x.b, k[2]) or x.at + dir(i * TAU / 4) * x.r * 0.6
				strike(k[1], at, at + Y * (0.5 + 5 * ease(u)), 0.5, 0.06 + 0.12 * u, rnd() < 0.2 and 0.9 or 0.25 - 0.2 * u)
			end
		end
	end
	Time.pulse = 0.75
	function Hit.pulse(x)
		local rings, posts = {}, {}
		for i = 1, 3 do
			local ring = {}
			for j = 1, 14 do
				ring[j] = x.S:add("Block", j % 4 == 0 and x.hot or i == 2 and x.c:Lerp(BLACK, 0.6) or x.c)
			end
			rings[i] = ring
		end
		for i = 1, 5 do
			posts[i] = { bolt(x.S, 4, x.c, x.hot), x.a:Lerp(x.b, (i - 0.5) / 5) }
		end
		impact(x.at, x.r, x.c, x.hot, Color3.fromRGB(64, 58, 66), M.Slate, 8)
		return function(u)
			for i, ring in rings do -- torn, uneven rings, one after another
				local t = math.clamp((u - i * 0.1 + 0.1) / 0.7, 0, 1)
				local r = x.r * (0.2 + 1.05 * out(t))
				for j, p in ring do
					local a = j * TAU / 14 + i
					local high = (1 - t) * (1.2 + 1.6 * math.abs(math.sin(j * 2.7 + i)))
					put(p, CF(x.at + dir(a) * r + Y * high * 0.5) * A(0, -a, 0), 0.22, high, r * 0.46, t <= 0 and 1 or t ^ 2)
				end
			end
			for _, k in posts do
				strike(k[1], k[2], k[2] + Y * 10 * (1 - u), 1.4, 0.24 * (1 - u), u)
			end
		end
	end

	function Warn.beam(x)
		local S = x.S
		local core, line, motes = S:add("Ball", x.hot), S:add("Block", x.c), {}
		for i = 1, 14 do
			motes[i] = { S:add("Block", i % 3 == 0 and WHITE or x.c), i * 2.4, rnd() }
		end
		return function(u)
			local s = 0.4 + 2.6 * ease(u) * (u > 0.88 and 1 - (u - 0.88) * 5 or 1) -- pinches shut just before it fires
			ball(core, x.from, s, 0)
			seg(line, x.from, x.b + Y * 1.5, 0.05 + 0.1 * u, 0.05 + 0.1 * u, 0.75 - 0.35 * u)
			for _, k in motes do
				local f = (k[3] + u * (1.5 + u * 2)) % 1
				local d = (dir(k[2]) + Y * math.sin(k[2] * 2.1) * 0.9).Unit
				seg(k[1], x.from + d * (8.5 - 8 * f), x.from + d * (10 - 8 * f), 0.12, 0.12, 1 - f)
			end
		end
	end
	Time.beam = 0.9
	function Hit.beam(x)
		local S, to = x.S, x.b + Y * 1.5
		local layers = { S:add("Cylinder", WHITE), S:add("Cylinder", x.c), S:add("Cylinder", x.c:Lerp(BLACK, 0.55)) }
		local wraps, arcs = {}, {}
		for i = 1, 2 do
			wraps[i] = tube(S, 12, i == 1 and x.c:Lerp(BLACK, 0.8) or x.hot, i == 1 and M.SmoothPlastic or M.Neon)
			arcs[i] = bolt(S, 9, x.c, x.hot)
		end
		impact(x.b, x.r, x.c, x.hot, Color3.fromRGB(64, 58, 66), M.Slate, 12)
		puff(x.b + Y, "spark", ColorSequence.new(WHITE, x.c), 20, 1.1, 0.8, 32, 3)
		local cf = CFrame.lookAt(x.from, to)
		local long = (to - x.from).Magnitude
		return function(u)
			local w = x.r * 0.8 * (u < 0.12 and out(u / 0.12) or 1 - ease((u - 0.45) / 0.5)) * (1 + 0.08 * math.sin(u * 90))
			for i, p in layers do
				put(p, cf * CF(0, 0, -long / 2) * A(0, math.pi / 2, 0), long, w * (0.45 + i * 0.32), w * (0.45 + i * 0.32), w < 0.1 and 1 or (i - 1) * 0.36)
			end
			for i, t in wraps do
				bend(t, function(v)
					return (cf * A(0, 0, v * 11 + i * math.pi - u * 16) * CF(0, w * 0.95 + 0.1, -long * v)).Position
				end, function()
					return 0.32 * w / x.r + 0.05
				end, 1, w < 0.15 and 1 or 0)
			end
			for _, t in arcs do
				strike(t, x.from, to, w * 2.2 + 0.3, 0.11, rnd() < 0.35 and 1 or u)
			end
		end
	end

	------------------------------------------------------------------ swarms and gates
	local function bugs(S, n, c)
		local t = {}
		for i = 1, n do
			t[i] = { S:add("Ball", Color3.fromRGB(34, 24, 18):Lerp(c, 0.12), M.SmoothPlastic), S:add("Block", c:Lerp(PALE, 0.5), M.Glass), S:add("Block", c:Lerp(PALE, 0.5), M.Glass), rnd() * TAU, rnd(), 0.6 + rnd() * 0.5 }
		end
		return t
	end
	local function fly(k, at, ahead, age, see)
		local cf = (ahead - at).Magnitude > 0.01 and CFrame.lookAt(at, ahead) or CF(at)
		local flap, s = math.sin(age * 85 + k[4]) * 0.9, k[6]
		put(k[1], cf, 0.55 * s, 0.4 * s, 1.25 * s, see)
		put(k[2], cf * CF(-0.5 * s, 0.25 * s, 0.1) * A(0, 0.35, flap), 0.9 * s, 0.05, 0.5 * s, see + 0.3)
		put(k[3], cf * CF(0.5 * s, 0.25 * s, 0.1) * A(0, -0.35, -flap), 0.9 * s, 0.05, 0.5 * s, see + 0.3)
	end
	function Warn.swarm(x)
		local t = bugs(x.S, x.busy and 7 or 13, x.c)
		return function(u)
			for _, k in t do
				local function path(v)
					local f = ease(math.clamp(v * 1.25 - k[5] * 0.25, 0, 1))
					local loose = 3.2 * math.sin(f * math.pi) + x.r * 0.7
					return x.from:Lerp(x.at + Y * 2.2, f) + V(math.cos(k[4] + v * 13), math.sin(k[4] * 2 + v * 17) * 0.6, math.sin(k[4] + v * 11)) * loose
				end
				fly(k, path(u), path(u + 0.015), u, 0)
			end
		end
	end
	Time.swarm = 0.85
	function Hit.swarm(x)
		local t = bugs(x.S, x.busy and 8 or 14, x.c)
		impact(x.at, x.r, x.c, x.hot, Color3.fromRGB(48, 38, 26), M.Slate, 6)
		puff(x.at + Y, "smoke", ColorSequence.new(x.c:Lerp(BLACK, 0.3), Color3.fromRGB(32, 28, 16)), 7, 4, 0.8, 10, x.r)
		return function(u)
			for _, k in t do -- a biting funnel that breaks apart
				local function path(v)
					local a = k[4] + v * 12
					return x.at + dir(a) * x.r * (0.35 + 0.7 * k[5] + v * v * 1.3) + Y * (0.5 + (k[5] * 5 + v * 4) * out(v * 2))
				end
				fly(k, path(u), path(u + 0.02), u, math.max(0, u - 0.6) * 2.5)
			end
		end
	end

	local function gate(S, c)
		local g = {}
		local stone = Color3.fromRGB(58, 50, 66)
		for i, row in {
			{ 0, 0, 0, 1, 1, 0.16, stone, M.Slate }, { -0.46, 0, 0, 0.14, 1.1, 0.26, stone:Lerp(BLACK, 0.4), M.Slate }, { 0.46, 0, 0, 0.14, 1.1, 0.26, stone:Lerp(BLACK, 0.4), M.Slate },
			{ 0, 0.52, 0, 1.24, 0.15, 0.32, stone:Lerp(BLACK, 0.5), M.Slate }, { 0, 0.62, 0, 0.9, 0.07, 0.26, c, M.Neon }, { 0, 0, -0.09, 0.03, 0.96, 0.02, c, M.Neon },
			{ -0.2, 0.05, -0.11, 0.22, 0.05, 0.05, Color3.fromRGB(126, 98, 58), M.Metal }, { 0.2, 0.05, -0.11, 0.22, 0.05, 0.05, Color3.fromRGB(126, 98, 58), M.Metal },
			{ -0.2, -0.28, -0.11, 0.3, 0.04, 0.05, Color3.fromRGB(126, 98, 58), M.Metal }, { 0.2, -0.28, -0.11, 0.3, 0.04, 0.05, Color3.fromRGB(126, 98, 58), M.Metal },
		} do
			g[i] = { S:add("Block", row[7], row[8]), row }
		end
		return g
	end
	local function stand(g, cf, w, h, see)
		for _, k in g do
			local r = k[2]
			put(k[1], cf * CF(r[1] * w, r[2] * h, r[3] * w), r[4] * w, r[5] * h, r[6] * w, see)
		end
	end
	local function gateRow(x)
		local rows, n = {}, x.long > 4 and 3 or 1
		local f = x.long > 4 and (x.b - x.a).Unit or dir(x.turn)
		for i = 1, n do
			local at = n > 1 and x.a:Lerp(x.b, (i - 0.5) / n) or x.at
			rows[i] = { gate(x.S, x.c), CFrame.lookAlong(at, f:Cross(Y)) * A(0, n > 1 and 0 or (i - 1), 0), (i - 1) * 0.05 }
		end
		return rows, x.r * (n > 1 and 1.75 or 1.5), x.r * 2.4
	end
	function Warn.gate(x)
		local rows, w, h = gateRow(x)
		return function(u)
			for _, k in rows do -- hangs overhead, sways, then drops
				local fall = math.max(0, (u - 0.8 - k[3]) / (0.2 - k[3])) ^ 2
				stand(k[1], k[2] * CF(0, h * 0.5 + 17 * (1 - fall), 0) * A(0, 0, math.sin(u * 5) * 0.07 * (1 - fall)), w, h, 1 - ease(u * 3))
			end
		end
	end
	Time.gate = 1
	function Hit.gate(x)
		local rows, w, h = gateRow(x)
		impact(x.at, x.r, x.c, x.hot, Color3.fromRGB(58, 50, 66), M.Slate, 11)
		puff(x.at + Y * 0.5, "smoke", SMOKE, 10, 5, 1, 16, x.long * 0.6 + x.r)
		return function(u)
			for _, k in rows do
				local sink = ease((u - 0.55) / 0.45)
				stand(k[1], k[2] * CF(0, h * (0.5 - sink * 1.1) - 0.2, 0) * A(math.exp(-u * 9) * math.sin(u * 50) * 0.05, 0, 0), w, h, sink * 0.6)
			end
		end
	end

	------------------------------------------------------------------ the place an ultimate happens in
	-- Returns a set and step(open, age): big slow pieces around the arena, never between you and the boss.
	local Place = {}
	function Place.Mahito(S, c) -- hands as big as houses, closing by a finger's width at a time
		local rows = {}
		for i = 1, 8 do
			rows[i] = { hand(S, FLESH:Lerp(c, 0.12), M.SmoothPlastic), tube(S, 3, FLESH:Lerp(c, 0.12), M.SmoothPlastic), i * TAU / 8 + 0.2, 6 + i % 3 * 1.4, S:add("Cylinder", SEAM, M.SmoothPlastic) }
		end
		return function(o, open, age)
			for i, k in rows do
				local s = k[4]
				local at = o + dir(k[3]) * (41 - 4 * open) + Y * (-26 + open * (31 + i % 2 * 5) + math.sin(age * 0.9 + i) * 1.2)
				local cf = CFrame.lookAt(at, V(o.X, at.Y, o.Z)) * A(-0.3 - 0.1 * math.sin(age * 0.7 + i), 0, math.sin(age * 0.6 + i * 2) * 0.1)
				pose(k[1], cf, s, 0.28 + 0.2 * math.sin(age * 1.1 + i * 1.7), 1 - open * 1.4)
				bend(k[2], function(v)
					return (cf * CF(0, -s * (0.6 + v * 3), s * v * v * 1.6)).Position
				end, function(v)
					return s * (1.15 + 0.3 * v)
				end, 1, 1 - open * 1.4)
				put(k[5], cf * CF(0, -s * 1.1, 0) * A(0, 0, math.pi / 2), 0.35, s * 1.35, s * 1.35, 1 - open * 1.4)
			end
		end
	end
	function Place.Jogo(S) -- inside the crater: crust peaks, falls of melt, fire standing on the rim
		local peaks, falls, fires = {}, {}, {}
		for i = 1, 22 do
			peaks[i] = { S:add("Wedge", Color3.fromRGB(150, 58, 34):Lerp(BLACK, rnd() * 0.35), M.CrackedLava), S:add("Ball", i % 2 == 0 and ORANGE or RED), i * TAU / 22, 17 + rnd() * 17, 36 + i % 3 * 5 }
		end
		for i = 1, 6 do
			falls[i] = { tube(S, 6, HOT, M.Neon, RED), i * TAU / 6 + 0.3 }
			fires[i] = { column(S, 7), i * TAU / 6 + 0.8 }
		end
		return function(o, open, age)
			for i, k in peaks do
				local up = k[4] * open
				local cf = CF(o + dir(k[3]) * k[5] + Y * (up / 2 - 11)) * A(0, -k[3] - math.pi / 2, 0) * A(-0.18, 0, 0)
				put(k[1], cf, 11, up, 9, 0)
				-- melt pooled at the foot of each peak, breathing
				put(k[2], CF(o + dir(k[3]) * (k[5] - 6) - Y * 3 * open), 9, 3.4 + 0.7 * math.sin(age * 3 + i), 9, 1 - open * 2)
			end
			for _, k in falls do
				bend(k[1], function(v)
					return o + dir(k[2] + math.sin(v * 4 + age) * 0.03) * (39 - v * 8) + Y * (13 * open - v * v * 24)
				end, function(v)
					return 1.6 + v * 1.8 + 0.4 * math.sin(age * 5 - v * 14)
				end, math.max(open, 0.01), 0)
			end
			for _, k in fires do
				burn(k[1], o + dir(k[2]) * 35 - Y * 9, 4 * open, 19 * open, age * 0.6, 1 - open)
			end
		end
	end
	function Place.Sukuna(S, c) -- a cage of tusks, red water, thin cuts always passing somewhere
		local tusks, lines, skulls = {}, {}, {}
		for i = 1, 16 do
			tusks[i] = { tube(S, 6, Color3.fromRGB(26, 16, 20), M.SmoothPlastic, Color3.fromRGB(214, 196, 178)), i * TAU / 16, 25 + i % 2 * 9 }
		end
		for i = 1, 9 do
			lines[i] = { S:add("Block", i % 3 == 0 and WHITE or c), rnd() * TAU, rnd(), 6 + rnd() * 20 }
		end
		for i = 1, 12 do
			skulls[i] = { S:add("Block", Color3.fromRGB(38, 20, 24), M.Slate), S:add("Wedge", c:Lerp(BLACK, 0.35)), i * TAU / 12 }
		end
		return function(o, open, age)
			for i, k in tusks do
				bend(k[1], function(v)
					return o + dir(k[2] + 0.12 * math.sin(v * 3)) * (39 - 17 * v * v) + Y * (-11 + k[3] * math.sin(v * 1.9))
				end, function(v)
					return 4.4 * (1.06 - v)
				end, math.max(ease(open * 1.4 - i * 0.02), 0.01), 1 - open * 2)
			end
			for i, k in skulls do -- stepped black altar stones with a red lip
				local cf = CF(o + dir(k[3]) * 30 + Y * (-12 + 6 * open)) * A(0, -k[3], 0)
				put(k[1], cf, 6, 5 + i % 3 * 2, 8, 1 - open * 2)
				put(k[2], cf * CF(-3, 2.6 + i % 3, 0), 0.5, 0.7, 8, 1 - open * 2)
			end
			for _, k in lines do
				local f = (k[3] + age * 0.42) % 1
				local d = dir(k[2] + math.floor(k[3] + age * 0.42) * 2.4)
				local mid = o + d:Cross(Y) * (24 + k[4] * 0.4) + Y * k[4]
				local g = out(f * 5)
				seg(k[1], mid - d * 26, mid - d * 26 + d * 52 * g, 0.09, 0.4 * (1 - f), f > 0.5 and 1 or 1 - open + f)
			end
		end
	end
	function Place.ToxicKing(S, c) -- the sea stands up all around and things swim along its face
		local cols, eels = {}, {}
		for i = 1, 26 do
			cols[i] = { tube(S, 4, sea(c, 2), M.Neon, sea(c, 1)), S:add("Ball", sea(c, 3)), i * TAU / 26 }
		end
		for i = 1, 3 do
			local skin = c:Lerp(Color3.fromRGB(16, 24, 48), 0.72)
			eels[i] = { tube(S, 9, skin, M.SmoothPlastic, c), S:add("Ball", WHITE), i * TAU / 3, 6 + i * 4 }
		end
		return function(o, open, age)
			for i, k in cols do
				local swell = 0.72 + 0.28 * math.sin(age * 1.7 + k[3] * 3)
				local high = 21 * open * swell
				local function path(v)
					return o + dir(k[3]) * (44 - 9 * v * v * swell) + Y * (-11 + (high + 5) * math.sin(v * 1.75))
				end
				bend(k[1], path, function(v)
					return 14 - 5.5 * v
				end, 1, 1 - open * 1.3)
				put(k[2], CF(path(1) + Y * 3.4 - dir(k[3]) * 1.6) * A(0, -k[3], 0.35), 5, 3.2 * swell, 11, 1 - open * 1.3)
			end
			for i, k in eels do
				local way = i % 2 == 0 and -1 or 1
				local function path(v)
					local a = k[3] + way * (age * 0.62 - v * 0.8)
					return o + dir(a) * (31 + 2 * math.sin(a * 5)) + Y * (k[4] + 4.5 * math.sin(a * 4 + i))
				end
				bend(k[1], path, function(v)
					return 0.4 + 2.6 * math.sin((0.2 + v * 0.8) * math.pi)
				end, 1, 1 - open * 1.5)
				ball(k[2], path(0.06) + Y * 0.7, 0.8, 1 - open * 1.5)
			end
		end
	end
	function Place.Naoya(S, c) -- a wall of frames that turns in jerks, one drawing at a time
		local panes, hot = {}, c:Lerp(WHITE, 0.72)
		for i = 1, 18 do
			local edge = {}
			for j = 1, 4 do
				edge[j] = S:add("Block", i % 3 == 0 and hot or c)
			end
			panes[i] = { edge, S:add("Block", c:Lerp(BLACK, 0.55), M.Glass), i * TAU / 18 * 2, i % 2, S:add("Block", hot) }
		end
		return function(o, open, age)
			local tick = math.floor(age * 6)
			for i, k in panes do
				local a = k[3] + tick * 0.05 * (k[4] == 0 and 1 or -1)
				local s = 9 + 2 * k[4]
				local cf = CFrame.lookAt(o + dir(a) * 38 + Y * (-4 + open * (9 + k[4] * 13)), o + Y * (6 + k[4] * 9)) * A(0, 0, (tick * 7 + i * 3) % 5 * 0.09 - 0.18)
				local see = 1 - open
				put(k[2], cf, s, s, 0.1, 0.55 + see)
				for j, p in k[1] do
					put(p, cf * A(0, 0, j * math.pi / 2) * CF(0, s / 2, 0), s + 0.3, 0.3, 0.3, see)
				end
				put(k[5], cf * A(0, 0, tick * 0.52 + i) * CF(0, s * 0.18, -0.2), 0.22, s * 0.36, 0.2, see) -- a hand that ticks
			end
		end
	end
	function Place.Abomination(S, c) -- a field of flowers under arching roots
		local stalks, arches = {}, {}
		for i = 1, 12 do
			local petals = {}
			for j = 1, 6 do
				petals[j] = S:add("Ball", i % 2 == 0 and Color3.fromRGB(226, 96, 150) or Color3.fromRGB(226, 206, 214))
			end
			stalks[i] = { tube(S, 3, Color3.fromRGB(56, 104, 58), M.Grass), petals, S:add("Ball", Color3.fromRGB(255, 210, 90)), i * TAU / 12, 9 + i % 4 * 4 }
		end
		for i = 1, 6 do
			arches[i] = { tube(S, 8, BARK, M.Wood, PALE), i * TAU / 6 }
		end
		return function(o, open, age)
			for i, k in stalks do
				local base, sway = o + dir(k[4]) * (30 + i % 3 * 4) - Y * 9, dir(k[4] + 1.5) * math.sin(age + i) * 1.4
				local tall = k[5] * open + 0.1
				bend(k[1], function(v)
					return base + Y * tall * v + sway * v * v
				end, function()
					return 0.9
				end, 1, 1 - open * 2)
				local cf = CFrame.lookAt(base + Y * tall + sway, o + Y * 8) * A(-math.pi / 2, 0, 0)
				ball(k[3], cf.Position, 2.2 * open, 1 - open * 2)
				for j, p in k[2] do
					put(p, cf * A(0, j * TAU / 6, 0) * A(0, 0, 0.35 + 0.08 * math.sin(age * 1.3 + i)) * CF(2.8 * open, 0, 0), 4.6 * open, 0.6, 2.6 * open, 1 - open * 2)
				end
			end
			for _, k in arches do
				bend(k[1], function(v)
					return o + dir(k[2] + v * 0.9) * (40 - 8 * math.sin(v * math.pi)) + Y * (-10 + 30 * math.sin(v * math.pi))
				end, function(v)
					return 3.4 * (1.15 - v * 0.8)
				end, math.max(ease(open), 0.01), 1 - open * 2)
			end
		end
	end
	function Place.FingerBearer(S, c) -- loose current jumps between leaning rods
		local rods, arcs, hot = {}, {}, c:Lerp(WHITE, 0.72)
		for i = 1, 12 do
			rods[i] = { S:add("Block", CRUST, M.Slate), S:add("Ball", hot), i * TAU / 12, 14 + i % 3 * 6 }
			arcs[i] = bolt(S, 5, c, hot)
		end
		return function(o, open, age)
			local tips = {}
			for i, k in rods do
				local foot = o + dir(k[3]) * 38 - Y * 11
				tips[i] = foot + (Y - dir(k[3]) * 0.22) * k[4] * 1.5 * open
				seg(k[1], foot, tips[i], 2.2, 2.2, 1 - open * 2)
				ball(k[2], tips[i], 1.6 + 0.5 * math.sin(age * 9 + i * 2), 1 - open * 2)
			end
			for i, t in arcs do
				local on = (math.floor(age * 7) + i * 5) % 4 == 0
				strike(t, tips[i], tips[(i + math.floor(age * 3) % 3) % 12 + 1], 4, 0.3, on and open > 0.4 and 0 or 1)
			end
		end
	end
	function Place.VoidReaper(S, c) -- two pairs of pale arms held open around the whole arena, light rising between them
		local rows, motes = {}, {}
		for i = 1, 4 do
			rows[i] = { hand(S, PALE:Lerp(c, 0.45), M.SmoothPlastic), tube(S, 6, PALE:Lerp(c, 0.45), M.SmoothPlastic), i * TAU / 4 + 0.78 }
		end
		for i = 1, 30 do
			motes[i] = { S:add("Block", i % 3 == 0 and WHITE or c), i * 2.4, rnd(), 24 + rnd() * 20 }
		end
		return function(o, open, age)
			for i, k in rows do
				local at = o + dir(k[3]) * 37 + Y * (-24 + 33 * open + math.sin(age * 0.8 + i))
				local cf = CFrame.lookAt(at, V(o.X, at.Y, o.Z)) * A(-0.5, 0, (i % 2 == 0 and 1 or -1) * 0.3)
				pose(k[1], cf, 8.5, 0.16 + 0.1 * math.sin(age * 1.3 + i), 1 - open * 1.4)
				bend(k[2], function(v)
					return (cf * CF(0, -6 - v * 27, v * v * 15)).Position
				end, function(v)
					return 8.8 + 2 * v
				end, 1, 1 - open * 1.4)
			end
			for _, k in motes do
				local f = (k[3] + age * 0.22) % 1
				local at = o + dir(k[2] + f * 1.5) * k[4] + Y * (f * 38 - 10)
				seg(k[1], at, at + Y * 2.2, 0.22, 0.22, 1 - open * math.sin(f * math.pi))
			end
		end
	end
	function Place.HiveMother(S, c) -- a turning storm of wings and hanging sacs that breathe
		local t, sacs = bugs(S, 48, c), {}
		for i = 1, 10 do
			sacs[i] = { S:add("Ball", c:Lerp(Color3.fromRGB(58, 40, 22), 0.72), M.SmoothPlastic), S:add("Ball", c), S:add("Block", BARK, M.Wood), i * TAU / 10 }
		end
		return function(o, open, age)
			for i, k in t do
				local a, r = k[4] + age * (0.75 + k[5] * 0.5), 24 + k[5] * 18
				local at = o + dir(a) * r + Y * (i % 12 * 2.6 - 5 + math.sin(age * 3 + i) * 1.6)
				k[6] = 2.1
				fly(k, at, at + dir(a + math.pi / 2), age, 1 - open)
			end
			for i, k in sacs do
				local breath = 1 + 0.12 * math.sin(age * 3.5 + i * 2)
				local at = o + dir(k[4]) * 39 + Y * (44 - 26 * open + i % 3 * 4)
				put(k[1], CF(at), 6.5 * breath, 10, 6.5 * breath, 1 - open * 2)
				ball(k[2], at - Y * 2 - dir(k[4]) * 2, 2.8 * breath, 1 - open * 2)
				seg(k[3], at + Y * 4, at + Y * 34, 0.6, 0.6, 1 - open * 2)
			end
		end
	end
	function Place.VoidColossus(S, c) -- shut gates on every side, swaying like bells
		local rows = {}
		for i = 1, 10 do
			rows[i] = { gate(S, c), i * TAU / 10 }
		end
		return function(o, open, age)
			for i, k in rows do
				local at = o + dir(k[2]) * 39 + Y * (-28 + 36 * ease(open * 1.5 - i * 0.04))
				local cf = CFrame.lookAt(at, V(o.X, at.Y, o.Z)) * A(0, 0, math.sin(age * 2.2 + i) * 0.045)
				stand(k[1], cf, 15, 27 + i % 2 * 6, 1 - open * 2)
			end
		end
	end
	function BossFx.place(kind, color)
		if not Place[kind] then
			return nil
		end
		local S = newSet()
		local step, lamps = Place[kind](S, color), {}
		for i = 1, 5 do
			lamps[i] = S:light(AWAY.Position, color:Lerp(WHITE, 0.15), 32)
		end
		return S, function(o, open, age)
			for i, l in lamps do
				l.Parent.CFrame = CF(o + dir(i * TAU / 5) * 25 + Y * 9)
				l.Brightness = 0.5 * open
			end
			step(o, open, age)
		end
	end

	local CALL = { palm = "break_rot", bodies = "break_rot", needle = "break_rot", root = "break_wood", seed = "break_wood", flower = "break_wood", ember = "skin_flame", lava = "skin_flame", coil = "skin_flame", meteor = "skin_flame", cut = "swing", sword = "swing", rush = "swing", wave = "shatter", fish = "shatter", eel = "shatter", whirl = "shatter", frame = "shatter" }

	local function context(t, zone, kit, art)
		local color = Color3.fromRGB(kit[1][1], kit[1][2], kit[1][3])
		local a, b = zone[1], zone[2]
		return { S = newSet(), a = a, b = b, at = (a + b) / 2, long = (b - a).Magnitude, r = art[4], c = color, hot = color:Lerp(WHITE, 0.72), from = t[2], slot = t[4], busy = #t[5] > 3, turn = (a.X * 1.7 + a.Z * 2.3) % TAU }
	end

	local function skip(t)
		return not t[3] or not t[3].Parent or (workspace.CurrentCamera.CFrame.Position - t[2]).Magnitude > FAR
	end

	function Draw.midnight(t)
		if skip(t) then
			return
		end
		local box, kit = t[3], Kits[t[7]]
		local art = kit[t[4] + 2]
		local kind = art[2]
		for _, zone in t[5] do
			local x = context(t, zone, kit, art)
			local floor = ground(x.S, x.a, x.b, x.r, x.c, x.busy)
			local shape = Warn[kind](x)
			local glow = x.S:light(x.at + Y * 6, x.c:Lerp(WHITE, 0.12), x.r * 3 + x.long * 0.6 + 7)
			run(t[6] + (zone[3] or 0), x.S, function(u)
				local state = box:GetAttribute("State")
				if not box.Parent or (box:GetAttribute("Hp") or 1) <= 0 or state == "roar" or state == "stagger" then
					return true -- broken off
				end
				floor(u)
				glow.Brightness = (0.3 + 0.7 * u) * share()
				shape(u)
				return nil
			end)
		end
		Sound.play("z_idle", t[2], 0.95, 0.75 + t[4] * 0.06)
	end

	function Draw.midnightHit(t)
		if skip(t) then
			return
		end
		local kit = Kits[t[7]]
		local art = kit[t[4] + 2]
		local kind = art[2]
		for _, zone in t[5] do
			local x = context(t, zone, kit, art)
			local shape = Hit[kind](x)
			run(Time[kind], x.S, function(u)
				shape(u)
			end)
			Fx.jolt(x.at, t[4] == 3 and 0.55 or 0.3)
			Sound.play(CALL[kind] or "bang", x.at, t[4] == 3 and 1.6 or 1.25, 0.6 + rnd() * 0.25)
			if art[4] >= 4 or t[4] == 3 then
				Sound.play("bang", x.at, 1.1, 0.55)
			end
		end
	end
end

return BossFx
