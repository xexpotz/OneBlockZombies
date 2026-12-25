-- Run in Studio (Edit) after inserting the five uploaded models into Workspace: cleans, sizes and stores each one
-- in ReplicatedStorage.HeroModels. Asset ids: Gojo 75833851307272, Sukuna 100116363058406, Yuta 88957081511479,
-- Toji 101994275395833, Megumi 103585340821955 (second version, with the new hands).
-- The importer makes them 100 times too big, so a raw one must never stay in Workspace.
local out = {}
local target = game:GetService("ReplicatedStorage"):FindFirstChild("HeroModels")
for _, id in { "Gojo", "Sukuna", "Yuta", "Toji", "Megumi" } do
	local m = workspace:FindFirstChild(id)
	if not m then
		table.insert(out, id .. " is not in Workspace")
		continue
	end
	for _, d in m:GetDescendants() do
		if d:IsA("PackageLink") or d:IsA("AnimationController") or d.Name == "InitialPoses" then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	local body = m:FindFirstChild(id .. "_Body")
	local tall = body.Size.Y > 100
	if tall then
		m:ScaleTo(m:GetScale() * 0.01)
	end
	local low, high = math.huge, -math.huge
	for _, d in m:GetDescendants() do
		if d:IsA("MeshPart") then
			low = math.min(low, d.Position.Y - d.Size.Y / 2)
			high = math.max(high, d.Position.Y + d.Size.Y / 2)
		end
	end
	local bones = m:FindFirstChild("RootPart")
	bones.Transparency = 1
	local hip = bones:FindFirstChild("LowerTorso", true).WorldPosition
	local ref = m:FindFirstChild("HumanoidRootPart") or Instance.new("Part")
	ref.Name = "HumanoidRootPart"
	ref.Size = Vector3.new(2, 2, 1)
	ref.Transparency = 1
	ref.Anchored = true
	ref.CanCollide = false
	ref.CFrame = CFrame.new(hip.X, low + 3, hip.Z)
	ref.Parent = m
	m.PrimaryPart = ref
	m:SetAttribute("BindPose", "I")
	m:SetAttribute("Approved", true)
	m:PivotTo(CFrame.new(0, 3, 0))
	m.Parent = target
	table.insert(out, string.format("%s height %.2f resized %s", id, high - low, tostring(tall)))
end
game:GetService("ChangeHistoryService"):SetWaypoint("Skins set up")
return table.concat(out, "\n")
