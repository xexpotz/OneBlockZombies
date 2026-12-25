-- Everything on screen. Built for a 1080 pixel tall screen and scaled to fit any other.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local C = require(Shared:WaitForChild("Config"))
local Rules = require(Shared:WaitForChild("Rules"))
local Look = require(Shared:WaitForChild("Look"))
local Stone = require(script.Parent:WaitForChild("Stone"))
local hex = Color3.fromHex
local Hud = { open = nil :: string?, inv = { slots = {}, spent = 0 }, hold = 1 }

local gui = Instance.new("ScreenGui")
gui.Name = "Hud"
gui.ResetOnSpawn, gui.IgnoreGuiInset = false, true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
Hud.gui = gui

-- Salvage look: deep teal plates, copper edges, amber lamps.
local FONT = Enum.Font.Arcade
local YELLOW, WHITE, DARK, LINE = hex("ffc145"), hex("f5efe0"), hex("232226"), hex("09090b")
local GREEN, RED, BLUE, GREY = hex("6fce7a"), hex("e2604a"), hex("e0a03c"), hex("8fa3a1")
local COPPER, SLOT, EDGE = hex("aaa8a4"), hex("383735"), hex("92918e")

local function round(o, r)
	if r < 12 then return end
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = o
end

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do
		(o :: any)[k] = v
	end
	if o:IsA("GuiObject") and not props.BorderSizePixel then
		o.BorderSizePixel = 0
	end
	o.Parent = parent
	return o
end

-- everything that belongs to a run sits in here, so the lobby can hide it all at once
local play = make("Frame", { Name = "Play", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)
Hud.play = play

local scales = {}
local function root(name, anchor, pos, size, parent)
	local f = make(
		"Frame",
		{ Name = name, AnchorPoint = anchor, Position = pos, Size = size, BackgroundTransparency = 1 },
		parent or play
	)
	scales[name] = make("UIScale", {}, f)
	return f
end

local function text(parent, str, size, color, props)
	size = math.max(size, 13) -- never smaller than this
	local t = make("TextLabel", {
		BackgroundTransparency = 1,
		Font = FONT,
		Text = str,
		TextSize = size + 3,
		TextColor3 = color or WHITE,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.fromOffset(200, size + 4),
	}, parent)
	for k, v in props or {} do
		(t :: any)[k] = v
	end
	make("UIStroke", { Color = LINE, Thickness = 1.5 }, t)
	return t
end

local function panel(parent, pos, size, color, line)
	local f = make("Frame", { Position = pos, Size = size, BackgroundColor3 = color or DARK }, parent)
	make("UIStroke", { Color = line or LINE, Thickness = 2, LineJoinMode = Enum.LineJoinMode.Miter }, f)
	round(f, 7)
	if size.Y.Scale > 0 or size.Y.Offset > 40 then
		Stone.bevel(f)
	end
	return f
end

local function button(parent, str, pos, size, color, fn)
	local b = make("TextButton", {
		Position = pos,
		Size = size,
		BackgroundColor3 = color,
		Text = str,
		Font = FONT,
		TextSize = 19,
		TextColor3 = WHITE,
		AutoButtonColor = true,
	}, parent)
	make("UIStroke", {
		Color = LINE,
		Thickness = 3, LineJoinMode = Enum.LineJoinMode.Miter,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, b)
	Stone.bevel(b)
	round(b, 7)
	if fn then
		b.Activated:Connect(fn)
	end
	return b
end

local function segments(parent, pos, width, height, n, color, empty)
	local f = panel(parent, pos, UDim2.fromOffset(width, height), hex("0f1c1d"), LINE)
	local list = {}
	local w = width / n
	for i = 1, n do
		local s = make("Frame", {
			Position = UDim2.fromOffset((i - 1) * w + 1, 1),
			Size = UDim2.fromOffset(w - 2, height - 2),
			BackgroundColor3 = hex(empty or "173510"),
		}, f)
		round(s, 3)
		local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = color }, s)
		round(fill, 3)
		make("Frame", { Size = UDim2.fromScale(1, 0.4), BackgroundColor3 = WHITE, BackgroundTransparency = 0.7 }, fill)
		list[i] = fill
	end
	return function(part)
		for i, fill in list do
			fill.Size = UDim2.fromScale(math.clamp(part * n - (i - 1), 0, 1), 1)
		end
	end,
		f
end

------------------------------------------------------------------ item icons

local Art=require(Shared:WaitForChild("PixelArt"))
local Skins=require(Shared:WaitForChild("GunSkins"))
local function icon(parent, size, pos)
	local v = make("ViewportFrame", {
		Size = size,
		Position = pos,
		BackgroundTransparency = 1,
		Ambient = hex("dcdce4"),
		LightColor = hex("ffffff"),
		LightDirection = Vector3.new(-0.6, -1, -0.8),
	}, parent)
	local cam = make("Camera", { FieldOfView = 20 }, v)
	v.CurrentCamera = cam
	local sprite
 local shown, worn
	return function(id, dim)
		if sprite then for _,r in sprite:GetChildren() do r.BackgroundColor3=dim and LINE or WHITE end end
		v.ImageColor3 = dim and hex("0c0c10") or WHITE
		local skin = id and Skins.on(Players.LocalPlayer, id) -- your guns are pictured with their skins
		if id == shown and skin == worn then
			return
		end
		shown, worn = id, skin
		v.Visible = id ~= nil -- the picture itself is redrawn late, so an emptied one would linger
		if sprite then sprite:Destroy() sprite=nil end
		local old = v:FindFirstChildOfClass("Model")
		if old then
			old:Destroy()
		end
		if id then
			sprite=Art.icon(id,v,dim)
   if sprite then return end
   local m = Look.item(id, 1, skin)
			m.Parent = v
			local cf, box = m:GetBoundingBox()
			local kind = C.Items[id].kind
			local dir = Vector3.new(0.8, 0.65, -1)
			if kind == "tool" or kind == "gun" then
				dir = Vector3.new(1, 0.15, 0.25)
			end
			-- guns are dark metal: light the side that faces us
			v.Ambient = kind == "gun" and WHITE or hex("dcdce4")
			v.LightDirection = kind == "gun" and Vector3.new(-1, -0.6, -0.3) or Vector3.new(-0.6, -1, -0.8)
			cam.CFrame = CFrame.lookAt(cf.Position + dir.Unit * box.Magnitude * 2.75, cf.Position)
			if kind == "tool" or id == "stick" then
				cam.CFrame *= CFrame.Angles(0, 0, 0.7)
			end
		end
	end,
		v
end

local function slot(parent, pos, size, number)
	local b = make("TextButton", {
		Position = pos,
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = SLOT,
		Text = "",
		AutoButtonColor = false,
	}, parent)
	local stroke = make("UIStroke", {
		Color = EDGE,
		Thickness = 2, LineJoinMode = Enum.LineJoinMode.Miter,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, b)
	round(b, 9)
	Stone.inset(b)
	local setIcon = icon(b, UDim2.new(1, -8, 1, -8), UDim2.fromOffset(4, 4))
	if number then
		text(b, tostring(number), 11, YELLOW, { Position = UDim2.fromOffset(4, 3), Size = UDim2.fromOffset(20, 12) })
	end
	local count = text(b, "", 13, WHITE, {
		Position = UDim2.new(1, -52, 1, -18),
		Size = UDim2.fromOffset(50, 16),
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	return {
		button = b,
		stroke = stroke,
		set = function(s, dim)
			setIcon(s and s.id or nil, dim)
			count.Text = s and s.n > 1 and tostring(s.n) or ""
		end,
	}
end

------------------------------------------------------------------ always on screen

local top = root("Top", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 3), UDim2.fromOffset(560, 90))
local phaseName =
	text(top, "THE MEADOW", 20, YELLOW, { Position = UDim2.fromOffset(6, 0), Size = UDim2.fromOffset(360, 24) })
-- one lamp per stage: lit when finished, amber for the one you are in
local lamps = {}
for i = 1, #C.Phases do
	lamps[i] = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(280 + (i - (#C.Phases + 1) / 2) * 24, 86),
		Size = UDim2.fromOffset(11, 11),
		Rotation = 45,
	}, top)
	make("UIStroke", { Color = COPPER, Thickness = 2 }, lamps[i])
end
local phaseCount = text(top, "0/35", 20, WHITE, {
	Position = UDim2.fromOffset(354, 0),
	TextXAlignment = Enum.TextXAlignment.Right,
	Size = UDim2.fromOffset(200, 24),
})
phaseName.Visible=false
 for _,lamp in lamps do lamp.Visible=false end
 phaseCount.Position=UDim2.fromOffset(0,0)
 phaseCount.Size=UDim2.fromOffset(560,24)
 phaseCount.TextXAlignment=Enum.TextXAlignment.Center
local setPhase = segments(top, UDim2.fromOffset(0, 26), 560, 12, 10, hex("50c216"))
local nextUp = text(top, "", 13, hex("c9cbd6"), {
	Position = UDim2.fromOffset(0, 58),
	Size = UDim2.fromOffset(560, 16),
	TextXAlignment = Enum.TextXAlignment.Center,
})
local bossRoot = root("Boss", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 108), UDim2.fromOffset(480, 44))
local bossName = text(bossRoot, "", 17, hex("ffd4cd"), {
	Size = UDim2.fromOffset(480, 20),
	TextXAlignment = Enum.TextXAlignment.Center,
})
local setBoss = segments(bossRoot, UDim2.fromOffset(0, 24), 480, 10, 12, hex("be2341"))
bossRoot.Visible = false

local bottom = root("Bottom", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -3), UDim2.fromOffset(514, 122))
local function meter(shape,x,y,palette)
 local f=make("Frame",{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(220,20),BackgroundTransparency=1},bottom)
 local bars={}
 for i=1,10 do
  local cells={}
  for row,s in shape do
   local col=1
   while col<=#s do
    local c=s:sub(col,col)
    local stop=col+1
    while stop<=#s and s:sub(stop,stop)==c do stop+=1 end
    if c~="." then
     local px=make("Frame",{Position=UDim2.fromOffset((i-1)*22+(col-1)*2,(row-1)*2),Size=UDim2.fromOffset((stop-col)*2,2),BackgroundColor3=LINE},f)
     if c~="0" then table.insert(cells,{px,hex(palette[tonumber(c)]),col/10}) end
    end
    col=stop
   end
  end
  bars[i]=cells
 end
 local prev
 return function(value)
  local amt=math.ceil(value*20)/2
  if prev==amt then return end
  prev=amt
  for i,cells in bars do
   local level=amt-(x>0 and (10-i) or (i-1))
   for _,cell in cells do cell[1].BackgroundColor3=level>=cell[3] and cell[2] or hex("39282b") end
  end
 end,f
end
-- the labelled bars: red for health, amber for hunger
text(bottom, "HEALTH", 11, YELLOW, { Position = UDim2.fromOffset(2, 12) })
text(bottom, "HUNGER", 11, YELLOW, {
	Position = UDim2.fromOffset(312, 12),
	Size = UDim2.fromOffset(200, 15),
	TextXAlignment = Enum.TextXAlignment.Right,
})
local setHealth = segments(bottom, UDim2.fromOffset(2, 31), 220, 11, 10, RED, "23393b")
local setHunger = segments(bottom, UDim2.fromOffset(292, 31), 220, 11, 10, BLUE, "23393b")
local setArmor,armorFrame=meter({".00....00.","0130..0310","0123003210","0122332210","0012222100","..122221..","..122221..","..111111..","..000000.."},0,-10,{"8b929c","d9e0e2","ffffff"})
local setXP=segments(bottom,UDim2.fromOffset(0,46),514,8,18,hex("87db30"))
local level=text(bottom,"1",24,hex("85ff31"),{Position=UDim2.fromOffset(222,19),Size=UDim2.fromOffset(70,28),TextXAlignment=Enum.TextXAlignment.Center})
local barFrame = panel(bottom, UDim2.fromOffset(0, 59), UDim2.fromOffset(514, 64), DARK)
local bar = {}
for i = 1, 9 do
	bar[i] = slot(barFrame, UDim2.fromOffset(5 + (i - 1) * 56.3, 5), 54, nil)
end
Hud.bagButton = button(bottom, "[E]\nBAG", UDim2.fromOffset(524, 59), UDim2.fromOffset(62, 64), hex("494846"))
Hud.bagButton.TextSize = 17

local hint = root("Hint", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -148), UDim2.fromOffset(640, 58))
local hintBox = panel(hint, UDim2.fromOffset(0, 0), UDim2.fromScale(1, 1), DARK)
hintBox.BackgroundTransparency = 0.12
local hintTitle = text(hintBox, "", 14, YELLOW, {
	Size = UDim2.new(1, 0, 0, 20),
	Position = UDim2.fromOffset(0, 8),
	TextXAlignment = Enum.TextXAlignment.Center,
})
local hintBody = text(hintBox, "", 11, WHITE, {
	Size = UDim2.new(1, 0, 0, 16),
	Position = UDim2.fromOffset(0, 30),
	TextXAlignment = Enum.TextXAlignment.Center,
})

local clockRoot = root("Clock", Vector2.new(1, 1), UDim2.new(1, -22, 1, -14), UDim2.fromOffset(330, 150))
local clockText = text(
	clockRoot,
	"NIGHT FALLS IN 5:00",
	15,
	YELLOW,
	{ Position = UDim2.fromOffset(28, 104), Size = UDim2.fromOffset(230, 20) }
)
local dot = make(
	"Frame",
	{ Position = UDim2.fromOffset(4, 105), Size = UDim2.fromOffset(15, 15), BackgroundColor3 = YELLOW },
	clockRoot
)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
local dayText = text(clockRoot, "DAY 1", 13, GREY, {
	Position = UDim2.fromOffset(230, 105),
	Size = UDim2.fromOffset(98, 18),
	TextXAlignment = Enum.TextXAlignment.Right,
})
local clockBar = panel(clockRoot, UDim2.fromOffset(2, 130), UDim2.fromOffset(326, 12), hex("0f1c1d"))
local clockFill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = YELLOW }, clockBar)
Hud.skipButton = button(clockRoot, "SKIP DAY", UDim2.fromOffset(2, 66), UDim2.fromOffset(170, 28), hex("1f2a22"))
Hud.skipButton.TextSize = 16
local ammoBox = panel(clockRoot, UDim2.fromOffset(196, 28), UDim2.fromOffset(132, 66), DARK)
local gunName = text(ammoBox, "PISTOL", 13, YELLOW, { Position = UDim2.fromOffset(10, 10) })
local ammoText = text(ammoBox, "12 / 40", 19, WHITE, { Position = UDim2.fromOffset(10, 34) })

ammoBox.Parent=bottom
 ammoBox.Position=UDim2.fromOffset(342,-16)
 ammoBox.Size=UDim2.fromOffset(170,25)
 ammoBox.BackgroundTransparency=1
 ammoBox:FindFirstChildOfClass("UIStroke").Enabled=false
 gunName.Visible=false
 ammoText.Position=UDim2.fromOffset(0,0)
 ammoText.Size=UDim2.fromScale(1,1)
 ammoText.TextXAlignment=Enum.TextXAlignment.Right
 dot.Visible=false
 dayText.Visible=false
 clockText.Position=UDim2.fromOffset(0,101)
 clockText.Size=UDim2.fromOffset(328,24)
 clockText.TextXAlignment=Enum.TextXAlignment.Right
 hintBox.BackgroundTransparency=.82
 hintBox:FindFirstChildOfClass("UIStroke").Enabled=false
local left = root("Left", Vector2.new(0, 0), UDim2.fromOffset(14, 74), UDim2.fromOffset(260, 60))
local livesText = text(left, "LIVES 3", 14, hex("ff6b5e"))
local buffText =
	text(left, "", 12, GREEN, { Position = UDim2.fromOffset(0, 24), TextYAlignment = Enum.TextYAlignment.Top })

local cross = root("Cross", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(80, 40))
make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(14, 2),
	BackgroundColor3 = WHITE,
}, cross)
make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(2, 14),
	BackgroundColor3 = WHITE,
}, cross)
local digBar = panel(cross, UDim2.fromOffset(10, 36), UDim2.fromOffset(60, 7))
local digFill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = YELLOW }, digBar)
digBar.Visible = false

-- looking through the scope
local scope =
	make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 0 }, gui)
local lens = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.86, 0.86),
	SizeConstraint = Enum.SizeConstraint.RelativeYY,
	BackgroundTransparency = 1,
}, scope)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, lens)
local lensRim = make("UIStroke", { Color = Color3.new(), Thickness = 200 }, lens)
local sideL = make("Frame", { BackgroundColor3 = Color3.new() }, scope)
local sideR = make(
	"Frame",
	{ BackgroundColor3 = Color3.new(), AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0) },
	scope
)
for _, s in { UDim2.new(1, 0, 0, 1), UDim2.new(0, 1, 1, 0) } do
	make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = s,
		BackgroundColor3 = Color3.new(),
	}, lens)
end
for i = 1, 3 do
	make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5 + i * 0.07),
		Size = UDim2.fromOffset(26 - i * 5, 2),
		BackgroundColor3 = RED,
	}, lens)
end

-- Where you aim: the middle of the screen, or this point (in pixels) when the mouse moves freely.
function Hud.crossAt(point)
	cross.Position = point and UDim2.fromOffset(point.X, point.Y) or UDim2.fromScale(0.5, 0.5)
end

-- aiming hides the crosshair; the scope also covers the screen
function Hud.aim(aiming, scoped)
	cross.Visible = Hud.open == nil and not aiming
	if scoped ~= scope.Visible then
		local size = gui.AbsoluteSize
		local r = size.Y * 0.43
		lensRim.Thickness = r * 0.75
		local side = UDim2.new(0, math.max(size.X / 2 - r * 1.05, 0), 1, 0)
		sideL.Size, sideR.Size = side, side
		scope.Visible = scoped
	end
end

local toasts = root("Toasts", Vector2.new(1, 0.5), UDim2.new(1, -20, 0.45, 0), UDim2.fromOffset(420, 300), gui)
make("UIListLayout", {
	HorizontalAlignment = Enum.HorizontalAlignment.Right,
	VerticalAlignment = Enum.VerticalAlignment.Bottom,
	Padding = UDim.new(0, 4),
}, toasts)
local banner = root("Banner", Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0.2), UDim2.fromOffset(900, 90))
local bannerTitle =
	text(banner, "", 34, YELLOW, { Size = UDim2.new(1, 0, 0, 40), TextXAlignment = Enum.TextXAlignment.Center })
local bannerBody = text(banner, "", 16, WHITE, {
	Size = UDim2.new(1, 0, 0, 20),
	Position = UDim2.fromOffset(0, 50),
	TextXAlignment = Enum.TextXAlignment.Center,
})
banner.Visible = false

function Hud.toast(str, color)
	local t = text(toasts, string.upper(str), 14, color and hex(color) or WHITE, {
		Size = UDim2.fromOffset(420, 20),
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	task.delay(2.6, t.Destroy, t)
	local all = toasts:GetChildren()
	if #all > 11 then
		all[3]:Destroy()
	end
end

local bannerId = 0
function Hud.banner(title, body, color)
	bannerId += 1
	local id = bannerId
	bannerTitle.Text, bannerBody.Text = title, body or ""
	bannerTitle.TextColor3 = hex(color or "ffd54a")
	banner.Visible = true
	banner.Position = UDim2.fromScale(0.5, 0.17)
	TweenService:Create(banner, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Position = UDim2.fromScale(0.5, 0.2) })
		:Play()
	task.delay(4, function()
		if bannerId == id then
			banner.Visible = false
		end
	end)
end

function Hud.dig(part)
	digBar.Visible = part ~= nil and part > 0
	digFill.Size = UDim2.fromScale(part or 0, 1)
end

function Hud.hint(title, body)
	hint.Visible = title ~= nil and Hud.open == nil and not (Hud.touch and (banner.Visible or play.Drum.Visible)) and (workspace:GetAttribute("Phase")~="Night" or (workspace:GetAttribute("Mined") or 0)<2)
	hintTitle.Text, hintBody.Text = title or "", body or ""
end

------------------------------------------------------------------ gun drum

-- The sliding gun bar. It lives in its own file; here it only gets our helpers.
local drum = require(script.Parent:WaitForChild("GunDrum")).new({
	make = make, text = text, panel = panel, icon = icon, root = root, play = play, art = Stone,
})
function Hud.spin(id, stage, onTick, onDone)
	drum.spin(id, stage, onTick, onDone)
end
function Hud.drumStep()
	drum.step()
end

------------------------------------------------------------------ panels

local shade = make("TextButton", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(),
	BackgroundTransparency = 0.5,
	Text = "",
	AutoButtonColor = false,
	Visible = false,
	Modal = true,
	ZIndex = 5,
	Selectable = false,
}, gui)
local window = root("Window", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(960, 578), gui)
window.ZIndex = 6
window.Visible = false
local INK = hex("2c2b31") -- text cut straight into light stone
local frame = Stone.stone("ImageLabel", window, UDim2.fromOffset(0, 0), UDim2.fromScale(1, 1))
Stone.dark(frame, UDim2.fromOffset(14, 70), UDim2.new(1, -28, 1, -84))
local title = text(frame, "BAG", 29, INK, { Position = UDim2.fromOffset(32, 20), Size = UDim2.fromOffset(420, 36) })
title.UIStroke.Enabled = false
local gemIcon, gemIconView = icon(frame, UDim2.fromOffset(34, 34), UDim2.fromOffset(720, 18))
gemIcon("emerald")
local gems = text(frame, "0", 20, INK, { Position = UDim2.fromOffset(762, 24), Size = UDim2.fromOffset(110, 26) })
gems.UIStroke.Enabled = false
local closeButton = button(frame, "X", UDim2.fromOffset(888, 14), UDim2.fromOffset(50, 48), hex("a83a30"))
closeButton.TextSize = 27
local pages = {}
local function page(name)
	pages[name] = make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 80),
		Size = UDim2.new(1, 0, 1, -80),
		Visible = false,
	}, frame)
	return pages[name]
end

local chestPanel = require(script:WaitForChild("ChestPanel"))(Hud, make, icon)
local craftPanel = require(script:WaitForChild("CraftPanel"))(Hud, make, icon)

-- trader
local tradePage = page("trader")
local shelf = make(
	"Frame",
	{ Position = UDim2.fromOffset(20, 10), Size = UDim2.fromOffset(600, 456), BackgroundTransparency = 1 },
	tradePage
)
local ranks, chosen = {}, { 1, 1 }
local info = panel(tradePage, UDim2.fromOffset(640, 14), UDim2.fromOffset(300, 446), DARK)
local infoName = text(info, "", 16, WHITE, {
	Position = UDim2.fromOffset(0, 24),
	Size = UDim2.fromOffset(300, 20),
	TextXAlignment = Enum.TextXAlignment.Center,
})
local infoIcon = icon(info, UDim2.fromOffset(170, 170), UDim2.fromOffset(65, 70))
icon(info, UDim2.fromOffset(40, 40), UDim2.fromOffset(100, 262))("emerald")
local infoCost = text(info, "", 20, WHITE, { Position = UDim2.fromOffset(148, 270) })
local refreshTrade
button(info, "BUY", UDim2.fromOffset(20, 346), UDim2.fromOffset(260, 64), hex("1f7a37"), function()
	Hud.act("buy", chosen[1], chosen[2])
end)
for r, rank in C.Trader do
	local box = panel(shelf, UDim2.fromOffset(4, (r - 1) * 152 + 4), UDim2.fromOffset(588, 138), DARK)
	local head = make("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = hex("2f6f6b") }, box)
	round(head, 7)
	text(
		head,
		"LV " .. r .. "  " .. rank.rank,
		14,
		WHITE,
		{ Position = UDim2.fromOffset(12, 9), Size = UDim2.fromOffset(300, 16) }
	)
	local status = text(head, "", 11, WHITE, {
		Position = UDim2.fromOffset(270, 11),
		Size = UDim2.fromOffset(306, 14),
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	local slots = {}
	for i, offer in rank.items do
		local s = slot(box, UDim2.fromOffset(14 + (i - 1) * 84, 44), 62)
		s.button.Activated:Connect(function()
			chosen = { r, i }
			refreshTrade()
		end)
		text(box, tostring(offer[3]), 13, GREEN, {
			Position = UDim2.fromOffset(14 + (i - 1) * 84, 114),
			Size = UDim2.fromOffset(62, 16),
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		slots[i] = s
	end
	ranks[r] = { box = box, head = head, status = status, slots = slots }
end
refreshTrade = function()
	local have = Rules.traderRank(C, Hud.inv.spent)
	for r, row in ranks do
		local open = r <= have
		row.head.BackgroundColor3 = open and hex("2f6f6b") or hex("33413f")
		row.box.BackgroundColor3 = open and hex("1f3a3c") or DARK
		row.status.Text = open and "UNLOCKED" or "SPEND " .. C.Trader[r].need - Hud.inv.spent .. " MORE"
		for i, s in row.slots do
			local offer = C.Trader[r].items[i]
			s.set({ id = offer[1], n = offer[2] }, not open)
			s.stroke.Color = chosen[1] == r and chosen[2] == i and WHITE or EDGE
		end
	end
	local offer = C.Trader[chosen[1]].items[chosen[2]]
	infoName.Text = (offer[2] > 1 and offer[2] .. " " or "") .. string.upper(C.Items[offer[1]].name)
	infoIcon(offer[1])
	infoCost.Text = tostring(offer[3])
end

-- vending machine
local drinkPage = page("vending")
for i, d in C.Drinks do
	local color = ({ "2b6fa3", "a37a1c", "8a2f5e" })[i]
	local row = button(
		drinkPage,
		"",
		UDim2.fromOffset(150, 30 + (i - 1) * 130),
		UDim2.fromOffset(660, 108),
		hex("494846"),
		function()
			Hud.act("drink", i)
		end
	)
	local can = panel(row, UDim2.fromOffset(22, 18), UDim2.fromOffset(48, 72), hex(color), hex("5b3f22"))
	make(
		"Frame",
		{ Position = UDim2.fromScale(0.25, 0.3), Size = UDim2.fromScale(0.5, 0.35), BackgroundColor3 = WHITE },
		can
	)
	text(row, d.name, 19, WHITE, { Position = UDim2.fromOffset(94, 24), Size = UDim2.fromOffset(360, 24) })
	text(
		row,
		d.text .. " FOR " .. d.time .. "s",
		12,
		WHITE,
		{ Position = UDim2.fromOffset(94, 62), Size = UDim2.fromOffset(420, 16) }
	)
	icon(row, UDim2.fromOffset(44, 44), UDim2.fromOffset(596, 32))("emerald")
	text(row, tostring(d.cost), 20, WHITE, {
		Position = UDim2.fromOffset(530, 42),
		Size = UDim2.fromOffset(60, 24),
		TextXAlignment = Enum.TextXAlignment.Right,
	})
end

------------------------------------------------------------------ data in

Hud.heroes=page("heroes")
local TITLES = { heroes="CHARACTERS", bag = "BAG", chest = "CHEST", trader = "TRADER", vending = "VENDING MACHINE" }

function Hud.refresh()
	local slots = Hud.inv.slots
	local counts = {}
	for i = 1, C.SlotCount do
		local s = slots[i] or nil
		if s then
			counts[s.id] = (counts[s.id] or 0) + s.n
		end
		if bar[i] then
			bar[i].set(s)
			local rarity = s and C.Items[s.id].rarity
			bar[i].stroke.Color = i == Hud.hold and hex("f6fff0") or EDGE
			bar[i].stroke.Thickness = i == Hud.hold and 5 or 2
			bar[i].button.ZIndex = i == Hud.hold and 2 or 1
		end
	end
	Hud.counts = counts
	local s = slots[Hud.hold]
	local item = s and C.Items[s.id]
	ammoBox.Visible = item ~= nil and item ~= false and item.kind == "gun"
	if ammoBox.Visible then
		gunName.Text = string.upper(item.name)
		gunName.TextColor3 = hex(C.Rarities[item.rarity].color)
		ammoText.Text = s.clip .. " / " .. (counts.ammo or 0)
	end
	if not Hud.open then
		return
	end
	gems.Text = tostring(counts.emerald or 0)
	if Hud.open == "trader" then
		refreshTrade()
	elseif Hud.open=="chest" then
		chestPanel.refresh()
	elseif Hud.open == "bag" then
		craftPanel.refresh()
	end
end

local opened = {} -- page name -> what to do when it is shown
function Hud.show(name)
	if Hud.open == "chest" and name ~= "chest" then
		Hud.leftChest()
	end
	local furnace = name == "furnace" -- the bag, open at its furnace page
	name = furnace and "bag" or name
	Hud.open = name
	window.Visible, shade.Visible = name ~= nil and name ~= "chest" and name ~= "bag", name ~= nil
	chestPanel.show(name=="chest")
	craftPanel.show(name == "bag", furnace and "furnace" or nil)
	barFrame.Visible = name ~= "chest" and name ~= "bag"
	top.Visible = name ~= "bag"
	bottom.Visible = name == nil or name ~= "bag" and not Hud.touch
	left.Visible = bottom.Visible
	clockRoot.Visible = name == nil or not Hud.touch
	cross.Visible = name == nil
	game:GetService("GuiService").TouchControlsEnabled = name == nil -- no walk stick or jump button on top of a page
	for key, p in pages do
		p.Visible = key == name
	end
	title.Text = name and TITLES[name] or ""
	local shop = name == "bag" or name == "chest" or name == "trader" or name == "vending"
	gemIconView.Visible, gems.Visible = shop, shop
	if opened[name] then
		opened[name]()
	end
	Hud.refresh()
end
closeButton.Activated:Connect(function()
	Hud.show(nil)
end)

function Hud.setInv(inv)
	Hud.inv = inv
	Hud.refresh()
end

function Hud.setHold(i)
	Hud.hold = i
	Hud.refresh()
end

function Hud.onSlot(fn)
	for i, s in bar do
		s.button.Activated:Connect(function()
			fn(i)
		end)
	end
end

local function clock(t)
	t = math.max(math.ceil(t), 0)
	return string.format("%d:%02d", t // 60, t % 60)
end

function Hud.step(hum, boss)
	local w, me = workspace, Players.LocalPlayer
	local mined = w:GetAttribute("Mined") or 0
	local p, from, goal = Rules.phase(C, mined)
	phaseName.Text = p .. "  " .. C.Phases[p].name
	for i, l in lamps do
		l.BackgroundColor3 = i < p and hex("50c216") or i == p and YELLOW or hex("0f1c1d")
	end
	phaseCount.Text = "Progress | "..mined.." / "..goal
	level.Text=tostring(p)
	setXP((mined-from)/(goal-from))
	setPhase((mined - from) / (goal - from))
	local soon
	for _, d in C.Islands do
		if d.at > mined and (not soon or d.at < soon.at) then
			soon = d
		end
	end
	nextUp.Visible=false
	nextUp.Text = soon and "NEXT ISLAND: " .. soon.name .. " IN " .. soon.at - mined or ""
	setHealth(hum and hum.Health / hum.MaxHealth or 0)
	setHunger((me:GetAttribute("Hunger") or 100) / 100)
	local armor = me:GetAttribute("Armor") or 0
	armorFrame.Visible = armor > 0
	setArmor(armor / 0.5)
	livesText.Text = "LIVES " .. (me:GetAttribute("Lives") or 3)
	local lines = {}
	for _, d in C.Drinks do
		local t = (me:GetAttribute("Buff_" .. d.id) or 0) - w:GetServerTimeNow()
		if t > 0 then
			table.insert(lines, d.name .. " " .. clock(t))
		end
	end
	local mods = w:GetAttribute("Mods") or ""
	if mods ~= "" then
		table.insert(lines, mods)
	end
	buffText.Text = table.concat(lines, "\n")
	local night = w:GetAttribute("Phase") == "Night"
	local leftTime = (w:GetAttribute("Ends") or 0) - w:GetServerTimeNow()
	clockText.Text = (night and ("Night "..(w:GetAttribute("Day") or 1)..": dawn in ") or "Night falls in ") .. clock(leftTime)
	dayText.Text = (night and "NIGHT " or "DAY ") .. (w:GetAttribute("Day") or 1)
	clockFill.Size = UDim2.fromScale(math.clamp(1 - leftTime / (w:GetAttribute("Length") or 300), 0, 1), 1)
	clockFill.BackgroundColor3 = night and hex("c03424") or YELLOW
	dot.BackgroundColor3 = night and hex("dfe4f5") or YELLOW
	Hud.skipButton.Visible = not night
	Hud.skipButton.Text = (Hud.touch and "SKIP DAY " or "[N] SKIP DAY ") .. (w:GetAttribute("Votes") or 0) .. "/" .. #Players:GetPlayers()
	bossRoot.Visible = boss ~= nil
	if boss then
		bossName.Text = boss.spec.title .. "   PHASE " .. (boss.box:GetAttribute("Phase") or 1) .. "/3"
		setBoss(boss.hp / boss.box:GetAttribute("Max"))
	end
end

-- Phones get their own arrangement: bigger parts, clock at the top, thumbs kept clear.
local SMALL = { Drum = 0.66, Top = 0.6, Clock = 0.56, Window = 0.64, Hint = 0.58, Boss = 0.6 }
local UIS = game:GetService("UserInputService")
-- Playing with thumbs. Everything keeps clear of the walk stick (left) and the jump button (right).
local function touchLayout(size)
	local tablet = math.min(size.X, size.Y) > 500
	local m = tablet and 1.35 or math.min(1, size.Y / 360)
	-- hotbar and bag button, centered together, slots big enough for a thumb
	local b = math.min(0.72 * m, (size.X - (tablet and 480 or 250)) / 586)
	scales.Bottom.Scale = b
	bottom.Position = UDim2.new(0.5, -36 * b, 1, -3)
	-- clock in the top right corner with SKIP DAY under it
	scales.Clock.Scale = 0.56 * m
	clockRoot.AnchorPoint, clockRoot.Position = Vector2.new(1, 0), UDim2.new(1, -8, 0, 5)
	clockText.Position, clockBar.Position = UDim2.fromOffset(0, 0), UDim2.fromOffset(2, 29)
	Hud.skipButton.Position, Hud.skipButton.Size = UDim2.fromOffset(148, 50), UDim2.fromOffset(180, 56)
	Hud.skipButton.TextSize = 21
	-- hints at the top, news beside the crosshair: never under a thumb
	scales.Hint.Scale = 0.54 * m
	hint.AnchorPoint, hint.Position = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, math.floor(72 * m))
	scales.Toasts.Scale = 0.7 * m
	toasts.AnchorPoint, toasts.Position = Vector2.new(1, 1), UDim2.new(1, -(tablet and 400 or 236), 1, -math.floor(122 * b + 14))
	scales.Left.Scale = 0.8 * m
	scales.Drum.Scale = 0.5 * m -- between the buttons
	left.Position = UDim2.fromOffset(14, 62)
end
local function mouseLayout()
	bottom.Position = UDim2.new(0.5, 0, 1, -3)
	clockText.Position, clockBar.Position = UDim2.fromOffset(0, 101), UDim2.fromOffset(2, 130)
	Hud.skipButton.Position, Hud.skipButton.Size = UDim2.fromOffset(2, 66), UDim2.fromOffset(170, 28)
	Hud.skipButton.TextSize = 16
	hint.AnchorPoint = Vector2.new(0.5, 1)
	left.Position = UDim2.fromOffset(14, 74)
end
Hud.laidOut = Instance.new("BindableEvent") -- fires when the screen or the way you play changed
local function rescale()
	local size = gui.AbsoluteSize
	local small = size.Y < 520 and UIS.TouchEnabled
	Hud.touch = UIS.PreferredInput == Enum.PreferredInput.Touch
	mouseLayout()
	local s = math.clamp(math.min(size.Y / 900, size.X / 1250), 0.5, 1.7)
	for name, u in scales do
		u.Scale = small and (SMALL[name] or 0.7) * size.Y / 381 or s
	end
	scales.Bottom.Scale=math.min(size.Y*.153/122,size.X*.407/514)
 scales.Boss.Scale=math.min(scales.Boss.Scale,size.X*.27/480)
 scales.Top.Scale=math.min(size.Y*.07/40,size.X*.4/560)
 scales.Clock.Scale=math.min(size.Y*.19/150,size.X*.20/330)
 local k = scales.Bottom.Scale
	hint.Position = UDim2.new(0.5, 0, 1, -math.floor(134 * k))
	bossRoot.Position = UDim2.new(0.5, 0, 0, math.floor(17 + 47 * scales.Top.Scale))
	if small then
		clockRoot.AnchorPoint, clockRoot.Position = Vector2.new(1, 0), UDim2.new(1, -8, 0, 4)
		toasts.AnchorPoint, toasts.Position = Vector2.new(1, 1), UDim2.new(1, -14, 0.4, 0)
	else
		-- on narrow screens lift the clock so it never covers the hotbar
		local lift = size.X / s < 960 and 137 * s or 14
		clockRoot.AnchorPoint, clockRoot.Position = Vector2.new(1, 1), UDim2.new(1, -22, 1, -lift)
		toasts.AnchorPoint, toasts.Position = Vector2.new(1, 0.5), UDim2.new(1, -20, 0.45, 0)
	end
	if Hud.touch then
		touchLayout(size)
	end
	Hud.bagButton.Text = Hud.touch and "BAG" or "[E]\nBAG"
	Hud.laidOut:Fire()
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(rescale)
UIS:GetPropertyChangedSignal("PreferredInput"):Connect(rescale)
rescale()

-- the same parts, for the lobby's own pages
Hud.ui = { make = make, text = text, panel = panel, button = button, slot = slot, page = page, art = Stone, titles = TITLES, opened = opened }

return Hud

