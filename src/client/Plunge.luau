-- What falling out of the world looks like for you: into the dark, out of the sky, onto your block.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local C = require(Shared:WaitForChild("Config"))
local Path = require(Shared:WaitForChild("Plunge"))
local me = Players.LocalPlayer
local Action = game:GetService("ReplicatedStorage"):WaitForChild("Action")

local Plunge = {}
local Hud, Sound, Effects, Movement
local now -- the fall you are in
local black, dipAt = 0, nil -- how dark the screen is; when you landed
local low, lowAt = nil, 0 -- the deepest you have been on your own screen just now
local toldAt = 0 -- when you last told the server that you fell
local endAt -- a last fall: when the dark lifts again

local gui = Instance.new("ScreenGui")
gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = "VoidDark", true, false, -5
local dark = Instance.new("Frame")
dark.Size, dark.BorderSizePixel = UDim2.fromScale(1, 1), 0
dark.BackgroundColor3, dark.BackgroundTransparency = Color3.fromHex("05040c"), 1
dark.Parent = gui

-- thin streaks of wind that rush up past you
local wind = Instance.new("Folder")
wind.Name = "FallWind"
local streaks = {}
for i = 1, 24 do
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material, p.Size = Enum.Material.Neon, Vector3.new(0.05, 5 + math.random() * 7, 0.05)
	p.Parent = wind
	local a, r = math.random() * math.pi * 2, 4 + math.random() * 11
	streaks[i] = { part = p, x = math.cos(a) * r, z = math.sin(a) * r, y = math.random() * 60, fast = 0.8 + math.random() * 0.5 }
end

local function body()
	local char = me.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	return char, char and char:FindFirstChild("HumanoidRootPart"), hum
end

-- A landing, yours or a teammate's.
function Plunge.thud(feet, own)
	Effects.poof(feet, own and 1 or 1.3)
	local only = RaycastParams.new()
	only.FilterType, only.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { workspace.World }
	local hit = workspace:Raycast(feet + Vector3.new(0, 1, 0), Vector3.new(0, -4, 0), only)
	if hit then
		pcall(Effects.chips, hit.Instance, Vector3.yAxis) -- not every island piece has chips
	end
	Sound.play("land", not own and feet or nil, 1.8, 0.7)
	Sound.play("break_gravel", not own and feet or nil, 1, 0.7)
end

local function finish()
	now = nil
	wind.Parent = nil
	Movement.frozen, Movement.rush = false, 0
end

-- info: from, target, start (server time) | last = true: no way back | to = the block moved meanwhile
function Plunge.go(info)
	if info.to then
		if now then
			now.target = info.to
		end
		return
	end
	if Hud.open then
		Hud.show(nil)
	end
	if info.last then
		endAt = os.clock() + 1.3
		Sound.play("skin_jet", nil, 0.7, 0.7)
		return
	end
	local char, root = body()
	if not root then
		return
	end
	local t = workspace:GetServerTimeNow() - info.start
	-- your own screen is a little ahead of the server: carry on from where you last saw yourself
	local from = (low and os.clock() - lowAt < 0.4 and low or root.Position) + Vector3.new(0, Path.Speed * math.clamp(t, 0, Path.Void), 0)
	now = { char = char, root = root, from = from, target = info.target, start = info.start, wind = 0 }
	root.Anchored = true
	Movement.frozen = true
end

local function turn(camera, pitch)
	local _, yaw = camera.CFrame:ToOrientation()
	camera.CFrame = CFrame.new(camera.CFrame.Position) * CFrame.fromOrientation(pitch, yaw, 0)
end

local function step(dt)
	local camera = workspace.CurrentCamera
	local char, root, hum = body()
	local want = 0
	local s = now
	if s then
		local t = workspace:GetServerTimeNow() - s.start
		if char ~= s.char or not s.root.Parent or not hum or hum.Health <= 0 or Hud.inLobby then
			finish()
		elseif t >= Path.Total and (not s.root.Anchored or t > Path.Total + 1.5) then
			finish() -- the server has let go of you
		else
			local at, part = Path.at(s.from, s.target, t)
			local _, yaw = camera.CFrame:ToOrientation()
			s.root.CFrame = CFrame.new(at) * CFrame.Angles(0, yaw, 0)
			if part == "void" then
				want = math.clamp(t / (Path.Void * 0.75), 0, 1)
				black = math.max(black, want)
			else
				if not s.cut then
					s.cut, black = true, 1
					turn(camera, math.rad(-68)) -- look down at where you are going
				end
				local left = Path.Total - t
				if left > 0 and left < 0.4 then
					local pitch = camera.CFrame:ToOrientation()
					turn(camera, pitch + (math.rad(-12) - pitch) * math.min(dt * 11, 1))
				end
			end
			if part == "done" then
				if not s.landed then
					s.landed = true
					wind.Parent = nil
					Movement.rush, dipAt = 0, os.clock()
					Plunge.thud(at - Vector3.new(0, s.root.Size.Y / 2 + hum.HipHeight, 0), true)
				end
			else
				Movement.rush += (16 - Movement.rush) * math.min(dt * 5, 1)
				wind.Parent = camera
				local eye = s.root.Position
				for _, w in streaks do
					local y = (w.y + t * 230 * w.fast) % 60 - 30
					w.part.CFrame = CFrame.new(eye.X + w.x, eye.Y + y, eye.Z + w.z)
					w.part.Transparency = 0.55 + 0.45 * math.abs(y) / 30
				end
				if os.clock() >= s.wind then
					s.wind = os.clock() + 0.45
					Sound.play("skin_jet", nil, 0.7, 0.75)
				end
			end
		end
	elseif root and hum.Health > 0 and not Hud.inLobby and not me:GetAttribute("Lobby") then
		-- it already gets dark on the way down
		want = math.clamp((C.VoidY + 25 - root.Position.Y) / 60, 0, 0.6)
		if not low or root.Position.Y < low.Y or os.clock() - lowAt > 0.4 then
			low, lowAt = root.Position, os.clock()
		end
		-- the server should have caught you by now: tell it
		if root.Position.Y < C.VoidY - 90 and not root.Anchored and os.clock() - toldAt > 0.5 then
			toldAt = os.clock()
			Action:FireServer("void")
		end
	end
	if endAt then
		want = 1
		if os.clock() > endAt then
			endAt = nil
		end
	end
	black += (want - black) * math.min(dt * (want > black and 9 or 5), 1)
	dark.BackgroundTransparency = 1 - black
	dark.Visible = black > 0.01

	-- knees bend on landing
	local d = dipAt and (os.clock() - dipAt) / 0.4
	Movement.dip = d and d < 1 and 1.5 * math.sin(math.pi * d ^ 0.55) or 0
	if d and d >= 1 then
		dipAt = nil
	end
end

function Plunge.start(hud, sound, effects, movement)
	Hud, Sound, Effects, Movement = hud, sound, effects, movement
	gui.Parent = me:WaitForChild("PlayerGui")
	RunService:BindToRenderStep("OneBlockPlunge", Enum.RenderPriority.Camera.Value - 1, step)
end

return Plunge
