-- Small touches: cracks, popped blocks, hit marker, muzzle flash, monster warning and footsteps.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local C = require(Shared:WaitForChild("Config"))
local Look = require(Shared:WaitForChild("Look"))
local Art = require(Shared:WaitForChild("PixelArt"))
local Hud = require(script.Parent:WaitForChild("Hud"))
local Sound = require(script.Parent:WaitForChild("Sound"))
local Effects = {}

local folder = Instance.new("Folder")
folder.Name = "Effects"
folder.Parent = workspace

-- moving bits: each has a life in seconds and a function that poses it from 0 to 1
local live = {}
local function animate(thing, life, pose)
	thing.Parent = folder
	table.insert(live, { thing = thing, born = os.clock(), life = life, pose = pose })
end

local function cube(size, color, material)
	local p = Look.part({ size, size, size, 0, 0, 0, color, material })
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	return p
end

------------------------------------------------------------------ cracks

-- Cracks look cut into the block: its own colours show through darker, with near-black inner edges.
-- Each mark is the step (1 to 9, then A) in which that pixel of the 16 x 16 side breaks open.
local CRACKS = {
	"A....9.......678",
	"9...9.......5...",
	".7.88......5.7..",
	"A.67......34.8..",
	"A..5......3.9...",
	".A.4.....2..9...",
	".9.3.....2..A...",
	".8..3...1...A...",
	".8...2211...A...",
	"..7..4.2.2234...",
	"..65.323....4.66",
	"....3...344A.5..",
	"...64......5....",
	"....4567...6....",
	"..65....89.A7789",
	"..7.......9.....",
}
local GRID, STEPS = 16, 10
local FLOOR, EDGE = 0.47, 0.36 -- see-through amount of the crack and, on top of it, of its edges
local DEPTH = 0.09 -- how much deeper the edges look for every pixel away from the middle
local wrap = cube(1, "000000")
wrap.Name, wrap.Transparency = "Cracks", 1
local pixels = {} -- { step, dot, x, y, dx, dy, wide, tall }: dx, dy point to the side its edges are on
local function crackStepAt(x, y)
	local mark = x >= 0 and y >= 0 and x < GRID and y < GRID and string.sub(CRACKS[y + 1], x + 1, x + 1) or "."
	return tonumber(mark, 16) or math.huge
end
local function shade(parent, clear)
	local f = Instance.new("Frame")
	f.BorderSizePixel, f.BackgroundColor3, f.BackgroundTransparency = 0, Color3.new(), clear
	f.Visible, f.Parent = false, parent
	return f
end
for _, face in Enum.NormalId:GetEnumItems() do
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.SizingMode, gui.CanvasSize = face, Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(512, 512)
	gui.LightInfluence, gui.MaxDistance, gui.Active = 1, 85, false
	for y = 0, GRID - 1 do
		for x = 0, GRID - 1 do
			local step = crackStepAt(x, y)
			if step <= STEPS then
				local dot = shade(gui, FLOOR)
				dot.Position, dot.Size = UDim2.fromScale(x / GRID, y / GRID), UDim2.fromScale(1 / GRID, 1 / GRID)
				table.insert(pixels, {
					step = step,
					dot = dot,
					x = x,
					y = y,
					dx = x < GRID / 2 and -1 or 1,
					dy = y < GRID / 2 and -1 or 1,
					wide = shade(dot, EDGE),
					tall = shade(dot, EDGE),
				})
			end
		end
	end
	gui.Parent = wrap
end
-- Show every pixel up to this step. An edge is only drawn where the next pixel out is still whole.
local function drawCracks(step)
	for _, p in pixels do
		p.dot.Visible = p.step <= step
		if p.step <= step then
			local far = GRID / 2 - 0.5
			local high = crackStepAt(p.x, p.y + p.dy) > step and (math.abs(p.y - far) + 0.5) * DEPTH or 0
			local broad = crackStepAt(p.x + p.dx, p.y) > step and (math.abs(p.x - far) + 0.5) * DEPTH or 0
			p.wide.Visible, p.tall.Visible = high > 0, broad > 0
			p.wide.Size = UDim2.fromScale(1, high)
			p.wide.Position = UDim2.fromScale(0, p.dy < 0 and 0 or 1 - high)
			p.tall.Size = UDim2.fromScale(broad, 1 - high)
			p.tall.Position = UDim2.fromScale(p.dx < 0 and 0 or 1 - broad, p.dy < 0 and high or 0)
		end
	end
end

-- Half the size of a block with its raised details, so cracks lie on top of tree rings and grass.
local function outside(part)
	local half = part.Size / 2
	for _, d in part:GetChildren() do
		if d:IsA("BasePart") and d.LocalTransparencyModifier < 1 then
			local at = part.CFrame:PointToObjectSpace(d.Position)
			half = half:Max(at:Abs() + d.Size / 2)
		end
	end
	return half
end

-- amount: how broken the block is, 0 to 1. It jumps with every hit, so the cracks run on evenly
-- until the next hit is due.
local HIT = C.DigTick
local crackPart, crackAmount, crackGain, crackSince, crackStep = nil, 0, 0, 0, 0
function Effects.crack(part, amount)
	if part and (part:GetAttribute("Gap") or math.min(part.Size.X, part.Size.Y, part.Size.Z) < 3) then
		part = nil
	end
	amount = part and amount or 0
	local now, fresh = os.clock(), part ~= crackPart
	if fresh or amount ~= crackAmount then
		crackGain = fresh and 0 or math.max(amount - crackAmount, 0)
		crackPart, crackAmount, crackSince = part, amount, now
	end
	local age = now - crackSince
	local shown = amount + (age < HIT * 2 and crackGain * math.min(age / HIT, 1) or 0)
	local step = math.ceil(math.clamp(shown, 0, 1) * STEPS)
	if step == crackStep and not fresh then
		return
	end
	crackStep = step
	if step > 0 then
		drawCracks(step)
		wrap.Size, wrap.CFrame = outside(part) * 2 + Vector3.one * 0.04, part.CFrame
	end
	wrap.Parent = step > 0 and folder or nil
end

------------------------------------------------------------------ bits

-- Flat square chips that face you, in a darker shade of the block, thrown up a little and falling.
local FALL = 64
local world = workspace:WaitForChild("World")
local inWorld = OverlapParams.new()
inWorld.FilterType = Enum.RaycastFilterType.Include
inWorld.FilterDescendantsInstances = { world }

local function chip(id, start, push, size)
	local p = cube(size, "ffffff")
	local c = Art.color(id) or Look.color(Look.Blocks[id][1][7])
	p.Color, p.Size = c:Lerp(Color3.new(), 0.4), Vector3.new(size, size, 0.05)
	-- most are gone in under half a second, a few last up to two
	local life = 0.2 / (0.1 + math.random() * 0.9)
	animate(p, life, function(t)
		local s = t * life
		p.CFrame = CFrame.new(start + push * s - Vector3.new(0, FALL / 2 * s * s, 0))
			* workspace.CurrentCamera.CFrame.Rotation
	end)
end

local function scatter()
	return Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
end

-- Chips keep coming off the whole face you are digging, not just under the crosshair.
function Effects.chips(part, normal)
	local out = part.CFrame:VectorToObjectSpace(normal)
	for i = 0, 3 do
		task.delay(i * 0.05, function()
			if not part.Parent then
				return
			end
			local spot = scatter() * part.Size * 0.95
			spot += out * (out:Abs():Dot(part.Size) / 2 + 0.15 - spot:Dot(out))
			local push = normal * 1.5 + scatter() * 4 + Vector3.new(0, 8, 0)
			chip(part.Name, part.CFrame * spot, push, 0.24 + math.random() * 0.24)
		end)
	end
end

local function hide(p, on)
	if p:GetAttribute("Broken") then
		on = true -- you broke it and the server has not answered yet
	end
	p:SetAttribute("Gap", on or nil)
	p.LocalTransparencyModifier = on and 1 or 0
	for _, d in p:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			d.LocalTransparencyModifier = on and 1 or 0
		elseif d:IsA("SelectionBox") then
			d.Visible = not on
		elseif d:IsA("LayerCollector") or d:IsA("Light") then
			d.Enabled = not on
		end
	end
end

-- A block you just broke goes at once; undo puts it back if the server disagrees.
function Effects.vanish(part, on)
	part:SetAttribute("Broken", on or nil)
	hide(part, on)
	if not on then
		Art.refresh()
	end
end

-- home: the next block is already there, so the chips start on its outside
function Effects.broke(at, id, home)
	if (workspace.CurrentCamera.CFrame.Position - at).Magnitude > 60 then
		return
	end
	-- the block turns into an even 4 x 4 x 4 grid of chips that flies apart
	for x = -1.5, 1.5 do
		for y = -1.5, 1.5 do
			for z = -1.5, 1.5 do
				local grid = Vector3.new(x, y, z)
				local push = (grid / 4 + scatter() * 0.8).Unit * 4.8 * (1 + math.random() + math.random())
				chip(id, at + grid * C.Block / 4 * (home and 1.42 or 1), push + Vector3.new(0, 8, 0), 0.4 + math.random() * 0.4)
			end
		end
	end
	-- Rewards go straight into the inventory. Only non-solid chips are rendered.
end

-- White cubes where a body was.
function Effects.poof(at, size)
	for _ = 1, 9 do
		local start = at + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 4 * size
		local rise, big = 1.5 + math.random() * 2, (0.5 + math.random() * 0.5) * size
		local p = cube(big, "f1efe9")
		animate(p, 0.45 + math.random() * 0.25, function(t)
			p.Size = Vector3.one * math.max(big * (1 - t), 0.05)
			p.CFrame = CFrame.new(start + Vector3.new(0, rise * t, 0))
		end)
	end
end

-- A spent case: thrown right and up, spinning, then gone.
function Effects.shell(cf, big)
	local p = Look.part({
		0.07,
		0.07,
		big and 0.26 or 0.16,
		0,
		0,
		0,
		big and "b5452a" or "d9a94a",
		Enum.Material.Metal,
		shape = "cyl",
	})
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	local start = cf.Position
	local push = cf.RightVector * (5 + math.random() * 3)
		+ cf.UpVector * (5 + math.random() * 2)
		- cf.LookVector * math.random()
	local spin = math.random(14, 30)
	animate(p, 0.7, function(t)
		local s = t * 0.7
		p.CFrame = CFrame.new(start + push * s + Vector3.new(0, -26 * s * s, 0))
			* CFrame.Angles(s * spin, s * spin * 0.6, 0)
	end)
end

function Effects.muzzle(from, big)
	local flash = cube(big and 0.9 or 0.55, "ffe3a0", Enum.Material.Neon)
	flash.CFrame = CFrame.new(from) * CFrame.Angles(math.random() * 3, math.random() * 3, 0)
	local light = Instance.new("PointLight")
	light.Range, light.Brightness, light.Color = 12, 0.8, Color3.fromRGB(255, 205, 130)
	light.Parent = flash
	animate(flash, 0.05, function() end)
	local size = big and 0.5 or 0.28
	local smoke = cube(size, "b9b6b0")
	local drift = Vector3.new(math.random() - 0.5, 1.6, math.random() - 0.5)
	animate(smoke, 0.35, function(t)
		smoke.Transparency = 0.45 + t * 0.55
		smoke.Size = Vector3.one * size * (1 + t)
		smoke.CFrame = CFrame.new(from + drift * t)
	end)
end

------------------------------------------------------------------ on screen

local marker = Instance.new("Frame")
marker.Name, marker.BackgroundTransparency, marker.Visible = "HitMarker", 1, false
marker.AnchorPoint, marker.Position, marker.Size =
	Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(30, 30)
marker.Parent = Hud.gui
for i = 0, 3 do
	local line = Instance.new("Frame")
	local x, y = i % 2 * 2 - 1, i // 2 * 2 - 1
	line.AnchorPoint, line.BorderSizePixel = Vector2.new(0.5, 0.5), 0
	line.Position, line.Size = UDim2.new(0.5, x * 9, 0.5, y * 9), UDim2.fromOffset(9, 2)
	line.Rotation, line.BackgroundColor3 = x * y * 45, Color3.new(1, 1, 1)
	line.Parent = marker
end
-- A body hit is small and white, a headshot bigger and amber, a kill biggest, red and longest.
local HITS = {
	body = { rank = 1, time = 0.1, size = 1, color = Color3.new(1, 1, 1) },
	head = { rank = 2, time = 0.15, size = 1.35, color = Color3.fromRGB(255, 193, 69) },
	kill = { rank = 3, time = 0.25, size = 1.7, color = Color3.fromRGB(255, 62, 48) },
}
local markerScale = Instance.new("UIScale")
markerScale.Parent = marker
local markerUntil, markerRank = 0, 0
function Effects.hit(kind)
	local h, now = HITS[kind] or HITS.body, os.clock()
	if now < markerUntil and h.rank < markerRank then
		return -- never paint a body hit over a kill
	end
	markerUntil, markerRank, markerScale.Scale = now + h.time, h.rank, h.size
	for _, line in marker:GetChildren() do
		if line:IsA("Frame") then
			line.BackgroundColor3 = h.color
		end
	end
end

local warning = Instance.new("TextLabel")
warning.Name, warning.BackgroundTransparency, warning.Visible = "Warning", 1, false
warning.AnchorPoint, warning.Position, warning.Size =
	Vector2.new(1, 1), UDim2.new(1, -22, 0.78, 0), UDim2.fromOffset(420, 24)
warning.Font, warning.TextSize, warning.TextXAlignment = Enum.Font.Oswald, 24, Enum.TextXAlignment.Right
warning.TextColor3, warning.TextStrokeTransparency = Color3.fromRGB(232, 52, 48), 0
warning.Parent = Hud.gui
local warnUntil = 0
function Effects.warn(name)
	warning.Text = name .. " APPEARED"
	warnUntil = os.clock() + 4
end
function Effects.warned()
	return os.clock() < warnUntil
end

------------------------------------------------------------------ footsteps

-- Roblox's own character sounds include the "oof" on death. Switch that script off and
-- drop the sounds it already made; the footsteps and landings below replace the rest.
task.spawn(function()
	local default = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("RbxCharacterSounds", 20)
	if default then
		default.Enabled = false
		default:Destroy()
	end
	for _, p in Players:GetPlayers() do
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		for _, s in root and root:GetChildren() or {} do
			if s:IsA("Sound") or s:IsA("AudioPlayer") then
				s:Destroy()
			end
		end
	end
end)

-- Which family of sounds a block belongs to: its step_, dig_ and break_ entries in Config.Sounds.
local FAMILY = { dirt = "gravel", grass = "grass", leaves = "grass", purpleleaf = "grass", rot = "rot" }
for family, ids in
	{
		wood = { "log", "planks", "crate", "table", "chest", "torch", "supply", "LootChest", "prop", "mushcap" },
		stone = { "stone", "coalore", "ironore", "emeraldore", "emberore", "cinder", "furnace", "bricks" },
		metal = { "vault", "plate" },
		glass = { "ice", "crystal", "lamp", "pinklamp" },
	}
do
	for _, id in ids do
		FAMILY[id] = family
	end
end
for id, m in require(Shared:WaitForChild("Materials")) do
	FAMILY[id] = m.family
end
local M = Enum.Material
local GROUND = {
	[M.Grass] = "grass",
	[M.LeafyGrass] = "grass",
	[M.Ground] = "gravel",
	[M.Mud] = "gravel",
	[M.Pebble] = "gravel",
	[M.Sand] = "sand",
	[M.Snow] = "snow",
	[M.Fabric] = "wool",
	[M.Wood] = "wood",
	[M.WoodPlanks] = "wood",
	[M.Metal] = "metal",
	[M.DiamondPlate] = "metal",
	[M.CorrodedMetal] = "metal",
	[M.Ice] = "glass",
	[M.Glass] = "glass",
}
function Effects.family(id, material)
	return FAMILY[id] or GROUND[material] or "stone"
end

local under = RaycastParams.new()
under.FilterType = Enum.RaycastFilterType.Include
under.FilterDescendantsInstances = { workspace:WaitForChild("World") }
local STRIDE = 7 -- studs between two footsteps
local walkers = {}
Players.PlayerRemoving:Connect(function(p)
	walkers[p] = nil
end)

local function walk(player, dt)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then
		if walkers[player] and root then
			Sound.play("land", player ~= Players.LocalPlayer and root.Position or nil, 1.3, 0.75)
		end
		walkers[player] = nil
		return
	end
	local w = walkers[player]
	if not w then
		w = { gone = 0, fall = 0 }
		walkers[player] = w
	end
	local v = root.AssemblyLinearVelocity
	local reach = math.max(hum.HipHeight + root.Size.Y / 2, 3) + 0.7
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -reach, 0), under)
	if not hit then
		w.fall = math.max(-v.Y, w.fall)
		return
	end
	local mine = player == Players.LocalPlayer
	local at = not mine and hit.Position or nil
	local step = "step_" .. Effects.family(hit.Instance.Name, hit.Instance.Material)
	if w.fall > 15 then
		Sound.play(step, at, 1.6, 0.9)
		if w.fall > 62 then
			Sound.play("land", at)
		end
		w.gone = 0
	end
	w.fall = 0
	w.gone += Vector3.new(v.X, 0, v.Z).Magnitude * dt
	if w.gone > STRIDE then
		w.gone = 0
		Sound.play(step, at)
	end
end

function Effects.step(dt)
	local now = os.clock()
	for i = #live, 1, -1 do
		local a = live[i]
		local t = (now - a.born) / a.life
		if t >= 1 then
			a.thing:Destroy()
			live[i] = live[#live]
			live[#live] = nil
		else
			a.pose(t)
		end
	end
	marker.Visible = now < markerUntil
	warning.Visible = now < warnUntil
	for _, p in Players:GetPlayers() do
		walk(p, dt)
	end
end

return Effects
