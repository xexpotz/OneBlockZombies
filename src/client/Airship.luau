-- The Drifter: a patched-up copper airship that brings supply crates.
-- The server only places the crate; this flies the ship and winches the crate down from its attributes.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local C = require(Shared:WaitForChild("Config"))
local Look = require(Shared:WaitForChild("Look"))
local M = Enum.Material
local T = C.Airship
local Airship = {}

local TEAL, CREAM, COPPER, WOOD, DARK = "2f6f6b", "e6d8b4", "b56a35", "7a4a2a", "2a2622"
local function cyl(d, len, x, y, z, color, mat, tag)
	return { d, d, len, x, y, z, color, mat, shape = "cyl", tag = tag }
end

-- The nose points along -Z, the deck is near y = 0.
local PARTS = {}
do
	local function add(p)
		table.insert(PARTS, p)
	end
	-- balloon: rings of canvas that swell and taper, with copper hoops between them
	local rings = { 4, 8, 11, 13, 14, 14, 13, 11, 8.5, 6, 3.6 }
	for i, d in rings do
		local z = -20 + (i - 1) * 4
		add(cyl(d, 4.05, 0, 14, z, i % 3 == 0 and CREAM or TEAL, M.Fabric))
		if i > 1 then
			add(cyl(math.min(d, rings[i - 1]) + 0.7, 0.45, 0, 14, z - 2, COPPER, M.Metal))
		end
	end
	add(cyl(2, 2, 0, 14, -22.8, COPPER, M.Metal))
	-- sewn-on patches
	add({ 0.5, 3, 3.4, 6.9, 14.5, -3, "c98d4a", M.Fabric, rot = { 12, 0, 0 } })
	add({ 0.5, 2.4, 2.6, -6.9, 13.4, 1, CREAM, M.Fabric, rot = { -9, 0, 0 } })
	add({ 3, 0.5, 2.6, 1, 20.9, -1, "c98d4a", M.Fabric, rot = { 0, 14, 0 } })
	-- tail fins
	add({ 0.5, 7, 6, 0, 18, 18, COPPER, M.Fabric, rot = { -18, 0, 0 } })
	add({ 0.5, 5, 5, 0, 10, 18, COPPER, M.Fabric, rot = { 18, 0, 0 } })
	add({ 13, 0.5, 5, 0, 14, 18, COPPER, M.Fabric })
	-- gondola: a little wooden boat
	add({ 6, 1, 15, 0, 0, 0, WOOD, M.WoodPlanks })
	add({ 4.4, 1, 13, 0, -1, 0, "5c361d", M.WoodPlanks })
	add({ 0.5, 1.8, 15, 3, 1.2, 0, WOOD, M.WoodPlanks })
	add({ 0.5, 1.8, 15, -3, 1.2, 0, WOOD, M.WoodPlanks })
	add({ 6, 1.8, 0.5, 0, 1.2, 7.4, WOOD, M.WoodPlanks })
	add({ 6, 2.4, 0.6, 0, 1.4, -7.5, COPPER, M.Metal })
	add({ 3.4, 1.6, 3, 0, 1, -8.6, WOOD, M.WoodPlanks })
	add({ 6.5, 0.35, 15.6, 0, 2.2, 0, COPPER, M.Metal })
	-- wheelhouse
	add({ 4.2, 3.4, 4, 0, 3.6, 4.6, "8f5a33", M.WoodPlanks })
	add({ 4.8, 0.5, 4.8, 0, 5.5, 4.6, COPPER, M.Metal })
	add({ 3, 1.3, 4.1, 0, 4.1, 4.6, "ffdf94", M.Neon })
	add({ 4.3, 1.3, 2.6, 0, 4.1, 4.6, "ffdf94", M.Neon })
	-- rigging
	for _, z in { -6, 0, 6 } do
		for _, x in { -2.9, 2.9 } do
			add({ 0.18, 7, 0.18, x, 5.4, z, DARK, M.Fabric, rot = { 0, 0, x > 0 and -8 or 8 } })
		end
	end
	-- winch under the floor, lanterns
	add(cyl(1.4, 2.2, 0, -2, 0, DARK, M.Metal))
	add({ 0.9, 1.2, 0.9, 0, 0.6, -10.6, "ffc145", M.Neon, { 40, 2, "ffc97a" } })
	add({ 0.9, 1.2, 0.9, 0, 3.4, 8.2, "ffc145", M.Neon, { 26, 1.5, "ffc97a" } })
	-- engines
	for _, x in { -6.2, 6.2 } do
		add({ 3.4, 0.4, 1, x * 0.72, 1.6, 2, DARK, M.Metal })
		add(cyl(2, 4, x, 1.6, 2, COPPER, M.Metal))
		add(cyl(2.3, 0.5, x, 1.6, 0.4, DARK, M.Metal))
		add({ 6.4, 0.7, 0.25, x, 1.6, 4.3, "d9c08a", M.Wood, tag = "Prop" })
		add({ 0.7, 6.4, 0.25, x, 1.6, 4.3, "d9c08a", M.Wood, tag = "Prop" })
		add(cyl(0.9, 0.7, x, 1.6, 4.4, DARK, M.Metal))
	end
end

local HOVER = 30 -- studs between the deck and the landing spot
local flights = {}

local function build()
	local model = Instance.new("Model")
	model.Name = "Airship"
	local props = {}
	for _, p in PARTS do
		local part = Look.part(p)
		part.CFrame = Look.offset(p)
		part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
		part.Parent = model
		if p.tag == "Prop" then
			table.insert(props, { part = part, hub = CFrame.new(p[4], p[5], p[6]) })
		end
	end
	model.WorldPivot = CFrame.new()
	return model, props
end
Airship.build = build

local function smooth(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- Yellow signal smoke once it is down, so it can be found from far away, and a puff of dust as it lands.
local function signal(crate, landing)
	if not crate.Parent then
		return
	end
	local spot = Instance.new("Attachment")
	spot.Position = Vector3.new(0, 2.4, 0)
	spot.Parent = crate
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(Color3.fromHex("ffb400"), Color3.fromHex("ff7a00"))
	smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 3.2) })
	smoke.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.1, 0.25),
		NumberSequenceKeypoint.new(1, 1),
	})
	smoke.Lifetime, smoke.Rate = NumberRange.new(2.5, 3.5), 7
	smoke.Speed, smoke.SpreadAngle = NumberRange.new(4, 5.5), Vector2.new(6, 6)
	smoke.Rotation, smoke.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-25, 25)
	smoke.LightInfluence = 1
	smoke.Parent = spot
	if landing then
		local ground = Instance.new("Attachment")
		ground.Position = Vector3.new(0, -1.4, 0)
		ground.Parent = crate
		local dust = smoke:Clone()
		dust.Color = ColorSequence.new(Color3.fromHex("d8c6a4"))
		dust.Lifetime, dust.Rate = NumberRange.new(0.5, 0.9), 0
		dust.Speed, dust.SpreadAngle = NumberRange.new(7, 11), Vector2.new(180, 8)
		dust.EmissionDirection, dust.Drag = Enum.NormalId.Front, 4
		dust.Parent = ground
		dust:Emit(22)
	end
end

local function watch(crate)
	if crate.Name ~= "Supply" or not crate:GetAttribute("Born") then
		return
	end
	local age = workspace:GetServerTimeNow() - crate:GetAttribute("Born")
	task.delay(math.max(T.land - age, 0), signal, crate, age < T.land)
	if age > T.gone then
		return
	end
	local model, props = build()
	local rope = Look.part({ 0.2, 1, 0.2, 0, 0, 0, DARK, M.Fabric })
	rope.CanCollide, rope.CanQuery, rope.CanTouch, rope.CastShadow = false, false, false, false
	rope.Parent = model
	table.insert(flights, {
		crate = crate,
		land = crate:GetAttribute("Land"),
		born = crate:GetAttribute("Born"),
		yaw = crate:GetAttribute("Yaw"),
		model = model,
		props = props,
		rope = rope,
	})
end

-- Where the ship is t seconds after it was called: glide in high, sink to a hover, then climb away.
function Airship.pose(land, yaw, t)
	local way = CFrame.Angles(0, yaw, 0)
	local near = smooth(t / T.arrive)
	local off = math.max(t - T.leave, 0)
	local ahead = -300 * (1 - near) + 2.6 * off * off
	local up = HOVER + 60 * (1 - smooth((t / T.arrive - 0.35) / 0.65)) + 0.5 * off * off
	local sway = math.sin(t * 1.1)
	local pitch = math.rad(-4 * (1 - near) + math.min(off, 5) * 1.2)
	return CFrame.new(land + Vector3.new(0, up + sway * 0.7, 0))
		* way
		* CFrame.new(0, 0, -ahead)
		* CFrame.Angles(pitch, 0, sway * 0.025)
end

function Airship.step()
	local now = workspace:GetServerTimeNow()
	for i = #flights, 1, -1 do
		local f = flights[i]
		local t = now - f.born
		if t > T.gone then
			f.model:Destroy()
			table.remove(flights, i)
		else
			local ship = Airship.pose(f.land, f.yaw, t)
			f.model:PivotTo(ship)
			f.model.Parent = workspace
			for k, p in f.props do
				p.part.CFrame = ship * p.hub * CFrame.Angles(0, 0, t * 16 + k)
			end
			-- the crate hangs under the winch, then rides the rope down
			local hook = (ship * CFrame.new(0, -2.6, 0)).Position
			local hang = hook - Vector3.new(0, 3.5, 0)
			local down = smooth((t - T.arrive) / (T.land - T.arrive))
			local at = hang:Lerp(f.land, down)
			if t < T.land and f.crate.Parent then
				Look.move(f.crate, CFrame.new(at) * CFrame.Angles(0, f.yaw * (1 - down), 0))
			end
			-- after the drop the empty rope is reeled back in
			local reel = smooth((t - T.land) / (T.leave - T.land))
			local low = (at + Vector3.new(0, 2.4, 0)):Lerp(hook - Vector3.new(0, 0.5, 0), reel)
			local gap = hook - low
			f.rope.Size = Vector3.new(0.2, math.max(gap.Magnitude, 0.1), 0.2)
			f.rope.CFrame = CFrame.lookAt(low + gap / 2, hook, Vector3.xAxis) * CFrame.Angles(math.pi / 2, 0, 0)
		end
	end
end

function Airship.start(world)
	world.ChildAdded:Connect(watch)
	for _, p in world:GetChildren() do
		watch(p)
	end
end

return Airship
