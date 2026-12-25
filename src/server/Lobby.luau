-- The lobby: four gates where a squad forms, picks its modifiers and leaves for a run of its own.
-- A published lobby sends the squad to a private server. Studio cannot teleport, so there the run starts here.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local C = require(game:GetService("ReplicatedStorage").Shared.Config)
local Progress = require(script.Parent.Progress)
local Skins = require(game:GetService("ReplicatedStorage").Shared.HeroSkins)

local Lobby = {}
Lobby.match = game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0 -- a squad's own server
Lobby.inside = {} -- players standing in the lobby
Lobby.hero = {} -- [player] = true: wants to play as Gojo

local map = workspace:FindFirstChild("Lobby")
local MAX = 4
local gates = {} -- { pad, label, count, members, size, mods, launching }
local hooks -- set by Lobby.start: begin(players, mods), dress(char, on), tell(player, name, info)

------------------------------------------------------------------ modifiers

local base = {
	Lives = C.Lives,
	Hunger = C.HungerPerSecond,
	Sprint = C.SprintHunger,
	Day = C.DayTime,
	Wave = table.clone(C.Wave),
}

function Lobby.clean(list)
	local mods = {}
	for _, m in C.Modifiers do
		mods[m.id] = type(list) == "table" and list[m.id] == true or nil
	end
	return mods
end

-- Always counted from the normal numbers, so modifiers never pile up from one run to the next.
function Lobby.apply(mods)
	C.Lives = mods.onelife and 1 or base.Lives
	C.HungerPerSecond = base.Hunger * (mods.starving and 2 or 1)
	C.SprintHunger = base.Sprint * (mods.starving and 2 or 1)
	C.DayTime = mods.shortdays and 110 or base.Day
	for _, key in { "base", "perNight", "perPlayer", "cap" } do
		C.Wave[key] = math.ceil(base.Wave[key] * (mods.swarm and 1.5 or 1))
	end
	local names = {}
	for _, m in C.Modifiers do
		if mods[m.id] then
			table.insert(names, m.name)
		end
	end
	workspace:SetAttribute("Mods", table.concat(names, "\n"))
end

------------------------------------------------------------------ gates

local function gateOf(player)
	for _, g in gates do
		if table.find(g.members, player) then
			return g
		end
	end
	return nil
end

local function show(g)
	local n = #g.members
	g.label.Text = g.launching and "LEAVING" or n >= g.size and "FULL" or "PLAY"
	g.count.Text = n == 0 and "STEP IN TO HOST" or n .. " IN"
	local state = { host = n > 0 and g.members[1].UserId or 0, size = g.size, mods = g.mods, launching = g.launching, members = {} }
	for i, p in g.members do
		state.members[i] = { p.UserId, p.DisplayName }
	end
	for _, p in g.members do
		hooks.tell(p, "pad", state)
	end
end

local function empty(g)
	g.members, g.size, g.mods, g.launching = {}, MAX, {}, false
end

local function drop(player)
	local g = gateOf(player)
	if not g then
		return
	end
	table.remove(g.members, table.find(g.members, player))
	if #g.members == 0 then
		empty(g)
	end
	hooks.tell(player, "pad", nil)
	show(g)
end

local function onPad(g, root)
	local at = g.pad.CFrame:PointToObjectSpace(root.Position)
	return math.abs(at.X) < g.pad.Size.X / 2 and math.abs(at.Z) < g.pad.Size.Z / 2 and at.Y > -2 and at.Y < 14
end

local function rootOf(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	return hum and hum.Health > 0 and char:FindFirstChild("HumanoidRootPart") or nil
end

local function spawnFrame()
	return map.Arrival.Spawn.CFrame + Vector3.new(math.random(-2, 2), 3.5, math.random(-2, 2))
end

local function step()
	for player in Lobby.inside do
		local root = rootOf(player)
		if not root then
			continue
		end
		if root.Position.Y < map.Arrival.Spawn.Position.Y - 45 then
			root.AssemblyLinearVelocity = Vector3.zero
			player.Character:PivotTo(spawnFrame())
			continue
		end
		local mine = gateOf(player)
		if mine then
			if not mine.launching and not onPad(mine, root) then
				drop(player)
			end
			continue
		end
		for _, g in gates do
			if onPad(g, root) and not g.launching and #g.members < g.size then
				table.insert(g.members, player)
				show(g)
				break
			end
		end
	end
end

------------------------------------------------------------------ leaving and coming back

local function stuck(g, why)
	if g.launching then
		g.launching = false
		for _, p in g.members do
			hooks.tell(p, "toast", { why, "ff6b5e" })
		end
		show(g)
	end
end

local function launch(g)
	g.launching = true
	show(g)
	local squad, mods = table.clone(g.members), g.mods
	if RunService:IsStudio() then
		task.wait(1)
		for i = #squad, 1, -1 do
			if not Lobby.inside[squad[i]] then
				table.remove(squad, i)
			end
		end
		empty(g)
		show(g)
		if #squad > 0 then
			hooks.begin(squad, mods)
		end
		return
	end
	local heroes = {}
	for _, p in squad do
		heroes[tostring(p.UserId)] = Lobby.hero[p] or p:GetAttribute("HeroLook") or nil
	end
	local options = Instance.new("TeleportOptions")
	options.ShouldReserveServer = true
	options:SetTeleportData({ mods = mods, heroes = heroes })
	local ok, err = pcall(TeleportService.TeleportAsync, TeleportService, game.PlaceId, squad, options)
	if not ok then
		warn("Squad could not leave: " .. tostring(err))
		stuck(g, "COULD NOT START. TRY AGAIN")
	else
		task.delay(25, function()
			if #g.members > 0 and g.members[1] == squad[1] then
				stuck(g, "THAT TOOK TOO LONG. TRY AGAIN")
			end
		end)
	end
end

local swapAt = {}
local Act = {}
function Act.padsize(player, by)
	local g = gateOf(player)
	if g and g.members[1] == player and not g.launching and (by == 1 or by == -1) then
		g.size = math.clamp(g.size + by, #g.members, MAX)
		show(g)
	end
end
function Act.padmod(player, id)
	local g = gateOf(player)
	if g and g.members[1] == player and not g.launching then
		for _, m in C.Modifiers do
			if m.id == id then
				g.mods[id] = not g.mods[id] or nil
				show(g)
			end
		end
	end
end
function Act.padstart(player)
	local g = gateOf(player)
	if g and g.members[1] == player and not g.launching then
		launch(g)
	end
end
function Act.padleave(player)
	local g, root = gateOf(player), rootOf(player)
	if g and root and not g.launching then
		drop(player)
		player.Character:PivotTo(g.pad.CFrame * CFrame.new(0, 4, g.pad.Size.Z / 2 + 5))
	end
end
function Act.hero(player, id)
	local on = id == "Gojo"
	local look = type(id) == "string" and Skins.looks[id] and id or ""
	local worn = player:GetAttribute("HeroLook") or ""
	local char = player.Character
	if not char or (id ~= "Gojo" and id ~= "Survivor" and look == "") or os.clock() < (swapAt[player] or 0) then
		return
	end
	if on == (Lobby.hero[player] == true) and look == worn or on and Progress.best(player) < C.GojoNight then
		return
	end
	swapAt[player] = os.clock() + 0.5
	Lobby.hero[player] = on or nil
	player:SetAttribute("Gojo", on)
	player:SetAttribute("HeroLook", look)
	hooks.dress(char, on)
end

function Lobby.act(player, name, ...)
	if type(name) == "string" and Act[name] then
		Act[name](player, ...)
	end
end

local function place(player)
	pcall(player.RequestStreamAroundAsync, player, map.Arrival.Spawn.Position, 5)
	if not Lobby.inside[player] or not player.Parent then
		return
	end
	player:LoadCharacterAsync()
	local char = player.Character
	local hum = char and char:WaitForChild("Humanoid", 10)
	if not hum or not Lobby.inside[player] then
		return
	end
	hum.UseJumpPower, hum.JumpHeight = false, C.JumpHeight
	char:PivotTo(spawnFrame())
	if Lobby.hero[player] or (player:GetAttribute("HeroLook") or "") ~= "" then
		hooks.dress(char, Lobby.hero[player] == true)
	end
	hum.Died:Once(function()
		task.wait(2)
		if Lobby.inside[player] and player.Character == char then
			place(player)
		end
	end)
end

function Lobby.enter(player)
	Lobby.inside[player] = true
	player:SetAttribute("Gojo", Lobby.hero[player] == true)
	player:SetAttribute("Lobby", true)
	place(player)
end

function Lobby.leave(player)
	drop(player)
	Lobby.inside[player], swapAt[player] = nil, nil
end

-- From a squad's own server back to a lobby.
function Lobby.goHome(player)
	local ok, err = pcall(TeleportService.TeleportAsync, TeleportService, game.PlaceId, { player })
	if not ok then
		warn("Could not return to the lobby: " .. tostring(err))
		hooks.tell(player, "toast", { "COULD NOT LEAVE. TRY AGAIN", "ff6b5e" })
	end
end

function Lobby.start(given)
	hooks = given
	Lobby.apply({})
	if Lobby.match or not map then
		Lobby.match = true
		if map then
			map:Destroy()
		end
		return
	end
	for _, model in map.Gates:GetChildren() do
		local face = model.Sign.Face
		local g = { pad = model.Pad, label = face.Play, count = face.Count }
		empty(g)
		table.insert(gates, g)
		show(g)
	end
	TeleportService.TeleportInitFailed:Connect(function(player)
		local g = gateOf(player)
		if g then
			stuck(g, "COULD NOT START. TRY AGAIN")
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.15)
			step()
		end
	end)
end

Players.PlayerRemoving:Connect(function(player)
	Lobby.leave(player)
	Lobby.hero[player] = nil
end)

return Lobby
