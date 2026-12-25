-- Boss arts. No floor shapes: every art is read from the body and from what the world does (cracks, sparks,
-- falling grit). Counts, gaps and paths are rolled each time, but a spot always warns for at least 0.5 s.
local Players = game:GetService("Players")
local C = require(game:GetService("ReplicatedStorage").Shared.Config)
local World = require(script.Parent.World)
local Arts = {}

local WARN = 0.55

function Arts.install(Moves)
	local Acts = Moves.Acts

	local function floorAt(p)
		local x, y, z = Moves.Mobs.floorCell(p + Vector3.new(0, 2, 0), 6)
		if x then
			return Vector3.new(p.X, C.BaseY + y * C.Block - C.Block / 2, p.Z), { x, y, z }
		end
		return nil
	end

	local function flat(v)
		local f = Vector3.new(v.X, 0, v.Z)
		return f.Magnitude > 0.05 and f.Unit or Vector3.zAxis
	end

	local function each(fn)
		for _, player in Players:GetPlayers() do
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if hum and root and hum.Health > 0 then
				fn(player, root, root.Position - Vector3.new(0, 3, 0))
			end
		end
	end

	local function hurt(mob, player, m, push)
		Moves.hit(player, mob.spec.dmg * m.dmg, mob)
		if m.slow then
			Moves.slow(player, m.slow)
		end
		if push then
			Moves.push(player, push)
		end
	end

	local function blast(mob, at, radius, m, lift)
		each(function(player, root, feet)
			local gap = feet - at
			if Vector3.new(gap.X, 0, gap.Z).Magnitude <= radius and math.abs(gap.Y) < 7
				and World.open(at + Vector3.new(0, 2, 0), root) then
				hurt(mob, player, m, flat(gap) * (m.push or 16) + Vector3.new(0, lift or 14, 0))
			end
		end)
	end

	-- Later strikes of an art stop when the art was broken off (stagger, phase change, death).
	local function live(mob, act)
		return mob.act == act and Moves.Mobs.list[mob.box] ~= nil
	end

	local function later(mob, act, time, fn)
		task.delay(time, function()
			if live(mob, act) then
				fn()
			end
		end)
	end

	local function erupt(mob, act, at, delay, m, look)
		Moves.fx({ "omen", at, m.radius, delay, look })
		later(mob, act, delay, function()
			blast(mob, at, m.radius, m, m.lift)
			Moves.fx({ "erupt", at, m.radius, look })
		end)
	end

	-- Thorns tunnel after you. The trail bends toward where you are now, so a sharp turn shakes it off.
	Acts.thornrun = {
		begin = function(mob, act)
			act.count, act.done, act.next = math.random(6, 9), 0, 0
			Moves.fx({ "gather", mob.pos, 5, 0.8, "thorn" })
		end,
		step = function(mob, act, m, since)
			if act.done < act.count and since >= act.next then
				local root = Moves.Mobs.nearest(mob)
				act.head = act.head or mob.pos
				if root then
					local want = flat(root.Position - act.head)
					act.dir = act.dir and flat(act.dir:Lerp(want, 0.55)) or want
				end
				act.head += (act.dir or Vector3.zAxis) * (4 + math.random() * 1.5)
				local at = floorAt(act.head)
				if at then
					act.head = at
					erupt(mob, act, at, WARN, m, "thorn")
				end
				act.done += 1
				act.next = since + 0.14 + math.random() * 0.12
			end
			return act.done >= act.count and since > act.next + WARN + 0.2
		end,
	}

	-- The floor splits open around you and the splits go off in a random order.
	Acts.kilnvents = {
		begin = function(mob)
			Moves.fx({ "gather", mob.pos, 6, 0.9, "fire" })
		end,
		land = function(mob, act, m, _)
			local root = Moves.Mobs.nearest(mob)
			act.last = 0
			if not root then
				return
			end
			local turn = math.random() * 6.28
			for i = 1, math.random(4, 6) + (mob.phase or 1) do
				local far = i == 1 and 0 or 5 + math.random() * 9
				local a = turn + i * 2.4
				local at = floorAt(root.Position + Vector3.new(math.cos(a) * far, -3, math.sin(a) * far))
				if at then
					local delay = WARN + 0.15 + math.random() * 1.1
					act.last = math.max(act.last, delay)
					erupt(mob, act, at, delay, m, "fire")
				end
			end
		end,
		step = function(_, act, _, since)
			return since > act.last + 0.3
		end,
	}

	-- One arm unspools and rakes around the body, one to three times, from either side.
	Acts.reelarm = {
		begin = function(mob, act)
			act.sweeps, act.swept, act.next = math.random(1, 1 + (mob.phase or 1)), 0, 0
			act.side = math.random() < 0.5 and -1 or 1
			Moves.fx({ "gather", mob.pos + Vector3.new(0, mob.box.Size.Y * 0.6, 0), 3, 0.7, "flesh" })
		end,
		step = function(mob, act, m, since)
			if act.swept < act.sweeps and since >= act.next then
				act.swept += 1
				act.next = since + 0.65 + math.random() * 0.45
				act.side *= -1
				local root = Moves.Mobs.nearest(mob)
				if root then
					local to = root.Position - mob.pos
					mob.yaw = math.atan2(-to.X, -to.Z)
				end
				local dir = -Vector3.new(math.sin(mob.yaw), 0, math.cos(mob.yaw))
				Moves.fx({ "lash", mob.pos, dir, m.reach, act.side, 0.5, mob.box })
				later(mob, act, 0.5, function()
					each(function(player, root2, feet)
						local gap = feet - mob.pos
						local away = Vector3.new(gap.X, 0, gap.Z).Magnitude
						-- a jump clears it
						if away < m.reach and flat(gap):Dot(dir) > 0.25 and gap.Y < 2.4 and gap.Y > -4
							and World.open(mob.pos + Vector3.new(0, 3, 0), root2) then
							local sweep = Vector3.new(-dir.Z, 0, dir.X) * act.side
							hurt(mob, player, m, sweep * 34 + Vector3.new(0, 16, 0))
						end
					end)
				end)
			end
			return act.swept >= act.sweeps and since > act.next + 0.2
		end,
	}

	-- Slips out of sight and cuts from a new side each time. The last cut comes late.
	Acts.staccato = {
		begin = function(mob, act)
			act.cuts, act.cut, act.next = math.random(2, 3 + (mob.phase or 1)), 0, 0
			Moves.fx({ "gather", mob.pos, 4, 0.6, "cut" })
		end,
		step = function(mob, act, m, since)
			if act.cut < act.cuts and since >= act.next then
				act.cut += 1
				local root = Moves.Mobs.nearest(mob)
				if not root then
					return true
				end
				local from = mob.pos
				for _ = 1, 6 do
					local a = math.random() * 6.28
					local far = mob.box.Size.Z / 2 + 5
					local at, cell = floorAt(root.Position + Vector3.new(math.cos(a) * far, -3, math.sin(a) * far))
					if at and World.standable(cell[1], cell[2], cell[3]) then
						mob.pos, mob.cell = at, cell
						break
					end
				end
				local to = root.Position - mob.pos
				mob.yaw = math.atan2(-to.X, -to.Z)
				local wait = act.cut == act.cuts and 0.95 or WARN
				local dir = flat(to)
				Moves.fx({ "slip", from, mob.pos, wait })
				later(mob, act, wait, function()
					local at = mob.pos + dir * (mob.box.Size.Z / 2 + 3)
					blast(mob, at, m.radius, m)
					Moves.fx({ "slash", at, dir, m.radius })
				end)
				act.next = since + wait + 0.2
			end
			return act.cut >= act.cuts and since > act.next + 0.15
		end,
	}

	-- Everyone is safe during the scene. After it, the ground keeps breaking near each player, never without warning.
		-- One attack: a list of spots, each {from, to, delay}. A spot hurts anyone inside it when it lands; one volley
	-- can only hurt each player once. Aim is fixed when it starts, at least 0.75 s before anything lands.
 local function volley(mob,act,slot,target,wind)
  local art=C.Midnight[mob.kind][slot+2]
  local pattern,r=art[3],art[4]
  local source=mob.pos
  local dir=flat(target-source)
  local side=dir:Cross(Vector3.yAxis)
  local loose=slot~=3 and (mob.phase or 1)>1 -- later phases let the pieces land unevenly
  local zones,last={},0
  local function add(p,q,delay)
   local a=floorAt(p) or p
   delay=delay or (loose and math.random()*.4 or 0)
   last=math.max(last,delay)
   table.insert(zones,{a,q and (floorAt(q) or q) or a,delay})
  end
  local function around(a,far) return target+(dir*math.cos(a)+side*math.sin(a))*far end
  local turn=math.random()*6.28
  if pattern=="lane" then add(source,target+dir*4)
  elseif pattern=="cross" then
   local lean=.6+math.random()*.35
   for _,s in {-1,1} do local d=(side*lean+dir*s*(1.5-lean))*6.5 add(target-d,target+d) end
  elseif pattern=="wall" then add(target-side*10,target+side*10)
  elseif pattern=="grasp" then
   for _,s in {-1,1} do add(target+side*s*10,target) end
  elseif pattern=="fan" then
   for i=-1,1 do add(target+side*i*r*1.8-dir*math.abs(i)*2) end
  elseif pattern=="line" then
   for i=-2,1 do add(target+dir*i*r*1.6,nil,loose and (i+2)*.14 or nil) end
  elseif pattern=="seven" or pattern=="bloom" then
   add(target)
   local count=pattern=="seven" and 6 or 4
   for i=1,count do add(around(turn+i*math.pi*2/count,r*2.25)) end
  elseif pattern=="scatter" then
   add(target,nil,math.random()*.5)
   for i=1,3+(mob.phase or 1) do add(around(turn+i*2.4,r*(1.7+math.random()*1.5)),nil,math.random()*1.1) end
  elseif pattern=="ring" then
   -- closes around you with one gap to run through; the middle goes last
   local spin=math.random()<.5 and -1 or 1
   for i=1,6 do add(around(turn+spin*i*math.pi*2/7.4,r*2.35),nil,i*.09) end
   add(target,nil,.95)
  elseif pattern=="lattice" then
   local along,across=around(turn,1)-target,around(turn+math.pi/2,1)-target
   local first=math.random(0,1)
   for i=-1,2 do local mid=target+across*(i-.5+math.random()*.3)*r*2.6 add(mid-along*12,mid+along*12,(i+first)%2*.45) end
  else add(target) end
  local origin=source+Vector3.yAxis*mob.box.Size.Y*.56
  Moves.fx({"midnight",origin,mob.box,slot,zones,wind,mob.kind})
  local struck={}
  for _,zone in zones do
   later(mob,act,wind+zone[3],function()
    if (mob.frozenUntil or 0)>os.clock() then return end
    Moves.fx({"midnightHit",origin,mob.box,slot,{zone},wind,mob.kind})
    each(function(player,root,feet)
     if struck[player] then return end
     local delta=zone[2]-zone[1]
     local plane=Vector3.new(delta.X,0,delta.Z)
     local center=zone[1]+delta*math.clamp((feet-zone[1]):Dot(plane)/math.max(.001,plane:Dot(plane)),0,1)
     local gap=feet-center
     if math.abs(gap.Y)<6 and gap.X^2+gap.Z^2<=r*r and World.open(center+Vector3.yAxis*2,root) then
      struck[player]=true
      hurt(mob,player,{dmg=art[5]},flat(feet-(art[6]<0 and center or source))*art[6]+Vector3.yAxis*art[7])
     end
    end)
   end)
  end
  return last
 end
 -- Sometimes aims where you are, sometimes where you are running to.
 local function aim(mob,wind)
  local root=Moves.Mobs.nearest(mob)
  if not root then return nil end
  local v=root.AssemblyLinearVelocity
  local lead=Vector3.new(v.X,0,v.Z)*wind*(math.random()<.45 and 0 or .3+math.random()*.5)
  if lead.Magnitude>12 then lead=lead.Unit*12 end
  return root.Position-Vector3.yAxis*3+lead
 end
 for kind,kit in C.Midnight do
  for _,slot in {1,2,4,5} do
   Acts[kind.."Art"..slot]={
    begin=function(mob,act,m,target)
     local wind=m.wind*(.82+math.random()*.42)
     act.wind=wind
     if kit[slot+2][3]=="chase" then
      local n=2+(mob.phase or 1)
      act.tail=n*.46+.9
      volley(mob,act,slot,target,wind)
      for i=1,n do later(mob,act,wind*.5+i*(.38+math.random()*.08),function()
       local at=aim(mob,.8) if at then volley(mob,act,slot,at,.8) end
      end) end
      return
     end
     act.tail=volley(mob,act,slot,aim(mob,wind) or target,wind)+m.time
     -- later phases may answer their own attack with the boss's other one
     if (mob.phase or 1)>1 and math.random()<.2+.15*mob.phase then
      local other=slot==1 and 2 or 1
      act.tail+=1.25
      later(mob,act,wind+.35,function()
       local at=aim(mob,1)
       if at then act.tail=math.max(act.tail,1.35+volley(mob,act,other,at,1)+m.time*.6) end
      end)
     end
    end,
    step=function(_,act,_,since) return since>act.tail end,
   }
  end
 end
 Acts.ultimate = {
		begin = function(mob, act, m)
			act.next = 0
			mob.immune = os.clock() + m.wind
			Moves.shelter(m.wind + 0.4)
			local kit=C.Midnight[mob.kind]
   Moves.fx({"ultimate",mob.pos,kit and kit[5][1] or mob.spec.title,kit and kit[1] or mob.spec.aura,mob.box,m.wind,m.time,mob.yaw,mob.kind})
		end,
		step = function(mob, act, m, since)
			if C.Midnight[mob.kind] then
    if since<m.time-1.35 and since>=act.next then
     local root,dist=Moves.Mobs.nearest(mob)
     if root and dist<65 then
      local pause=mob.kind=="Jogo" and 1.32 or 1
      volley(mob,act,3,root.Position-Vector3.yAxis*3,pause)
      act.next=since+pause+.49
     end
    end
    return since>m.time
   end
   if since < m.time - 1 and since >= act.next then
				act.next = since + 0.4 + math.random() * 0.45
				each(function(_, root)
					local a, far = math.random() * 6.28, math.random() < 0.35 and 0 or 4 + math.random() * 8
					local at = floorAt(root.Position + Vector3.new(math.cos(a) * far, -3, math.sin(a) * far))
					if at then
						erupt(mob, act, at, 0.75 + math.random() * 0.25, m, mob.spec.look or "fire")
					end
				end)
			end
			return since > m.time
		end,
	}

	-- Shoals peel off the body, circle wide and close in on where you are when they turn.
	Acts.shoal = {
		begin = function(mob)
			Moves.fx({ "gather", mob.pos + Vector3.new(0, mob.box.Size.Y * 0.7, 0), 5, 0.9, "tide" })
		end,
		land = function(mob, act, m)
			local n = 3 + (mob.phase or 1)
			act.last = 0
			for i = 1, n do
				local start = (i - 1) * (0.25 + math.random() * 0.2)
				act.last = math.max(act.last, start + m.flight)
				later(mob, act, start, function()
					local root = Moves.Mobs.nearest(mob)
					local at = root and floorAt(root.Position - Vector3.new(0, 3, 0))
					if at then
						local from = mob.pos + Vector3.new(0, mob.box.Size.Y * 0.7, 0)
						Moves.fx({ "shoal", from, at, m.flight, i % 2 == 0 and 1 or -1 })
						later(mob, act, m.flight, function()
							blast(mob, at, m.radius, m)
							Moves.fx({ "erupt", at, m.radius, "tide" })
						end)
					end
				end)
			end
		end,
		step = function(_, act, _, since)
			return since > act.last + 0.3
		end,
	}
end

return Arts
