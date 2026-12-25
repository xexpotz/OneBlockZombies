-- The block grid. Every solid thing is a cell; parts are only how a cell looks.
local ServerStorage = game:GetService("ServerStorage")
local Shared = game:GetService("ReplicatedStorage").Shared
local C = require(Shared.Config)
local Look = require(Shared.Look)
local Set = require(Shared.BlockSet)
local Inv = require(script.Parent.Inventory)
local B = C.Block

local World = { cells = {}, torches = {}, islands = {}, onUse = nil :: any }
local folder = Instance.new("Folder")
folder.Name = "World"
folder.Parent = workspace
World.folder = folder

local templates = workspace:FindFirstChild("Islands")
if templates then
	templates.Parent = ServerStorage
end

function World.key(x, y, z)
	return (x + 128) + (y + 32) * 256 + (z + 128) * 32768
end
local key = World.key

function World.pos(x, y, z)
	return Vector3.new(x * B, C.BaseY + y * B, z * B)
end

function World.cellAt(p)
	return math.round(p.X / B), math.round((p.Y - C.BaseY) / B), math.round(p.Z / B)
end

function World.get(x, y, z)
	return World.cells[key(x, y, z)]
end

function World.solid(x, y, z)
	local c = World.cells[key(x, y, z)]
	return c ~= nil and not c.thin
end

local function prompt(part, text, object, use)
	local p = Instance.new("ProximityPrompt")
	p.ActionText, p.ObjectText = text, object
	p.KeyboardKeyCode, p.GamepadKeyCode = Enum.KeyCode.F, Enum.KeyCode.ButtonX
	p.MaxActivationDistance, p.HoldDuration, p.RequiresLineOfSight = 12, 0, false
	p.ClickablePrompt = false -- a mouse click always shoots or digs; phones can still tap the prompt
	p.Parent = part
	p.Triggered:Connect(function(player)
		if World.onUse then
			World.onUse(player, use, part)
		end
	end)
	return p
end
World.prompt = prompt

local USABLE = {
	table = { "Craft", "Crafting Table" },
	furnace = { "Smelt", "Furnace" },
	chest = { "Open", "Chest" },
}

-- Put a breakable block in the grid.
function World.set(x, y, z, id, yaw, extra)
	local item = C.Items[id]
	local part = Look.block(id, CFrame.new(World.pos(x, y, z)) * CFrame.Angles(0, math.rad(yaw or 0), 0))
	local cell = { id = id, part = part, x = x, y = y, z = z, hp = item.hp, max = item.hp, thin = item.thin }
	for k, v in extra or {} do
		cell[k] = v
	end
	part.CanCollide = not item.thin
	World.cells[key(x, y, z)] = cell
	if id == "torch" or id == "lamp" then
		World.torches[cell] = true
	end
	local use = USABLE[id]
	if use then
		prompt(part, use[1], use[2], id)
		part:SetAttribute("Cell", key(x, y, z))
	end
	if id == "chest" then
		cell.slots = table.create(C.ChestSlots, false)
	end
	part.Parent = folder
	return cell
end

-- Islands are made of the same breakable cells as everything else (cell.wild). A block with no open side
-- has no part, only cell.inside = its model; it gets one the moment a block beside it goes.
local N6 = { { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 } }
local function show(cell)
	local part = Set.mesh(cell.inside)
	cell.inside = nil
	Look.move(part, CFrame.new(World.pos(cell.x, cell.y, cell.z)))
	part.Name = cell.id
	part.Parent = cell.skin
	cell.part = part
end

local touching = OverlapParams.new()
touching.FilterType = Enum.RaycastFilterType.Include
touching.FilterDescendantsInstances = { folder }
-- Props block the cells they stand in. Free the ones nothing stands in any more.
local function freeCells(lo, hi)
	local x1, y1, z1 = World.cellAt(lo)
	local x2, y2, z2 = World.cellAt(hi)
	for x = x1, x2 do
		for y = y1, y2 do
			for z = z1, z2 do
				local k = key(x, y, z)
				local c = World.cells[k]
				if c == nil or (c.fixed and c.ghost) then
					local filled = false
					for _, p in workspace:GetPartBoundsInBox(CFrame.new(World.pos(x, y, z)), Vector3.one * 3, touching) do
						filled = filled or p.CanCollide and p:GetAttribute("At") ~= nil
					end
					if not filled then
						World.cells[k] = nil
					elseif not c then
						World.cells[k] = { fixed = true, ghost = true, x = x, y = y, z = z }
					end
				end
			end
		end
	end
end

function World.remove(cell)
	World.cells[key(cell.x, cell.y, cell.z)] = nil
	World.torches[cell] = nil
	local boxes = {}
	local function drop(p)
		if p:IsA("BasePart") and p.CanCollide and p:GetAttribute("At") then
			local cf, s = p.CFrame, p.Size / 2
			local half = cf.RightVector:Abs() * s.X + cf.UpVector:Abs() * s.Y + cf.LookVector:Abs() * s.Z
			table.insert(boxes, { p.Position - half, p.Position + half })
		end
		p:Destroy()
	end
	if cell.part then
		drop(cell.part)
	end
	for _, p in cell.trim or {} do
		drop(p)
	end
	for _, b in boxes do
		freeCells(b[1], b[2])
	end
	for _, d in N6 do
		local c = World.cells[key(cell.x + d[1], cell.y + d[2], cell.z + d[3])]
		if c and c.inside then
			show(c)
		end
	end
	if cell.slots and World.onSpill then
		World.onSpill(cell) -- a chest never takes its contents with it, whoever broke it
	end
end

local digs = {} -- [player] = { cell, amount, at }: damage that heals once that player stops digging
local function showDamage(cell)
	if not cell.part then
		return
	end
	cell.part:SetAttribute("Crack", cell.hp < cell.max and math.clamp(1 - cell.hp / cell.max, 0, 1) or nil)
end

-- Take back what this player did to a block that is still standing. Damage by others stays.
function World.heal(player)
	local d = digs[player]
	digs[player] = nil
	if d and World.cells[key(d.cell.x, d.cell.y, d.cell.z)] == d.cell then
		d.cell.hp = math.min(d.cell.hp + d.amount, d.cell.max)
		showDamage(d.cell)
	end
end

-- Digging counts only while it goes on: a player who falls silent loses the progress too.
function World.healIdle()
	for player, d in digs do
		if os.clock() - d.at > 0.8 then
			World.heal(player)
		end
	end
end

-- player: who is digging, or nil for damage that stays, like a monster's.
function World.hurt(cell, amount, player)
	if player then
		if digs[player] and digs[player].cell ~= cell then
			World.heal(player)
		end
		local d = digs[player] or { cell = cell, amount = 0 }
		d.amount += amount
		d.at = os.clock()
		digs[player] = d
	end
	cell.hp -= amount
	showDamage(cell)
	return cell.hp <= 0
end

function World.lit(x, y, z)
	for t in World.torches do
		local r = C.TorchSafeCells * (t.id == "lamp" and 2 or 1)
		if math.abs(t.x - x) <= r and math.abs(t.z - z) <= r and math.abs(t.y - y) <= 3 then
			return true
		end
	end
	return false
end

local function cellsOf(part, fn)
	local half = part.Size / 2 - Vector3.new(1.5, 1.4, 1.5)
	local lo, hi = part.Position - half, part.Position + half
	local x1, y1, z1 = World.cellAt(lo)
	local x2, y2, z2 = World.cellAt(hi)
	for x = x1, x2 do
		for y = y1, y2 do
			for z = z1, z2 do
				fn(x, y, z)
			end
		end
	end
end

function World.unfix(part)
	cellsOf(part, function(x, y, z)
		World.cells[key(x, y, z)] = nil
	end)
	part:Destroy()
end

local PROMPTS = {
	trader = { "Trade", "Trader" },
	vending = { "Buy a drink", "Vending Machine" },
	armory = { "Spin for " .. C.SpinCost .. " emeralds", "Gun Drum" },
	gate = { "Unlock", "Crypt Gate" },
}

-- An island's chest is a normal chest with things already in it, spread over random slots.
-- The crypt's stays shut and unbreakable until World.unlockChests.
local function lootChest(part, def)
	local x, y, z = World.cellAt(part.Position)
	local item, locked = C.Items.chest, def.id == "castle"
	local packed = table.create(C.ChestSlots, false)
	for _, l in def.loot or {} do
		Inv.add(packed, l[1], l[2])
	end
	Random.new():Shuffle(packed)
	World.cells[key(x, y, z)] = {
		id = "chest",
		part = part,
		x = x,
		y = y,
		z = z,
		hp = item.hp,
		max = item.hp,
		slots = packed,
		loot = true, -- curses leave it alone
		fixed = locked,
		locked = locked,
	}
	if not locked then
		part.Name = "chest" -- screens only let you dig parts named after an item
	end
	prompt(part, USABLE.chest[1], USABLE.chest[2], "chest")
end

function World.unlockChests()
	for _, cell in World.cells do
		if cell.locked then
			cell.fixed, cell.locked = false, false
			cell.part.Name = "chest"
		end
	end
end

local function wild(id, x, y, z, part, inside, skin)
	local item = C.Items[id]
	local cell = { id = id, part = part, inside = inside, skin = skin, x = x, y = y, z = z, hp = item.hp, max = item.hp }
	cell.wild = true
	cell.loot = true -- curses leave islands alone
	World.cells[key(x, y, z)] = cell
	return cell
end

-- Turn an island's looks into cells. Cube = a whole block. Dig = a beam, slab or prop you can break.
-- The rest is trim that goes with the block it sits on ("Off" = that cell, counted from the island's middle).
local function wildCells(def, model, skin, shown)
	local rest = {}
	for _, p in skin:GetChildren() do
		if p:GetAttribute("Cube") then
			local x, y, z = World.cellAt(p.Position)
			wild(p.Name, x, y, z, p, nil, shown)
		elseif p:GetAttribute("Dig") then
			local o = p:GetAttribute("Off")
			local x, y, z = def.x + o.X, o.Y, def.z + o.Z
			local cell = World.get(x, y, z)
			if not cell or cell.fixed and cell.ghost then
				local open = cell == nil
				cell = wild(p.Name, x, y, z, p, nil, shown)
				cell.ghost, cell.thin = true, open -- no floor to stand on; thin = curses walk past it
			else
				table.insert(rest, p)
			end
			p:SetAttribute("At", Vector3.new(x, y, z))
		elseif p:GetAttribute("Off") then
			table.insert(rest, p)
		elseif p.Name == "Lights" then
			for _, a in p:GetChildren() do
				table.insert(rest, a)
			end
		end
	end
	for _, p in rest do
		local o = p:GetAttribute("Off")
		local cell = o and World.get(def.x + o.X, o.Y, def.z + o.Z)
		if cell and not cell.fixed then
			cell.trim = cell.trim or {}
			table.insert(cell.trim, p)
			if p:GetAttribute("Dig") then
				p.Name = cell.id
			end
		end
	end
	for _, list in model.Inside:GetChildren() do
		local id = list:GetAttribute("Id")
		for x, y, z in list.Value:gmatch("(%-?%d+),(%-?%d+),(%-?%d+)") do
			x, y, z = def.x + tonumber(x), tonumber(y), def.z + tonumber(z)
			if not World.get(x, y, z) then
				wild(id, x, y, z, nil, list.Name, shown)
			end
		end
	end
	model.Inside:Destroy()
end

function World.openIsland(def)
	local source = templates and templates:FindFirstChild(def.id)
	if not source or World.islands[def.id] then
		return
	end
	local model = source:Clone()
	World.islands[def.id] = model
	for _, part in model:GetChildren() do
		local block = part:GetAttribute("Block")
		local use = part:GetAttribute("Use")
		if use == "loot" then
			lootChest(part, def)
			continue
		elseif block then
			local x, y, z = World.cellAt(part.Position)
			local known = C.Items[block]
			local item = known or C.Items.leaves
			local cell = {
				id = known and block or "leaves",
				part = part,
				x = x,
				y = y,
				z = z,
				hp = item.hp,
				max = item.hp,
				thin = item.thin,
			}
			World.cells[key(x, y, z)] = cell
			part.CanCollide = not item.thin
			if block == "torch" then
				World.torches[cell] = true
			end
		elseif part:GetAttribute("Solid") then
			cellsOf(part, function(x, y, z)
				-- a slanted root or a hull fills the cell, but nobody can stand on top of it
				World.cells[key(x, y, z)] = { fixed = true, ghost = not part.CanCollide, x = x, y = y, z = z }
			end)
		end
		if use then
			part:SetAttribute("Island", def.id)
			prompt(part, PROMPTS[use][1], PROMPTS[use][2], use)
		end
	end
	-- the looks follow in small batches, so a big island never freezes the game when it appears
	local skin = model:FindFirstChild("Skin")
	local shown = Instance.new("Folder")
	if skin then
		wildCells(def, model, skin, shown)
		skin.Parent = nil
	end
	model.Parent = folder
	if skin then
		task.spawn(function()
			local pieces = skin:GetChildren()
			shown.Name = "Skin"
			shown.Parent = model
			for i, piece in pieces do
				if model.Parent ~= folder then
					break
				end
				if piece.Parent == skin then -- not broken in the meantime
					piece.Parent = shown
				end
				if i % 300 == 0 then
					task.wait()
				end
			end
			skin:Destroy()
		end)
	end
	return model
end

-- Is there a clear line from here to this body? Solid blocks stop it; torches and decorations do not.
local sight = RaycastParams.new()
sight.FilterType = Enum.RaycastFilterType.Include
sight.FilterDescendantsInstances = { folder }
sight.RespectCanCollide = true
function World.open(from, root)
	for _, up in { 0, 1.5 } do
		if not workspace:Raycast(from, root.Position + Vector3.new(0, up, 0) - from, sight) then
			return true
		end
	end
	return false
end

-- No solid block in this column between two heights.
function World.shaft(x, z, from, to)
	for y = from, to do
		if World.solid(x, y, z) then
			return false
		end
	end
	return true
end

-- A cell you could stand in: floor below, room for a body.
function World.standable(x, y, z)
	local floor = World.cells[key(x, y - 1, z)]
	return floor ~= nil and not floor.thin and not floor.ghost and not World.solid(x, y, z) and not World.solid(x, y + 1, z)
end

-- A random spot on an island's natural ground: hills count, roofs and closed rooms do not.
function World.islandSpot(def, reach)
	reach = reach or def.r - 1
	for try = 1, 60 do
		local dx, dz = math.random(-reach, reach), math.random(-reach, reach)
		if dx * dx + dz * dz <= reach * reach then
			local x, z = def.x + dx, def.z + dz
			for y = 1, 3 do
				if World.standable(x, y, z) then
					-- open sky first; under a tree will do if nothing else turns up
					if try > 40 or World.shaft(x, z, y + 2, 26) then
						return x, y, z
					end
					break
				end
			end
		end
	end
	return nil
end

function World.reset()
	folder:ClearAllChildren()
	World.cells, World.torches, World.islands = {}, {}, {}
end

return World
