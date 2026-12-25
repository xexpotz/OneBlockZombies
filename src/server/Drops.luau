-- Items lying in the world. The server keeps a point for each; players' screens draw them.
-- Nothing here is solid, so an item can never push anyone.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local C = require(Shared.Config)
local Rules = require(Shared.Rules)
local World = require(script.Parent.World)

-- take(player, id, n) returns how many did not fit. keep(player, id, n) never loses any.
local Drops = { list = {}, take = nil :: any, keep = nil :: any }
local folder = Instance.new("Folder")
folder.Name = "Drops"
folder.Parent = workspace

local LIFT = C.Block / 2 + 0.6 -- how high an item floats above the middle of the block it lies on

-- Where an item comes to rest, or nil when there is only sky below.
local function rest(at)
	local x, y, z = World.cellAt(at)
	while World.solid(x, y, z) do
		y += 1
	end
	for below = y - 1, -5, -1 do
		if World.solid(x, below, z) then
			return Vector3.new(at.X, World.pos(x, below, z).Y + LIFT, at.Z)
		end
	end
	return nil
end

local function remove(drop, taker)
	Drops.list[drop] = nil
	drop.part:SetAttribute("Taker", taker and taker.UserId or 0)
	task.delay(0.3, drop.part.Destroy, drop.part) -- time for the screens to fly it to its taker
end

-- from: the middle of the block it came out of. owner: who broke it.
function Drops.spawn(from, id, n, owner)
	local spot = from + Vector3.new(math.random() * 2 - 1, 0, math.random() * 2 - 1)
	local at = rest(spot)
	if not at then
		Drops.keep(owner, id, n) -- it would only fall into the void
		return
	end
	for drop in Drops.list do
		if drop.id == id and drop.n + n <= Rules.stack(C, id) and (drop.at - at).Magnitude < 4 then
			drop.n += n
			drop.born = os.clock()
			return
		end
	end
	local part = Instance.new("Part")
	part.Name, part.Size, part.Transparency = "Drop", Vector3.one * 0.5, 1
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
	part.Position = at
	part:SetAttribute("Id", id)
	part:SetAttribute("From", from)
	part.Parent = folder
	Drops.list[{ id = id, n = n, at = at, part = part, owner = owner, born = os.clock(), nextTry = 0, nextRest = 0 }] = true
end

local function nearest(at)
	local best, bestD
	for _, player in Players:GetPlayers() do
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if root and hum and hum.Health > 0 then
			local gap = root.Position - at
			local flat = Vector3.new(gap.X, 0, gap.Z).Magnitude
			if flat <= C.DropReach and gap.Y > -3 and gap.Y < 7 and (not bestD or flat < bestD) then
				best, bestD = player, flat
			end
		end
	end
	return best
end

function Drops.step()
	local now = os.clock()
	for drop in table.clone(Drops.list) do
		if now - drop.born > C.DropLife then
			remove(drop)
			continue
		end
		if now >= drop.nextRest then
			drop.nextRest = now + 0.5
			local at = rest(drop.at)
			if not at then
				Drops.keep(drop.owner, drop.id, drop.n) -- the block under it went away
				remove(drop, drop.owner)
				continue
			elseif at ~= drop.at then
				drop.at, drop.part.Position = at, at
			end
		end
		if now - drop.born >= C.DropWait and now >= drop.nextTry then
			local player = nearest(drop.at)
			if player then
				drop.n = Drops.take(player, drop.id, drop.n)
				if drop.n <= 0 then
					remove(drop, player)
				else
					drop.nextTry = now + 0.5
				end
			end
		end
	end
end

function Drops.clear()
	table.clear(Drops.list)
	folder:ClearAllChildren()
end

return Drops
