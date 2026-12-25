-- Which skin each player has on each gun: checked here, shown as player attributes, and saved.
-- Only the guns that changed are written, so a failed load can never wipe the rest.
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local Skins = require(game:GetService("ReplicatedStorage").Shared.GunSkins)
local Store = {}

local WAIT = 2 -- seconds after the last change before it is saved
local list = {} -- [player] = { changed = { gun = name }, turn, nextAt }
local busy = 0

local found, store = pcall(function()
	return DataStoreService:GetDataStore(RunService:IsStudio() and "GunSkins_Studio" or "GunSkins")
end)
if not found then
	warn("Skins are not saved here: " .. tostring(store))
	store = nil
end

function Store.join(player)
	local r = { changed = {}, turn = 0, nextAt = 0 }
	list[player] = r
	for try = 1, store and 3 or 0 do
		local ok, saved = pcall(store.GetAsync, store, "User_" .. player.UserId)
		if ok then
			for gun, name in type(saved) == "table" and saved or {} do
				-- what you picked while this loaded wins
				if list[player] == r and r.changed[gun] == nil and Skins.model(gun, name) and Skins.owns(player, name) then
					player:SetAttribute(Skins.key(gun), name)
				end
			end
			return
		end
		if RunService:IsStudio() and string.find(tostring(saved), "Studio access", 1, true) then
			store = nil -- this Studio may not use saves: skins last until you stop the test
			return
		end
		if try == 3 then
			warn("Could not load skins: " .. tostring(saved))
		end
		task.wait(try)
	end
end

local function save(player, r)
	if not store or not next(r.changed) then
		return
	end
	busy += 1
	local sent = r.changed
	r.changed = {}
	for try = 1, 3 do
		local ok, err = pcall(store.UpdateAsync, store, "User_" .. player.UserId, function(old)
			old = type(old) == "table" and old or {}
			for gun, name in sent do
				old[gun] = name ~= "" and name or nil
			end
			return old, { player.UserId }
		end)
		if ok then
			break
		elseif try == 3 then
			warn("Could not save skins: " .. tostring(err))
			for gun, name in sent do
				r.changed[gun] = r.changed[gun] or name -- goes along with the next save
			end
		else
			task.wait(try)
		end
	end
	busy -= 1
end

-- name = "" puts the normal gun back
function Store.equip(player, gun, name)
	local r = list[player]
	if not r or type(gun) ~= "string" or type(name) ~= "string" or not table.find(Skins.Guns, gun) then
		return
	end
	if name ~= "" and not (Skins.model(gun, name) and Skins.owns(player, name)) or os.clock() < r.nextAt then
		return
	end
	r.nextAt = os.clock() + 0.1
	player:SetAttribute(Skins.key(gun), name ~= "" and name or nil)
	r.changed[gun] = name
	r.turn += 1
	local turn = r.turn
	task.delay(WAIT, function()
		if r.turn == turn and list[player] == r then
			save(player, r)
		end
	end)
end

function Store.leave(player)
	local r = list[player]
	list[player] = nil
	if r then
		task.spawn(save, player, r)
	end
end

game:BindToClose(function()
	for player in list do
		Store.leave(player)
	end
	local start = os.clock()
	while busy > 0 and os.clock() - start < 25 do
		task.wait(0.1)
	end
end)

return Store
