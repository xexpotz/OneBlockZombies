-- Walking, sprinting and sneaking at Minecraft's speeds. Sneaking never lets you step off an edge.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local C = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local me = Players.LocalPlayer

local Movement = { sprinting = false, sneaking = false, view = 0 }
-- set while you fall out of the world: hands off, extra view angle, how far your knees bend
Movement.frozen, Movement.rush, Movement.dip = false, 0, 0
local wantSprint = false
local lastForward, wasForward = 0, false
local low = 0 -- how far the camera has sunk while sneaking

function Movement.sprint(on)
	wantSprint = on
end
function Movement.sneak(on)
	Movement.sneaking = on
end

local floor = OverlapParams.new()
floor.FilterType = Enum.RaycastFilterType.Exclude
floor.RespectCanCollide = true

-- A Roblox body slips off a third of a stud past an edge. This unseen foothold, only on your own
-- screen, holds you up as far out as Minecraft does.
local ledge = Instance.new("Part")
ledge.Name, ledge.Size = "Ledge", Vector3.new(2, 1, 2)
ledge.Anchored, ledge.Transparency, ledge.CanQuery, ledge.CanTouch, ledge.CastShadow = true, 1, false, false, false

-- The height of the ground under feet standing here, reaching this far to each side, or nil.
local function ground(feet, lean)
	local box = Vector3.new(lean * 2, 0.6, lean * 2)
	for _, p in workspace:GetPartBoundsInBox(CFrame.new(feet - Vector3.new(0, 0.5, 0)), box, floor) do
		local top = p.Position.Y + p.Size.Y / 2
		if math.abs(top - feet.Y) < 0.5 then -- not the side of a wall
			return top
		end
	end
	return nil
end
local function supported(feet)
	return ground(feet, C.SneakLean) ~= nil
end

local function step(dt)
	local char = me.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 then
		Movement.sprinting, wantSprint = false, false
		return
	end
	if Movement.frozen then
		Movement.sprinting, wantSprint, ledge.Parent = false, false, nil
		hum.CameraOffset = Vector3.new(0, -Movement.dip, 0)
		return
	end
	local now, move = os.clock(), hum.MoveDirection
	local look = workspace.CurrentCamera.CFrame.LookVector * Vector3.new(1, 0, 1)
	local forward = move.Magnitude > 0.1 and look.Magnitude > 0.01 and move.Unit:Dot(look.Unit) > 0.6
	if forward and not wasForward then
		if now - lastForward < 0.3 then
			wantSprint = true -- double tap forward
		end
		lastForward = now
	elseif wasForward and not forward then
		wantSprint = false
	end
	wasForward = forward
	Movement.sprinting = wantSprint
		and forward
		and not Movement.sneaking
		and (me:GetAttribute("Hunger") or 100) > C.SprintFood
	local pace = hum:GetAttribute("Pace") or 1
	if (me:GetAttribute("TechniqueRush") or 0) > workspace:GetServerTimeNow() then
		pace *= 1.6 -- Toji's Overdrive (HeroKits)
	end
	hum.WalkSpeed = C.Walk * pace * (Movement.sneaking and C.Sneak or Movement.sprinting and C.Sprint or 1)

	low += ((Movement.sneaking and 1 or 0) - low) * math.min(dt * 14, 1)
	hum.CameraOffset = Vector3.new(0, -1.1 * low - Movement.dip, 0)
	Movement.view += ((Movement.sprinting and 1 or 0) - Movement.view) * math.min(dt * 10, 1)

	local standing = hum.FloorMaterial ~= Enum.Material.Air and root.AssemblyLinearVelocity.Y < 5
	floor.FilterDescendantsInstances = { char, workspace:FindFirstChild("Mobs"), ledge }
	local feet = root.Position - Vector3.new(0, root.Size.Y / 2 + hum.HipHeight, 0)
	local top = standing and not ground(feet, 0.05) and ground(feet, C.SneakLean)
	if top then
		ledge.CFrame = CFrame.new(root.Position.X, top - 0.5, root.Position.Z)
	end
	ledge.Parent = top and workspace or nil

	if Movement.sneaking and move.Magnitude > 0.01 and standing then
		local ahead = 0.12 -- about one frame of sneaking
		local along, across = Vector3.new(move.X, 0, 0), Vector3.new(0, 0, move.Z)
		if not supported(feet + move * ahead) then
			if along.Magnitude > 0.05 and supported(feet + along.Unit * ahead) then
				me:Move(along, false)
			elseif across.Magnitude > 0.05 and supported(feet + across.Unit * ahead) then
				me:Move(across, false)
			else
				me:Move(Vector3.zero, false)
				root.AssemblyLinearVelocity *= Vector3.new(0, 1, 0)
			end
		end
	end
end

function Movement.start()
	-- right after Roblox's own controls have set where you want to go
	RunService:BindToRenderStep("OneBlockMovement", Enum.RenderPriority.Input.Value + 1, step)
end

return Movement
