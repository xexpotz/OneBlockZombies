-- Zombies and animals. The server only moves simple hit boxes; players' screens draw the bodies.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local C = require(Shared.Config)
local Rules = require(Shared.Rules)
local Rig = require(Shared.CurseRig)
local World = require(script.Parent.World)
local Moves = require(script.Parent.Moves)
local B = C.Block

local Mobs = { list = {}, onKill = nil :: any, onHitPlayer = nil :: any, onBang = nil :: any, night = 1 }
Moves.Mobs = Mobs
local folder = Instance.new("Folder")
folder.Name = "Mobs"
folder.Parent = workspace
Mobs.folder = folder

local field, nextOf, cellOf = {}, {}, {}
local DIRS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
local FAR = 90

local function feet(x, y, z)
	return Vector3.new(x * B, C.BaseY + y * B - B / 2, z * B)
end

local function alive(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then
		return root, hum
	end
	return nil
end

-- The cell someone's feet are in, dropped to the floor under them.
local function floorCell(p, drop)
	local x, y, z = World.cellAt(p)
	for dy = 1, -(drop or 5), -1 do
		if World.solid(x, y + dy - 1, z) and not World.solid(x, y + dy, z) then
			return x, y + dy, z
		end
	end
	return nil
end
Mobs.floorCell = floorCell

local function openCost(x, y, z)
	local cost = 0
	for dy = 0, 1 do
		local c = World.get(x, y + dy, z)
		if c and not c.thin then
			if c.fixed or c.home or c.loot then
				return nil
			end
			cost += 8
		end
	end
	return cost
end

-- Distances from every reachable cell to the nearest player, so each zombie just walks downhill.
local function rebuild()
	field, nextOf, cellOf = {}, {}, {}
	local buckets = {}
	for d = 0, FAR + 40 do
		buckets[d] = {}
	end
	for _, player in Players:GetPlayers() do
		local root = alive(player)
		if root then
			local x, y, z = floorCell(root.Position - Vector3.new(0, 1, 0))
			if x then
				local k = World.key(x, y, z)
				field[k], cellOf[k] = 0, { x, y, z }
				table.insert(buckets[0], k)
			end
		end
	end
	for d = 0, FAR do
		local bucket = buckets[d]
		local i = 1
		while bucket[i] do
			local k = bucket[i]
			i += 1
			if field[k] == d then
				local c = cellOf[k]
				for _, dir in DIRS do
					local x, z = c[1] + dir[1], c[3] + dir[2]
					-- a zombie may climb up to 4 blocks or drop up to 3
					for y = c[2] - 4, c[2] + 3 do
						-- going up it needs a clear shaft where it stands, coming down one above where it lands:
						-- without this, curses walk straight through roofs
						local room = World.solid(x, y - 1, z)
							and (
								y < c[2] and World.shaft(x, z, y + 2, c[2] + 1)
								or y >= c[2] and World.shaft(c[1], c[3], c[2] + 2, y + 1)
							)
						if room then
							local cost = openCost(x, y, z)
							if cost then
								local climb = math.max(c[2] - y, 0)
								local total = d + 1 + cost + climb * 3
								local mk = World.key(x, y, z)
								if total <= FAR and total < (field[mk] or math.huge) then
									field[mk], nextOf[mk], cellOf[mk] = total, c, { x, y, z }
									table.insert(buckets[total], mk)
								end
							end
						end
					end
				end
			end
		end
	end
end
Mobs.rebuild = rebuild

local function setState(mob, state)
	if mob.state ~= state then
		mob.state, mob.stateAt = state, os.clock()
		mob.box:SetAttribute("State", state)
	end
end

-- A boss shows itself before it can be hurt.
function Mobs.intro(mob)
	mob.met = true
	mob.immune = os.clock() + C.IntroTime
	mob.nextMove = os.clock() + C.IntroTime + 1
	setState(mob, "intro")
	Moves.fx({ "intro", mob.pos, mob.spec.title, mob.spec.aura })
end

function Mobs.spawn(kind, x, y, z, opts)
	opts = opts or {}
	local spec = C.Mobs[kind]
	local size = spec.size
	local box = Instance.new("Part")
	box.Name = kind
	box.Anchored, box.CanCollide, box.CanTouch, box.CanQuery = true, false, false, true
	box.Transparency = 1
	box.Size = spec.animal and (kind == "Chicken" and Vector3.new(1.55,2.85,2.2) or kind == "Pig" and Vector3.new(2.1,3.26,4.69) or Vector3.new(2.2,4.14,4.68)) * size or Rig[kind].box
	box.CollisionGroup = "Curses"
	local hp = spec.animal and spec.hp or Rules.mobHealth(spec.hp, Mobs.night, math.max(#Players:GetPlayers(), 1))
	hp = math.floor(hp * (opts.tough or 1))
	local mob = {
		kind = kind,
		spec = spec,
		box = box,
		hp = hp,
		max = hp,
		cell = { x, y, z },
		pos = feet(x, y, z),
		yaw = math.random() * 6.28,
		state = spec.animal and "idle" or "rise",
		stateAt = os.clock(),
		guard = opts.guard,
		born = os.clock(),
		nextHit = 0,
		nextThink = 0,
		knock = Vector3.zero,
		vy = 0,
		phase = spec.boss and 1 or nil,
		sink = 0,
		quest = opts.quest,
	}
	box:SetAttribute("Kind", kind)
	box:SetAttribute("Hunter", opts.hunter)
	box:SetAttribute("Hp", hp)
	box:SetAttribute("Max", hp)
	box:SetAttribute("State", mob.state)
	if spec.boss then
		box:SetAttribute("Phase", 1)
	end
	box.CFrame = CFrame.new(mob.pos + Vector3.new(0, box.Size.Y / 2 - (mob.state == "rise" and box.Size.Y + 1 or 0), 0))
	box.Parent = folder
	Mobs.list[box] = mob
	return mob
end

function Mobs.remove(mob, killer)
	if not Mobs.list[mob.box] then
		return
	end
	Mobs.list[mob.box] = nil
	mob.box:SetAttribute("State", "dead")
	mob.box.CanQuery = false
	Moves.stop(mob)
	mob.box.CanQuery = false
	task.delay(0.6, mob.box.Destroy, mob.box)
	if Mobs.onKill then
		Mobs.onKill(mob, killer)
	end
end

function Mobs.damage(mob, amount, player, push)
	if not Mobs.list[mob.box] then
		return 0
	end
	local now = os.clock()
	mob.awake = true
	if now < (mob.immune or 0) then
		return 0
	end
	-- armoured shells shrug off bullets, except while the mouth is open for a bite
	if mob.spec.armor then
		local open = mob.act and (mob.act.id == "bite" or mob.act.id == "devour")
		amount *= open and 1.3 or 1 - mob.spec.armor
	end
	mob.hp -= amount
	mob.lastHit = player or mob.lastHit
	-- players' screens rock the body away from here
	local shooter = player and alive(player)
	if shooter then
		mob.box:SetAttribute("HitFrom", shooter.Position)
	end
	mob.box:SetAttribute("Hp", math.max(mob.hp, 0))
	if push and not mob.spec.boss and mob.state ~= "rise" then
		mob.knock += push / mob.spec.size
	end
	if mob.hp <= 0 then
		Mobs.remove(mob, mob.lastHit)
		return amount
	end
	if mob.spec.boss then
		local at = C.PhaseAt[mob.phase]
		if at and mob.hp <= mob.max * at then
			mob.phase += 1
			mob.box:SetAttribute("Phase", mob.phase)
			Moves.stop(mob)
			mob.cools, mob.nextMove = {}, now + 2
			mob.ult = mob.ult or mob.phase == #C.PhaseAt + 1
			mob.immune = now + 1.7
			mob.state = "" -- so the roar plays even mid-roar
			setState(mob, "roar")
			Moves.fx({ "shake", mob.pos, 1 })
			Moves.fx({ "wave", mob.pos, 26, 0.7, mob.spec.aura, 0 })
		end
	elseif mob.state ~= "rise" and not mob.spec.animal then
		-- a big chunk of health at once knocks it off balance
		if now - (mob.hurtAt or 0) > C.Stagger.window then
			mob.hurtAt, mob.hurtSum = now, 0
		end
		mob.hurtSum += amount
		if mob.hurtSum >= mob.max * C.Stagger.share and now >= (mob.nextStagger or 0) then
			mob.nextStagger = now + C.Stagger.cool
			if not (mob.act and mob.act.landed) then
				Moves.stop(mob)
				setState(mob, "stagger")
			end
		end
	end
	return amount
end

-- Where a zombie may claw its way up.
function Mobs.spawnCell()
	local good, close = {}, {}
	for k, d in field do
		local c = cellOf[k]
		if d >= 5 and d <= 24 and World.standable(c[1], c[2], c[3]) and not World.lit(c[1], c[2], c[3]) then
			table.insert(good, c)
		elseif d >= 1 and d <= 24 and World.standable(c[1], c[2], c[3]) then
			table.insert(close, c)
		end
	end
	if #good > 0 then
		return good[math.random(#good)]
	elseif #close > 0 then
		return close[math.random(#close)]
	end
	-- nothing but a single block: come up right beside the player
	for _, c in cellOf do
		return c
	end
	return nil
end

function Mobs.count()
	local n = 0
	for _, m in Mobs.list do
		if not m.spec.animal and not m.guard then
			n += 1
		end
	end
	return n
end

function Mobs.clear(keepGuards)
	for _, mob in Mobs.list do
		if not (keepGuards and (mob.guard or mob.spec.animal)) then
			Mobs.remove(mob)
		end
	end
	Moves.clearPools()
end

local function nearestPlayer(mob)
	local best, bestD, bestHum, who
	for _, player in Players:GetPlayers() do
		local root, hum = alive(player)
		if root then
			local d = (root.Position - Vector3.new(0, 3, 0) - mob.pos).Magnitude
			if not bestD or d < bestD then
				best, bestD, bestHum, who = root, d, hum, player
			end
		end
	end
	return best, bestD, bestHum, who
end

Mobs.nearest = nearestPlayer

local function face(mob, dir)
	if dir.X ~= 0 or dir.Z ~= 0 then
		mob.yaw = math.atan2(-dir.X, -dir.Z)
	end
end

local function walkTo(mob, target, speed, dt)
	local flat = Vector3.new(target.X - mob.pos.X, 0, target.Z - mob.pos.Z)
	local climbing = target.Y - mob.pos.Y
	if climbing > 0.3 then
		-- climb first, then step over the edge
		face(mob, flat)
		mob.pos += Vector3.new(0, math.min(climbing, 9 * dt), 0)
		return false
	end
	local step = speed * dt
	if flat.Magnitude > 0.05 then
		face(mob, flat)
		mob.pos += flat.Unit * math.min(step, flat.Magnitude)
	end
	if flat.Magnitude <= step + 0.4 then
		mob.pos = Vector3.new(mob.pos.X, math.max(target.Y, mob.pos.Y - 26 * dt), mob.pos.Z)
		return mob.pos.Y <= target.Y + 0.1
	end
	return false
end

local function stepAnimal(mob, dt, now)
	if now >= mob.nextThink then
		mob.nextThink = now + math.random(2, 5)
		local d = DIRS[math.random(4)]
		local x, y, z = mob.cell[1] + d[1], mob.cell[2], mob.cell[3] + d[2]
		if World.standable(x, y, z) then
			mob.goal = { x, y, z }
		end
	end
	if mob.goal then
		setState(mob, "walk")
		if walkTo(mob, feet(mob.goal[1], mob.goal[2], mob.goal[3]), mob.spec.speed, dt) then
			mob.cell, mob.goal = mob.goal, nil
		end
	else
		setState(mob, "idle")
	end
end

-- No way to the player: come as near as the ground allows instead of standing still.
local function creep(mob, root)
	local c, best = mob.cell, nil
	local bestD = Vector3.new(root.Position.X - mob.pos.X, 0, root.Position.Z - mob.pos.Z).Magnitude - 1
	for _, d in DIRS do
		for y = c[2] + 1, c[2] - 1, -1 do
			if World.standable(c[1] + d[1], y, c[3] + d[2]) then
				local at = feet(c[1] + d[1], y, c[3] + d[2])
				local gap = Vector3.new(root.Position.X - at.X, 0, root.Position.Z - at.Z).Magnitude
				if gap < bestD then
					best, bestD = { c[1] + d[1], y, c[3] + d[2] }, gap
				end
				break
			end
		end
	end
	return best
end

-- Far from its prey a curse runs, close up it slows a little so you can still dodge.
local function huntSpeed(mob, dist)
	local H, spec = C.Hunt, mob.spec
	if dist then
		mob.rush = dist > (mob.rush and H.near or H.far)
	end
	local base = spec.speed * (mob.phase and 1 + 0.15 * (mob.phase - 1) or 1)
	local top = math.max(spec.speed >= H.quick and H.quickTop or H.top, spec.speed)
	local speed = math.min(base * (mob.rush and H.rush or H.pace), top)
	if os.clock() < (mob.slowUntil or 0) then
		speed *= mob.slowBy -- a hero's cold or sunlight (Mobs.slow)
	end
	if speed ~= mob.pace then
		mob.pace = speed
		mob.box:SetAttribute("Pace", speed) -- so the legs keep up on players' screens
	end
	return speed
end

-- Zombies queue up instead of standing inside each other.
local function crowded(mob)
	for _, other in Mobs.list do
		if other ~= mob and other.born < mob.born and not other.spec.animal and other.state ~= "rise" then
			local gap = other.pos - mob.pos
			if gap.Magnitude < 1.7 * (mob.spec.size + other.spec.size) then
				return true
			end
		end
	end
	return false
end

-- by: what is left of its speed, 0 to 1. Bosses shrug off most of it.
function Mobs.slow(mob, by, seconds)
	mob.slowBy = mob.spec.boss and 1 - (1 - by) * 0.35 or by
	mob.slowUntil = os.clock() + seconds
end

function Mobs.freeze(mob,seconds)
 Moves.stop(mob)
 mob.frozenUntil=math.max(mob.frozenUntil or 0,os.clock()+seconds)
 mob.knock=Vector3.zero
 setState(mob,"stagger")
end

-- Can it touch this player, or is a block in the way? A clear line from its chest or head will do.
local function reaches(mob, root)
	local tall = mob.box.Size.Y
	return World.open(mob.pos + Vector3.new(0, tall * 0.5, 0), root)
		or World.open(mob.pos + Vector3.new(0, tall * 0.85, 0), root)
end

local function stepZombie(mob, dt, now)
	local spec = mob.spec
	if mob.state == "rise" then
		if now - mob.stateAt > 1.5 then
			if spec.boss and not mob.guard then
				Mobs.intro(mob)
			else
				setState(mob, "walk")
			end
		end
		return
	end
	if now<(mob.frozenUntil or 0) then return end
	if mob.state == "intro" or mob.state == "roar" or mob.state == "stagger" then
		local time = mob.state == "intro" and C.IntroTime or mob.state == "roar" and 1.7 or C.Stagger.time
		if now - mob.stateAt < time then
			return
		end
		setState(mob, "idle")
	end
	if mob.ult and not mob.act then
		mob.ult = false -- once per fight: nil would let it come again
		Moves.ultimate(mob, now)
		setState(mob, "act")
		return
	end
	if mob.act then
		Moves.step(mob, dt, now)
		return
	end
	local root, dist, hum, who = nearestPlayer(mob)
	if mob.guard and not mob.awake then
		if dist and dist < C.Hunt.wake then
			mob.awake = true
		else
			setState(mob, "idle")
			return
		end
	end
	if spec.boss and not mob.met then
		Mobs.intro(mob)
		return
	end
	local speed = huntSpeed(mob, dist)
	if root and dist < 60 and Moves.try(mob, root, dist, now, reaches(mob, root)) then
		setState(mob, "act")
		return
	end
	-- stop with the face at arm's length, so a wide body never fills the player's screen
	local stand = mob.box.Size.Z / 2 + 3.8
	local reach = math.max(3.6 + spec.size * 1.6, stand + 0.8)
	local close = root and dist < reach + 1.5 and math.abs(root.Position.Y - 3 - mob.pos.Y) < 5 + spec.size
	if close and reaches(mob, root) then
		face(mob, root.Position - mob.pos)
		if dist < reach and now >= mob.nextHit then
			mob.nextHit = now + C.Hunt.hit
			setState(mob, "attack")
			task.delay(0.38, function()
				if Mobs.list[mob.box] and os.clock()>=(mob.frozenUntil or 0) and hum.Health > 0 then
					local gap = (root.Position - Vector3.new(0, 3, 0) - mob.pos).Magnitude
					if gap < reach + 1.2 and reaches(mob, root) then
						Mobs.onHitPlayer(who, spec.dmg, mob)
					end
				end
			end)
			return
		elseif dist < math.max(stand, reach * 0.75) then
			return
		end
	end
	if mob.state == "attack" and now - mob.stateAt < 0.6 then
		return
	end
	local k = World.key(mob.cell[1], mob.cell[2], mob.cell[3])
	local target = nextOf[k]
	if not target then
		if field[k] == 0 and root and dist < 9 then
			walkTo(mob, Vector3.new(root.Position.X, mob.pos.Y, root.Position.Z), speed, dt)
			setState(mob, "walk")
			return
		end
		local s = mob.stalk
		if not s or not World.standable(s[1], s[2], s[3]) then
			s = root and creep(mob, root)
			mob.stalk = s
		end
		if s then
			setState(mob, "walk")
			if walkTo(mob, feet(s[1], s[2], s[3]), speed, dt) then
				mob.cell, mob.stalk = s, nil
			end
		else
			setState(mob, "idle")
			if root then
				face(mob, root.Position - mob.pos)
			end
		end
		return
	end
	mob.stalk = nil
	-- something built in the way: tear it down
	for dy = 0, 1 do
		local c = World.get(target[1], target[2] + dy, target[3])
		if c and not c.thin and not c.fixed and not c.home and not c.loot then
			face(mob, feet(target[1], target[2], target[3]) - mob.pos)
			if now >= mob.nextHit then
				mob.nextHit = now + 0.9
				setState(mob, "idle")
				setState(mob, "attack")
				Mobs.onBang(c.part.Position)
				if World.hurt(c, spec.dmg / 9) then
					World.remove(c)
				end
			end
			return
		end
	end
	setState(mob, "walk")
	if crowded(mob) then
		speed *= 0.4
	end
	local from = mob.pos
	if walkTo(mob, feet(target[1], target[2], target[3]), speed, dt) then
		mob.cell = target
		-- spend the rest of the step on the next cell, or it loses speed at every block
		local on = nextOf[World.key(target[1], target[2], target[3])]
		local left = dt - (mob.pos - from).Magnitude / speed
		if on and left > 0 and on[2] == target[2] and World.standable(on[1], on[2], on[3]) then
			walkTo(mob, feet(on[1], on[2], on[3]), speed, left)
		end
	end
end

-- Shove everything near a player who just came back.
function Mobs.blast(at, radius)
	for _, mob in Mobs.list do
		local gap = mob.pos - at
		if not mob.spec.animal and gap.Magnitude < radius then
			local flat = Vector3.new(gap.X, 0, gap.Z)
			Mobs.damage(mob, mob.spec.boss and 0 or 60, nil, (flat.Magnitude > 0.1 and flat.Unit or Vector3.xAxis) * 34)
		end
	end
end

-- Bodies push apart, and nobody stands inside a player, so a crowd rings you instead of piling up.
local function shove(mob, dt)
	if mob.act or mob.state == "rise" or mob.state == "fall" or (mob.guard and not mob.awake) then
		return
	end
	local push = Vector3.zero
	local function away(from, room, share)
		local gap = Vector3.new(mob.pos.X - from.X, 0, mob.pos.Z - from.Z)
		local dist = gap.Magnitude
		if dist < room and math.abs(mob.pos.Y - from.Y) < 6 then
			local dir = dist > 0.05 and gap.Unit or Vector3.new(math.cos(mob.born), 0, math.sin(mob.born))
			push += dir * (room - dist) * share
		end
	end
	local half = mob.box.Size.X / 2
	for _, player in Players:GetPlayers() do
		local root = alive(player)
		if root then
			away(root.Position - Vector3.new(0, 3, 0), mob.box.Size.Z / 2 + 3.5, 1)
		end
	end
	for _, other in Mobs.list do
		if other ~= mob and not other.spec.animal and other.state ~= "rise" and other.state ~= "fall" then
			away(other.pos, (half + other.box.Size.X / 2) * 0.75, 0.5)
		end
	end
	local size = push.Magnitude
	if size < 0.05 then
		return
	end
	local to = mob.pos + push.Unit * math.min(size, 10 * dt)
	local x, _, z = World.cellAt(to)
	local y = mob.cell[2]
	if World.standable(x, y, z) and math.abs(mob.pos.Y - feet(x, y, z).Y) < 0.5 then
		mob.pos, mob.cell = to, { x, y, z }
	end
end

local lastField = 0
function Mobs.step(dt)
	local now = os.clock()
	if now - lastField > C.Hunt.track then
		lastField = now
		rebuild()
	end
	local parts, frames = {}, {}
	Moves.stepPools(now)
	for box, mob in Mobs.list do
		if mob.state == "fall" then
			mob.vy -= 90 * dt
			mob.pos += (mob.knock * 0.4 + Vector3.new(0, mob.vy, 0)) * dt
			if mob.pos.Y < C.VoidY then
				Mobs.remove(mob, mob.lastHit)
			end
		elseif mob.knock.Magnitude > 2 and not mob.act then
			mob.pos += mob.knock * dt
			mob.knock *= math.max(1 - 7 * dt, 0)
			local x, y, z = floorCell(mob.pos + Vector3.new(0, 2, 0), 3)
			if x then
				mob.cell = { x, y, z }
			else
				setState(mob, "fall")
			end
		else
			mob.knock = Vector3.zero
			-- the floor was dug out from under it
			if mob.state ~= "rise" and not mob.act and not World.solid(mob.cell[1], mob.cell[2] - 1, mob.cell[3]) then
				local x, y, z = floorCell(mob.pos + Vector3.new(0, 2, 0), 4)
				if x then
					mob.cell = { x, y, z }
				else
					setState(mob, "fall")
				end
			elseif mob.spec.animal then
				stepAnimal(mob, dt, now)
			else
				stepZombie(mob, dt, now)
			end
		end
		if Mobs.list[box] then
			if not mob.spec.animal then
				shove(mob, dt)
			end
			local sink = mob.sink
			if mob.state == "rise" then
				sink = (box.Size.Y + 1) * (1 - math.clamp((now - mob.stateAt) / 1.5, 0, 1))
			end
			table.insert(parts, box)
			table.insert(
				frames,
				CFrame.new(mob.pos + Vector3.new(0, box.Size.Y / 2 - sink, 0)) * CFrame.Angles(0, mob.yaw, 0)
			)
		end
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

return Mobs
