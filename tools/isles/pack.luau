-- Packs assets/islands/install/*.json into one model of StringValues: lune run tools/isles/pack <out.rbxm>
local fs, roblox, process = require("@lune/fs"), require("@lune/roblox"), require("@lune/process")
local root = roblox.Instance.new("Model")
root.Name = "OBZIsleData"
for _, f in fs.readDir("assets/islands/install") do
	if f:sub(-5) == ".json" then
		local text, holder = fs.readFile("assets/islands/install/" .. f), roblox.Instance.new("Folder")
		holder.Name = f:sub(1, -6)
		for i = 1, math.ceil(#text / 60000) do
			local v = roblox.Instance.new("StringValue")
			v.Name, v.Value = tostring(i), text:sub((i - 1) * 60000 + 1, i * 60000)
			v.Parent = holder
		end
		holder.Parent = root
	end
end
fs.writeFile(process.args[1], roblox.serializeModel({ root }))
print("packed", #root:GetChildren(), "islands")
