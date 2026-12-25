-- The gun spin: a slim bar of gun tiles that slides past two arrows and slows down on your prize.
-- The server picks the prize; this only shows it. Everything is drawn from the time since the spin began.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local C = require(Shared:WaitForChild("Config"))
local hex = Color3.fromHex
local GunDrum = {}

local AMBER, WHITE, DARK, LINE = hex("ffc145"), hex("f5efe0"), hex("38363a"), hex("09090b")
local TILE_COLOR = hex("6f6d72")

local N = #C.Drum
local COUNT = N * 2 -- tiles on the strip; it runs round and round
local SHOWN = 9 -- how many fit in the bar
local SIZE, PITCH = 68, 75 -- a tile, and from one tile to the next
local WIDTH, HEIGHT = SHOWN * PITCH + 17, 94
local RUN = 34 -- about how many tiles go by in one spin
local POP = 0.2
local TOUCH = C.SpinTime - 1.15 -- the strip comes to rest a little past the prize...
local STOP = C.SpinTime - 0.8 -- ...and has slid back onto its middle
local LEAVE, GONE = C.SpinTime + 1, C.SpinTime + 1.2
local OVER = 0.3 -- in tiles; under half, so the gun between the arrows stays the prize

-- The gun on each tile: once in order, once mixed, never two the same side by side
local strip = {}
for i = 1, N do
	strip[i] = C.Drum[i]
	strip[N + i] = C.Drum[(i - 1) * 3 % N + 1]
end

local function smooth(k)
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end

-- How many tiles have gone by at time t
local function travel(from, goal, t)
	local far = goal - from + OVER
	if t < TOUCH then
		return from + far * (1 - (1 - math.max(t, 0) / TOUCH) ^ 3)
	end
	return goal + OVER * (1 - smooth((t - TOUCH) / (STOP - TOUCH)))
end
-- The tile between the arrows
local function under(at)
	return math.round(at) % COUNT + 1
end
GunDrum.strip, GunDrum.travel, GunDrum.under = strip, travel, under

-- kit = Hud's own helpers: make, text, panel, icon, root, play, art
function GunDrum.new(kit)
	local make, text, play = kit.make, kit.text, kit.play
	local CENTER = Enum.TextXAlignment.Center

	-- just under the progress bar
	local base = kit.root("Drum", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 0), UDim2.fromOffset(WIDTH, 230))
	base.Visible = false
	local hudScale = base:FindFirstChildOfClass("UIScale")
	local body = make("Frame", {
		Name = "Body",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 176),
		Size = UDim2.fromOffset(WIDTH, HEIGHT),
		BackgroundTransparency = 1,
	}, base)
	local pop = make("UIScale", {}, body)

	local bar = kit.panel(body, UDim2.new(), UDim2.fromOffset(WIDTH, HEIGHT), DARK, LINE)
	bar.Name = "Bar"
	bar:FindFirstChildOfClass("UIStroke").Thickness = 4
	local window = make("Frame", {
		Name = "Window",
		Position = UDim2.fromOffset(6, 4),
		Size = UDim2.new(1, -12, 1, -8),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = 2,
	}, bar)

	local tiles = {}
	for i, id in strip do
		local color = hex(C.Rarities[C.Items[id].rarity].color)
		local f = make("Frame", {
			Name = id,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(SIZE, SIZE),
			BackgroundColor3 = TILE_COLOR,
		}, window)
		local edge = make("UIStroke", { Color = color, Thickness = 3, LineJoinMode = Enum.LineJoinMode.Miter }, f)
		local size = make("UIScale", {}, f)
		make("Frame", { Position = UDim2.new(0, 4, 1, -6), Size = UDim2.new(1, -8, 0, 4), BackgroundColor3 = LINE }, f)
		local set, view = kit.icon(f, UDim2.new(1, -2, 1, -8), UDim2.fromOffset(1, 0))
		view.ZIndex = 2
		local lock = kit.art.icon(f, "lock", UDim2.new(0.5, -13, 0.5, -15), UDim2.fromOffset(26, 26))
		lock.ZIndex = 3
		tiles[i] = { id = id, frame = f, edge = edge, size = size, set = set, view = view, lock = lock, color = color }
	end
	-- the ends of the strip fade into the bar
	for side = 0, 1 do
		local f = make("Frame", {
			Name = "Fade",
			AnchorPoint = Vector2.new(side, 0),
			Position = UDim2.fromScale(side, 0),
			Size = UDim2.new(0, 84, 1, 0),
			BackgroundColor3 = DARK,
			ZIndex = 5,
		}, window)
		make("UIGradient", { Rotation = side * 180, Transparency = NumberSequence.new(0, 1) }, f)
	end

	-- a stepped arrow above and below the middle
	local arrows = {}
	for side = -1, 1, 2 do
		local y = HEIGHT / 2 + side * (HEIGHT / 2 + 3)
		for i, w in { 26, 18, 10, 4 } do
			local at = UDim2.fromOffset(WIDTH / 2, y - side * (i - 1) * 4)
			make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = at,
				Size = UDim2.fromOffset(w + 6, 10),
				BackgroundColor3 = LINE,
				ZIndex = 6,
			}, body)
			table.insert(arrows, make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = at,
				Size = UDim2.fromOffset(w, 4),
				BackgroundColor3 = AMBER,
				ZIndex = 7,
			}, body))
		end
	end

	local title = text(body, "", 17, AMBER, {
		Name = "Title",
		Position = UDim2.new(0, 0, 0, -37),
		Size = UDim2.new(1, 0, 0, 24),
		TextXAlignment = CENTER,
	})
	local prize = text(body, "", 17, WHITE, {
		Name = "Prize",
		Position = UDim2.new(0, 0, 1, 14),
		Size = UDim2.new(1, 0, 0, 24),
		TextXAlignment = CENTER,
		Visible = false,
	})

	-- make room when a boss bar or a big announcement is up
	local function clear()
		local banner, boss = play:FindFirstChild("Banner", true), play:FindFirstChild("Boss", true)
		return banner and banner.Visible and 190 or boss and boss.Visible and 66 or 0
	end

	local now -- the spin on show

	-- Draw the bar as it stands t seconds in. Returns the tile between the arrows.
	local function draw(t)
		local s = now
		local gone = math.clamp((t - LEAVE) / (GONE - LEAVE), 0, 1)
		local won = t - STOP -- seconds since it stopped
		local on = won >= 0
		local room = play.AbsoluteSize.X / hudScale.Scale - 24
		pop.Scale = math.min(1, room / WIDTH) * math.max(smooth(t / POP) * (1 - gone * gone), 0.001)

		local want = clear()
		s.drop = s.drop and s.drop + (want - s.drop) * 0.2 or want
		body.Position = UDim2.new(0.5, 0, 0, 176 + math.round(s.drop))

		local at = travel(s.from, s.goal, t)
		for i, tile in tiles do
			local d = (i - 1 - at + COUNT / 2) % COUNT - COUNT / 2
			local seen = math.abs(d) < SHOWN / 2 + 0.6
			tile.frame.Visible = seen
			if seen then
				tile.frame.Position = UDim2.new(0.5, math.round(d * PITCH), 0.5, 0)
			end
		end
		if on ~= s.on then
			s.on = on
			title.Text = on and "YOU GOT" or "SCRAP VAULT"
			prize.Visible = on
			for _, a in arrows do
				a.BackgroundColor3 = on and s.color or AMBER
			end
		end
		if on then
			local win = tiles[s.slot]
			win.size.Scale = 1 + 0.08 * smooth(won / 0.12)
			win.frame.BackgroundColor3 = TILE_COLOR:Lerp(s.color, 0.45):Lerp(WHITE, 0.7 * math.exp(-won * 7))
		end
		return under(at)
	end

	local drum = {}
	function drum.spin(id, stage, onTick, onDone)
		local row = C.GunOdds[stage]
		local slot = table.find(strip, id) or 1
		if math.random() < 0.5 then
			slot = table.find(strip, id, N + 1) or slot -- every gun is on the strip twice
		end
		local rarity = C.Items[id].rarity
		for _, tile in tiles do
			local locked = row[C.Items[tile.id].rarity] == 0 and tile.id ~= id
			tile.set(tile.id, locked) -- guns you cannot roll yet stay dark
			tile.lock.Visible = locked
			tile.edge.Color = locked and hex("2a292d") or tile.color
			tile.frame.BackgroundColor3 = locked and hex("454348") or TILE_COLOR
			tile.size.Scale = 1
		end
		local from = math.random(0, COUNT - 1)
		now = {
			from = from,
			goal = from + RUN + (slot - 1 - from - RUN) % COUNT,
			slot = slot,
			rarity = rarity,
			color = hex(C.Rarities[rarity].color),
			born = os.clock(),
			last = under(from),
			tick = onTick,
			done = onDone,
		}
		prize.Text = C.Rarities[rarity].name .. "  " .. string.upper(C.Items[id].name)
		prize.TextColor3 = now.color
		draw(0)
		base.Visible = true
	end

	function drum.step()
		local s = now
		if not s then
			return
		end
		local t = os.clock() - s.born
		local front = draw(t)
		if front ~= s.last then
			s.last = front
			s.tick()
		end
		if t >= STOP and not s.ended then
			s.ended = true
			s.done(C.Rarities[s.rarity])
		end
		if t > GONE and now == s then
			now = nil
			base.Visible = false
		end
	end

	-- fetch the gun pictures while you are still in the lobby, so the first spin does not stutter
	task.spawn(function()
		local views = {}
		for i, tile in tiles do
			tile.set(tile.id, false)
			views[i] = tile.view
		end
		pcall(function()
			game:GetService("ContentProvider"):PreloadAsync(views)
		end)
	end)
	return drum
end

return GunDrum
