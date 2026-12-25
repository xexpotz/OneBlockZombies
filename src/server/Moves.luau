-- Special attacks. Each one warns first (an "fx" message draws it on the floor), then lands.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local C = require(Shared.Config)
local World = require(script.Parent.World)
local Moves = { fx = nil :: any, hit = nil :: any, slow = nil :: any, push = nil :: any, shelter = nil :: any, Mobs = nil :: any }

local pools = {}
local WARN = { 255, 70, 60 }
local ICE = { 120, 225, 255 }
local TOXIC = { 130, 230, 70 }
local VOID = { 170, 110, 255 }

local function eachPlayer(at, radius, fn)
	for _, player in Players:GetPlayers() do
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if hum and root and hum.Health > 0 then
			local gap = root.Position - Vector3.new(0, 3, 0) - at
			-- a solid block between you and the blast is cover
			if
				Vector3.new(gap.X, 0, gap.Z).Magnitude <= radius
				and math.abs(gap.Y) < 7
				and World.open(at + Vector3.new(0, 2, 0), root)
			then
				fn(player, root, gap)
			end
		end
	end
end

local function floorAt(p)
	local x, y, z = Moves.Mobs.floorCell(p + Vector3.new(0, 2, 0), 6)
	if x then
		return Vector3.new(p.X, C.BaseY + y * C.Block - C.Block / 2, p.Z), { x, y, z }
	end
	return p, nil
end

local function strike(mob, at, radius, m)
	local n = 0
	eachPlayer(at, radius, function(player, root, gap)
		n += 1
		Moves.hit(player, mob.spec.dmg * m.dmg, mob)
		if m.slow then
			Moves.slow(player, m.slow)
		end
		if m.push then
			local flat = Vector3.new(gap.X, 0, gap.Z)
			Moves.push(player, (flat.Magnitude > 0.2 and flat.Unit or Vector3.zAxis) * m.push + Vector3.new(0, 14, 0))
		end
		return root
	end)
	return n
end

local function pool(kind, at, radius, mob)
	local p = C.Pools[kind]
	local floor, cell = floorAt(at)
	if not cell then
		return
	end
	table.insert(
		pools,
		{ at = floor, r = radius, till = os.clock() + p.time, spec = p, mob = mob, next = os.clock() + 0.5 }
	)
	Moves.fx({ "pool", floor, radius, p.time, p.color })
end

local function summon(mob, kind, count)
	local made = 0
	local Mobs = Moves.Mobs
	for try = 1, 12 do
		if made >= count or Mobs.count() >= C.MaxZombies then
			break
		end
		local a = try * 2.4
		local r = 1 + math.ceil(mob.spec.size)
		local x = mob.cell[1] + math.round(math.cos(a) * r)
		local z = mob.cell[3] + math.round(math.sin(a) * r)
		if World.standable(x, mob.cell[2], z) then
			Mobs.spawn(kind, x, mob.cell[2], z)
			made += 1
		end
	end
end

local function flat(v)
	local f = Vector3.new(v.X, 0, v.Z)
	return f.Magnitude > 0.05 and f.Unit or Vector3.zAxis
end

-- Throw something from the mob to a spot. It lands there whether or not the player moved.
local function lob(mob, to, m, color, delay)
	local from = mob.pos + Vector3.new(0, mob.box.Size.Y * 0.6, 0)
	Moves.fx({ "ring", to, m.radius, delay + m.flight, color })
	task.delay(delay, function()
		Moves.fx({ "ball", from, to, m.flight, color, m.radius * 0.35 })
		task.wait(m.flight)
		strike(mob, to, m.radius, m)
		Moves.fx({ "boom", to, m.radius, color })
		if m.pool then
			pool(m.pool, to, m.radius, mob)
		end
	end)
end

-- begin(mob, act, m, target) runs once; land runs when the warning ends; step runs every tick after that
-- until it returns true.
local Acts = {}
Moves.Acts = Acts

Acts.slam = {
	begin = function(mob, _, m)
		Moves.fx({ "ring", mob.pos, m.radius, m.wind, WARN })
	end,
	land = function(mob, _, m)
		strike(mob, mob.pos, m.radius, m)
		Moves.fx({ "boom", mob.pos, m.radius, m.pool and C.Pools[m.pool].color or { 190, 170, 140 } })
		if m.pool then
			pool(m.pool, mob.pos, m.radius * 0.8, mob)
		end
	end,
}
Acts.emberslam = Acts.slam

-- Rings that roll outward: jump over them or keep your distance.
Acts.quake = {
	begin = function(mob, _, m)
		Moves.fx({ "ring", mob.pos, m.radius / m.rings, m.wind, WARN })
	end,
	land = function(mob, act)
		act.wave = 0
		act.origin = mob.pos
	end,
	step = function(mob, act, m, since)
		local want = math.min(math.floor(since / 0.4) + 1, m.rings)
		while act.wave < want do
			act.wave += 1
			local inner, outer = m.radius / m.rings * (act.wave - 1), m.radius / m.rings * act.wave
			Moves.fx({ "wave", act.origin, outer, 0.4, { 255, 150, 70 }, inner })
			eachPlayer(act.origin, outer, function(player, _, gap)
				if Vector3.new(gap.X, 0, gap.Z).Magnitude >= inner and gap.Y < 1.6 then
					Moves.hit(player, mob.spec.dmg * m.dmg, mob)
				end
			end)
		end
		return since > 0.4 * m.rings
	end,
}

Acts.charge = {
	begin = function(mob, act, m, target)
		act.dir = flat(target - mob.pos)
		Moves.fx({ "line", mob.pos, act.dir, m.speed * m.time, 2.6 * mob.spec.size, m.wind, WARN })
	end,
	land = function(_, act)
		act.done = {}
	end,
	step = function(mob, act, m, since, dt)
		local ahead = mob.pos + act.dir * (m.speed * dt + 0.5)
		local x, y, z = Moves.Mobs.floorCell(ahead + Vector3.new(0, 2, 0), 1)
		-- stops at walls and at the edge of the ground
		if not x or math.abs(C.BaseY + y * C.Block - C.Block / 2 - mob.pos.Y) > 1 then
			Moves.fx({ "boom", mob.pos, 4, { 190, 170, 140 } })
			return true
		end
		mob.cell = { x, y, z }
		mob.pos += act.dir * m.speed * dt
		eachPlayer(mob.pos, 2.2 + 1.5 * mob.spec.size, function(player)
			if not act.done[player] then
				act.done[player] = true
				Moves.hit(player, mob.spec.dmg * m.dmg, mob)
				Moves.push(player, act.dir * 45 + Vector3.new(0, 22, 0))
			end
		end)
		return since > m.time
	end,
}

Acts.scream = {
	begin = function(mob, _, m)
		Moves.fx({ "ring", mob.pos, m.radius, m.wind, { 235, 230, 215 } })
	end,
	land = function(mob, _, m)
		strike(mob, mob.pos, m.radius, m)
		for i = 0, 2 do
			Moves.fx({ "wave", mob.pos + Vector3.new(0, i * 1.5, 0), m.radius, 0.45, { 240, 235, 220 }, 0 })
		end
	end,
}

Acts.call = {
	begin = function(mob, _, m)
		Moves.fx({ "wave", mob.pos, 20, m.wind, { 255, 90, 90 }, 0 })
	end,
	land = function(mob, _, m)
		summon(mob, m.kind or "Walker", m.count + (mob.phase and mob.phase - 1 or 0))
	end,
}
Acts.brood = Acts.call

Acts.heal = {
	when = function(mob, m)
		for _, o in Moves.Mobs.list do
			if o ~= mob and not o.spec.animal and not o.spec.boss and o.hp < o.max * 0.7 then
				if (o.pos - mob.pos).Magnitude < m.radius then
					return true
				end
			end
		end
		return false
	end,
	begin = function(mob, _, m)
		Moves.fx({ "ring", mob.pos, m.radius, m.wind, { 110, 255, 170 } })
	end,
	land = function(mob, _, m)
		for _, o in Moves.Mobs.list do
			if not o.spec.animal and not o.spec.boss and (o.pos - mob.pos).Magnitude < m.radius then
				o.hp = math.min(o.hp + o.max * m.amount, o.max)
				o.box:SetAttribute("Hp", o.hp)
			end
		end
		Moves.fx({ "wave", mob.pos, m.radius, 0.5, { 110, 255, 170 }, 0 })
	end,
}

-- Drags everyone in, then bursts. Run outward to escape.
Acts.pull = {
	begin = function(mob, _, m)
		Moves.fx({ "wave", mob.pos, 0, m.wind, VOID, m.radius })
		Moves.fx({ "ring", mob.pos, m.blast, m.wind, VOID })
	end,
	during = function(mob, _, m, dt)
		eachPlayer(mob.pos, m.radius, function(player, _, gap)
			if gap.Magnitude > 5 then
				Moves.push(player, -flat(gap) * 60 * dt, true)
			end
		end)
	end,
	land = function(mob, _, m)
		strike(mob, mob.pos, m.blast, m)
		Moves.fx({ "boom", mob.pos, m.blast, VOID })
	end,
}

Acts.spit = {
	begin = function(mob, act, m, target)
		act.to = floorAt(target)
		lob(mob, act.to, m, m.slow and { 255, 235, 110 } or TOXIC, m.wind)
	end,
}
Acts.bigspit, Acts.shockspit = Acts.spit, Acts.spit

Acts.barrage = {
	begin = function(mob, _, m, target)
		for i = 1, m.shots do
			local a, r = i * 2.4, i == 1 and 0 or 3.5 + i * 1.1
			lob(mob, (floorAt(target + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r))), m, TOXIC, m.wind + i * 0.16)
		end
	end,
	step = function(_, _, m, since)
		return since > m.shots * 0.16
	end,
}

Acts.leap = {
	begin = function(mob, act, m, target)
		local to, cell = floorAt(target)
		if not cell or not World.standable(cell[1], cell[2], cell[3]) then
			return false
		end
		act.from, act.to, act.cell = mob.pos, to, cell
		Moves.fx({ "ring", to, m.radius * math.max(mob.spec.size, 1) ^ 0.5, m.wind + m.flight, WARN })
		return true
	end,
	step = function(mob, act, m, since)
		local a = math.min(since / m.flight, 1)
		mob.pos = act.from:Lerp(act.to, a) + Vector3.new(0, math.sin(a * math.pi) * (5 + 2 * mob.spec.size), 0)
		if a >= 1 then
			mob.pos, mob.cell = act.to, act.cell
			strike(mob, act.to, m.radius * math.max(mob.spec.size, 1) ^ 0.5, m)
			Moves.fx({ "boom", act.to, m.radius, { 190, 170, 140 } })
			return true
		end
		return false
	end,
}

Acts.pounce, Acts.skitter = Acts.leap, Acts.leap

Acts.fuse = {
	begin = function(mob, _, m)
		Moves.fx({ "ring", mob.pos, m.radius, m.wind, { 255, 170, 40 } })
	end,
	land = function(mob, _, m)
		strike(mob, mob.pos, m.radius, m)
		Moves.fx({ "boom", mob.pos, m.radius, { 255, 170, 40 } })
		Moves.Mobs.remove(mob)
	end,
}

Acts.burrow = {
	begin = function(mob)
		Moves.fx({ "boom", mob.pos, 3, { 120, 90, 60 } })
	end,
	during = function(mob, _, m, dt)
		mob.sink = math.min((mob.sink or 0) + mob.box.Size.Y * 1.3 / m.wind * dt, mob.box.Size.Y * 1.3)
	end,
	land = function(mob, act, m)
		mob.box.CanQuery = false
		local root = Moves.Mobs.nearest(mob)
		local to, cell
		if root then
			to, cell = floorAt(root.Position - Vector3.new(0, 3, 0))
		end
		if cell and World.standable(cell[1], cell[2], cell[3]) then
			act.to, act.cell = to, cell
			Moves.fx({ "ring", to, m.radius, m.under, WARN })
		end
	end,
	step = function(mob, act, m, since)
		if since < m.under then
			return false
		end
		if not act.up then
			act.up = true
			mob.box.CanQuery = true
			if act.cell then
				mob.pos, mob.cell = act.to, act.cell
				strike(mob, act.to, m.radius, m)
			end
			Moves.fx({ "boom", mob.pos, m.radius, { 120, 90, 60 } })
		end
		mob.sink = mob.box.Size.Y * 1.3 * math.max(1 - (since - m.under) / 0.3, 0)
		return since > m.under + 0.35
	end,
	stop = function(mob)
		mob.sink = 0
		mob.box.CanQuery = true
	end,
}

Acts.bite = {
	begin = function(mob, act, m, target)
		act.dir = flat(target - mob.pos)
		Moves.fx({ "line", mob.pos, act.dir, m.lunge + m.radius, m.radius * 1.5, m.wind, WARN })
	end,
	land = function(mob, act, m)
		-- lunge only as far as there is ground
		for _ = 1, m.lunge do
			local _, gap = Moves.Mobs.nearest(mob)
			if gap and gap < mob.box.Size.Z / 2 + 2.5 then
				break -- jaws reach the player, no need to run through them
			end
			local x, y, z = Moves.Mobs.floorCell(mob.pos + act.dir + Vector3.new(0, 2, 0), 1)
			if not x or math.abs(C.BaseY + y * C.Block - C.Block / 2 - mob.pos.Y) > 1 then
				break
			end
			mob.pos += act.dir
			mob.cell = { x, y, z }
		end
		local n = strike(mob, mob.pos + act.dir * 2.5, m.radius, m)
		if n > 0 and m.drain then
			mob.hp = math.min(mob.hp + mob.max * m.drain, mob.max)
			mob.box:SetAttribute("Hp", mob.hp)
		end
		Moves.fx({ "boom", mob.pos + act.dir * 3, 3, { 230, 60, 80 } })
	end,
}
Acts.devour, Acts.claw = Acts.bite, Acts.bite

Acts.frost = {
	begin = function(_, act, m, target)
		act.to = floorAt(target)
		Moves.fx({ "ring", act.to, m.radius, m.wind, ICE })
	end,
	land = function(mob, act, m)
		strike(mob, act.to, m.radius, m)
		Moves.fx({ "ice", act.to, m.radius, ICE })
		pool(m.pool, act.to, m.radius, mob)
	end,
}

Acts.nova = {
	begin = function(mob, _, m)
		Moves.fx({ "ring", mob.pos, m.radius, m.wind, ICE })
	end,
	land = function(mob, _, m)
		strike(mob, mob.pos, m.radius, m)
		Moves.fx({ "ice", mob.pos, m.radius, ICE })
		Moves.fx({ "wave", mob.pos, m.radius, 0.4, ICE, 0 })
	end,
}

-- Vanishes and comes back behind you.
Acts.reap = {
	begin = function(mob, act, m, target)
		Moves.fx({ "boom", mob.pos, 5, ICE })
		local root = Moves.Mobs.nearest(mob)
		local spots = root and { -root.CFrame.LookVector * 7, root.CFrame.RightVector * 7, Vector3.zero } or {}
		for _, off in spots do
			local to, cell = floorAt(target + off)
			if cell and World.standable(cell[1], cell[2], cell[3]) then
				mob.pos, mob.cell = to, cell
				break
			end
		end
		act.jump = true
		Moves.fx({ "ring", mob.pos, m.radius, m.wind, ICE })
	end,
	land = function(mob, _, m)
		strike(mob, mob.pos, m.radius, m)
		Moves.fx({ "ice", mob.pos, m.radius, ICE })
	end,
}

require(script.Parent.Arts).install(Moves)

-- What still makes sense with a wall in between. The rest waits until the way is clear.
local THROUGH = { burrow = true, call = true, brood = true, heal = true, reap = true }

-- Try to start one of the mob's moves. Returns true if it did.
function Moves.try(mob, root, dist, now, clear)
	if now < (mob.nextMove or 0) then
		return false
	end
	local list = mob.spec.phases and mob.spec.phases[mob.phase] or mob.spec.moves
	if #list == 0 then
		return false
	end
	local start = math.random(#list)
	-- a boss draws from a shuffled bag: you see every attack, never in an order you can learn
	local order = list
	if mob.spec.boss then
		if not mob.bag or #mob.bag == 0 or mob.bagPhase ~= mob.phase then
			mob.bag, mob.bagPhase = table.clone(list), mob.phase
			Random.new():Shuffle(mob.bag)
		end
		order, start = table.clone(mob.bag), 1
		for _, id in list do -- nothing in the bag fits right now: anything else may
			table.insert(order, id)
		end
	end
	for i = 0, #order - 1 do
		local id = order[(start + i - 1) % #order + 1]
		local m, a = C.Moves[id], Acts[id]
		mob.cools = mob.cools or {}
		if
			now >= (mob.cools[id] or 0)
			and (id ~= mob.lastAct or #list == 1) -- never the same art twice in a row
			and (clear or THROUGH[id])
			and dist >= m.near
			and dist <= m.far + mob.spec.size
			and (not a.when or a.when(mob, m))
		then
			local act = { id = id, at = now }
			local target = root.Position - Vector3.new(0, 3, 0)
			if a.begin(mob, act, m, target) ~= false then
				local rush = mob.phase and 1 - 0.12 * (mob.phase - 1) or 1
				mob.cools[id] = now + m.cool * rush
				mob.nextMove = now + m.wind + (m.time or 0) + (mob.spec.boss and (1 + math.random() * 2.2) * rush or C.Hunt.rest)
				mob.nextHit = math.max(mob.nextHit, now + m.wind + 1)
				mob.act, mob.lastAct = act, id
				local drawn = mob.bag and table.find(mob.bag, id)
				if drawn then
					table.remove(mob.bag, drawn)
				end
				mob.box:SetAttribute("Wind", act.wind) -- before Act, so the body keeps time with this swing
				mob.serial = (mob.serial or 0) + 1
				mob.box:SetAttribute("Act", id .. "#" .. mob.serial)
				local gap = target - mob.pos
				if gap.X ~= 0 or gap.Z ~= 0 then
					mob.yaw = math.atan2(-gap.X, -gap.Z)
				end
				return true
			end
		end
	end
	return false
end

-- The boss's one ultimate, started by Mobs when its last phase begins.
function Moves.ultimate(mob, now)
	local m, act = C.Moves.ultimate, { id = "ultimate", at = now }
	mob.act, mob.lastAct = act, "ultimate"
	mob.nextMove = now + m.wind + m.time + 1.5
	mob.nextHit = mob.nextMove
	mob.serial = (mob.serial or 0) + 1
	mob.box:SetAttribute("Wind", nil)
	mob.box:SetAttribute("Act", "ultimate#" .. mob.serial)
	Acts.ultimate.begin(mob, act, m)
end

function Moves.stop(mob)
	local act = mob.act
	mob.act = nil
	if act and Acts[act.id].stop then
		Acts[act.id].stop(mob)
	end
end

-- Runs the current move. Returns true while it is busy.
function Moves.step(mob, dt, now)
	local act = mob.act
	local a, m = Acts[act.id], C.Moves[act.id]
	local since = now - act.at - (act.wind or m.wind)
	if since < 0 then
		if a.during then
			a.during(mob, act, m, dt)
		end
		return true
	end
	if not act.landed then
		act.landed = true
		if a.land then
			a.land(mob, act, m)
		end
		if not Moves.Mobs.list[mob.box] then
			return true
		end
	end
	local done = since > 0.45
	if a.step then
		done = a.step(mob, act, m, since, dt)
	end
	if done then
		if mob.spec.boss then -- always a moment to shoot back
			mob.nextMove = math.max(mob.nextMove, now + 0.7 + math.random() * 0.9)
		end
		Moves.stop(mob)
	end
	return true
end

function Moves.stepPools(now)
	for i = #pools, 1, -1 do
		local p = pools[i]
		if now > p.till then
			table.remove(pools, i)
		elseif now >= p.next then
			p.next = now + 0.5
			eachPlayer(p.at, p.r, function(player, _, gap)
				if gap.Y < 2.5 then
					Moves.hit(player, p.spec.dmg, p.mob)
					if p.spec.slow then
						Moves.slow(player, p.spec.slow)
					end
				end
			end)
		end
	end
end

function Moves.clearPools()
	table.clear(pools)
end

return Moves
