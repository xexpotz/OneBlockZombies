-- Draws the items lying in the world: they pop out of the block, spin and bob, and fly to whoever takes them.
-- They are pictures only, never solid.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Look = require(Shared:WaitForChild("Look"))
local C = require(Shared:WaitForChild("Config"))

local Drops = {}
local live = {} -- [part] = { model, from, at, born, turn }
local POP, FLY = 0.4, 0.15 -- seconds to pop out, and to fly to you

local function watch(part)
	local id = part:GetAttribute("Id")
	if not id or not C.Items[id] then
		return
	end
	local gun = C.Items[id].kind == "gun"
	local model = Look.item(id, gun and 0.45 or Look.flat(id) and 0.5 or 0.5)
	model.Name = "Drop_" .. id
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		end
	end
	live[part] = {
		model = model,
		from = part:GetAttribute("From") or part.Position,
		at = part.Position,
		born = os.clock(),
		turn = math.random() * 6.28,
	}
	model:PivotTo(CFrame.new(live[part].from))
	model.Parent = workspace:FindFirstChild("Effects") or workspace
end

local function drop(part)
	local d = live[part]
	if d then
		live[part] = nil
		d.model:Destroy()
	end
end

function Drops.step(dt)
	local now = os.clock()
	for part, d in live do
		local age = now - d.born
		d.at = d.at:Lerp(part.Position, math.min(dt * 10, 1))
		local t = math.min(age / POP, 1)
		local at = d.from:Lerp(d.at, t) + Vector3.new(0, math.sin(t * math.pi) * 0.7 + math.sin(age * 2.5) * 0.12, 0)
		local taker = part:GetAttribute("Taker")
		if taker then
			d.taken = d.taken or now
			local who = Players:GetPlayerByUserId(taker)
			local root = who and who.Character and who.Character:FindFirstChild("HumanoidRootPart")
			local fly = (now - d.taken) / FLY
			if fly >= 1 or not root then
				drop(part)
				continue
			end
			at = at:Lerp(root.Position - Vector3.new(0, 0.8, 0), fly)
		end
		d.model:PivotTo(CFrame.new(at) * CFrame.Angles(0, d.turn + age * 1.6, 0))
	end
end

function Drops.start()
	local folder = workspace:WaitForChild("Drops")
	folder.ChildAdded:Connect(watch)
	folder.ChildRemoved:Connect(drop)
	for _, part in folder:GetChildren() do
		watch(part)
	end
end

return Drops
