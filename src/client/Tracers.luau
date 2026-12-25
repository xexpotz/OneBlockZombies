-- Shots that look like the gun skin that fired them. Pictures only: nothing here is solid or can be hit.
-- To add one: write Styles.<name of the skin>. It runs every frame while the shot lives and draws with
-- bit(), line() and ring(); the parts behind those come from a pool, so nothing is made while you shoot.
local RunService = game:GetService("RunService")
local Tracers = {}

local MAX_BITS, MAX_SHOTS = 420, 40
local V, A, CF = Vector3.new, CFrame.Angles, CFrame.new
local sin, cos, PI = math.sin, math.cos, math.pi
local clamp = math.clamp
local hex = Color3.fromHex

------------------------------------------------------------------ the pool

local folder
local pools = { Block = {}, Ball = {} }
local used = { Block = 0, Ball = 0 }
local before = { Block = 0, Ball = 0 }
local made = 0
local moveParts, moveFrames = {}, {}
local eye = V(0, 0, 0)
local lights, lightAt = {}, 0

local function plain(shape)
	local p = Instance.new("Part")
	p.Name = "Shot"
	p.Shape = Enum.PartType[shape]
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.Neon
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Transparency = 1
	p.Parent = folder
	return p
end

local function setup()
	if folder and folder.Parent then
		return
	end
	folder = Instance.new("Folder")
	folder.Name = "Tracers"
	folder.Parent = workspace
	pools = { Block = {}, Ball = {} }
	made, lights = 0, {}
	for i = 1, 5 do
		local p = plain("Ball")
		p.Size = Vector3.one * 0.05
		local l = Instance.new("PointLight")
		l.Range, l.Brightness, l.Enabled, l.Parent = 12, 0, false, p
		lights[i] = { part = p, light = l, till = 0 }
	end
end

-- Things close to your face are drawn smaller, so a shot never covers the sights.
local grow = 1 -- how big the skin being drawn wants its shot (style.big)
local function near(at)
	return clamp((at - eye).Magnitude / 16, 0.12, 1) * grow
end

local function put(shape, frame, size, color, clear)
	if clear >= 1 then
		return
	end
	local pool, i = pools[shape], used[shape] + 1
	local b = pool[i]
	if not b then
		if made >= MAX_BITS then
			return
		end
		made += 1
		b = { part = plain(shape) }
		pool[i] = b
	end
	used[shape] = i
	local p = b.part
	if b.size ~= size then
		b.size, p.Size = size, size
	end
	if b.color ~= color then
		b.color, p.Color = color, color
	end
	if b.clear ~= clear then
		b.clear, p.Transparency = clear, clear
	end
	table.insert(moveParts, p)
	table.insert(moveFrames, frame)
end

local function bit(frame, size, color, clear, ball)
	put(ball and "Ball" or "Block", frame, size * near(frame.Position), color, clear or 0)
end

local function line(a, b, width, color, clear)
	local gap = b - a
	local long = gap.Magnitude
	if long < 0.05 then
		return
	end
	local mid = a + gap / 2
	local w = width * math.min(near(a), near(b)) ^ 0.5
	put("Block", CFrame.lookAt(mid, b, math.abs(gap.Y) > long * 0.99 and Vector3.xAxis or Vector3.yAxis), V(w, w, long), color, clear or 0)
end

local function ring(frame, radius, width, color, clear, n, from, arc)
	local k = near(frame.Position)
	radius *= k
	n = n or 8
	arc = arc or PI * 2
	local step = arc / n
	local long = 2 * radius * math.tan(step / 2) + width * k * 0.4
	for i = 0, n - 1 do
		put(
			"Block",
			frame * A(0, 0, (from or 0) + (i + 0.5) * step) * CF(radius, 0, 0),
			V(width * k, long, width * k),
			color,
			clear or 0
		)
	end
end

-- the same number between 0 and 1 for the same shot and index, every frame
local function rnd(s, i)
	local n = sin(s.seed * 12.9898 + i * 78.233) * 43758.5453
	return n - math.floor(n)
end
local function any(s, i)
	local v = V(rnd(s, i) - 0.5, rnd(s, i + 31) - 0.5, rnd(s, i + 67) - 0.5)
	return v.Magnitude > 0.01 and v.Unit or Vector3.yAxis
end

------------------------------------------------------------------ the skins
-- s.at = where the head of the shot is, s.p = how far along it is (0-1), s.since = seconds since it landed
-- (nil on the way), s.frame = looks along the shot, s.hit = did it land on something

local function flash(s, t, color, core, size)
	local k = 1 - t / 0.06
	if k > 0 and s.first then
		local at = CF(s.from) * A(s.seed, s.seed * 2, 0)
		bit(at, Vector3.one * size * (0.6 + k), color, 1 - k * 0.7, true)
		bit(at, Vector3.one * size * 0.5, core, 0)
	end
end
local function chips(s, u, n, color, color2, size, reach, fall)
	for i = 1, n do
		local d = (any(s, i) - s.dir * 0.7) * reach * (0.5 + rnd(s, i + 9) * 0.7)
		local at = s.to + d * (1 - (1 - u) ^ 2) - V(0, (fall or 1) * u * u, 0)
		bit(CF(at) * A(u * 9 + i, i, 0), Vector3.one * size * (1 - u * 0.8), i % 2 == 0 and color2 or color, u * 0.7)
	end
end

local Styles = {}

local LIME, HONEY, DARK, WING = hex("d4ff3a"), hex("ffc21f"), hex("1d1a08"), hex("f4ffd0")
-- a hornet: striped body, stinger in front, buzzing wings. Leaves a honeycomb cell.
Styles.Hornet = {
	speed = 300, big = 1.9, stay = 0.24, light = LIME,
	draw = function(s, t)
		flash(s, t, LIME, WING, 0.5)
		if not s.since then
			local buzz = V(sin(t * 210) * 0.16, cos(t * 165) * 0.13, 0) * near(s.at)
			local f = CF(s.at) * s.frame.Rotation * CF(buzz)
			local k = near(s.at)
			bit(f, V(0.3, 0.3, 0.5), LIME, 0)
			bit(f * CF(0, 0, 0.42 * k), V(0.34, 0.34, 0.2), DARK, 0)
			bit(f * CF(0, 0, 0.7 * k), V(0.27, 0.27, 0.34), HONEY, 0)
			bit(f * CF(0, 0, -0.62 * k), V(0.08, 0.08, 0.8), WING, 0)
			for side = -1, 1, 2 do
				local flap = side * (0.45 + sin(t * 260) * 0.6)
				bit(f * A(0, 0, flap) * CF(side * 0.5 * k, 0.1 * k, 0.15 * k), V(0.85, 0.04, 0.36), WING, 0.45)
			end
			line(s:back(7), f.Position, 0.07, LIME, 0.35)
		elseif s.hit then
			local u = s.since / 0.24
			ring(s.facing, 0.35 + u * 0.75, 0.1, u < 0.5 and LIME or HONEY, u, 6)
			chips(s, u, 4, LIME, HONEY, 0.16, 1.5)
		end
	end,
}

local FIRE, GOLD, HOT = hex("ff6a1a"), hex("ffb03a"), hex("fff0b8")
-- a blade of fire: a burning crescent that flies edge first and cuts an X
Styles.Dragonblade = {
	speed = 270, big = 1.45, stay = 0.28, light = FIRE,
	draw = function(s, t)
		flash(s, t, FIRE, HOT, 0.8)
		local tilt = s.seed % 2 < 1 and 0.7 or -0.7
		if not s.since then
			for i = 0, 2 do
				local at = s:back(i * 1.1)
				local f = CF(at) * s.frame.Rotation * A(PI / 2, 0, 0) * A(0, tilt, 0)
				ring(f * CF(0, -0.9 * near(at), 0), 1.35 - i * 0.12, 0.2 - i * 0.05, ({ HOT, GOLD, FIRE })[i + 1], i * 0.3, 7, PI * 0.15, PI * 0.7)
			end
			for i = 1, 5 do
				local at = s:back(1.5 + i * 1.3) + any(s, i) * 0.4 * near(s.at)
				bit(CF(at) * A(t * 20, i, 0), Vector3.one * (0.42 - i * 0.055), i % 2 == 0 and GOLD or FIRE, i * 0.13)
			end
		elseif s.hit then
			local u = s.since / 0.28
			local long = 1.7 * math.min(u * 5, 1)
			for side = -1, 1, 2 do
				local f = s.facing * A(0, 0, side * PI / 4)
				bit(f, V(0.3 * (1 - u), long * 2, 0.08), FIRE, u)
				bit(f, V(0.12 * (1 - u), long * 1.7, 0.12), HOT, u)
			end
			chips(s, u, 6, FIRE, GOLD, 0.22, 2, -0.6)
		end
	end,
}

local EMBER, BONE, COAL = hex("ff5a24"), hex("ffcf6e"), hex("2a0d06")
-- little gold skulls with coals for eyes, spitting cinders
Styles.Emberskull = {
	speed = 290, big = 1.9, stay = 0.22, light = EMBER,
	draw = function(s, t)
		flash(s, t, EMBER, BONE, 0.45)
		if not s.since then
			local k = near(s.at)
			local f = CFrame.lookAt(s.at, eye) * A(0, 0, sin(t * 40) * 0.25) -- it grins at whoever looks
			bit(f, V(0.46, 0.4, 0.4), BONE, 0)
			bit(f * CF(0, (-0.29 - math.abs(sin(t * 60)) * 0.08) * k, 0), V(0.32, 0.13, 0.34), BONE, 0)
			for side = -1, 1, 2 do
				bit(f * CF(side * 0.12 * k, 0.02 * k, -0.2 * k), V(0.13, 0.13, 0.06), COAL, 0)
			end
			line(s:back(6), s.at, 0.1, EMBER, 0.2)
			for i = 1, 3 do
				local at = s:back(i * 1.7) + any(s, i) * 0.35 * k
				bit(CF(at) * A(i, t * 15, 0), Vector3.one * 0.15, i == 2 and BONE or EMBER, i * 0.2)
			end
		elseif s.hit then
			chips(s, s.since / 0.22, 6, EMBER, BONE, 0.2, 1.6)
		end
	end,
}

local IRIS, PALE, PUPIL = hex("c25cff"), hex("f3dcff"), hex("16051f")
-- a stare: the gun's eye opens, thin beams, and an eye blinks where each one lands
Styles.Watcher = {
	speed = 0, big = 1.4, stay = 0.26, light = IRIS,
	draw = function(s, t)
		local u = t / 0.26
		local beam = 1 - t / 0.12
		if beam > 0 then
			line(s.from, s.to, 0.05 + 0.09 * beam, IRIS, 0.75 - beam * 0.4)
			line(s.from, s.to, 0.04, PALE, 1 - beam * 0.9)
		end
		local function look(f, size)
			local lid = sin(clamp(u, 0, 1) * PI) ^ 0.5
			local k = near(f.Position)
			bit(f, V(size, size * 0.62 * lid + 0.02, 0.08), PALE, 0.1, false)
			bit(f * CF(0, 0, -0.05 * k), V(size * 0.5, size * 0.6 * lid + 0.02, 0.08), IRIS, 0)
			bit(f * CF(0, 0, -0.1 * k), V(size * 0.13, size * 0.52 * lid + 0.02, 0.08), PUPIL, 0)
			for side = -1, 1, 2 do -- the pointed corners
				bit(f * CF(side * size * 0.5 * k, 0, 0) * A(0, 0, PI / 4), V(size * 0.42 * lid, size * 0.42 * lid, 0.06), IRIS, 0.15)
			end
		end
		if s.first and t < 0.2 then
			ring(CF(s.from) * s.frame.Rotation, 0.5 + u, 0.08, IRIS, u, 8)
		end
		if s.hit then
			look(CFrame.lookAt(s.to - s.dir * 0.3, eye), 0.75)
		end
	end,
}

local VIOLET, LILAC, NIGHT = hex("b06cff"), hex("e6ccff"), hex("1a0833")
-- a dark star with moons around it; it folds in on itself when it lands
Styles.Nightorb = {
	speed = 280, big = 1.6, stay = 0.24, light = VIOLET,
	draw = function(s, t)
		flash(s, t, VIOLET, LILAC, 0.55)
		local function moons(at, r, spin, clear)
			for i = 0, 2 do
				local a = spin + i * PI * 2 / 3
				bit(CF(at) * s.frame.Rotation * CF(cos(a) * r, sin(a) * r, 0), Vector3.one * 0.19, LILAC, clear, true)
			end
		end
		if not s.since then
			local k = near(s.at)
			bit(CF(s.at), Vector3.one * 0.72, VIOLET, 0.45, true)
			bit(CF(s.at), Vector3.one * 0.42, NIGHT, 0, true)
			moons(s.at, 0.62 * k, t * 38, 0)
			for i = 1, 5 do -- two winding tails
				local at, a = s:back(i * 1.1), t * 38 - i * 0.8
				local r = 0.4 * k
				bit(CF(at) * s.frame.Rotation * CF(cos(a) * r, sin(a) * r, 0), Vector3.one * 0.15, VIOLET, i * 0.15, true)
				bit(CF(at) * s.frame.Rotation * CF(-cos(a) * r, -sin(a) * r, 0), Vector3.one * 0.15, LILAC, i * 0.15, true)
			end
		elseif s.hit then
			local u = s.since / 0.24
			local at = s.to - s.dir * 0.2
			local k = near(at)
			moons(at, 1.1 * (1 - u) * k, u * 9, u * 0.5)
			bit(CF(at), Vector3.one * 0.9 * (1 - u), NIGHT, 0, true)
			ring(s.facing, 0.3 + u * 1.1, 0.09, VIOLET, u, 10)
		end
	end,
}

local PINK, WHITE, SKY = hex("ff8ad8"), hex("fff2fb"), hex("8fe3ff")
-- a jet lance: one long bright line with vapour rings blown open along it
Styles.Skylance = {
	speed = 900, big = 1.3, stay = 0.34, light = PINK,
	draw = function(s, t)
		flash(s, t, PINK, WHITE, 1)
		local fade = clamp(((s.since or 0) - 0.05) / 0.25, 0, 1)
		line(s.from, s.at, 0.2 * (1 - fade) + 0.02, PINK, 0.3 + fade * 0.7)
		line(s.from, s.at, 0.08 * (1 - fade) + 0.02, WHITE, fade)
		if not s.since then
			local f, k = CF(s.at) * s.frame.Rotation, near(s.at)
			bit(f, V(0.24, 0.24, 2.6), WHITE, 0)
			for side = -1, 1, 2 do
				bit(f * CF(side * 0.4 * k, 0, 0.8 * k) * A(0, side * 0.6, 0), V(0.1, 0.08, 1.4), PINK, 0)
			end
		end
		for i = 1, 5 do
			local d = math.min(9, s.long * 0.2) + (i - 1) * math.min(s.long / 6, 13)
			local age = t - d / 900
			if d < s.long - 1 and age > 0 and age < 0.28 then
				local u = age / 0.28
				ring(CF(s.from + s.dir * d) * s.frame.Rotation, 0.35 + u * 0.9, 0.09 * (1 - u) + 0.02, i % 2 == 0 and SKY or PINK, 0.15 + u * 0.8, 10)
			end
		end
		if s.since and s.hit then
			local u = clamp(s.since / 0.34, 0, 1)
			for i = 0, 3 do
				bit(s.facing * A(0, 0, i * PI / 4), V(0.14 * (1 - u), (i % 2 == 0 and 3.4 or 1.8) * math.min(u * 6, 1), 0.1), i % 2 == 0 and WHITE or PINK, u)
			end
			ring(s.facing, 0.4 + u * 1.5, 0.12, PINK, u, 12)
		end
	end,
}

local BLOOD, STRING, WHITEHOT = hex("ff3450"), hex("ff8a96"), hex("ffe6e8")
-- plucked strings: three red wires that ring between the gun and the target, and a crackle at the end
Styles.Hellstring = {
	speed = 0, big = 1.8, stay = 0.19, light = BLOOD,
	draw = function(s, t)
		flash(s, t, BLOOD, WHITEHOT, 0.5)
		local u = t / 0.19
		local n = clamp(math.ceil(s.long / 7), 4, 9)
		for w = 1, 3 do
			local last = s.from
			local waves = w + 1
			local turn = A(0, 0, w * PI / 3 + s.seed)
			for i = 1, n do
				local x = i / n
				local swing = sin(x * PI * waves) * cos(t * 170 + w * 2) * 0.42 * (1 - u)
				local at = s.from + s.dir * (s.long * x)
				if i < n then
					at = (CF(at) * s.frame.Rotation * turn * CF(swing * near(at), 0, 0)).Position
				end
				line(last, at, w == 1 and 0.08 or 0.05, w == 1 and WHITEHOT or w == 2 and BLOOD or STRING, 0.1 + u * 0.85)
				last = at
			end
		end
		if s.hit then
			for b = 1, 3 do -- a jagged spark in a new shape every few frames
				local at = s.to
				local shape = b * 10 + math.floor(t * 40) * 3
				for i = 1, 2 do
					local to = at + (any(s, shape + i) - s.dir * 0.4) * 0.65
					line(at, to, 0.08, i == 1 and WHITEHOT or BLOOD, u)
					at = to
				end
			end
		end
	end,
}

local ACID, GREEN, MOSS, YOLK = hex("d9ff6a"), hex("7dff3a"), hex("1f9a3c"), hex("fff27a")
local volley = 0
-- dragon breath: rolling green fire, and now and then the dragon's own head rides on it
Styles.Drakefire = {
	speed = 0, big = 1.2, stay = 0.3, light = GREEN, own = true,
	start = function(s)
		volley += 1
		s.head = volley % 5 == 1
	end,
	draw = function(s, t)
		local u = t / 0.3
		for i = 1, 5 do
			local x = u * (0.55 + rnd(s, i) * 0.5) + 0.05
			if x < 1 then
				local k = near(s.from + s.dir * (s.long * x))
				local at = s.from + s.dir * (s.long * x) + any(s, i) * (x * 1.7 * k) + V(0, x * x * 0.9, 0)
				local size = (0.35 + x * 1.9) * (1 - 0.6 * u)
				bit(CF(at) * A(t * 9 + i, i * 2, t * 7), Vector3.one * size, x < 0.25 and ACID or x < 0.65 and GREEN or MOSS, 0.2 + x * 0.6)
				if i <= 2 then
					bit(CF(at) * A(i, t * 12, 0), Vector3.one * size * 0.5, YOLK, 0.15 + x * 0.7)
				end
			end
		end
		if s.head and u < 0.95 then
			local x = 0.12 + u * 0.8
			local at = s.from + s.dir * (s.long * x)
			local k = near(at)
			local f = CF(at) * s.frame.Rotation * A(sin(t * 20) * 0.12, 0, 0)
			local clear = 0.1 + u * 0.7
			local size = 0.8 + u * 0.5
			local function piece(px, py, pz, sx, sy, sz, color, tilt)
				bit(f * CF(V(px, py, pz) * size * k) * A(tilt or 0, 0, 0), V(sx, sy, sz) * size, color, clear)
			end
			piece(0, 0.15, 0, 1, 0.7, 1, GREEN)
			piece(0, 0.2, -0.95, 0.72, 0.36, 1, GREEN, 0.08)
			piece(0, -0.4, -0.75, 0.62, 0.2, 1.1, MOSS, -0.4)
			for side = -1, 1, 2 do
				piece(side * 0.36, 0.7, 0.6, 0.16, 0.16, 1, ACID, 0.5)
				piece(side * 0.46, 0.3, -0.38, 0.18, 0.18, 0.24, YOLK)
			end
		end
		if s.hit and s.first then
			ring(s.facing, 0.3 + u * 1.2, 0.14, GREEN, 0.2 + u * 0.8, 8)
		end
	end,
}
-- the second set of skins lives in its own file
require(script.Parent:WaitForChild("SkinShots"))(Styles, { bit = bit, line = line, ring = ring, near = near, rnd = rnd, any = any, flash = flash, chips = chips })
Tracers.Styles = Styles

------------------------------------------------------------------ running them

local live = {}
local running
local seed = 0

local function back(s, d) -- a point d studs behind the head, never behind the gun
	return s.from + s.dir * math.max(s.gone - d, 0)
end

function Tracers.clear()
	table.clear(live)
	if running then
		running:Disconnect()
		running = nil
	end
	for _, pool in pools do
		for _, b in pool do
			if b.clear ~= 1 then
				b.clear, b.part.Transparency = 1, 1
			end
		end
	end
	used, before = { Block = 0, Ball = 0 }, { Block = 0, Ball = 0 }
	for _, l in lights do
		l.light.Enabled, l.till = false, 0
	end
end

function Tracers.step(dt)
	local camera = workspace.CurrentCamera
	eye = camera and camera.CFrame.Position or eye
	table.clear(moveParts)
	table.clear(moveFrames)
	used.Block, used.Ball = 0, 0
	for i = #live, 1, -1 do
		local s = live[i]
		s.t += dt
		local style = s.style
		if s.t >= s.fly + style.stay then
			table.remove(live, i)
			continue
		end
		s.gone = s.fly > 0 and math.min(s.t / s.fly, 1) * s.long or s.long
		s.p = s.gone / s.long
		s.at = s.from + s.dir * s.gone
		s.since = s.t >= s.fly and s.t - s.fly or nil
		grow = style.big or 1
		local ok, err = pcall(style.draw, s, s.t)
		if not ok then
			warn("Tracer " .. s.name .. " turned off: " .. tostring(err))
			Styles[s.name] = nil -- its shots look like a plain gun's from now on
			table.remove(live, i)
		end
	end
	for shape, pool in pools do -- hide what this frame did not need
		for i = used[shape] + 1, before[shape] do
			local b = pool[i]
			b.clear, b.part.Transparency = 1, 1
		end
		before[shape] = used[shape]
	end
	if #moveParts > 0 then
		workspace:BulkMoveTo(moveParts, moveFrames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	local lit = false
	for _, l in lights do
		if l.till > 0 then
			l.till -= dt
			l.light.Brightness = math.max(l.till / 0.08, 0) * 1.3
			l.light.Enabled = l.till > 0
			lit = lit or l.till > 0
		end
	end
	if #live == 0 and not lit and running then
		running:Disconnect()
		running = nil
	end
	return #live, #moveParts
end

-- Show a shot. Returns false when this skin has no tracer of its own, so the plain one can be drawn.
-- range: how far the gun reaches; a shot that ends there met nothing and leaves no mark.
function Tracers.fire(skin, from, ends, range)
	local style = Styles[skin]
	if not style then
		return false
	end
	return (pcall(function()
		setup()
		local camera = workspace.CurrentCamera
		eye = camera and camera.CFrame.Position or eye
		if (from - eye).Magnitude > 260 and (not ends[1] or (ends[1] - eye).Magnitude > 260) then
			return
		end
		local first = true
		for _, to in ends do
			local gap = to - from
			local long = gap.Magnitude
			if long < 0.5 then
				continue
			end
			seed = (seed + 1.37) % 97
			local dir = gap / long
			local up = math.abs(dir.Y) > 0.99 and Vector3.xAxis or Vector3.yAxis
			local s = {
				name = skin, style = style, from = from, to = to, dir = dir, long = long, seed = seed, first = first,
				frame = CFrame.lookAt(from, to, up),
				facing = CFrame.lookAt(to - dir * 0.15, from, up),
				hit = not range or long < range - 4,
				fly = style.speed > 0 and clamp(long / style.speed, 0.05, 0.28) or 0,
				t = 0, gone = 0, p = 0, at = from, back = back,
			}
			if style.start then
				style.start(s)
			end
			first = false
			if #live >= MAX_SHOTS then
				table.remove(live, 1)
			end
			table.insert(live, s)
		end
		if not first then
			lightAt = lightAt % #lights + 1
			local l = lights[lightAt]
			l.part.Position, l.light.Color, l.till = from, style.light, 0.08
		end
		if not running then
			running = RunService.PreRender:Connect(Tracers.step)
		end
	end))
end

return Tracers
