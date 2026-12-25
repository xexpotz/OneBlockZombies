-- The chipped stone look: panels, slots and icons cut from our own pixel art.
local Stone = {}

local STONE, DARK = "rbxassetid://79420097370159", "rbxassetid://133148680086628"
local BEVEL, INSET = "rbxassetid://133361071161728", "rbxassetid://101237629148223"
local ICONS = "rbxassetid://88462595722978"
local SHEET = { "kits", "heroes", "index", "trophy", "moon", "skull", "swarm", "heart", "hunger", "dusk", "lock", "star", "person", "tick", "door" }

local function image(class, parent, id, pos, size)
	local o = Instance.new(class)
	o.BackgroundTransparency, o.BorderSizePixel = 1, 0
	o.Position, o.Size = pos, size
	o.Image, o.ResampleMode = id, Enum.ResamplerMode.Pixelated
	o.Parent = parent
	return o
end
local function slice(o, rect, scale)
	o.ScaleType, o.SliceCenter, o.SliceScale = Enum.ScaleType.Slice, rect, scale
	return o
end

-- a slab of light stone: class is "ImageLabel" or "ImageButton"
function Stone.stone(class, parent, pos, size)
	return slice(image(class, parent, STONE, pos, size), Rect.new(24, 24, 48, 48), 1)
end
function Stone.dark(parent, pos, size)
	return slice(image("ImageLabel", parent, DARK, pos, size), Rect.new(24, 24, 48, 48), 1)
end

-- light and dark edges laid over any coloured box: raised, or sunk in
local whole = UDim2.fromScale(1, 1)
function Stone.bevel(parent)
	return slice(image("ImageLabel", parent, BEVEL, UDim2.new(), whole), Rect.new(5, 5, 11, 11), 2)
end
function Stone.inset(parent)
	return slice(image("ImageLabel", parent, INSET, UDim2.new(), whole), Rect.new(5, 5, 11, 11), 2)
end

-- a gold coin, drawn pixel by pixel: o outline, g gold, l light, d dark
local COIN = { "...oooooo...", ".oolllllgoo.", ".olggggggdo.", "olggglldggdo", "olgglgggdgdo", "olgglgggggdo", "olgglgggggdo", "olgglgggdgdo", "olggglldggdo", ".olggggggdo.", ".oogdddddoo.", "...oooooo..." }
local INKS = { o = Color3.fromHex("4a2c0a"), g = Color3.fromHex("ffc145"), l = Color3.fromHex("fff0a8"), d = Color3.fromHex("c07a1a") }
function Stone.coin(parent, pos, size)
	local f = Instance.new("Frame")
	f.Name, f.BackgroundTransparency, f.Position, f.Size = "Coin", 1, pos, size
	for y, row in COIN do
		local x = 1
		while x <= #row do
			local ink, from = string.sub(row, x, x), x
			while string.sub(row, x, x) == ink and x <= #row do
				x += 1
			end
			if INKS[ink] then
				local p = Instance.new("Frame")
				p.BorderSizePixel, p.BackgroundColor3 = 0, INKS[ink]
				p.Position, p.Size = UDim2.fromScale((from - 1) / 12, (y - 1) / 12), UDim2.fromScale((x - from) / 12 + 0.004, 1 / 12 + 0.004)
				p.Parent = f
			end
		end
	end
	f.Parent = parent
	return f
end

function Stone.icon(parent, name, pos, size)
	local i = table.find(SHEET, name) - 1
	local o = image("ImageLabel", parent, ICONS, pos, size)
	o.ImageRectOffset = Vector2.new(i % 4 * 34 + 1, i // 4 * 34 + 1)
	o.ImageRectSize = Vector2.new(32, 32)
	return o
end

return Stone
