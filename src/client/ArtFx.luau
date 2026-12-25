-- How attacks warn and land: cracks, grit, sparks and moving limbs instead of coloured floor shapes.
local ArtFx = {}

local LOOK = {
	thorn = { glow = Color3.fromRGB(200, 224, 112), body = Color3.fromRGB(78, 60, 46), sound = "break_wood" },
	fire = { glow = Color3.fromRGB(255, 138, 42), body = Color3.fromRGB(255, 208, 110), sound = "skin_flame" },
	tide = { glow = Color3.fromRGB(74, 184, 200), body = Color3.fromRGB(170, 226, 232), sound = "shatter" },
	cut = { glow = Color3.fromRGB(216, 208, 255), body = Color3.fromRGB(60, 52, 84), sound = "swing" },
	flesh = { glow = Color3.fromRGB(196, 170, 190), body = Color3.fromRGB(150, 120, 140), sound = "break_rot" },
}

function ArtFx.install(Draw, part, animate, rgb, Fx, Sound)
	local BLOCK, BALL, WEDGE = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Wedge
	local STONE = Enum.Material.SmoothPlastic

	-- A thin glowing crack between two points that opens from its start.
	local function crack(list, a, b, wide, color, from)
		local p = part(BLOCK, Vector3.new(0.05, 0.05, 0.05), CFrame.new(a), color, 1)
		table.insert(list, { p = p, a = a, b = b, wide = wide, from = from })
	end

	local function openCracks(list, t)
		for _, c in list do
			local grow = math.clamp((t - c.from) / 0.3, 0, 1)
			local tip = c.a:Lerp(c.b, math.max(grow, 0.02))
			local long = (tip - c.a).Magnitude
			c.p.Size = Vector3.new(c.wide * (0.4 + 0.6 * t), 0.06, math.max(long, 0.05))
			c.p.CFrame = CFrame.lookAt(c.a:Lerp(tip, 0.5), c.b)
			c.p.Transparency = grow > 0 and 0.45 - 0.4 * t or 1
		end
	end

	-- Pebbles shiver, then lift just before the blow.
	local function grit(at, radius, n, color)
		local list = {}
		for i = 1, n do
			local a, r = math.random() * 6.28, radius * math.sqrt(math.random())
			local home = at + Vector3.new(math.cos(a) * r, 0.15, math.sin(a) * r)
			list[i] = { p = part(BLOCK, Vector3.one * (0.18 + math.random() * 0.26), CFrame.new(home), color, 0, STONE), home = home, spin = a }
		end
		return list
	end

	local function liftGrit(list, t)
		for _, g in list do
			local shiver = 0.06 * t
			g.p.CFrame = CFrame.new(g.home + Vector3.new((math.random() - 0.5) * shiver, t * t * t * 2.4, (math.random() - 0.5) * shiver))
				* CFrame.Angles(t * 5, g.spin, t * 3)
		end
	end

	local function pieces(...)
		local all = {}
		for _, list in { ... } do
			for _, x in list do
				table.insert(all, x.p)
			end
		end
		return all
	end

	local function omen(at, radius, time, glow)
		at += Vector3.new(0, 0.08, 0)
		local list, arms, turn = {}, math.clamp(math.floor(4 + radius * 0.5), 5, 10), math.random() * 6.28
		for i = 1, arms do
			local a = turn + i / arms * 6.28 + (math.random() - 0.5) * 0.5
			local mid = at + Vector3.new(math.cos(a), 0, math.sin(a)) * radius * (0.4 + math.random() * 0.15)
			local b = a + (math.random() - 0.5) * 0.9
			crack(list, at, mid, 0.34, glow, 0)
			crack(list, mid, at + Vector3.new(math.cos(b), 0, math.sin(b)) * radius, 0.2, glow, 0.3)
		end
		local bits = grit(at, radius, math.clamp(math.floor(radius * 1.5), 5, 14), Color3.fromRGB(96, 88, 84))
		animate(time, pieces(list, bits), function(t)
			openCracks(list, t)
			liftGrit(bits, t)
		end)
	end

	function Draw.omen(t)
		omen(t[2], t[3], t[4], LOOK[t[5]].glow)
	end

	-- The older attacks send rings and lines; both are drawn as broken ground now.
	function Draw.ring(t)
		omen(t[2], t[3], t[4], rgb(t[5]):Lerp(Color3.fromRGB(196, 150, 236), 0.75))
	end

	function Draw.line(t)
		local at, dir, len, width, time = t[2] + Vector3.new(0, 0.08, 0), t[3], t[4], t[5], t[6]
		local glow = rgb(t[7]):Lerp(Color3.fromRGB(196, 150, 236), 0.75)
		local side, list = dir:Cross(Vector3.yAxis), {}
		for lane = -1, 1 do
			local last, steps = at + side * lane * width * 0.25, math.clamp(math.floor(len / 4), 3, 8)
			for i = 1, steps do
				local new = at + dir * len * i / steps + side * (lane * width * 0.33 + (math.random() - 0.5) * width * 0.25)
				crack(list, last, new, lane == 0 and 0.32 or 0.18, glow, (i - 1) / steps * 0.7)
				last = new
			end
		end
		animate(time, pieces(list), function(a)
			openCracks(list, a)
		end)
	end

	-- Power runs in from all sides toward the body.
	function Draw.gather(t)
		local at, radius, look, list = t[2], t[3], LOOK[t[5]], {}
		for i = 1, 14 do
			list[i] = { p = part(BALL, Vector3.one * 0.3, CFrame.new(at), look.glow, 0.1), a = i * 2.4, y = 1 + math.random() * 6, late = math.random() * 0.4 }
		end
		animate(t[4], pieces(list), function(a)
			for _, m in list do
				local k = math.clamp((a - m.late) / 0.6, 0, 1)
				local r = radius * 1.8 * (1 - k * k)
				m.p.CFrame = CFrame.new(at + Vector3.new(math.cos(m.a + k * 3) * r, m.y * (1 - k * 0.4), math.sin(m.a + k * 3) * r))
				m.p.Transparency = k <= 0 and 1 or 0.1 + 0.8 * k * k
			end
		end)
	end

	function Draw.erupt(t)
		local at, radius, look, list = t[2], t[3], LOOK[t[4]], {}
		local kind = t[4]
		for i = 1, kind == "thorn" and 7 or 12 do
			local a, r = i * 2.4, radius * math.sqrt(i / 12) * 0.9
			local home = CFrame.new(at + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r))
			if kind == "thorn" then
				local tall = 3 + math.random() * 3.5
				local p = part(WEDGE, Vector3.new(0.7, tall, 1.1), home, i % 3 == 0 and look.glow or look.body, 0, STONE)
				list[i] = { p = p, home = home * CFrame.Angles(math.sin(a) * 0.45, a, -math.cos(a) * 0.45), tall = tall }
			else
				local p = part(BALL, Vector3.one, home, i % 2 == 0 and look.glow or look.body, 0.1)
				list[i] = { p = p, home = home, tall = 5 + math.random() * 7, big = 1.2 + math.random() * 1.6, late = math.random() * 0.25 }
			end
		end
		animate(kind == "thorn" and 0.9 or 0.6, pieces(list), function(a)
			for _, e in list do
				if kind == "thorn" then
					local up = a < 0.12 and a / 0.12 or a > 0.65 and (1 - a) / 0.35 or 1
					e.p.CFrame = e.home * CFrame.new(0, e.tall * (up - 0.55), 0)
				else
					local k = math.clamp((a - e.late) / (1 - e.late), 0, 1)
					e.p.Size = Vector3.one * math.max(e.big * math.sin(math.pi * math.min(k * 1.1 + 0.08, 1)), 0.05)
					e.p.CFrame = e.home + Vector3.new(0, e.tall * (1 - (1 - k) ^ 2), 0)
					e.p.Transparency = 0.1 + 0.9 * k * k
				end
			end
		end)
		Fx.jolt(at, 0.45)
		Sound.play(look.sound, at, 1.4, 0.7)
	end

	-- The arm coils for "wait" seconds, then unspools and rakes across.
	function Draw.lash(t)
		local at, dir, reach, side, wait, box = t[2], t[3], t[4], t[5], t[6], t[7]
		local look, list, n = LOOK.flesh, {}, 16
		local tall = box and box.Parent and box.Size.Y or 10
		for i = 1, n do
			list[i] = { p = part(BALL, Vector3.one * (1.5 - i / n * 0.8), CFrame.new(at), look.body:Lerp(look.glow, i / n), 0, STONE) }
		end
		local total = wait + 0.4
		animate(total, pieces(list), function(a)
			local s = a * total
			local coil = math.min(s / wait, 1)
			local go = math.clamp((s - wait + 0.1) / 0.28, 0, 1)
			local back = math.clamp((s - wait - 0.2) / 0.2, 0, 1)
			local swing = side * (1.25 - 2.5 * go)
			for i, e in list do
				local f = i / n
				local lag = swing + side * f * 0.55 * math.sin(math.pi * go)
				local far = reach * f * (0.18 + 0.82 * go) * (1 - back * 0.8)
				local out = CFrame.Angles(0, lag, 0) * dir
				local curl = (1 - go) * coil * 2
				local height = tall * 0.55 * (1 - f * go) + 1
				e.p.CFrame = CFrame.new(at + out * far + Vector3.new(math.cos(f * 14) * curl, height + math.sin(f * 14) * curl, 0))
			end
		end)
		task.delay(wait - 0.05, function()
			Sound.play("swing", at, 2.4, 0.5)
		end)
	end

	function Draw.slip(t)
		local from, to, wait, look, list = t[2], t[3], t[4], LOOK.cut, {}
		for i = 1, 6 do
			list[i] = { p = part(BLOCK, Vector3.new(0.25, 7 - i * 0.6, 1.6), CFrame.new(from), look.body, 0.35, STONE), at = from:Lerp(to, i / 6) }
		end
		animate(0.3, pieces(list), function(a)
			for i, e in list do
				e.p.CFrame = CFrame.new(e.at + Vector3.new(0, 3.5, 0)) * CFrame.Angles(0, i, 0.12)
				e.p.Transparency = 0.35 + 0.65 * a
			end
		end)
		-- a glint at the hand is the only warning of when the cut comes
		local glint = part(BLOCK, Vector3.new(0.12, 0.12, 0.12), CFrame.new(to), look.glow, 0)
		animate(wait, { glint }, function(a)
			local s = 0.15 + 2.6 * math.max(a - 0.55, 0) / 0.45
			glint.Size = Vector3.new(s, 0.14, 0.14)
			glint.CFrame = CFrame.new(to + Vector3.new(0, 5, 0)) * CFrame.Angles(0, a * 3, 0.7)
		end)
		Sound.play("swing", to, 1, 1.4)
	end

	function Draw.slash(t)
		local at, dir, radius, look, list = t[2], t[3], t[4], LOOK.cut, {}
		local base = CFrame.lookAlong(at + Vector3.new(0, 3, 0), dir) * CFrame.Angles(0, 0, (math.random() - 0.5) * 1.8)
		for i = 1, 13 do
			local a = (i - 7) / 6 * 1.35
			local thick = 0.12 + 0.6 * math.cos(a)
			list[i] = { p = part(BLOCK, Vector3.new(radius * 0.26, 0.14, thick), base, look.glow, 0), a = a }
		end
		animate(0.24, pieces(list), function(k)
			for i, e in list do
				e.p.CFrame = base * CFrame.Angles(0, -e.a, 0) * CFrame.new(0, 0, -radius * (0.8 + 0.3 * k))
				e.p.Transparency = math.clamp(k * 1.6 - i / 26, 0, 1)
			end
		end)
		Fx.jolt(at, 0.35)
		Sound.play("swing", at, 2, 0.8)
	end

	-- A loose flock of shards that swings out wide before it turns in.
	function Draw.shoal(t)
		local from, to, time, side, look, list = t[2], t[3], t[4], t[5], LOOK.tide, {}
		local out = (to - from):Cross(Vector3.yAxis)
		out = (out.Magnitude > 0.1 and out.Unit or Vector3.xAxis) * side * 14
		local bend = from:Lerp(to, 0.4) + out + Vector3.new(0, 5, 0)
		local function path(a)
			return from:Lerp(bend, a):Lerp(bend:Lerp(to, a), a)
		end
		for i = 1, 9 do
			list[i] = { p = part(WEDGE, Vector3.new(0.3, 0.7, 1.7), CFrame.new(from), i % 2 == 0 and look.glow or look.body, 0.05), late = i * 0.018, a = i * 2.4 }
		end
		animate(time, pieces(list), function(a)
			for _, e in list do
				local k = math.clamp(a - e.late * (1 - a), 0, 1)
				local loose = 1.6 * math.sin(math.pi * k) + 0.4
				local at = path(k) + Vector3.new(math.cos(e.a + a * 9), math.sin(e.a + a * 9), math.sin(e.a)) * loose
				local ahead = path(math.min(k + 0.03, 1.03)) - path(k)
				e.p.CFrame = CFrame.lookAlong(at, ahead.Magnitude > 0.001 and ahead or Vector3.zAxis)
			end
		end)
	end
end

return ArtFx
