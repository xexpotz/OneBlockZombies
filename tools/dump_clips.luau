-- Samples every clip so Blender can draw them on the real rigs.
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Clips = require("../src/client/Clips")
local out = {}
for fam, set in Clips.families do
	out[fam] = {}
	for name, c in set do
		local frames = {}
		for i = 0, 4 do
			local t = if c.loop then i / 5 else i / 4 * 0.98 + 0.01
			local f = {}
			for bone, keys in c.tracks do
				f[bone] = table.clone(Clips.sample(keys, t, c.loop, {}))
			end
			frames[i + 1] = f
		end
		out[fam][name] = { loop = c.loop, len = c.len, frames = frames }
	end
end
fs.writeFile("assets/build/clips.json", serde.encode("json", out))
