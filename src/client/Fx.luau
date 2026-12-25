-- Attack warnings and effects. The server says what and where; this only draws.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Sound = require(script.Parent:WaitForChild("Sound"))
require(Shared:WaitForChild("Config"))
local Fx = {}

local folder = Instance.new("Folder")
folder.Name = "Fx"
folder.Parent = workspace
local live = {}
local shake = 0

local function rgb(c)
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function part(shape, size, cf, color, see, material)
	local p = Instance.new("Part")
	p.Shape = shape
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = material or Enum.Material.Neon
	p.Size, p.CFrame, p.Color, p.Transparency = size, cf, color, see
	p.Parent = folder
	return p
end

-- run(alpha) every frame for some seconds, then clean up.
local function animate(time, parts, run)
	table.insert(live, { at = os.clock(), time = math.max(time, 0.01), parts = parts, run = run })
end

local UP = CFrame.Angles(0, 0, math.rad(90))
local function disc(at, radius, height, color, see)
	return part(Enum.PartType.Cylinder, Vector3.new(height, radius * 2, radius * 2), CFrame.new(at) * UP, color, see)
end

local Draw = {}

function Draw.ring(t)
	local at, radius, wind, color = t[2] + Vector3.new(0, 0.12, 0), t[3], t[4], rgb(t[5])
	local edge = disc(at, radius, 0.08, color, 0.72)
	local fill = disc(at + Vector3.new(0, 0.06, 0), 0.2, 0.08, color, 0.45)
	animate(wind, { edge, fill }, function(a)
		fill.Size = Vector3.new(0.08, radius * 2 * a, radius * 2 * a)
		edge.Transparency = 0.72 - 0.2 * math.abs(math.sin(a * 14))
	end)
end

function Draw.line(t)
	local dir, len, width, wind, color = t[3], t[4], t[5], t[6], rgb(t[7])
	local base = CFrame.lookAlong(t[2] + Vector3.new(0, 0.12, 0), dir)
	local edge =
		part(Enum.PartType.Block, Vector3.new(width, 0.08, len), base * CFrame.new(0, 0, -len / 2), color, 0.72)
	local fill = part(Enum.PartType.Block, Vector3.new(width, 0.08, 0.1), base, color, 0.45)
	animate(wind, { edge, fill }, function(a)
		fill.Size = Vector3.new(width, 0.1, math.max(len * a, 0.1))
		fill.CFrame = base * CFrame.new(0, 0.05, -len * a / 2)
	end)
end

function Draw.wave(t)
	local at, radius, time, color, from = t[2] + Vector3.new(0, 0.6, 0), t[3], t[4], rgb(t[5]), t[6] or 0
	local rim = {}
	local n = 28
	for i = 1, n do
		rim[i] = part(Enum.PartType.Block, Vector3.new(1, 1.1, 0.35), CFrame.new(at), color, 0.2)
	end
	animate(time, rim, function(a)
		local r = from + (radius - from) * a
		for i, p in rim do
			local turn = i / n * math.pi * 2
			p.Size = Vector3.new(math.max(r * 2 * math.pi / n, 0.3), 1.1 * (1 - a * 0.6), 0.35)
			p.CFrame = CFrame.new(at) * CFrame.Angles(0, turn, 0) * CFrame.new(0, 0, -r)
			p.Transparency = 0.2 + 0.8 * a * a
		end
	end)
end

function Draw.boom(t)
	local at, radius, color = t[2], t[3], rgb(t[4])
	local bits, way = {}, {}
	for i = 1, math.clamp(math.floor(radius * 2), 6, 18) do
		local s = 0.4 + math.random() * 0.7
		bits[i] = part(Enum.PartType.Block, Vector3.one * s, CFrame.new(at), color, 0, Enum.Material.SmoothPlastic)
		local a = math.random() * 6.28
		way[i] =
			Vector3.new(math.cos(a) * radius * (0.4 + math.random() * 0.6), 5 + math.random() * 5, math.sin(a) * radius)
	end
	animate(0.55, bits, function(a)
		for i, p in bits do
			local w = way[i]
			p.CFrame = CFrame.new(at + Vector3.new(w.X * a, w.Y * a * (1.4 - 1.5 * a), w.Z * a))
				* CFrame.Angles(a * 7, i, a * 5)
			p.Transparency = a * a
		end
	end)
	Draw.wave({ "wave", at, radius, 0.3, t[4], radius * 0.3 })
	Fx.jolt(at, radius / 14)
	Sound.play("bang", at, math.min(0.8 + radius * 0.05, 1.8), 0.6)
end

function Draw.ball(t)
	local from, to, time, color, size = t[2], t[3], t[4], rgb(t[5]), t[6]
	local ball = part(Enum.PartType.Ball, Vector3.one * size, CFrame.new(from), color, 0.05)
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness, glow.Parent = color, 12, 1.5, ball
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(0, size * 0.4, 0), Vector3.new(0, -size * 0.4, 0)
	a0.Parent, a1.Parent = ball, ball
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1, trail.Lifetime, trail.LightEmission = a0, a1, 0.3, 0.6
	trail.Color, trail.Transparency = ColorSequence.new(color), NumberSequence.new(0.3, 1)
	trail.Parent = ball
	local high = 6 + (to - from).Magnitude * 0.18
	animate(time, { ball }, function(a)
		ball.CFrame = CFrame.new(from:Lerp(to, a) + Vector3.new(0, math.sin(a * math.pi) * high, 0))
	end)
	Sound.play("break_rot", from, 1.2, 0.8)
end

function Draw.pool(t)
	local at, radius, time, color = t[2] + Vector3.new(0, 0.1, 0), t[3], t[4], rgb(t[5])
	local base = disc(at, radius, 0.14, color, 0.35)
	base.Material = Enum.Material.Glass
	local bubbles = { base }
	for i = 1, 6 do
		bubbles[i + 1] = part(Enum.PartType.Ball, Vector3.one * 0.5, CFrame.new(at), color, 0.1)
	end
	animate(time, bubbles, function(a)
		local grow = math.min(a * 10, 1) * math.min((1 - a) * 6, 1)
		base.Size = Vector3.new(0.14, radius * 2 * grow, radius * 2 * grow)
		for i = 1, 6 do
			local beat = (a * time * 1.1 + i / 6) % 1
			local turn = i * 2.4 + math.floor(a * time * 1.1 + i / 6)
			local p = bubbles[i + 1]
			p.Size = Vector3.one * 0.7 * math.sin(beat * math.pi) * grow + Vector3.one * 0.05
			p.CFrame = CFrame.new(
				at + Vector3.new(math.cos(turn), 0, math.sin(turn)) * radius * 0.65 + Vector3.new(0, beat * 0.8, 0)
			)
		end
	end)
end

-- spikes of ice punch up and sink away
function Draw.ice(t)
	local at, radius, color = t[2], t[3], rgb(t[4])
	local spikes, home = {}, {}
	for i = 1, math.clamp(math.floor(radius * 2.4), 8, 26) do
		local a, r = i * 2.4, radius * math.sqrt(i / (radius * 2.4 + 1)) * 0.95
		local tall = 1.6 + math.random() * 2.6
		home[i] = CFrame.new(at + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r))
			* CFrame.Angles(math.rad(math.random(-18, 18)), a, math.rad(math.random(-18, 18)))
		local p = part(Enum.PartType.Wedge, Vector3.new(0.7, tall, 0.9), home[i], color, 0.25, Enum.Material.Ice)
		spikes[i] = p
	end
	animate(1.1, spikes, function(a)
		local up = a < 0.12 and a / 0.12 or a > 0.7 and (1 - a) / 0.3 or 1
		for i, p in spikes do
			p.CFrame = home[i] * CFrame.new(0, p.Size.Y * (up - 0.55), 0)
		end
	end)
	Fx.jolt(at, 0.4)
	Sound.play("shatter", at, 1.2, 1.7)
end

function Draw.shake(t)
	Fx.jolt(t[2], t[3])
	Sound.play("z_idle", t[2], 3, 0.6)
end

function Draw.intro(t)
	Fx.jolt(t[2], 0.9)
	Draw.wave({ "wave", t[2], 30, 1.1, t[4], 0 })
	Sound.play("z_death", t[2], 4, 0.45)
	Fx.quietUntil=os.clock()+require(Shared.Config).IntroTime
end

function Fx.jolt(at, power)
	local d = (workspace.CurrentCamera.CFrame.Position - at).Magnitude
	shake = math.max(shake, math.clamp(power * (1 - d / 60), 0, 1))
end

require(script.Parent:WaitForChild("ArtFx")).install(Draw, part, animate, rgb, Fx, Sound)

local BossScene = require(script.Parent:WaitForChild("BossScene"))
local Kits=require(Shared.Config).Midnight
local V,CF,A=Vector3.new,CFrame.new,CFrame.Angles
local Y,white=Vector3.yAxis,Color3.new(1,1,1)
local tau=math.pi*2
local function build(list,c,ball)
 local p=part(ball and Enum.PartType.Ball or Enum.PartType.Block,V(.1,.1,.1),CF(),c,1)
 list[#list+1]=p
 return p
end
local function paint(p,frame,x,y,z,a)
 p.Size=V(x,y,z)
 p.CFrame=frame
 p.Transparency=math.clamp(a,0,1)
end
local function ray(p,a,b,w,h,alpha)
 if (a-b).Magnitude<.01 then p.Transparency=1 return end
 paint(p,CFrame.lookAt((a+b)/2,b),w,h,(a-b).Magnitude,alpha)
end
local function radial(a) return V(math.cos(a),0,math.sin(a)) end
local function distant(p) return (workspace.CurrentCamera.CFrame.Position-p).Magnitude>150 end
local BossFx=require(script.Parent:WaitForChild("BossFx"))
BossFx.install(Draw, animate, Fx, Sound)
local function interior(t,kit)
 local origin,box,wind,kind=t[2],t[5],t[6],t[9]
 if not box or distant(origin) then return end
 local c=rgb(kit[1])
 local list={}
 -- the scenery stands around the middle of the fight, so neither you nor the boss is ever inside it
 local me=game:GetService("Players").LocalPlayer.Character
 local gap=((me and me:GetPivot().Position or workspace.CurrentCamera.CFrame.Position)-origin)*V(.5,0,.5)
 if gap.Magnitude>24 then gap=gap.Unit*24 end
 local stage=origin+gap
 local total=wind+t[7]
 local walls={}
 local set,place=BossFx.place(kind,c)
 if set then list[#list+1]=set end
 for i=1,32 do
  walls[i]=build(list,c:Lerp(Color3.new(.01,.01,.03),.86))

 end
 local seal={}
 for i=1,24 do seal[i]=build(list,c) end
 local water=kind=="ToxicKing" and build(list,c)
 local sky=kit[2] and build(list,c:Lerp(Color3.fromRGB(4,4,12),.93))
 local abyss=kit[2] and build(list,c:Lerp(Color3.fromRGB(7,4,18),.85))
 local trigger=false

 animate(total,list,function(u)
  local age=u*total
  if not box.Parent or (box:GetAttribute("Hp") or 1)<=0 or box:GetAttribute("State")=="stagger" then
   return true
  end
  local open=math.clamp((age-wind*.55)/1.15,0,1)*math.clamp((total-age)/.7,0,1)
  local face=CF(origin)*A(0,t[8],0)
  local height=box.Size.Y
  local size=height*(.17+.065*math.sin(age*2)+open*1.8)
  for i,p in seal do
   local angle=i*tau/24+age
   paint(p,face*CF(0,height*.58,-height*.34)*A(0,0,angle)*CF(size,0,0),.08,size*.24,.08,.12+open)
  end
  if open>0 and not trigger then trigger=true Sound.play("bang",origin,2,.45) end
  if sky then
   paint(sky,CF(stage+Y*52),120,.4,120,1-open)
   paint(abyss,CF(stage-Y*12),120,.4,120,1-open)
  end
  if place then place(stage,open,age) end
  if water then paint(water,CF(stage-Y*(2-2*open)),104,.14,104,.99-.35*open) end
  for i,p in walls do
   local theta=i*tau/32
   local cf=CF(stage)*A(0,theta,0)
   local height2=kit[2] and 96 or 22+9*math.sin(i*5)
   paint(p,cf*CF(0,height2*(open-.65),-57),11.7,height2,1,1-open*(kit[2] and 1 or .54))
  end
 end)
end
function Draw.ultimate(t)
 Fx.quietUntil=os.clock()+t[6]+t[7]
 BossScene.play(t)
 if t[9] and Kits[t[9]] then interior(t,Kits[t[9]]) return end
	Draw.gather({ "gather", t[2] + Vector3.new(0, 4, 0), 14, t[6], "cut" })
	-- spires climb out of the ground around it and stand until the ultimate is spent
	local color, spires, home = rgb(t[4]), {}, {}
	for i = 1, 14 do
		local a, r = i / 14 * math.pi * 2, 24 + i % 3 * 5
		local tall = 14 + i % 4 * 7
		home[i] = CFrame.new(t[2] + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)) * CFrame.Angles(math.sin(a) * 0.14, a, 0)
		spires[i] = part(Enum.PartType.Block, Vector3.new(1.6, tall, 1.6), home[i], i % 2 == 0 and color or Color3.fromRGB(26, 22, 34), 0.1, i % 2 == 0 and Enum.Material.Neon or Enum.Material.Slate)
	end
	local total = t[6] + t[7]
	animate(total, spires, function(a)
		local s = a * total
		for i, p in spires do
			local up = math.clamp((s - 1.6 - i * 0.09) / 0.5, 0, 1) * math.clamp((total - s) / 0.7, 0, 1)
			p.CFrame = home[i] * CFrame.new(0, p.Size.Y * (up - 0.55), 0)
		end
	end)
	Sound.play("z_death", t[2], 4, 0.4)
end

function Fx.play(t)
	Draw[t[1]](t)
end

function Fx.step(dt, camera)
	local now = os.clock()
	for i = #live, 1, -1 do
		local e = live[i]
		local a = math.min((now - e.at) / e.time, 1)
		local cancelled=e.run(a)
		if a >= 1 or cancelled==true then
			for _, p in e.parts do
				p:Destroy()
			end
			table.remove(live, i)
		end
	end
	if shake > 0.01 then
		local s = shake * 0.02
		camera.CFrame *= CFrame.Angles((math.random() - 0.5) * s, (math.random() - 0.5) * s, (math.random() - 0.5) * s)
		shake *= math.exp(-5 * dt)
	end
	BossScene.step(camera)
end

return Fx
