-- The short film when a boss unleashes its ultimate: three shots, black bars, its name, then the camera is yours again.
-- It only overrides the camera for each frame it runs, so when it ends (or anything breaks) normal view is back at once.
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local BossScene = {}
local RANGE = 130

local gui = Instance.new("ScreenGui")
gui.Name, gui.IgnoreGuiInset, gui.DisplayOrder, gui.Enabled, gui.ResetOnSpawn = "BossScene", true, 60, false, false
local function bar(anchor, y)
	local f = Instance.new("Frame")
	f.BackgroundColor3, f.BorderSizePixel = Color3.new(), 0
	f.AnchorPoint, f.Position, f.Parent = Vector2.new(0, anchor), UDim2.fromScale(0, y), gui
	return f
end
local top, bottom = bar(0, 0), bar(1, 1)
local title = Instance.new("TextLabel")
title.BackgroundTransparency, title.Font, title.TextScaled = 1, Enum.Font.Oswald, true
title.AnchorPoint, title.Position, title.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.76), UDim2.fromScale(0.7, 0.12)
title.TextStrokeTransparency, title.Parent = 0.4, gui
local hint = Instance.new("TextLabel")
hint.BackgroundTransparency, hint.Font, hint.TextSize = 1, Enum.Font.Oswald, 18
hint.AnchorPoint, hint.Position, hint.Size = Vector2.new(1, 1), UDim2.new(1, -24, 1, -14), UDim2.fromOffset(200, 24)
hint.TextXAlignment, hint.TextColor3, hint.TextTransparency, hint.ZIndex = Enum.TextXAlignment.Right, Color3.new(1, 1, 1), 1, 3
hint.Parent = gui
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local tint = Instance.new("ColorCorrectionEffect")
tint.Name, tint.Enabled, tint.Parent = "BossScene", false, Lighting

local scene
local hiddenHud
local function cinematic(on)
 gui.Enabled=on
 if on and not hiddenHud then
  local hud=gui.Parent:FindFirstChild("Hud")
  if hud and hud:IsA("ScreenGui") and hud.Enabled then
   hiddenHud=hud
   hud.Enabled=false
  end
 elseif not on and hiddenHud then
  if hiddenHud.Parent then hiddenHud.Enabled=true end
  hiddenHud=nil
 end
end

function BossScene.play(t)
	local at, aura, box = t[2], t[4], t[5]
	if not box or not box.Parent then
		return
	end
	local color = Color3.fromRGB(aura[1], aura[2], aura[3])
	scene = {
		born = os.clock(), time = t[6], after = t[7], box = box, color = color,
		face = CFrame.new(at) * CFrame.Angles(0, t[8], 0), tall = box.Size.Y,
		near = (workspace.CurrentCamera.CFrame.Position - at).Magnitude < RANGE,
	}
	local kit=t[9] and require(game.ReplicatedStorage.Shared.Config).Midnight[t[9]]
 scene.style=kit and kit[2]
 title.Text, title.TextColor3 = (scene.style and "DOMAIN EXPANSION  /  " or "")..string.upper(t[3]), color:Lerp(Color3.new(1, 1, 1), 0.35)
end

-- After two seconds anyone can leave the scene; the boss carries on and they stay protected until it is over.
local Input = game:GetService("UserInputService")
Input.InputBegan:Connect(function(input)
	local key = input.KeyCode
	if scene and gui.Enabled and os.clock() - scene.born > 2
		and (key == Enum.KeyCode.Space or key == Enum.KeyCode.ButtonB or input.UserInputType == Enum.UserInputType.Touch) then
		scene.skipped = true
	end
end)

local function ease(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- Where this boss's head and hands really are, however it is hunched, in the space of the direction it faces.
local function limbs(s)
	if not s.head then
		local best, bodies = 30, workspace:FindFirstChild("MobView")
		for _, model in bodies and bodies:GetChildren() or {} do
			local head = model.Name == s.box.Name and model:FindFirstChild("Head")
			local far = head and (head.Position - s.face.Position).Magnitude or best
			if far < best then
				best, s.head, s.left, s.right = far, head, model:FindFirstChild("HandL"), model:FindFirstChild("HandR")
			end
		end
	end
	if not (s.head and s.left and s.right and s.head.Parent) then
		return nil
	end
	return s.face:PointToObjectSpace(s.head.Position), s.face:PointToObjectSpace((s.left.Position + s.right.Position) / 2), s.head.Size
end

-- Effect pieces up against the lens are hidden while the scene has the camera, and given back afterwards.
local hidden = {}
local function clearLens(eye, look)
	for p in hidden do
		p.LocalTransparencyModifier = 0
	end
	table.clear(hidden)
	local fx = eye and workspace:FindFirstChild("BossFx")
	if not fx then
		return
	end
	for _, p in fx:GetChildren() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			for i = 0, 3 do -- the first two thirds of the way to the boss
				local at = p.CFrame:PointToObjectSpace(eye:Lerp(look, i * 0.21))
				local half = p.Size / 2 + Vector3.one * (i == 0 and 3 or 0.6)
				if math.abs(at.X) < half.X and math.abs(at.Y) < half.Y and math.abs(at.Z) < half.Z then
					p.LocalTransparencyModifier, hidden[p] = 1, true
					break
				end
			end
		end
	end
end

function BossScene.step(camera)
	local s = scene
	if not s then
		return
	end
	local age = os.clock() - s.born
	if age > s.time + s.after or not s.box.Parent or (s.box:GetAttribute("Hp") or 1)<=0 or s.box:GetAttribute("State")=="stagger" or not s.near then
		scene, tint.Enabled = nil, false
		clearLens()
		cinematic(false)
		return
	end
	-- the air keeps the boss's colour until its ultimate is over
	local hold = math.min(age / 0.5, 1) * math.min((s.time + s.after - age) / 0.8, 1)
	tint.Enabled = true
	tint.TintColor = Color3.new(1, 1, 1):Lerp(s.color, 0.3 * hold)
	tint.Contrast, tint.Saturation = 0.18 * hold, -0.25 * hold
	local t = age / s.time
	-- one hard black-and-white frame as the power is let go
	if not s.skipped and t > 0.62 and t < 0.64 then
		tint.Contrast, tint.Saturation = 0.9, -1
	end
	cinematic(t < 1 and not s.skipped)
	hint.TextTransparency = age > 2 and 0.35 or 1
	hint.Text = Input.TouchEnabled and not Input.KeyboardEnabled and "TAP TO SKIP" or Input.GamepadEnabled and not Input.KeyboardEnabled and "B  SKIP" or "SPACE  SKIP"
	if t >= 1 or s.skipped then
		clearLens()
		return
	end
	local tall, face, from, look, fov = s.tall, s.face, nil, nil, nil
	if t < 0.34 then -- low, creeping in on the hands
		local k = ease(t / 0.34)
		from, look, fov = Vector3.new(tall * 0.5, tall * 0.16, -tall * (1.05 - 0.2 * k)), Vector3.new(0, tall * 0.45, 0), 50
	elseif t < 0.62 then -- the face
		local k = ease((t - 0.34) / 0.28)
		from, look, fov = Vector3.new(-tall * 0.2, tall * 0.8, -tall * (0.72 - 0.12 * k)), Vector3.new(0, tall * 0.76, 0), 38
	else -- pulled back and up as it lets go
		local k = ease((t - 0.62) / 0.38)
		from, look, fov = Vector3.new(tall * (0.4 + 0.5 * k), tall * (0.7 + 0.5 * k), -tall * (1.1 + 0.9 * k)), Vector3.new(0, tall * 0.5, 0), 62
	end
	if t>=.34 and t<.62 and (s.box.Name=="Naoya" or s.box.Name=="VoidReaper" or s.box.Name=="HiveMother") then
  from=Vector3.new(tall*(t-.5),tall*.65,-tall*1.32)
  look=Vector3.new(0,tall*.62,-tall*.21)
  fov=54
 elseif t<.34 then
  from=Vector3.new(tall*(.35-t),tall*.59,-tall*(1.18-t))
  look=Vector3.new(0,tall*.56,-tall*.25)
 elseif t>.62 then
  -- from the side: the ultimate lands in front of the boss, so a camera there would be buried in it
  local k=ease((t-.62)/.38)
  from=Vector3.new(tall*(1.45+.35*k),tall*(.6+.45*k),-tall*(.5+.15*k))
  look=Vector3.new(0,tall*.42,-tall*.55)
 end
	local head, hands, size = limbs(s)
	if head and t < 0.62 then
		if t < 0.34 then -- the sign being made, with the face above it
			look = hands:Lerp(head, 0.35)
			from = look + Vector3.new(tall * (0.34 - 0.5 * t), -tall * 0.05, -tall * (0.72 - 0.35 * t))
			fov = 48
		else -- eye level with the face, wherever it hangs
			local k = ease((t - 0.34) / 0.28)
			look = head - Vector3.new(0, size.Y * 0.12, 0)
			from = look + Vector3.new(tall * (0.12 - 0.2 * k), -size.Y * 0.18, -size.Z * 0.5 - tall * (0.5 - 0.1 * k))
			fov = 44
		end
		-- ride along smoothly, but cut cleanly between shots
		local shot = t < 0.34
		if s.shot == shot then
			look, from = s.lookAt:Lerp(look, 0.12), s.eye:Lerp(from, 0.12)
		end
		s.shot, s.lookAt, s.eye = shot, look, from
	end
	camera.CFrame = CFrame.lookAt(face * from, face * look)
	clearLens(face * from, face * look)
	camera.FieldOfView = fov
	local shut = 0.11 * ease(t * 8) * ease((1 - t) * 8)
	top.Size, bottom.Size = UDim2.fromScale(1, shut), UDim2.fromScale(1, shut)
	local shown = ease((t - 0.36) * 8) * ease((0.95 - t) * 10)
	title.TextTransparency, title.TextStrokeTransparency = 1 - shown, 1 - shown * 0.6
end

return BossScene
