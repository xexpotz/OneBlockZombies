-- What the original hero powers look and sound like. Amber sparks and steel, drawn on each player's own screen.
local RunService = game:GetService("RunService")
local Tween = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Kits = require(game.ReplicatedStorage.Shared.HeroKits)
local Skins = require(game.ReplicatedStorage.Shared.HeroSkins)
local Sound = require(script.Parent.Sound)
local Arts = require(script.Parent.LimitlessFX.VaultAbilities)
local me = game.Players.LocalPlayer
local FX = {}
local V, CF, A, hex = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromHex
local AMBER, HOT, STEEL, ORANGE = "ffb347", "fff1cf", "aebccb", "ff7a3d"

local function tween(o, t, goal, style)
	Tween:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
end
local function part(folder, color, frame, size, clear, material)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Material, p.Color, p.Transparency = material or Enum.Material.Neon, hex(color), clear or 0
	p.Size, p.CFrame, p.Parent = size, frame, folder
	return p
end
local function streak(folder, a, b, width, color, life)
	local gap = (b - a).Magnitude
	if gap < 0.05 then
		return
	end
	local p = part(folder, color, CFrame.lookAt(a, b) * CF(0, 0, -gap / 2), V(width, width, gap), 0.1)
	tween(p, life, { Size = V(0.01, 0.01, gap), Transparency = 1 })
	Debris:AddItem(p, life)
end
local function sparks(folder, at, n, far, color)
	for j = 1, n do
		local d = A(math.random() * 6.3, math.random() * 6.3, 0).LookVector
		local p = part(folder, j % 3 == 0 and HOT or color, CFrame.lookAt(at, at + d), V(0.07, 0.07, 0.7))
		local t = 0.2 + math.random() * 0.25
		tween(p, t, { CFrame = p.CFrame + d * far * (0.4 + math.random() * 0.6) - V(0, 0.8, 0), Size = V(0.01, 0.01, 0.1) })
		Debris:AddItem(p, t)
	end
end
local ground = RaycastParams.new()
ground.FilterType = Enum.RaycastFilterType.Include
local function floorUnder(at)
	ground.FilterDescendantsInstances = { workspace:FindFirstChild("World") }
	return workspace:Raycast(at + V(0, 1, 0), V(0, -12, 0), ground)
end
local function dust(folder, at, n, far)
	local hit = floorUnder(at)
	for j = 1, hit and n or 0 do
		local d = A(0, j / n * 6.283, 0).LookVector
		local s = 0.35 + math.random() * 0.5
		local p = part(folder, "ffffff", CF(hit.Position + d) * A(j, j * 2, 0), V(s, s, s), 0, Enum.Material.SmoothPlastic)
		p.Color = hit.Instance.Color
		tween(p, 0.45, { CFrame = CF(hit.Position + d * far * (0.6 + math.random() * 0.5) + V(0, 0.5 + math.random(), 0)) * A(j * 2, j, 1), Size = V(0.05, 0.05, 0.05) })
		Debris:AddItem(p, 0.45)
	end
end
-- a flat ring that runs outward
local function ring(folder, at, far, width, color, life)
	local n = 28
	for j = 1, n do
		local turn = CF(at) * A(0, j / n * 6.283, 0)
		local p = part(folder, color, turn * CF(0, 0, -1), V(0.4, 0.12, width), 0.05)
		tween(p, life, { CFrame = turn * CF(0, 0, -far), Size = V(far * 6.4 / n, 0.03, width * 0.2), Transparency = 1 })
		Debris:AddItem(p, life)
	end
end
-- a curved cut that thins out at both ends
local function slash(folder, frame, r, color, life)
	local last
	for j = 0, 24 do
		local a = math.rad(-72 + j * 6)
		local at = (frame * CF(math.sin(a) * r, 0, -math.cos(a) * r * 0.55)).Position
		if last then
			local w = math.sin(j / 25 * math.pi)
			local p = part(folder, color, CFrame.lookAt(last, at) * CF(0, 0, -(at - last).Magnitude / 2), V(0.06 * r / 4, 0.2 * r * w, (at - last).Magnitude + 0.08), 1)
			task.delay(j * 0.0025, function()
				p.Transparency = 0
				tween(p, life, { Transparency = 1, Size = V(0.01, 0.02, p.Size.Z) }, Enum.EasingStyle.Quint)
			end)
			Debris:AddItem(p, life + 0.1)
		end
		last = at
	end
end
-- a burst of light where a hit lands
local function flash(folder, at, size, color, life)
	local p = part(folder, HOT, CF(at), V(1, 1, 1) * size * 0.35, 0.1)
	p.Shape = Enum.PartType.Ball
	tween(p, life * 0.6, { Size = V(1, 1, 1) * size, Transparency = 1 })
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Parent = hex(color), size * 4, 5, p
	tween(light, life, { Brightness = 0 })
	for j = 0, 3 do -- a four-pointed star
		local arm = part(folder, j % 2 == 0 and HOT or color, CF(at) * A(0, math.random() * 3, j * 0.785), V(0.16, size * (j % 2 == 0 and 2.6 or 1.5), 0.16), 0)
		tween(arm, life, { Size = V(0.01, size * 3.2, 0.01), Transparency = 1 })
		Debris:AddItem(arm, life)
	end
	Debris:AddItem(p, life)
end
local function shake(power, time, at)
	pcall(Arts.CameraShake, power, time, { position = at })
end

local Play = {}

function Play.dash(folder, who, m, from, to)
	Sound.play("swing", from, 1.3, 0.8)
	Sound.play("slide", from, 1, 1.4)
	local dir = (to - from).Unit
	local mine = who == me
	local root = who.Character and who.Character:FindFirstChild("HumanoidRootPart")
	dust(folder, from, 12, 4)
	if mine and root then
		-- your own screen moves you; the server already picked a safe spot to stop
		local start, t0 = root.CFrame, os.clock()
		local link
		link = RunService.PreSimulation:Connect(function()
			local t = math.min((os.clock() - t0) / m.time, 1)
			if not root.Parent then
				link:Disconnect()
				return
			end
			root.CFrame = CF(start.Position:Lerp(to, 1 - (1 - t) ^ 2)) * root.CFrame.Rotation
			root.AssemblyLinearVelocity = Vector3.zero
			if t >= 1 then
				link:Disconnect()
			end
		end)
	end
	for j = 1, 16 do
		local o = V(math.random() - 0.5, math.random() * 1.5 - 0.75, math.random() - 0.5) * 3.2
		if mine then
			o += o.Unit * 1.6 -- keeps the lines out of your eyes
		end
		streak(folder, from + o, to + o, 0.08 + math.random() * 0.16, j % 3 == 0 and HOT or AMBER, 0.3 + math.random() * 0.25)
	end
	task.wait(m.time * 0.6)
	for j = -1, 1, 2 do
		slash(folder, CFrame.lookAt(from:Lerp(to, 0.5), to) * A(0, 0, j * 0.55), 7, j == 1 and HOT or AMBER, 0.42)
	end
	Sound.play("break_metal", to, 0.8, 1.5)
	task.wait(m.time * 0.4)
	dust(folder, to, 14, 5)
	sparks(folder, to - V(0, 2, 0) + dir, 10, 4, AMBER)
	if mine then
		shake(0.12, 0.2)
	end
end

function Play.hook(folder, who, m, from, to, dir, boxes)
	local char = who.Character
	local first = who == me and (workspace.CurrentCamera.CFrame.Position - from).Magnitude < 2
	local function hand()
		if first then
			return (workspace.CurrentCamera.CFrame * CF(-0.9, -0.7, -1.6)).Position
		end
		local skin = char and char:FindFirstChild("HeroSkin")
		local bone = skin and skin:FindFirstChild("LeftHand", true)
		return bone and bone.TransformedWorldCFrame.Position or from
	end
	Sound.play("swing", from, 1.2, 1.2)
	local lines = {}
	for j, box in boxes do
		local line = { box = box, links = {}, last = box.Position }
		line.head = part(folder, "56616e", CF(from), V(0.32, 0.32, 0.9), 0, Enum.Material.Metal)
		line.claws = {}
		for k = 1, 3 do
			line.claws[k] = part(folder, AMBER, CF(from), V(0.09, 0.09, 0.62))
		end
		for k = 1, 22 do
			line.links[k] = part(folder, k % 2 == 0 and STEEL or "717e8c", CF(from), V(0.09, 0.2, 0.42), 0, Enum.Material.Metal)
		end
		lines[j] = line
	end
	local t0, bitten = os.clock(), false
	local link
	link = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local out = math.min(t / m.time, 1)
		local a = hand()
		for j, line in lines do
			if line.box.Parent then
				line.last = line.box.Position
			end
			local tip = a:Lerp(line.last, out ^ 0.8)
			local frame = CFrame.lookAt(tip, tip + (line.last - a).Unit)
			if t > m.time then
				frame = CFrame.lookAt(line.last, line.last * 2 - a)
				tip = line.last
			end
			line.head.CFrame = frame
			for k, claw in line.claws do
				claw.CFrame = frame * A(0, 0, k * 2.094) * CF(0, 0.28, 0.1) * A(0.7, 0, 0)
			end
			local sag = (1 - out) * 1.1 + 0.1
			for k, one in line.links do
				local u = k / (#line.links + 1)
				local wave = math.sin(u * 9 - t * 40) * sag * math.sin(u * math.pi)
				one.CFrame = CFrame.lookAt(a:Lerp(tip, u) + V(0, wave, 0), tip) * A(0, 0, k % 2 * 1.57)
				one.Size = V(0.09, 0.2, math.clamp((tip - a).Magnitude / #line.links * 0.95, 0.1, 1.6))
			end
		end
		if t > m.time and not bitten then
			bitten = true
			for _, line in lines do
				sparks(folder, line.last, 12, 4, AMBER)
				flash(folder, line.last, 1.6, AMBER, 0.3)
			end
			Sound.play("break_metal", lines[1].last, 1.3, 0.9)
			Sound.play("lock", lines[1].last, 1.2, 0.8)
			if who == me then
				shake(0.14, 0.25)
			end
		end
		if t > m.time + 0.5 then
			link:Disconnect()
			for _, line in lines do
				line.head:Destroy()
				for _, p in line.claws do p:Destroy() end
				for _, p in line.links do p:Destroy() end
			end
		end
	end)
end

function Play.overdrive(folder, who, m)
	local char = who.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	Sound.play("skin_jet", root.Position, 1.2, 1.1)
	Sound.play("lock", root.Position, 1, 0.6)
	local low = V(0, 2.8, 0)
	for j = 1, 3 do
		task.delay(j * 0.07, ring, folder, root.Position - low, 5 + j * 2.5, 0.8, j == 2 and HOT or ORANGE, 0.4)
	end
	dust(folder, root.Position, 14, 6)
	sparks(folder, root.Position, 20, 6, ORANGE)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Parent = hex(ORANGE), 11, 1.6, root
	-- two ribbons behind the legs and two behind the shoulders
	local made = { light }
	for _, at in { V(-0.6, -2, 0.3), V(0.6, -2, 0.3), V(-0.9, 0.9, 0.3), V(0.9, 0.9, 0.3) } do
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Position, b.Position = at, at + V(0, 0.35, 0)
		a.Parent, b.Parent = root, root
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1, t.Lifetime = a, b, 0.35
		t.Color = ColorSequence.new(hex(HOT), hex(ORANGE))
		t.Transparency = NumberSequence.new(0.15, 1)
		t.LightEmission, t.LightInfluence, t.FaceCamera = 0.7, 0, true
		t.Parent = root
		table.insert(made, a) table.insert(made, b) table.insert(made, t)
	end
	local stop, last = os.clock() + m.duration, 0
	while os.clock() < stop and root.Parent and who:GetAttribute("HeroLook") == "Toji" do
		local speed = root.AssemblyLinearVelocity * V(1, 0, 1)
		if speed.Magnitude > 8 and os.clock() - last > 0.12 then
			last = os.clock()
			local foot = root.Position - low
			sparks(folder, foot, 4, 2, ORANGE)
			for _ = 1, 3 do
				local side = CFrame.lookAt(root.Position, root.Position + speed) * V((math.random() < 0.5 and -1 or 1) * (2 + math.random() * 2), math.random() * 4 - 2, -9)
				streak(folder, side, side - speed.Unit * 7, 0.05, AMBER, 0.25)
			end
		end
		task.wait()
	end
	for _, o in made do
		o:Destroy()
	end
end

function Play.storm(folder, who, m, _, at, _, boxes, beats)
	local char = who.Character
	Sound.play("lock", at, 1.2, 0.5)
	Sound.play("skin_growl", at, 1, 1.3)
	-- wind up: sparks are drawn in, a ring shows how far it reaches
	ring(folder, at - V(0, 2.8, 0), m.radius, 0.7, AMBER, 0.5)
	for j = 1, 26 do
		local d = A(0, j / 26 * 6.283, 0).LookVector
		local p = part(folder, j % 3 == 0 and HOT or AMBER, CFrame.lookAt(at + d * (6 + math.random() * 5) + V(0, math.random() * 5 - 2, 0), at), V(0.07, 0.07, 1.3))
		tween(p, m.wind, { CFrame = CF(at + d * 0.8) * p.CFrame.Rotation, Size = V(0.02, 0.02, 0.2) }, Enum.EasingStyle.Quint)
		Debris:AddItem(p, m.wind)
	end
	task.wait(m.wind * 0.85)
	-- a copy of him darts from zombie to zombie
	local ghost = Skins.figure("Toji")
	ghost:ScaleTo(ghost:GetScale() * 1.12)
	for _, p in ghost:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		end
	end
	ghost.Parent = folder
	local last = at
	for beat = 1, beats do
		local box = boxes[(beat - 1) % #boxes + 1]
		if box and box.Parent then
			local pos = box.Position
			local turn = A(0, beat * 2.4, 0)
			local stand = pos + turn.LookVector * math.max(3, box.Size.X * 0.5 + 1.8) - V(0, box.Size.Y / 2, 0)
			local flat = V(pos.X, stand.Y, pos.Z)
			ghost:PivotTo(CFrame.lookAt(stand, flat))
			for j = 1, 5 do
				local o = V(math.random() - 0.5, math.random() * 3 - 1, math.random() - 0.5) * 1.6
				streak(folder, last + o, stand + V(0, 2.5, 0) + o, (j == 1 and 0.55 or 0.16) * (who == me and 0.3 or 1), j % 2 == 0 and HOT or AMBER, 0.42) -- thin on your own screen: they cross your eyes
			end
			last = stand + V(0, 2.5, 0)
			local face = CFrame.lookAt(pos, V(stand.X, pos.Y, stand.Z))
			local r = math.max(box.Size.Y * 0.85, 5)
			slash(folder, face * A(0, 0, 0.75), r, HOT, 0.45)
			slash(folder, face * A(0, 0, -0.75), r, ORANGE, 0.45)
			flash(folder, pos + (stand - pos) * V(0.6, 0, 0.6), 2.6, ORANGE, 0.35)
			sparks(folder, pos, 12, 8, AMBER)
			Sound.play(beat % 2 == 0 and "swing" or "break_metal", pos, 1.1, 1.1 + beat * 0.04)
			if who == me then
				shake(0.08, 0.12)
			end
		end
		task.wait(m.beat)
	end
	ghost:Destroy()
	local root = char and char:FindFirstChild("HumanoidRootPart")
	at = root and root.Position or at
	for j = 1, 3 do
		task.delay((j - 1) * 0.06, ring, folder, at - V(0, 2.7 - j * 0.3, 0), m.blastRadius * (0.7 + j * 0.15), 3.2, ({ HOT, AMBER, ORANGE })[j], 0.7)
	end
	for j = 1, 24 do
		local d = A(0, j / 24 * 6.283, 0).LookVector
		streak(folder, at + d * 3, at + d * (m.blastRadius * (0.7 + math.random() * 0.5)) + V(0, math.random() * 5 - 2, 0), 0.24, j % 2 == 0 and HOT or ORANGE, 0.55)
	end
	flash(folder, at, who == me and 0.1 or 5, ORANGE, 0.5)
	dust(folder, at, 26, 12)
	Sound.play("bang", at, 1.3, 0.8)
	Sound.play("shatter", at, 1, 0.7)
	shake(0.4, 0.5, at)
end

local KIND = {
	Toji = { "dash", "hook", "overdrive", "storm" },
	Sukuna = { "quake", "embers", "rage", "eruption" },
	Yuta = { "sunfall", "mend", "aegis", "daybreak" },
	Megumi = { "spikes", "fog", "wall", "freeze" },
}
local ARM = { hook = 0.7, storm = 0.5, quake = 0.4, eruption = 0.6, sunfall = 0.5, daybreak = 0.8, spikes = 0.5, fog = 0.5, wall = 0.5, freeze = 0.6 }
require(script.Parent:WaitForChild("KitFXMore"))(Play, {
	tween = tween, part = part, streak = streak, sparks = sparks, dust = dust, ring = ring, flash = flash, shake = shake, floorUnder = floorUnder,
})
function FX.play(who, i, from, to, dir, boxes, id, beats)
	local eye = workspace.CurrentCamera.CFrame.Position
	local kind = KIND[id] and KIND[id][i]
	if not kind or who ~= me and (from - eye).Magnitude > 175 then
		return
	end
	local here = {}
	for _, box in boxes or {} do
		if typeof(box) == "Instance" then
			table.insert(here, box) -- a zombie that has not streamed in yet is skipped
		end
	end
	if (kind == "hook" or kind == "storm" or kind == "eruption" or kind == "freeze") and #here == 0 then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "KitFX", workspace.CurrentCamera
	Debris:AddItem(folder, 9)
	if ARM[kind] and who.Character then
		Skins.reach(who.Character, ARM[kind])
	end
	Play[kind](folder, who, Kits[id][i], from, to, dir, here, beats)
end
return FX
