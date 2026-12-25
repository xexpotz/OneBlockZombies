-- Hero looks: a skinned model worn over the player's own avatar. Looks only, no abilities in here.
-- The models are in ReplicatedStorage.HeroModels. Each stands on y = 0, facing -Z, with "Centre" 3 studs up.
local CollectionService = game:GetService("CollectionService")
local Models = game:GetService("ReplicatedStorage"):WaitForChild("HeroModels")

local M = {}
M.list = {
	{ id = "Gojo", name = "SATORU GOJO" },
	{ id = "Sukuna", name = "SUKUNA" },
	{ id = "Yuta", name = "YUTA" },
	{ id = "Toji", name = "TOJI" },
	{ id = "Megumi", name = "MEGUMI" },
}
M.looks = {} -- the ones that are only a look
for _, h in M.list do
	M.looks[h.id] = h.id ~= "Gojo" or nil
end

local BODY, TAG, STAND = "HeroSkin", "HeroSkin", 3
-- parents first; the third name is the same limb on an R6 avatar
local BONES = {
	{ "LowerTorso", nil, "Torso" },
	{ "UpperTorso", "LowerTorso", "Torso" },
	{ "Head", "UpperTorso", "Head" },
}
for _, side in { "Left", "Right" } do
	for _, b in {
		{ "UpperArm", "UpperTorso", "Arm" },
		{ "LowerArm", side .. "UpperArm", "Arm" },
		{ "Hand", side .. "LowerArm", "Arm" },
		{ "UpperLeg", "LowerTorso", "Leg" },
		{ "LowerLeg", side .. "UpperLeg", "Leg" },
		{ "Foot", side .. "LowerLeg", "Leg" },
	} do
		table.insert(BONES, { side .. b[1], b[2], side .. " " .. b[3] })
	end
end
local LIMB = { Torso = true, HumanoidRootPart = false }
for _, b in BONES do
	LIMB[b[1]], LIMB[b[3]] = true, true
end

------------------------------------------------------------------ server: putting one on

local worn = setmetatable({}, { __mode = "k" }) -- [character] = { model, connection, saved }

local function hide(char, saved, o)
	local part = o:IsA("Decal") and o.Parent or o
	if saved[o] ~= nil or not (part and part:IsA("BasePart")) then
		return
	end
	local hat = part:FindFirstAncestorWhichIsA("Accoutrement")
	if part.Parent == char and LIMB[part.Name] or hat and hat.Parent == char then
		saved[o] = o.Transparency
		o.Transparency = 1
	end
end

-- How tall an avatar stands (feet to the top of its head), and how far its feet are below its root.
function M.height(char)
	local root, hum = char.HumanoidRootPart, char:FindFirstChildOfClass("Humanoid")
	local head = char:FindFirstChild("Head")
	if hum.RigType ~= Enum.HumanoidRigType.R15 or not head then
		return 5, STAND
	end
	local feet = hum.HipHeight + root.Size.Y / 2
	local up, below = 0, {} -- from the joints, so a jump or a wave right now does not matter
	for _, j in char:GetDescendants() do
		if (j:IsA("Motor6D") or j:IsA("AnimationConstraint")) and j.Part1 and j.Part1.Parent == char then
			below[j.Part1.Name] = j
		end
	end
	for _, name in { "LowerTorso", "UpperTorso", "Head" } do
		local j = below[name]
		if not j then
			return feet * 1.55, feet
		end
		up += (j.C0 * j.C1:Inverse()).Position.Y
	end
	return feet + up + head.Size.Y / 2, feet
end

function M.take(char)
	local w = worn[char]
	worn[char] = nil
	if w then
		w.connection:Disconnect()
		w.model:Destroy()
		for o, t in w.saved do
			o.Transparency = t
		end
	end
end

function M.wear(char, id)
	M.take(char)
	local source = id and Models:FindFirstChild(id)
	local root, hum = char:FindFirstChild("HumanoidRootPart"), char:FindFirstChildOfClass("Humanoid")
	if not source or not root or not hum then
		return
	end
	local model = source:Clone()
	model.Name = BODY
	-- as tall as the avatar it covers, with its feet where the avatar's are
	local tall, feet = M.height(char)
	local size = math.clamp(tall / (source:GetAttribute("Tall") or 5.35), 0.4, 3)
	model:ScaleTo(model:GetScale() * size)
	-- in place before it is joined: a part that is still far away would drag the player to it
	model:PivotTo(root.CFrame * CFrame.new(0, STAND * size - feet, 0))
	model.PrimaryPart:Destroy()
	-- the meshes hang on RootPart by the importer's Motor6D. They only bend with its bones through that joint.
	local weld = Instance.new("Weld")
	weld.Part0, weld.Part1 = root, model.RootPart
	weld.C0 = root.CFrame:ToObjectSpace(model.RootPart.CFrame)
	weld.Parent = model.RootPart
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Massless, p.Anchored = true, false
		end
	end
	local saved = {}
	for _, o in char:GetDescendants() do
		hide(char, saved, o)
	end
	worn[char] = {
		model = model,
		saved = saved,
		connection = char.DescendantAdded:Connect(function(o) -- hats can load late
			hide(char, saved, o)
		end),
	}
	CollectionService:AddTag(model, TAG)
	model.Parent = char
end

------------------------------------------------------------------ client: moving the bones

local function rest(rootPart)
	local list = {}
	for _, b in BONES do
		local bone = rootPart:FindFirstChild(b[1], true)
		if not bone then
			return nil -- still streaming in
		end
		local before = b[2] and list[b[2]].rest or CFrame.identity
		list[b[1]] = { bone = bone, own = bone.CFrame.Rotation, rest = before * bone.CFrame.Rotation }
	end
	return list
end

local function apply(list, turns, hips)
	local now = {}
	for _, b in BONES do
		local item = list[b[1]]
		local before = (b[2] and now[b[2]] or CFrame.identity) * item.own
		local want = (turns[b[1]] or CFrame.identity) * item.rest
		local shift = b[2] and Vector3.zero or before:Inverse() * hips
		item.bone.Transform = CFrame.new(shift) * (before:Inverse() * want)
		now[b[1]] = want
	end
end

local function jointsOf(char)
	local found = {}
	for _, j in char:GetDescendants() do
		if j:IsA("Motor6D") or j:IsA("AnimationConstraint") then
			local a, b = j.Part0, j.Part1
			if a and b and a.Parent == char and b.Parent == char and LIMB[b.Name] then
				found[b.Name] = j
			end
		end
	end
	return found
end

local known = setmetatable({}, { __mode = "k" }) -- [model] = { bones, joints, read }
local reach = setmetatable({}, { __mode = "k" }) -- [character] = { from, to }: arm held out for an ability

-- What the player holds hangs on the hidden avatar's hand. This moves it into the hero's hand.
local function carry(char, rootPart)
	local item = char:FindFirstChild("HeldItem")
	local hand = item and rootPart and rootPart:FindFirstChild("RightHand", true)
	for _, w in item and item:GetDescendants() or {} do
		local grip = w:IsA("Weld") and w.Part0
		if grip and grip.Parent == char then
			local own = w:GetAttribute("Own") or w.C0
			w:SetAttribute("Own", own)
			local want = own
			if hand then
				local palm = hand.TransformedWorldCFrame * Vector3.new(0, 0.3, 0)
				want = CFrame.new(grip.CFrame:PointToObjectSpace(palm)) * own
			end
			if (want.Position - w.C0.Position).Magnitude > 0.01 then
				w.C0 = want
			end
		end
	end
end

function M.reach(char, seconds)
	reach[char] = { os.clock(), os.clock() + seconds }
end

-- Bends a standing figure for good: turns as in drive, hips moves its middle.
function M.pose(model, turns, hips)
	local list = rest(model.RootPart)
	local all = {}
	for _, b in BONES do
		all[b[1]] = turns[b[1]] or b[2] and all[b[2]] or CFrame.identity
	end
	apply(list, all, hips or Vector3.zero)
	for _, item in list do
		item.bone.CFrame *= item.bone.Transform
		item.bone.Transform = CFrame.identity
	end
end

-- The figures around the shop breathe and look about.
local function idle(clock)
	for i, model in CollectionService:GetTagged("HeroIdle") do
		local k = known[model]
		if not k then
			local rootPart = model:FindFirstChild("RootPart")
			local chest = rootPart and rootPart:FindFirstChild("UpperTorso", true)
			local head = chest and chest:FindFirstChild("Head")
			if not head then
				continue
			end
			k = { chest = chest, head = head, seed = i * 17.3 }
			known[model] = k
		end
		local t = clock + k.seed
		local look = math.clamp(math.noise(t * 0.16, k.seed) * 1.7, -0.6, 0.6)
		k.chest.Transform = CFrame.Angles(math.sin(t * 1.5) * 0.018, 0, math.sin(t * 0.6) * 0.012)
		k.head.Transform = CFrame.Angles(math.sin(t * 0.7) * 0.05, look, 0)
	end
end

function M.drive()
	local clock = os.clock()
	idle(clock)
	for _, model in CollectionService:GetTagged(TAG) do
		local char, rootPart = model.Parent, model:FindFirstChild("RootPart")
		if not rootPart or not char or not char:IsDescendantOf(workspace) then
			continue
		end
		local k = known[model]
		if not k or clock - k.read > 5 then
			local bones = k and k.bones or rest(rootPart)
			if not bones then
				continue
			end
			if not k then
				model.AncestryChanged:Once(function() -- taken off: back to the avatar's own hand
					carry(char)
				end)
			end
			k = { bones = bones, joints = jointsOf(char), read = clock }
			known[model] = k
		end
		local turns, hips = {}, Vector3.zero
		local r6 = k.joints.Torso ~= nil
		for _, b in BONES do
			local j = k.joints[r6 and b[3] or b[1]]
			local from = turns[r6 and (b[3] ~= "Torso" and "UpperTorso" or "") or b[2] or ""] or CFrame.identity
			turns[b[1]] = j and from * j.C0.Rotation * j.Transform.Rotation * j.C1.Rotation:Inverse() or from
			if j and not b[2] then
				hips = j.C0.Rotation * j.Transform.Position
			end
		end
		local r = reach[char]
		if r and clock < r[2] then
			local much = math.clamp(math.min(clock - r[1], r[2] - clock) / 0.12, 0, 1)
			local out = turns.UpperTorso * CFrame.Angles(math.rad(88), 0, 0)
			for _, n in { "LeftUpperArm", "LeftLowerArm", "LeftHand" } do -- the right one holds the gun
				turns[n] = turns[n]:Lerp(out, much)
			end
		end
		apply(k.bones, turns, hips)
		carry(char, rootPart)
	end
end

------------------------------------------------------------------ a standing figure, feet on y = 0

function M.figure(id)
	local model = Models:WaitForChild(id):Clone()
	model.PrimaryPart:Destroy()
	model.Name = id
	return model
end

return M
