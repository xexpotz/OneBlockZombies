-- Gun skins. Each one is a Model in ReplicatedStorage.GunSkins, and the skins menu lists whatever is in there.
-- To add a skin: copy a skin Model, rename it, swap the meshes, and set its attributes:
--   Gun     which gun it is for ("pistol", "rifle", ...)
--   Color   the colour of its sparks and light
--   Glow    how bright its glow map is (2 is normal)
--   Title   optional: the name to show, if it is not the Model's own name
--   Inspect optional: the name of another skin whose moves it borrows (see Client.GunMotion)
-- Keep the part names Body, Slide, Mag and Muzzle. Parts with a Pivot attribute turn around that point.
local Skins = {}

-- Skins are bought with coins (prices: Config.SkinPrices). Set this to true to give everyone every skin.
-- What you own is a player attribute, set by Server.Progress; the server's own copy is the one that counts.
Skins.FREE = false
function Skins.owns(player, name)
	return Skins.FREE or player:GetAttribute("Own_" .. name) == true
end

Skins.Guns = { "pistol", "revolver", "smg", "shotgun", "rifle", "sniper", "lmg", "flamer" }
local folder = game:GetService("ReplicatedStorage"):WaitForChild("GunSkins")

-- the skin's Model, or nil if there is no such skin for this gun
function Skins.model(gun, name)
	local m = type(name) == "string" and name ~= "" and folder:FindFirstChild(name)
	return m and m:GetAttribute("Gun") == gun and m or nil
end

function Skins.title(name)
	local m = folder:FindFirstChild(name)
	return m and m:GetAttribute("Title") or name
end

function Skins.list(gun)
	local names = {}
	for _, m in folder:GetChildren() do
		if m:GetAttribute("Gun") == gun then
			table.insert(names, m.Name)
		end
	end
	table.sort(names)
	return names
end

-- which skin a player has on a gun: a player attribute, so everyone sees it
function Skins.key(gun)
	return "Skin_" .. gun
end
function Skins.on(player, gun)
	local name = player and player:GetAttribute(Skins.key(gun))
	return Skins.model(gun, name) and name or nil
end

return Skins
