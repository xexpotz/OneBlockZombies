p='src/client/MobView.luau'; s=open(p,encoding='utf8',newline='').read()
s=s.replace('''local Sound = require(script.Parent:WaitForChild("Sound"))
local View = { list = {} }
''','''local Sound = require(script.Parent:WaitForChild("Sound"))
local Clips = require(script.Parent:WaitForChild("Clips"))
local bodies = game:GetService("ReplicatedStorage"):WaitForChild("CurseBodies")
local View = { list = {} }
local dying = {}
local GORE = { Brute = "56869f", Screamer = "d1ccc4", Spitter = "71839a", Crawler = "70483d", Armored = "403650", Frost = "388f88" }
''')
a=s.index('local function add(box)'); 
s=s[:a]+'''-- Farm animals are still built from blocks.
local function animalBody(v, model)
	v.parts = {}
	for limb, list in Look.Mobs[v.kind] do
		local pivot = Look.Pivots[limb]
		for _, p in list do
			local part = Look.part(p, v.size)
			part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
			part.Parent = model
			table.insert(v.parts, {
				part = part,
				limb = limb,
				pivot = pivot * v.size,
				offset = (Vector3.new(p[4], p[5], p[6]) - pivot) * v.size,
			})
		end
	end
end

-- Curses are one skinned mesh each. Remember how every bone rests so poses can be given in body directions.
local function curseBody(v, model)
	local body = bodies:WaitForChild(v.kind):Clone()
	local origin = body:GetPivot()
	local mesh = body:FindFirstChildWhichIsA("MeshPart", true)
	mesh.Anchored, mesh.CanCollide, mesh.CanQuery, mesh.CanTouch = true, false, false, false
	v.mesh, v.offset = mesh, origin:ToObjectSpace(mesh.CFrame)
	v.tall = body:GetAttribute("Height")
	v.bones = {}
	local left = 1
	for _, b in mesh:GetDescendants() do
		if b:IsA("Bone") then
			local rest = origin:ToObjectSpace(b.WorldCFrame)
			v.bones[b.Name] = { bone = b, rest = rest.Rotation, back = rest.Rotation:Inverse(), now = table.clone(Clips.ZERO) }
			if b.Name == "ArmL1" and rest.X > 0 then
				left = -1
			end
		end
	end
	v.left = left
	mesh.Parent = model
	body:Destroy()
	local flash = Instance.new("Highlight")
	flash.FillColor, flash.FillTransparency = Color3.fromRGB(255, 60, 60), 0.45
	flash.OutlineTransparency, flash.DepthMode, flash.Enabled = 1, Enum.HighlightDepthMode.Occluded, false
	flash.Adornee, flash.Parent = mesh, model
	v.flashLight = flash
	if v.spec.aura then
		local a = v.spec.aura
		v.aura = Color3.fromRGB(a[1], a[2], a[3])
		local rim = Instance.new("Highlight")
		rim.FillTransparency, rim.OutlineColor, rim.OutlineTransparency = 1, v.aura, 0.25
		rim.DepthMode, rim.Adornee, rim.Parent = Enum.HighlightDepthMode.Occluded, mesh, model
		local glow = Instance.new("PointLight")
		glow.Color, glow.Range, glow.Brightness, glow.Parent = v.aura, 22, 1.4, mesh
		local e = Instance.new("ParticleEmitter")
		e.Color, e.LightEmission, e.Rate = ColorSequence.new(v.aura), 0.7, 14
		e.Size = NumberSequence.new(0.9, 0)
		e.Transparency = NumberSequence.new(0.3, 1)
		e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(1, 2), NumberRange.new(2, 5), Vector2.new(35, 35)
		e.Parent = mesh
		v.rim, v.glow, v.sparks = rim, glow, e
	end
end

local function add(box)
	local kind = box:GetAttribute("Kind")
	if not kind or View.list[box] then
		return
	end
	local spec = C.Mobs[kind]
	local model = Instance.new("Model")
	model.Name = kind
	local v = {
		box = box,
		kind = kind,
		spec = spec,
		size = spec.size,
		base = box.CFrame,
		hp = box:GetAttribute("Hp"),
		t = math.random() * 6,
		stateAt = os.clock(),
		groan = os.clock() + math.random(2, 9),
		half = box.Size.Y / 2,
	}
	if spec.animal then
		animalBody(v, model)
	else
		curseBody(v, model)
		v.clips = Clips.families[spec.family]
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromScale(3.4, 0.4)
		gui.StudsOffsetWorldSpace = Vector3.new(0, box.Size.Y / 2 + 1.1, 0)
		gui.Adornee, gui.MaxDistance, gui.Enabled = box, 90, false
		gui.Parent = model
		local back = Instance.new("Frame")
		back.Size, back.BackgroundColor3, back.BorderSizePixel = UDim2.fromScale(1, 1), Color3.fromRGB(20, 18, 28), 0
		back.Parent = gui
		local fill = Instance.new("Frame")
		fill.Size, fill.BackgroundColor3, fill.BorderSizePixel = UDim2.fromScale(1, 1), Color3.fromRGB(226, 66, 66), 0
		fill.Parent = back
		v.gui, v.fill = gui, fill
	end
	local gore = Look.color(spec.animal and "e2918b" or GORE[spec.family])
	box:GetAttributeChangedSignal("Hp"):Connect(function()
		local hp = box:GetAttribute("Hp")
		if hp < v.hp then
			v.flash, v.hitAt = os.clock() + 0.1, os.clock()
			burst(box.Position, gore, 4, 0.45)
		end
		v.hp = hp
		if v.gui then
			v.gui.Enabled = not spec.boss
			v.fill.Size = UDim2.fromScale(math.clamp(hp / box:GetAttribute("Max"), 0, 1), 1)
		end
	end)
	box:GetAttributeChangedSignal("Act"):Connect(function()
		v.move = C.Moves[string.split(box:GetAttribute("Act"), "#")[1]]
		v.actAt = os.clock()
	end)
	box:GetAttributeChangedSignal("Phase"):Connect(function()
		if v.sparks then
			local phase = box:GetAttribute("Phase")
			v.sparks.Rate = 14 + 26 * (phase - 1)
			v.glow.Brightness = 1.4 + phase
			v.rim.OutlineTransparency = 0.25 - 0.12 * (phase - 1)
		end
	end)
	box:GetAttributeChangedSignal("State"):Connect(function()
		v.state, v.stateAt = box:GetAttribute("State"), os.clock()
		if v.state == "dead" then
			burst(box.Position, gore, 14, 0.7 * math.min(spec.size, 2))
			Sound.play("groan", 0.5, 0.6 / spec.size, box.Position)
			View.list[box] = nil
			if v.mesh then
				v.gui.Enabled, v.flashLight.Enabled = false, false
				dying[v] = true
			else
				model:Destroy()
			end
		end
	end)
	v.state = box:GetAttribute("State")
	if v.state == "rise" then
		burst(box.Position + Vector3.new(0, box.Size.Y / 2 + 1, 0), Color3.fromRGB(90, 66, 44), 10, 0.7)
		Sound.play("groan", 0.45, 0.42 / spec.size, box.Position)
	end
	model.Parent = folder
	v.model = model
	View.list[box] = v
end

local A = CFrame.Angles

local function stepAnimal(v, dt, base, parts, frames)
	local moving = v.state == "walk"
	v.t += dt * (moving and v.spec.speed / v.size * 0.85 or 1.2)
	local swing = moving and math.sin(v.t) * 0.7 or math.sin(v.t) * 0.04
	local pose = {
		legL = A(swing, 0, 0),
		legR = A(-swing, 0, 0),
		armL = A(-swing, 0, 0),
		armR = A(swing, 0, 0),
		head = A(math.sin(v.t * 0.3) * 0.12, 0, 0),
		torso = CFrame.identity,
	}
	for _, p in v.parts do
		table.insert(parts, p.part)
		table.insert(frames, base * CFrame.new(p.pivot) * pose[p.limb] * CFrame.new(p.offset))
	end
end

-- A clip with a "hit" moment is stretched so that moment lines up with the server's damage.
local function timed(clip, since, wind, after)
	if since < wind then
		return since / wind * clip.hit
	end
	return math.min(clip.hit + (since - wind) / after * (1 - clip.hit), 1)
end

local function choose(v, now, dt)
	local set, since = v.clips, now - v.stateAt
	if v.state == "act" and v.move then
		local m = v.move
		local age = now - v.actAt
		local after = m.time or m.under and m.under + 0.35 or (m.clip == "leap" and m.flight + 0.3) or 0.6
		if m.shots then
			after = m.shots * 0.16 + 0.3
		elseif m.rings then
			after = m.rings * 0.4
		end
		if age < m.wind + after then
			local clip = set[m.clip] or set.attack
			if clip.loop then
				return m.clip, clip, age / clip.len % 1
			end
			return m.clip, clip, timed(clip, age, m.wind, after)
		end
	elseif v.state == "attack" and since < 0.8 then
		return "attack", set.attack, timed(set.attack, since, 0.38, 0.42)
	elseif v.state == "intro" then
		return "intro", set.intro, math.min(since / C.IntroTime, 1)
	elseif v.state == "roar" then
		return "roar", set.roar, 0.3 + 0.7 * math.min(since / 1.7, 1)
	elseif v.state == "stagger" or v.state == "rise" then
		return v.state, set[v.state], math.min(since / set[v.state].len, 1)
	elseif v.state == "fall" then
		return "fall", set.fall, since / set.fall.len % 1
	elseif v.state == "walk" then
		-- feet keep pace with the real speed
		local fast = v.spec.speed >= 8.4
		local clip = fast and set.run or set.walk
		local stride = v.tall * (fast and 1.15 or 0.95)
		v.t += dt * math.min(v.spec.speed / stride, 2.6)
		return fast and "run" or "walk", clip, v.t % 1
	end
	v.t += dt / set.idle.len
	return "idle", set.idle, v.t % 1
end

local scratch, extra = {}, {}
local RAD = math.pi / 180
local function posed(v, name, clip, t, now, dt)
	if v.clipName ~= name then
		v.clipName, v.clipAt = name, now
	end
	-- ease from the last clip into this one
	local blend = 1 - math.exp(-dt * (now - v.clipAt < 0.18 and 16 or 40))
	local hit = v.hitAt and (now - v.hitAt) / 0.22 or 1
	local flip, tall = v.left, v.tall
	for bone, b in v.bones do
		local keys = clip.tracks[bone]
		local p = keys and Clips.sample(keys, t, clip.loop, scratch) or Clips.ZERO
		local cur = b.now
		local busy = false
		for i = 1, 6 do
			cur[i] += (p[i] - cur[i]) * blend
			busy = busy or math.abs(cur[i]) > 0.0005
		end
		local x, y, z, px, py, pz = cur[1], cur[2], cur[3], cur[4], cur[5], cur[6]
		if hit < 1 and v.clips.hit.tracks[bone] then
			local h = Clips.sample(v.clips.hit.tracks[bone], hit, false, extra)
			local weight = v.spec.boss and 0.35 or 1
			x += h[1] * weight
			y += h[2] * weight
			z += h[3] * weight
			py += h[5] * weight
			pz += h[6] * weight
			busy = true
		end
		if busy or b.busy then
			b.busy = busy
			local turn = CFrame.new(px * flip * tall, py * tall, pz * tall)
				* CFrame.fromEulerAnglesYXZ(x * RAD, y * flip * RAD, z * flip * RAD)
			b.bone.Transform = b.back * turn * b.rest
		end
	end
end

function View.step(dt)
	local now = os.clock()
	local parts, frames = {}, {}
	local smooth = 1 - math.exp(-14 * dt)
	local eye = workspace.CurrentCamera.CFrame.Position
	View.frame = (View.frame or 0) + 1
	for _, v in View.list do
		local box = v.box
		v.base = v.base:Lerp(box.CFrame, smooth)
		local base = v.base * CFrame.new(0, -v.half, 0)
		if v.spec.animal then
			stepAnimal(v, dt, base, parts, frames)
		else
			v.owed = (v.owed or 0) + dt
			-- far away ones animate every third frame
			if (base.Position - eye).Magnitude < 90 or (View.frame + #v.kind) % 3 == 0 then
				local name, clip, t = choose(v, now, v.owed)
				posed(v, name, clip, t, now, v.owed)
				v.owed = 0
			end
			table.insert(parts, v.mesh)
			table.insert(frames, base * v.offset)
			local lit = v.flash ~= nil and v.flash > now
			if lit ~= v.wasLit then
				v.wasLit = lit
				v.flashLight.Enabled = lit
			end
			if now > v.groan then
				v.groan = now + math.random(5, 13)
				Sound.play("groan", 0.35, (0.38 + math.random() * 0.14) / math.sqrt(v.size), box.Position)
			end
		end
	end
	for v in dying do
		local age = now - v.stateAt
		local clip = v.clips.death
		posed(v, "death", clip, math.min(age / clip.len, 1), now, dt)
		local gone = math.clamp((age - clip.len - 0.5) / 0.6, 0, 1)
		table.insert(parts, v.mesh)
		table.insert(frames, v.base * CFrame.new(0, -v.half - gone * v.tall * 0.6, 0) * v.offset)
		if gone > 0 then
			v.mesh.Transparency = gone
		end
		if gone >= 1 then
			dying[v] = nil
			v.model:Destroy()
		end
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

'''+s[s.index('-- The boss worth showing'):]
open(p,'w',encoding='utf8',newline='').write(s)
