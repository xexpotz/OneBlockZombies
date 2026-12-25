-- Inspects for the second set of skins; GunMotion adds these to its own list (see Motion.Inspects there).
-- run gets lean(...) for the whole gun and put(...) for its moving parts. Each skin's own sound plays on every hit.
return function(ease, hold, put)
	local V, A, sin, cos, abs, PI = Vector3.new, CFrame.Angles, math.sin, math.cos, math.abs, math.pi
	local ONE = Vector3.one
	local Moves = {}

	-- where a moving part sits on the gun
	local function spot(rig, name)
		return rig.parts[name].pivot / rig.scale
	end
	-- m: { len, parts, hits, run(rig, t, lean) -> glow, idle(rig, t), load(rig, k, t) }. k goes 0 to 1 and back when the ammo is in.
	local function add(name, m)
		local sounds = { { 0.1, "swing", 0.8 } }
		for i, h in m.hits do
			table.insert(sounds, { h, "fx_" .. name, 1 + (i % 3 - 1) * 0.07 })
		end
		table.insert(sounds, { m.len - 0.3, "mag_in", 0.8 })
		Moves[name] = {
			len = m.len,
			parts = m.parts,
			hits = m.hits,
			sounds = sounds,
			idle = m.idle,
			loadSound = "fx_" .. name,
			load = function(rig, t, since)
				m.load(rig, hold(since, 0, 0.09, 0.3, 0.6), t)
			end,
			run = function(r, rig, t)
				local side = A(0.1, 0.95, 0)
				r.show = hold(t, 0, 0.7, m.len - 0.8, m.len - 0.05)
				r.away = r.show
				r.face = side
				return m.run(rig, t, function(x, y, z, turnX, turnY, turnZ)
					r.at = side * (V(x, y, z) * rig.scale)
					r.face = side * A(turnX, turnY, turnZ)
				end)
			end,
		}
	end

	------------------------------------------------------------------ pistol

	add("Snowkeeper", {
		len = 9.5, parts = { "Globe" }, hits = { 1.7, 2.3, 2.9, 4.2, 8.2 },
		-- shaken like a snow globe, then the globe whirls round
		run = function(rig, t, lean)
			local show, shake, w = hold(t, 0.3, 1.2, 8.2, 9.3), hold(t, 1.4, 1.7, 2.9, 3.3), hold(t, 3.2, 4, 6.6, 7.8)
			lean(0, 0.18 * show + sin(t * 26) * 0.09 * shake, 0, 0.1 * show + sin(t * 21) * 0.07 * shake, 0.3 * show, -0.12 * show + sin(t * 26) * 0.06 * shake)
			put(rig, "Globe", nil, A(0, ease(t, 3, 8.2) * PI * 6 + sin(t * 24) * 0.1 * shake, 0))
			return 1 + 0.5 * shake + w * (0.9 + 0.25 * sin(t * 9))
		end,
		load = function(rig, k)
			put(rig, "Globe", nil, A(0, k * PI, 0))
		end,
	})
	add("Abductor", {
		len = 12, parts = { "Saucer", "Beam", "ScoutL", "ScoutR" }, hits = { 1.1, 3.4, 11.4 },
		-- the saucer undocks and hovers on its beam while two scouts fly rings round the gun
		run = function(rig, t, lean)
			local down, out = ease(t, 0.8, 1.4) - ease(t, 10.9, 11.5), ease(t, 1.3, 2.4) - ease(t, 9.9, 11)
			local up, back = ease(t, 2.2, 3.4) - ease(t, 8.9, 10.1), ease(t, 3.2, 4.4) - ease(t, 7.9, 9.1)
			local at = V(sin(t * 1.3) * 0.18 * back, -0.27 * down * (1 - up) + 1.55 * up + sin(t * 2.4) * 0.05 * back, -1.25 * out + 1.85 * back)
			local tilt, shift = sin(t * 1.9) * 0.07 * back, hold(t, 0.6, 2, 10, 11.5)
			put(rig, "Saucer", at, A(tilt, ease(t, 1.6, 10.6) * PI * 10, 0))
			put(rig, "Beam", at, A(tilt, 0, 0), V(1 + 0.5 * back, 1 + back * (0.65 + 0.15 * sin(t * 17)), 1 + 0.5 * back))
			local off, rise, g = hold(t, 3.4, 4.2, 8.6, 9.4), hold(t, 3.8, 4.6, 8, 8.8), ease(t, 4.2, 8.6) * PI * 4
			for name, q in { ScoutL = -1, ScoutR = 1 } do
				local c = spot(rig, name)
				put(rig, name, V((q * cos(g) * 1.5 - c.X) * off, (0.62 + sin(t * 3 + q) * 0.06) * rise, q * sin(g) * 1.5 * off), A(0, 0, q * PI / 2 * rise))
			end
			lean(0, -0.5 * shift, 0.6 * shift, 0, 0.18 * shift, 0)
			return 1 + 0.8 * back + 0.4 * down * (1 - back)
		end,
		load = function(rig, k)
			put(rig, "Saucer", V(0, -0.12 * k, 0), A(0, k * PI * 2, 0))
		end,
	})
	local function claws(rig, j, k, t)
		for name, q in { ClawL = -1, ClawR = 1 } do
			put(rig, name, V(q * 0.07 * j, 0, -0.04 * j), A(0, -q * 0.52 * j, 0))
		end
		put(rig, "Jaw", nil, A(-0.36 * j, 0, 0))
		put(rig, "Tendrils", nil, A(sin(t * 7) * 0.09 * k, sin(t * 5.3) * 0.14 * k, 0), V(1, 1, 1 + k * (0.28 + 0.06 * sin(t * 9))))
	end
	add("Riftclaw", {
		len = 9.6, parts = { "ClawL", "ClawR", "Jaw", "Tendrils" }, hits = { 0.95, 1.75, 3, 3.6, 4.6, 7.5 },
		-- the claws peel open, the tendrils lash out and it shrieks
		run = function(rig, t, lean)
			local twitch = hold(t, 0.8, 1, 1.15, 1.4) * 0.3 + hold(t, 1.6, 1.8, 1.95, 2.2) * 0.4
			local open, roar, show = hold(t, 2.6, 3.3, 7.2, 7.55), hold(t, 3.4, 3.7, 5.4, 6), hold(t, 0.3, 1.2, 8, 9.2)
			claws(rig, twitch + open * (1 + 0.05 * sin(t * 13)), open, t)
			lean(sin(t * 57) * 0.014 * roar, 0.05 * roar + sin(t * 49) * 0.01 * roar, 0, 0.12 * show + 0.1 * roar, 0.28 * show, -0.1 * show)
			return 1 + 0.4 * twitch + 0.5 * open + roar * (0.7 + 0.3 * sin(t * 31))
		end,
		load = function(rig, k, t)
			claws(rig, k, k, t)
		end,
	})

	------------------------------------------------------------------ revolver

	add("Gravehand", {
		len = 9.6, parts = { "Finger1", "Finger2", "Finger3", "Finger4", "Thumb", "Mag" }, hits = { 3.45, 6.68, 6.88, 7.08, 7.28 },
		-- the fingers drum along the barrel, spring open, then snap shut one by one
		run = function(rig, t, lean)
			for i = 1, 4 do
				local k = 4 - i
				local d, e = k * 0.14, k * 0.07
				local drum = 0.3 * (hold(t, 1.1 + d, 1.26 + d, 1.28 + d, 1.42 + d) + hold(t, 2 + d, 2.16 + d, 2.18 + d, 2.32 + d))
				local open = hold(t, 3.2 + e, 3.7 + e, 6.5 + k * 0.2, 6.68 + k * 0.2) * (1 + 0.1 * sin(t * 5 + i * 1.1))
				put(rig, "Finger" .. i, nil, A(0, 0, drum + open))
			end
			put(rig, "Thumb", nil, A(0, 0, -hold(t, 3.2, 3.7, 7.25, 7.45) * (0.75 + 0.08 * sin(t * 5))))
			put(rig, "Mag", nil, A(0, 0, ease(t, 4, 6.4) * PI * 4))
			local h, j, up = hold(t, 0.3, 1.1, 8.2, 9.3), hold(t, 6.6, 6.65, 7.3, 7.6), hold(t, 3.2, 4, 6.4, 7.4)
			lean(sin(t * 60) * 0.012 * j, 0.12 * up, 0, 0.1 * h, 0.38 * h, -0.16 * up)
			return 1
		end,
		load = function(rig, k)
			for i = 1, 4 do
				put(rig, "Finger" .. i, nil, A(0, 0, k * 0.6))
			end
			put(rig, "Thumb", nil, A(0, 0, -k * 0.4))
		end,
	})
	add("Wishfire", {
		len = 11, parts = { "LidL", "LidR", "Orb", "Wisp1", "Wisp2", "Wisp3" }, hits = { 1.7, 2.3, 2.6, 2.9, 9.6 },
		-- the lantern lid opens and three blue wisps float up over the gun, then slip back in
		run = function(rig, t, lean)
			local lid = hold(t, 0.8, 1.7, 9, 9.7)
			put(rig, "LidL", nil, A(0, 0, -0.5 * lid))
			put(rig, "LidR", nil, A(0, 0, 0.5 * lid))
			put(rig, "Orb", nil, A(0, ease(t, 0, 11) * PI * 6, 0), ONE * (1 + 0.16 * hold(t, 1.6, 2.2, 8.4, 9.2) * (0.7 + 0.3 * sin(t * 7))))
			for i = 0, 2 do
				local name, q, d = "Wisp" .. i + 1, i == 0 and 1 or -1, i * 0.3
				local b = spot(rig, name)
				local out = hold(t, 1.8 + d, 2.7 + d, 7.8 + d * 0.6, 8.6 + d * 0.6) -- sideways between the cage bars
				local up = hold(t, 2.6 + d, 4.1 + d, 6.3 + d * 0.6, 7.8 + d * 0.6) -- then up past the gun
				local gap, sz = sin(math.min(out * 3, 1) * PI / 2) * (1 - up), i == 2 and -1 or i
				local x, y = q * (0.85 + 0.12 * sin(t * 2.1 + i * 2)), 1.25 + i * 0.1 + 0.1 * sin(t * 2.7 + i)
				local small = 4 * out * (1 - out)
				put(rig, name, V((x - b.X) * out, 0.12 * gap + (y - b.Y) * up, sz * 0.4 * gap + ((i - 1) * -0.45 + sin(t * 1.6 + i * 2.1) * 0.35) * up),
					A(0, 0, 0.25 * sin(t * 4 + i) * up), ONE * ((1 - 0.72 * small) * (1 + 0.5 * up)))
			end
			lean(0, 0.1 * hold(t, 2, 3.4, 7.6, 9), 0, 0, 0.35 * hold(t, 0.3, 1.4, 9.4, 10.7), 0.05 * sin(t * 2) * lid)
			return 1 + 0.7 * hold(t, 1.6, 2.2, 8.6, 9.6) * (0.85 + 0.15 * sin(t * 9))
		end,
		load = function(rig, k)
			put(rig, "LidL", nil, A(0, 0, -0.4 * k))
			put(rig, "LidR", nil, A(0, 0, 0.4 * k))
		end,
	})
	add("Sunclaw", {
		len = 9.2, parts = { "RingL", "RingR", "WingL", "WingR", "ClawL", "ClawR" }, hits = { 2.7, 7 },
		-- the sun rings spin up, the wings beat and the talons open
		run = function(rig, t, lean)
			local a = A(ease(t, 0.7, 8) * PI * 10, 0, 0)
			put(rig, "RingL", nil, a)
			put(rig, "RingR", nil, a)
			local w = hold(t, 1.8, 2.6, 7, 7.9) * (0.5 + 0.22 * sin((t - 2.6) * 7) * hold(t, 2.6, 3.2, 5.6, 6.4))
			put(rig, "WingL", nil, A(0, 0, w))
			put(rig, "WingR", nil, A(0, 0, -w))
			local c = hold(t, 2.4, 2.9, 6.8, 7.05)
			put(rig, "ClawL", nil, A(-0.24 * c, 0.36 * c, 0))
			put(rig, "ClawR", nil, A(-0.24 * c, -0.36 * c, 0))
			local f = hold(t, 2.6, 3.4, 6.2, 7.4)
			lean(0, f * (0.28 + 0.07 * sin(t * 7)), 0, 0.16 * f, 0.42 * hold(t, 0.3, 1.3, 7.6, 8.9), 0.08 * sin(t * 2.2) * f)
			return 1 + 0.9 * hold(t, 1.8, 3, 6.4, 8)
		end,
		load = function(rig, k)
			put(rig, "WingL", nil, A(0, 0, 0.45 * k))
			put(rig, "WingR", nil, A(0, 0, -0.45 * k))
		end,
	})

	------------------------------------------------------------------ smg

	local function batWings(rig, a)
		put(rig, "WingLF", nil, A(0, a, 0))
		put(rig, "WingLB", nil, A(0, -a, 0))
		put(rig, "WingR", nil, A(0, a, 0))
	end
	add("Duskwing", {
		len = 9.6, parts = { "WingLF", "WingLB", "WingR" }, hits = { 1.5, 3.7, 5.8, 8.4 },
		-- the wings beat harder and harder until the bat lifts the whole gun
		run = function(rig, t, lean)
			local slow, fast = hold(t, 0.9, 1.4, 3, 3.5), hold(t, 3.2, 3.8, 7.6, 8.6)
			batWings(rig, 0.42 * (1 - cos((t - 0.9) * 5)) * slow + 0.4 * (1 - cos((t - 3.2) * 17)) * fast)
			lean(0, fast * (0.55 + 0.07 * sin(t * 17)), 0, 0, hold(t, 0.3, 1.2, 3, 4) * 0.35 + ease(t, 4.2, 7.4) * PI * 2, 0.12 * sin((t - 3.6) * 2.4) * fast)
			return 1 + 0.5 * slow + 1.1 * fast
		end,
		load = function(rig, k, t)
			batWings(rig, k * 0.35 * (1 + sin(t * 40)))
		end,
	})
	add("Voidbloom", {
		len = 10, parts = { "Orb" }, hits = { 3.4, 4.8, 8.6 },
		-- the dark orb spins up, slips out past the claws, floats beside the gun and drops back in
		run = function(rig, t, lean)
			local small, out, up = hold(t, 3.4, 3.9, 8.3, 8.7), hold(t, 3.9, 4.8, 7.4, 8.3), hold(t, 4.6, 5.4, 6.7, 7.5)
			local flare = hold(t, 2.9, 3.5, 4.4, 5.4) + hold(t, 8.3, 8.7, 8.9, 9.7)
			put(rig, "Orb", V(-out, (0.75 + 0.06 * sin(t * 3)) * up, -0.5 * up), A(ease(t, 0.8, 9.6) * PI * 8, ease(t, 3.4, 8.7) * PI * 4, 0), ONE * (1 - 0.42 * small + 0.77 * up))
			lean(sin(t * 60) * 0.012 * hold(t, 2.8, 3.1, 3.6, 3.9), 0, 0, -0.14 * hold(t, 0.4, 1.4, 8.4, 9.6), hold(t, 0.3, 1.3, 8.6, 9.8) * 0.3, 0)
			return 1 + 1.3 * flare + 0.35 * up
		end,
		load = function(rig, k)
			put(rig, "Orb", nil, A(k * PI * 2, 0, 0), ONE * (1 - 0.3 * k))
		end,
	})
	add("Splatter", {
		len = 10.4, parts = { "Tank", "Lid", "Paintballs" }, hits = { 2.2, 3, 3.6, 5.35, 6.1, 8.75 },
		-- the air tank is turned tight, then the hopper lid flips open and the paintballs bounce
		run = function(rig, t, lean)
			local roll, lid, tip = hold(t, 0.4, 1.4, 3.6, 4.5), hold(t, 5, 5.35, 8.5, 8.8), hold(t, 4.4, 5.2, 8.8, 9.9)
			put(rig, "Tank", nil, A(0, 0, (ease(t, 1.6, 2.2) + ease(t, 2.4, 3) + ease(t, 3.1, 3.6)) * PI * 2 / 3))
			put(rig, "Lid", nil, A(-1.9 * lid + 0.1 * sin((t - 5.35) * 22) * hold(t, 5.3, 5.36, 5.5, 5.9), 0, 0))
			local j = hold(t, 5.6, 5.8, 7.9, 8.2) * abs(sin((t - 5.6) * 6.2))
			put(rig, "Paintballs", V(0, 0.16 * j, 0.04 * j))
			lean(0, 0.1 * roll, 0, 0, 0.35 * roll - 0.25 * tip, -0.55 * roll - 0.55 * tip)
			return 1 + 0.5 * j
		end,
		load = function(rig, k)
			put(rig, "Lid", nil, A(-0.7 * k, 0, 0))
			put(rig, "Paintballs", V(0, 0.07 * k, 0))
		end,
	})

	------------------------------------------------------------------ shotgun

	local PIPES, CHORDS = { "PipesA", "PipesB", "PipesC", "PipesD" }, { 6.3, 7.1, 7.9 }
	add("Requiem", {
		len = 10, parts = { "PipesA", "PipesB", "PipesC", "PipesD", "KeysA", "KeysB" }, hits = CHORDS,
		-- the keys play themselves, the pipes ripple, then three loud chords flare the firebox
		run = function(rig, t, lean)
			local play, boom, show = hold(t, 1.4, 2.2, 5.4, 6.1), 0, hold(t, 0.3, 1.4, 8.7, 9.8)
			for _, h in CHORDS do
				if t > h then
					boom += (1 - math.exp((h - t) * 60)) * math.exp((h - t) * 5) * (1 - ease(t, 9, 9.8))
				end
			end
			for i, name in PIPES do
				put(rig, name, V(0, 0.062 * math.min(1, play * math.max(0, sin(t * 7 - (i - 1) * PI / 2)) + boom), 0))
			end
			for i, name in { "KeysA", "KeysB" } do
				local d = 0.013 * math.min(1, play * math.max(0, sin(t * 14 + i * PI)) + boom)
				put(rig, name, V(d, -d, 0))
			end
			lean(sin(t * 62) * 0.012 * boom, 0.05 * show + 0.06 * boom, 0, 0.05 * boom, 0.3 * show, -0.1 * show)
			return 1 + 0.35 * play * (0.5 + 0.5 * sin(t * 7)) + 1.5 * boom
		end,
		load = function(rig, k)
			for _, name in PIPES do
				put(rig, name, V(0, 0.06 * k, 0))
			end
		end,
	})
	local function snails(rig, t, awake, hide)
		for name, q in { Big = 0, Small = 2.1 } do
			for e, w in { EyeL = 0, EyeR = 1.3 } do
				put(rig, name .. e, nil, A(awake * (0.28 * sin(t * 1.9 + q + w) + 0.1 * sin(t * 4.3 + w)), 0, awake * 0.22 * sin(t * 1.4 + q * 2 + w * 2)), ONE * (1 - 0.72 * hide))
			end
			put(rig, name .. "Shell", nil, A(awake * 0.1 * sin(t * 2.2 + q) + 0.13 * hide, 0, awake * 0.05 * sin(t * 1.6 + q)))
		end
	end
	add("Hexwood", {
		len = 11, parts = { "BigEyeL", "BigEyeR", "SmallEyeL", "SmallEyeR", "BigShell", "SmallShell" }, hits = { 5.3, 6 },
		-- the snails wake up and look round while the red carvings pulse
		run = function(rig, t, lean)
			local awake, hide, curse, show = hold(t, 0.6, 1.6, 9.4, 10.6), hold(t, 5.2, 5.4, 6.3, 7.4), hold(t, 4.6, 5.3, 7.2, 8.8), hold(t, 0.3, 1.6, 9.2, 10.7)
			snails(rig, t, awake, hide)
			lean(sin(t * 58) * 0.01 * hide, 0.03 * sin(t * 1.5) * show, 0, 0, 0.34 * show - 0.3 * hold(t, 7.2, 8.2, 8.8, 9.9), -0.09 * show)
			return 1 + curse * (2.2 + 1.1 * sin(t * 6)) + 0.3 * awake * (0.5 + 0.5 * sin(t * 2.4))
		end,
		idle = function(rig, t)
			snails(rig, t, 0.6, 0)
		end,
		load = function(rig, k, t)
			snails(rig, t, 0.6, k)
		end,
	})
	local BEATS = { 1, 2, 3, 3.9, 4.7, 5.35, 5.9, 6.4, 6.9, 7.5, 8.4 }
	local function pulse(x)
		return x > 0 and (1 - math.exp(-x * 45)) * math.exp(-x * 9) or 0
	end
	local function heart(rig, b, up, t)
		put(rig, "Heart", nil, A(0.05 * b, 0, 0), V(1 + 0.12 * b, 1 + 0.09 * b, 1 + 0.13 * b))
		put(rig, "Flames", nil, nil, V(1, 1 + 0.1 * sin(t * 11) + 0.06 * sin(t * 23) + up + 0.25 * b, 1 + 0.04 * sin(t * 14)))
	end
	add("Heartstoker", {
		len = 10, parts = { "Heart", "Flywheel", "Flames" }, hits = { 1, 2, 3, 3.9, 4.7, 5.9, 6.9, 8.4 },
		-- the heart beats faster and faster, the flywheel spins up and the fire roars
		run = function(rig, t, lean)
			local b, rush, show = 0, hold(t, 3.6, 5.8, 7, 8.8), hold(t, 0.3, 1.5, 8.6, 9.8)
			for _, h in BEATS do
				b += (pulse(t - h) + 0.6 * pulse(t - h - 0.2)) * (1 - ease(t, 9.3, 9.9))
			end
			heart(rig, b, 0.55 * rush, t)
			put(rig, "Flywheel", nil, A(-PI * 18 * ease(t, 0.8, 9.4), 0, 0))
			lean(sin(t * 66) * 0.009 * rush, 0.025 * b, 0, 0, 0.32 * show, -0.08 * show)
			return 1 + 1.3 * b + 0.5 * rush
		end,
		idle = function(rig, t)
			local n = t % 1.4
			heart(rig, 0.6 * (pulse(n) + 0.6 * pulse(n - 0.2)), 0, t)
		end,
		load = function(rig, k, t)
			heart(rig, k, 0.4 * k, t)
		end,
	})

	------------------------------------------------------------------ rifle

	add("Girder", {
		len = 11, parts = { "Crane", "Rope", "Hook" }, hits = { 1.25, 4.8, 9.4 },
		-- the crane swings its jib out, lowers a beam, hoists it back and parks
		run = function(rig, t, lean)
			local c, a, h = spot(rig, "Crane"), spot(rig, "Rope"), spot(rig, "Hook")
			local turn, low, len = 0.95 * hold(t, 1.2, 3.4, 7.2, 9.4), 0.75 * hold(t, 3.3, 4.8, 5.8, 7.1), a.Y - h.Y
			local sway = 0.2 * sin(t * 3.1 - 3.7) * hold(t, 1.3, 2.4, 9, 10.6)
			local yaw = A(0, turn, 0)
			local top = c + yaw * (a - c) -- where the rope hangs from the jib
			local swing = yaw * A(0, 0, sway)
			put(rig, "Crane", nil, yaw)
			put(rig, "Rope", top - a, swing, V(1, (len + low) / len, 1))
			put(rig, "Hook", top + swing * V(0, -(len + low), 0) - h, swing)
			lean(0, 0.015 * sin(t * 40) * hold(t, 1.2, 1.4, 3.2, 3.5), 0, 0, -0.3 * hold(t, 0.3, 1.4, 9.4, 10.7), -0.07 * hold(t, 1.4, 3, 7.4, 9.4))
			return 1 + 0.7 * (0.5 + 0.5 * sin(t * 7)) * hold(t, 0.8, 1.3, 9.4, 10.2)
		end,
		load = function(rig, k, t)
			local s = A(0, 0, 0.14 * k * sin(t * 18))
			local gap = spot(rig, "Rope") - spot(rig, "Hook")
			put(rig, "Rope", nil, s)
			put(rig, "Hook", gap - s * gap, s)
		end,
	})
	local JAW = V(cos(math.rad(38)), 0, -sin(math.rad(38))) -- the dragon's head is turned, so its jaw hinges on a slant
	add("JadeCourt", {
		len = 10.5, parts = { "Jaw", "Pearl", "Tassel" }, hits = { 1.6, 2.7, 8.75 },
		-- the dragon lets its pearl go; it circles the rifle and drops back between the teeth
		run = function(rig, t, lean)
			put(rig, "Jaw", nil, CFrame.fromAxisAngle(JAW, -0.42 * (hold(t, 1, 1.6, 3, 3.5) + hold(t, 7.4, 8, 8.9, 9.2))))
			local b, out = spot(rig, "Pearl"), hold(t, 1.7, 2.8, 7.8, 8.8)
			local a, g = ease(t, 2.7, 7.8) * 2 * PI, hold(t, 2.6, 3.8, 6.8, 7.8)
			-- the lap is an ellipse through the point in front of the mouth
			local ox, oz = b.X - 0.75 * out, b.Z - 0.85 * out + 1
			local w, d = 1.65, 3.9
			local a0, f0 = math.atan2(oz / d, ox / w), math.sqrt((ox / w) ^ 2 + (oz / d) ^ 2)
			local f = f0 + (1 - f0) * g
			put(rig, "Pearl", V(cos(a0 - a) * w * f - b.X, (0.35 + 0.3 * sin(a * 2)) * g, -1 + sin(a0 - a) * d * f - b.Z), A(0, a * 2, 0), ONE * (1 + 0.55 * g))
			local sw = 0.3 * hold(t, 0.6, 1.4, 8.6, 10)
			put(rig, "Tassel", nil, A(sw * sin(t * 3.2), 0, -0.12 * sw * (1 + sin(t * 2.3))))
			lean(0.012 * sin(t * 55) * hold(t, 1.2, 1.4, 2.3, 2.7), 0, 0, 0.1 * hold(t, 0.9, 1.7, 3.2, 4.2), -0.22 * hold(t, 0.3, 1.2, 8.9, 10.2), 0)
			return 1 + 0.9 * hold(t, 1.1, 1.8, 8.6, 9.6)
		end,
		idle = function(rig, t)
			put(rig, "Tassel", nil, A(0.08 * sin(t * 2.2), 0, 0))
		end,
		load = function(rig, k)
			put(rig, "Jaw", nil, CFrame.fromAxisAngle(JAW, -0.4 * k))
		end,
	})
	local BLOCKS = { { "BlocksLA", -1, 1 }, { "BlocksLB", -1, -1 }, { "BlocksRA", 1, 1 }, { "BlocksRB", 1, -1 } }
	add("Ciphercube", {
		len = 11, parts = { "Dial", "Wheel", "BlocksLA", "BlocksLB", "BlocksRA", "BlocksRB" }, hits = { 1, 1.5, 2, 3.45, 8.35 },
		-- the dial clicks to its answer, the blocks slide apart over the glowing core, then lock back in
		run = function(rig, t, lean)
			local function click(at)
				return ease(t, at, at + 0.32)
			end
			put(rig, "Dial", nil, A((click(1) + click(1.5) + click(2) - 2 * ease(t, 2.9, 3.3) - 0.5 * (click(8.9) + click(9.3))) * PI / 2, 0, 0))
			put(rig, "Wheel", nil, A(-ease(t, 2.9, 9.2) * 4 * PI, 0, 0))
			for i, b in BLOCKS do
				local q, u, d = b[2], b[3], (i - 1) * 0.1
				local f, g = hold(t, 3.4 + d, 4.1 + d, 7.7 - d, 8.4 - d), hold(t, 4 + d, 5 + d, 6.7 - d, 7.7 - d)
				put(rig, b[1], V(q * (0.42 + (u > 0 and 0.34 or 0)) * f, u * 0.3 * g + sin(t * 2.2 + d * 16) * 0.03 * g, u * -0.16 * g), A(u * 0.1 * g, 0, q * u * 0.16 * g))
			end
			lean(0.012 * sin(t * 60) * hold(t, 3, 3.2, 4, 4.3), 0, 0, 0.06 * hold(t, 3.4, 4.2, 7.6, 8.6), -0.25 * hold(t, 0.3, 1, 9.5, 10.7), 0)
			local flash = 0
			for _, x in { 1, 1.5, 2, 2.9, 8.9, 9.3 } do
				flash = t >= x and math.max(flash, math.exp((x - t) * 5)) or flash
			end
			return 1 + 0.5 * flash + 1.3 * hold(t, 3.3, 4.1, 7.8, 8.8)
		end,
		load = function(rig, k)
			put(rig, "Dial", nil, A(k * PI / 2, 0, 0))
			for _, b in BLOCKS do
				put(rig, b[1], V(b[2] * 0.12 * k, 0, 0))
			end
		end,
	})

	------------------------------------------------------------------ sniper

	local function steelWings(rig, open, f, tip)
		for name, q in { L = -1, R = 1 } do
			local s, e = spot(rig, "Wing" .. name), spot(rig, "Tip" .. name)
			local turn = CFrame.fromEulerAnglesYXZ(f, q * open * 1.42, 0)
			put(rig, "Wing" .. name, nil, turn)
			put(rig, "Tip" .. name, s + turn * (e - s) - e, CFrame.fromEulerAnglesYXZ(f + 0.12 * open + tip, q * open * 1.52, 0))
		end
	end
	add("Stormtalon", {
		len = 10.5, parts = { "WingL", "WingR", "TipL", "TipR" }, hits = { 1.9, 2.95, 4.12, 5.28, 6.44, 9.4 },
		-- the steel wings swing out, beat hard enough to lift the rifle, then fold back
		run = function(rig, t, lean)
			local open, beat, w = hold(t, 1.2, 2.1, 8.4, 9.5), hold(t, 2.3, 2.9, 7.4, 8.2), (t - 2.3) * 5.4
			steelWings(rig, open, -0.06 * open + sin(w) * 0.46 * beat, sin(w - 0.9) * 0.34 * beat)
			local far = hold(t, 1.2, 2.6, 7.8, 9.4)
			lean(2.9 * far, -0.7 * far + (0.2 - sin(w) * 0.16) * beat, 1.2 * far, -0.1 * open, 0.85 * hold(t, 0.8, 2.2, 8.2, 9.8), sin(t * 1.3) * 0.1 * beat)
			return 1 + 0.5 * open + 0.3 * beat * math.max(0, sin(w))
		end,
		load = function(rig, k)
			steelWings(rig, k * 0.22, 0, 0)
		end,
	})
	local function bow(rig, turn, fold, draw, loose)
		local nock = 0
		for name, q in { L = -1, R = 1 } do
			local h, s, limb = spot(rig, "Limb" .. name), spot(rig, "String" .. name), A(0, -q * turn, 0)
			put(rig, "Limb" .. name, nil, limb)
			local tip = h + limb * (s - h) -- the string hangs from the end of the limb
			nock = math.min(tip.Z - s.Z, 0.82) * fold + draw * 0.82 + loose * 0.07
			local dx, dz = -tip.X, s.Z + nock - tip.Z
			put(rig, "String" .. name, V(tip.X - s.X, 0, tip.Z - s.Z), A(0, math.atan2(q * dz, -q * dx), 0), V(math.sqrt(dx * dx + dz * dz) / abs(s.X), 1, 1))
		end
	end
	add("Sunbow", {
		len = 11, parts = { "LimbL", "LimbR", "StringL", "StringR", "Bolt", "Slide" }, hits = { 2.32, 6.58, 8.6 },
		-- the limbs fold in, snap open, draw the string back and send a golden bolt flying
		run = function(rig, t, lean)
			local snap = t > 2.3 and 0.1 * sin((t - 2.3) * 34) * math.exp((2.3 - t) * 5) * ease(t, 2.3, 2.34) or 0
			local loose = t > 6.6 and sin((t - 6.6) * 60) * math.exp((6.6 - t) * 6) * ease(t, 6.6, 6.62) or 0
			local fold, draw = ease(t, 0.7, 1.7) * (1 - ease(t, 2.05, 2.32)), ease(t, 3.6, 5.4) * (1 - ease(t, 6.55, 6.61))
			bow(rig, fold * 0.95 + snap + draw * 0.24 + loose * 0.03, fold, draw, loose)
			local fly, back = ease(t, 6.55, 6.95), ease(t, 8.2, 9)
			local flown = t < 6.95
			put(rig, "Bolt", V(0, 0, flown and draw * 0.82 - fly * 11 * fly or 0), A(0, 0, flown and 0 or (1 - back) * 6), ONE * (flown and 1 or math.max(back, 0.001)))
			put(rig, "Slide", V(0, 0, 0.42 * hold(t, 3.6, 4.6, 5, 5.4)))
			lean(0, 0, 0.28 * (ease(t, 6.55, 6.62) - ease(t, 6.7, 7.6)), -0.22 * hold(t, 0.5, 1.6, 9, 10.4), 0.45 * hold(t, 0.5, 1.8, 5, 6) - 0.25 * hold(t, 7.2, 8.2, 9.2, 10.6), 0.3 * hold(t, 0.5, 1.8, 9, 10.4))
			return 1 + 1.1 * hold(t, 4, 5.6, 6.6, 7) + 0.8 * hold(t, 8.2, 8.7, 9, 9.8)
		end,
		load = function(rig, k)
			bow(rig, k * 0.2, 0, k * 0.8, 0)
			put(rig, "Bolt", V(0, 0, k * 0.65))
		end,
	})
	local function stag(rig, t, spread, open, zap, hide, charge)
		local b = sin(t * 41) * sin(t * 27)
		for name, q in { L = 1, R = -1 } do
			put(rig, "Antler" .. name, nil, A(-0.16 * spread + 0.02 * b * charge, 0, q * 0.3 * spread))
			put(rig, "Plate" .. name, nil, A(0, 0, q * 1.25 * open))
		end
		put(rig, "Arcs", nil, nil, V((1 + 0.16 * zap * abs(sin(t * 33))) * (1 - 0.55 * hide), 1 + 0.1 * b * zap, 1))
		return b
	end
	add("Voltstag", {
		len = 10, parts = { "AntlerL", "AntlerR", "PlateL", "PlateR", "Arcs" }, hits = { 1.85, 2.85, 4.4, 5.5, 6.45, 7.98 },
		-- the antlers spread, the doors drop open over the storm core and lightning runs along the gun
		run = function(rig, t, lean)
			local zap, charge = hold(t, 0.5, 0.9, 8.6, 9.4), hold(t, 2.8, 5.6, 6.4, 7.4)
			local b = stag(rig, t, hold(t, 1.1, 1.9, 8.1, 8.8), hold(t, 2, 2.9, 7.6, 8), zap, hold(t, 1.6, 2, 8, 8.35), charge)
			lean(b * 0.012 * charge, 0.06 * charge, 0.3 * (ease(t, 6.42, 6.5) - ease(t, 6.55, 7.4)), -0.14 * hold(t, 0.4, 1.4, 8.4, 9.6), 0.62 * hold(t, 0.4, 1.6, 4.4, 5.4) - 0.22 * hold(t, 4.4, 5.4, 8.6, 9.8), 0.22 * hold(t, 0.6, 1.8, 8.4, 9.6))
			return 1 + zap * (0.35 + 0.35 * b) + charge * (1 + 0.5 * b) + 1.2 * hold(t, 6.4, 6.46, 6.6, 7.2)
		end,
		idle = function(rig, t)
			stag(rig, t, 0, 0, hold(t % 4, 3.2, 3.3, 3.6, 3.8), 0, 0)
		end,
		load = function(rig, k, t)
			stag(rig, t, k, 0, k, 0, k)
		end,
	})

	------------------------------------------------------------------ machine gun

	local function rotFire(rig, t, k)
		put(rig, "FlareF", nil, nil, V(1, k * (1 + 0.1 * sin(t * 9) + 0.06 * sin(t * 23)), 1))
		put(rig, "FlareB", nil, nil, V(1, k * (1 + 0.1 * sin(t * 8 + 2) + 0.06 * sin(t * 21)), 1))
	end
	add("Rotlantern", {
		len = 10, parts = { "Jaw", "FlareF", "FlareB" }, hits = { 3.6, 4.4, 5.3, 6.55, 7.6 },
		-- the pumpkin chatters its teeth, then roars while green fire bursts from the vines
		run = function(rig, t, lean)
			local wake, chat = hold(t, 0.3, 1.1, 8.6, 9.8), abs(sin(t * 15)) * hold(t, 1.3, 1.6, 2.6, 2.9)
			local roar, bite = hold(t, 3.4, 3.8, 6.3, 6.6), hold(t, 7.1, 7.35, 7.5, 7.65)
			put(rig, "Jaw", nil, A(0, 0, 0.13 * chat + (0.4 + 0.04 * sin(t * 31)) * roar + 0.26 * bite))
			rotFire(rig, t, 1 + 0.8 * roar + 0.25 * chat)
			lean(sin(t * 58) * 0.016 * roar, 0.08 * roar, 0, 0.16 * roar, 0.42 * wake, -0.1 * wake + 0.05 * sin(t * 2.1) * wake)
			return 1 + 0.35 * chat + roar * (0.9 + 0.25 * sin(t * 27)) + 0.5 * bite
		end,
		idle = function(rig, t)
			rotFire(rig, t, 1)
		end,
		load = function(rig, k, t)
			put(rig, "Jaw", nil, A(0, 0, 0.35 * k))
			rotFire(rig, t, 1 + 0.6 * k)
		end,
	})
	local function pumps(rig, w, on)
		for i = 1, 3 do
			put(rig, "Pump" .. i, V(-0.0196, 0.9804, -0.1961) * (0.32 * (0.5 - 0.5 * cos(w - i * 1.1)) * on))
		end
	end
	add("Dynamo", {
		len = 10.5, parts = { "GearA", "GearB", "Pump1", "Pump2", "Pump3", "Needle" }, hits = { 2.4, 4.6, 6.1, 7.27, 7.6 },
		-- the gears wind up and the tubes pump faster until the gauge hits red and it discharges
		run = function(rig, t, lean)
			local show, on = hold(t, 0.2, 1.2, 9, 10.3), hold(t, 0.8, 1.6, 7.2, 8)
			local a, w = (ease(t, 0.8, 7.2) - ease(t, 7.3, 9.6)) * 5 * PI, t * 3 + ease(t, 3, 7.2) * 22
			put(rig, "GearA", nil, A(a, 0, 0))
			put(rig, "GearB", nil, A(-a * 14 / 9, 0, 0))
			pumps(rig, w, on)
			put(rig, "Needle", nil, A(-1.55 * ease(t, 1.2, 7) * (1 - ease(t, 7.25, 8.6)) + 0.06 * sin(t * 41) * on, 0, 0))
			local zap, buzz = t > 7.25 and math.max(0, 1 - (t - 7.25) / 1.1) or 0, ease(t, 4, 7) * (1 - ease(t, 7.3, 7.6))
			lean(sin(t * 64) * 0.012 * buzz, 0, 0.22 * zap * ease(t, 7.25, 7.33), 0.12 * zap * sin(math.min((t - 7.25) * 9, PI)), 0.45 * show, -0.08 * show)
			return 1 + 0.7 * buzz + 0.25 * on * sin(w) + 1.4 * zap * abs(sin(t * 34))
		end,
		load = function(rig, k, t)
			put(rig, "GearA", nil, A(k * PI, 0, 0))
			put(rig, "GearB", nil, A(-k * PI * 14 / 9, 0, 0))
			pumps(rig, t * 24, k)
		end,
	})
	add("Bonesaw", {
		len = 9.5, parts = { "Blade" }, hits = { 1.35, 2.25, 3.4, 4.3, 4.95, 5.65, 6.4 },
		-- the blade revs twice, screams up to full speed until it glows, then winds down
		run = function(rig, t, lean)
			local show, full = hold(t, 0.2, 1, 8.2, 9.3), hold(t, 3, 3.8, 6.2, 7.6)
			local rev, push = hold(t, 1.1, 1.3, 1.5, 1.9) + hold(t, 2, 2.2, 2.4, 2.8), hold(t, 4.7, 5, 6, 6.8)
			put(rig, "Blade", nil, A(-2 * PI * (ease(t, 1, 1.95) + ease(t, 1.95, 3) * 2 + ease(t, 3, 8.6) * 11), 0, 0))
			local s = 0.5 * rev + full
			lean(sin(t * 71) * 0.013 * s, sin(t * 53) * 0.01 * s, -0.35 * push, 0.2 * hold(t, 3.2, 4, 4.6, 5) - 0.16 * push, 0.5 * show, -0.1 * show)
			return 1 + 0.4 * rev + 1.1 * full + 0.15 * sin(t * 40) * full
		end,
		load = function(rig, k)
			put(rig, "Blade", nil, A(-k * PI * 3, 0, 0))
		end,
	})

	------------------------------------------------------------------ flamethrower

	local function oni(rig, t, open, fire)
		for name, q in { JawL = -1, JawR = 1 } do
			put(rig, name, V(q * 0.015, -0.085, 0) * open, A(0, 0, q * 0.1 * open))
		end
		put(rig, "Flames", nil, A(0.05 * sin(t * 8), 0, 0), V(1, 1 + 0.07 * sin(t * 11) + fire, 1))
	end
	add("Onifire", {
		len = 9.5, parts = { "JawL", "JawR", "Eyes", "Flames" }, hits = { 2.6, 3.6, 4.6, 6.5, 7.55 },
		-- the demon's eyes flare, its jaw drops open and roars, then snaps shut
		run = function(rig, t, lean)
			local wake, roar = hold(t, 1, 1.7, 7.6, 8.8), hold(t, 2.6, 2.9, 5.7, 6.2)
			local shake, side = sin(t * 47) * roar, hold(t, 0.3, 1.3, 8.2, 9.3)
			oni(rig, t, hold(t, 2.1, 2.6, 6.3, 6.5) + 0.5 * hold(t, 7, 7.25, 7.4, 7.55) - shake * 0.06, wake * 0.35 + roar * (0.45 + 0.14 * sin(t * 19)))
			put(rig, "Eyes", nil, nil, V(1 + 0.035 * wake, 1, 1))
			lean(shake * 0.008, 0.06 * roar, 0.05 * roar, -0.1 * roar + shake * 0.008, side * 0.28 + shake * 0.006, side * -0.1)
			return 1 + wake * 0.5 + roar * (0.9 + 0.25 * sin(t * 23))
		end,
		idle = function(rig, t)
			oni(rig, t, 0, 0)
		end,
		load = function(rig, k, t)
			oni(rig, t, k, k * 0.5)
		end,
	})
	local function forge(rig, a, open)
		put(rig, "TurbineL", nil, A(a, 0, 0))
		put(rig, "TurbineR", nil, A(a, 0, 0))
		put(rig, "CowlL", nil, A(0, 0, -open))
		put(rig, "CowlR", nil, A(0, 0, open))
	end
	add("Hellforge", {
		len = 10, parts = { "TurbineL", "TurbineR", "CowlL", "CowlR" }, hits = { 2.9, 4.2, 5, 5.8, 8.1 },
		-- the turbines spin up, the vents lift off the core and the furnace surges
		run = function(rig, t, lean)
			local open, surge, look = hold(t, 2.2, 2.9, 7.3, 8.1), hold(t, 3.4, 4.2, 5.8, 6.8), hold(t, 0.3, 1.3, 8.4, 9.6)
			local shake = sin(t * 53) * surge
			forge(rig, ease(t, 0.6, 8.8) * PI * 28, open)
			lean(shake * 0.006, surge * 0.05 + shake * 0.004, surge * 0.1, -0.08 * surge, look * 0.35 - surge * 0.12, look * -0.14 + shake * 0.006)
			return 1 + open * 0.35 + surge * (0.9 + 0.2 * sin(t * 31))
		end,
		idle = function(rig, t)
			forge(rig, t * 1.5, 0)
		end,
		load = function(rig, k, t)
			forge(rig, t * 1.5 + k * PI, k * 0.7)
		end,
	})
	local function cat(rig, t, on, fire, front, back)
		put(rig, "EarFront", nil, A(-front, 0, 0))
		put(rig, "EarBack", nil, A(back, 0, 0))
		put(rig, "TailL", nil, A(0.12 * sin(t * 2.3) * on, 0.1 * sin(t * 1.9) * on, -0.16 * sin(t * 1.9 + 0.6) * on + 0.1 * fire))
		put(rig, "TailR", nil, A(0.12 * sin(t * 2.3 + 1.4) * on, 0.1 * sin(t * 1.9 + 1.2) * on, -0.16 * sin(t * 1.9 + 1.8) * on - 0.1 * fire))
		put(rig, "Flames", nil, A(0.04 * sin(t * 7) * on, 0, 0), V(1, 1 + 0.08 * sin(t * 9) * on + fire * (0.75 + 0.15 * sin(t * 17)), 1))
	end
	add("Hexcat", {
		len = 10, parts = { "EarFront", "EarBack", "TailL", "TailR", "Flames" }, hits = { 4.75, 5.4, 6.2 },
		-- the ears twitch and the tails sway, then it pounces and the spirit flames leap up
		run = function(rig, t, lean)
			local on, crouch, leap, fire = hold(t, 0.4, 1.4, 8.4, 9.7), hold(t, 3.4, 4.1, 4.3, 4.5), hold(t, 4.35, 4.75, 5, 5.7), hold(t, 4.5, 4.9, 6.8, 8.2)
			local function twitch(a)
				return sin(math.clamp((t - a) / 0.45, 0, 1) * PI * 3) * hold(t, a, a + 0.08, a + 0.35, a + 0.45)
			end
			local flat = hold(t, 3.3, 3.8, 4.4, 4.8) * 0.16
			cat(rig, t, on, fire, flat + 0.2 * twitch(1.6) + 0.14 * twitch(6.3), flat + 0.2 * twitch(2.4) + 0.14 * twitch(6.7))
			lean(0, -0.1 * crouch + 0.28 * leap, 0.16 * crouch - 0.55 * leap, -0.1 * crouch + 0.2 * leap, on * 0.22, on * -0.08 + 0.05 * sin(t * 1.6) * on)
			return 1 + fire * (0.8 + 0.2 * sin(t * 21))
		end,
		idle = function(rig, t)
			cat(rig, t, 0.6, 0, 0, 0)
		end,
		load = function(rig, k, t)
			cat(rig, t, 0.6, k * 0.6, k * 0.2, k * 0.2)
		end,
	})

	return Moves
end
