-- Runs the game: players, digging, building, fighting, shops, and the day and night clock.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local C = require(Shared.Config)
local Rules = require(Shared.Rules)
local Names = require(Shared.Remotes)
local Look = require(Shared.Look)
local World = require(script.Parent.World)
local Inv = require(script.Parent.Inventory)
local Mobs = require(script.Parent.Mobs)
local Moves = require(script.Parent.Moves)
local Drops = require(script.Parent.Drops)
local Progress = require(script.Parent.Progress)
local Lobby = require(script.Parent.Lobby)
local SkinStore = require(script.Parent.SkinStore)
local Skins = require(game:GetService("ReplicatedStorage").Shared.GunSkins)
require(script.Parent.Curses).publish()

local Action = Instance.new("RemoteEvent")
Action.Name = Names.Action
Action.Parent = ReplicatedStorage
local Sync = Instance.new("RemoteEvent")
Sync.Name = Names.Sync
Sync.Parent = ReplicatedStorage

Players.CharacterAutoLoads = false
local W = workspace
local data = {} -- player -> run data
local homes = {} -- home index -> { owner, broken, cell }
local mined, resetting = 0, false
local dirty = {}

local function toast(player, text, color)
	if player then
		Sync:FireClient(player, "toast", { text, color })
	end
end
local function announce(title, text, color)
	Sync:FireAllClients("banner", { title, text, color })
end
local function send(player)
	dirty[player] = true
end

local showHeld

local function give(player, id, n, quiet)
	local d = data[player]
	if not d then
		return
	end
	local left = Inv.add(d.slots, id, n)
	if n - left > 0 and not quiet then
		toast(player, "+" .. (n - left) .. " " .. C.Items[id].name)
	end
	if left > 0 then
		-- nothing is lost: it waits here until there is room
		d.waiting[id] = (d.waiting[id] or 0) + left
		toast(player, "BAG FULL. MAKE ROOM FOR " .. string.upper(C.Items[id].name), "ff6b5e")
	end
	showHeld(player)
	send(player)
end

Drops.keep = give
Drops.take = function(player, id, n)
	local d = data[player]
	if not d then
		return n
	end
	local left = Inv.add(d.slots, id, n)
	if left < n then
		toast(player, "+" .. (n - left) .. " " .. C.Items[id].name)
		showHeld(player)
		send(player)
	elseif os.clock() > (d.fullAt or 0) then
		d.fullAt = os.clock() + 5
		toast(player, "BAG FULL", "ff6b5e")
	end
	return left
end

local function parts(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then
		return char, root, hum
	end
	return nil
end

local function buff(player, id)
	local d = data[player]
	return d and (d.buffs[id] or 0) > os.clock()
end

local function held(player)
	local d = data[player]
	local s = d and d.slots[d.hold]
	return s, s and C.Items[s.id]
end

function showHeld(player)
	local s = held(player)
	if player.Character then
		player.Character:SetAttribute("Held", s and s.id or "")
	end
end

----------------------------------------------------------------- players

local function home(player)
	for i, h in homes do
		if h.owner == player then
			return i, h
		end
	end
	return nil
end

local function homeTop(player)
	local i = home(player) or 1
	local at = C.Homes[i]
	local y = 1
	while y < 30 and (World.solid(at[1], y, at[2]) or World.solid(at[1], y + 1, at[2])) do
		y += 1
	end
	return World.pos(at[1], y, at[2]) + Vector3.new(0, 1.6, 0)
end

-- An unseen floor under every home block, so nobody drops while the old block is swapped for the next.
local floors = Instance.new("Folder")
floors.Name = "HomeFloors"
floors.Parent = W

local function setHome(i, id)
	local h, at = homes[i], C.Homes[i]
	if h.cell then
		World.remove(h.cell)
	end
	local built = World.get(at[1], 0, at[2])
	if built then
		World.remove(built) -- someone built here while the home was free
	end
	if not h.floor then
		local f = Instance.new("Part")
		f.Name, f.Size, f.Position = "HomeFloor", Vector3.one * C.Block, World.pos(at[1], 0, at[2])
		f.Anchored, f.Transparency, f.CanQuery, f.CanTouch, f.CastShadow = true, 1, false, false, false
		f.Parent = floors
		h.floor = f
	end
	h.cell = World.set(at[1], 0, at[2], id, 0, { home = i })
	-- the block after this one is picked now, so your screen can swap to it the moment this one breaks
	local since = id == "vault" and 0 or h.broken + 1 - (h.vaultAt or 0)
	h.next = Rules.nextBlock(C, h.broken + 1, mined + 1, math.random(), since)
	h.cell.part:SetAttribute("Next", h.next)
	h.cell.part:SetAttribute("Home", h.owner and h.owner.UserId or 0)
	h.cell.part:SetAttribute("HomeName", h.owner and h.owner.DisplayName or "")
end

-- Out of lives with a teammate still up: a stone marks the spot, and holding the prompt brings you back.
local graves = Instance.new("Folder")
graves.Name = "Graves"
graves.Parent = W
local function clearGrave(d)
	if d.grave then
		d.grave:Destroy()
		d.grave = nil
	end
end
local function putGrave(player, d, at)
	clearGrave(d)
	local under = RaycastParams.new()
	under.FilterType, under.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { World.folder }
	under.RespectCanCollide = true
	local hit = at and W:Raycast(at + Vector3.new(0, 1, 0), Vector3.new(0, -14, 0), under)
	local floor = hit and hit.Position or homeTop(player) - Vector3.new(0, 3.6, 0)
	local stone = Instance.new("Part")
	stone.Name, stone.Size, stone.Position = "Grave", Vector3.new(2.2, 3, 0.7), floor + Vector3.new(0, 1.5, 0)
	stone.Anchored, stone.CanCollide, stone.CanQuery, stone.CanTouch = true, false, false, false
	stone.Material, stone.Color = Enum.Material.Slate, Color3.fromRGB(96, 98, 104)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Parent = Color3.fromRGB(255, 193, 69), 12, 1.2, stone
	stone.Parent = graves
	World.prompt(stone, "Hold to revive", player.DisplayName, "revive").HoldDuration = 3
	d.grave = stone
end

-- Falling out of the world costs a life, but you never stop falling: you come out of the sky again
-- and land on your block.
local Plunge = require(game:GetService("ReplicatedStorage").Shared.Plunge)
local function landing(player, root, hum)
	local at = C.Homes[home(player) or 1]
	local top = 0
	for y = 40, 1, -1 do
		if World.solid(at[1], y, at[2]) then
			top = y -- on the roof, if you built one
			break
		end
	end
	return World.pos(at[1], top, at[2]) + Vector3.new(0, C.Block / 2 + hum.HipHeight + root.Size.Y / 2, 0)
end
local function plunge(player, d, char, root, hum)
	if d.lives <= 1 then
		Sync:FireClient(player, "plunge", { last = true })
		hum.Health = 0 -- the last life ends the usual way
		return
	end
	d.lives -= 1
	player:SetAttribute("Lives", d.lives)
	toast(player, d.lives .. (d.lives == 1 and " LIFE LEFT" or " LIVES LEFT"), "ff6b5e")
	d.falling, d.safe = true, os.clock() + Plunge.Total + 4
	d.hunger = math.max(d.hunger, 50)
	player:SetAttribute("Hunger", d.hunger)
	local from, target, start = root.Position, landing(player, root, hum), W:GetServerTimeNow()
	local facing = root.CFrame.Rotation
	root.Anchored = true
	Sync:FireClient(player, "plunge", { from = from, target = target, start = start })
	local function going()
		return data[player] == d and player.Character == char and root.Parent and hum.Health > 0
	end
	task.spawn(function()
		while going() do
			local at, part = Plunge.at(from, target, W:GetServerTimeNow() - start)
			if part == "done" then
				break
			end
			root.CFrame = CFrame.new(at) * facing
			RunService.Heartbeat:Wait()
		end
		if going() then
			local spot = landing(player, root, hum)
			if spot ~= target then
				Sync:FireClient(player, "plunge", { to = spot }) -- someone built here meanwhile
			end
			root.CFrame = CFrame.new(spot) * facing
			hum.Health = hum.MaxHealth
			Mobs.blast(spot, 16)
			for other in data do
				if other ~= player then
					Sync:FireClient(other, "thud", spot - Vector3.new(0, hum.HipHeight + root.Size.Y / 2, 0))
				end
			end
		end
		d.falling, d.landed = nil, os.clock()
		if root.Parent then
			root.AssemblyLinearVelocity = Vector3.zero
			root.Anchored = false
			pcall(root.SetNetworkOwner, root, player)
		end
	end)
end

local Limitless=require(script.Parent.Limitless)
local function spawnPlayer(player)
	local d = data[player]
	if not d or not player.Parent then
		return
	end
	player:LoadCharacterAsync()
	local char = player.Character
	if not char then
		return
	end
	local hum = char:WaitForChild("Humanoid")
	Limitless.spawn(player,char,d)
	local regen = char:FindFirstChild("Health")
	if regen then
		regen:Destroy()
	end
	hum.UseJumpPower = false
	hum.JumpHeight = C.JumpHeight
	hum.WalkSpeed = C.Walk -- the player's own Movement script sets sprint and sneak from here on
	hum.BreakJointsOnDeath = true
	d.hunger = math.max(d.hunger, 50)
	char:PivotTo(CFrame.new(homeTop(player)))
	d.safe = os.clock() + 4
	Mobs.blast(homeTop(player), 16)
	showHeld(player)
	hum.Died:Once(function()
		if data[player] ~= d or resetting then
			return
		end
		local root = char:FindFirstChild("HumanoidRootPart")
		local fell = root and root.Position.Y > C.VoidY and root.Position or nil
		d.lives -= 1
		player:SetAttribute("Lives", d.lives)
		if d.lives > 0 then
			toast(player, d.lives .. (d.lives == 1 and " LIFE LEFT" or " LIVES LEFT"), "ff6b5e")
			task.wait(3.5)
			if data[player] == d and not resetting then
				spawnPlayer(player)
			end
		else
			local mates = false
			for other, od in data do
				mates = mates or other ~= player and (od.lives > 0 or parts(other) ~= nil)
			end
			if mates then
				putGrave(player, d, fell)
				announce(player.DisplayName .. " IS DOWN", "Revive them at the stone, or they return at sunrise", "ff6b5e")
			end
		end
	end)
end

local function newData()
	return {
		slots = Inv.new(),
		hold = 1,
		spent = 0,
		buffs = {},
		lives = C.Lives,
		hunger = 100,
		nextDig = 0,
		nextPlace = 0,
		nextShot = 0,
		nextEat = 0,
		reloadUntil = 0,
		broken = 0,
		waiting = {}, -- items that did not fit in the bag: id -> amount
	}
end

-- The lasting reward for your best night ever: a few things to start each run with.
local function giveKit(player)
	if not Progress.loaded(player) then
		return -- comes once your progress has loaded
	end
	local kit = Rules.starterKit(C, Progress.best(player))
	for _, item in kit do
		give(player, item[1], item[2], true)
		player:SetAttribute("Made_" .. item[1], true) -- no hint to craft what you already have
	end
	if #kit > 0 then
		toast(player, "BEST NIGHT " .. Progress.best(player) .. ": STARTER SUPPLIES", "ffc145")
	end
end

-- More players than home blocks: find a clear spot on the same three-block grid.
local function extraHome()
	for ring = 1, 4 do
		for gx = -ring, ring do
			for gz = -ring, ring do
				local x, z = gx * 3, gz * 3
				local clear = math.max(math.abs(gx), math.abs(gz)) == ring and not World.get(x, 0, z)
				for _, at in C.Homes do
					clear = clear and not (at[1] == x and at[2] == z)
				end
				for _, def in C.Islands do
					clear = clear and (math.abs(def.x - x) > def.r + 2 or math.abs(def.z - z) > def.r + 2)
				end
				if clear then
					table.insert(C.Homes, { x, z })
					return #C.Homes
				end
			end
		end
	end
	return nil
end

local function join(player)
	if data[player] then
		return
	end
	local index
	for i = 1, #C.Homes do
		if not homes[i] or not homes[i].owner then
			index = i
			break
		end
	end
	index = index or extraHome()
	if not index then
		player:Kick("This sky is full. Join another server.")
		return
	end
	data[player] = newData()
	data[player].gojo = Lobby.hero[player]
	giveKit(player)
	if not homes[index] then
		homes[index] = { owner = player, broken = 0 }
	else
		homes[index].owner = player
		homes[index].broken, homes[index].vaultAt = 0, nil -- a new owner gets the starter blocks and first gun
	end
	setHome(index, Rules.nextBlock(C, homes[index].broken, mined, math.random()))
	player:SetAttribute("Lives", C.Lives)
	player:SetAttribute("Hunger", 100)
	player:SetAttribute("Armor", 0)
	spawnPlayer(player)
	send(player)
end

----------------------------------------------------------------- progress

local dayStart, dayLength = 0, C.FirstDay
local callAirship
local runs = 0 -- how many runs have ended, so a waiting airship never lands in the next one

local function setMined(n)
	local before = Rules.phase(C, mined)
	mined = n
	W:SetAttribute("Mined", n)
	local stage = Rules.phase(C, n)
	if n > 0 and stage > before then
		announce(
			"STAGE " .. stage .. ": " .. C.Phases[stage].name,
			"New blocks and better gun odds. An airship is on its way",
			"ffc145"
		)
		callAirship() -- every finished phase pays out
	end
	for _, def in C.Islands do
		if n >= def.at and not World.islands[def.id] then
			World.openIsland(def)
			if n > 0 then
				announce(def.name .. " APPEARED", "Build a bridge to reach it", "8ef07a")
			end
			if def.guards then
				for _ = 1, def.guards[2] do
					local x, y, z = World.islandSpot(def)
					Mobs.spawn(
						def.guards[1],
						x or def.x,
						y or 1,
						z or def.z,
						{ guard = true, quest = def.guards[1] == C.KeyBoss and "key" or nil }
					)
				end
			end
		end
	end
end

local function farmKind()
	if math.random(4)==1 then return "Chicken" end
	return math.random() < 0.55 and "Pig" or "Cow"
end
local function animals()
	local farm = C.Islands[2]
	local n = 0
	for _, m in Mobs.list do
		if m.spec.animal then
			n += 1
		end
	end
	for _ = n + 1, 5 do
		local x, y, z = World.islandSpot(farm)
		if x then
			Mobs.spawn(farmKind(), x, y, z)
		end
	end
end

local function phase(name, length)
	dayStart, dayLength = W:GetServerTimeNow(), length
	W:SetAttribute("Phase", name)
	W:SetAttribute("Ends", dayStart + length)
	W:SetAttribute("Length", length)
	W:SetAttribute("Votes", 0)
	for _, d in data do
		d.vote = false
	end
end

local waveLeft, nextSpawn, airshipAt, hunterAt = 0, 0, nil, nil
local clearing = false -- the last curse of the night is dead and the sun is coming up
local bossKind, bossAt = nil, 0

local function startDay(n)
	W:SetAttribute("Day", n)
	phase("Day", n == 1 and C.FirstDay or C.DayTime)
	airshipAt = os.clock() + math.min(45, dayLength * 0.2)
	Mobs.clear(true)
	animals()
	for player, d in data do
		if n > 1 and d.night == n - 1 and d.lives > 0 then
			if Progress.survived(player, n - 1) then
				toast(player, "NEW BEST: NIGHT " .. n - 1, "ffc145")
			end
			local pay = Rules.nightCoins(C, n - 1)
			Progress.add(player, "coins", pay)
			toast(player, "+" .. pay .. " COINS", "ffc145")
		end
		clearGrave(d)
		d.lives = C.Lives
		player:SetAttribute("Lives", C.Lives)
		if not parts(player) then
			task.spawn(spawnPlayer, player)
		end
	end
	if n > 1 then
		announce("DAY " .. n, "You made it. The dead burn in the sun", "ffd54a")
	end
end

local function startNight()
	local n = W:GetAttribute("Day")
	Mobs.night = n
	phase("Night", C.NightTime)
	waveLeft, nextSpawn, clearing = Rules.waveSize(C, n, #Players:GetPlayers()), os.clock() + 4, false
	for player, d in data do
		d.night = n
		Progress.step(player, 3, "First night")
	end
	hunterAt = os.clock() + C.NightTime * 0.3
	bossKind, bossAt = Rules.nightBoss(C, n), os.clock() + 25
	announce("NIGHT " .. n, "Curses climb up in the dark. Light your base", "ff6b5e")
end

local freshRun
local function resetRun()
	resetting = true
	announce("EVERYONE FELL", "You reached day " .. W:GetAttribute("Day") .. ". Starting over...", "ff6b5e")
	task.wait(6)
	freshRun()
	resetting = false
	startDay(1)
end

-- Clears the world for a new run and hands everyone in it an empty bag.
function freshRun()
	runs += 1
	Mobs.clear()
	Drops.clear()
	World.reset()
	W:SetAttribute("King", "")
	W:SetAttribute("Key", false)
	for _, h in homes do
		h.broken, h.cell, h.vaultAt = 0, nil, nil
		if not h.owner and h.floor then
			h.floor:Destroy() -- nobody lives here, so leave no unseen floor behind
			h.floor = nil
		end
	end
	setMined(0)
	for i, h in homes do
		if h.owner then
			setHome(i, Rules.nextBlock(C, 0, 0, 0))
		end
	end
	for player in data do
		local previous=data[player]
		clearGrave(previous)
		data[player] = newData()
		data[player].gojo=previous.gojo
		data[player].hold=previous.hold -- the player's screen still has this slot picked
		for i=1,7 do player:SetAttribute("Technique"..i,nil) end
		for name in player:GetAttributes() do
			if string.sub(name, 1, 5) == "Made_" or string.sub(name, 1, 5) == "Buff_" or string.sub(name, 1, 9) == "Technique" then
				player:SetAttribute(name, nil)
			end
		end
		giveKit(player)
		send(player)
	end
end

----------------------------------------------------------------- gun drum

-- Rolls now, shows the drum, then hands the gun over. Spins of one player wait for each other.
local function spin(player)
	local d = data[player]
	local id, stage = Rules.gun(C, mined, math.random()), (Rules.phase(C, mined))
	local now = os.clock()
	local start = math.max(now, d.spinFree or 0)
	d.spinFree = start + C.SpinTime
	task.delay(start - now, function()
		if data[player] ~= d then
			return
		end
		Sync:FireClient(player, "spin", { id, stage })
		task.wait(C.SpinTime)
		if data[player] ~= d then
			return
		end
		if Inv.count(d.slots, id) > 0 or Inv.add(d.slots, id, 1) > 0 then
			toast(player, "ALREADY OWNED OR NO ROOM: PAID IN EMERALDS", "ffc145")
			give(player, "emerald", 3 + C.Items[id].rarity * 2)
		else
			toast(player, "+1 " .. C.Items[id].name, C.Rarities[C.Items[id].rarity].color)
		end
		give(player, "ammo", math.clamp(C.Items[id].clip * 2, 24, 90))
		Progress.step(player, 2, "First gun")
	end)
end

----------------------------------------------------------------- supply airship

local skyFree = 0 -- when the last airship has left
function callAirship(run)
	run = run or runs
	if run ~= runs then
		return
	end
	local now = os.clock()
	if now < skyFree then
		-- one ship at a time: the next one waits its turn
		task.delay(skyFree - now + 0.5, callAirship, run)
		return
	end
	-- keep clear of people and of crates that are already there
	local busy = {}
	for player in data do
		local _, root = parts(player)
		if root then
			table.insert(busy, root.Position)
		end
	end
	for _, part in World.folder:GetChildren() do
		if part.Name == "Supply" then
			table.insert(busy, Vector3.new(part.Position.X, C.BaseY + C.Block, part.Position.Z))
		end
	end
	local function free(at)
		for _, p in busy do
			if (p - at).Magnitude < 7 then
				return false
			end
		end
		return true
	end
	local spots, tight = {}, {}
	for _, cell in World.cells do
		-- only on what players built: an island may have no bridge yet, and on a home block
		-- the crate would sit between you and your digging
		local ours = cell.part and cell.part.Parent == World.folder and not cell.home
		if ours and not cell.thin and math.abs(cell.x) <= 7 and math.abs(cell.z) <= 7 then
			if World.standable(cell.x, cell.y + 1, cell.z) then
				table.insert(free(World.pos(cell.x, cell.y + 1, cell.z)) and spots or tight, cell)
			end
		end
	end
	if #spots == 0 then
		spots = tight
	end
	if #spots == 0 then
		-- no floor yet: come back once there is somewhere to land
		task.delay(5, callAirship, run)
		return
	end
	skyFree = now + C.Airship.gone
	local spot = spots[math.random(#spots)]
	local land = World.pos(spot.x, spot.y + 1, spot.z)
	-- the server only owns the crate; every client flies the airship from these three numbers
	land -= Vector3.new(0, 0.5, 0)
	local crate = Look.block("supply", CFrame.new(land + Vector3.new(0, 90, 0)))
	crate.CanCollide = false
	crate.Name = "Supply"
	crate:SetAttribute("Land", land)
	crate:SetAttribute("Born", W:GetServerTimeNow())
	crate:SetAttribute("Yaw", math.random() * 6.28)
	crate.Parent = World.folder
	if mined == 0 or Rules.phase(C, mined) == Rules.phase(C, math.max(mined - 1, 0)) then
		announce("AIRSHIP INBOUND", "The Drifter is lowering a crate near your base", "ffc145")
	end
	task.delay(C.Airship.land, function()
		if crate.Parent then
			Look.move(crate, CFrame.new(land))
			World.prompt(crate, "Open", "Airship Crate", "supply")
		end
	end)
	task.delay(C.Airship.stay, function()
		crate:Destroy()
	end)
end

----------------------------------------------------------------- shops, chests, gate

-- Which chest a player is looking into, or nil. Its lid is up while anyone is.
local function look(player, cell)
	local d = data[player]
	local old = d.chest
	d.chest = cell
	if old and old ~= cell then
		local busy = false
		for _, other in data do
			busy = busy or other.chest == old
		end
		old.part:SetAttribute("Open", busy or nil)
	end
	if cell then
		if not cell.part:GetAttribute("Open") then
			Sync:FireAllClients("opened", cell.part.Position)
		end
		cell.part:SetAttribute("Open", true)
	end
end

World.onUse = function(player, use, part)
	local d = data[player]
	if not d or not parts(player) then
		return
	end
	if use == "revive" then
		for who, od in data do
			if od.grave == part and who ~= player then
				clearGrave(od)
				if not parts(who) and not resetting then
					od.lives = 1
					who:SetAttribute("Lives", 1)
					task.spawn(spawnPlayer, who)
				end
			end
		end
		return
	end
	if use == "supply" then
		Sync:FireAllClients("opened", part.Position)
	end
	if use == "table" or use == "furnace" then
		Sync:FireClient(player, "open", use == "furnace" and "furnace" or "bag")
	elseif use == "chest" then
		for _, cell in World.cells do
			if cell.part == part then
				if cell.locked then
					toast(player, C.Mobs[C.CryptBoss].title .. " GUARDS THIS", "ff6b5e")
					return
				end
				look(player, cell)
				send(player)
				Sync:FireClient(player, "open", "chest")
				break
			end
		end
	elseif use == "trader" or use == "vending" then
		Sync:FireClient(player, "open", use)
	elseif use == "supply" then
		if part.Parent and not part:GetAttribute("Taken") then
			part:SetAttribute("Taken", true)
			part:Destroy()
			for _ = 1, 3 do
				give(player, Rules.crate(C, mined, math.random()))
			end
			give(player, "emerald", 3)
			spin(player)
		end
	elseif use == "armory" then
		if Inv.take(d.slots, "emerald", C.SpinCost) then
			send(player)
			spin(player)
		else
			toast(player, "YOU NEED " .. C.SpinCost .. " EMERALDS", "ff6b5e")
		end
	elseif use == "gate" then
		if Inv.count(d.slots, "key") == 0 and not W:GetAttribute("Key") then
			toast(player, "LOCKED. " .. C.Mobs[C.KeyBoss].title .. " HAS THE KEY", "ff6b5e")
			return
		end
		Inv.take(d.slots, "key", 1)
		send(player)
		World.unfix(part)
		W:SetAttribute("King", "alive")
		announce("THE CRYPT IS OPEN", "DEFEAT THE " .. C.Mobs[C.CryptBoss].title, "ff4fd8")
		local def = C.Islands[8]
		local x, z = def.x, def.z + 2
		if not World.standable(x, 1, z) then
			for i = 0, 34 do -- the nearest free floor in the throne room
				local a, b = def.x - 3 + i % 7, def.z + i // 7
				if World.standable(a, 1, b) then
					x, z = a, b
					break
				end
			end
		end
		Mobs.spawn(C.CryptBoss, x, 1, z, { guard = true, quest = "king" })
	end
end

----------------------------------------------------------------- fighting

Mobs.onHitPlayer = function(player, dmg)
	local d = data[player]
	local _, _, hum = parts(player)
	if not d or not hum or os.clock() < math.max(d.safe or 0,d.shield or 0) then
		return
	end
	dmg *= 1 - Inv.armor(d.slots)
	if buff(player, "guard") then
		dmg *= 0.75
	end
	hum:TakeDamage(dmg)
	Sync:FireClient(player, "hurt")
end

Mobs.onBang = function(at)
	Sync:FireAllClients("banged", at)
end

local function payAll(n)
	for player in data do
		Progress.add(player, "coins", n)
		toast(player, "+" .. n .. " COINS", "ffc145")
	end
end

Mobs.onKill = function(mob, killer)
	if mob.quest == "king" and W:GetAttribute("King") == "alive" and mob.hp <= 0 then
		W:SetAttribute("King", "dead")
		World.unlockChests()
		announce("YOU DEFEATED THE " .. C.Mobs[C.CryptBoss].title, "Loot the crypt. How long can you last now?", "ffd54a")
		payAll(C.Coins.king)
	end
	if not killer or not data[killer] then
		-- a boss must never take its key into the void
		if mob.quest and #Players:GetPlayers() > 0 and not resetting then
			killer = Players:GetPlayers()[1]
		else
			return
		end
	end
	if killer == mob.lastHit and not mob.spec.animal then
		Progress.add(killer, "kills")
		Progress.add(killer, "coins", C.Coins.kill)
		Progress.step(killer, 4, "First kill")
	end
	for _, f in mob.spec.food or {} do
		give(killer, f[1], f[2])
	end
	if mob.spec.gems > 0 then
		give(killer, "emerald", mob.spec.gems)
		if math.random() < C.AmmoDrop.chance then
			give(killer, "ammo", math.random(C.AmmoDrop.low, C.AmmoDrop.high))
		end
	end
	if mob.spec.boss and not mob.quest then
		announce(mob.spec.title .. " DEFEATED", "+" .. mob.spec.gems .. " emeralds", "ffd54a")
		payAll(C.Coins.boss)
	end
	if mob.quest == "key" then
		give(killer, "key", 1)
		W:SetAttribute("Key", true)
		announce("CRYPT KEY FOUND", "Unlock the purple crypt", "ffd54a")
	end
end

Moves.fx = function(info)
	Sync:FireAllClients("fx", info)
end
Moves.hit = function(player, dmg, mob)
	Mobs.onHitPlayer(player, dmg, mob)
end
Moves.slow = function(player, time)
	local d = data[player]
	if d and os.clock() >= math.max(d.safe or 0,d.shield or 0) then
		d.slowUntil = math.max(d.slowUntil or 0, os.clock() + time)
		local _, _, hum = parts(player)
		if hum then
			hum:SetAttribute("Pace", 0.5)
		end
		Sync:FireClient(player, "chill", time)
	end
end
Moves.push = function(player, velocity, steady)
	if data[player] and os.clock()<(data[player].shield or 0) then return end
	local _, root = parts(player)
	local side = Vector3.new(velocity.X, 0, velocity.Z)
	-- no ground where the blow would send you: it lifts you instead of costing a life
	if root and not steady and side.Magnitude > 1 and not Mobs.floorCell(root.Position + side.Unit * 7) then
		velocity = side * 0.2 + Vector3.new(0, velocity.Y, 0)
	end
	Sync:FireClient(player, "push", { velocity, steady })
end

-- Nobody can be hurt while a boss scene has their camera.
Moves.shelter = function(time)
	for _, d in data do
		d.shield = math.max(d.shield or 0, os.clock() + time)
	end
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include
rayParams.FilterDescendantsInstances = { World.folder, Mobs.folder }

local function finite(v)
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z and v.Magnitude < 1e5
end

local function int(n)
	return type(n) == "number" and n == n and math.abs(n) < 100 and n % 1 == 0
end

local function inReach(root, x, y, z)
	return (World.pos(x, y, z) - root.Position).Magnitude <= C.Reach + 5
end

-- Beams and hull plates are longer than a block: being close to any end of one is enough.
local function nearPiece(root, cell)
	local function near(p)
		if not p or not p:IsA("BasePart") or not p:GetAttribute("At") then
			return false
		end
		local at, half = p.CFrame:PointToObjectSpace(root.Position), p.Size / 2
		return (at - at:Max(-half):Min(half)).Magnitude <= C.Reach + 3
	end
	if near(cell.part) then
		return true
	end
	for _, p in cell.trim or {} do
		if near(p) then
			return true
		end
	end
	return false
end

local function reload(player)
	local d = data[player]
	local s, item = held(player)
	if not item or item.kind ~= "gun" or os.clock() < d.reloadUntil then
		return
	end
	if s.clip >= item.clip or Inv.count(d.slots, "ammo") == 0 then
		return
	end
	d.reloadUntil = os.clock() + item.reload
	d.reloadId = (d.reloadId or 0) + 1
	Sync:FireClient(player, "reload", item.reload)
	local slot, this = d.hold, d.reloadId
	task.delay(item.reload, function()
		if data[player] == d and d.reloadId == this and d.slots[slot] == s then
			local clip, left = Rules.reload(s.clip, Inv.count(d.slots, "ammo"), item.clip)
			Inv.take(d.slots, "ammo", Inv.count(d.slots, "ammo") - left)
			s.clip = clip
			send(player)
		end
	end)
end

-- Now and then something climbs out of your block, like in Minecraft: animals, and later curses.
-- A chest is gone: its items lie where it stood, and nobody keeps looking into it.
World.onSpill = function(cell)
	for _, item in cell.slots do
		if item then
			Drops.spawn(World.pos(cell.x, cell.y, cell.z), item.id, item.n, cell.by)
		end
	end
	for player, d in data do
		if d.chest == cell then
			d.chest = nil
			Sync:FireClient(player, "shut")
			send(player)
		end
	end
end

local function climbOut(x, y, z)
	local roll, animals = math.random(), 0
	for _, m in Mobs.list do
		animals += m.spec.animal and 1 or 0
	end
	local kind
	if roll < C.BlockAnimal then
		kind = animals < 14 and farmKind() or nil
	elseif roll < C.BlockAnimal + C.BlockCurse and Rules.phase(C, mined) > 1 and Mobs.count() < C.MaxZombies then
		kind = Rules.waveKind(C, math.max(Mobs.night, 1), math.random())
	end
	if not kind then
		return
	end
	-- beside you when there is floor, else on the block itself
	local spots = {}
	for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
		if World.standable(x + d[1], y + 1, z + d[2]) then
			table.insert(spots, { x + d[1], z + d[2] })
		end
	end
	local at = #spots > 0 and spots[math.random(#spots)] or World.standable(x, y + 1, z) and { x, z }
	if at then
		Mobs.spawn(kind, at[1], y + 1, at[2])
	end
end

local PICKS = { "WOOD", "STONE", "IRON", "HULL" }
local Do = {}
Limitless.install(Do,data,parts,Sync)
require(script.Parent.HeroPowers).install(Do, data, parts, Sync)

function Do.dig(player, x, y, z)
	local d = data[player]
	local _, root = parts(player)
	if not (root and int(x) and int(y) and int(z)) then
		return
	end
	local cell = World.get(x, y, z)
	if not cell or cell.fixed or cell.inside or not (inReach(root, x, y, z) or nearPiece(root, cell)) then
		return
	end
	-- the server's own clock decides: only the time since this player's last message counts
	local now = os.clock()
	local spent = d.digCell == cell and math.min(now - d.digAt, C.DigGap) or 0
	d.digCell, d.digAt = cell, now
	local s = held(player)
	local time = Rules.digTime(C, s and s.id, cell.id) / (buff(player, "dig") and 1.4 or 1)
	if not World.hurt(cell, cell.max * spent / time, player) and cell.hp > cell.max * 0.03 then
		return
	end
	d.digCell = nil
	local id = cell.id
	local at = World.pos(x, y, z)
	Sync:FireAllClients("broke", { at, id, cell.home ~= nil })
	local yields = Rules.harvests(C, s and s.id, id)
	if not yields then
		toast(player, C.Items[id].name .. " NEEDS A " .. PICKS[C.Items[id].tier] .. " PICKAXE", "ff6b5e")
	end
	if cell.home then
		local h = homes[cell.home]
		h.broken += 1
		if id == "crate" then
			local prize, n = Rules.crate(C, mined, math.random())
			Drops.spawn(at, prize, n, player)
		elseif id == "vault" then
			h.vaultAt = h.broken
			spin(player)
		elseif yields then
			Drops.spawn(at, C.Items[id].drop or id, C.Items[id].amount or 1, player)
		end
		setMined(mined + 1)
		d.dug = (d.dug or 0) + 1
		if d.dug % C.Coins.blocks == 0 then
			Progress.add(player, "coins", 1)
		end
		Progress.step(player, 1, "First block")
		setHome(cell.home, h.next)
		d.digCell, d.digAt = h.cell, now -- keep holding and the next one is already being dug
		if h.broken > #C.Opening then
			climbOut(x, y, z)
		end
	else
		World.remove(cell)
		if id ~= "leaves" then
			local item = C.Items[id]
			if yields and not item.nodrop then
				-- natural ore gives what the home block gives; ore you placed yourself comes back as it was
				Drops.spawn(at, cell.wild and item.drop or id, cell.wild and item.amount or 1, player)
			end
		elseif math.random() < 0.2 then
			Drops.spawn(at, "stick", 1, player)
		end
	end
end

function Do.undig(player)
	data[player].digCell = nil
	World.heal(player)
end

-- A right click on a chest. The F prompt does the same.
function Do.openchest(player, x, y, z)
	local _, root = parts(player)
	if not (root and int(x) and int(y) and int(z)) or not inReach(root, x, y, z) then
		return
	end
	local cell = World.get(x, y, z)
	if cell and cell.id == "chest" and cell.part and data[player].chest ~= cell then
		World.onUse(player, "chest", cell.part)
	end
end

function Do.place(player, x, y, z, yaw)
	local d = data[player]
	local _, root = parts(player)
	-- up to half a second early is fine: lag bunches messages up, the average pace still holds
	if not (root and int(x) and int(y) and int(z)) or os.clock() < d.nextPlace - 0.5 then
		return
	end
	local s, item = held(player)
	if not item or item.kind ~= "block" or World.get(x, y, z) or not inReach(root, x, y, z) then
		return
	end
	if math.abs(x) > 99 or math.abs(z) > 99 or y < -22 or y > 30 then
		return
	end
	local touching = World.solid(x, y - 1, z)
	if not item.thin then
		touching = touching
			or World.solid(x, y + 1, z)
			or World.solid(x + 1, y, z)
			or World.solid(x - 1, y, z)
			or World.solid(x, y, z + 1)
			or World.solid(x, y, z - 1)
	end
	if not touching then
		return
	end
	if not item.thin then
		local p = World.pos(x, y, z)
		for _, other in Players:GetPlayers() do
			local _, r = parts(other)
			if r then
				local gap = r.Position - p
				if math.abs(gap.X) < 2.8 and math.abs(gap.Z) < 2.8 and gap.Y > -4.4 and gap.Y < 4.9 then
					return
				end
			end
		end
		if Rules.inBody(C, p, Mobs.folder:GetChildren()) then
			return
		end
	end
	d.nextPlace = math.max(d.nextPlace, os.clock()) + 0.15
	local id = s.id
	World.set(x, y, z, id, int(yaw) and yaw * 90 or 0, { by = player })
	s.n -= 1
	if s.n <= 0 then
		d.slots[d.hold] = false
		showHeld(player)
	end
	Sync:FireAllClients("placed", { World.pos(x, y, z), id })
	send(player)
	return true
end

function Do.use(player)
	local d = data[player]
	local _, _, hum = parts(player)
	local s, item = held(player)
	if not hum or not item or os.clock() < d.nextEat then
		return
	end
	if item.kind == "food" and d.hunger < 99 then
		d.hunger = math.min(d.hunger + item.food, 100)
	elseif item.kind == "heal" and hum.Health < hum.MaxHealth then
		hum.Health = math.min(hum.Health + item.heal, hum.MaxHealth)
	else
		return
	end
	d.nextEat = os.clock() + 0.6
	s.n -= 1
	if s.n <= 0 then
		d.slots[d.hold] = false
		showHeld(player)
	end
	player:SetAttribute("Hunger", d.hunger)
	Sync:FireClient(player, "ate")
	send(player)
end

function Do.hold(player, slot)
	if int(slot) and slot >= 1 and slot <= 9 then
		local d = data[player]
		if d.hold == slot then
			return -- picking the gun you hold must not skip its reload
		end
		d.hold = slot
		d.reloadUntil = 0
		d.reloadId = (d.reloadId or 0) + 1 -- putting a gun away calls its reload off
		showHeld(player)
	end
end

-- Tell the shooter what one attack did: "body", "head" or "kill". The best of its hits wins.
local BEST = { body = 1, head = 2, kill = 3 }
local function strike(player, hits, heads, push)
	local result
	for mob, dmg in hits do
		if Mobs.damage(mob, dmg, player, push(dmg)) > 0 then
			local kind = not Mobs.list[mob.box] and "kill" or heads[mob] and "head" or "body"
			if not result or BEST[kind] > BEST[result] then
				result = kind
			end
		end
	end
	if result then
		Sync:FireClient(player, "hit", result)
	end
end

function Do.shoot(player, aim)
	local d = data[player]
	local char, root = parts(player)
	local s, item = held(player)
	local now = os.clock()
	if not root or not item or item.kind ~= "gun" or not finite(aim) then
		return
	end
	if now < d.nextShot or now < d.reloadUntil then
		return
	end
	if s.clip <= 0 then
		reload(player)
		return
	end
	d.nextShot = now + item.rate * 0.85
	s.clip -= 1
	local head = char:FindFirstChild("Head")
	local from = head and head.Position or root.Position + Vector3.new(0, 1.5, 0)
	if (aim - from).Magnitude < 0.5 then
		return
	end
	local dir = (aim - from).Unit
	local ends, hits, heads = {}, {}, {}
	for _ = 1, item.pellets or 1 do
		local spread = item.spread or 0
		local jitter = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2 * spread
		local way = (dir + jitter).Unit * item.range
		local hit = W:Raycast(from, way, rayParams)
		table.insert(ends, hit and hit.Position or from + way)
		local mob = hit and Mobs.list[hit.Instance]
		-- a ray that starts inside a zombie would miss it, so check anything right in your face first
		for _, m in Mobs.list do
			local gap = m.box.Position - from
			local flat = Vector3.new(gap.X, 0, gap.Z)
			if
				flat.Magnitude < 1.7 * m.spec.size + 0.6
				and math.abs(gap.Y) < m.box.Size.Y * 0.7
				and dir:Dot(flat) > -0.2
			then
				mob = m
			end
		end
		if mob then
			local headshot = not mob.spec.animal
				and hit
				and mob.box == hit.Instance
				and hit.Position.Y > hit.Instance.Position.Y + hit.Instance.Size.Y * 0.26
			heads[mob] = heads[mob] or headshot or nil
			hits[mob] = (hits[mob] or 0) + item.dmg * (headshot and 1.6 or 1)
		end
	end
	strike(player, hits, heads, function(dmg)
		return Vector3.new(dir.X, 0, dir.Z) * math.min(dmg * 0.45, 22)
	end)
	Sync:FireAllClients("shot", { player, s.id, ends })
	send(player)
	if s.clip <= 0 then
		reload(player)
	end
end

function Do.swing(player, aim)
	local d = data[player]
	local _, root = parts(player)
	if not root or not finite(aim) or os.clock() < d.nextShot then
		return
	end
	d.nextShot = os.clock() + 0.36
	local _, item = held(player)
	local dmg = item and item.dmg and item.kind == "tool" and item.dmg or 9
	local look = aim - root.Position
	look = look.Magnitude > 0.1 and look.Unit or root.CFrame.LookVector
	local best, bestScore
	for _, mob in Mobs.list do
		local gap = mob.box.Position - root.Position
		local reach = 9 + mob.spec.size * 2.2
		if gap.Magnitude < reach then
			local score = gap.Unit:Dot(look) - gap.Magnitude * 0.03
			if gap.Unit:Dot(look) > 0.45 and (not bestScore or score > bestScore) then
				best, bestScore = mob, score
			end
		end
	end
	if best then
		strike(player, { [best] = dmg }, {}, function()
			return Vector3.new(look.X, 0, look.Z) * 24
		end)
	end
end

function Do.reload(player)
	reload(player)
end

local function slotRef(d, i)
	if not int(i) then
		return nil
	end
	if i >= 1 and i <= C.SlotCount then
		return d.slots, i
	end
	return nil
end

function Do.move(player, from, to, half, expected, quantity)
	local d = data[player]
	local function ref(i)
		if type(i) == "number" and i > 100 and i <= 100 + C.ChestSlots and i % 1 == 0 then
			local c = d.chest
			local _, root = parts(player)
			if c and root and World.get(c.x, c.y, c.z) == c and inReach(root, c.x, c.y, c.z) then
				return c.slots, i - 100
			end
			return nil
		end
		return slotRef(d, i)
	end
	local a, i = ref(from)
	local b, j = ref(to)
	if a and b then
		if expected and (not a[i] or a[i].id~=expected or a[i].n~=quantity) then send(player) return end
		Inv.move(a, i, b, j, half == true or int(half) and half >= 1 and half)
		showHeld(player)
		send(player)
		for other, od in data do
			if d.chest and od.chest == d.chest then
				send(other)
			end
		end
	end
end

function Do.close(player)
	look(player, nil)
	send(player)
end

local function near(player, id)
	local _, root = parts(player)
	if not root then
		return false
	end
	for _, cell in World.cells do
		if cell.id == id and (cell.part.Position - root.Position).Magnitude < 16 then
			return true
		end
	end
	return false
end

-- times: how many to make at once. prefer: the slots the ingredients were picked from.
function Do.craft(player, index, times, prefer)
	local d = data[player]
	local recipe = type(index) == "number" and C.Recipes[index]
	if not recipe then
		return
	end
	if recipe.near and not near(player, recipe.near) then
		toast(player, "STAND NEAR A " .. string.upper(C.Items[recipe.near].name), "ff6b5e")
		return
	end
	times = int(times) and math.clamp(times, 1, 64) or 1
	for id, n in recipe.need do
		times = math.min(times, Inv.count(d.slots, id) // n)
		if times < 1 then
			toast(player, "MISSING " .. string.upper(C.Items[id].name), "ff6b5e")
			return
		end
	end
	local first = {}
	if type(prefer) == "table" then
		for k = 1, math.min(#prefer, 40) do
			if int(prefer[k]) and prefer[k] >= 1 and prefer[k] <= C.SlotCount then
				table.insert(first, prefer[k])
			end
		end
	end
	for id, n in recipe.need do
		Inv.take(d.slots, id, n * times, first)
	end
	give(player, recipe.out, recipe.n * times)
	player:SetAttribute("Made_" .. recipe.out, true)
	showHeld(player)
end

local function nearUse(player, use)
	local _, root = parts(player)
	for _, model in World.islands do
		for _, p in model:GetChildren() do
			if root and p:GetAttribute("Use") == use and (p.Position - root.Position).Magnitude < 22 then
				return true
			end
		end
	end
	return false
end

function Do.buy(player, rank, i)
	local d = data[player]
	local shelf = type(rank) == "number" and C.Trader[rank]
	local offer = shelf and type(i) == "number" and shelf.items[i]
	if not offer or Rules.traderRank(C, d.spent) < rank or not nearUse(player, "trader") then
		return
	end
	if not Inv.take(d.slots, "emerald", offer[3]) then
		toast(player, "NOT ENOUGH EMERALDS", "ff6b5e")
		return
	end
	local before = Rules.traderRank(C, d.spent)
	d.spent += offer[3]
	give(player, offer[1], offer[2])
	if Rules.traderRank(C, d.spent) > before then
		toast(player, "TRADER RANK UP", "ffd54a")
	end
end

function Do.drink(player, i)
	local d = data[player]
	local drink = type(i) == "number" and C.Drinks[i]
	if not drink or not nearUse(player, "vending") then
		return
	end
	if not Inv.take(d.slots, "emerald", drink.cost) then
		toast(player, "NOT ENOUGH EMERALDS", "ff6b5e")
		return
	end
	d.buffs[drink.id] = os.clock() + drink.time
	player:SetAttribute("Buff_" .. drink.id, W:GetServerTimeNow() + drink.time)
	toast(player, drink.name .. ": " .. drink.text, "8ef07a")
	send(player)
end

function Do.skip(player)
	if W:GetAttribute("Phase") ~= "Day" then
		return
	end
	data[player].vote = not data[player].vote
	local votes, total = 0, 0
	for _, d in data do
		total += 1
		votes += d.vote and 1 or 0
	end
	W:SetAttribute("Votes", votes)
	if votes >= total then
		startNight()
	end
end

-- Takes a player out of the run. Their home block stays for whoever comes next.
local function quit(player)
	World.heal(player)
	if data[player] then
		look(player, nil)
		clearGrave(data[player])
	end
	local _, h = home(player)
	if h then
		h.owner = nil
		if h.cell then
			h.cell.part:SetAttribute("Home", 0)
			h.cell.part:SetAttribute("HomeName", "")
		end
	end
	data[player], dirty[player] = nil, nil
end

-- A squad's run begins in this server. The first one in gets a clean world with their modifiers.
local played = false
local function begin(squad, mods)
	if next(data) == nil then
		resetting = true
		Lobby.apply(mods)
		if played then
			freshRun()
		end
		played, resetting = true, false
		startDay(1)
	end
	for _, player in squad do
		Lobby.leave(player)
		task.spawn(function()
			pcall(player.RequestStreamAroundAsync, player, World.pos(0, 1, 0), 5)
			if player.Parent then
				player:SetAttribute("Lobby", false)
				join(player)
			end
		end)
	end
end

local arrived = {}
local function arrive(player)
	if arrived[player] then
		return
	end
	arrived[player] = true
	local sent = Lobby.match and player:GetJoinData().TeleportData
	sent = type(sent) == "table" and sent or {}
	Progress.join(player, function()
		task.spawn(SkinStore.join, player) -- needs to know what you own
		if data[player] and not resetting then
			giveKit(player)
			local hero = type(sent.heroes) == "table" and sent.heroes[tostring(player.UserId)]
			if hero then
				Do.hero(player, hero == true and "Gojo" or hero) -- it checks your best night itself
			end
		end
	end)
	-- for testing: set the attribute SkipLobby on Workspace and Studio goes straight into a run
	if Lobby.match or RunService:IsStudio() and W:GetAttribute("SkipLobby") then
		begin({ player }, Lobby.clean(sent.mods))
	else
		Lobby.enter(player)
	end
end

function Do.lobby(player)
	if Lobby.match then
		Lobby.goHome(player)
		return
	end
	Lobby.hero[player] = data[player].gojo or nil
	quit(player)
	for name in player:GetAttributes() do
		if string.sub(name, 1, 5) == "Made_" or string.sub(name, 1, 5) == "Buff_" or string.sub(name, 1, 9) == "Technique" then
			player:SetAttribute(name, nil)
		end
	end
	Lobby.enter(player)
end

-- The test buttons in the skins menu. They hand out guns, so only Studio and the place's owner may use them.
local NO = {
	owned = "YOU ALREADY OWN IT",
	poor = "NOT ENOUGH COINS",
	busy = "STILL LOADING. TRY AGAIN",
	failed = "COULD NOT BUY IT. NO COINS WERE TAKEN",
}
local function buySkin(player, gun, name)
	local price = type(name) == "string" and C.SkinPrices[name]
	if not price or type(gun) ~= "string" or not Skins.model(gun, name) then
		return
	end
	local ok, why = Progress.buy(player, name, price)
	if ok then
		SkinStore.equip(player, gun, name)
	end
	Sync:FireClient(player, "bought", { ok = ok, text = NO[why] })
end

local function skinTest(player, what, gun)
	if not RunService:IsStudio() and not (game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId) then
		return
	end
	if what == "coins" then
		if RunService:IsStudio() then
			Progress.add(player, "coins", 25000)
		end
		return
	end
	if what == "reload" then
		local s, item = held(player)
		if item and item.kind == "gun" then
			s.clip = 0
			send(player)
			reload(player)
		end
		return
	end
	if what ~= "give" or type(gun) ~= "string" or not C.Items[gun] or C.Items[gun].kind ~= "gun" then
		return
	end
	if Lobby.inside[player] then
		if not RunService:IsStudio() then
			toast(player, "START A RUN FIRST", "ff6b5e")
			return
		end
		begin({ player }, {}) -- straight into a run of your own
		local start = os.clock()
		repeat
			task.wait(0.2)
		until data[player] and parts(player) or not player.Parent or os.clock() - start > 15
	end
	local d = data[player]
	if not d then
		return
	end
	local at, free
	for i, s in d.slots do
		if s and s.id == gun then
			at = at or i
		elseif not s then
			free = free or i
		end
	end
	if not at and not free then
		toast(player, "BAG FULL. MAKE ROOM FOR " .. string.upper(C.Items[gun].name), "ff6b5e")
		return
	end
	if not at then
		at = free
		d.slots[at] = { id = gun, n = 1, clip = C.Items[gun].clip }
	end
	if at > 9 then -- bring it to the hotbar
		d.slots[at], d.slots[d.hold] = d.slots[d.hold], d.slots[at]
		at = d.hold
	end
	d.slots[at].clip = C.Items[gun].clip
	if Inv.count(d.slots, "ammo") < 100 then
		Inv.add(d.slots, "ammo", 200)
	end
	d.hold, d.reloadUntil, d.reloadId = at, 0, (d.reloadId or 0) + 1
	showHeld(player)
	send(player)
	Sync:FireClient(player, "testgun", { at, gun })
end

-- The admin panel. Only the user ids in Config.Admins get past the first line, whatever a client sends.
local function admin(player, what, arg)
	if not table.find(C.Admins, player.UserId) then
		return
	end
	if what == "coins" then
		if type(arg) ~= "number" or arg % 1 ~= 0 or arg < 1 or arg > 100000 then
			return
		end
		if not Progress.loaded(player) then
			toast(player, "STILL LOADING. TRY AGAIN", "ff6b5e")
			return
		end
		Progress.add(player, "coins", arg)
		toast(player, "+" .. Rules.commas(arg) .. " COINS", "ffc145")
	elseif what == "boss" then
		local spec = type(arg) == "string" and C.Mobs[arg]
		if not spec or not spec.boss then
			return
		end
		local _, root = parts(player)
		if not data[player] or not root or resetting then
			toast(player, data[player] and "WAIT UNTIL YOU ARE BACK ON YOUR FEET" or "START A RUN FIRST", "ff6b5e")
			return
		end
		local up = 0
		for _, mob in Mobs.list do
			up += mob.spec.boss and 1 or 0
		end
		if up >= 6 then
			toast(player, "TOO MANY BOSSES. KILL ONE FIRST", "ff6b5e")
			return
		end
		-- a few blocks from you when there is floor, else wherever curses climb up
		local x, y, z = Mobs.floorCell(root.Position - Vector3.new(0, 1, 0))
		local spots = {}
		for dx = -6, x and 6 or -7 do
			for dz = -6, 6 do
				if math.max(math.abs(dx), math.abs(dz)) >= 3 and World.standable(x + dx, y, z + dz) then
					table.insert(spots, { x + dx, y, z + dz })
				end
			end
		end
		local cell = #spots > 0 and spots[math.random(#spots)] or Mobs.spawnCell()
		if cell then
			Mobs.spawn(arg, cell[1], cell[2], cell[3])
			toast(player, spec.title .. " SPAWNED", "ffc145")
		else
			toast(player, "NO FLOOR FOR A BOSS HERE", "ff6b5e")
		end
	end
end

-- A player's own game saw them fall out of the world before the server did. It only ever costs them a life.
Do.void = function(player)
	local d = data[player]
	local char, root, hum = parts(player)
	if root and not d.falling and os.clock() - (d.landed or 0) > 1 then
		plunge(player, d, char, root, hum)
	end
end

local HANDS = { dig = true, place = true, shoot = true, swing = true } -- not while you fall out of the world
Action.OnServerEvent:Connect(function(player, name, ...)
	if name == "ready" then
		arrive(player)
	elseif name == "skin" then
		SkinStore.equip(player, ...)
	elseif name == "buyskin" then
		buySkin(player, ...)
	elseif name == "skintest" then
		skinTest(player, ...)
	elseif name == "admin" then
		admin(player, ...)
	elseif Lobby.inside[player] then
		Lobby.act(player, name, ...)
	elseif type(name) == "string" and Do[name] and data[player] and not resetting then
		local done = not (data[player].falling and HANDS[name]) and Do[name](player, ...)
		if name == "place" and not done then
			local x, y, z = ...
			if int(x) and int(y) and int(z) then
				Sync:FireClient(player, "unplaced", World.pos(x, y, z))
			end
		end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	quit(player)
	Progress.leave(player)
	SkinStore.leave(player)
	arrived[player] = nil
end)

----------------------------------------------------------------- clock

Lobby.start({
	begin = begin,
	dress = Limitless.dress,
	tell = function(player, name, info)
		Sync:FireClient(player, name, info)
	end,
})
W:SetAttribute("King", "")
W:SetAttribute("Key", false)
setMined(0)
startDay(1)

local mobClock, slow = 0, 0
RunService.Heartbeat:Connect(function(dt)
	mobClock += dt
	slow += dt
	if mobClock >= 1 / 15 then
		Mobs.step(math.min(mobClock, 0.2))
		World.healIdle()
		Drops.step()
		mobClock = 0
	end
	for player in dirty do
		local d = data[player]
		if d then
			for id, n in d.waiting do
				local left = Inv.add(d.slots, id, n)
				if left < n then
					d.waiting[id] = left > 0 and left or nil
					toast(player, "+" .. (n - left) .. " " .. C.Items[id].name)
					showHeld(player)
				end
			end
			player:SetAttribute("Armor", Inv.armor(d.slots))
			Sync:FireClient(player, "inv", { slots = d.slots, chest = d.chest and d.chest.slots, spent = d.spent })
		end
	end
	table.clear(dirty)
	if slow < 0.25 then
		return
	end
	local step = slow
	slow = 0
	local anyoneIn, anyoneUp = false, false
	local now2 = os.clock()
	for player, d in data do
		anyoneIn = true
		local char, root, hum = parts(player)
		if d.chest and not (root and inReach(root, d.chest.x, d.chest.y, d.chest.z)) then
			look(player, nil) -- walked off or died
			Sync:FireClient(player, "shut")
			send(player)
		end
		if root then
			d.hunger = math.max(d.hunger - C.HungerPerSecond * step, 0)
			player:SetAttribute("Hunger", d.hunger)
			if d.hunger > 55 and hum.Health < hum.MaxHealth then
				hum.Health = math.min(hum.Health + 1.2 * step, hum.MaxHealth)
			elseif d.hunger <= 0 then
				hum:TakeDamage(1.2 * step)
			end
			local pace = (buff(player, "speed") and 1.2 or 1) * (now2 < (d.slowUntil or 0) and 0.5 or 1)
			hum:SetAttribute("Pace", pace)
			local v = root.AssemblyLinearVelocity
			if Vector3.new(v.X, 0, v.Z).Magnitude > C.Walk * pace * 1.15 then
				d.hunger = math.max(d.hunger - C.SprintHunger * step, 0)
			end
			if root.Position.Y < C.VoidY and not d.falling then
				plunge(player, d, char, root, hum)
			end
		end
		if root or d.lives > 0 then
			anyoneUp = true
		end
	end
	if resetting then
		return
	end
	if not anyoneIn then
		-- nobody is playing yet: hold the clock at the start of the day
		phase("Day", C.FirstDay)
		airshipAt = os.clock() + C.FirstDay * 0.2
		return
	end
	if not anyoneUp then
		task.spawn(resetRun)
		return
	end
	local now = os.clock()
	if W:GetServerTimeNow() >= dayStart + dayLength then
		if W:GetAttribute("Phase") == "Day" then
			startNight()
		else
			startDay(W:GetAttribute("Day") + 1)
		end
	elseif W:GetAttribute("Phase") == "Night" then
		local left = dayStart + dayLength - W:GetServerTimeNow()
		if bossKind and now >= bossAt then
			local cell = Mobs.spawnCell()
			if cell then
				Mobs.spawn(bossKind, cell[1], cell[2], cell[3])
				bossKind = nil
			end
		end
		if hunterAt and now >= hunterAt then
			local cell = Mobs.spawnCell()
			if cell then
				hunterAt = nil
				local h = C.Hunters[(Mobs.night - 1) % #C.Hunters + 1]
				Mobs.spawn(h[1], cell[1], cell[2], cell[3], { hunter = h[2], tough = h[3] })
				Sync:FireAllClients("hunter", h[2])
			end
		end
		local up, crew = Mobs.count(), #Players:GetPlayers()
		if up <= (Mobs.night >= C.Wave.overlap and crew or 0) then
			nextSpawn = math.min(nextSpawn, now + C.Wave.breather) -- nearly clear: the next group is on its way
		end
		if waveLeft > 0 and now >= nextSpawn and left > 15 then
			nextSpawn = now + C.Wave.longest
			for _ = 1, math.min(Rules.groupSize(Mobs.night, crew), waveLeft, C.MaxZombies - up) do
				local cell = Mobs.spawnCell()
				if not cell then
					nextSpawn = now + 1
					break
				end
				waveLeft -= 1
				Mobs.spawn(Rules.waveKind(C, Mobs.night, math.random()), cell[1], cell[2], cell[3])
			end
		elseif waveLeft == 0 and up == 0 and not hunterAt and not bossKind and not clearing and left > C.Wave.dawn then
			clearing = true
			dayLength = W:GetServerTimeNow() - dayStart + C.Wave.dawn
			W:SetAttribute("Length", dayLength)
			W:SetAttribute("Ends", dayStart + dayLength)
		end
	elseif airshipAt and now >= airshipAt then
		airshipAt = nil
		callAirship()
	end
end)
