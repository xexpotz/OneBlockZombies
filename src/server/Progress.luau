-- What a player keeps between sessions: best night, nights, kills, coins and bought skins. Only what was gained since the last
-- save is sent, and it is added to what is stored, so a failed load can never wipe anyone's progress.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local AnalyticsService = game:GetService("AnalyticsService")
local Rules = require(game:GetService("ReplicatedStorage").Shared.Rules)
local Progress = {}

local AUTOSAVE = 120
local list = {} -- [player] = { total, gained, best, stored, saving }
local busy = 0 -- saves still running, so a closing server waits for them

-- Studio keeps its own store: playtests never touch real players.
local found, store = pcall(function()
	return DataStoreService:GetDataStore(RunService:IsStudio() and "Progress_Studio" or "Progress")
end)
if not found then
	warn("Progress is not saved here: " .. tostring(store))
	store = nil
end

local function show(player, r)
	player:SetAttribute("BestNight", r.best)
	player:SetAttribute("Kills", r.total.kills)
	player:SetAttribute("Nights", r.total.nights)
	player:SetAttribute("Coins", r.total.coins)
	r.stats["Best Night"].Value = r.best
	r.stats.Kills.Value = r.total.kills
end

-- take over what the store says, plus whatever was earned since
local function adopt(player, r, saved)
	for key in r.total do
		r.total[key] = (tonumber(saved[key]) or 0) + r.gained[key]
	end
	r.stored = tonumber(saved.best) or 0
	r.best = math.max(r.best, r.stored)
	for name in type(saved.skins) == "table" and saved.skins or {} do
		player:SetAttribute("Own_" .. name, true)
	end
	show(player, r)
end

function Progress.join(player, ready)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for _, name in { "Best Night", "Kills" } do
		local v = Instance.new("IntValue")
		v.Name, v.Parent = name, stats
	end
	local r = { total = { kills = 0, nights = 0, coins = 0 }, gained = { kills = 0, nights = 0, coins = 0 }, best = 0, stored = 0, steps = {}, stats = stats }
	list[player] = r
	show(player, r)
	stats.Parent = player
	task.spawn(function()
		for try = 1, store and 3 or 0 do
			if not store then
				break
			end
			local ok, old = pcall(store.GetAsync, store, "User_" .. player.UserId)
			if ok then
				adopt(player, r, Rules.mergeProgress(old, {}, 0))
				break
			elseif RunService:IsStudio() and string.find(tostring(old), "Studio access", 1, true) then
				store = nil -- this Studio may not use saves: progress lasts until you stop the test
				break
			elseif try == 3 then
				warn("Could not load progress: " .. tostring(old))
			else
				task.wait(try)
			end
		end
		if list[player] == r then
			r.loaded = true
			show(player, r)
			ready()
		end
	end)
end

function Progress.loaded(player)
	return list[player] ~= nil and list[player].loaded == true
end

function Progress.best(player)
	return list[player] and list[player].best or 0
end

function Progress.add(player, key, n)
	local r = list[player]
	if r then
		r.total[key] += n or 1
		r.gained[key] += n or 1
		show(player, r)
	end
end

local function save(player, r, tries)
	if not store then
		return
	end
	busy += 1
	while r.saving do
		task.wait(0.1)
	end
	r.saving = true
	for try = 1, tries do
		local sent, best = table.clone(r.gained), r.best
		if sent.kills + sent.nights == 0 and sent.coins == 0 and best <= r.stored then
			break
		end
		local ok, now = pcall(store.UpdateAsync, store, "User_" .. player.UserId, function(old)
			return Rules.mergeProgress(old, sent, best), { player.UserId }
		end)
		if ok then
			for key, n in sent do
				r.gained[key] -= n
			end
			if list[player] == r and type(now) == "table" then
				adopt(player, r, now)
			end
			break
		elseif try == tries then
			warn("Could not save progress: " .. tostring(now))
		else
			task.wait(try)
		end
	end
	r.saving = false
	busy -= 1
end

-- Buys a skin: coins and skin change in one write, checked against what is really stored, so the same
-- coins can never be spent twice. Yields. Returns true, or false and "owned", "poor", "busy" or "failed".
function Progress.buy(player, name, price)
	local r = list[player]
	if not r or not r.loaded or r.buying then
		return false, "busy"
	end
	if r.total.coins < price then
		return false, "poor"
	end
	if not store then -- a Studio without saves
		local new, why = Rules.buySkin({ coins = r.total.coins, skins = { [name] = player:GetAttribute("Own_" .. name) } }, name, price)
		if not new then
			return false, why
		end
		Progress.add(player, "coins", -price)
		player:SetAttribute("Own_" .. name, true)
		return true
	end
	r.buying = true
	busy += 1
	while r.saving do
		task.wait(0.1)
	end
	r.saving = true
	local sent, best, why = table.clone(r.gained), r.best, nil
	local ok, now = pcall(store.UpdateAsync, store, "User_" .. player.UserId, function(old)
		local new
		new, why = Rules.buySkin(Rules.mergeProgress(old, sent, best), name, price)
		return new, { player.UserId } -- nil: nothing is written
	end)
	local bought = ok and why == nil and type(now) == "table"
	if bought then
		for key, n in sent do
			r.gained[key] -= n
		end
		if list[player] == r then
			adopt(player, r, now)
		end
	elseif not ok then
		warn("Could not buy " .. name .. ": " .. tostring(now))
	end
	r.saving, r.buying = false, false
	busy -= 1
	return bought, not bought and (why or "failed") or nil
end

-- Returns true when this night is a new personal best.
function Progress.survived(player, night)
	local r = list[player]
	if not r then
		return false
	end
	local better = night > r.best
	r.best = math.max(r.best, night)
	Progress.add(player, "nights")
	Progress.step(player, 5, "First dawn")
	task.spawn(save, player, r, 1)
	return better
end

function Progress.leave(player)
	local r = list[player]
	list[player] = nil
	if r then
		task.spawn(save, player, r, 3)
	end
end

-- Where new players stop: Creator Hub > Analytics > Funnels. Counts in the published game only.
function Progress.step(player, n, name)
	local r = list[player]
	if r and not r.steps[n] then
		r.steps[n] = true
		pcall(AnalyticsService.LogOnboardingFunnelStepEvent, AnalyticsService, player, n, name)
	end
end

task.spawn(function()
	while true do
		task.wait(AUTOSAVE)
		for player, r in list do
			task.spawn(save, player, r, 1)
		end
	end
end)
game:BindToClose(function()
	for player in list do
		Progress.leave(player)
	end
	local start = os.clock()
	while busy > 0 and os.clock() - start < 25 do
		task.wait(0.1)
	end
end)

return Progress
