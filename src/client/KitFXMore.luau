-- Looks and sounds of Sukuna's (fire), Yuta's (sunlight) and Megumi's (ice) original powers. KitFX hands over its brushes.
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local Sound = require(script.Parent.Sound)
local me = game.Players.LocalPlayer
local V, CF, A, hex = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromHex
local FIRE, LAVA, GLOW, CRIMSON = "ff6a22", "ff3a14", "ffd36b", "c9152a"
local SUN, WARM, LEAF = "ffcf5c", "fff3cf", "9dffb0"
local ICE, FROST, DEEP = "8fe0ff", "eafaff", "4aa8ee"
local LOW = V(0, 2.8, 0)

return function(Play, B)
	local part, tween, ring, flash, sparks, streak, dust, shake = B.part, B.tween, B.ring, B.flash, B.sparks, B.streak, B.dust, B.shake

	local function rootOf(who)
		return who.Character and who.Character:FindFirstChild("HumanoidRootPart")
	end
	local function ball(folder, color, at, size, clear, material)
		local p = part(folder, color, CF(at), V(size, size, size), clear, material)
		p.Shape = Enum.PartType.Ball
		return p
	end
	local function column(folder, color, foot, tall, wide, clear)
		local p = part(folder, color, CF(foot + V(0, tall / 2, 0)) * A(0, 0, math.pi / 2), V(tall, wide, wide), clear)
		p.Shape = Enum.PartType.Cylinder
		return p
	end
	local function lamp(p, color, range, bright)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Parent = hex(color), range, bright or 3, p
		return l
	end
	-- a tongue of fire that climbs and thins out
	local function flame(folder, at, size, life, color)
		local p = part(folder, color or (math.random() < 0.5 and FIRE or GLOW), CF(at) * A(math.random() * 3, math.random() * 3, 0), V(size, size, size), 0.1)
		tween(p, life, { CFrame = CF(at + V(math.random() - 0.5, 2 + math.random() * 2.5, math.random() - 0.5) * size) * A(2, 3, 1), Size = V(0.05, 0.05, 0.05), Color = hex(LAVA), Transparency = 0.6 })
		Debris:AddItem(p, life)
	end
	-- a slab of the real floor kicked up out of the ground
	local function slab(folder, at, out, size, stay)
		local hit = B.floorUnder(at)
		if not hit then
			return
		end
		local p = part(folder, "ffffff", CFrame.lookAt(hit.Position - V(0, size, 0), hit.Position - V(0, size, 0) + out), V(size * 1.3, size * 0.7, size * 1.1), 0, Enum.Material.SmoothPlastic)
		p.Color = hit.Instance.Color:Lerp(Color3.new(), 0.25)
		local up = CFrame.lookAt(hit.Position + V(0, size * 0.15, 0), hit.Position + V(0, size * 0.15, 0) + out) * A(0.65 + math.random() * 0.3, 0, (math.random() - 0.5) * 0.5)
		tween(p, 0.13, { CFrame = up }, Enum.EasingStyle.Back)
		task.delay(stay, function()
			tween(p, 0.4, { CFrame = up - V(0, size * 1.6, 0) }, Enum.EasingStyle.Sine)
		end)
		Debris:AddItem(p, stay + 0.42)
	end
	-- a pointed shard of ice: four corner wedges that meet in one tip
	local function spike(folder, foot, tall, wide, color, life)
		for side = 0, 3 do
			local w = Instance.new("CornerWedgePart")
			w.Anchored, w.CanCollide, w.CanTouch, w.CanQuery, w.CastShadow = true, false, false, false, false
			w.Material, w.Color, w.Transparency = Enum.Material.Glass, hex(side % 2 == 0 and color or FROST), 0.08
			w.Size = V(wide * 0.6, tall, wide * 0.6)
			local goal = foot * CF(0, tall / 2, 0) * A(0, side * math.pi / 2, 0) * CF(wide * -0.3, 0, wide * 0.3)
			w.CFrame, w.Parent = goal - foot.UpVector * tall, folder
			tween(w, 0.12, { CFrame = goal }, Enum.EasingStyle.Back)
			task.delay(life, function()
				tween(w, 0.35, { CFrame = goal - foot.UpVector * tall * 1.1, Transparency = 0.7 }, Enum.EasingStyle.Sine)
			end)
			Debris:AddItem(w, life + 0.37)
		end
	end
	local function shards(folder, at, n, far)
		for j = 1, n do
			local d = A(math.random() * 6.3, math.random() * 6.3, 0).LookVector
			local s = 0.25 + math.random() * 0.55
			local p = part(folder, j % 2 == 0 and ICE or FROST, CF(at + d) * A(j, j, 0), V(s, s * 1.8, s * 0.5), 0.1, Enum.Material.Glass)
			local t = 0.35 + math.random() * 0.3
			tween(p, t, { CFrame = CF(at + d * far * (0.5 + math.random() * 0.6) - V(0, 1.4, 0)) * A(j * 3, j * 2, 2), Size = V(0.04, 0.04, 0.04) })
			Debris:AddItem(p, t)
		end
	end
	-- calls draw(t) every frame until the time is up or stop() says so
	local function each(seconds, draw)
		local t0 = os.clock()
		while true do
			local t = os.clock() - t0
			if t >= seconds or draw(t) == false then
				return
			end
			RunService.PreRender:Wait()
		end
	end

	---------------------------------------------------------------- Sukuna

	function Play.quake(folder, who, m, from)
		Sound.play("skin_growl", from, 1.1, 0.8)
		for _ = 1, 12 do
			flame(folder, from + V((math.random() - 0.5) * 3, -2.5, (math.random() - 0.5) * 3) * 1.4, 0.7, m.wind + 0.15)
		end
		task.wait(m.wind)
		local root = rootOf(who)
		local at = root and root.Position or from
		Sound.play("bang", at, 1.4, 0.65)
		Sound.play("break_stone", at, 1.4, 0.7)
		flash(folder, at - LOW, who == me and 1 or 4, FIRE, 0.4)
		ring(folder, at - LOW, m.radius, 2.6, FIRE, 0.5)
		task.delay(0.07, ring, folder, at - LOW + V(0, 0.25, 0), m.radius * 0.8, 1.6, GLOW, 0.5)
		shake(0.35, 0.4, at)
		for wave = 1, 3 do
			local r = m.radius * wave / 3.3
			local n = 5 + wave * 4
			for j = 1, n do
				local out = A(0, (j + wave * 0.5) / n * 6.283, 0).LookVector
				slab(folder, at + out * r - V(0, 1, 0), out, 1 + wave * 0.35 + math.random() * 0.5, 0.75)
				if j % 2 == 0 then
					flame(folder, at + out * r - V(0, 2.4, 0), 0.9 + wave * 0.2, 0.55)
				end
			end
			sparks(folder, at - V(0, 2, 0), 8, r + 3, FIRE)
			task.wait(0.05)
		end
		dust(folder, at, 24, m.radius * 0.7)
	end

	function Play.embers(folder, who, m, from)
		local root = rootOf(who)
		if not root then
			return
		end
		Sound.play("skin_flame", from, 1.2)
		ring(folder, from - LOW, m.radius, 1, GLOW, 0.45)
		local list = {}
		for j = 1, 9 do
			local p = ball(folder, j % 3 == 0 and GLOW or FIRE, from, 1.05, 0)
			local a, b = Instance.new("Attachment"), Instance.new("Attachment")
			a.Position, b.Position = V(0, 0.42, 0), V(0, -0.42, 0)
			a.Parent, b.Parent = p, p
			local t = Instance.new("Trail")
			t.Attachment0, t.Attachment1, t.Lifetime, t.FaceCamera = a, b, 0.28, true
			t.Color = ColorSequence.new(hex(GLOW), hex(LAVA))
			t.Transparency, t.LightEmission, t.LightInfluence = NumberSequence.new(0.1, 1), 0.8, 0
			t.WidthScale = NumberSequence.new(1, 0.1)
			t.Parent = p
			if j % 3 == 0 then
				lamp(p, FIRE, 12, 2)
			end
			list[j] = p
		end
		local spit, crackle = 0, 0
		each(m.duration, function(t)
			if not root.Parent or who:GetAttribute("HeroLook") ~= "Sukuna" then
				return false
			end
			local open = math.min(t / 0.35, 1, (m.duration - t) / 0.3)
			for j, p in list do
				local lane = j % 3
				local turn = t * (3.4 - lane * 0.5) + j * 0.698
				local r = (m.radius - 2.6 + lane * 1.3) * open + 0.5
				p.CFrame = CF(root.Position + V(math.cos(turn) * r, -1.2 + lane * 1.1 + math.sin(t * 5 + j) * 0.35, math.sin(turn) * r))
			end
			if t > spit then
				spit = t + 0.05
				flame(folder, list[math.random(#list)].Position, 0.55, 0.3)
			end
			if t > crackle then
				crackle = t + 0.9
				Sound.play("flamer", root.Position, 0.7, 1.1)
			end
		end)
		for _, p in list do
			sparks(folder, p.Position, 3, 2, FIRE)
			p:Destroy()
		end
	end

	function Play.rage(folder, who, m, from)
		local root = rootOf(who)
		if not root then
			return
		end
		Sound.play("skin_growl", from, 1.5, 0.65)
		Sound.play("skin_flame", from, 1.2, 0.8)
		ring(folder, from - LOW, 11, 1.8, CRIMSON, 0.45)
		task.delay(0.09, ring, folder, from - LOW, 8, 1.2, FIRE, 0.45)
		for j = 1, 10 do
			local out = A(0, j * 0.628, 0).LookVector
			slab(folder, from + out * 4 - V(0, 1, 0), out, 0.9, 0.5)
		end
		shake(0.25, 0.4, from)
		local light = lamp(root, LAVA, 13, 2.4)
		local mine, nextOne = who == me, 0
		each(m.duration, function(t)
			if not root.Parent or who:GetAttribute("HeroLook") ~= "Sukuna" then
				return false
			end
			light.Brightness = 2.2 + math.sin(t * 13) * 0.8
			if t > nextOne then
				nextOne = t + 0.045
				local a = math.random() * 6.283
				local r = mine and 2.6 or 1.5 -- wider on your own screen, clear of your eyes
				flame(folder, root.Position + V(math.cos(a) * r, -2.7 + math.random() * (mine and 0.6 or 2.5), math.sin(a) * r), 0.5 + math.random() * 0.4, 0.45, math.random() < 0.4 and CRIMSON or nil)
			end
		end)
		light:Destroy()
	end

	function Play.eruption(folder, who, m, _, at, _, boxes)
		Sound.play("skin_growl", at, 1.4, 0.55)
		Sound.play("night", at, 0.8, 1.3)
		ring(folder, at - LOW, m.radius, 1.2, LAVA, 0.6)
		shake(0.15, 0.5, at)
		local spots = {}
		for j, box in boxes do
			local foot = box.Position - V(0, box.Size.Y / 2, 0)
			spots[j] = foot
			local pool = column(folder, LAVA, foot - V(0, 0.1, 0), 0.24, 0.5, 0.05)
			tween(pool, m.wind, { Size = V(0.24, 6.5, 6.5) })
			lamp(pool, FIRE, 12, 3)
			Debris:AddItem(pool, m.wind + #boxes * m.beat + 0.8)
			for _ = 1, 4 do
				flame(folder, foot + V((math.random() - 0.5) * 4, 0.2, (math.random() - 0.5) * 4), 0.6, m.wind)
			end
		end
		task.wait(m.wind)
		for j, foot in spots do
			local box = boxes[j]
			if box.Parent then
				foot = V(box.Position.X, foot.Y, box.Position.Z)
			end
			local tall = 15 + math.random() * 6
			for k, look in { { FIRE, 4.2, 0.25 }, { GLOW, 2.6, 0.05 }, { "fff6dc", 1.2, 0 } } do
				local p = column(folder, look[1], foot, 0.5, look[2], look[3])
				tween(p, 0.14, { Size = V(tall * (1.1 - k * 0.08), look[2], look[2]), CFrame = CF(foot + V(0, tall / 2, 0)) * A(0, 0, math.pi / 2) })
				task.delay(0.24, tween, p, 0.35, { Size = V(tall * 1.15, 0.05, 0.05), Transparency = 1 })
				Debris:AddItem(p, 0.6)
			end
			for k = 1, 9 do
				local d = A(0, k * 0.698, 0).LookVector
				local rock = part(folder, k % 2 == 0 and "3a2320" or LAVA, CF(foot + V(0, 1, 0)) * A(k, k, 0), V(0.8, 0.7, 0.8), 0, k % 2 == 0 and Enum.Material.Slate or Enum.Material.Neon)
				tween(rock, 0.3, { CFrame = CF(foot + d * 4 + V(0, 7 + math.random() * 5, 0)) * A(k * 2, 3, k) })
				task.delay(0.3, tween, rock, 0.35, { CFrame = CF(foot + d * 7) * A(k * 4, 5, k), Size = V(0.1, 0.1, 0.1) }, Enum.EasingStyle.Sine)
				Debris:AddItem(rock, 0.66)
			end
			flash(folder, foot + V(0, 1, 0), 3.4, FIRE, 0.35)
			Sound.play(j % 2 == 0 and "break_stone" or "bang", foot, 1.1, 0.7 + j * 0.03)
			shake(0.1, 0.15, foot)
			task.wait(m.beat)
		end
		task.wait(0.25)
		local root = rootOf(who)
		at = root and root.Position or at
		for j = 1, 3 do
			task.delay((j - 1) * 0.07, ring, folder, at - V(0, 2.8 - j * 0.3, 0), m.blastRadius * (0.7 + j * 0.13), 3, ({ GLOW, FIRE, LAVA })[j], 0.65)
		end
		for j = 1, 22 do
			local d = A(0, j * 0.2856, 0).LookVector
			flame(folder, at + d * (4 + math.random() * m.blastRadius * 0.7) - V(0, 2.4, 0), 1.7, 0.6)
		end
		dust(folder, at, 26, 14)
		Sound.play("bang", at, 1.5, 0.55)
		shake(0.45, 0.55, at)
	end

	---------------------------------------------------------------- Yuta

	local function motes(folder, at, n, wide, tall, color, life)
		for j = 1, n do
			local a, r = math.random() * 6.283, math.sqrt(math.random()) * wide
			local p = part(folder, j % 3 == 0 and WARM or color, CF(at + V(math.cos(a) * r, math.random() * 1.5, math.sin(a) * r)) * A(j, j, j), V(0.22, 0.22, 0.22), 0)
			local t = life * (0.6 + math.random() * 0.5)
			tween(p, t, { CFrame = p.CFrame + V(0, tall * (0.5 + math.random() * 0.6), 0), Size = V(0.02, 0.02, 0.02), Transparency = 0.6 })
			Debris:AddItem(p, t)
		end
	end
	local function sunbeam(folder, foot, wide, life, power)
		for k, look in { { SUN, 1, 0.72 }, { SUN, 0.72, 0.6 }, { WARM, 0.36, 0.3 } } do
			local p = column(folder, look[1], foot, 70, wide * look[2] * 0.25, look[3])
			tween(p, 0.1, { Size = V(70, wide * look[2], wide * look[2]) })
			task.delay(0.12 + k * 0.03, tween, p, life, { Size = V(70, 0.05, 0.05), Transparency = 1 })
			Debris:AddItem(p, life + 0.25)
		end
		ring(folder, foot + V(0, 0.15, 0), wide * 0.65, 1.4, SUN, 0.45)
		motes(folder, foot, 12 * power, wide * 0.5, 7, SUN, 0.9)
	end

	function Play.sunfall(folder, who, m, from, at)
		Sound.play("skin_orb", at, 1.2, 1.2)
		local disc = column(folder, SUN, at, 0.12, 1, 0.45)
		tween(disc, m.wind, { Size = V(0.12, m.radius * 2, m.radius * 2) })
		Debris:AddItem(disc, m.wind + 0.35)
		local thin = column(folder, WARM, at, 70, 0.35, 0.2)
		tween(thin, m.wind, { Transparency = 0.6 })
		Debris:AddItem(thin, m.wind)
		if who.Character then
			local d = (at - from).Magnitude > 1 and (at - from).Unit or V(0, -1, 0)
			streak(folder, from + d * 2 - V(0, 0.8, 0), from + d * 6 - V(0, 0.8, 0), 0.12, SUN, 0.25)
		end
		task.wait(m.wind)
		tween(disc, 0.3, { Transparency = 1 })
		sunbeam(folder, at, m.radius * 1.7, 0.5, 3)
		flash(folder, at + V(0, 1.5, 0), 5, SUN, 0.45)
		sparks(folder, at + V(0, 1, 0), 18, m.radius, SUN)
		dust(folder, at + V(0, 1, 0), 14, m.radius * 0.8)
		Sound.play("bang", at, 1, 1.1)
		Sound.play("skin_chord", at, 1.1)
		shake(0.2, 0.3, at)
	end

	function Play.mend(folder, who, m, from, _, _, _, chars)
		Sound.play("skin_chord", from, 1.4, 1.1)
		ring(folder, from - LOW, m.radius * 0.6, 0.9, LEAF, 0.8)
		for _, char in chars or {} do
			local root = typeof(char) == "Instance" and char:FindFirstChild("HumanoidRootPart")
			if root then
				task.spawn(function()
					local mine = char == me.Character
					for wave = 1, 4 do
						local at = root.Position - LOW
						ring(folder, at + V(0, wave * 0.35, 0), 3.4, 0.5, wave % 2 == 0 and WARM or LEAF, 0.55)
						motes(folder, at, 9, mine and 3 or 2, 6, LEAF, 0.9)
						-- little plus signs drift up
						for _ = 1, 2 do
							local a = math.random() * 6.283
							local r = mine and 3.4 or 2.2
							local p = at + V(math.cos(a) * r, 1 + math.random() * 2, math.sin(a) * r)
							local eye = CFrame.lookAt(p, V(workspace.CurrentCamera.CFrame.X, p.Y, workspace.CurrentCamera.CFrame.Z))
							for _, size in { V(0.72, 0.22, 0.1), V(0.22, 0.72, 0.1) } do
								local bar = part(folder, LEAF, eye, size)
								tween(bar, 0.9, { CFrame = eye + V(0, 3, 0), Transparency = 1 })
								Debris:AddItem(bar, 0.9)
							end
						end
						task.wait(0.14)
					end
				end)
			end
		end
	end

	function Play.aegis(folder, who, m, from, _, _, _, chars)
		Sound.play("skin_orb", from, 1.3, 0.8)
		Sound.play("lock", from, 1, 0.7)
		ring(folder, from - LOW, 12, 0.9, WARM, 0.6)
		for _, char in chars or {} do
			local root = typeof(char) == "Instance" and char:FindFirstChild("HumanoidRootPart")
			if root then
				task.spawn(function()
					local mine = char == me.Character
					local shell = ball(folder, SUN, root.Position, 1, 0.3, Enum.Material.ForceField)
					tween(shell, 0.25, { Size = V(8.4, 8.4, 8.4) }, Enum.EasingStyle.Back)
					local light = lamp(shell, SUN, 11, 1.6)
					local plates = {}
					for j = 1, 10 do
						plates[j] = part(folder, j % 2 == 0 and SUN or WARM, root.CFrame, V(1.5, 2, 0.08), mine and 0.75 or 0.4)
					end
					each(m.duration, function(t)
						if not root.Parent then
							return false
						end
						local close = math.min(t / 0.25, 1, (m.duration - t) / 0.3)
						shell.CFrame = CF(root.Position)
						light.Brightness = 1.4 + math.sin(t * 6) * 0.4
						for j, p in plates do
							local row = j % 2 == 0 and 1 or -1
							p.CFrame = CF(root.Position) * A(0, t * 1.3 * row + j * 1.2566, 0) * CF(0, row * 1.25, -4.25 * close) * A(row * -0.28, 0, 0)
						end
					end)
					for _, p in plates do
						tween(p, 0.25, { Size = V(0.05, 0.05, 0.05), Transparency = 1 })
					end
					tween(shell, 0.25, { Size = V(10, 10, 10), Transparency = 1 })
					Sound.play("break_glass", shell.Position, 0.5, 1.5)
				end)
			end
		end
	end

	function Play.daybreak(folder, who, m, from)
		local root = rootOf(who)
		if not root then
			return
		end
		Sound.play("skin_orb", from, 1.4, 0.6)
		Sound.play("skin_chord", from, 1.3, 0.7)
		local up = V(0, 17, 0)
		local core = ball(folder, WARM, from, 0.6, 0)
		local coat = ball(folder, SUN, from, 1, 0.45)
		local haze = ball(folder, "ff9d2e", from, 1.4, 0.8)
		lamp(core, SUN, 60, 4)
		tween(core, m.wind, { Size = V(1, 1, 1) * 5 }, Enum.EasingStyle.Back)
		tween(coat, m.wind, { Size = V(1, 1, 1) * 6.4 }, Enum.EasingStyle.Back)
		tween(haze, m.wind, { Size = V(1, 1, 1) * 9 }, Enum.EasingStyle.Back)
		local arms = {}
		for j = 1, 12 do
			arms[j] = part(folder, j % 2 == 0 and SUN or WARM, CF(from), V(0.35, 4.5, 0.35), 0.15)
		end
		local pulse, long = 0, m.wind + m.beats * m.beat
		each(long, function(t)
			if not root.Parent or who:GetAttribute("HeroLook") ~= "Yuta" then
				return false
			end
			local rise = 1 - (1 - math.min(t / m.wind, 1)) ^ 3
			local at = root.Position + up * rise
			core.CFrame, coat.CFrame, haze.CFrame = CF(at), CF(at), CF(at)
			for j, p in arms do
				p.CFrame = CF(at) * A(t * 0.7, t * 0.9, j * 0.5236) * CF(0, (6.4 + math.sin(t * 7 + j) * 0.7) * rise, 0)
			end
			if t >= m.wind + pulse * m.beat and pulse < m.beats then
				pulse += 1
				ring(folder, root.Position - LOW, m.radius, 1.6, pulse % 2 == 0 and WARM or SUN, 0.7)
				for j = 1, 7 do
					local a, r = pulse + j * 0.8976, m.radius * (0.25 + math.random() * 0.65)
					local hit = B.floorUnder(root.Position + V(math.cos(a) * r, 0, math.sin(a) * r))
					if hit then
						for k, w in { 1.5, 0.55 } do
							local gap = hit.Position - at
							local ray = part(folder, k == 1 and SUN or WARM, CFrame.lookAt(at + gap / 2, hit.Position), V(w, w, gap.Magnitude), k == 1 and 0.55 or 0.1)
							tween(ray, 0.42, { Size = V(0.03, 0.03, gap.Magnitude), Transparency = 1 })
							Debris:AddItem(ray, 0.42)
						end
						flash(folder, hit.Position + V(0, 0.6, 0), 2, SUN, 0.32)
						motes(folder, hit.Position, 4, 2, 4, SUN, 0.6)
					end
				end
				Sound.play("skin_zap", root.Position, 0.9, 0.7 + pulse * 0.05)
				shake(0.12, 0.2, root.Position)
			end
		end)
		local at = core.Position
		for _, p in { core, coat, haze } do
			tween(p, 0.35, { Size = V(1, 1, 1) * 15, Transparency = 1 })
		end
		for _, p in arms do
			p:Destroy()
		end
		sparks(folder, at, 24, 14, SUN)
		Sound.play("shatter", at, 0.8, 1.3)
	end

	---------------------------------------------------------------- Megumi

	function Play.spikes(folder, who, m, from, to, dir)
		local gap = to - from
		local d = gap.Magnitude > 0.1 and gap.Unit or V(dir.X, 0, dir.Z).Unit
		local side = d:Cross(V(0, 1, 0))
		Sound.play("skin_zap", from, 0.9, 1.4)
		ring(folder, from - LOW, 4, 0.7, ICE, 0.35)
		task.wait(m.wind)
		local n = math.max(math.floor(gap.Magnitude / 2.6), 2)
		for j = 1, n do
			local at = from + gap * ((j + 0.6) / (n + 0.6))
			for k = -1, 1 do
				local hit = B.floorUnder(at + side * (k * (1.5 + math.random())) + V(0, 1, 0))
				if hit then
					local tall = (k == 0 and 5.4 or 3.4) + math.random() * 2
					local foot = CF(hit.Position) * CFrame.lookAt(V(), d).Rotation * A(-0.3 - math.random() * 0.25, math.random() - 0.5, -k * 0.35)
					spike(folder, foot, tall, 1.7 + math.random() * 0.7, k == 0 and ICE or DEEP, 0.7)
				end
			end
			if j % 2 == 0 then
				shards(folder, at - V(0, 1.5, 0), 4, 4)
				Sound.play("break_glass", at, 0.9, 0.9 + j * 0.03)
			end
			if j % 3 == 0 then
				shake(0.09, 0.15, at)
			end
			task.wait(m.time / n)
		end
		flash(folder, to - V(0, 1.5, 0), 3, ICE, 0.35)
	end

	function Play.fog(folder, who, m, from, at)
		Sound.play("skin_jet", at, 0.9, 0.6)
		local ball0 = ball(folder, ICE, from + (at - from).Unit * 2 - V(0, 0.8, 0), 0.6, 0)
		tween(ball0, 0.2, { CFrame = CF(at) })
		Debris:AddItem(ball0, 0.2)
		task.wait(0.18)
		flash(folder, at + V(0, 1, 0), 3, ICE, 0.35)
		ring(folder, at + V(0, 0.2, 0), m.radius, 1.3, FROST, 0.6)
		Sound.play("break_glass", at, 0.8, 0.7)
		local floor = column(folder, FROST, at + V(0, 0.02, 0), 0.08, 2, 0.45)
		floor.Material = Enum.Material.Ice
		tween(floor, 0.5, { Size = V(0.08, m.radius * 2, m.radius * 2) })
		local cloud = part(folder, FROST, CF(at + V(0, 1.6, 0)), V(m.radius * 1.6, 2.4, m.radius * 1.6), 1)
		local mist = Instance.new("ParticleEmitter")
		mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
		mist.Color = ColorSequence.new(hex(FROST), hex(ICE))
		mist.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 4), NumberSequenceKeypoint.new(1, 9) })
		mist.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.72), NumberSequenceKeypoint.new(0.75, 0.78), NumberSequenceKeypoint.new(1, 1) })
		mist.Lifetime, mist.Rate, mist.Speed = NumberRange.new(1.6, 2.4), 26, NumberRange.new(0.4, 1.4)
		mist.Rotation, mist.RotSpeed, mist.SpreadAngle = NumberRange.new(0, 360), NumberRange.new(-25, 25), Vector2.new(180, 180)
		mist.LightEmission, mist.LightInfluence = 0.15, 0.7
		mist.Parent = cloud
		mist:Emit(18)
		local nextOne = 0
		each(m.duration - 0.2, function(t)
			if t > nextOne then
				nextOne = t + 0.07
				local a, r = math.random() * 6.283, math.sqrt(math.random()) * m.radius
				local s = 0.14 + math.random() * 0.16
				local p = part(folder, FROST, CF(at + V(math.cos(a) * r, 4 + math.random() * 2, math.sin(a) * r)) * A(a, r, 0), V(s, s, s), 0)
				tween(p, 1.1, { CFrame = CF(p.Position - V(math.cos(t) * 2, 4, math.sin(t) * 2)) * A(r, a, 2), Transparency = 0.7 }, Enum.EasingStyle.Linear)
				Debris:AddItem(p, 1.1)
			end
		end)
		mist.Enabled = false
		tween(floor, 0.8, { Transparency = 1 })
	end

	function Play.wall(folder, who, m, from, at, _, _, spots)
		Sound.play("skin_zap", at, 1, 0.8)
		Sound.play("break_glass", at, 1.1, 0.6)
		spots = spots or {}
		for j, p in spots do
			shards(folder, p, 5, 3.5)
			if j % 2 == 0 then
				spike(folder, CF(p + V(0, 1.6, 0)) * A((math.random() - 0.5) * 0.4, math.random() * 3, (math.random() - 0.5) * 0.4), 1.6 + math.random(), 1, ICE, m.duration - 0.5)
			end
		end
		flash(folder, at, 3, ICE, 0.35)
		shake(0.15, 0.25, at)
		task.wait(m.duration)
		for _, p in spots do
			shards(folder, p, 6, 5)
		end
		Sound.play("shatter", at, 1, 1.2)
	end

	function Play.freeze(folder, who, m, _, at, _, boxes)
		Sound.play("skin_jet", at, 1.2, 0.5)
		Sound.play("night", at, 0.8, 1.5)
		for j = 1, 30 do
			local d = A(0, j * 0.2094, 0).LookVector
			streak(folder, at + d * (9 + math.random() * 6) + V(0, math.random() * 6 - 3, 0), at + d * 2, 0.1, j % 2 == 0 and ICE or FROST, m.wind)
		end
		task.wait(m.wind)
		for j = 1, 3 do
			task.delay((j - 1) * 0.06, ring, folder, at - V(0, 2.8 - j * 0.35, 0), m.radius * (0.75 + j * 0.08), 2.8, ({ FROST, ICE, DEEP })[j], 0.7)
		end
		Sound.play("bang", at, 1, 1.2)
		Sound.play("break_glass", at, 1.3, 0.55)
		shake(0.3, 0.35, at)
		for ringNo = 1, 3 do
			local n = ringNo * 5
			for j = 1, n do
				local out = A(0, j / n * 6.283 + ringNo, 0).LookVector
				local hit = B.floorUnder(at + out * (3 + ringNo * 5))
				if hit then
					spike(folder, CF(hit.Position) * CFrame.lookAt(V(), out).Rotation * A(-0.55, 0, 0), 2.4 + ringNo * 0.9 + math.random(), 1.4, ringNo % 2 == 0 and DEEP or ICE, m.freeze - 0.3)
				end
			end
		end
		local blocks = {}
		for j, box in boxes do
			if box.Parent then
				local size = box.Size * 1.12
				local p = part(folder, ICE, box.CFrame, size * 0.6, 0.45, Enum.Material.Glass)
				tween(p, 0.16, { Size = size }, Enum.EasingStyle.Back)
				lamp(p, ICE, 9, 1.2)
				blocks[j] = p
				for k = 1, 5 do
					spike(folder, CF(box.Position - V(0, box.Size.Y / 2, 0)) * A(0, k * 1.2566, 0) * CF(0, 0, -box.Size.X * 0.5) * A(-0.45, 0, 0), box.Size.Y * 0.45, 1.1, k % 2 == 0 and FROST or ICE, m.freeze - 0.2)
				end
			end
		end
		each(m.freeze - 0.05, function(t)
			local tremble = t > m.freeze - 0.5 and 0.09 or 0
			for j, p in blocks do
				local box = boxes[j]
				if box.Parent then
					p.CFrame = box.CFrame + V(math.random() - 0.5, 0, math.random() - 0.5) * tremble
				end
			end
		end)
		for _, p in blocks do
			shards(folder, p.Position, 16, 9)
			flash(folder, p.Position, 3.2, ICE, 0.35)
			p:Destroy()
		end
		Sound.play("shatter", at, 1.5, 0.8)
		Sound.play("break_glass", at, 1.3, 0.8)
		shake(0.4, 0.4, at)
	end
end
