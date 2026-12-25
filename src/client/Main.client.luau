-- The local player: input, aiming, building, hands, effects and hints.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local Debris = game:GetService("Debris")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local C = require(Shared:WaitForChild("Config"))
local Look = require(Shared:WaitForChild("Look"))
local Names = require(Shared:WaitForChild("Remotes"))
local Hud = require(script.Parent:WaitForChild("Hud"))
local Sky = require(script.Parent:WaitForChild("Sky"))
local Sound = require(script.Parent:WaitForChild("Sound"))
local View = require(script.Parent:WaitForChild("MobView"))
local Fx = require(script.Parent:WaitForChild("Fx"))
local Effects = require(script.Parent:WaitForChild("Effects"))
local Airship = require(script.Parent:WaitForChild("Airship"))
local Movement = require(script.Parent:WaitForChild("Movement"))
local Plunge = require(script.Parent:WaitForChild("Plunge"))
local Drops = require(script.Parent:WaitForChild("Drops"))
local Chests = require(script.Parent:WaitForChild("Chests"))
local Lobby = require(script.Parent:WaitForChild("Lobby"))
local Rules = require(Shared:WaitForChild("Rules"))
local Skins = require(Shared:WaitForChild("GunSkins"))
local Motion = require(script.Parent:WaitForChild("GunMotion"))
local SkinsMenu = require(script.Parent:WaitForChild("SkinsMenu"))
local Tracers = require(script.Parent:WaitForChild("Tracers"))
local Action = ReplicatedStorage:WaitForChild(Names.Action)
local Sync = ReplicatedStorage:WaitForChild(Names.Sync)
local Art = require(Shared:WaitForChild("PixelArt"))
local world, mobs = workspace:WaitForChild("World"), workspace:WaitForChild("Mobs")
local me = Players.LocalPlayer
local camera = workspace.CurrentCamera
local B = C.Block

StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
task.spawn(function()
	while not pcall(StarterGui.SetCore, StarterGui, "ResetButtonCallback", false) do
		task.wait(0.5)
	end
end)
me.CameraMode = Enum.CameraMode.LockFirstPerson

local hold, digging, pressedAt, swingAt, recoil, reloadUntil = 1, false, 0, 0, 0, 0
local nextDig, nextShot, nextPlace, placing = 0, 0, 0, false
local placedAny = false
local aimT = 0 -- 0 = gun at the hip, 1 = looking down the sights
local BASE_VIEW = 70

Hud.act = function(...)
	Action:FireServer(...)
	Sound.play("click")
end
Hud.leave = function()
	Action:FireServer("lobby")
end
Hud.leftChest = function()
	Action:FireServer("close")
end

local function heldItem()
	local s = Hud.inv.slots[hold]
	return s or nil, s and C.Items[s.id] or nil
end

------------------------------------------------------------------ hands

local arm, arm2
local rig, round -- the gun's moving parts (see GunMotion), and the shell or rounds you load by hand
local fill -- a small light that only reaches the gun, so dark metal still shows its wear
local handId, hand
-- How Minecraft holds things. U = studs per Minecraft block, for your own view and for other players'.
local U, U3 = 1.75, 2.8
local POSE_FLAT = CFrame.new(Vector3.new(1.13, 3.2, 1.13) / 16 * U) * CFrame.Angles(0, math.rad(-90), math.rad(25))
local POSE_BLOCK = CFrame.Angles(0, math.rad(45), 0)
-- In a character's fist: the item's top points forward and its back faces up.
local FIST = CFrame.fromMatrix(Vector3.zero, -Vector3.xAxis, -Vector3.zAxis, -Vector3.yAxis)
local FIST_TOOL = FIST * CFrame.new(Vector3.new(0, 4, 0.5) / 16 * U3) * CFrame.Angles(0, math.rad(-90), math.rad(55))
local FIST_FLAT = FIST * CFrame.new(Vector3.new(0, 3, 1) / 16 * U3)
local FIST_BLOCK = FIST * CFrame.new(Vector3.new(0, 2.5, 0) / 16 * U3) * CFrame.Angles(math.rad(75), math.rad(45), 0)
local ownHeld, ownChar -- the copy of your item that other people see in your character's hand
local function rebuildHand()
	local s = heldItem()
	local id = s and s.id or ""
	local skin = Skins.on(me, id)
	if id == handId and hand and (not rig or rig.skin == skin) then
		return
	end
	handId = id
	if hand then
		hand:Destroy()
	end
	hand = Instance.new("Model")
	hand.Name = "Hands"
	local colors = me.Character and me.Character:FindFirstChildOfClass("BodyColors")
	arm = Look.part({ 0.62, 0.62, 2.2, 0, 0, 0, "d9a77c" })
	arm.Color = me:GetAttribute("Gojo") and Color3.fromHex("27203f") or colors and colors.RightArmColor3 or arm.Color
	arm.CanCollide, arm.CanQuery, arm.CastShadow = false, false, false
	arm.Parent = hand
	rig, round, arm2, fill = nil, nil, nil, nil
	if id ~= "" then
		local m = Look.item(id, 0.5, skin)
		m.Name = "Item"
		m.Parent = hand
		if C.Items[id].kind == "gun" then
			rig = Motion.rig(m, id, skin, 0.5)
			if os.clock() < reloadUntil then -- a new skin in the middle of a reload
				Motion.reload(rig, reloadUntil - os.clock())
			end
			local spot = Instance.new("Attachment")
			spot.Parent = m.Body
			spot.WorldPosition = Vector3.new(-1, 1.7, 1.25)
			fill = Instance.new("PointLight")
			fill.Range, fill.Color, fill.Parent = 6, Color3.fromRGB(236, 242, 255), spot
			arm.Size = Vector3.new(0.42, 0.42, 1.8)
			arm2 = arm:Clone()
			arm2.Parent = hand
			round = Look.part({ 0.2, 0.09, 0.09, 0, 0, 0, id == "shotgun" and "b3322b" or "c9a14a", Enum.Material.Metal })
			round.Shape = Enum.PartType.Cylinder
			round.CanCollide, round.CanQuery, round.CastShadow, round.Transparency = false, false, false, 1
			round.Parent = hand
		else
			arm.Transparency = 1 -- you only see your arm when it is empty
		end
	end
	hand.Parent = camera
end

local function moveHand(dt)
	if not hand then
		return
	end
	local char = me.Character
	local head = char and char:FindFirstChild("Head")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local first = head and hum and hum.Health > 0 and (camera.CFrame.Position - head.Position).Magnitude < 2
	local _, held = heldItem()
	local isGun = held and held.kind == "gun"
	local want = first and isGun and placing and not Hud.open and os.clock() >= reloadUntil
	aimT += ((want and 1 or 0) - aimT) * math.min(dt * 14, 1)
	if aimT < 0.002 then
		aimT = 0
	end
	camera.FieldOfView = BASE_VIEW + ((isGun and held.zoom or 54) - BASE_VIEW) * aimT + Movement.view * 7 * (1 - aimT) + Movement.rush
	local scoped = isGun and held.scope and aimT > 0.9 or false
	Hud.aim(aimT > 0.5, scoped)
	hand.Parent = first and not scoped and camera or nil
	-- Roblox hides your body in first person but not the pixel faces, which left a block floating by you
	if ownHeld and ownChar.Parent then
		ownHeld.Parent = not first and ownChar or nil
	end
	recoil = math.max(recoil - dt * 6, 0)
	if rig and rig.kind == "inspect" and (not first or placing or Hud.open or Hud.inLobby) then
		Motion.stop(rig)
	end
	if not first then
		if rig then
			Motion.step(rig, CFrame.identity, 0, held and held.fore or 0) -- keeps the reload's sounds going
		end
		return
	end
	local walk = hum.MoveDirection.Magnitude > 0.1 and os.clock() * 9 or 0
	local bob = Vector3.new(math.sin(walk) * 0.05, -math.abs(math.cos(walk)) * 0.05, 0)
	local base = camera.CFrame * CFrame.new(Vector3.new(1.05, -1.05, -1.7) + bob)
	local item = hand:FindFirstChild("Item")
	local _, def = heldItem()
	if def and def.kind == "gun" and rig then
		local hip = CFrame.new(Vector3.new(0.72, -0.82, -1.55 + recoil * 0.22) + bob) * CFrame.Angles(recoil * 0.08, 0.04, 0)
		local sight = CFrame.new(Vector3.new(0, -def.eye * 0.5, -1.35 + recoil * 0.1) + bob * 0.12)
			* CFrame.Angles(recoil * 0.012, 0, 0)
		-- every shot throws the slide back; reloads and inspects are in GunMotion
		local pose = hip:Lerp(sight, aimT)
		local at, r = Motion.step(rig, pose, math.min(recoil, 1), def.fore)
		local cf = camera.CFrame * at
		Motion.place(rig, cf)
		Motion.arms(rig, r, camera.CFrame, pose, at, arm, arm2)
		Motion.round(rig, r, cf, round)
		fill.Brightness = game.Lighting.Brightness * 1.5 -- dimmer at night
	else
		-- the swing: in from the right, across to the middle, then back down and out
		local t = math.min((os.clock() - swingAt) / 0.3, 1)
		local fast = math.sqrt(t) * math.pi
		local chop = math.sin(fast)
		local cf = base
			* CFrame.new(-0.7 * chop, 0.35 * math.sin(fast * 2), -0.4 * math.sin(t * math.pi))
			* CFrame.Angles(math.rad(-20 * chop), math.rad(25 * chop), 0)
		arm.CFrame = cf * CFrame.Angles(0.45, 0.25, 0) * CFrame.new(0, -0.1, 0.5)
		if item then
			local turn = CFrame.Angles(0, math.rad(45 - 20 * math.sin(t * t * math.pi)), 0)
				* CFrame.Angles(0, 0, math.rad(-20 * chop))
				* CFrame.Angles(math.rad(-80 * chop), 0, 0)
				* CFrame.Angles(0, math.rad(-45), 0)
			local swing = Vector3.new(-0.4 * chop, 0.2 * math.sin(fast * 2), -0.2 * math.sin(t * math.pi))
			local at = (Vector3.new(0.56, -0.52, -0.72) + swing) * U + bob
			item:PivotTo(camera.CFrame * CFrame.new(at) * turn * (Look.flat(handId) and POSE_FLAT or POSE_BLOCK))
		end
	end
end

-- what other people hold
local function watchCharacter(char)
	local shown
	local function update()
		if shown then
			if ownHeld == shown then
				ownHeld = nil
			end
			shown:Destroy()
			shown = nil
		end
		local id = char:GetAttribute("Held")
		local grip = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
		if not id or id == "" or not grip then
			return
		end
		local kind = C.Items[id].kind
		local flat = Look.flat(id)
		local pose = kind == "gun" and CFrame.new(0, 0, -0.3) * CFrame.Angles(-1.2, 0, 0)
			or kind == "tool" and FIST_TOOL
			or flat and FIST_FLAT
			or FIST_BLOCK
		shown = Look.item(
			id,
			kind == "gun" and 0.7 or kind == "tool" and 1 or flat and 0.65 or 0.75,
			Skins.on(Players:GetPlayerFromCharacter(char), id)
		)
		shown.Name = "HeldItem"
		local drop = grip.Name == "Right Arm" and 1 or 0
		for _, p in shown:GetChildren() do
			local w = Instance.new("Weld")
			w.Part0, w.Part1 = grip, p
			w.C0 = CFrame.new(0, -drop, 0) * pose * p.CFrame
			p.Anchored, p.Massless = false, true
			w.Parent = p
		end
		shown.Parent = char
		if char == me.Character then
			ownHeld, ownChar = shown, char
		end
	end
	char:GetAttributeChangedSignal("Held"):Connect(update)
	local owner = Players:GetPlayerFromCharacter(char)
	if owner then
		local link = owner.AttributeChanged:Connect(function(name)
			if name == Skins.key(char:GetAttribute("Held") or "") then
				update()
			end
		end)
		char.Destroying:Once(function()
			link:Disconnect()
		end)
	end
	char:WaitForChild("Humanoid", 10)
	task.wait(0.3)
	update()
end
local function watchPlayer(p)
	p.CharacterAdded:Connect(watchCharacter)
	if p.Character then
		task.spawn(watchCharacter, p.Character)
	end
end
Players.PlayerAdded:Connect(watchPlayer)
for _, p in Players:GetPlayers() do
	watchPlayer(p)
end

------------------------------------------------------------------ aiming

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { world }
local aimParams = RaycastParams.new()
aimParams.FilterType = Enum.RaycastFilterType.Include
aimParams.FilterDescendantsInstances = { world, mobs }

local function cellAt(p)
	return math.round(p.X / B), math.round((p.Y - C.BaseY) / B), math.round(p.Z / B)
end
local function posOf(x, y, z)
	return Vector3.new(x * B, C.BaseY + y * B, z * B)
end
local around = OverlapParams.new()
around.FilterType = Enum.RaycastFilterType.Include
around.FilterDescendantsInstances = { world }
local function filled(x, y, z)
	return #workspace:GetPartBoundsInBox(CFrame.new(posOf(x, y, z)), Vector3.new(1, 2.4, 1), around) > 0
end

-- In third person the mouse moves freely and you aim with it; otherwise you aim at the middle.
local function freeMouse()
	return UserInputService.MouseBehavior ~= Enum.MouseBehavior.LockCenter
		and UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
end

local function aimRay()
	if not freeMouse() then
		local v = camera.ViewportSize
		return camera:ViewportPointToRay(v.X / 2, v.Y / 2)
	end
	local m = UserInputService:GetMouseLocation()
	return camera:ViewportPointToRay(m.X, m.Y)
end

local outline = Instance.new("SelectionBox")
outline.LineThickness = 0.03
outline.Color3 = Color3.fromRGB(20, 20, 24)
outline.Parent = camera
local ghost = Look.part({ 4, 4, 4, 0, 0, 0, "ffffff" })
ghost.Transparency, ghost.CanCollide, ghost.CanQuery, ghost.CastShadow = 1, false, false, false
local ghostBox = Instance.new("SelectionBox")
ghostBox.LineThickness, ghostBox.Color3 = 0.04, Color3.fromRGB(255, 255, 255)
ghostBox.Adornee = ghost
ghostBox.Parent = ghost

-- The block you are digging. Let go, look away or change item and it heals, like in Minecraft.
local digPart, digHold
local digDone, digSent = 0, 0 -- how far along you are, 0 to 1, and when the server last heard
local broken = {} -- blocks you finished that the server has not confirmed: { part, at, till }
local stands = {} -- [position] = the next home block, shown before the server's own one is here: { part, till }
local homeAt = {} -- [position] = the server's home block there
-- Put the block that comes after this home block in its place, in this very frame.
local function showNext(old, at)
	local id = old:GetAttribute("Next")
	if not id or not C.Items[id] then
		return nil
	end
	if stands[at] then
		stands[at].part:Destroy()
	end
	local p = Look.block(id, CFrame.new(at))
	p.CanCollide = false -- the unseen floor under a home block holds you
	p:SetAttribute("Mine", true)
	p:SetAttribute("Stand", true)
	p:SetAttribute("Home", old:GetAttribute("Home"))
	p:SetAttribute("HomeName", old:GetAttribute("HomeName"))
	p.Parent = world
	stands[at] = { part = p, till = os.clock() + C.Undo }
	Art.refresh()
	return p
end
local early = {} -- [position] = time: breaks and builds already shown, so the server's news is not shown twice
local built = {} -- blocks you placed that the server has not confirmed: { part, at, id, till }
-- target.cell: block under the crosshair. target.place: empty cell a new block would go in.
local target = {}
local function findTarget()
	target = {}
	local char = me.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root or Hud.open then
		return
	end
	local ray = aimRay()
	local head = char:FindFirstChild("Head") or root
	local back = (camera.CFrame.Position - head.Position).Magnitude
	local hit = workspace:Raycast(ray.Origin, ray.Direction * (C.Reach + back), params)
	if hit and (hit.Position - head.Position).Magnitude <= C.Reach then
		local x, y, z = cellAt(hit.Position - hit.Normal * 0.4)
		if hit.Instance.Name == "torch" then
			x, y, z = cellAt(hit.Instance.Position)
		end
		local own = hit.Instance:GetAttribute("At") -- island beams and props say which cell they belong to
		if own then
			x, y, z = own.X, own.Y, own.Z
		end
		target.cell = { x, y, z }
		target.at, target.normal = hit.Position, hit.Normal
		target.part = C.Items[hit.Instance.Name] and hit.Instance or nil
		local px, py, pz = cellAt(hit.Position + hit.Normal * 0.4)
		if hit.Instance.Name == "chest" or hit.Instance.Name == "LootChest" then
			target.chest = true
			-- it is smaller than its cell, so step to the next cell from its middle
			x, y, z = cellAt(hit.Instance.Position)
			target.cell = { x, y, z }
			px, py, pz = x + math.round(hit.Normal.X), y + math.round(hit.Normal.Y), z + math.round(hit.Normal.Z)
		end
		if not filled(px, py, pz) then
			target.place = { px, py, pz }
		end
	else
		-- Looking past an edge: offer the first empty cell that touches a block, so bridging is easy.
		local floorY = math.round((root.Position.Y - 5 - C.BaseY) / B)
		for d = 2, C.Reach, 0.6 do
			local x, y, z = cellAt(ray.Origin + ray.Direction * (d + back))
			if y <= floorY and not filled(x, y, z) then
				if filled(x + 1, y, z) or filled(x - 1, y, z) or filled(x, y, z + 1) or filled(x, y, z - 1) then
					target.place = { x, y, z }
					break
				end
			end
		end
	end
end

local function aimPoint()
	local ray = aimRay()
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 300, aimParams)
	return hit and hit.Position or ray.Origin + ray.Direction * 300, hit
end

-- Thumbs aim less finely than a mouse, so a touch or gamepad shot that just misses bends to the
-- nearest enemy in clear view. Also says whether the shot is on an enemy.
local function shootPoint(range)
	local at, hit = aimPoint()
	local ray = aimRay()
	local best, bestDot
	for _, v in View.list do
		if v.spec.animal or v.state == "rise" or v.state == "dead" then
			continue
		end
		if hit and hit.Instance == v.box then
			return at, (at - ray.Origin).Magnitude <= range
		end
		local gap = v.box.Position - ray.Origin
		local dot = gap.Unit:Dot(ray.Direction)
		if gap.Magnitude <= range and dot > (bestDot or math.cos(math.rad(C.AimHelp))) then
			local seen = workspace:Raycast(ray.Origin, gap * 1.05, aimParams)
			if seen and seen.Instance == v.box then
				best, bestDot = v.box.Position, dot
			end
		end
	end
	if best and UserInputService.PreferredInput ~= Enum.PreferredInput.KeyboardAndMouse then
		return best, true
	end
	return at, false
end

------------------------------------------------------------------ actions

local function tracer(from, to, color, width)
	local gap = to - from
	if gap.Magnitude < 1 then
		return
	end
	local p = Look.part({ width, width, gap.Magnitude, 0, 0, 0, color, Enum.Material.Neon })
	p.CanCollide, p.CanQuery, p.CastShadow, p.Transparency = false, false, false, 0.25
	p.CFrame = CFrame.lookAt(from + gap / 2, to)
	p.Parent = workspace.Terrain
	Debris:AddItem(p, 0.05)
end

-- Where your own shots leave from: the tip of the gun you see.
local function muzzlePoint()
	if hand and hand.Parent and rig and rig.parts.Muzzle then
		return rig.parts.Muzzle.part.Position
	end
	return camera.CFrame * Vector3.new(0, -0.3, -3)
end

local function shotEffect(id, from, ends, mine, skin)
	local gun = C.Items[id]
	local own = skin and "shot_" .. skin
	Sound.play(own and Sound.ready(own) and own or id, not mine and from or nil)
	-- a gun with a skin has its own shots (see Tracers); if that fails you get the plain ones
	local ok, drawn = false, false
	if skin then
		ok, drawn = pcall(Tracers.fire, skin, from, ends, gun.range)
	end
	drawn = ok and drawn
	if gun.flame then
		if drawn then
			return
		end
		for _, to in ends do
			for i = 1, 3 do
				local at = from:Lerp(to, i / 3 * (0.5 + math.random() * 0.5))
				local p =
					Look.part({ 1, 1, 1, 0, 0, 0, math.random() < 0.5 and "ff8a1f" or "ffcf3d", Enum.Material.Neon })
				p.Size = Vector3.one * (0.5 + i * 0.7)
				p.CFrame = CFrame.new(at) * CFrame.Angles(math.random() * 3, math.random() * 3, 0)
				p.CanCollide, p.CanQuery, p.CastShadow, p.Transparency = false, false, false, 0.3
				p.Parent = workspace.Terrain
				Debris:AddItem(p, 0.12)
			end
		end
	else
		if not drawn then
			Effects.muzzle(from, id == "shotgun" or id == "sniper" or id == "revolver")
		end
		if mine and hand and hand.Parent and id ~= "revolver" then
			local item = hand:FindFirstChild("Item")
			if item then
				Effects.shell(item:GetPivot() * CFrame.new(0.12, 0.35, -0.25), id == "shotgun")
			end
		end
		if not drawn then
			for _, to in ends do
				tracer(from, to, "ffe08a", 0.09)
			end
		end
	end
end

-- Is a mob under the crosshair, in front of any block?
local function mobAimed()
	local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	local at, hit = aimPoint()
	if not root or not hit or not hit.Instance:IsDescendantOf(mobs) then
		return false
	end
	for _, v in View.list do
		if v.box == hit.Instance then
			return (v.box.Position - root.Position).Magnitude < 9 + v.size * 2.2
		end
	end
	return (at - root.Position).Magnitude < 11
end

local function stopDig()
	if digPart then
		Action:FireServer("undig")
		digPart:SetAttribute("Crack", nil) -- gone at once; the server's own value follows
	end
	digPart, digDone = nil, 0
end

-- Runs every frame while you hold the button on a block. The block goes the moment you are done;
-- the server times it too and has the last word.
local function dig(now, dt)
	local cell, part = target.cell, target.part
	if not cell then
		return
	end
	if part ~= digPart then
		stopDig()
		digPart, digHold, digSent = part, hold, 0
		dt = 0
	end
	if now - digSent >= C.DigTick then
		digSent = now
		Action:FireServer("dig", cell[1], cell[2], cell[3])
	end
	if not part or part:GetAttribute("Broken") then
		return
	end
	local s = heldItem()
	local ale = (me:GetAttribute("Buff_dig") or 0) > workspace:GetServerTimeNow()
	digDone += dt / (Rules.digTime(C, s and s.id, part.Name) / (ale and 1.4 or 1))
	if digDone < 1 then
		return
	end
	if part:GetAttribute("Stand") then
		digDone = 1 -- done before the server's block got here; it breaks as soon as it does
		return
	end
	digDone = 0
	Action:FireServer("dig", cell[1], cell[2], cell[3])
	digSent = now
	local at = posOf(cell[1], cell[2], cell[3])
	table.insert(broken, { part = part, at = at, till = now + C.Undo })
	early[at] = now
	Effects.vanish(part, true)
	local p = showNext(part, at)
	if p then
		part.CanQuery = false
		digPart = p -- hold on and you are already digging it
	end
	Effects.broke(at, part.Name, p ~= nil)
	Sound.play("break_" .. Effects.family(part.Name), at)
end

-- Blocks the server never confirmed go back to how they were.
local function settle(now)
	for i = #broken, 1, -1 do
		local b = broken[i]
		if not b.part.Parent then
			table.remove(broken, i)
		elseif now > b.till then
			early[b.at] = nil
			b.part.CanQuery = true
			Effects.vanish(b.part, false)
			table.remove(broken, i)
		end
	end
	for at, st in stands do
		if now > st.till then
			st.part:Destroy()
			stands[at] = nil
		end
	end
	for i = #built, 1, -1 do
		if now > built[i].till then
			built[i].part:Destroy()
			table.remove(built, i)
		end
	end
	for at, t in early do
		if now - t > 3 then
			early[at] = nil
		end
	end
end

local function attack(now, fresh)
	local s, item = heldItem()
	if item and item.kind == "gun" then
		if (fresh or item.auto) and now >= nextShot and now >= reloadUntil then
			nextShot = now + item.rate
			if rig then
				Motion.stop(rig) -- shooting cuts an inspect short
			end
			Action:FireServer("shoot", (shootPoint(item.range)))
			if s.clip > 0 then
				recoil = math.min(recoil + (item.flame and 0.15 or 1), 1.4)
				-- the view climbs a little with every shot, less when aiming
				local kick = math.rad(item.kick or 0) * (1 - aimT * 0.4)
				camera.CFrame *= CFrame.Angles(kick, (math.random() - 0.5) * kick, 0)
			else
				Sound.play("dry")
			end
		end
		return
	end
	if now < nextDig then
		return
	end
	local char = me.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local ray = aimRay()
	-- a block under the crosshair is dug, whatever walks past; only a mob in front of it is hit instead
	local onBlock = target.cell and not mobAimed()
	for _, v in onBlock and {} or View.list do
		local gap = v.box.Position - root.Position
		if gap.Magnitude < 9 + v.size * 2.2 and gap.Unit:Dot(ray.Direction) > 0.6 then
			nextDig, swingAt = now + 0.4, now
			Action:FireServer("swing", root.Position + ray.Direction * 10)
			Sound.play("swing")
			return
		end
	end
	nextDig, swingAt = now + 0.21, now
	if target.part and not target.part:GetAttribute("Gap") then
		Sound.play("dig_" .. Effects.family(target.part.Name))
		Effects.chips(target.part, target.normal)
	end
end

-- Would a block here be inside you? The server checks the same box.
local function onMe(p)
	local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	local gap = root and root.Position - posOf(p[1], p[2], p[3])
	return gap ~= nil and math.abs(gap.X) < 2.8 and math.abs(gap.Z) < 2.8 and gap.Y > -4.4 and gap.Y < 4.9
end

local function placedSound(id, at)
	local family = Effects.family(id)
	Sound.play("step_" .. family, at, 1.65, 0.82)
	Sound.play("dig_" .. family, at, 0.48, 1.13)
end

local function place(now)
	local _, item = heldItem()
	if not item or now < nextPlace then
		return
	end
	if item.kind == "block" then
		if target.place then
			local s = heldItem()
			local at = posOf(target.place[1], target.place[2], target.place[3])
			local waiting = 0
			for _, b in built do
				waiting += b.id == s.id and 1 or 0
			end
			if waiting >= s.n or not item.thin and (onMe(target.place) or Rules.inBody(C, at, mobs:GetChildren())) then
				return
			end
			nextPlace, swingAt = now + 0.2, now
			local look = camera.CFrame.LookVector
			local yaw = math.round(math.atan2(look.X, look.Z) / (math.pi / 2)) % 4
			local p = target.place
			Action:FireServer("place", p[1], p[2], p[3], yaw)
			placedAny = true
			-- show it now; the server's own block takes its place, or it goes again if refused
			local part = Look.block(s.id, CFrame.new(at) * CFrame.Angles(0, yaw * math.pi / 2, 0))
			part.CanCollide = not item.thin
			part:SetAttribute("Mine", true)
			part.Parent = world
			Art.refresh()
			table.insert(built, { part = part, at = at, id = s.id, till = now + C.Undo })
			early[at] = now
			placedSound(s.id, at)
			target.place = nil
		end
	elseif item.kind == "food" or item.kind == "heal" then
		nextPlace = now + 0.65
		Action:FireServer("use")
	end
end

local function pickHotbar(i)
	local slot = (i - 1) % 9 + 1
	if slot == hold then
		return -- already in your hand; the server would keep the reload going too
	end
	hold = slot
	reloadUntil = 0
	Hud.setHold(hold)
	Action:FireServer("hold", hold)
	rebuildHand()
end
Hud.onSlot(function(i)
	if not Hud.open then
		pickHotbar(i)
	end
end)

------------------------------------------------------------------ input

local context = Instance.new("InputContext")
context.Name = "PlayContext"
context.Parent = ReplicatedStorage
local K = Enum.KeyCode

local touch = Instance.new("Frame")
touch.Size, touch.BackgroundTransparency, touch.Parent = UDim2.fromScale(1, 1), 1, Hud.gui
-- x and y count from the middle of Roblox's jump button, so everything stays in reach of one thumb
local thumbs = {}
local function layThumbs()
	local size = Hud.gui.AbsoluteSize
	local tablet = math.min(size.X, size.Y) > 500 -- Roblox draws a bigger jump button there
	local jump = tablet and Vector2.new(-110, -150) or Vector2.new(-60, -55)
	local far, big = tablet and 1.6 or 1, tablet and 1.45 or 1
	for b, t in thumbs do
		b.Position = UDim2.new(1, jump.X + t.x * far, 1, jump.Y + t.y * far)
		b.Size = UDim2.fromOffset(t.size * big, t.size * big)
		b.TextSize = (t.size > 60 and 19 or 14) * big
	end
end
local function touchButton(label, x, y, size)
	local b = Instance.new("TextButton")
	thumbs[b] = { x = x, y = y, size = size }
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Text, b.Font = label, Enum.Font.Arcade
	b.TextColor3, b.BackgroundColor3, b.BackgroundTransparency = Color3.new(1, 1, 1), Color3.fromRGB(20, 20, 26), 0.35
	b.Parent = touch
	local corner = Instance.new("UICorner")
	corner.CornerRadius, corner.Parent = UDim.new(1, 0), b
	local ring = Instance.new("UIStroke")
	ring.ApplyStrokeMode, ring.Color, ring.Transparency, ring.Thickness = Enum.ApplyStrokeMode.Border, Color3.new(1, 1, 1), 0.65, 2
	ring.Parent = b
	return b
end

local function action(name, keys, uiButton, down, up)
	local a = Instance.new("InputAction")
	a.Name, a.Type = name, Enum.InputActionType.Bool
	for _, key in keys do
		local b = Instance.new("InputBinding")
		b.KeyCode, b.Parent = key, a
	end
	if uiButton then
		local b = Instance.new("InputBinding")
		b.UIButton, b.Parent = uiButton, a
	end
	a.Pressed:Connect(down)
	if up then
		a.Released:Connect(up)
	end
	a.Parent = context
end

action("Dig", { K.MouseLeftButton, K.ButtonR2 }, touchButton("HIT", -68, -95, 80), function()
	if not Hud.open then
		digging, pressedAt = true, os.clock()
		attack(os.clock(), true)
	end
end, function()
	digging = false
end)
action("Place", { K.MouseRightButton, K.ButtonL2 }, touchButton("USE", 15, -80, 64), function()
	if Hud.open then
		return
	end
	-- like Minecraft: a chest opens, unless you sneak with something in your hand
	if target.chest and not (Movement.sneaking and heldItem()) then
		local cell = target.cell
		Action:FireServer("openchest", cell[1], cell[2], cell[3])
		return
	end
	placing = true
	place(os.clock())
end, function()
	placing = false
end)
action("Sprint", { K.LeftControl, K.ButtonL3 }, touchButton("RUN", -145, -70, 50), function()
	Movement.sprint(true) -- stays on until you stop going forward
end)
action("Sneak", { K.LeftShift }, nil, function()
	Movement.sneak(true)
end, function()
	Movement.sneak(false)
end)
action("SneakToggle", { K.ButtonR3 }, touchButton("SNEAK", -145, -127, 50), function()
	Movement.sneak(not Movement.sneaking)
end)
action("Bag", { K.E, K.ButtonY }, Hud.bagButton, function()
	Hud.show(Hud.open == nil and "bag" or nil)
end)
action("Close", { K.ButtonB }, nil, function()
	Hud.show(nil)
end)
action("Reload", { K.R, K.DPadDown }, touchButton("LOAD", -86, -166, 50), function()
	Action:FireServer("reload")
end)
-- look your gun over; pressing it again puts the gun back down
local function inspect()
	if rig and not Hud.open and not Hud.inLobby and os.clock() >= reloadUntil then
		if rig.kind == "inspect" then
			Motion.stop(rig)
		elseif me.CameraMode == Enum.CameraMode.LockFirstPerson then
			Motion.inspect(rig)
		else
			Hud.toast("GO TO FIRST PERSON TO INSPECT (V)", "ffc145")
		end
	end
end
action("Inspect", { K.F, K.ButtonX }, touchButton("LOOK", 20, -143, 48), inspect)
local autoFire = true -- phones only: shoot by itself while an enemy is in your sights
local autoButton = touchButton("AUTO ON", -30, -180, 50)
autoButton.TextWrapped = true
layThumbs()
Hud.laidOut.Event:Connect(layThumbs)
autoButton.Activated:Connect(function()
	autoFire = not autoFire
	autoButton.Text = autoFire and "AUTO ON" or "AUTO OFF"
end)
action("SkipDay", { K.N, K.DPadUp }, Hud.skipButton, function()
	Action:FireServer("skip")
end)
action("View", { K.V, K.DPadRight }, nil, function()
	local first = me.CameraMode == Enum.CameraMode.LockFirstPerson
	me.CameraMode = first and Enum.CameraMode.Classic or Enum.CameraMode.LockFirstPerson
	-- Roblox refuses a minimum above the maximum, so open the range up before narrowing it
	me.CameraMinZoomDistance = 0.5
	me.CameraMaxZoomDistance = first and 14 or 0.5
	me.CameraMinZoomDistance = first and 12 or 0.5
end)
action("NextSlot", { K.ButtonR1 }, nil, function()
	pickHotbar(hold + 1)
end)
action("LastSlot", { K.ButtonL1 }, nil, function()
	pickHotbar(hold - 1)
end)
for i, key in { K.One, K.Two, K.Three, K.Four, K.Five, K.Six, K.Seven, K.Eight, K.Nine } do
	action("Slot" .. i, { key }, nil, function()
		pickHotbar(i)
	end)
end
UserInputService.InputChanged:Connect(function(input, used)
	if input.UserInputType == Enum.UserInputType.MouseWheel and not used and not Hud.open and not Hud.inLobby then
		pickHotbar(hold - math.sign(input.Position.Z))
	end
end)

------------------------------------------------------------------ home block labels

Art.start(world)
local function labelHome(part)
	local id = part:GetAttribute("Home")
	if not id then
		return
	end
	local mine = id == me.UserId
	local color = mine and Color3.fromRGB(255, 213, 74) or Color3.fromRGB(230, 230, 235)
	local box = Instance.new("SelectionBox")
	box.Adornee, box.Color3, box.LineThickness, box.Transparency = part, color, 0.02, 0.35
	box.Parent = part
	local name = part:GetAttribute("HomeName")
	if name and name ~= "" then
		local bill = Instance.new("BillboardGui")
		bill.Size, bill.StudsOffsetWorldSpace = UDim2.fromOffset(220, 20), Vector3.new(0, -0.6, 0)
		bill.MaxDistance = 60
		local t = Instance.new("TextLabel")
		t.Size, t.BackgroundTransparency, t.Font, t.TextSize = UDim2.fromScale(1, 1), 1, Enum.Font.Arcade, 17
		t.Text, t.TextColor3, t.TextStrokeTransparency = string.upper(name) .. "'S BLOCK", color, 0
		t.Parent = bill
		bill.Parent = part
	end
end
world.ChildAdded:Connect(function(part)
	task.defer(labelHome, part)
	if not part:IsA("BasePart") or part:GetAttribute("Mine") then
		return
	end
	local st = stands[part.Position]
	if st then
		-- the server's block is here: go on with that one, as far as you already were
		local old = st.part
		stands[part.Position] = nil
		if digPart == old then
			digPart = part
		end
		task.delay(0.05, old.Destroy, old)
	end
	if part.Position.Y == C.BaseY then
		homeAt[part.Position] = part
		Art.refresh() -- a new home block gets its picture at once
	end
	for i, b in built do
		if (b.at - part.Position).Magnitude < 1 then
			table.remove(built, i)
			Art.refresh()
			b.part.CanQuery = false -- aim at the real one from here on
			task.delay(0.05, b.part.Destroy, b.part)
			break
		end
	end
end)
world.ChildRemoved:Connect(function(part)
	if not part:IsA("BasePart") or homeAt[part.Position] ~= part then
		return
	end
	local at = part.Position
	homeAt[at] = nil
	-- broken by someone else, or the server was a hair quicker than you
	local new
	for _, p in workspace:GetPartBoundsInBox(CFrame.new(at), Vector3.one) do
		if p.Parent == world and p.Position == at then
			new = p -- the next one is already here
		end
	end
	if not new and (camera.CFrame.Position - at).Magnitude < 100 then
		new = showNext(part, at)
	end
	if new and digPart == part then
		digPart, digDone = new, 0.04 -- you keep digging without a pause
	end
end)
for _, part in world:GetChildren() do
	if part:IsA("BasePart") and part:GetAttribute("Home") then
		homeAt[part.Position] = part
	end
	labelHome(part)
end

------------------------------------------------------------------ server news

local hurtUntil = 0
local Heroes=require(script.Parent.Heroes)
Heroes.start(Hud,action,Action)
SkinsMenu.start(Hud, action, Action)
require(script.Parent:WaitForChild("Admin")).start(Hud, Action)
Lobby.start(Hud, Action, Sound, context)
me.AttributeChanged:Connect(function(name)
	if string.sub(name, 1, 5) == "Skin_" then
		rebuildHand()
		Hud.refresh() -- the pictures in your bag wear the skin too
	end
end)
me:GetAttributeChangedSignal("Gojo"):Connect(function()
 handId=nil
 rebuildHand()
end)
local News = {technique=Heroes.effect, kit=Heroes.kit}
function News.inv(inv)
	Hud.setInv(inv)
	rebuildHand()
end
function News.toast(t)
	Hud.toast(t[1], t[2])
	if string.sub(t[1], 1, 1) == "+" then
		Sound.play("pop")
	end
end
function News.banner(t)
	Hud.banner(t[1], t[2], t[3])
	Sound.play(string.sub(t[1], 1, 5) == "NIGHT" and "night" or "notice")
end
function News.spin(t)
	Hud.spin(t[1], t[2], function()
		Sound.play("tick")
	end, function(rarity)
		Sound.play("lock")
		local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
		if root then
			View.burst(root.Position + camera.CFrame.LookVector * 5, Look.color(rarity.color), 14, 0.4)
		end
	end)
end
local lidWait = 0 -- counts chest openings, so an old one can't show its page late
function News.shut()
	lidWait += 1
	if Hud.open == "chest" then
		Hud.show(nil)
	end
end

function News.open(name)
	if name ~= "chest" or Hud.open then
		Hud.show(name)
		return
	end
	-- The chest's page covers the chest, so the lid gets a moment to swing up first.
	lidWait += 1
	local turn = lidWait
	task.delay(0.35, function()
		if turn ~= lidWait then
			return
		elseif Hud.open then
			Hud.leftChest() -- you opened another page meanwhile
		else
			Hud.show("chest")
		end
	end)
end
function News.hurt()
	hurtUntil = os.clock() + 0.35
	Sound.play("hurt")
end
News.plunge = Plunge.go
News.thud = Plunge.thud
local chillUntil = 0
function News.chill(t)
	chillUntil = math.max(chillUntil, os.clock() + t)
end
-- the server cannot move a player's own character smoothly, so it asks us to
function News.push(t)
	local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	if root then
		local v = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = t[2] and v + t[1] or Vector3.new(t[1].X, math.max(t[1].Y, v.Y), t[1].Z)
	end
end
local ambience
function News.fx(t)
 if ambience and (t[1]=="intro" or t[1]=="ultimate") then ambience.Volume=0 end
 Fx.play(t)
	if t[1] == "intro" then
		Hud.banner(t[3], "IT HAS SEEN YOU", string.format("%02x%02x%02x", t[4][1], t[4][2], t[4][3]))
	end
end
function News.reload(t)
	reloadUntil = os.clock() + t
	if rig then
		Motion.reload(rig, t)
	end
end
-- a test gun from the skins menu: take it in hand once the bag has arrived, then show what was asked for
function News.bought(t)
	SkinsMenu.bought(t)
end
function News.testgun(t)
	local slot, id = t[1], t[2]
	local start = os.clock()
	repeat
		task.wait()
		local s = Hud.inv.slots[slot]
	until s and s.id == id and not Hud.inLobby and hand and hand.Parent or os.clock() - start > 12
	hold, reloadUntil = slot, 0
	Hud.setHold(slot)
	rebuildHand()
	task.wait(0.5)
	if SkinsMenu.wanted == "reload" then
		Action:FireServer("skintest", "reload")
	elseif rig then
		Motion.inspect(rig)
	end
end
function News.ate()
	swingAt = os.clock()
	for i = 0, 2 do
		task.delay(i * 0.19, Sound.play, "eat")
	end
end
function News.hit(kind)
	Effects.hit(kind)
	Sound.play("flesh")
	if kind == "head" then
		Sound.play("headshot")
	elseif kind == "kill" then
		Sound.play("kill")
	end
end
function News.hunter(name)
	Effects.warn(name)
	-- The hunter warning is visual.
end
function News.banged(at)
	Sound.play("bang", at)
end
function News.opened(at)
	Sound.play("chest", at)
end
function News.placed(t)
	if early[t[1]] then
		early[t[1]] = nil
		return
	end
	placedSound(t[2], t[1])
end
function News.unplaced(at)
	for i, b in built do
		if b.at == at then
			early[at] = nil
			b.part:Destroy()
			table.remove(built, i)
			break
		end
	end
end
function News.broke(t)
	if early[t[1]] then
		early[t[1]] = nil
		return
	end
	Effects.broke(t[1], t[2], t[3])
	local family=Effects.family(t[2])
 Sound.play("break_"..family,t[1])
end
function News.shot(t)
	local who = t[1]
	local from
	local skin = Skins.on(who, t[2])
	if who == me then
		from = muzzlePoint()
	else
		local grip = who.Character and who.Character:FindFirstChild("Head")
		from = grip and grip.Position
		local held = skin and from and who.Character:FindFirstChild("HeldItem")
		local tip = held and held:FindFirstChild("Muzzle")
		if tip and tip:IsA("BasePart") then
			from = tip.Position
		end
	end
	if from then
		shotEffect(t[2], from, t[3], who == me, skin)
	end
end
News.pad = Lobby.pad
-- in the lobby you hear nothing of a run that is going on elsewhere in this server
local LOBBY_NEWS = { pad = true, toast = true, inv = true, bought = true } -- bought: the skin shop is open there too
Sync.OnClientEvent:Connect(function(name, info)
	if not Hud.inLobby or LOBBY_NEWS[name] then
		News[name](info)
	end
end)

------------------------------------------------------------------ hints

local function hints()
	local c = Hud.counts or {}
	local pc = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
	local mined = workspace:GetAttribute("Mined") or 0
	local function made(id)
		return me:GetAttribute("Made_" .. id)
	end
	if (me:GetAttribute("Lives") or 3) <= 0 then
		return "YOU ARE OUT OF LIVES", "A TEAMMATE CAN REVIVE YOU, OR WAIT FOR SUNRISE"
	elseif mined < 2 then
		return "LOOK DOWN AT YOUR BLOCK",
			pc and "HOLD LEFT CLICK TO BREAK IT. IT ALWAYS COMES BACK" or "HOLD HIT TO BREAK IT"
	elseif mined == 6 then
		return "THAT IS A SCRAP VAULT", "CRACK IT OPEN TO SPIN THE GUN DRUM"
	elseif not placedAny and mined < 12 then
		return "BUILD A FLOOR",
			pc and "PICK DIRT WITH 1-9, LOOK PAST THE EDGE, RIGHT CLICK" or "PICK DIRT, LOOK PAST THE EDGE, PRESS USE"
	elseif mined < 60 and not made("table") then
		if (c.log or 0) + (c.planks or 0) > 0 then
			return pc and "PRESS E TO CRAFT" or "OPEN YOUR BAG", "LOGS > PLANKS > CRAFTING TABLE"
		end
		return "KEEP BREAKING YOUR BLOCK", "YOU NEED LOGS"
	elseif mined < 60 and not made("woodpick") then
		return (c.table or 0) > 0 and "PLACE THE CRAFTING TABLE" or "STAND BY THE TABLE",
			"CRAFT STICKS, THEN A WOOD PICKAXE"
	elseif mined < 60 and not made("torch") and (c.torch or 0) == 0 then
		return "CRAFT TORCHES", "CURSES CANNOT RISE NEXT TO LIGHT"
	elseif workspace:GetAttribute("King") == "alive" then
		return "DEFEAT THE " .. C.Mobs[C.CryptBoss].title, "HE IS INSIDE THE PURPLE CRYPT"
	elseif workspace:GetAttribute("Key") and workspace:GetAttribute("King") == "" then
		return "UNLOCK THE PURPLE CRYPT", "THE " .. C.Mobs[C.CryptBoss].title .. " IS WAITING"
	elseif mined >= 95 and workspace:GetAttribute("King") == "" then
		return "DEFEAT THE " .. C.Mobs[C.KeyBoss].title, "SHE HAS THE CRYPT KEY. BRIDGE TO THE GRAVEYARD"
	elseif mined >= 110 and mined < 130 then
		return "BRIDGE TO THE SKYDOCK", "SPEND " .. C.SpinCost .. " EMERALDS THERE TO SPIN FOR A GUN"
	elseif mined >= 15 and mined < 30 then
		return "BRIDGE TO THE TRADER", "CURSES DROP EMERALDS. SPEND THEM THERE"
	end
	return nil
end

------------------------------------------------------------------ every frame

View.start()
ambience = Sound.loop("ambience")
local quiet = C.Sounds.ambience.level / C.Sounds.ambience[1][4]
local slow = 0
RunService.RenderStepped:Connect(function(dt)
	local now = os.clock()
	camera = workspace.CurrentCamera
	-- only the crosshair while you play; the cursor comes back for the bag, chests and shops
	UserInputService.MouseIconEnabled = Hud.open ~= nil or Hud.inLobby == true
	Hud.crossAt(freeMouse() and UserInputService:GetMouseLocation() or nil)
	findTarget()
	Effects.step(dt)
	local _, item = heldItem()
	settle(now)
	local gun = item and item.kind == "gun"
	-- the early block and the server's one are the same block to you: keep how far along you are
	if digPart and target.part and target.part ~= digPart
		and (digPart:GetAttribute("Stand") or target.part:GetAttribute("Stand"))
		and (target.part.Position - digPart.Position).Magnitude < 1 then
		digPart = target.part
	end
	if digPart and (not digging or gun or Hud.open or target.part ~= digPart or hold ~= digHold) then
		stopDig()
	end
	if digging and not gun and not Hud.open and target.cell then
		if mobAimed() then
			stopDig()
		else
			dig(now, dt)
		end
	end
	outline.Adornee = target.part and not target.part:GetAttribute("Gap") and target.part or nil
	local crack = target.part and target.part:GetAttribute("Crack") or nil
	if target.part and target.part == digPart then
		crack = math.max(digDone, 0.001)
	end
	Effects.crack(target.part, crack)
	local mine = target.place and onMe(target.place)
	if target.place and not mine and item and item.kind == "block" then
		ghost.CFrame = CFrame.new(posOf(target.place[1], target.place[2], target.place[3]))
		ghost.Parent = camera
	else
		ghost.Parent = nil
	end
	if digging and not Hud.open and now - pressedAt > 0.1 then
		attack(now, false)
	elseif autoFire and touch.Visible and gun and not Hud.open and now >= nextShot then
		local _, on = shootPoint(item.range)
		if on then
			attack(now, true)
		end
	end
	if placing and not Hud.open then
		place(now)
	end
	moveHand(dt)
	Airship.step()
	Drops.step(dt)
	Chests.step(dt)
	Hud.drumStep()
	View.step(dt)
	local pain = math.clamp((hurtUntil - now) / 0.35, 0, 1)
	local cold = math.clamp((chillUntil - now) / 0.5, 0, 1) * 0.35
	Sky.effect.TintColor = Color3.new(1 - cold, 1 - pain * 0.5 - cold * 0.2, 1 - pain * 0.5)
	Fx.step(dt, camera)
	slow += dt
	if slow > 0.1 then
		slow = 0
		local scared = Effects.warned() or View.hunted(camera.CFrame.Position)
		Sky.red += ((scared and 1 or 0) - Sky.red) * 0.15
		if Hud.inLobby then
			Lobby.sky()
		else
			Sky.step()
		end
		local char = me.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		Hud.step(hum, View.boss(camera.CFrame.Position))
		Hud.hint(hints())
		ambience.Volume = now < (Fx.quietUntil or 0) and 0 or (not Hud.inLobby and workspace:GetAttribute("Phase") == "Night" and quiet or quiet * 0.2)
		local isTouch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		touch.Visible = isTouch and not Hud.open and not Hud.inLobby
	end
end)

Airship.start(world)
Movement.start()
Plunge.start(Hud, Sound, Effects, Movement)
Drops.start()
Chests.start(world)
rebuildHand()
Action:FireServer("ready")

