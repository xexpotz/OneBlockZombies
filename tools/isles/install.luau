-- Runs in Studio's Edit mode. Builds one island from its data and swaps it into workspace.Islands.
local RS = game:GetService("ReplicatedStorage")
local Look, Set, Items = require(RS.Shared.Look), require(RS.Shared.BlockSet), require(RS.Shared.Config).Items
local M = Enum.Material
local MATS = { s = M.SmoothPlastic, n = M.Neon, w = M.Glass, g = M.Neon, c = M.Metal, cn = M.Neon }
local function cf(v, i) -- position at 1..3 is given apart; turn starts at i
	return v[i] and CFrame.new(0, 0, 0, v[i], v[i + 1], v[i + 2], v[i + 3]) or CFrame.new()
end
return function(id, title)
	local t = {}
	local parts = _G.IsleData[id]:GetChildren()
	table.sort(parts, function(a, b) return tonumber(a.Name) < tonumber(b.Name) end)
	for _, v in parts do table.insert(t, v.Value) end
	local d = game:GetService("HttpService"):JSONDecode(table.concat(t))
	local model, skin = Instance.new("Model"), Instance.new("Folder")
	model.Name, skin.Name = id, "Skin"
	model:SetAttribute("Title", title)
	local n = 0
	local function quiet(p) p.CanCollide, p.CanQuery, p.CanTouch = false, false, false end
	for name, list in d.skin do
		for i = 1, #list, 3 do
			local p = Set.mesh(name)
			local pos = Vector3.new(list[i], list[i + 1], list[i + 2])
			local tuft = p:FindFirstChild("Tuft")
			if tuft then tuft.CFrame = p.CFrame * CFrame.Angles(0, math.noise(pos.X * .37 + .5, pos.Y * .41, pos.Z * .39) * 9, 0); quiet(tuft); tuft.CastShadow = false end
			Look.move(p, CFrame.new(pos)); quiet(p); p.Parent = skin; n += 1
		end
	end
	for _, v in d.scaled do
		local tuft = v[1]:sub(-4) == "Tuft"
		local p = Set.mesh(tuft and v[1]:sub(1, -5) or v[1])
		local size = Vector3.new(v[5], v[6], v[7])
		if tuft then
			local q = p.Tuft; q.Parent = nil; p:Destroy(); p = q
			p.Size *= v[5] / 4
		else
			local k = p:FindFirstChild("Tuft"); if k then k:Destroy() end
			p.Size = size
		end
		p.CFrame = CFrame.new(v[2], v[3], v[4]) * cf(v, 8)
		if tuft or v[1]:find("Leaves") or math.min(size.X, size.Y, size.Z) < .7 then quiet(p); p.CastShadow = not tuft and math.max(size.X, size.Y, size.Z) > 3 else p.CanTouch = false end
		p.Name = "Skin"; p.Parent = skin; n += 1
	end
	local made = {}
	for i, v in d.parts do
		local p = Instance.new("Part")
		local k = v[8]
		if k:sub(1, 1) == "c" then p.Shape = Enum.PartType.Cylinder end
		p.Anchored, p.Size, p.Color, p.Material = true, Vector3.new(v[4], v[5], v[6]), Color3.fromHex(v[7]), MATS[k]
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.CFrame = CFrame.new(v[1], v[2], v[3]) * cf(v, 9)
		if k == "w" then p.Transparency = .35 end
		local lo, hi = math.min(v[4], v[5], v[6]), math.max(v[4], v[5], v[6])
		if k == "w" or lo < .7 or hi < 2 then quiet(p); p.CastShadow = hi > 5 and k ~= "w" else p.CanTouch = false end
		p.Parent = skin; made[i] = p; n += 1
	end
	for _, v in d.solid do
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.Transparency, p.CastShadow = "Ground", true, 1, false
		p.Size, p.Position = Vector3.new(v[4], v[5], v[6]), Vector3.new(v[1], v[2], v[3])
		if v[7] ~= 0 then p:SetAttribute("Solid", true) end
		if v[7] == 2 then quiet(p) end
		p.Parent = model
	end
	for _, v in d.blocks do
		local at = CFrame.new(v[3], v[4], v[5]) * CFrame.Angles(0, math.rad(v[6] or 0), 0)
		local p
		if v[2] == "" or Set.Model[v[1]] == v[2] then p = Look.block(v[1], at) else
			p = Set.mesh(v[2]); Look.move(p, at)
		end
		p.Name = v[1]; p:SetAttribute("Block", v[1]); p.Parent = model; n += 1
	end
	if d.chest and d.chest[1] then
		local c = Look.block("chest", CFrame.new(d.chest[1], d.chest[2], d.chest[3]) * CFrame.Angles(0, math.rad(d.chest[4] or 0), 0))
		c:SetAttribute("Solid", true); c:SetAttribute("Use", "loot"); c.Name = "LootChest"; c.Parent = model
	end
	for use, i in d.use or {} do
		local p = made[i + 1]; p:SetAttribute("Use", use); p.CanCollide, p.CanQuery = true, true; p.Parent = model
	end
	if d.gate and d.gate.box then
		local b = d.gate.box
		local g = Instance.new("Part")
		g.Name, g.Anchored, g.Transparency = "Gate", true, 1
		g.Size, g.Position = Vector3.new(b[4], b[5], b[6]), Vector3.new(b[1], b[2], b[3])
		g:SetAttribute("Solid", true); g:SetAttribute("Use", "gate")
		for _, i in d.gate.parts do quiet(made[i + 1]); made[i + 1].Parent = g end
		g.Parent = model
	end
	local spots = Instance.new("Part")
	spots.Name, spots.Anchored, spots.Transparency, spots.Size, spots.Position = "Lights", true, 1, Vector3.one, Vector3.new(d.x * 4, 100, d.z * 4)
	quiet(spots); spots.CastShadow = false
	for _, v in d.lights do
		local a = Instance.new("Attachment"); a.Position = Vector3.new(v[1], v[2], v[3]) - spots.Position
		local l = Instance.new("PointLight"); l.Color, l.Range, l.Brightness = Color3.fromHex(v[4]), v[5], v[6]
		l.Parent = a; a.Parent = spots
	end
	spots.Parent = skin
	skin.Parent = model
	return model, n, #d.solid
end
