-- The lobby's window pages: starter kits, the curse index and trophies.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local C = require(Shared:WaitForChild("Config"))
local Grades = require(Shared:WaitForChild("SpecialGrades"))
local me = Players.LocalPlayer
local xy, hex = UDim2.fromOffset, Color3.fromHex
local Pages = {}

local WHITE, GOLD, GREY, GREEN = hex("f5efe0"), hex("ffc145"), hex("a9a7b0"), hex("6fce7a")

local TROPHIES = {
	{ "FIRST DAWN", "SURVIVE NIGHT 1", "BestNight", 1 },
	{ "STILL STANDING", "SURVIVE NIGHT 3", "BestNight", 3 },
	{ "BLOCK KEEPER", "SURVIVE NIGHT 5", "BestNight", 5 },
	{ "TEN DEEP", "SURVIVE NIGHT 10", "BestNight", 10 },
	{ "LAST LIGHT", "SURVIVE NIGHT 20", "BestNight", 20 },
	{ "GRAVE DIGGER", "KILL 50 CURSES", "Kills", 50 },
	{ "EXORCIST", "KILL 250 CURSES", "Kills", 250 },
	{ "SPECIAL GRADE", "KILL 1000 CURSES", "Kills", 1000 },
	{ "REGULAR", "SURVIVE 10 NIGHTS IN TOTAL", "Nights", 10 },
	{ "VETERAN", "SURVIVE 50 NIGHTS IN TOTAL", "Nights", 50 },
}

function Pages.earned()
	local n = 0
	for _, t in TROPHIES do
		n += (me:GetAttribute(t[3]) or 0) >= t[4] and 1 or 0
	end
	return n
end

-- one entry per curse you can tell apart; several kinds share a body
local CURSES = {
	{ "Walker", C.Mobs.FingerBearer.title },
	{ "Crawler", C.Mobs.HiveMother.title },
	{ "Runner", C.Mobs.Mahito.title },
	{ "Screamer", "HOLLOW PRAYER" },
	{ "Brute", "SMALLPOX DEITY" },
	{ "Spitter", C.Mobs.ToxicKing.title },
	{ "Exploder", C.Mobs.Jogo.title },
	{ "Armored", C.Mobs.Abomination.title },
	{ "FrostWarden", C.Mobs.VoidColossus.title },
	{ "FieldMedic", "CHOSO, ESO, KECHIZU" },
	{ "HiveMonarch", "TAMAMO-NO-MAE" },
	{ "Sukuna", C.Mobs.Sukuna.title },
	{ "VoidReaper", C.Mobs.VoidReaper.title },
	{ "Naoya", C.Mobs.Naoya.title },
}
local HABITS = {
	claw = "LUNGES WITH ITS CLAWS", pounce = "POUNCES FROM AFAR", skitter = "SHORT, QUICK LEAPS",
	charge = "CHARGES", slam = "SLAMS THE GROUND", burrow = "DIGS UNDER YOU", emberslam = "BURNING SLAM",
	scream = "SCREAMS", call = "CALLS OTHERS", leap = "LEAPS", heal = "HEALS OTHERS", spit = "SPITS",
	bigspit = "SPITS POOLS", shockspit = "SPITS SHOCKS", fuse = "BLOWS UP", bite = "BITES", frost = "FREEZES", nova = "BURSTS",
}

-- how fast it runs at you: the same sum the server does
local function runs(spec)
	local H = C.Hunt
	local top = math.max(spec.speed >= H.quick and H.quickTop or H.top, spec.speed)
	return math.floor(math.min(spec.speed * H.rush, top) + 0.5)
end

local function firstNight(kind)
	for _, w in C.Waves do
		if w[1] == kind then
			return w[2], false
		end
	end
	local i = table.find(C.NightBosses, kind)
	return i and i * C.BossEvery or 1, true
end

function Pages.start(Hud)
	local U = Hud.ui
	local make, text, panel, button, slot, art = U.make, U.text, U.panel, U.button, U.slot, U.art
	local mid = Enum.TextXAlignment.Center
	U.titles.kits, U.titles.index, U.titles.trophies = "STARTER KITS", "CURSE INDEX", "TROPHIES"

	local function bar(parent, pos, w, h)
		local f = make("Frame", { Position = pos, Size = xy(w, h), BackgroundColor3 = hex("141318") }, parent)
		make("UIStroke", { Color = hex("0c0b0f"), Thickness = 2, LineJoinMode = Enum.LineJoinMode.Miter }, f)
		local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = GREEN }, f)
		make("Frame", { Size = UDim2.fromScale(1, 0.35), BackgroundColor3 = WHITE, BackgroundTransparency = 0.7 }, fill)
		return fill
	end

	------------------------------------------------------------------ kits

	local kits = U.page("kits")
	text(kits, "SURVIVE A NIGHT ONCE AND YOU START EVERY RUN WITH ITS SUPPLIES. THEY ADD UP", 13, GREY, { Position = xy(36, 10), Size = xy(888, 18), TextXAlignment = mid })
	local kitRows = {}
	for i, kit in C.StarterKits do
		local row = panel(kits, xy(36, 40 + (i - 1) * 106), xy(888, 94), hex("3a383f"))
		art.icon(row, "moon", xy(18, 21), xy(52, 52))
		text(row, "NIGHT " .. kit.night, 24, WHITE, { Position = xy(88, 34), Size = xy(180, 28) })
		for j, item in kit.items do
			local x = 290 + (j - 1) * 190
			local s = slot(row, xy(x, 15), 64)
			s.set({ id = item[1], n = item[2] })
			text(row, string.upper(C.Items[item[1]].name), 13, WHITE, { Position = xy(x + 74, 22), Size = xy(112, 50), TextWrapped = true })
		end
		local done = art.icon(row, "tick", xy(790, 23), xy(48, 48))
		local lock = art.icon(row, "lock", xy(790, 23), xy(48, 48))
		kitRows[i] = { row = row, done = done, lock = lock, night = kit.night }
	end

	------------------------------------------------------------------ index

	local index = U.page("index")
	local list = make("ScrollingFrame", {
		Position = xy(30, 10),
		Size = xy(370, 450),
		BackgroundTransparency = 1,
		ScrollBarThickness = 10,
		ScrollBarImageColor3 = GREY,
		CanvasSize = xy(0, #CURSES * 56 + 6),
	}, index)
	local card = panel(index, xy(418, 14), xy(512, 440), hex("2a2830"))
	local view = make("ViewportFrame", {
		Position = xy(14, 14),
		Size = xy(270, 412),
		BackgroundColor3 = hex("4a3f63"),
		Ambient = hex("b9b2c8"),
		LightColor = hex("fff1dc"),
		LightDirection = Vector3.new(-0.5, -0.8, 1),
	}, card)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(hex("ffffff"), hex("6c5f8e")) }, view)
	local cam = make("Camera", { FieldOfView = 30 }, view)
	view.CurrentCamera = cam
	local name = text(card, "", 21, GOLD, { Position = xy(300, 20), Size = xy(200, 56), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
	local seen = text(card, "", 14, WHITE, { Position = xy(300, 84), Size = xy(200, 40), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
	local stats = {}
	for i, s in { { "HEALTH", "hp", 300, "c8372f" }, { "SPEED", "speed", 20, "4f9fd6" }, { "DAMAGE", "dmg", 40, "d98a2b" } } do
		local y = 136 + (i - 1) * 58
		text(card, s[1], 14, GREY, { Position = xy(300, y), Size = xy(120, 18) })
		local n = text(card, "", 14, WHITE, { Position = xy(400, y), Size = xy(96, 18), TextXAlignment = Enum.TextXAlignment.Right })
		local fill = bar(card, xy(300, y + 24), 196, 14)
		fill.BackgroundColor3 = hex(s[4])
		stats[i] = { n = n, fill = fill, key = s[2], max = s[3] }
	end
	local habits = text(card, "", 14, WHITE, { Position = xy(300, 316), Size = xy(200, 110), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
	local rows, chosen, model, body = {}, 1, nil, nil
	local function choose(i)
		chosen = i
		local kind = CURSES[i][1]
		local spec = C.Mobs[kind]
		if model then
			model:Destroy()
		end
		model = Instance.new("Model")
		body = { kind = kind, base = CFrame.identity, half = 0, spec = spec, t = 0 }
		Grades.build(body, model, { 0, 0, 0, 0, 0, 0 }, 6)
		model.Parent = view
		cam.CFrame = CFrame.lookAt(Vector3.new(-4.5, 4.2, -14.5), Vector3.new(0, 2.9, 0))
		name.Text = CURSES[i][2]
		local night, boss = firstNight(kind)
		seen.Text = (boss and "BOSS\n" or "") .. "FROM NIGHT " .. night
		for _, s in stats do
			local top = boss and s.key == "hp" and 3600 or s.max
			local n = s.key == "speed" and runs(spec) or spec[s.key]
			s.n.Text = tostring(n)
			s.fill.Size = UDim2.fromScale(math.clamp(n / top, 0.03, 1), 1)
		end
		local lines = {}
		for _, m in spec.moves or {} do
			table.insert(lines, HABITS[m] or string.upper(m))
		end
		if spec.armor then
			table.insert(lines, "SHRUGS OFF BULLETS")
		end
		habits.Text = #lines > 0 and table.concat(lines, "\n") or "WALKS STRAIGHT AT YOU"
		for j, b in rows do
			b.BackgroundColor3 = hex(j == i and "6a4f9e" or "3a383f")
		end
	end
	for i, entry in CURSES do
		local night, boss = firstNight(entry[1])
		local b = button(list, "", xy(4, (i - 1) * 56 + 4), xy(346, 48), hex("3a383f"), function()
			choose(i)
		end)
		text(b, entry[2], 15, WHITE, { Position = xy(14, 14), Size = xy(230, 20) })
		text(b, (boss and "BOSS " or "NIGHT ") .. night, 13, boss and hex("ff8a7a") or GREY, { Position = xy(236, 15), Size = xy(96, 18), TextXAlignment = Enum.TextXAlignment.Right })
		rows[i] = b
	end
	game:GetService("RunService").Heartbeat:Connect(function(dt)
		if Hud.open ~= "index" or not body then
			return
		end
		body.t += dt
		local parts, frames = {}, {}
		Grades.draw(body, CFrame.Angles(0, math.sin(body.t * 0.6) * 0.5, 0), parts, frames)
		for i, p in parts do
			p.CFrame = frames[i]
		end
	end)

	------------------------------------------------------------------ trophies

	local trophies = U.page("trophies")
	local cups = {}
	for i, t in TROPHIES do
		local col, line = (i - 1) % 2, (i - 1) // 2
		local row = panel(trophies, xy(36 + col * 450, 12 + line * 90), xy(438, 80), hex("3a383f"))
		local pic = art.icon(row, "trophy", xy(14, 14), xy(52, 52))
		text(row, t[1], 17, WHITE, { Position = xy(80, 10), Size = xy(250, 22) })
		text(row, t[2], 13, GREY, { Position = xy(80, 34), Size = xy(300, 16) })
		local n = text(row, "", 13, GOLD, { Position = xy(322, 12), Size = xy(104, 18), TextXAlignment = Enum.TextXAlignment.Right })
		cups[i] = { row = row, pic = pic, n = n, fill = bar(row, xy(80, 58), 344, 10), key = t[3], goal = t[4] }
	end

	local function refresh()
		local best = me:GetAttribute("BestNight") or 0
		for _, k in kitRows do
			local open = best >= k.night
			k.done.Visible, k.lock.Visible = open, not open
			k.row.BackgroundColor3 = hex(open and "3d5a38" or "3a383f")
		end
		for _, c in cups do
			local have = math.min(me:GetAttribute(c.key) or 0, c.goal)
			local done = have >= c.goal
			c.n.Text = have .. "/" .. c.goal
			c.fill.Size = UDim2.fromScale(have / c.goal, 1)
			c.fill.BackgroundColor3 = done and GOLD or GREEN
			c.pic.ImageColor3 = done and Color3.new(1, 1, 1) or hex("3c3a42")
			c.row.BackgroundColor3 = hex(done and "5a4a2a" or "3a383f")
		end
	end
	for _, key in { "BestNight", "Kills", "Nights" } do
		me:GetAttributeChangedSignal(key):Connect(refresh)
	end
	refresh()
	U.opened.index = function()
		choose(chosen)
	end
end

return Pages
