-- Server side of the original hero powers in Shared.HeroKits. Gojo's moves are in Limitless and are not used here.
local Kits = require(game.ReplicatedStorage.Shared.HeroKits)
local Mobs = require(script.Parent.Mobs)
local More = require(script.Parent.HeroPowersMore) -- Sukuna, Yuta and Megumi
local P = {}

local solid = RaycastParams.new()
solid.FilterType = Enum.RaycastFilterType.Include
local inside = OverlapParams.new()
inside.FilterType = Enum.RaycastFilterType.Include

local function middle(mob)
	return mob.pos + Vector3.yAxis * mob.box.Size.Y * 0.5
end
local function canHit(mob)
	return Mobs.list[mob.box] and not mob.spec.animal and mob.state ~= "fall" and mob.state ~= "rise"
		and os.clock() >= (mob.immune or 0)
end
-- how far a point is from the line a to b
local function off(p, a, b)
	local line = b - a
	local t = math.clamp((p - a):Dot(line) / math.max(line:Dot(line), 0.01), 0, 1)
	return (p - (a + line * t)).Magnitude
end

-- the farthest spot ahead you can stand on, so a dash never drops you off the island
local function landing(root, hum, dir, range)
	local forward = Vector3.new(dir.X, 0, dir.Z)
	if forward.Magnitude < 0.05 then
		return nil
	end
	forward = forward.Unit
	local wall = workspace:Blockcast(root.CFrame, Vector3.new(1.9, 3, 1.9), forward * range, solid)
	local height = hum.HipHeight + root.Size.Y / 2
	for distance = wall and wall.Distance - 0.25 or range, 3, -1 do
		local floor = workspace:Raycast(root.Position + forward * distance + Vector3.yAxis * 2, -Vector3.yAxis * 10, solid)
		if floor and floor.Normal.Y > 0.72 and floor.Instance.CanCollide then
			local p = floor.Position + Vector3.yAxis * (height + 0.12)
			if #workspace:GetPartBoundsInBox(CFrame.new(p), Vector3.new(2, math.min(5, height * 1.9), 2), inside) == 0 then
				return p
			end
		end
	end
	return nil
end

function P.install(Do, data, parts, Sync)
	More.install(data, parts)
	local function say(player, d, text)
		if os.clock() >= (d.noKit or 0) then
			d.noKit = os.clock() + 1
			Sync:FireClient(player, "kit", { player, 0, text })
		end
	end

	function Do.kit(player, i, dir)
		local d = data[player]
		local id = player:GetAttribute("HeroLook")
		local kit = not d.gojo and type(id) == "string" and Kits[id]
		if not kit or type(i) ~= "number" or not kit[i] or typeof(dir) ~= "Vector3" or not (math.abs(dir.Magnitude - 1) < 0.01) then
			return
		end
		local char, root, hum = parts(player)
		local head = char and char:FindFirstChild("Head")
		if not head or d.falling or root.Anchored then
			return
		end
		local m, now = kit[i], os.clock()
		d.kit = d.kit or {}
		if now < (d.casting or 0) or now < (d.kit[i] or 0) then
			return
		end
		solid.FilterDescendantsInstances = { workspace.World }
		inside.FilterDescendantsInstances = { workspace.World }

		if More.moves[id] then
			return More.moves[id][i]({
				player = player, d = d, char = char, root = root, hum = hum, head = head.Position, dir = dir,
				m = m, id = id, data = data, parts = parts, solid = solid, canHit = canHit, middle = middle, off = off,
				say = function(text)
					say(player, d, text)
				end,
				-- the move happens: start its cooldown and show it on every screen
				go = function(origin, target, busy, boxes, extra)
					d.casting = os.clock() + busy
					d.kit[i] = os.clock() + m.cd
					player:SetAttribute("TechniqueKit" .. i, workspace:GetServerTimeNow() + m.cd)
					Sync:FireAllClients("kit", { player, i, origin, target, dir, boxes or {}, id, extra })
				end,
				tell = function(best)
					if best then
						Sync:FireClient(player, "hit", best)
					end
				end,
			})
		end
		local origin, target, hits = head.Position, nil, {}
		local cd, busy = m.cd, 0.4
		if i == 1 then
			target = landing(root, hum, dir, m.range)
			if not target then
				return say(player, d, "Aim toward solid ground")
			end
			origin = root.Position
			if now < (d.overdrive or 0) then
				cd /= 2
			end
		elseif i == 2 then
			local wall = workspace:Raycast(origin, dir * m.range, solid)
			local reach = wall and wall.Distance + 2 or m.range
			target = origin + dir * reach
			for _, mob in Mobs.list do
				if canHit(mob) and off(middle(mob), origin, target) <= m.radius then
					table.insert(hits, mob)
				end
			end
		elseif i == 3 then
			target, busy = origin, 0.2
		elseif i == 4 then
			target = root.Position
			for _, mob in Mobs.list do
				if canHit(mob) and (middle(mob) - target).Magnitude <= m.radius then
					table.insert(hits, mob)
				end
			end
		end
		if (i == 2 or i == 4) and #hits == 0 then
			return say(player, d, "No zombies in reach")
		end
		table.sort(hits, function(a, b)
			return (a.pos - origin).Magnitude < (b.pos - origin).Magnitude
		end)
		while m.most and #hits > m.most do
			table.remove(hits)
		end
		local beats = math.max(#hits, math.min(#hits * 3, 8)) -- few zombies: each is hit up to three times
		if i == 4 then
			busy = m.wind + beats * m.beat + 0.3
			d.shield = math.max(d.shield or 0, now + busy)
		elseif i == 1 then
			d.shield = math.max(d.shield or 0, now + m.time + 0.15)
		end
		d.casting = now + busy
		d.kit[i] = now + cd
		player:SetAttribute("TechniqueKit" .. i, workspace:GetServerTimeNow() + cd)

		local boxes = {}
		for _, mob in hits do
			table.insert(boxes, mob.box)
		end
		if i == 3 then
			d.overdrive = now + m.duration
			player:SetAttribute("TechniqueRush", workspace:GetServerTimeNow() + m.duration)
		end
		Sync:FireAllClients("kit", { player, i, origin, target, dir, boxes, id, beats })
		if i == 3 then
			return
		end

		local function here()
			return data[player] == d and parts(player) == char and player:GetAttribute("HeroLook") == id
		end
		local best
		local function hit(mob, amount, push)
			if canHit(mob) and Mobs.damage(mob, amount, player, push) > 0 then
				best = (best == "kill" or not Mobs.list[mob.box]) and "kill" or "body"
			end
		end
		local function tell()
			if best then
				Sync:FireClient(player, "hit", best)
			end
			best = nil
		end
		if i == 1 then
			task.wait(m.time * 0.6)
			if not here() then
				return
			end
			local side = Vector3.new(-(target - origin).Z, 0, (target - origin).X).Unit
			for _, mob in Mobs.list do
				if canHit(mob) and off(middle(mob), origin, target) <= m.radius then
					local out = (middle(mob) - origin):Dot(side) >= 0 and side or -side
					hit(mob, m.damage, out * 34)
				end
			end
		elseif i == 2 then
			task.wait(m.time)
			if not here() then
				return
			end
			local flat = Vector3.new(dir.X, 0, dir.Z)
			local spot = root.Position + (flat.Magnitude > 0.05 and flat.Unit or root.CFrame.LookVector) * 5
			for _, mob in hits do
				local pull = spot - mob.pos
				hit(mob, m.damage, Vector3.new(pull.X, 0, pull.Z) * 7 * mob.spec.size) -- a knock carries a body 1/7 of its strength, divided by size
			end
		else
			task.wait(m.wind)
			for beat = 1, beats do
				if not here() then
					return
				end
				hit(hits[(beat - 1) % #hits + 1], beat <= #hits and m.damage or m.again)
				tell()
				task.wait(m.beat)
			end
			if not here() then
				return
			end
			for _, mob in Mobs.list do
				local away = middle(mob) - root.Position
				if canHit(mob) and away.Magnitude <= m.blastRadius then
					local flat = Vector3.new(away.X, 0, away.Z)
					hit(mob, m.blast, (flat.Magnitude > 0.01 and flat.Unit or Vector3.xAxis) * 60)
				end
			end
		end
		tell()
	end
end
return P
