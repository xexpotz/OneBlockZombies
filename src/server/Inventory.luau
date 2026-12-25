-- Bags. Slots hold false or { id, n, clip }.
local Shared = game:GetService("ReplicatedStorage").Shared
local C = require(Shared.Config)
local Rules = require(Shared.Rules)
local Inv = {}

function Inv.new()
	return table.create(C.SlotCount, false)
end

function Inv.count(slots, id)
	local n = 0
	for _, s in slots do
		if s and s.id == id then
			n += s.n
		end
	end
	return n
end

-- Returns how many did not fit.
function Inv.add(slots, id, n)
	local max = Rules.stack(C, id)
	for i = 1, #slots do
		local s = slots[i]
		if n > 0 and s and s.id == id and s.n < max then
			local take = math.min(n, max - s.n)
			s.n += take
			n -= take
		end
	end
	for i = 1, #slots do
		if n > 0 and not slots[i] then
			local take = math.min(n, max)
			slots[i] = { id = id, n = take, clip = C.Items[id].clip }
			n -= take
		end
	end
	return n
end

-- prefer: slot numbers to empty first; the rest comes from the end of the bag.
function Inv.take(slots, id, n, prefer)
	if Inv.count(slots, id) < n then
		return false
	end
	local function from(i)
		local s = slots[i]
		if n > 0 and s and s.id == id then
			local take = math.min(n, s.n)
			s.n -= take
			n -= take
			if s.n <= 0 then
				slots[i] = false
			end
		end
	end
	for _, i in prefer or {} do
		if type(i) == "number" and i % 1 == 0 and i >= 1 and i <= #slots then
			from(i)
		end
	end
	for i = #slots, 1, -1 do
		from(i)
	end
	return true
end

-- Move a stack between two slots, possibly in different bags. half: true for half of it, or exactly how many.
function Inv.move(a, i, b, j, half)
	local from, to = a[i], b[j]
	if not from or (a == b and i == j) then
		return
	end
	local max = Rules.stack(C, from.id)
	local n = from.n
	if type(half) == "number" then
		n = math.clamp(half // 1, 1, from.n)
		half = n < from.n
	elseif half then
		n = math.ceil(from.n / 2)
	end
	if to and to.id == from.id and max > 1 then
		n = math.min(n, max - to.n)
		to.n += n
		from.n -= n
	elseif not to then
		if n == from.n then
			b[j], a[i] = from, false
			return
		end
		b[j] = { id = from.id, n = n }
		from.n -= n
	elseif not half then
		a[i], b[j] = to, from
		return
	end
	if from.n <= 0 then
		a[i] = false
	end
end

function Inv.armor(slots)
	local best = 0
	for _, s in slots do
		if s then
			best = math.max(best, C.Items[s.id].armor or 0)
		end
	end
	return best
end

return Inv
