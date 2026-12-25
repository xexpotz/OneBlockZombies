-- Chest lids. The server marks a chest "Open" while anyone looks into it. The real chest is one solid
-- block, so while its lid is up it is hidden and a hollow box with a hinged lid stands in its place.
-- Timing is Minecraft's: half a second each way, quick at the start of the swing and slow at the end.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Look = require(Shared:WaitForChild("Look"))
local Art = require(Shared:WaitForChild("PixelArt"))
local Sound = require(script.Parent:WaitForChild("Sound"))
local Chests = {}

local SWING = 0.5 -- seconds from shut to fully open
local ROWS = 6 -- how many of the picture's 16 rows are lid
local MAIN = Look.Blocks.chest[1]
local WIDE = MAIN[1] -- a chest is as wide as it is tall and deep
local HALF = WIDE / 2
local SEAM = HALF - ROWS / 16 * WIDE -- height of the hinge above the chest's middle
local WALL = 0.26 -- how thick the boards are
local BASE = Look.offset(MAIN):Inverse() -- bands and latch are listed from the middle of the cell, not of the chest
local BOARD, FLOOR = "6b4220", "1c120a" -- the wood you see inside; outside, the chest's picture covers it
local M = Enum.Material

local folder = Instance.new("Folder")
folder.Name = "ChestLids"
folder.Parent = workspace
local up = {} -- [chest] = { model, lid = { part, rest }, t }

local function show(chest, on)
	chest:SetAttribute("Lid", not on or nil)
	chest.LocalTransparencyModifier = on and 0 or 1
	for _, p in chest:GetChildren() do
		if p:IsA("BasePart") then
			p.LocalTransparencyModifier = on and 0 or 1
		end
	end
	Art.refresh()
end

local function raise(chest)
	local c = { model = Instance.new("Model"), lid = {}, t = 0 }
	local function add(spec, isLid, base)
		local at = (base or CFrame.identity) * Look.offset(spec)
		local p = Look.part(spec)
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.CFrame = chest.CFrame * at
		p.Parent = c.model
		if isLid then
			table.insert(c.lid, { part = p, rest = CFrame.new(0, -SEAM, -HALF) * at })
		end
		return p
	end
	-- Four walls and a flat board: the lid's board is on top, the box's at the bottom. Ends stop a hair
	-- short of the next wall, so no two faces share a plane and flicker.
	local function shell(from, to, first, isLid)
		local tall, y = to - from - 0.005, (from + to) / 2 + (isLid and -0.0025 or 0.0025)
		local edge, long = HALF - WALL / 2, WIDE - 0.01
		for _, w in {
			{ Enum.NormalId.Front, { long, tall, WALL, 0, y, -edge, BOARD, M.SmoothPlastic } },
			{ Enum.NormalId.Back, { long, tall, WALL, 0, y, edge, BOARD, M.SmoothPlastic } },
			{ Enum.NormalId.Left, { WALL, tall, long, -edge, y, 0, BOARD, M.SmoothPlastic } },
			{ Enum.NormalId.Right, { WALL, tall, long, edge, y, 0, BOARD, M.SmoothPlastic } },
		} do
			Art.slice(add(w[2], isLid), "chest", w[1], first, isLid and ROWS or 16 - ROWS)
		end
		return add({ long, WALL, long, 0, isLid and to - WALL / 2 or from + WALL / 2, 0, isLid and BOARD or FLOOR, M.SmoothPlastic }, isLid)
	end
	shell(-HALF, SEAM, ROWS, false)
	Art.slice(shell(SEAM, HALF, 0, true), "chest", Enum.NormalId.Top, 0, 16)
	-- the same bands and latch as on the shut chest; the band at the seam is a ring, or it would close the lid's hollow
	for i, spec in Look.Blocks.chest do
		if i == 2 then
			local wide, high, y, color, thick = spec[1], spec[2], spec[5], spec[7], 0.1
			local at = (wide - thick) / 2
			for _, side in { -1, 1 } do
				add({ wide, high, thick, 0, y, side * at, color, spec[8] }, true, BASE)
				add({ thick, high, wide, side * at, y, 0, color, spec[8] }, true, BASE)
			end
		elseif i > 1 then
			add(spec, i ~= 4, BASE)
		end
	end
	c.model.Parent = folder
	up[chest] = c
	show(chest, false)
end

function Chests.step(dt)
	for chest, c in up do
		if not chest.Parent then
			c.model:Destroy()
			up[chest] = nil
			continue
		end
		local want = chest:GetAttribute("Open") and 1 or 0
		local gone = chest:GetAttribute("Broken") -- you broke it and the server has not answered yet
		c.model.Parent = not gone and folder or nil
		if want == 0 and c.t == 0 then
			up[chest] = nil
			if not gone then
				show(chest, true)
			else
				chest:SetAttribute("Lid", nil)
			end
			task.delay(0.05, c.model.Destroy, c.model) -- until the real one is painted
			continue
		end
		local before = c.t
		c.t = want == 1 and math.min(c.t + dt / SWING, 1) or math.max(c.t - dt / SWING, 0)
		if want == 0 and before >= 0.5 and c.t < 0.5 and not gone then
			Sound.play("chest", chest.Position, 0.9, 0.85) -- it falls shut
		end
		local turn = (1 - (1 - c.t) ^ 3) * math.pi / 2
		local hinge = chest.CFrame * CFrame.new(0, SEAM, HALF) * CFrame.Angles(turn, 0, 0)
		for _, l in c.lid do
			l.part.CFrame = hinge * l.rest
		end
	end
end

local function watch(part)
	if not part:IsA("BasePart") or part.Name ~= "chest" and part.Name ~= "LootChest" then
		return
	end
	local function changed()
		if part:GetAttribute("Open") and not up[part] then
			raise(part)
		end
	end
	part:GetAttributeChangedSignal("Open"):Connect(changed)
	changed()
end

function Chests.start(world)
	world.DescendantAdded:Connect(watch)
	for _, p in world:GetDescendants() do
		watch(p)
	end
end

return Chests
