-- What Sukuna's, Yuta's and Megumi's original powers do. The numbers are in Shared.HeroKits.
-- Each move gets c, made in HeroPowers: who casts it, where, and c.go to make it happen.
local Kits = require(game.ReplicatedStorage.Shared.HeroKits)
local Mobs = require(script.Parent.Mobs)
local World = require(script.Parent.World)
local More = { moves = {} }

local function here(c)
	return c.data[c.player] == c.d and c.parts(c.player) == c.char and c.player:GetAttribute("HeroLook") == c.id
end
local function near(c, at, radius)
	local list = {}
	for _, mob in Mobs.list do
		if c.canHit(mob) and (c.middle(mob) - at).Magnitude <= radius + mob.box.Size.X * 0.3 then
			table.insert(list, mob)
		end
	end
	table.sort(list, function(a, b)
		return (a.pos - at).Magnitude < (b.pos - at).Magnitude
	end)
	return list
end
local function boxes(list)
	local out = {}
	for _, mob in list do
		table.insert(out, mob.box)
	end
	return out
end
-- hurts them all and tells the caster's crosshair how it went
local function hurt(c, list, amount, push)
	local best
	for _, mob in list do
		if c.canHit(mob) and Mobs.damage(mob, amount, c.player, push and push(mob)) > 0 then
			best = (best == "kill" or not Mobs.list[mob.box]) and "kill" or "body"
		end
	end
	c.tell(best)
end
local function outward(from, power)
	return function(mob)
		local flat = Vector3.new(mob.pos.X - from.X, 0, mob.pos.Z - from.Z)
		return (flat.Magnitude > 0.01 and flat.Unit or Vector3.xAxis) * power
	end
end
-- the ground (or zombie) you look at
local function aimed(c, range)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.World, Mobs.folder }
	local hit = workspace:Raycast(c.head, c.dir * range, params)
	local at = hit and hit.Position or c.head + c.dir * range
	local floor = workspace:Raycast(at + Vector3.new(0, 1, 0) - c.dir * 0.3, Vector3.new(0, -30, 0), c.solid)
	return floor and floor.Position
end
-- you and everyone in a run with you who stands close enough
local function team(c, radius)
	local list = {}
	for other, d in c.data do
		local char, root, hum = c.parts(other)
		if root and not d.falling and (root.Position - c.root.Position).Magnitude <= radius then
			table.insert(list, { player = other, d = d, char = char, hum = hum })
		end
	end
	return list
end
local function chars(list)
	local out = {}
	for _, t in list do
		table.insert(out, t.char)
	end
	return out
end
local function heal(list, amount)
	for _, t in list do
		if t.hum.Health > 0 then
			t.hum.Health = math.min(t.hum.MaxHealth, t.hum.Health + amount)
		end
	end
end

------------------------------------------------------------------ Sukuna

More.moves.Sukuna = {
	function(c)
		c.go(c.root.Position, c.root.Position, 0.5)
		task.wait(c.m.wind)
		if here(c) then
			local at = c.root.Position
			hurt(c, near(c, at, c.m.radius), c.m.damage, outward(at, c.m.push))
		end
	end,
	function(c)
		c.go(c.root.Position, c.root.Position, 0.3)
		for _ = 1, math.floor(c.m.duration / c.m.beat) do
			task.wait(c.m.beat)
			if not here(c) then
				return
			end
			hurt(c, near(c, c.root.Position, c.m.radius), c.m.damage)
		end
	end,
	function(c)
		c.d.rage, c.d.rageUntil = 0, os.clock() + c.m.duration
		c.go(c.root.Position, c.root.Position, 0.3)
	end,
	function(c)
		local list = near(c, c.root.Position, c.m.radius)
		while #list > c.m.most do
			table.remove(list)
		end
		if #list == 0 then
			return c.say("No zombies in reach")
		end
		local busy = c.m.wind + #list * c.m.beat + 0.5
		c.d.shield = math.max(c.d.shield or 0, os.clock() + busy)
		c.go(c.root.Position, c.root.Position, busy, boxes(list))
		task.wait(c.m.wind)
		for _, mob in list do
			if not here(c) then
				return
			end
			hurt(c, { mob }, c.m.damage)
			task.wait(c.m.beat)
		end
		task.wait(0.25)
		if here(c) then
			local at = c.root.Position
			hurt(c, near(c, at, c.m.blastRadius), c.m.blast, outward(at, 50))
		end
	end,
}

------------------------------------------------------------------ Yuta

More.moves.Yuta = {
	function(c)
		local at = aimed(c, c.m.range)
		if not at then
			return c.say("Aim at the ground")
		end
		c.go(c.head, at, 0.4)
		task.wait(c.m.wind)
		if here(c) then
			local list = near(c, at + Vector3.new(0, 2, 0), c.m.radius)
			for _, mob in list do
				Mobs.slow(mob, c.m.slow, c.m.slowTime)
			end
			hurt(c, list, c.m.damage)
		end
	end,
	function(c)
		local list, need = team(c, c.m.radius), false
		for _, t in list do
			need = need or t.hum.Health < t.hum.MaxHealth - 0.5
		end
		if not need then
			return c.say("Everyone is at full health")
		end
		heal(list, c.m.heal)
		c.go(c.root.Position, c.root.Position, 0.4, nil, chars(list))
	end,
	function(c)
		local list = team(c, c.m.radius)
		for _, t in list do
			t.d.shield = math.max(t.d.shield or 0, os.clock() + c.m.duration)
		end
		c.go(c.root.Position, c.root.Position, 0.4, nil, chars(list))
	end,
	function(c)
		c.go(c.root.Position, c.root.Position, 0.6)
		task.wait(c.m.wind)
		for _ = 1, c.m.beats do
			if not here(c) then
				return
			end
			local list = near(c, c.root.Position, c.m.radius)
			for _, mob in list do
				Mobs.slow(mob, c.m.slow, c.m.slowTime)
			end
			hurt(c, list, c.m.damage)
			heal(team(c, c.m.radius), c.m.heal)
			task.wait(c.m.beat)
		end
	end,
}

------------------------------------------------------------------ Megumi

local function chill(c, mob, seconds, boss)
	if Mobs.list[mob.box] and mob.state ~= "roar" and mob.state ~= "intro" then
		Mobs.freeze(mob, mob.spec.boss and boss or seconds)
	end
end

More.moves.Megumi = {
	function(c)
		local flat = Vector3.new(c.dir.X, 0, c.dir.Z)
		if flat.Magnitude < 0.05 then
			return c.say("Aim ahead of you")
		end
		flat = flat.Unit
		local from = c.root.Position
		local wall = workspace:Raycast(from, flat * c.m.range, c.solid)
		local far = wall and wall.Distance or c.m.range
		local to = from + flat * far
		c.go(from, to, 0.45)
		task.wait(c.m.wind)
		-- the row runs outward, so near zombies are hit first
		local done = {}
		for step = 1, 6 do
			if not here(c) then
				return
			end
			local list = {}
			for _, mob in Mobs.list do
				if not done[mob] and c.canHit(mob) and c.off(c.middle(mob), from, from + flat * far * step / 6) <= c.m.radius then
					done[mob] = true
					table.insert(list, mob)
				end
			end
			hurt(c, list, c.m.damage)
			for _, mob in list do
				chill(c, mob, c.m.freeze, 0.3)
			end
			task.wait(c.m.time / 6)
		end
	end,
	function(c)
		local at = aimed(c, c.m.range)
		if not at then
			return c.say("Aim at the ground")
		end
		c.go(c.head, at, 0.4)
		for _ = 1, math.floor(c.m.duration / c.m.beat) do
			task.wait(c.m.beat)
			if c.data[c.player] ~= c.d then
				return
			end
			local list = near(c, at + Vector3.new(0, 2, 0), c.m.radius)
			for _, mob in list do
				Mobs.slow(mob, c.m.slow, c.m.slowTime)
			end
			hurt(c, list, c.m.damage)
		end
	end,
	function(c)
		-- a row of real blocks across the way you look, only where there is floor and nobody stands
		local alongX = math.abs(c.dir.X) > math.abs(c.dir.Z)
		local flat = alongX and Vector3.new(math.sign(c.dir.X), 0, 0) or Vector3.new(0, 0, c.dir.Z < 0 and -1 or 1)
		local function free(cx, cy, cz)
			if World.get(cx, cy, cz) or math.abs(cx) > 99 or math.abs(cz) > 99 or cy > 30 then
				return false
			end
			local p = World.pos(cx, cy, cz)
			for other in c.data do
				local _, r = c.parts(other)
				local gap = r and r.Position - p
				if gap and math.abs(gap.X) < 3.2 and math.abs(gap.Z) < 3.2 and math.abs(gap.Y) < 5 then
					return false
				end
			end
			for _, mob in Mobs.list do
				local gap = mob.pos - p
				local room = 2 + mob.box.Size.X * 0.4
				if math.abs(gap.X) < room and math.abs(gap.Z) < room and math.abs(gap.Y) < 5 then
					return false
				end
			end
			return true
		end
		local made, spots, ahead = {}, {}, c.m.ahead
		-- the usual distance first, then a little nearer or farther if zombies fill that row
		for _, try in { c.m.ahead, c.m.ahead + 4, c.m.ahead - 4, c.m.ahead + 8 } do
		if #made >= 4 then
			break
		end
		ahead = try
		local x, y, z = World.cellAt(c.root.Position + flat * ahead - Vector3.new(0, 1, 0))
		for side = -c.m.wide, c.m.wide do
			local cx, cz = x + (alongX and 0 or side), z + (alongX and side or 0)
			for base = y + 1, y - 1, -1 do -- a step up or down is fine
				if World.solid(cx, base - 1, cz) and free(cx, base, cz) then
					for up = 0, c.m.high - 1 do
						if not free(cx, base + up, cz) then
							break
						end
						-- fixed: nobody digs or bites it, so it gives no items and holds for its full time
						local cell = World.set(cx, base + up, cz, "ice", 0, { fixed = true })
						table.insert(made, cell)
						table.insert(spots, cell.part.Position)
					end
					break
				end
			end
		end
		end
		if #made == 0 then
			return c.say("No room for a wall there")
		end
		c.go(c.root.Position, c.root.Position + flat * ahead, 0.4, nil, spots)
		task.wait(c.m.duration)
		for _, cell in made do
			if World.get(cell.x, cell.y, cell.z) == cell then
				World.remove(cell)
			end
		end
	end,
	function(c)
		local list = near(c, c.root.Position, c.m.radius)
		if #list == 0 then
			return c.say("No zombies in reach")
		end
		c.d.shield = math.max(c.d.shield or 0, os.clock() + c.m.wind + 0.2)
		c.go(c.root.Position, c.root.Position, c.m.wind + 0.3, boxes(list))
		task.wait(c.m.wind)
		if not here(c) then
			return
		end
		for _, mob in list do
			chill(c, mob, c.m.freeze, c.m.bossFreeze)
		end
		task.wait(c.m.freeze)
		if c.data[c.player] == c.d then
			hurt(c, list, c.m.damage)
		end
	end,
}

------------------------------------------------------------------ Rage

-- While Sukuna rages everything he does hurts more, guns too, and each kill adds to it.
function More.install(data, parts)
	local plain = Mobs.damage
	local m = Kits.Sukuna[3]
	function Mobs.damage(mob, amount, player, push)
		local d = player and data[player]
		if not d or os.clock() >= (d.rageUntil or 0) or player:GetAttribute("HeroLook") ~= "Sukuna" then
			return plain(mob, amount, player, push)
		end
		local done = plain(mob, amount * (m.base + m.each * math.min(d.rage, m.kills)), player, push)
		if done > 0 and not Mobs.list[mob.box] and not mob.spec.animal then
			d.rage += 1
			local _, _, hum = parts(player)
			if hum then
				hum.Health = math.min(hum.MaxHealth, hum.Health + m.heal)
			end
		end
		return done
	end
end
return More
