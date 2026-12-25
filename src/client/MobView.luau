-- Draws and animates curses and animals on top of the server's hit boxes.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Debris = game:GetService("Debris")
local C = require(Shared:WaitForChild("Config"))
local Look = require(Shared:WaitForChild("Look"))
local Rig = require(Shared:WaitForChild("CurseRig"))
local Sound = require(script.Parent:WaitForChild("Sound"))
local Effects = require(script.Parent:WaitForChild("Effects"))
local Clips = require(script.Parent:WaitForChild("Clips"))
local Grades = require(Shared:WaitForChild("SpecialGrades"))
local Ichor = require(script.Parent:WaitForChild("Ichor"))
local View = { list = {} }
local dying = {}


local folder = Instance.new("Folder")
folder.Name = "MobView"
folder.Parent = workspace

local function burst(at, color, n, size)
	for _ = 1, n do
		local p = Instance.new("Part")
		p.Size = Vector3.one * size * (0.6 + math.random() * 0.8)
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
		p.CFrame = CFrame.new(at + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 3)
		p.AssemblyLinearVelocity = Vector3.new(math.random(-14, 14), math.random(8, 26), math.random(-14, 14))
		p.Parent = folder
		Debris:AddItem(p, 0.9)
	end
end
View.burst = burst

-- Bigger bodies sound deeper.
local function voice(v, name, loud, speed)
	if v.spec.animal then
		if v.kind=="Chicken" then return end
		name = string.lower(v.kind)
	end
	Sound.play(name, v.box.Position, loud, (speed or 1) / math.sqrt(v.size))
end

-- Farm animals are still built from blocks.
local coats = require(game.ReplicatedStorage.Shared:WaitForChild("FarmCoats"))
local function animalBody(v, model)
	v.parts = {}
	for limb, list in coats[v.kind] do
		local pivot = list[1].pivot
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

local function curseBody(v, model)
	local mesh = Grades.build(v, model, Clips.ZERO, Rig[v.kind].height)
	if v.spec.aura then
		local a = v.spec.aura
		v.aura = Color3.fromRGB(a[1], a[2], a[3])
		local rim = Instance.new("Highlight")
		rim.FillColor = Color3.fromRGB(10,8,21)
		rim.FillTransparency, rim.OutlineColor, rim.OutlineTransparency = 0.87, Color3.fromRGB(9,7,16), 0.11
		rim.DepthMode, rim.Adornee, rim.Parent = Enum.HighlightDepthMode.Occluded, model, model
		local glow = Instance.new("PointLight")
		glow.Color, glow.Range, glow.Brightness, glow.Parent = v.aura, 15, 0.23, mesh
		local e = Instance.new("ParticleEmitter")
		e.Color, e.LightEmission, e.Rate = ColorSequence.new(v.aura), 0.7, 14
		e.Size = NumberSequence.new(0.9, 0)
		e.Transparency = NumberSequence.new(0.3, 1)
		e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(1, 2), NumberRange.new(2, 5), Vector2.new(35, 35)
		e.Parent = mesh
		v.rim, v.glow, v.sparks = rim, glow, e
	end
end

-- Short damage cues share the existing render loop and server knockback.
local hearts = {}
local function damageHearts(v,damage)
 local box=v.box
 if (box.Position-workspace.CurrentCamera.CFrame.Position).Magnitude>110 then return end
 for i=1,math.clamp(math.ceil(math.sqrt(damage)*.48),1,5) do
  if #hearts>=40 then break end
  local a=Instance.new("Attachment")
  a.Name="HitHeart"
  local origin=box.Position+Vector3.new((math.random()-.5)*box.Size.X,box.Size.Y*.32,(math.random()-.5)*box.Size.Z)
  a.Position=origin
  a.Parent=workspace.Terrain
  local gui=Instance.new("BillboardGui")
  gui.Size=UDim2.fromScale(.56,.49)
  gui.LightInfluence=0
  gui.Adornee=a
  gui.Parent=a
  local function rect(x,y,w,h,c)
   local f=Instance.new("Frame")
   f.BorderSizePixel=0
   f.BackgroundColor3=Color3.fromHex(c)
   f.Position=UDim2.fromScale(x/9,y/8)
   f.Size=UDim2.fromScale(w/9,h/8)
   f.Parent=gui
  end
  local edge,fill="270f16","811e21"
  rect(1,0,3,1,edge) rect(5,0,3,1,edge)
  rect(0,1,9,3,edge)
  for j=1,4 do rect(j,3+j,9-2*j,1,edge) end
  rect(1,1,3,1,fill) rect(5,1,3,1,fill)
  for j=0,3 do rect(1+j,2+j,7-2*j,1,fill) end
  rect(2,2,1,1,"db6460")
  table.insert(hearts,{a=a,gui=gui,p=origin,start=os.clock(),vel=Vector3.new(math.random(-4,4),math.random(7,10),math.random(-4,4))})
 end
end
local function floatHearts(now)
 for i=#hearts,1,-1 do
  local h=hearts[i]
  local t=now-h.start
  if t>=.55 then
   h.a:Destroy()
   table.remove(hearts,i)
  else
   h.a.Position=h.p+h.vel*t-Vector3.yAxis*(10*t*t)
   local s=math.min(1,(.55-t)*6)
   h.gui.Size=UDim2.fromScale(.56*s,.49*s)
  end
 end
end
local function hurtPose(v,base,now)
 local age=now-(v.hitAt or -10)
 local lit=age<.42
 if v.flashLight.Enabled~=lit then
  v.flashLight.Enabled=lit
  if v.rim then v.rim.Enabled=not lit end
 end
 if not lit then return base end
 if not v.spec.animal then
  v.flashLight.FillTransparency=.62+.38*math.clamp(age/.09,0,1)
  return Ichor.recoil(v,base,now)
 end
 v.flashLight.FillTransparency=.49+.51*math.clamp((age-.31)/.11,0,1)
 local t=math.clamp(age/.36,0,1)
 local hop=4*t*(1-t)
 local scale=v.spec.boss and .18 or math.min(v.size,1)
 local kick=math.sin(math.pi*t^.6)
 return base*CFrame.new(0,hop*.9*scale,0)*CFrame.Angles(kick*.14*scale,0,kick*.055*scale*(v.recoil or 1))
end

local function add(box)
	local kind = box:GetAttribute("Kind")
	if not kind or View.list[box] then
		return
	end
	local spec = C.Mobs[kind]
	local model = Instance.new("Model")
	model.Name = kind
	model:SetAttribute("VoidActor",not spec.animal)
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
	local flash = Instance.new("Highlight")
	flash.Name="HurtTint"
	flash.FillColor, flash.FillTransparency = spec.animal and Color3.fromRGB(255, 22, 18) or Color3.fromRGB(226, 196, 255), 0.45
	flash.OutlineTransparency, flash.DepthMode, flash.Enabled = 1, Enum.HighlightDepthMode.Occluded, false
	flash.Adornee, flash.Parent = model, model
	v.flashLight = flash
	
	box:GetAttributeChangedSignal("Hp"):Connect(function()
		local hp = box:GetAttribute("Hp")
		if hp < v.hp then
			v.hitAt = os.clock()
			v.recoil = -(v.recoil or 1)
			if spec.animal then
				damageHearts(v,v.hp-hp)
			else
				Ichor.hit(v, v.hp - hp, box:GetAttribute("HitFrom") or workspace.CurrentCamera.CFrame.Position)
			end
			if hp > 0 then
				voice(v, "z_hurt", 1, spec.animal and 1.2 or 1)
			end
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
		v.wind = v.move and (box:GetAttribute("Wind") or v.move.wind)
	end)
	box:GetAttributeChangedSignal("Phase"):Connect(function()
		if v.sparks then
			local phase = box:GetAttribute("Phase")
			if phase > 1 then
				Ichor.regrow(v)
			end
			v.sparks.Rate = 14 + 26 * (phase - 1)
			v.glow.Brightness = 0.16 + 0.14 * phase
			v.rim.OutlineTransparency = 0.11 - 0.05 * (phase - 1)
		end
	end)
		box:GetAttributeChangedSignal("State"):Connect(function()
		v.state, v.stateAt = box:GetAttribute("State"), os.clock()
		if v.state == "dead" then
			if box:GetAttribute("Hp")<=0 then
				v.hitAt=os.clock()
				if not spec.animal then Ichor.burst(v) end
			end
			voice(v, "z_death", 1.2, spec.animal and 0.85 or 1)
			View.list[box] = nil
			if v.gui then v.gui.Enabled=false end
			dying[v]=true
		end
	end)
	v.state = box:GetAttribute("State")
	if v.state == "rise" then
		burst(box.Position + Vector3.new(0, box.Size.Y / 2 + 1, 0), Color3.fromRGB(90, 66, 44), 10, 0.7)
		Sound.play("unearth", box.Position + Vector3.new(0, 4, 0))
		voice(v, "z_idle", 1, 0.9)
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
		local wind = v.wind or m.wind
		if age < wind + after then
			local clip = set[m.clip] or set.attack
			if clip.loop then
				return m.clip, clip, age / clip.len % 1
			end
			return m.clip, clip, timed(clip, age, wind, after)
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
		local speed = v.box:GetAttribute("Pace") or v.spec.speed
		local fast = speed >= 8.4
		local clip = fast and set.run or set.walk
		local stride = v.tall * (fast and 1.15 or 0.95)
		v.t += dt * math.min(speed / stride, 2.6)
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
			b.turn = turn
		end
	end
end

function View.step(dt)
	local now = os.clock()
	local parts, frames = {}, {}
	floatHearts(now)
	Ichor.step()
	local smooth = 1 - math.exp(-14 * dt)
	local eye = workspace.CurrentCamera.CFrame.Position
	View.frame = (View.frame or 0) + 1
	for _, v in View.list do
  local box = v.box
  local offset=box.Position-eye
  local dist=offset.Magnitude
  local stride=dist>200 and 6 or dist>90 and 3 or (dist>32 and offset:Dot(workspace.CurrentCamera.CFrame.LookVector)<-12) and 2 or 1
  v.elapsed=(v.elapsed or 0)+dt
  v.frameOffset=v.frameOffset or math.random(0,11)
  if stride>1 and (View.frame+v.frameOffset)%stride~=0 then continue end
  local dt=math.min(.25,v.elapsed)
  v.elapsed=0
  v.base = v.base:Lerp(box.CFrame, stride==1 and smooth or 1-math.exp(-14*dt))
		local base = hurtPose(v,v.base * CFrame.new(0, -v.half, 0),now)
		if v.spec.animal then
			stepAnimal(v, dt, base, parts, frames)
		else
			local frozen = (box:GetAttribute("VoidUntil") or 0) > workspace:GetServerTimeNow()
			if not frozen or not v.clipName then
				v.owed = (v.owed or 0) + dt
			-- Pose and move all parts on the same scheduled frame.
			do
				local name, clip, t = choose(v, now, v.owed)
				posed(v, name, clip, t, now, v.owed)
				v.owed = 0
			end
			end
			Grades.draw(v, base, parts, frames)
			if now > v.groan then
				v.groan = now + math.random(5, 13)
				voice(v, "z_idle")
			end
		end
	end
	for v in dying do
		local age = now - v.stateAt
		if v.spec.animal then
			if age>=.54 then
				Effects.poof(v.base.Position,v.size)
				dying[v]=nil
				v.model:Destroy()
			else
				local turn=math.min(1,age/.4)^1.5*math.pi*.5
				local lift=math.sin(turn)*v.box.Size.X*.46
				local base=hurtPose(v,v.base*CFrame.new(0,lift-v.half,0),now)
				stepAnimal(v,dt,base*CFrame.Angles(0,0,turn),parts,frames)
			end
			continue
		end
		local clip = v.clips.death
		posed(v, "death", clip, math.min(age / clip.len, 1), now, dt)
		local gone = math.clamp((age - clip.len - 0.5) / 0.6, 0, 1)
		Grades.draw(v, hurtPose(v,v.base * CFrame.new(0, -v.half - gone * v.tall * 0.6, 0),now), parts, frames, gone)
		if gone >= 1 then
			dying[v] = nil
			v.model:Destroy()
		end
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

-- The boss worth showing a big health bar for.
function View.boss(from)
	for _, v in View.list do
		if v.spec.boss and (v.box.Position - from).Magnitude < 70 then
			return v
		end
	end
	return nil
end

-- Is tonight's named monster close?
function View.hunted(from)
	for _, v in View.list do
		if v.box:GetAttribute("Hunter") and (v.box.Position - from).Magnitude < 40 then
			return true
		end
	end
	return false
end

function View.start()
	local mobs = workspace:WaitForChild("Mobs")
	mobs.ChildAdded:Connect(add)
	for _, box in mobs:GetChildren() do
		add(box)
	end
	mobs.ChildRemoved:Connect(function(box)
		local v = View.list[box]
		if v then
			v.model:Destroy()
			View.list[box] = nil
		end
	end)
end

return View
