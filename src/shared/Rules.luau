-- Pure game rules: no Roblox objects, so tests can run outside Studio.
local Rules = {}

function Rules.phase(C, mined)
	local start = 0
	for i, p in ipairs(C.Phases) do
		if mined < p.goal or i == #C.Phases then
			return i, start, p.goal
		end
		start = p.goal
	end
	return 1, 0, C.Phases[1].goal
end

function Rules.pick(list, weightIndex, roll, allow)
	local total = 0
	for _, e in ipairs(list) do
		if not allow or allow(e) then
			total += e[weightIndex]
		end
	end
	local at = roll * total
	for _, e in ipairs(list) do
		if not allow or allow(e) then
			at -= e[weightIndex]
			if at < 0 then
				return e
			end
		end
	end
	return list[1]
end

-- Which block comes next. "broken" counts this block's own breaks, "since" the breaks since its last vault.
function Rules.nextBlock(C, broken, mined, roll, since)
	local opening = C.Opening[broken + 1]
	if opening then
		return opening
	end
	if (since or 0) >= C.VaultPity then
		return "vault"
	end
	return Rules.pick(C.Loot[Rules.phase(C, mined)], 2, roll)[1]
end

function Rules.crate(C, mined, roll)
	local phase = Rules.phase(C, mined)
	local e = Rules.pick(C.Crate, 3, roll, function(x)
		return phase >= (x[4] or 1)
	end)
	return e[1], e[2]
end

-- Every gun with its chance in percent at this point of the run: { id, percent }.
function Rules.gunOdds(C, mined)
	local row = C.GunOdds[Rules.phase(C, mined)]
	local same = {}
	for _, id in ipairs(C.Drum) do
		local r = C.Items[id].rarity
		same[r] = (same[r] or 0) + 1
	end
	local list = {}
	for i, id in ipairs(C.Drum) do
		local r = C.Items[id].rarity
		list[i] = { id, row[r] / same[r] }
	end
	return list
end

function Rules.gun(C, mined, roll)
	return Rules.pick(Rules.gunOdds(C, mined), 2, roll)[1]
end

-- Does this block drop anything when broken with this tool? Stone and ore need a good enough pickaxe.
function Rules.harvests(C, toolId, blockId)
	local tool, block = toolId and C.Items[toolId], C.Items[blockId]
	return not block.tier or (tool and tool.use == block.tool and tool.tier >= block.tier) == true
end

-- Seconds to break a block, the way Minecraft works it out: hardness x 1.5 / tool speed, or x 5 when
-- it will not drop. Only the right kind of tool is faster than your hand.
function Rules.digTime(C, toolId, blockId)
	local tool, block = toolId and C.Items[toolId], C.Items[blockId]
	local hard = block.hard or block.hp * 0.14
	local speed = tool and tool.use and tool.use == block.tool and tool.dig or 1
	return math.max(hard * (Rules.harvests(C, toolId, blockId) and 1.5 or 5) / speed, 0.05)
end

-- Would a block at this spot be inside one of these hit boxes?
function Rules.inBody(C, at, boxes)
	for _, box in boxes do
		local gap, room = box.Position - at, box.Size / 2 + Vector3.one * (C.Block / 2 - 0.3)
		if math.abs(gap.X) < room.X and math.abs(gap.Y) < room.Y and math.abs(gap.Z) < room.Z then
			return true
		end
	end
	return false
end

function Rules.waveKind(C, night, roll)
	return Rules.pick(C.Waves, 3, roll, function(e)
		return night >= e[2]
	end)[1]
end

function Rules.nightBoss(C, night)
	if night % C.BossEvery ~= 0 then
		return nil
	end
	return C.NightBosses[(night // C.BossEvery - 1) % #C.NightBosses + 1]
end

function Rules.waveSize(C, night, players)
	local w = C.Wave
	return math.min(w.base + night * w.perNight + (players - 1) * w.perPlayer, w.cap)
end

-- How many climb up together: pairs at first, up to six later, and one more per extra player.
function Rules.groupSize(night, players)
	return math.min(2 + (night - 1) // 2, 6) + players - 1
end

-- What a player starts a run with after surviving this many nights: { id, amount } entries.
function Rules.starterKit(C, best)
	local list = {}
	for _, kit in ipairs(C.StarterKits) do
		if best >= kit.night then
			for _, item in ipairs(kit.items) do
				table.insert(list, item)
			end
		end
	end
	return list
end

-- Adds what happened since the last save to what is stored, so two servers never undo each other.
function Rules.mergeProgress(old, gained, best)
	local new = type(old) == "table" and table.clone(old) or {}
	for key, n in pairs(gained) do
		new[key] = (tonumber(new[key]) or 0) + n
	end
	new.best = math.max(tonumber(new.best) or 0, best)
	return new
end

-- Buys a skin out of a saved record. Returns the new record, or nil and why not. Never changes the old one.
function Rules.buySkin(record, name, price)
	local owned = type(record.skins) == "table" and table.clone(record.skins) or {}
	if owned[name] then
		return nil, "owned"
	elseif (tonumber(record.coins) or 0) < price then
		return nil, "poor"
	end
	local new = table.clone(record)
	owned[name] = true
	new.skins, new.coins = owned, new.coins - price
	return new
end

function Rules.nightCoins(C, night)
	return C.Coins.night + C.Coins.perNight * night
end

-- 12345 -> "12,345"
function Rules.commas(n)
	local s = string.reverse(string.gsub(string.reverse(tostring(math.floor(n))), "(%d%d%d)", "%1,"))
	return (string.gsub(s, "^,", ""))
end

function Rules.mobHealth(base, night, players)
	return math.floor(base * (1 + 0.1 * (night - 1)) * (1 + 0.15 * (players - 1)))
end

function Rules.reload(clip, reserve, size)
	local n = math.min(size - clip, reserve)
	return clip + n, reserve - n
end

function Rules.traderRank(C, spent)
	local rank = 1
	for i, r in ipairs(C.Trader) do
		if spent >= r.need then
			rank = i
		end
	end
	return rank
end

-- The recipe a crafting grid makes, or nil. cells holds w x w ids or false, row by row. Where it lies
-- in the grid does not matter, and neither does left or right.
function Rules.craftMatch(C, cells, w)
	local top, bottom, left, right = w + 1, 0, w + 1, 0
	for i = 1, w * w do
		if cells[i] then
			local x, y = (i - 1) % w + 1, (i - 1) // w + 1
			top, bottom, left, right = math.min(top, y), math.max(bottom, y), math.min(left, x), math.max(right, x)
		end
	end
	if bottom == 0 then
		return nil
	end
	local wide, tall = right - left + 1, bottom - top + 1
	for index, r in ipairs(C.Recipes) do
		if r.grid and #r.grid == tall and #r.grid[1] == wide then
			local same, mirrored = true, true
			for y = 1, tall do
				for x = 1, wide do
					local id = cells[(top + y - 2) * w + left + x - 1] or nil
					same = same and r.key[string.sub(r.grid[y], x, x)] == id
					mirrored = mirrored and r.key[string.sub(r.grid[y], wide + 1 - x, wide + 1 - x)] == id
				end
			end
			if same or mirrored then
				return index
			end
		end
	end
	return nil
end

function Rules.fits(recipe, w)
	return recipe.grid ~= nil and #recipe.grid <= w and #recipe.grid[1] <= w
end

function Rules.stack(C, id)
	return C.Items[id].stack or 64
end

return Rules
