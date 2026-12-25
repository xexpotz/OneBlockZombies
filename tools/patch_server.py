def ed(p,pairs):
    s=open(p,encoding='utf8',newline='').read()
    for a,b in pairs:
        n=s.count(a)
        if n!=1: print(p,'COUNT',n,repr(a[:70])); continue
        s=s.replace(a,b,1)
    open(p,'w',encoding='utf8',newline='').write(s)
ed('src/server/Mobs.luau',[
('local World = require(script.Parent.World)\n','local Rig = require(Shared.CurseRig)\nlocal World = require(script.Parent.World)\nlocal Moves = require(script.Parent.Moves)\n'),
('local folder = Instance.new("Folder")','Moves.Mobs = Mobs\nlocal folder = Instance.new("Folder")'),
('''	box.Size = (
		spec.animal and Vector3.new(2.6, 3.6, 4.4)
		or kind == "Crawler" and Vector3.new(3, 2.8, 4.4)
		or Vector3.new(3, 6.2, 2.4)
	) * size
''','''	box.Size = spec.animal and Vector3.new(2.6, 3.6, 4.4) * size or Rig[kind].box
	box.CollisionGroup = "Curses"
'''),
('		vy = 0,\n	}','		vy = 0,\n		phase = spec.boss and 1 or nil,\n		sink = 0,\n		quest = opts.quest,\n	}'),
('	box:SetAttribute("State", mob.state)\n	box.CFrame','	box:SetAttribute("State", mob.state)\n	if spec.boss then\n		box:SetAttribute("Phase", 1)\n	end\n	box.CFrame'),
('(mob.state == "rise" and 7 or 0)','(mob.state == "rise" and box.Size.Y + 1 or 0)'),
('	mob.box.CanQuery = false\n	task.delay','	mob.box.CanQuery = false\n	Moves.stop(mob)\n	mob.box.CanQuery = false\n	task.delay'),
('''	if not Mobs.list[mob.box] then
		return
	end
	mob.hp -= amount
''','''	if not Mobs.list[mob.box] then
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
'''),
('''	mob.awake = true
	if push and''','''	if push and'''),
('''	if mob.hp <= 0 then
		Mobs.remove(mob, mob.lastHit)
	end
end''','''	if mob.hp <= 0 then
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
end'''),
('local function face(mob, dir)','Mobs.nearest = nearestPlayer\n\nlocal function face(mob, dir)'),
('''		if now - mob.stateAt > 1.5 then
			setState(mob, "walk")
		end
		return
	end
''','''		if now - mob.stateAt > 1.5 then
			if spec.boss then
				Mobs.intro(mob)
			else
				setState(mob, "walk")
			end
		end
		return
	end
	if mob.state == "intro" or mob.state == "roar" or mob.state == "stagger" then
		local time = mob.state == "intro" and C.IntroTime or mob.state == "roar" and 1.7 or C.Stagger.time
		if now - mob.stateAt < time then
			return
		end
		setState(mob, "idle")
	end
	if mob.act then
		Moves.step(mob, dt, now)
		return
	end
'''),
('''			mob.awake = true
		else
			setState(mob, "idle")
			return
		end
	end
''','''			mob.awake = true
		else
			setState(mob, "idle")
			return
		end
	end
	if spec.boss and not mob.met then
		Mobs.intro(mob)
		return
	end
'''),
])
s=open('src/server/Mobs.luau',encoding='utf8',newline='').read()
a=s.index('	if mob.kind == "King" then'); b=s.index('	local reach = 3.6 + spec.size * 1.6')
s=s[:a]+'''	if mob.phase then
		speed *= 1 + 0.15 * (mob.phase - 1)
	end
	if root and dist < 60 and Moves.try(mob, root, dist, now) then
		setState(mob, "act")
		return
	end
'''+s[b:]
s=s.replace('''local function setState(mob, state)
	if mob.state ~= state then
		mob.state, mob.stateAt = state, os.clock()
		mob.box:SetAttribute("State", state)
	end
end
''','')
s=s.replace('function Mobs.spawn(kind, x, y, z, opts)','''local function setState(mob, state)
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

function Mobs.spawn(kind, x, y, z, opts)''')
s=s.replace('''	local parts, frames = {}, {}
	for box, mob in Mobs.list do
		if mob.state == "fall" then''','''	local parts, frames = {}, {}
	Moves.stepPools(now)
	for box, mob in Mobs.list do
		if mob.state == "fall" then''')
s=s.replace('			if mob.state ~= "rise" and not World.solid','			if mob.state ~= "rise" and not mob.act and not World.solid')
s=s.replace('''			local sink = 0
			if mob.state == "rise" then
				sink = 7 *''','''			local sink = mob.sink
			if mob.state == "rise" then
				sink = (box.Size.Y + 1) *''')
s=s.replace('		elseif mob.knock.Magnitude > 2 then','		elseif mob.knock.Magnitude > 2 and not mob.act then')
s=s.replace('''			Mobs.remove(mob)
		end
	end
end''','''			Mobs.remove(mob)
		end
	end
	Moves.clearPools()
end''',1)
open('src/server/Mobs.luau','w',encoding='utf8',newline='').write(s)
ed('src/server/Main.server.luau',[
('local Mobs = require(script.Parent.Mobs)\n','local Mobs = require(script.Parent.Mobs)\nlocal Moves = require(script.Parent.Moves)\nrequire(script.Parent.Curses).publish()\n'),
('"THE ZOMBIE KING GUARDS THIS"','"THE TOXIC KING GUARDS THIS"'),
('"LOCKED. THE GRAVEKEEPER HAS THE KEY"','"LOCKED. THE VOID REAPER HAS THE KEY"'),
('"Kill the Zombie King"','"Kill the Toxic King"'),
('Mobs.spawn("King", def.x, 1, def.z + 2, { guard = true })','Mobs.spawn(C.CryptBoss, def.x, 1, def.z + 2, { guard = true, quest = "king" })'),
('Mobs.spawn(def.guards[1], x, 1, z, { guard = true })','Mobs.spawn(def.guards[1], x, 1, z, { guard = true, quest = def.guards[1] == C.KeyBoss and "key" or nil })'),
('mob.kind == "King" and W','mob.quest == "king" and W'),
('"YOU KILLED THE ZOMBIE KING"','"YOU KILLED THE TOXIC KING"'),
('		if mob.spec.drop and #Players','		if mob.quest and #Players'),
('''	if mob.spec.drop then
		give(killer, mob.spec.drop, 1)''','''	if mob.spec.boss and not mob.quest then
		announce(mob.spec.title .. " DEFEATED", "+" .. mob.spec.gems .. " emeralds", "ffd54a")
	end
	if mob.quest == "key" then
		give(killer, "key", 1)'''),
('local rayParams = RaycastParams.new()','''Moves.fx = function(info)
	Sync:FireAllClients("fx", info)
end
Moves.hit = function(player, dmg, mob)
	Mobs.onHitPlayer(player, dmg, mob)
end
Moves.slow = function(player, time)
	local d = data[player]
	if d and os.clock() >= (d.safe or 0) then
		d.slowUntil = math.max(d.slowUntil or 0, os.clock() + time)
		local _, _, hum = parts(player)
		if hum then
			hum.WalkSpeed = 8
		end
		Sync:FireClient(player, "chill", time)
	end
end
Moves.push = function(player, velocity, steady)
	Sync:FireClient(player, "push", { velocity, steady })
end

local rayParams = RaycastParams.new()'''),
('''		Mobs.damage(mob, dmg, player, Vector3.new(dir.X, 0, dir.Z) * math.min(dmg * 0.45, 22))
''','''		dmg = Mobs.damage(mob, dmg, player, Vector3.new(dir.X, 0, dir.Z) * math.min(dmg * 0.45, 22))
'''),
('''		Mobs.damage(best, dmg, player, Vector3.new(look.X, 0, look.Z) * 24)
		Sync:FireClient(player, "hit", { best.box.Position, dmg })''','''		dmg = Mobs.damage(best, dmg, player, Vector3.new(look.X, 0, look.Z) * 24)
		Sync:FireClient(player, "hit", { best.box.Position, math.floor(dmg + 0.5) })'''),
('hum.WalkSpeed = buff(player, "speed") and 19.5 or 16','hum.WalkSpeed = (buff(player, "speed") and 19.5 or 16) * (now2 < (d.slowUntil or 0) and 0.5 or 1)'),
('	local anyoneIn, anyoneUp = false, false','	local anyoneIn, anyoneUp = false, false\n	local now2 = os.clock()'),
('local waveLeft, nextSpawn, balloonAt = 0, 0, nil','local waveLeft, nextSpawn, balloonAt = 0, 0, nil\nlocal bossKind, bossAt = nil, 0'),
('''	announce("NIGHT " .. n, "Zombies climb''','''	bossKind, bossAt = Rules.nightBoss(C, n), os.clock() + 25
	announce("NIGHT " .. n, "Zombies climb'''),
('''		local left = dayStart + dayLength - W:GetServerTimeNow()
''','''		local left = dayStart + dayLength - W:GetServerTimeNow()
		if bossKind and now >= bossAt then
			local cell = Mobs.spawnCell()
			if cell then
				Mobs.spawn(bossKind, cell[1], cell[2], cell[3])
				bossKind = nil
			end
		end
'''),
])
ed('src/client/Hud.luau',[('boss.kind == "King" and "THE ZOMBIE KING" or "THE GRAVEKEEPER"','boss.spec.title .. "   PHASE " .. (boss.box:GetAttribute("Phase") or 1) .. "/3"')])
ed('src/client/Main.client.luau',[
('"KILL THE ZOMBIE KING", "HE IS INSIDE','"KILL THE TOXIC KING", "HE IS INSIDE'),
('"UNLOCK THE PURPLE CRYPT", "THE ZOMBIE KING IS WAITING"','"UNLOCK THE PURPLE CRYPT", "THE TOXIC KING IS WAITING"'),
('"KILL THE GRAVEKEEPER", "HE HAS THE','"KILL THE VOID REAPER", "IT HAS THE'),
('local View = require(script.Parent:WaitForChild("MobView"))\n','local View = require(script.Parent:WaitForChild("MobView"))\nlocal Fx = require(script.Parent:WaitForChild("Fx"))\n'),
('function News.reload(t)','''local chillUntil = 0
function News.chill(t)
	chillUntil = math.max(chillUntil, os.clock() + t)
end
-- the server cannot move a player's own character smoothly, so it asks us to
function News.push(t)
	local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	if root then
		local v = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = t[2] and v + t[1] or Vector3.new(t[1].X, math.max(t[1].Y, v.Y), t[1].Z)
	end
end
function News.fx(t)
	Fx.play(t)
	if t[1] == "intro" then
		Hud.banner(t[3], "IT HAS SEEN YOU", string.format("%02x%02x%02x", t[4][1], t[4][2], t[4][3]))
	end
end
function News.reload(t)'''),
('	Sky.effect.TintColor = Color3.new(1, 1 - pain * 0.5, 1 - pain * 0.5)','''	local cold = math.clamp((chillUntil - now) / 0.5, 0, 1) * 0.35
	Sky.effect.TintColor = Color3.new(1 - cold, 1 - pain * 0.5 - cold * 0.2, 1 - pain * 0.5)
	Fx.step(dt, camera)'''),
])
