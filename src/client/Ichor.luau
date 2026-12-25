-- What a curse does when it is hit: the struck limb dents and swells, the body rocks away from the shot,
-- and purple ichor flies off in ribbons that splash on the ground. Drawing only; damage is the server's.
local Ichor = {}
local Grades = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("SpecialGrades"))

local DARK, BRIGHT = Color3.fromRGB(74, 18, 104), Color3.fromRGB(150, 48, 186)
local MAX_DROPS, MAX_SPLATS, FAR = 70, 36, 110
local FALL = 58
local GAP = 0.05 -- fast guns share one splash instead of making one per bullet

local folder = Instance.new("Folder")
folder.Name = "Ichor"
folder.Parent = workspace

local ground = RaycastParams.new()
ground.FilterType = Enum.RaycastFilterType.Include
ground.FilterDescendantsInstances = { workspace:WaitForChild("World") }

local function blank(shape)
	local p = Instance.new("Part")
	p.Shape = shape
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.SmoothPlastic
	p.Reflectance = 0.08
	return p
end

-- Parts are reused, so a long fight never piles up instances.
local idleDrops, idleSplats, drops, splats = {}, {}, {}, {}

local function newDrop()
	local d = table.remove(idleDrops)
	if d then
		return d
	end
	local p = blank(Enum.PartType.Ball)
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Parent, b.Parent = p, p
	local ribbon = Instance.new("Trail")
	ribbon.Attachment0, ribbon.Attachment1 = a, b
	ribbon.Color = ColorSequence.new(BRIGHT, DARK)
	ribbon.WidthScale = NumberSequence.new(1, 0)
	ribbon.Transparency = NumberSequence.new(0, 0.35)
	ribbon.FaceCamera, ribbon.LightInfluence, ribbon.Lifetime, ribbon.Enabled = true, 0.7, 0.26, false
	ribbon.Parent = p
	return { part = p, a = a, b = b, ribbon = ribbon }
end

local function retire(d)
	d.ribbon.Enabled = false
	d.ribbon:Clear()
	d.part.Parent = nil
	table.insert(idleDrops, d)
end

local function splat(at, normal, size)
	local s
	if #splats >= MAX_SPLATS then
		s = table.remove(splats, 1)
	else
		s = table.remove(idleSplats) or { part = blank(Enum.PartType.Cylinder) }
	end
	s.size, s.born, s.life = size, os.clock(), 2.6 + math.random()
	s.part.Color = DARK:Lerp(BRIGHT, math.random() * 0.5)
	s.part.CFrame = CFrame.lookAlong(at + normal * (0.03 + math.random() * 0.03), normal, Vector3.xAxis)
		* CFrame.Angles(0, math.pi / 2, 0)
	s.part.Parent = folder
	table.insert(splats, s)
end

local function fling(from, velocity, size)
	if #drops >= MAX_DROPS then
		return
	end
	local d = newDrop()
	d.from, d.velocity, d.size, d.born = from, velocity, size, os.clock()
	d.life, d.last = 0.75 + math.random() * 0.35, from
	d.a.Position, d.b.Position = Vector3.new(0, size * 0.55, 0), Vector3.new(0, -size * 0.55, 0)
	d.part.Size, d.part.Color = Vector3.one * size, DARK:Lerp(BRIGHT, math.random())
	d.part.CFrame = CFrame.new(from)
	d.part.Parent = folder
	d.ribbon:Clear()
	d.ribbon.Enabled = true
	table.insert(drops, d)
end

local function spray(at, away, count, power, size)
	for _ = 1, count do
		local side = Vector3.new(math.random() - 0.5, math.random() * 0.7, math.random() - 0.5)
		fling(at, (away + side * 1.5).Unit * power * (0.55 + math.random() * 0.75) + Vector3.new(0, 7, 0), size * (0.6 + math.random() * 0.8))
	end
end

-- Which limb takes it: mostly the chest and head, sometimes an arm.
local TARGETS = { "Body", "Body", "Body", "Head", "Head", "ArmL1", "ArmR1", "ArmL2", "ArmR2" }

-- How each boss takes it. rock: how far it is thrown back, warp: how much the flesh gives, soft: extra targets it favours.
local NATURE = {
	Mahito = { rock = 0.55, warp = 2.1 }, -- hardly moves, but its body gives like clay
	Jogo = { rock = 1.25, warp = 0.9, soft = "Body" }, -- folds in the middle
	Abomination = { rock = 0.95, warp = 0.7, soft = "Head" }, -- takes it in the head and hunches
	Sukuna = { rock = 0.6, warp = 0.8 },
	ToxicKing = { rock = 0.8, warp = 1.6, soft = "Body" },
	FingerBearer = { rock = 1.3, warp = 1.2, soft = "Head" },
	VoidReaper = { rock = 0.7, warp = 1.1 },
	HiveMother = { rock = 1.15, warp = 1.3, soft = "ArmR1" },
	VoidColossus = { rock = 0.6, warp = 1 },
	Naoya = { rock = 1.4, warp = 1, soft = "Head" }, -- light and fast, thrown the furthest
}

function Ichor.hit(v, damage, from)
	local now = os.clock()
	local at = v.box.Position
	local flat = Vector3.new(at.X - from.X, 0, at.Z - from.Z)
	local away = flat.Magnitude > 0.1 and flat.Unit or Vector3.zAxis
	v.away = away
	v.pain = (v.pain or 0) + damage
	if now - (v.bledAt or 0) < GAP then
		return
	end
	local share = math.clamp(v.pain / math.max(v.box:GetAttribute("Max") or 100, 1), 0, 1)
	local force = math.clamp(math.sqrt(v.pain) / 8, 0.35, 1.5)
	v.bledAt, v.pain, v.force = now, 0, force
	local nature = NATURE[v.kind]
	-- a heavy blow staggers even a boss; light fire only makes it twitch
	v.heavy = share > 0.012
	v.rock = nature and nature.rock or 1
	local bone = v.bones[nature and nature.soft and math.random() < 0.45 and nature.soft or TARGETS[math.random(#TARGETS)]] or v.bones.Body
	if not bone.regrowAt then
		bone.warpAt, bone.warpBy, bone.warpSeed = now, force * (nature and nature.warp or 1) * (v.spec.boss and (v.heavy and 0.95 or 0.6) or 1), math.random() * 6
	end
	if (at - workspace.CurrentCamera.CFrame.Position).Magnitude > FAR then
		return
	end
	local wound = bone.frame and bone.frame.Position or at
	local count = math.clamp(math.floor(2 + force * 3 + share * 6), 2, 9)
	local size = 0.3 + 0.13 * math.sqrt(v.size)
	-- most of it bursts back out of the wound to the sides, where the shooter can see it; the rest goes through
	local side = away:Cross(Vector3.yAxis) * (math.random() < 0.5 and -1 or 1)
	local front = wound - away * v.box.Size.Z * 0.3
	spray(front, side * 0.9 - away * 0.35, math.ceil(count * 0.65), 13 + 8 * force, size)
	spray(wound, away, math.floor(count * 0.35), 16 + 9 * force, size)
end

-- The killing blow: the whole body bursts outward once.
function Ichor.burst(v)
	local at = v.box.Position
	if (at - workspace.CurrentCamera.CFrame.Position).Magnitude > FAR then
		return
	end
	spray(at, (v.away or Vector3.zAxis) * 0.6 + Vector3.yAxis * 0.5, v.spec.boss and 26 or 12, 26, 0.3 + 0.12 * math.sqrt(v.size))
end

-- A boss that loses a phase loses an arm: it bursts, pale bubbles boil out of the stump, and a new one swells through.
local REGROW = 1.55
local boils = {}
function Ichor.regrow(v)
	local side = math.random() < 0.5 and "L" or "R"
	local now, stump = os.clock(), v.bones["Arm" .. side .. "2"]
	if not stump then
		return
	end
	stump.warpAt, stump.regrowAt, stump.late = now, now, 0
	local hand = v.bones["Hand" .. side]
	if hand then
		hand.warpAt, hand.regrowAt, hand.late = now, now, 0.22
	end
	local at = stump.frame and stump.frame.Position or v.box.Position
	if (at - workspace.CurrentCamera.CFrame.Position).Magnitude > FAR then
		return
	end
	spray(at, (stump.frame and stump.frame.RightVector * (side == "L" and -1 or 1) or Vector3.xAxis) + Vector3.yAxis * 0.4, 16, 24, 0.34 + 0.13 * math.sqrt(v.size))
	for i = 1, 9 do
		local p = blank(Enum.PartType.Ball)
		p.Color = i % 3 == 0 and BRIGHT or Color3.fromRGB(206, 190, 208)
		p.Transparency, p.Parent = 1, folder
		table.insert(boils, { p = p, bone = stump, v = v, start = now, born = now + 0.2 + i * 0.06, i = i, size = v.tall * (0.05 + math.random() * 0.045) })
	end
end

local function stepBoils(now)
	for i = #boils, 1, -1 do
		local b = boils[i]
		local t = (now - b.born) / 0.7
		if t >= 1 or not b.v.model or not b.v.model.Parent then
			b.p:Destroy()
			table.remove(boils, i)
		elseif t > 0 and b.bone.frame then
			local s = b.size * math.sin(t * math.pi) * (1 + 0.2 * math.sin(t * 30 + b.i))
			local down = b.v.tall * 0.24 * math.clamp((now - b.start - 0.2) / 1.1, 0, 1) * (b.i / 9)
			b.p.Size = Vector3.one * math.max(s, 0.05)
			b.p.CFrame = b.bone.frame * CFrame.new(math.sin(b.i * 2.4) * b.size * 0.55, -down, math.cos(b.i * 2.4) * b.size * 0.55)
			b.p.Transparency = 0
		end
	end
end

-- The dent: caves in, swells past its own size, wobbles and settles. Returns an offset and a stretch.
local WARP = 0.46
function Ichor.warp(bone, now)
	local at = bone.warpAt
	if not at then
		return nil
	end
	if bone.regrowAt then
		local g = (now - bone.regrowAt - 0.4) / (REGROW - 0.4) - bone.late
		if g >= 1 - bone.late then
			bone.regrowAt, bone.warpAt = nil, nil
			return CFrame.identity, Vector3.one, true
		end
		g = math.clamp(g / (1 - bone.late), 0, 1)
		-- swells past its size, unevenly, before it settles
		local s = g <= 0 and 0.01 or g * g * (3 - 2 * g) + 0.3 * math.sin(g * math.pi) * (1 + 0.35 * math.sin(now * 31))
		return CFrame.identity, Vector3.new(s * (1 + 0.25 * (1 - g)), s, s * (1 + 0.25 * (1 - g))), false
	end
	local t = (now - at) / WARP
	if t >= 1 then
		bone.warpAt = nil
		return CFrame.identity, Vector3.one, true
	end
	local wave = math.exp(-4.2 * t) * math.cos(t * 17) * bone.warpBy
	local twist = wave * 0.24
	local seed = bone.warpSeed
	return CFrame.Angles(twist * math.sin(seed), twist * math.cos(seed), twist * 0.8),
		Vector3.new(1 + 0.24 * wave, 1 - 0.2 * wave, 1 + 0.17 * wave),
		false
end

Grades.warp = Ichor.warp

-- The whole body rocks away from the shot, then swings back.
function Ichor.recoil(v, base, now)
	local t = (now - (v.hitAt or -10)) / 0.42
	if t >= 1 or not v.away then
		return base
	end
	local swing = math.sin(math.pi * math.min(t * 1.6, 1) ^ 0.55) - 0.22 * math.sin(math.pi * math.max(t * 1.6 - 1, 0) / 0.6)
	local lean = swing * 0.2 * (v.force or 0.5) * (v.spec.boss and (v.heavy and 0.8 or 0.3) * (v.rock or 1) or 1)
	local axis = base:VectorToObjectSpace(Vector3.yAxis:Cross(v.away))
	return base * CFrame.fromAxisAngle(axis, lean) + v.away * lean * 1.6
end

function Ichor.step()
	local now = os.clock()
	stepBoils(now)
	for i = #drops, 1, -1 do
		local d = drops[i]
		local t = now - d.born
		local at = d.from + d.velocity * t - Vector3.new(0, FALL / 2 * t * t, 0)
		local path = at - d.last
		local hit = path.Magnitude > 0.01 and workspace:Raycast(d.last, path, ground)
		if hit or t > d.life then
			if hit then
				splat(hit.Position, hit.Normal, d.size * (2.6 + math.random() * 2.4))
			end
			drops[i] = drops[#drops]
			drops[#drops] = nil
			retire(d)
		else
			d.last = at
			d.part.CFrame = CFrame.new(at)
		end
	end
	for i = #splats, 1, -1 do
		local s = splats[i]
		local t = (now - s.born) / s.life
		if t >= 1 then
			s.part.Parent = nil
			table.remove(splats, i)
			table.insert(idleSplats, s)
		else
			local wide = s.size * math.min(0.35 + t * 9, 1)
			s.part.Size = Vector3.new(0.05, wide, wide)
			s.part.Transparency = math.max(t - 0.6, 0) / 0.4
		end
	end
end

return Ichor
