-- The lobby on your screen: camera, dusk, the buttons on the left and the NEW GAME panel.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local C = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local Rules = require(game:GetService("ReplicatedStorage").Shared:WaitForChild("Rules"))
local Pages = require(script.Parent:WaitForChild("LobbyPages"))
local me = Players.LocalPlayer
local xy, hex, rgb = UDim2.fromOffset, Color3.fromHex, Color3.fromRGB
local L = {}

local INK = hex("2c2b31")
local MODICON = { swarm = "swarm", onelife = "heart", starving = "hunger", shortdays = "dusk" }

function L.start(Hud, Action, Sound, context)
	local U = Hud.ui
	local make, text, button, art = U.make, U.text, U.button, U.art
	Pages.start(Hud)

	local gui = make("ScreenGui", {
		Name = "LobbyGui",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Enabled = false,
	}, me.PlayerGui)
	local cache=require(script.Parent:WaitForChild("ModelCache"))
	local cover = make("ScreenGui", {
		Name = "Cover",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 50,
	}, me.PlayerGui)
	local black = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("0b0a10"), Active = true }, cover)
	black.ZIndex=2
	local wait = text(black, "ONE BLOCK ZOMBIES", 26, hex("f5efe0"), {
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	wait.ZIndex=3
	local warmed=false
	local fading
	local function fade(shown, quick)
		black.Active = shown
		if fading then
			fading:Cancel()
		end
		local info = TweenInfo.new(quick and 0.35 or 0.8)
		fading = TweenService:Create(black, info, { BackgroundTransparency = shown and 0 or 1 })
		fading:Play()
		TweenService:Create(wait, info, { TextTransparency = shown and 0 or 1 }):Play()
		TweenService:Create(wait.UIStroke, info, { Transparency = shown and 0 or 1 }):Play()
	end

	local scales = {}
	local function root(name, anchor, pos, size)
		local f = make("Frame", { Name = name, AnchorPoint = anchor, Position = pos, Size = size, BackgroundTransparency = 1 }, gui)
		scales[name] = make("UIScale", {}, f)
		return f
	end
	local function ink(parent, str, size, pos, box)
		local t = text(parent, str, size, INK, { Position = pos, Size = box, TextXAlignment = Enum.TextXAlignment.Center })
		t.UIStroke.Enabled = false
		return t
	end

	------------------------------------------------------------------ left buttons

	local menu = root("Menu", Vector2.new(0, 0.5), UDim2.new(0, 24, 0.47, 0), xy(104, 500))
	local grid = make("UIGridLayout", {
		CellSize = xy(96, 116),
		CellPadding = xy(12, 10),
		FillDirectionMaxCells = 1,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, menu)
	local badge
	for i, row in { { "kits", "KITS" }, { "heroes", "HEROES" }, { "skins", "SKINS", "star" }, { "index", "INDEX" }, { "trophies", "TROPHIES", "trophy" } } do
		local cell = make("Frame", { BackgroundTransparency = 1, LayoutOrder = i }, menu)
		local b = art.stone("ImageButton", cell, xy(0, 0), xy(96, 92))
		local pic = art.icon(b, row[3] or row[1], xy(16, 14), xy(64, 64))
		text(cell, row[2], 13, hex("f5efe0"), {
			Position = xy(-10, 95),
			Size = xy(116, 18),
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		b.MouseEnter:Connect(function()
			TweenService:Create(pic, TweenInfo.new(0.1), { Position = xy(12, 9), Size = xy(72, 72) }):Play()
		end)
		b.MouseLeave:Connect(function()
			TweenService:Create(pic, TweenInfo.new(0.1), { Position = xy(16, 14), Size = xy(64, 64) }):Play()
		end)
		b.Activated:Connect(function()
			Sound.play("click")
			Hud.show(row[1])
		end)
		if row[1] == "trophies" then
			badge = make("TextLabel", {
				Position = xy(72, -8),
				Size = xy(32, 28),
				BackgroundColor3 = hex("6b41b8"),
				Font = Enum.Font.Arcade,
				TextSize = 18,
				TextColor3 = hex("f5efe0"),
				Text = "",
				ZIndex = 3,
			}, b)
			make("UIStroke", { Color = hex("0f0e13"), Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, badge)
		end
	end

	local score = root("Score", Vector2.new(0, 1), UDim2.new(0, 24, 1, -20), xy(300, 112))
	art.coin(score, xy(1, 1), xy(30, 30))
	local coins = text(score, "", 19, hex("ffc145"), { Position = xy(42, 5), Size = xy(260, 22) })
	art.icon(score, "moon", xy(0, 38), xy(32, 32))
	local best = text(score, "", 19, hex("f5efe0"), { Position = xy(42, 43), Size = xy(260, 22) })
	art.icon(score, "skull", xy(0, 76), xy(32, 32))
	local kills = text(score, "", 19, hex("f5efe0"), { Position = xy(42, 81), Size = xy(260, 22) })
	local function numbers()
		coins.Text = Rules.commas(me:GetAttribute("Coins") or 0) .. " COINS"
		best.Text = "BEST NIGHT " .. (me:GetAttribute("BestNight") or 0)
		kills.Text = "KILLS " .. (me:GetAttribute("Kills") or 0)
		local n = Pages.earned()
		badge.Text, badge.Visible = tostring(n), n > 0
	end
	for _, name in { "BestNight", "Kills", "Nights", "Coins" } do
		me:GetAttributeChangedSignal(name):Connect(numbers)
	end
	numbers()

	------------------------------------------------------------------ new game

	local shade = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.45, Visible = false, ZIndex = 4 }, gui)
	local new = root("NewGame", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), xy(520, 508))
	new.Visible, new.ZIndex = false, 5
	local box = art.stone("ImageLabel", new, xy(0, 0), UDim2.fromScale(1, 1))
	local front = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, box)
	local back = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, box)
	local state

	local function press(...)
		Sound.play("click")
		Action:FireServer(...)
	end
	local close = button(new, "X", xy(532, 0), xy(60, 60), hex("a83a30"), function()
		press("padleave")
	end)
	close.TextSize = 30

	ink(front, "NEW GAME", 38, xy(0, 26), xy(520, 44))
	local less = button(front, "-", xy(120, 88), xy(64, 60), hex("6d6b74"), function()
		press("padsize", -1)
	end)
	local more = button(front, "+", xy(336, 88), xy(64, 60), hex("6d6b74"), function()
		press("padsize", 1)
	end)
	less.TextSize, more.TextSize = 36, 36
	local size = ink(front, "4", 46, xy(184, 92), xy(152, 52))
	ink(front, "SQUAD", 21, xy(0, 164), xy(520, 26))
	local seats = {}
	for i = 1, 4 do
		local f = make("Frame", { Position = xy(68 + (i - 1) * 100, 198), Size = xy(84, 84), BackgroundColor3 = hex("8b8993") }, front)
		local line = make("UIStroke", { Color = hex("17161b"), Thickness = 3, LineJoinMode = Enum.LineJoinMode.Miter }, f)
		local face = make("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, f)
		local lock = art.icon(f, "lock", xy(18, 18), xy(48, 48))
		local none = art.icon(f, "person", xy(14, 14), xy(56, 56))
		art.inset(f)
		seats[i] = { line = line, face = face, lock = lock, none = none }
	end
	local pick = button(front, "+ ADD MODIFIER", xy(68, 306), xy(384, 58), hex("b98a3d"), function()
		Sound.play("click")
		front.Visible, back.Visible = false, true
	end)
	pick.TextSize = 23
	art.icon(pick, "star", xy(10, 11), xy(36, 36))
	art.icon(pick, "star", xy(338, 11), xy(36, 36))
	local go = button(front, "START", xy(68, 380), xy(384, 92), hex("3f9a3c"), function()
		press("padstart")
	end)
	go.TextSize = 44

	ink(back, "MODIFIERS", 34, xy(0, 26), xy(520, 40))
	local rows = {}
	for i, m in C.Modifiers do
		local b = button(back, "", xy(40, 82 + (i - 1) * 84), xy(440, 74), hex("4a4850"), function()
			press("padmod", m.id)
		end)
		art.icon(b, MODICON[m.id], xy(14, 13), xy(48, 48))
		text(b, m.name, 20, hex("f5efe0"), { Position = xy(76, 14), Size = xy(280, 24) })
		text(b, m.text, 13, hex("d9d4c8"), { Position = xy(76, 42), Size = xy(290, 18) })
		rows[m.id] = { b = b, tick = art.icon(b, "tick", xy(384, 17), xy(40, 40)) }
	end
	button(back, "DONE", xy(140, 426), xy(240, 56), hex("3f9a3c"), function()
		Sound.play("click")
		front.Visible, back.Visible = true, false
	end).TextSize = 26

	local function draw()
		local s = state
		new.Visible, shade.Visible = s ~= nil and Hud.open == nil, s ~= nil and Hud.open == nil
		if not s then
			front.Visible, back.Visible = true, false
			return
		end
		local host = s.host == me.UserId
		size.Text = tostring(s.size)
		less.Visible, more.Visible = host, host
		less.BackgroundColor3 = hex(s.size > math.max(#s.members, 1) and "6d6b74" or "8f8d94")
		more.BackgroundColor3 = hex(s.size < 4 and "6d6b74" or "8f8d94")
		for i, seat in seats do
			local who = s.members[i]
			seat.face.Visible, seat.lock.Visible = who ~= nil, i > s.size
			seat.none.Visible = not who and i <= s.size
			seat.line.Color = hex(who and who[1] == me.UserId and "ffc145" or "17161b")
			if who then
				seat.face.Image = "rbxthumb://type=AvatarHeadShot&id=" .. who[1] .. "&w=150&h=150"
			end
		end
		local n, last = 0, ""
		for _, m in C.Modifiers do
			local on = s.mods[m.id] == true
			rows[m.id].tick.Visible = on
			rows[m.id].b.BackgroundColor3 = hex(on and "8a5a24" or "4a4850")
			if on then
				n, last = n + 1, m.name
			end
		end
		pick.Text = n == 0 and (host and "+ ADD MODIFIER" or "NO MODIFIERS") or n == 1 and last or n .. " MODIFIERS"
		go.Text = s.launching and "LEAVING..." or host and "START" or "WAITING FOR HOST"
		go.TextSize = host and 44 or 24
		go.BackgroundColor3 = hex(host and not s.launching and "3f9a3c" or "7d7b83")
		close.Visible = not s.launching
	end

	function L.pad(s)
		local fresh = s and not state
		state = s
		if fresh then
			Hud.show(nil)
			Sound.play("notice")
			if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
				GuiService.SelectedObject = go
			end
		end
		draw()
		if s and s.launching then
			wait.Text = "LEAVING THE LOBBY"
			fade(true)
		elseif s and black.Active and me:GetAttribute("Lobby") then
			fade(false, true)
		end
	end

	------------------------------------------------------------------ fit every screen

	local function rescale()
		local v = gui.AbsoluteSize
		if v.Y < 1 then
			return
		end
		local small = v.Y < 520
		local s = math.clamp(math.min(v.Y / 900, v.X / 1250), 0.5, 1.7)
		scales.NewGame.Scale = small and math.min(v.Y / 560, v.X / 700) or math.min(s, v.X / 700)
		scales.Menu.Scale = small and v.Y / 620 or s
		scales.Score.Scale = small and v.Y / 620 or s
		-- phones: three to a row under Roblox's own buttons, clear of the thumb stick
		grid.FillDirectionMaxCells = small and 3 or 1
		menu.Size = small and xy(320, 250) or xy(104, 626)
		menu.AnchorPoint = small and Vector2.new(0, 0) or Vector2.new(0, 0.5)
		menu.Position = small and xy(16, 62) or UDim2.new(0, 24, 0.47, 0)
		score.AnchorPoint = small and Vector2.new(0.5, 1) or Vector2.new(0, 1)
		score.Position = small and UDim2.new(0.5, 0, 1, -8) or UDim2.new(0, 24, 1, -20)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(rescale)
	rescale()

	------------------------------------------------------------------ the place itself

	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	function L.sky()
		Lighting.ClockTime = 17.72
		atmosphere.Color, atmosphere.Decay = rgb(232, 158, 172), rgb(104, 92, 168)
		atmosphere.Density, atmosphere.Haze, atmosphere.Glare, atmosphere.Offset = 0.27, 1.4, 0, 0.1
		Lighting.Ambient, Lighting.OutdoorAmbient = rgb(108, 100, 128), rgb(152, 138, 164)
		Lighting.Brightness = 1.7
	end

	-- the block in the middle turns through the stages of the run
	local LOOKS = {
		{ "LobbyGrass", "Grass", "689e46" },
		{ "LobbyCobble", "Cobblestone", "9a9ca6" },
		{ "LobbyBark", "Wood", "7c5a3c" },
		{ "LobbyStoneBrick", "Slate", "6a7fa8" },
		{ "LobbyBrick", "Brick", "b0523c" },
		{ "LobbyPlanks", "WoodPlanks", "b48a52" },
	}
	local block, rest, shownLook
	local inStall
	local function spin()
		local map = workspace:FindFirstChild("Lobby")
		if not block or not block.Parent then
			block = map and map:FindFirstChild("OneBlock", true)
			rest = block and block.CFrame
			if not block then
				return
			end
		end
		local t = os.clock()
		local look = LOOKS[math.floor(t / 4) % #LOOKS + 1]
		if look ~= shownLook then
			shownLook = look
			block.Material = Enum.Material[look[2]]
			block.MaterialVariant, block.Color = look[1], hex(look[3])
		end
		local pop = 1 + math.max(0, 0.25 - t % 4) * 0.7
		block.Size = Vector3.one * 4 * pop
		block.CFrame = rest * CFrame.new(0, math.sin(t * 1.3) * 0.5, 0) * CFrame.Angles(0, t * 0.5, 0)
	end

	-- standing on a stall's mat opens its page, once per visit
	local function visit()
		local map = workspace:FindFirstChild("Lobby")
		local mats = map and map:FindFirstChild("Mats")
		local rootPart = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
		if not mats or not rootPart then
			return
		end
		local here
		for _, mat in mats:GetChildren() do
			local at = mat.CFrame:PointToObjectSpace(rootPart.Position)
			if math.abs(at.X) < mat.Size.X / 2 and math.abs(at.Z) < mat.Size.Z / 2 and at.Y < 8 and at.Y > -2 then
				here = mat:GetAttribute("Page")
			end
		end
		if here and here ~= inStall and not Hud.open and not state then
			Sound.play("click")
			Hud.show(here)
		end
		inStall = here
	end

	local slow = 0
	RunService.Heartbeat:Connect(function(dt)
		if not Hud.inLobby then
			return
		end
		spin()
		-- on a phone an open page needs the whole screen
		local clear = state == nil and not (Hud.open and gui.AbsoluteSize.Y < 520)
		menu.Visible, score.Visible = clear, clear
		slow += dt
		if slow > 0.15 then
			slow = 0
			visit()
			if state and new.Visible == (Hud.open ~= nil) then
				draw()
			end
		end
	end)

	------------------------------------------------------------------ in and out

	local function camera(on)
		me.CameraMode = on and Enum.CameraMode.Classic or Enum.CameraMode.LockFirstPerson
		-- Roblox refuses a minimum above the maximum, so open the range up before narrowing it
		me.CameraMinZoomDistance = 0.5
		me.CameraMaxZoomDistance = on and 22 or 0.5
		me.CameraMinZoomDistance = on and 12 or 0.5
	end

	local turn = 0
	local function change()
		local on = me:GetAttribute("Lobby")
		if on == nil then
			return
		end
		turn += 1
		local this = turn
		state = nil
		Hud.show(nil)
		Hud.inLobby = on
		Hud.play.Visible = not on
		context.Enabled = not on
		gui.Enabled = on
		draw()
		camera(on)
		if not on then
			atmosphere.Haze, atmosphere.Glare, atmosphere.Offset = 0, 0, 0 -- no offset: far islands melt into the fog
		end
		-- wait until you really stand there, so the move itself is never seen
		local start = os.clock()
		repeat
			task.wait(0.1)
			local char = me.Character
			local rootPart = char and char:FindFirstChild("HumanoidRootPart")
			local there = rootPart and (rootPart.Position.Z > 2000) == on
		until there or turn ~= this or os.clock() - start > 12
		if turn ~= this then
			return
		end
		if on then
			local rootPart = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
			if rootPart then
				local at = rootPart.Position
				workspace.CurrentCamera.CFrame = CFrame.lookAt(at + Vector3.new(0, 7, 15), at + Vector3.new(0, 3, -10))
			end
			task.wait(0.4)
			me.CameraMinZoomDistance = 5
		end
  if not cache.done then
   local deadline=os.clock()+12
   repeat
    wait.Text="LOADING MODELS   "..math.floor(100*cache.finished/math.max(1,cache.total)).."%"
    task.wait(.1)
   until cache.done or os.clock()>=deadline or turn~=this
   if turn~=this then return end
   wait.Text="ONE BLOCK ZOMBIES"
  end
  if not warmed then
   warmed=true
   local ok,err=pcall(cache.warm,cover)
   if not ok then warn("Model warmup",err) end
   if turn~=this then return end
  end
  fade(false)
 end
	me:GetAttributeChangedSignal("Lobby"):Connect(change)
	task.spawn(change)
end

return L
