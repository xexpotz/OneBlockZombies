-- Your bag and crafting, laid out like Minecraft: a 2x2 grid in your bag, 3x3 beside a crafting table,
-- a furnace page, and a recipe book. Items in the grid or on the cursor never leave your bag until the
-- server crafts: they are only counted as lent out, so nothing can get lost.
local input = game:GetService("UserInputService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local C = require(Shared:WaitForChild("Config"))
local Rules = require(Shared:WaitForChild("Rules"))
local U = UDim2.fromOffset
local color = Color3.fromHex
local T = Enum.UserInputType
local OUT = "out"
local NEAR = 16 -- studs; the server checks the same distance
local W, H, TOP, BOOK = 516, 490, 50, 278
local COLUMNS = 5

return function(hud, make, icon)
	local gui = hud.gui
	local me = Players.LocalPlayer

	local root = make("Frame", { Name = "Craft", Visible = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 9 }, gui)
	local scale = make("UIScale", {}, root)
	local function rect(parent, x, y, w, h, c)
		return make("Frame", { Position = U(x, y), Size = U(w, h), BackgroundColor3 = color(c) }, parent)
	end
	local function plate(name, w, h)
		local p = make("Frame", { Name = name, Active = true, Size = U(w, h), BackgroundColor3 = color("181818") }, root)
		rect(p, 0, 0, w - 3, h - 3, "555555")
		rect(p, 0, 0, w - 6, h - 6, "ffffff")
		rect(p, 4, 4, w - 10, h - 10, "c6c6c6")
		return p
	end
	local function label(parent, str, x, y, w, h, c, size)
		return make("TextLabel", { BackgroundTransparency = 1, Position = U(x, y), Size = U(w, h), Font = Enum.Font.Arcade, TextSize = size, TextColor3 = color(c), Text = str, TextXAlignment = Enum.TextXAlignment.Left }, parent)
	end
	-- a small raised stone button
	local function stone(parent, str, x, y, w, h, fn)
		local b = make("TextButton", { Position = U(x, y), Size = U(w, h), BackgroundColor3 = color("181818"), Text = "", AutoButtonColor = false }, parent)
		rect(b, 2, 2, w - 4, h - 4, "555555")
		rect(b, 2, 2, w - 6, h - 6, "ffffff")
		local face = rect(b, 4, 4, w - 8, h - 8, "a8a8a8")
		local t = label(b, str, 0, 0, w, h, "ffffff", 16)
		t.TextXAlignment, t.TextStrokeTransparency, t.TextStrokeColor3, t.ZIndex = Enum.TextXAlignment.Center, 0, color("2a2a2a"), 3
		b.Activated:Connect(fn)
		return b, face, t
	end

	local panel, book = plate("Main", W, H), plate("Book", BOOK - 8, H)
	local title = label(panel, "Crafting", 16, 5, 380, 37, "383838", 23)
	label(panel, "Inventory", 16, 208, 420, 37, "383838", 23)
	local close = make("TextButton", { Name = "Close", Position = U(448, 2), Size = U(62, 46), Text = "X", Font = Enum.Font.Arcade, TextColor3 = color("424242"), TextSize = 19, BackgroundTransparency = 1 }, panel)
	close.Activated:Connect(function()
		hud.show(nil)
	end)

	---------------------------------------------------------------- the state
	-- a stack = { id, n, src = { [bag slot] = how many of it come from there } }
	local grid, held, ghost = {}, nil, nil
	local mode = "hand" -- hand (2x2), table (3x3) or furnace
	local wide = 2
	local tab = "craft"
	local bookOpen, onlyReady = true, false
	local hover, press, painting
	local slots = {} -- 1..36 the bag, 101..109 the grid, "out" the result

	local function real(i)
		return hud.inv.slots[i] or nil
	end
	local function eachStack(fn)
		for c = 1, 9 do
			if grid[c] then
				fn(grid[c], c)
			end
		end
		if held then
			fn(held, 0)
		end
	end
	local function lent(i)
		local n = 0
		eachStack(function(s)
			n += s.src[i] or 0
		end)
		return n
	end
	local function seen(i)
		local s = real(i)
		local n = s and s.n - lent(i) or 0
		return n > 0 and { id = s.id, n = n } or nil
	end
	local function split(s, k) -- takes k off a stack
		local part = { id = s.id, n = 0, src = {} }
		for i, n in table.clone(s.src) do
			local m = math.min(n, k - part.n)
			if m > 0 then
				part.src[i], part.n = m, part.n + m
				s.src[i] = n > m and n - m or nil
				s.n -= m
			end
		end
		return part
	end
	local function join(s, part)
		for i, n in part.src do
			s.src[i] = (s.src[i] or 0) + n
		end
		s.n += part.n
	end
	local function tidy()
		if held and held.n <= 0 then
			held = nil
		end
		for c = 1, 9 do
			if grid[c] and grid[c].n <= 0 then
				grid[c] = nil
			end
		end
	end
	-- the bag changed under us: make sure everything lent out is really there
	local function recount()
		local left = {}
		for i = 1, C.SlotCount do
			left[i] = real(i) and real(i).n or 0
		end
		eachStack(function(s)
			local src, n = {}, 0
			local function pull(i, want)
				local m = real(i) and real(i).id == s.id and math.min(left[i], want) or 0
				if m > 0 then
					src[i], left[i], n = (src[i] or 0) + m, left[i] - m, n + m
				end
			end
			for i, m in s.src do
				pull(i, m)
			end
			for i = 1, C.SlotCount do
				if n < s.n then
					pull(i, s.n - n)
				end
			end
			s.src, s.n = src, n
		end)
		tidy()
	end
	-- moves items between bag slots here at once and tells the server
	local function move(i, j, n)
		local bag = hud.inv.slots
		local a, b = bag[i], bag[j]
		if not a or i == j then
			return
		end
		hud.act("move", i, j, n)
		if b and b.id ~= a.id then
			bag[i], bag[j] = b, a
		elseif not b and n >= a.n then
			bag[i], bag[j] = false, a
		else
			if not b then
				b = { id = a.id, n = 0 }
				bag[j] = b
			end
			b.n += n
			a.n -= n
			if a.n <= 0 then
				bag[i] = false
			end
		end
	end
	-- a slot that looks empty but is fully lent out: move what is really in it somewhere else
	local function vacate(i)
		for f = C.SlotCount, 1, -1 do
			if not real(f) then
				move(i, f, real(i).n)
				eachStack(function(s)
					s.src[f], s.src[i] = s.src[i], nil
				end)
				return true
			end
		end
		return false
	end

	local function near(id)
		local body = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
		local world = workspace:FindFirstChild("World")
		if body and world then
			for _, p in world:GetChildren() do
				if p.Name == id and p:IsA("BasePart") and (p.Position - body.Position).Magnitude < NEAR then
					return true
				end
			end
		end
		return false
	end

	-- what the grid makes now: recipe index and how many times
	local function result()
		if mode == "furnace" then
			local a, b = grid[1], grid[2]
			for i, r in C.Recipes do
				if r.cook and a and b and a.id == r.cook and b.id == r.fuel then
					local times = math.min(a.n // r.need[r.cook], b.n // r.need[r.fuel])
					if times > 0 then
						return i, times
					end
				end
			end
			return nil
		end
		local ids, least = {}, 64
		for c = 1, wide * wide do
			ids[c] = grid[c] and grid[c].id or false
			least = grid[c] and math.min(least, grid[c].n) or least
		end
		local i = Rules.craftMatch(C, ids, wide)
		return i, least
	end
	-- is the block this recipe needs close enough?
	local function allowed(r)
		return not r.near or near(r.near)
	end

	local paint
	local function craft(all)
		local i, times = result()
		local r = i and C.Recipes[i]
		if not r then
			return
		end
		if not allowed(r) then
			hud.toast("STAND NEAR A " .. string.upper(C.Items[r.near].name), "ff6b5e")
			return
		end
		times = all and times or 1
		local from = {}
		local function use(c, n)
			local part = split(grid[c], n)
			for s, m in part.src do
				table.insert(from, s)
				local bag = real(s)
				bag.n -= m
				if bag.n <= 0 then
					hud.inv.slots[s] = false
				end
			end
		end
		if r.cook then
			use(1, r.need[r.cook] * times)
			use(2, r.need[r.fuel] * times)
		else
			for c = 1, wide * wide do
				if grid[c] then
					use(c, times)
				end
			end
		end
		tidy()
		hud.act("craft", i, times, from)
	end

	---------------------------------------------------------------- picking up and putting down
	local function putInGrid(c, k)
		local at = grid[c]
		ghost = nil
		if not at then
			grid[c] = split(held, k)
		elseif at.id == held.id then
			join(at, split(held, math.min(k, Rules.stack(C, at.id) - at.n)))
		elseif k == held.n then
			grid[c], held = held, at
		end
		tidy()
	end
	local function putInBag(i, k)
		local at = seen(i)
		if at and at.id ~= held.id then
			-- swap, when all of what you hold comes from one slot
			local from, n = next(held.src)
			if k == held.n and n == held.n and real(from).n == n and lent(i) == 0 then
				move(from, i, n)
				held = { id = at.id, n = at.n, src = { [from] = at.n } }
			end
			return
		end
		if real(i) and real(i).id ~= held.id and not vacate(i) then
			return
		end
		local own = math.min(held.src[i] or 0, k)
		if own > 0 then
			held.src[i] = held.src[i] > own and held.src[i] - own or nil
			held.n -= own
			k -= own
		end
		for from, n in table.clone(held.src) do
			local room = Rules.stack(C, held.id) - (real(i) and real(i).n or 0)
			local m = math.min(n, k, room)
			if m > 0 and from ~= i then
				move(from, i, m)
				held.src[from] = n > m and n - m or nil
				held.n -= m
				k -= m
			end
		end
		tidy()
	end
	local function put(i, k)
		if i > 100 then
			putInGrid(i - 100, k)
		else
			putInBag(i, k)
		end
	end
	local function pick(i, half)
		if i > 100 then
			local s = grid[i - 100]
			if s then
				held = split(s, half and math.ceil(s.n / 2) or s.n)
				ghost = nil
				tidy()
			end
			return
		end
		local s = seen(i)
		if s then
			local n = half and math.ceil(s.n / 2) or s.n
			held = { id = s.id, n = n, src = { [i] = n } }
		end
	end
	local function quick(i) -- shift click
		if i > 100 then
			grid[i - 100] = nil
			return
		end
		local s = seen(i)
		if not s or lent(i) > 0 then
			return
		end
		local a, b = 1, 9
		if i <= 9 then
			a, b = 10, 36
		end
		for j = a, b do
			local d = real(j)
			local room = d and d.id == s.id and Rules.stack(C, s.id) - d.n or 0
			if room > 0 then
				local n = math.min(room, s.n)
				move(i, j, n)
				s.n -= n
				if s.n <= 0 then
					return
				end
			end
		end
		for j = a, b do
			if not real(j) then
				move(i, j, s.n)
				return
			end
		end
	end

	-- the recipe book lays the items out for you; again adds one more, shift lays out all you can
	local function total(id)
		local n = 0
		for i = 1, C.SlotCount do
			local s = real(i)
			n += s and s.id == id and s.n or 0
		end
		return n
	end
	local function possible(r)
		local k = 64
		for id, n in r.need do
			k = math.min(k, total(id) // n)
		end
		return k
	end
	local function layout(r)
		if r.cook then
			return { [1] = { r.cook, r.need[r.cook] }, [2] = { r.fuel, r.need[r.fuel] } }
		end
		local cells = {}
		for y, row in r.grid do
			for x = 1, #row do
				local letter = string.sub(row, x, x)
				if letter ~= "." then
					cells[(y - 1) * wide + x] = { r.key[letter], 1 }
				end
			end
		end
		return cells
	end
	local function fill(i, all)
		local r = C.Recipes[i]
		if not r.cook and not Rules.fits(r, wide) then
			hud.toast("STAND NEAR A CRAFTING TABLE", "ff6b5e")
			return
		end
		local was, times = result()
		local most = possible(r)
		local k = all and most or math.min(was == i and times + 1 or 1, most)
		grid, held, ghost = {}, nil, nil
		local cells = layout(r)
		if k < 1 then
			ghost = cells
			return
		end
		for c, want in cells do
			local s = { id = want[1], n = 0, src = {} }
			local n = want[2] * k
			grid[c] = s
			for b = C.SlotCount, 1, -1 do
				local at = s.n < n and seen(b)
				if at and at.id == s.id then
					local m = math.min(at.n, n - s.n)
					s.src[b], s.n = m, s.n + m
				end
			end
		end
	end

	---------------------------------------------------------------- slots
	local function art(parent, size)
		local own = { parent = parent }
		own.set, own.view = icon(parent, U(size - 8, size - 8), U(4, 4))
		local shadow = label(parent, "", 0, size - 21, size, 23, "353535", 19)
		local count = label(parent, "", -2, size - 23, size, 23, "ffffff", 19)
		for _, o in { shadow, count } do
			o.TextXAlignment, o.ZIndex = Enum.TextXAlignment.Right, 3
		end
		return function(s)
			own.set(s and s.id or nil)
			count.Text = s and s.n > 1 and tostring(s.n) or ""
			shadow.Text = count.Text
		end, own
	end
	-- Two places swap their pictures. A new picture stays empty until its texture is there, so what you pick
	-- up or put down takes along the one that is already drawn.
	local function trade(a, b)
		a.set, a.view, b.set, b.view = b.set, b.view, a.set, a.view
		a.view.Parent, b.view.Parent = a.parent, b.parent
	end
	local function cell(i, x, y, size, parent)
		local b = make("TextButton", { Name = "Slot" .. i, Text = "", AutoButtonColor = false, BackgroundColor3 = color("ffffff"), Size = U(size, size), Position = U(x, y) }, parent or panel)
		rect(b, 0, 0, size - 3, size - 3, "373737")
		local face = rect(b, 3, 3, size - 6, size - 6, "8b8b8b")
		local set, own = art(b, size)
		local missing = make("Frame", { Position = U(3, 3), Size = U(size - 6, size - 6), BackgroundColor3 = color("c23b3b"), BackgroundTransparency = 0.5, Visible = false, ZIndex = 4 }, b)
		slots[i] = { btn = b, fill = face, set = set, art = own, missing = missing }
		return b
	end
	for n = 0, 26 do
		cell(10 + n, 15 + n % 9 * 54, 246 + math.floor(n / 9) * 54, 54)
	end
	for n = 0, 8 do
		cell(n + 1, 15 + n * 54, 420, 54)
	end
	for c = 1, 9 do
		cell(100 + c, 0, 0, 54)
	end
	cell(OUT, 0, 0, 78)

	-- the arrow
	local arrow = make("Frame", { Name = "Arrow", BackgroundTransparency = 1, Size = U(66, 48) }, panel)
	local arrowParts = { rect(arrow, 0, 19, 40, 10, "8b8b8b") }
	for k = 0, 5 do
		table.insert(arrowParts, rect(arrow, 36 + k * 4, 2 + k * 4, 4, 44 - k * 8, "8b8b8b"))
	end
	-- the fire
	local flame = make("Frame", { Name = "Flame", BackgroundTransparency = 1, Size = U(40, 40) }, panel)
	local flameParts = {}
	for _, p in { { 8, 28, 24, 8 }, { 4, 16, 8, 14 }, { 28, 14, 8, 16 }, { 14, 8, 12, 20 }, { 18, 2, 6, 8 } } do
		table.insert(flameParts, rect(flame, p[1], p[2], p[3], p[4], "8b8b8b"))
	end

	-- you, looking at the cursor
	local mirror = make("Frame", { Name = "You", Position = U(70, 40), Size = U(132, 162), BackgroundColor3 = color("ffffff") }, panel)
	rect(mirror, 0, 0, 129, 159, "373737")
	local view = make("ViewportFrame", { Position = U(3, 3), Size = U(126, 156), BackgroundColor3 = color("000000"), Ambient = color("b8b8b8"), LightColor = color("ffffff"), LightDirection = Vector3.new(0.4, -1, 1) }, mirror)
	local stage = make("WorldModel", {}, view)
	local lens = make("Camera", { FieldOfView = 20 }, view)
	view.CurrentCamera = lens
	local twin
	local function dressTwin(on)
		if twin then
			twin:Destroy()
			twin = nil
		end
		local char = on and me.Character
		if not char then
			return
		end
		local was = char.Archivable
		char.Archivable = true
		twin = char:Clone()
		char.Archivable = was
		if not twin then
			return
		end
		for _, o in twin:GetDescendants() do
			if o:IsA("LuaSourceContainer") or o:IsA("Sound") or o:IsA("BillboardGui") then
				o:Destroy()
			elseif o:IsA("BasePart") then
				o.Anchored = true
				o.LocalTransparencyModifier = 0
			end
		end
		twin.Parent = stage
		twin:PivotTo(CFrame.new())
		lens.CFrame = CFrame.lookAt(Vector3.new(0, 0.2, -21), Vector3.new(0, -0.45, 0))
	end
	local vest = make("Frame", { Name = "Armor", Position = U(15, 40), Size = U(54, 54), BackgroundColor3 = color("ffffff") }, panel)
	rect(vest, 0, 0, 51, 51, "373737")
	rect(vest, 3, 3, 48, 48, "8b8b8b")
	local setVest = art(vest, 54)

	-- the book button: a small green book
	local bookButton = make("TextButton", { Name = "BookButton", Text = "", AutoButtonColor = false, Size = U(48, 44), BackgroundColor3 = color("181818") }, panel)
	rect(bookButton, 2, 2, 42, 38, "ffffff")
	rect(bookButton, 5, 5, 39, 35, "a8a8a8")
	rect(bookButton, 11, 9, 26, 26, "1f5c22")
	rect(bookButton, 14, 9, 23, 22, "3fa845")
	rect(bookButton, 14, 31, 23, 3, "f1ead2")
	rect(bookButton, 20, 14, 11, 8, "f4d35e")

	---------------------------------------------------------------- the strip above: tabs, emeralds, leaving
	local strip = make("Frame", { Name = "Strip", BackgroundTransparency = 1, Size = U(W, TOP) }, root)
	local tabs = {}
	local setTab
	for k, t in { { "craft", "table" }, { "furnace", "furnace" } } do
		local b = make("TextButton", { Name = t[1], Text = "", AutoButtonColor = false, Position = U(8 + (k - 1) * 66, 0), Size = U(60, TOP + 6), BackgroundColor3 = color("181818") }, strip)
		rect(b, 3, 3, 54, TOP + 3, "ffffff")
		local face = rect(b, 6, 6, 51, TOP, "c6c6c6")
		icon(b, U(40, 40), U(10, 6))(t[2])
		b.Activated:Connect(function()
			setTab(t[1])
		end)
		tabs[t[1]] = face
	end
	icon(strip, U(32, 32), U(268, 8))("emerald")
	local gems = label(strip, "0", 304, 8, 70, 32, "ffffff", 20)
	gems.TextStrokeTransparency = 0
	local leaveAt = 0
	local leave, leaveFace, leaveText
	local function askLeave(asking)
		leaveText.Text = asking and "LEAVE?" or "LOBBY"
		leaveFace.BackgroundColor3 = color(asking and "b03a30" or "a8a8a8")
	end
	leave, leaveFace, leaveText = stone(strip, "LOBBY", W - 122, 4, 114, 40, function()
		if os.clock() - leaveAt < 3 then
			leaveAt = 0
			askLeave(false)
			hud.leave()
			return
		end
		leaveAt = os.clock()
		local this = leaveAt
		askLeave(true)
		task.delay(3, function()
			if leaveAt == this then
				askLeave(false)
			end
		end)
	end)

	---------------------------------------------------------------- the recipe book
	label(book, "Recipes", 14, 5, 150, 37, "383838", 23)
	local _, readyFace, readyText = stone(book, "ALL", 154, 8, 102, 34, function()
		onlyReady = not onlyReady
		paint()
	end)
	local list = make("ScrollingFrame", { Name = "List", Position = U(10, 48), Size = U(BOOK - 28, H - 62), BackgroundColor3 = color("8b8b8b"), ScrollBarThickness = 6, ScrollBarImageColor3 = color("373737"), CanvasSize = UDim2.new() }, book)
	local entries = {}
	for i, r in C.Recipes do
		local b = make("TextButton", { Name = r.out .. i, Text = "", AutoButtonColor = false, Size = U(46, 46), BackgroundColor3 = color("181818") }, list)
		local face = rect(b, 2, 2, 42, 42, "c6c6c6")
		art(b, 46)({ id = r.out, n = r.n })
		local cover = make("Frame", { Position = U(2, 2), Size = U(42, 42), BackgroundColor3 = color("7a2a2a"), BackgroundTransparency = 0.45, ZIndex = 4 }, b)
		b.Activated:Connect(function()
			fill(i, input:IsKeyDown(Enum.KeyCode.LeftShift) or input:IsKeyDown(Enum.KeyCode.RightShift))
			paint()
		end)
		entries[i] = { btn = b, face = face, cover = cover }
	end

	---------------------------------------------------------------- cursor and tooltip
	local carried = make("Frame", { Name = "Carried", BackgroundTransparency = 1, Size = U(54, 54), Visible = false, ZIndex = 12 }, root)
	local carriedArt, carriedOwn = art(carried, 54)
	local tip = make("Frame", { Name = "Tip", BackgroundColor3 = color("170d23"), BackgroundTransparency = 0.06, Visible = false, ZIndex = 14 }, root)
	make("UIStroke", { Color = color("3b1a78"), Thickness = 2, LineJoinMode = Enum.LineJoinMode.Miter }, tip)
	local tipName = label(tip, "", 9, 5, 300, 20, "ffffff", 16)
	local tipBody = label(tip, "", 9, 26, 300, 20, "b8b8c8", 14)
	tipBody.TextYAlignment, tipBody.RichText = Enum.TextYAlignment.Top, true
	local function showTip(name, lines, at)
		tipName.Text, tipBody.Text = name, table.concat(lines, "\n")
		local w = math.max(tipName.TextBounds.X, tipBody.TextBounds.X) + 20
		local h = 28 + (#lines > 0 and tipBody.TextBounds.Y + 6 or 0)
		tip.Size = U(w, h)
		tipBody.Size = U(w, h - 28)
		tip.Position = U(math.min(at.X + 16, root.Size.X.Offset - w), math.max(at.Y - h - 6, 0))
		tip.Visible = true
	end

	---------------------------------------------------------------- drawing
	local function place(b, x, y)
		slots[b].btn.Position, slots[b].btn.Visible = U(x, y), true
	end
	local function arrange()
		for c = 1, 9 do
			slots[100 + c].btn.Visible = false
		end
		local hand = mode == "hand"
		mirror.Visible, vest.Visible, flame.Visible = hand, hand, mode == "furnace"
		if hand then
			title.Text, title.Position = "Crafting", U(232, 5)
			for c = 0, 3 do
				place(101 + c, 232 + c % 2 * 54, 62 + c // 2 * 54)
			end
			arrow.Position = U(348, 92)
			place(OUT, 422, 77)
			bookButton.Position = U(18, 158)
		elseif mode == "table" then
			title.Text, title.Position = "Crafting", U(84, 5)
			for c = 0, 8 do
				place(101 + c, 84 + c % 3 * 54, 40 + c // 3 * 54)
			end
			arrow.Position = U(268, 97)
			place(OUT, 356, 82)
			bookButton.Position = U(18, 99)
		else
			title.Text, title.Position = "Furnace", U(84, 5)
			place(101, 148, 40)
			place(102, 148, 148)
			flame.Position = U(155, 101)
			arrow.Position = U(236, 97)
			place(OUT, 332, 82)
			bookButton.Position = U(18, 99)
		end
		tabs.craft.BackgroundColor3 = color(tab == "craft" and "c6c6c6" or "8b8b8b")
		tabs.furnace.BackgroundColor3 = color(tab == "furnace" and "c6c6c6" or "8b8b8b")
	end
	local function fit()
		local w = W + (bookOpen and BOOK or 0)
		root.Size = U(w, H + TOP)
		book.Visible, book.Position = bookOpen, U(0, TOP)
		panel.Position, strip.Position = U(w - W, TOP), U(w - W, 0)
		local a = gui.AbsoluteSize
		scale.Scale = math.min(1.55, (a.X - 16) / w, (a.Y - 20) / (H + TOP)) * (a.Y > 500 and 0.8 or 1) -- phones need the full size to tap
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)

	-- which page fits where you stand
	local function settle()
		local new = tab == "furnace" and "furnace" or near("table") and "table" or "hand"
		if new ~= mode then
			grid, ghost = {}, nil -- everything goes back to the bag
			mode, wide = new, new == "table" and 3 or 2
		end
		arrange()
	end
	setTab = function(name)
		tab = name
		settle()
		paint()
	end

	paint = function()
		if not root.Visible then
			return
		end
		recount()
		for i, b in slots do
			local s
			b.missing.Visible = false
			if i == OUT then
				local r, times = result()
				s = r and { id = C.Recipes[r].out, n = C.Recipes[r].n } or nil
				for _, p in arrowParts do
					p.BackgroundColor3 = color(r and "ffffff" or "8b8b8b")
				end
				for k, p in flameParts do
					p.BackgroundColor3 = color(not r and "8b8b8b" or k == 1 and "ffd24a" or "f08a24")
				end
			elseif i > 100 then
				s = grid[i - 100]
				local g = not s and ghost and ghost[i - 100]
				if g then
					s = { id = g[1], n = g[2] }
					b.missing.Visible = true
				end
			else
				s = seen(i)
			end
			b.set(s)
			b.fill.BackgroundColor3 = color(i == hover and "c5c5c5" or "8b8b8b")
		end
		carried.Visible = held ~= nil
		carriedArt(held)
		gems.Text = tostring(total("emerald"))
		leave.Visible = not hud.inLobby
		local best
		for i = 1, C.SlotCount do
			local s = real(i)
			local worth = s and C.Items[s.id].armor
			if worth and (not best or worth > C.Items[best.id].armor) then
				best = s
			end
		end
		setVest(best)
		readyText.Text = onlyReady and "CAN MAKE" or "ALL"
		readyFace.BackgroundColor3 = color(onlyReady and "4f9a45" or "a8a8a8")
		local k = 0
		for i, e in entries do
			local r = C.Recipes[i]
			local ready = possible(r) > 0 and (r.cook and near("furnace") or not r.cook and Rules.fits(r, wide) and (not r.near or mode == "table"))
			local shown = (r.cook ~= nil) == (mode == "furnace") and (ready or not onlyReady)
			e.btn.Visible, e.cover.Visible = shown, not ready
			if shown then
				e.btn.Position = U(4 + k % COLUMNS * 47, 4 + k // COLUMNS * 47)
				k += 1
			end
		end
		list.CanvasSize = U(0, math.ceil(k / COLUMNS) * 47 + 8)
	end

	---------------------------------------------------------------- mouse and touch
	local function inside(b, p)
		local q = p - b.AbsolutePosition
		return b.Visible and q.X >= 0 and q.Y >= 0 and q.X < b.AbsoluteSize.X and q.Y < b.AbsoluteSize.Y
	end
	local function hit(p)
		for i, b in slots do
			if inside(b.btn, p) then
				return i
			end
		end
		return nil
	end
	local function point(o)
		return Vector2.new(o.Position.X, o.Position.Y)
	end
	local function down(i, right, shift)
		if i == OUT then
			if not held then
				craft(shift)
			end
		elseif held then
			local was = held.id
			put(i, right and 1 or held.n)
			if not held or held.id ~= was then
				trade(slots[i].art, carriedOwn)
			end
			return false
		elseif shift then
			quick(i)
		else
			pick(i, right)
			if held then
				trade(slots[i].art, carriedOwn)
			end
			return held ~= nil
		end
		return false
	end
	for i, b in slots do
		b.btn.InputBegan:Connect(function(o)
			local kind = o.UserInputType
			if kind ~= T.MouseButton1 and kind ~= T.MouseButton2 and kind ~= T.Touch then
				return
			end
			local right = kind == T.MouseButton2
			local shift = input:IsKeyDown(Enum.KeyCode.LeftShift) or input:IsKeyDown(Enum.KeyCode.RightShift)
			local had = held ~= nil
			local got = down(i, right, shift)
			press = got and { input = o, start = point(o), at = i } or nil
			painting = right and had and held ~= nil and i or nil
			paint()
		end)
		b.btn.Activated:Connect(function(o)
			if o and o.UserInputType == T.Gamepad1 then
				down(i, false, false)
				paint()
			end
		end)
	end
	bookButton.Activated:Connect(function()
		bookOpen = not bookOpen
		fit()
		paint()
	end)

	local function describe(p, at)
		for i, e in entries do
			if book.Visible and inside(e.btn, p) and inside(list, p) then
				local r = C.Recipes[i]
				local lines = {}
				for id, n in r.need do
					local have = total(id)
					table.insert(lines, string.format('<font color="#%s">%d/%d</font>  %s', have >= n and "7fe07f" or "ff7a6e", have, n, C.Items[id].name))
				end
				table.sort(lines)
				if r.cook and not near("furnace") then
					table.insert(lines, '<font color="#ffc145">Needs a furnace close by</font>')
				elseif r.near == "table" and mode ~= "table" then
					table.insert(lines, '<font color="#ffc145">Needs a crafting table close by</font>')
				end
				return showTip(C.Items[r.out].name .. (r.n > 1 and " x" .. r.n or ""), lines, at)
			end
		end
		local i = hover
		local id
		if i == OUT then
			local r = result()
			id = r and C.Recipes[r].out
		elseif i and i > 100 then
			local g = ghost and ghost[i - 100]
			id = grid[i - 100] and grid[i - 100].id or g and g[1]
		elseif i then
			id = seen(i) and seen(i).id
		end
		if id then
			showTip(C.Items[id].name, {}, at)
		else
			tip.Visible = false
		end
	end
	input.InputChanged:Connect(function(o)
		if not root.Visible or o.UserInputType ~= T.MouseMovement and o.UserInputType ~= T.Touch then
			return
		end
		local p = point(o)
		local at = (p - root.AbsolutePosition) / scale.Scale
		local i = hit(p)
		carried.Position = U(at.X - 27, at.Y - 27)
		if painting and held and i and i ~= painting and i ~= OUT and i > 100 then
			painting = i
			put(i, 1)
			paint()
		end
		if i ~= hover then
			hover = i
			paint()
		end
		if held then
			tip.Visible = false
		else
			describe(p, at)
		end
		if twin and mode == "hand" then
			local eye = mirror.AbsolutePosition + mirror.AbsoluteSize * Vector2.new(0.5, 0.25)
			local d = (p - eye) / 500
			twin:PivotTo(CFrame.Angles(0, math.clamp(-d.X, -0.7, 0.7), 0) * CFrame.Angles(math.clamp(-d.Y, -0.25, 0.25), 0, 0))
		end
	end)
	input.InputEnded:Connect(function(o)
		if not root.Visible then
			return
		end
		if o.UserInputType == T.MouseButton2 then
			painting = nil
		end
		local was = press
		if was and was.input == o then
			press = nil
			local p = point(o)
			local i = hit(p)
			if held and i and i ~= was.at and i ~= OUT and (p - was.start).Magnitude > 5 then
				local was = held.id
				put(i, held.n) -- dragged and let go
				if not held or held.id ~= was then
					trade(slots[i].art, carriedOwn)
				end
				paint()
			end
		end
	end)
	input.WindowFocusReleased:Connect(function()
		held, press, painting = nil, nil, nil
		paint()
	end)

	fit()
	arrange()
	return {
		refresh = paint,
		show = function(on, page)
			grid, held, ghost, press, painting, hover = {}, nil, nil, nil, nil, nil
			root.Visible, tip.Visible = on, false
			dressTwin(on)
			if on then
				tab = page or "craft"
				settle()
				fit()
				local p = input:GetMouseLocation()
				local at = (p - root.AbsolutePosition) / scale.Scale
				carried.Position = U(at.X - 27, at.Y - 27)
				paint()
			end
		end,
	}
end
