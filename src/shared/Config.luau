-- Every number you might want to tune lives here.
local C = {}

C.Admins = { 443104088 } -- user ids that get the admin panel (Lemonwater2016). The server checks this list

C.Block = 4 -- studs per block
C.BaseY = 100 -- height of block layer 0
C.Reach = 18 -- studs from your eyes: 4.5 blocks, like Minecraft
C.Walk = 17.27 -- studs per second: 4.317 blocks
C.Sprint = 1.3 -- times the walking speed
C.Sneak = 0.3
C.SneakLean = 1.2 -- studs past an edge you can stand: 0.3 blocks, like Minecraft
C.JumpHeight = 5 -- 1.25 blocks: up one, never two
C.SprintFood = 30 -- too hungry to sprint below this
C.SprintHunger = 0.1 -- extra hunger per second while sprinting
C.DigTick = 0.1 -- how often a digging player reports to the server
C.DigGap = 0.35 -- longest silence between two reports that still counts as digging
C.Undo = 1 -- seconds before a break or block the server never confirmed is undone
C.FirstDay = 80 -- the first night comes early
C.DayTime = 180
C.NightTime = 180
C.Lives = 3
C.SlotCount = 36 -- 1-9 hotbar, 10-36 bag
C.ChestSlots = 27
C.MaxZombies = 26
C.HungerPerSecond = 0.14
-- Nights come in groups. The next group climbs up "breather" seconds after the last one is dead (from
-- the "overlap" night on: while one is still up), or after "longest" seconds if you are slow. Clear them all and the sun
-- comes up early.
C.Wave = { base = 10, perNight = 4, perPlayer = 8, cap = 90, breather = 5, longest = 26, overlap = 3, dawn = 5 }
C.AmmoDrop = { chance = 0.75, low = 6, high = 12 } -- from each curse, so a gun can keep up with the groups
-- What a host may add to a run at the lobby gates.
C.Modifiers = {
	{ id = "swarm", name = "SWARM", text = "HALF AGAIN AS MANY CURSES" },
	{ id = "onelife", name = "ONE LIFE", text = "ONE LIFE A DAY, NOT THREE" },
	{ id = "starving", name = "STARVING", text = "HUNGER DROPS TWICE AS FAST" },
	{ id = "shortdays", name = "SHORT DAYS", text = "NIGHT COMES MUCH SOONER" },
}
C.GojoNight = 0 -- Free test access. Restore 3 to reinstate the Night 3 requirement.
-- Coins: kept between runs, spent in the skin shop. A run that ends in night 5 pays about 450.
C.Coins = {
	night = 25, -- for every night you live through...
	perNight = 15, -- ...plus this for each night so far
	kill = 1,
	boss = 100, -- to everyone in the run
	king = 250, -- Dagon
	blocks = 5, -- one coin for every this many home blocks
}
C.SkinPrices = {
	Hornet = 5000,
	Emberskull = 7500,
	Dragonblade = 10000,
	Watcher = 15000,
	Nightorb = 20000,
	Skylance = 30000,
	Drakefire = 40000,
	Hellstring = 60000,
	-- the second set
	Snowkeeper = 6000,
	Abductor = 12000,
	Riftclaw = 18000,
	Gravehand = 8000,
	Sunclaw = 16000,
	Wishfire = 25000,
	Splatter = 6500,
	Duskwing = 14000,
	Voidbloom = 22000,
	Hexwood = 12500,
	Heartstoker = 25000,
	Requiem = 35000,
	Girder = 17500,
	Ciphercube = 27500,
	JadeCourt = 37500,
	Stormtalon = 27500,
	Sunbow = 40000,
	Voltstag = 50000,
	Bonesaw = 30000,
	Rotlantern = 37500,
	Dynamo = 45000,
	Hexcat = 35000,
	Hellforge = 45000,
	Onifire = 55000,
}
-- Lasting reward: what you start every run with, by the best night you ever survived. They add up.
C.StarterKits = {
	{ night = 1, items = { { "torch", 4 }, { "bread", 2 } } },
	{ night = 3, items = { { "woodpick", 1 }, { "bandage", 1 } } },
	{ night = 5, items = { { "ammo", 30 }, { "steak", 2 } } },
	{ night = 10, items = { { "leathervest", 1 }, { "bandage", 2 } } },
}
C.AimHelp = 6 -- degrees a touch or gamepad shot may bend toward an enemy
C.VoidY = 10
-- items that popped out of a block
C.DropWait = 0.5 -- seconds before you can pick one up
C.DropReach = 5 -- studs
C.DropLife = 300 -- seconds before it is gone
-- what climbs out of your block when it breaks, as a chance per break
C.BlockAnimal = 0.06
C.BlockCurse = 0.04 -- from the second stage on
C.TorchSafeCells = 2 -- zombies never rise this close to a torch

-- Home blocks: one per player, side by side.
C.Homes = { { 0, 0 }, { 3, 0 }, { 0, 3 }, { 3, 3 }, { -3, 0 }, { -3, 3 }, { 0, -3 }, { 3, -3 } }

-- Shared mining progress.
C.Phases = {
	{ name = "THE MEADOW", goal = 30 },
	{ name = "THE STONEWORKS", goal = 80 },
	{ name = "THE DEEP VEIN", goal = 160 },
	{ name = "THE ROTTEN CORE", goal = 270 },
	{ name = "THE COLD SHELF", goal = 400 },
	{ name = "THE EMBER PIT", goal = 560 },
	{ name = "THE GLASS CAVES", goal = 750 },
	{ name = "THE IRON HULL", goal = 1000 },
	{ name = "THE LAST LIGHT", goal = 1300 },
}

-- What each phase of the block can turn into: { id, weight }
C.Loot = {
	{ { "dirt", 34 }, { "log", 36 }, { "grass", 14 }, { "crate", 10 }, { "stone", 6 }, { "vault", 3 } },
	{
		{ "stone", 40 },
		{ "log", 18 },
		{ "dirt", 12 },
		{ "coalore", 14 },
		{ "ironore", 7 },
		{ "crate", 9 },
		{ "vault", 3 },
	},
	{
		{ "stone", 34 },
		{ "coalore", 16 },
		{ "ironore", 18 },
		{ "log", 14 },
		{ "emeraldore", 7 },
		{ "crate", 11 },
		{ "vault", 3 },
	},
	{
		{ "rot", 28 },
		{ "stone", 20 },
		{ "ironore", 20 },
		{ "emeraldore", 12 },
		{ "log", 8 },
		{ "crate", 12 },
		{ "vault", 3 },
	},
	{
		{ "ice", 36 },
		{ "stone", 16 },
		{ "ironore", 18 },
		{ "log", 12 },
		{ "coalore", 8 },
		{ "crate", 10 },
		{ "vault", 3 },
	},
	{
		{ "cinder", 36 },
		{ "emberore", 18 },
		{ "ironore", 18 },
		{ "log", 10 },
		{ "emeraldore", 8 },
		{ "crate", 10 },
		{ "vault", 3 },
	},
	{
		{ "crystal", 20 },
		{ "stone", 24 },
		{ "ice", 14 },
		{ "ironore", 20 },
		{ "log", 10 },
		{ "crate", 12 },
		{ "vault", 4 },
	},
	{
		{ "plate", 32 },
		{ "ironore", 22 },
		{ "emberore", 16 },
		{ "log", 10 },
		{ "crystal", 8 },
		{ "crate", 12 },
		{ "vault", 4 },
	},
	{
		{ "plate", 20 },
		{ "crystal", 20 },
		{ "cinder", 16 },
		{ "emberore", 14 },
		{ "rot", 10 },
		{ "log", 8 },
		{ "crate", 12 },
		{ "vault", 5 },
	},
}
-- Every new block starts the same way, so nobody has bad luck in the first minute.
C.Opening = { "dirt", "dirt", "log", "dirt", "log", "log", "vault", "dirt", "log", "dirt", "log", "log" }

-- Supply crates: { id, amount, weight }. { id, amount, weight, first phase }.
C.Crate = {
	{ "torch", 4, 22 },
	{ "bread", 2, 20 },
	{ "ammo", 18, 22 },
	{ "bandage", 1, 14 },
	{ "planks", 8, 12 },
	{ "iron", 2, 8, 2 },
	{ "emerald", 3, 8, 3 },
	{ "steak", 2, 8, 4 },
}

-- Scrap Vaults: a safe in your block that spins the gun drum.
C.SpinTime = 4.4 -- seconds until the gun is yours
C.SpinCost = 15 -- emeralds for a spin at the Skydock
C.VaultPity = 24 -- never more than this many blocks without a vault
C.Drum = { "pistol", "rifle", "revolver", "lmg", "smg", "shotgun", "sniper", "flamer" } -- order around the drum
C.Rarities = {
	{ id = "common", name = "COMMON", color = "b9c0c4" },
	{ id = "uncommon", name = "UNCOMMON", color = "6fce7a" },
	{ id = "rare", name = "RARE", color = "4fa8e8" },
	{ id = "epic", name = "EPIC", color = "e2714f" },
	{ id = "legendary", name = "LEGENDARY", color = "ffc145" },
}
-- Chance in percent for each rarity, one row per phase. Every row adds up to 100.
C.GunOdds = {
	{ 40, 42, 16, 2, 0 },
	{ 28, 44, 23, 5, 0 },
	{ 20, 40, 31, 8, 1 },
	{ 14, 35, 37, 12, 2 },
	{ 10, 30, 40, 17, 3 },
	{ 7, 25, 41, 22, 5 },
	{ 5, 20, 40, 28, 7 },
	{ 3, 15, 38, 34, 10 },
	{ 0, 10, 36, 40, 14 },
}

-- The supply airship: seconds after it is called.
C.Airship = { arrive = 9, land = 14, leave = 16, gone = 27, stay = 120 }

C.Items = {
	-- blocks: tool = what digs them fast; tier = the pickaxe they need, or they drop nothing; hard = Minecraft hardness, which sets how long you dig; hp = what monsters must chew through
	dirt = { name = "Dirt", kind = "block", tool = "shovel", hard = 0.5, hp = 6 },
	grass = { name = "Grass", kind = "block", tool = "shovel", hard = 0.6, hp = 6 },
	log = { name = "Log", kind = "block", tool = "axe", hard = 2, hp = 9 },
	leaves = { name = "Leaves", kind = "block", hard = 0.2, hp = 1 },
	planks = { name = "Planks", kind = "block", tool = "axe", hard = 2, hp = 6 },
	stone = { name = "Cobblestone", kind = "block", tool = "pick", hard = 2, hp = 20, tier = 1 },
	coalore = { name = "Coal Ore", kind = "block", tool = "pick", hard = 3, hp = 22, tier = 1, drop = "coal", amount = 2 },
	ironore = { name = "Iron Ore", kind = "block", tool = "pick", hard = 3, hp = 30, tier = 2 },
	emeraldore = { name = "Emerald Ore", kind = "block", tool = "pick", hard = 3, hp = 34, tier = 2, drop = "emerald", amount = 3 },
	rot = { name = "Rotten Block", kind = "block", tool = "shovel", hard = 3, hp = 24 },
	crate = { name = "Supply Crate", kind = "block", tool = "axe", hard = 1, hp = 6 },
	vault = { name = "Scrap Vault", kind = "block", tool = "pick", hard = 1.2, hp = 8 },
	ice = { name = "Ice", kind = "block", tool = "pick", hard = 1.5, hp = 18, tier = 1 },
	cinder = { name = "Cinder Rock", kind = "block", tool = "pick", hard = 3, hp = 30, tier = 2 },
	emberore = { name = "Ember Ore", kind = "block", tool = "pick", hard = 3, hp = 34, tier = 2, drop = "coal", amount = 4 },
	crystal = { name = "Crystal", kind = "block", tool = "pick", hard = 3, hp = 36, tier = 2, drop = "emerald", amount = 4 },
	plate = { name = "Hull Plate", kind = "block", tool = "pick", hard = 5, hp = 44, tier = 3 },
	torch = { name = "Torch", kind = "block", hard = 0.03, hp = 1, thin = true },
	table = { name = "Crafting Table", kind = "block", tool = "axe", hard = 2.5, hp = 5 },
	furnace = { name = "Furnace", kind = "block", tool = "pick", hard = 3.5, hp = 9 },
	chest = { name = "Chest", kind = "block", tool = "axe", hard = 2.5, hp = 5 },
	-- island-only blocks
	mushcap = { name = "Mushroom Cap", kind = "block", tool = "axe", hard = 0.5, hp = 5 },
	cryptbricks = { name = "Crypt Bricks", kind = "block", tool = "pick", hard = 2, hp = 24, tier = 1 },
	prop = { name = "Decoration", kind = "block", hard = 0.8, hp = 5, nodrop = true },
	lamp = { name = "Glow Lamp", kind = "block", tool = "pick", hard = 0.3, hp = 4 },
	-- materials
	stick = { name = "Stick", kind = "mat" },
	coal = { name = "Coal", kind = "mat" },
	iron = { name = "Iron Bar", kind = "mat" },
	emerald = { name = "Emerald", kind = "mat" },
	leather = { name = "Leather", kind = "mat" },
	ammo = { name = "Ammo", kind = "mat", stack = 240 },
	key = { name = "Crypt Key", kind = "mat", stack = 1 },
	-- food and healing
	bread = { name = "Bread", kind = "food", food = 35 },
	meat = { name = "Raw Meat", kind = "food", food = 12 },
	steak = { name = "Cooked Meat", kind = "food", food = 55 },
	bandage = { name = "Bandage", kind = "heal", heal = 50 },
	-- tools
	woodpick = { name = "Wood Pickaxe", kind = "tool", use = "pick", dig = 2, tier = 1, dmg = 14, stack = 1 },
	stonepick = { name = "Stone Pickaxe", kind = "tool", use = "pick", dig = 4, tier = 2, dmg = 18, stack = 1 },
	ironpick = { name = "Iron Pickaxe", kind = "tool", use = "pick", dig = 6, tier = 3, dmg = 22, stack = 1 },
	hullpick = { name = "Hull Pickaxe", kind = "tool", use = "pick", dig = 8, tier = 4, dmg = 28, stack = 1 },
	-- axes for wood, shovels for dirt
	woodaxe = { name = "Wood Axe", kind = "tool", use = "axe", dig = 2, tier = 1, dmg = 18, stack = 1 },
	stoneaxe = { name = "Stone Axe", kind = "tool", use = "axe", dig = 4, tier = 2, dmg = 26, stack = 1 },
	ironaxe = { name = "Iron Axe", kind = "tool", use = "axe", dig = 6, tier = 3, dmg = 38, stack = 1 },
	hullaxe = { name = "Hull Axe", kind = "tool", use = "axe", dig = 8, tier = 4, dmg = 46, stack = 1 },
	woodshovel = { name = "Wood Shovel", kind = "tool", use = "shovel", dig = 2, tier = 1, dmg = 11, stack = 1 },
	stoneshovel = { name = "Stone Shovel", kind = "tool", use = "shovel", dig = 4, tier = 2, dmg = 14, stack = 1 },
	ironshovel = { name = "Iron Shovel", kind = "tool", use = "shovel", dig = 6, tier = 3, dmg = 17, stack = 1 },
	hullshovel = { name = "Hull Shovel", kind = "tool", use = "shovel", dig = 8, tier = 4, dmg = 20, stack = 1 },
	woodsword = { name = "Wood Sword", kind = "tool", dig = 1, tier = 0, dmg = 26, stack = 1 },
	stonesword = { name = "Stone Sword", kind = "tool", dig = 1, tier = 0, dmg = 36, stack = 1 },
	ironsword = { name = "Iron Sword", kind = "tool", dig = 1, tier = 0, dmg = 52, stack = 1 },
	-- guns. eye = height of the sights, fore = where the left hand holds, zoom = view angle when aiming, kick = degrees
	pistol = {
		name = "Warden 9",
		rarity = 1,
		eye = 0.92,
		fore = 0.05,
		kick = 0.7,
		kind = "gun",
		dmg = 20,
		rate = 0.26,
		clip = 12,
		reload = 1.2,
		range = 180,
		stack = 1,
	},
	revolver = {
		name = "Big Iron",
		rarity = 2,
		eye = 0.98,
		fore = 0.05,
		kick = 2.2,
		kind = "gun",
		dmg = 58,
		rate = 0.46,
		clip = 6,
		reload = 1.9,
		range = 210,
		stack = 1,
	},
	sniper = {
		name = "Longshot",
		rarity = 4,
		eye = 1.24,
		fore = -1.7,
		kick = 3,
		zoom = 18,
		scope = true,
		kind = "gun",
		dmg = 190,
		rate = 1.15,
		clip = 5,
		reload = 2.4,
		range = 400,
		stack = 1,
	},
	lmg = {
		name = "Anvil LMG",
		rarity = 4,
		eye = 1.14,
		fore = -1.9,
		kick = 0.45,
		kind = "gun",
		dmg = 30,
		rate = 0.085,
		clip = 80,
		reload = 3.4,
		range = 220,
		auto = true,
		stack = 1,
	},
	smg = {
		name = "Hornet SMG",
		rarity = 2,
		eye = 1.1,
		fore = -1.25,
		kick = 0.35,
		kind = "gun",
		dmg = 15,
		rate = 0.09,
		clip = 30,
		reload = 1.6,
		range = 150,
		auto = true,
		stack = 1,
	},
	shotgun = {
		name = "Gatebreaker",
		rarity = 3,
		eye = 0.92,
		fore = -1.7,
		kick = 2.6,
		kind = "gun",
		dmg = 13,
		pellets = 7,
		spread = 0.055,
		rate = 0.75,
		clip = 6,
		reload = 1.9,
		range = 70,
		stack = 1,
	},
	rifle = {
		name = "Ranger AR",
		rarity = 3,
		eye = 1.22,
		fore = -1.8,
		kick = 0.5,
		kind = "gun",
		dmg = 32,
		rate = 0.12,
		clip = 30,
		reload = 1.9,
		range = 240,
		auto = true,
		stack = 1,
	},
	flamer = {
		name = "Dragon Pump",
		rarity = 5,
		eye = 0.98,
		fore = -1.4,
		kick = 0,
		kind = "gun",
		dmg = 11,
		rate = 0.07,
		clip = 100,
		reload = 2.4,
		range = 34,
		auto = true,
		flame = true,
		stack = 1,
	},
	-- armour (carried anywhere in your bag, best one counts)
	leathervest = { name = "Leather Vest", kind = "armor", armor = 0.2, stack = 1 },
	ironvest = { name = "Iron Vest", kind = "armor", armor = 0.4, stack = 1 },
	hullvest = { name = "Hull Vest", kind = "armor", armor = 0.5, stack = 1 },
}

-- near = the block you must stand beside. grid = how it lies in the crafting grid ('.' = empty), key = what the
-- letters are; the counts match need. Furnace recipes have what they cook and burn instead.
C.Recipes = {
	{ out = "planks", n = 4, need = { log = 1 }, grid = { "A" }, key = { A = "log" } },
	{ out = "stick", n = 4, need = { planks = 2 }, grid = { "A", "A" }, key = { A = "planks" } },
	{ out = "table", n = 1, need = { planks = 4 }, grid = { "AA", "AA" }, key = { A = "planks" } },
	{ out = "torch", n = 4, need = { stick = 1, log = 1 }, grid = { "A", "B" }, key = { A = "log", B = "stick" } },
	{ out = "torch", n = 6, need = { stick = 1, coal = 1 }, grid = { "A", "B" }, key = { A = "coal", B = "stick" } },
	{ out = "woodpick", n = 1, need = { planks = 3, stick = 2 }, near = "table", grid = { "AAA", ".B.", ".B." }, key = { A = "planks", B = "stick" } },
	{ out = "woodaxe", n = 1, need = { planks = 3, stick = 2 }, near = "table", grid = { "AA", "AB", ".B" }, key = { A = "planks", B = "stick" } },
	{ out = "woodshovel", n = 1, need = { planks = 1, stick = 2 }, near = "table", grid = { "A", "B", "B" }, key = { A = "planks", B = "stick" } },
	{ out = "woodsword", n = 1, need = { planks = 2, stick = 1 }, near = "table", grid = { "A", "A", "B" }, key = { A = "planks", B = "stick" } },
	{ out = "chest", n = 1, need = { planks = 8 }, near = "table", grid = { "AAA", "A.A", "AAA" }, key = { A = "planks" } },
	{ out = "furnace", n = 1, need = { stone = 8 }, near = "table", grid = { "AAA", "A.A", "AAA" }, key = { A = "stone" } },
	{ out = "stonepick", n = 1, need = { stone = 3, stick = 2 }, near = "table", grid = { "AAA", ".B.", ".B." }, key = { A = "stone", B = "stick" } },
	{ out = "stoneaxe", n = 1, need = { stone = 3, stick = 2 }, near = "table", grid = { "AA", "AB", ".B" }, key = { A = "stone", B = "stick" } },
	{ out = "stoneshovel", n = 1, need = { stone = 1, stick = 2 }, near = "table", grid = { "A", "B", "B" }, key = { A = "stone", B = "stick" } },
	{ out = "stonesword", n = 1, need = { stone = 2, stick = 1 }, near = "table", grid = { "A", "A", "B" }, key = { A = "stone", B = "stick" } },
	{ out = "leathervest", n = 1, need = { leather = 6 }, near = "table", grid = { "A.A", "AAA", ".A." }, key = { A = "leather" } },
	{ out = "steak", n = 2, need = { meat = 2, coal = 1 }, near = "furnace", cook = "meat", fuel = "coal" },
	{ out = "iron", n = 1, need = { ironore = 1, coal = 1 }, near = "furnace", cook = "ironore", fuel = "coal" },
	{ out = "ironpick", n = 1, need = { iron = 3, stick = 2 }, near = "table", grid = { "AAA", ".B.", ".B." }, key = { A = "iron", B = "stick" } },
	{ out = "ironaxe", n = 1, need = { iron = 3, stick = 2 }, near = "table", grid = { "AA", "AB", ".B" }, key = { A = "iron", B = "stick" } },
	{ out = "ironshovel", n = 1, need = { iron = 1, stick = 2 }, near = "table", grid = { "A", "B", "B" }, key = { A = "iron", B = "stick" } },
	{ out = "ironsword", n = 1, need = { iron = 2, stick = 1 }, near = "table", grid = { "A", "A", "B" }, key = { A = "iron", B = "stick" } },
	{ out = "ironvest", n = 1, need = { iron = 8 }, near = "table", grid = { "A.A", "AAA", "AAA" }, key = { A = "iron" } },
	{ out = "hullpick", n = 1, need = { plate = 3, stick = 2 }, near = "table", grid = { "AAA", ".B.", ".B." }, key = { A = "plate", B = "stick" } },
	{ out = "hullaxe", n = 1, need = { plate = 3, stick = 2 }, near = "table", grid = { "AA", "AB", ".B" }, key = { A = "plate", B = "stick" } },
	{ out = "hullshovel", n = 1, need = { plate = 1, stick = 2 }, near = "table", grid = { "A", "B", "B" }, key = { A = "plate", B = "stick" } },
	{ out = "hullvest", n = 1, need = { plate = 8, leather = 1 }, near = "table", grid = { "ABA", "AAA", "AAA" }, key = { A = "plate", B = "leather" } },
	{ out = "ammo", n = 16, need = { iron = 1, coal = 1 }, near = "table", grid = { "A", "B" }, key = { A = "iron", B = "coal" } },
	{ out = "lamp", n = 1, need = { stone = 4, torch = 2 }, near = "table", grid = { "ABA", "ABA" }, key = { A = "stone", B = "torch" } },
}

-- Trader ranks unlock by spending emeralds.
C.Trader = {
	{
		rank = "NEWCOMER",
		need = 0,
		items = { { "torch", 16, 3 }, { "bread", 6, 2 }, { "steak", 4, 3 }, { "ammo", 24, 3 } },
	},
	{
		rank = "REGULAR",
		need = 20,
		items = { { "bandage", 2, 4 }, { "leathervest", 1, 10 }, { "smg", 1, 22 }, { "iron", 4, 8 } },
	},
	{
		rank = "SURVIVOR",
		need = 60,
		items = { { "shotgun", 1, 34 }, { "ironvest", 1, 30 }, { "rifle", 1, 55 }, { "flamer", 1, 70 } },
	},
}
C.Drinks = {
	{ id = "speed", name = "SPRINT POP", text = "+20% speed", cost = 5, time = 90 },
	{ id = "dig", name = "DIGGER ALE", text = "Dig 40% faster", cost = 7, time = 90 },
	{ id = "guard", name = "TOUGH TONIC", text = "Take 25% less damage", cost = 10, time = 90 },
}

-- Islands: cell position, radius, and how many blocks the team must break before they appear.
C.Islands = {
	{
		id = "oak",
		name = "OAK ISLE",
		x = 2,
		z = 17,
		r = 5,
		at = 0,
		loot = { { "log", 4 }, { "bread", 3 }, { "torch", 4 }, { "emerald", 2 } },
	},
	{
		id = "farm",
		name = "THE FARM",
		x = -27,
		z = -18,
		r = 7,
		at = 0,
		loot = { { "bread", 4 }, { "leather", 2 }, { "ammo", 12 } },
	},
	{ id = "trader", name = "TRADER POST", x = -34, z = 9, r = 5, at = 15, day = true },
	{
		id = "mushroom",
		name = "SPORE GARDEN",
		x = 38,
		z = 32,
		r = 8,
		at = 35,
		guards = { "SporeRunner", 6 },
		loot = { { "emerald", 8 }, { "bandage", 2 }, { "ammo", 30 }, { "leathervest", 1 } },
	},
	{ id = "vending", name = "SODA STOP", x = 30, z = -8, r = 5, at = 60 },
	{
		id = "dead",
		name = "DEADWOOD",
		x = 18,
		z = -30,
		r = 6,
		at = 90,
		guards = { "Screamer", 2 },
		loot = { { "emerald", 10 }, { "smg", 1 }, { "ammo", 60 }, { "iron", 4 } },
	},
	{
		id = "ruin",
		name = "THE GRAVEYARD",
		x = -27,
		z = 44,
		r = 7,
		at = 130,
		guards = { "VoidReaper", 1 },
		loot = { { "emerald", 14 }, { "bandage", 3 }, { "ammo", 80 } },
	},
	{
		id = "castle",
		name = "THE CRYPT",
		x = 6,
		z = 62,
		r = 10,
		at = 170,
		loot = { { "emerald", 60 }, { "rifle", 1 }, { "ammo", 200 }, { "bandage", 5 } },
	},
	{ id = "skydock", name = "THE SKYDOCK", x = -10, z = -50, r = 7, at = 110 },
	{
		id = "wreck",
		name = "THE WRECK",
		x = 62,
		z = -26,
		r = 8,
		at = 300,
		guards = { "Brute", 2 },
		loot = { { "emerald", 30 }, { "plate", 6 }, { "ammo", 150 }, { "bandage", 3 } },
	},
}

-- How hard curses chase. You walk 17.3 and sprint 22.5 studs per second.
-- pace and rush multiply a curse's speed near and far from you; top and quickTop are the limits.
C.Hunt = {
	pace = 1.3,
	rush = 1.9,
	far = 14, -- starts running when you are this many studs away
	near = 8, -- and stops running this close
	top = 15.5, -- just under your walk
	quick = 10, -- curses with this speed or more are the fast ones
	quickTop = 19, -- walking won't lose them, sprinting will
	hit = 1.2, -- seconds between normal hits
	rest = 2, -- seconds between special attacks
	track = 0.4, -- seconds between looks at where you are
	wake = 55, -- island guards notice you from here
}

-- Curses. Six families, five shapes each. size = reach and bulk, speed = studs per second.
-- moves = special attacks (see C.Moves); every special replaces a normal hit, so damage per second stays close.
C.Mobs = {
	-- BRUTE: knuckle-walking bruisers that charge and slam
	Brute = { family = "Brute", hp = 260, speed = 5.5, dmg = 28, size = 1.6, gems = 5, moves = { "charge", "slam" } },
	Walker = { family = "Brute", hp = 60, speed = 6.5, dmg = 10, size = 1, gems = 1, moves = { "claw" } },
	Burrower = { family = "Brute", hp = 90, speed = 7, dmg = 14, size = 1.1, gems = 2, moves = { "burrow" } },
	CinderGuard = {
		family = "Brute",
		hp = 200,
		speed = 6.5,
		dmg = 22,
		size = 1.4,
		gems = 4,
		moves = { "charge", "emberslam" },
	},
	-- SCREAMER: waddling throats that shout and call for help
	Screamer = {
		family = "Screamer",
		hp = 110,
		speed = 9,
		dmg = 18,
		size = 1.55,
		gems = 3,
		moves = { "scream", "call" },
	},
	Jumper = { family = "Screamer", hp = 60, speed = 9.5, dmg = 12, size = 1.1, gems = 2, moves = { "leap", "scream" } },
	FieldMedic = {
		family = "Screamer",
		hp = 80,
		speed = 7,
		dmg = 8,
		size = 1.2,
		gems = 3,
		moves = { "heal", "scream" },
	},
	Quarantine = {
		family = "Screamer",
		hp = 170,
		speed = 6.5,
		dmg = 18,
		size = 1.4,
		gems = 4,
		moves = { "scream", "call" },
	},
	-- SPITTER: four faces, four mouths, bad aim made up for with pools
	Spitter = { family = "Spitter", hp = 80, speed = 6, dmg = 12, size = 1.2, gems = 3, moves = { "spit" } },
	Runner = { family = "Spitter", hp = 42, speed = 13, dmg = 9, size = 0.92, gems = 1, moves = { "pounce" } },
	ToxicSpitter = { family = "Spitter", hp = 120, speed = 6, dmg = 16, size = 1.3, gems = 4, moves = { "bigspit" } },
	ShockTrooper = { family = "Spitter", hp = 90, speed = 9, dmg = 13, size = 1.1, gems = 3, moves = { "shockspit" } },
	-- CRAWLER: low, fast and always about to jump
	Crawler = { family = "Crawler", hp = 34, speed = 9, dmg = 8, size = 0.9, gems = 1, moves = { "leap" } },
	Exploder = { family = "Crawler", hp = 40, speed = 9.5, dmg = 26, size = 0.9, gems = 2, moves = { "fuse" } },
	SporeRunner = { family = "Crawler", hp = 26, speed = 10, dmg = 6, size = 0.55, gems = 1, moves = { "skitter" } },
	Corsair = { family = "Crawler", hp = 85, speed = 11, dmg = 14, size = 1.1, gems = 3, moves = { "leap" } },
	-- ARMORED: bullets bounce until the mouth opens
	Armored = {
		family = "Armored",
		hp = 150,
		speed = 5.5,
		dmg = 22,
		size = 1.4,
		gems = 5,
		armor = 0.4,
		moves = { "bite" },
	},
	VaultBreaker = {
		family = "Armored",
		hp = 200,
		speed = 5.5,
		dmg = 24,
		size = 1.5,
		gems = 6,
		armor = 0.5,
		moves = { "bite", "slam" },
	},
	RiotWalker = {
		family = "Armored",
		hp = 100,
		speed = 6.5,
		dmg = 14,
		size = 1.2,
		gems = 3,
		armor = 0.35,
		moves = { "bite" },
	},
	FireChief = {
		family = "Armored",
		hp = 190,
		speed = 6,
		dmg = 24,
		size = 1.5,
		gems = 6,
		armor = 0.4,
		moves = { "bite", "emberslam" },
	},
	-- FROST WARDEN: slows you down, then takes its time
	FrostWarden = { family = "Frost", hp = 180, speed = 6, dmg = 18, size = 1.6, gems = 5, moves = { "frost", "nova" } },
	CoalMiner = { family = "Frost", hp = 95, speed = 7, dmg = 15, size = 1.2, gems = 3, moves = { "frost" } },
	AshProspector = { family = "Frost", hp = 130, speed = 7.5, dmg = 17, size = 1.25, gems = 4, moves = { "nova" } },
	HiveMonarch = {
		family = "Frost",
		hp = 280,
		speed = 6.5,
		dmg = 22,
		size = 1.8,
		gems = 8,
		moves = { "frost", "nova", "call" },
	},
	-- BOSSES: a new move each phase
	FingerBearer = {
		family = "Brute",
		title = "RELIC EATER",
		boss = true,
		aura = { 115, 117, 245 },
		hp = 1400,
		speed = 6.5,
		dmg = 30,
		size = 2.6,
		gems = 25,
		moves = { "charge", "slam" },
		phases = { { "charge", "slam" }, { "charge", "quake", "slam" }, { "quake", "charge", "slam", "call" } },
	},
	VoidColossus = {
		family = "Screamer",
		title = "BELL OGRE",
		boss = true,
		aura = { 170, 110, 255 },
		hp = 1900,
		speed = 6,
		dmg = 32,
		size = 2.6,
		gems = 32,
		moves = { "scream" },
		phases = { { "scream", "call" }, { "pull", "scream" }, { "pull", "scream", "call" } },
	},
	ToxicKing = {
		family = "Spitter",
		title = "TIDE TYRANT",
		boss = true,
		aura = { 130, 255, 90 },
		hp = 3600,
		speed = 7.5,
		dmg = 38,
		size = 2.8,
		gems = 60,
		moves = { "bigspit" },
		phases = { { "bigspit", "call" }, { "barrage", "slam", "call" }, { "barrage", "bigspit", "slam", "call" } },
	},
	HiveMother = {
		family = "Crawler",
		title = "SWARM LORD",
		boss = true,
		aura = { 255, 200, 90 },
		hp = 1600,
		speed = 8.5,
		dmg = 26,
		size = 2.4,
		gems = 28,
		moves = { "leap" },
		phases = { { "leap", "brood" }, { "leap", "brood", "spit" }, { "leap", "leap", "brood", "slam" } },
	},
	Abomination = {
		family = "Armored",
		title = "ASPARAGUS MONSTER",
		boss = true,
		aura = { 255, 80, 110 },
		hp = 2000,
		speed = 6.5,
		dmg = 34,
		size = 2.6,
		gems = 36,
		armor = 0.3,
		moves = { "bite" },
		phases = { { "bite", "slam" }, { "devour", "slam" }, { "devour", "bite", "charge" } },
	},
	VoidReaper = {
		family = "Frost",
		title = "CURSE QUEEN",
		boss = true,
		aura = { 90, 235, 255 },
		hp = 1300,
		speed = 6.5,
		dmg = 30,
		size = 2.1,
		gems = 15,
		moves = { "frost" },
		phases = { { "frost", "nova" }, { "reap", "frost" }, { "reap", "nova", "frost" } },
	},
	-- farm animals
	Chicken = { hp = 10, speed = 4, dmg = 0, size = 1, gems = 0, animal = true, food = { { "meat", 1 } } },
	Pig = { hp = 20, speed = 4, dmg = 0, size = 0.9, gems = 0, animal = true, food = { { "meat", 2 } } },
	Cow = {
		hp = 30,
		speed = 3.5,
		dmg = 0,
		size = 1.1,
		gems = 0,
		animal = true,
		food = { { "meat", 3 }, { "leather", 3 } },
	},
}

-- Special attacks. wind = warning time before it lands, dmg = times the enemy's normal damage.
-- near/far = how far the player may be. cool = seconds before the same enemy uses it again.
C.Moves = {
	charge = { clip = "charge", wind = 0.85, time = 1.1, speed = 25, dmg = 1.2, near = 9, far = 30, cool = 9 },
	slam = { clip = "slam", wind = 0.8, radius = 9, dmg = 1, near = 0, far = 9, cool = 7 },
	emberslam = { clip = "slam", wind = 0.85, radius = 8, dmg = 0.9, near = 0, far = 9, cool = 8, pool = "ember" },
	quake = { clip = "slam", wind = 1, radius = 20, rings = 3, dmg = 1, near = 0, far = 24, cool = 11 },
	scream = { clip = "scream", wind = 0.95, radius = 15, dmg = 0.7, push = 40, near = 0, far = 15, cool = 8 },
	call = { clip = "call", wind = 1.1, count = 2, near = 0, far = 40, cool = 18 },
	pull = { clip = "scream", wind = 1.5, radius = 24, blast = 10, dmg = 1.2, near = 0, far = 24, cool = 12 },
	heal = { clip = "call", wind = 0.9, radius = 16, amount = 0.25, near = 0, far = 50, cool = 9 },
	spit = {
		clip = "spit",
		wind = 0.65,
		flight = 0.9,
		radius = 3.6,
		dmg = 1,
		near = 8,
		far = 42,
		cool = 5,
		pool = "toxic",
	},
	bigspit = {
		clip = "spit",
		wind = 0.7,
		flight = 1,
		radius = 5.5,
		dmg = 1,
		near = 6,
		far = 46,
		cool = 6,
		pool = "toxic",
	},
	shockspit = {
		clip = "spit",
		wind = 0.45,
		flight = 0.6,
		radius = 3.4,
		dmg = 1,
		near = 6,
		far = 38,
		cool = 4,
		slow = 1,
	},
	barrage = {
		clip = "barrage",
		wind = 0.9,
		flight = 1.1,
		shots = 7,
		radius = 4.5,
		dmg = 0.7,
		near = 0,
		far = 60,
		cool = 9,
		pool = "toxic",
	},
	leap = { clip = "leap", wind = 0.5, flight = 0.6, radius = 4.2, dmg = 1.2, near = 7, far = 24, cool = 6 },
	brood = { clip = "call", wind = 1, count = 3, kind = "SporeRunner", near = 0, far = 40, cool = 12 },
	fuse = { clip = "fuse", wind = 1, radius = 8, dmg = 1, near = 0, far = 6, cool = 1 },
	burrow = { clip = "burrow", wind = 0.9, under = 1.1, radius = 5, dmg = 1.2, near = 9, far = 26, cool = 10 },
	bite = { clip = "bite", wind = 0.65, lunge = 5, radius = 5, dmg = 1.4, near = 0, far = 8, cool = 5 },
	-- basic moves of the small curses
	claw = { clip = "attack", wind = 0.6, lunge = 8, radius = 4, dmg = 1.1, near = 7, far = 13, cool = 6 },
	pounce = { clip = "leap", wind = 0.5, flight = 0.5, radius = 3.4, dmg = 1.1, near = 8, far = 20, cool = 6 },
	skitter = { clip = "leap", wind = 0.5, flight = 0.4, radius = 2.8, dmg = 1, near = 6, far = 15, cool = 5 },
	devour = {
		clip = "bite",
		wind = 0.8,
		lunge = 12,
		radius = 6,
		dmg = 1.4,
		drain = 0.05,
		near = 0,
		far = 17,
		cool = 8,
	},
	frost = {
		clip = "frost",
		wind = 0.9,
		radius = 5.5,
		dmg = 0.7,
		slow = 2.5,
		near = 5,
		far = 34,
		cool = 6,
		pool = "ice",
	},
	nova = { clip = "nova", wind = 0.95, radius = 12, dmg = 0.8, slow = 3, near = 0, far = 12, cool = 9 },
	reap = { clip = "reap", wind = 0.8, radius = 9, dmg = 1.2, slow = 2, near = 6, far = 50, cool = 8 },
}
-- What a move can leave on the floor. dmg is per half second.
C.Pools = {
	toxic = { time = 4, dmg = 3, color = { 130, 230, 70 } },
	ember = { time = 3, dmg = 3, color = { 255, 130, 50 } },
	ice = { time = 4, dmg = 1, slow = 0.8, color = { 120, 225, 255 } },
}
C.Stagger = { share = 0.35, window = 1, time = 0.6, cool = 5 } -- lose this share of health in the window to be stunned
C.IntroTime = 2.8
C.PhaseAt = { 0.66, 0.33 }
C.KeyBoss = "VoidReaper"
C.CryptBoss = "ToxicKing"
C.BossEvery = 3 -- a boss joins every third night
C.NightBosses = { "HiveMother", "VoidColossus", "Abomination", "VoidReaper", "ToxicKing" }

-- { kind, first night, weight }
C.Waves = {
	{ "Walker", 1, 50 },
	{ "Crawler", 1, 16 },
	{ "Runner", 1, 10 },
	{ "Screamer", 2, 8 },
	{ "Jumper", 2, 5 },
	{ "SporeRunner", 2, 6 },
	{ "Brute", 3, 8 },
	{ "Spitter", 3, 9 },
	{ "Exploder", 3, 6 },
	{ "Armored", 4, 7 },
	{ "Burrower", 4, 7 },
	{ "FrostWarden", 4, 5 },
	{ "RiotWalker", 4, 6 },
	{ "ShockTrooper", 5, 6 },
	{ "Corsair", 5, 6 },
	{ "CoalMiner", 5, 5 },
	{ "FieldMedic", 5, 3 },
	{ "ToxicSpitter", 6, 4 },
	{ "CinderGuard", 6, 4 },
	{ "Quarantine", 6, 3 },
	{ "AshProspector", 6, 4 },
	{ "VaultBreaker", 7, 3 },
	{ "FireChief", 7, 3 },
	{ "HiveMonarch", 8, 2 },
}

-- One monster with a name climbs up every night: { kind, name, health multiplier }
C.Hunters = {
	{ "Screamer", "TAMAMO-NO-MAE", 2 },
	{ "Brute", "SMALLPOX DEITY", 1.2 },
	{ "Runner", "SOUL STITCHER", 4 },
	{ "Brute", "SMALLPOX DEITY", 2 },
}

-- Sound effects, all from Roblox's licensed Pro Sound Effects library.
-- level = how loud it ends up, speed = pitch, vary = random pitch spread, gap = shortest time between two.
-- Each recording: { asset id, start second, seconds to play, measured loudness of the file, own pitch (optional) }
C.Sounds = {
	-- blocks, one family per material (see Effects.family). A break is one full hit, digging is the
	-- same family about 10 dB softer. Picked by length and pitch against the reference video.
	step_grass = { level = 0.02, vary = 0.16, { 9118688006, 0, 0.13, 0.031 }, { 9118688024, 0, 0.16, 0.018 } },
	dig_grass = { level = 0.028, speed = 0.9, { 9118768193, 0.35, 0.2, 0.039 }, { 9116145561, 0.06, 0.22, 0.055 } },
	break_grass = { level = 0.085, { 9116145561, 0.06, 0.28, 0.055 }, { 9114083746, 0.27, 0.2, 0.152, 1.1 } },
	step_gravel = { level = 0.02, vary = 0.16, { 9118768193, 0.35, 0.15, 0.039 }, { 9118768545, 0.52, 0.14, 0.108 } },
	dig_gravel = { level = 0.028, { 9118767967, 0.66, 0.15, 0.283, 0.9 }, { 9118768193, 0.35, 0.18, 0.039, 0.85 } },
	break_gravel = {
		level = 0.085,
		{ 9118767967, 0.66, 0.22, 0.283 },
		{ 9114083746, 0.27, 0.2, 0.152, 0.85 },
		{ 9118768545, 0.52, 0.2, 0.108 },
	},
	step_sand = { level = 0.018, vary = 0.16, { 9114658416, 0.18, 0.12, 0.14 } },
	dig_sand = { level = 0.026, { 9114658416, 0.18, 0.14, 0.14 } },
	break_sand = { level = 0.07, { 9114658416, 0.18, 0.26, 0.246, 1.2 }, { 9118767967, 0.66, 0.24, 0.283, 1.35 } },
	step_wood = { level = 0.022, vary = 0.14, { 9113638102, 0, 0.11, 0.279 }, { 9113637974, 0, 0.11, 0.143 } },
	dig_wood = { level = 0.028, speed = 1.1, { 9113637974, 0, 0.08, 0.164 }, { 9113638102, 0.31, 0.08, 0.209 } },
	break_wood = {
		level = 0.09,
		speed = 1.45,
		{ 9113637974, 0, 0.11, 0.164 },
		{ 9113638102, 0.31, 0.12, 0.209 },
		{ 9120918492, 0.35, 0.16, 0.247 },
	},
	step_stone = { level = 0.02, vary = 0.14, { 9118588165, 0.08, 0.15, 0.24 } },
	dig_stone = { level = 0.028, { 9118588165, 0.09, 0.08, 0.328, 1.3 }, { 9117266254, 0.64, 0.07, 0.061, 0.9 } },
	break_stone = {
		level = 0.085,
		{ 9118588165, 0.09, 0.13, 0.21, 1.7 },
		{ 9118634788, 1.2, 0.08, 0.062, 0.75 },
		{ 9117266254, 0.64, 0.09, 0.05, 1.1 },
	},
	step_metal = { level = 0.016, vary = 0.14, { 9125672726, 0, 0.09, 0.258, 0.8 } },
	dig_metal = { level = 0.026, { 9125672726, 0, 0.1, 0.258, 0.85 } },
	break_metal = { level = 0.08, { 9125672726, 0, 0.2, 0.258, 0.9 }, { 9116524438, 0, 0.2, 0.477, 1.2 } },
	step_glass = { level = 0.018, vary = 0.14, { 9117266254, 0.64, 0.07, 0.061, 1.5 } },
	dig_glass = { level = 0.028, { 9117266254, 0.64, 0.07, 0.061, 1.5 }, { 9117266265, 0, 0.07, 0.062, 1.4 } },
	break_glass = {
		level = 0.065,
		speed = 0.75,
		{ 9114592102, 0.73, 0.18, 0.239 },
		{ 9114592252, 0.6, 0.18, 0.148 },
		{ 9114593513, 0.4, 0.18, 0.111 },
	},
	step_wool = { level = 0.018, { 9113533010, 0.01, 0.1, 0.075 } },
	dig_wool = { level = 0.028, speed = 0.9, { 9113534108, 0.43, 0.1, 0.117 }, { 9113533010, 0.01, 0.1, 0.075 } },
	break_wool = { level = 0.075, { 9113534108, 0.43, 0.16, 0.117 }, { 9113533010, 0.01, 0.16, 0.075 } },
	step_snow = { level = 0.018, { 9119310905, 0, 0.1, 0.056 } },
	dig_snow = { level = 0.026, { 9119310356, 0, 0.1, 0.057, 0.9 }, { 9119310905, 0, 0.1, 0.056 } },
	break_snow = { level = 0.075, { 9119310905, 0, 0.16, 0.056 }, { 9119311802, 0.11, 0.16, 0.439 } },
	step_rot = { level = 0.018, { 9113518889, 0, 0.12, 0.081 } },
	dig_rot = { level = 0.026, speed = 0.9, { 9113518889, 0, 0.15, 0.081 }, { 9113520470, 0, 0.17, 0.152 } },
	break_rot = { level = 0.065, speed = 0.85, { 9113520470, 0, 0.17, 0.152 } },
	-- monsters digging out of the ground, and boss rocks
	unearth = { level = 0.065, { 9116145561, 0.06, 0.26, 0.058 }, { 9114109952, 0, 0.15, 0.063 } },
	shatter = { level = 0.07, { 9118582938, 0.18, 0.3, 0.106 }, { 9125869495, 0, 0.26, 0.078 } },
	land = { level = 0.06, speed = 1.1, { 9113481839, 0.1, 0.3, 0.111 } },
	-- hands and screen
	click = { level = 0.03, speed = 0.8, vary = 0.02, { 9119717529, 0, 0.1, 0.131 } },
	pop = { level = 0.022, speed = 1.3, vary = 0.3, gap = 0.08, { 9117020129, 0, 0.09, 0.077 } },
	eat = { level = 0.05, vary = 0.2, { 9113138343, 0.58, 0.2, 0.16 }, { 9113138343, 0.8, 0.22, 0.16 } },
	notice = { level = 0.04, speed = 0.6, vary = 0, { 9120885468, 0, 0.2, 0.263 } },
	chest = { level = 0.05, speed = 0.7, gap = 0.3, { 9120880885, 1.48, 0.45, 0.07 } },
	swing = { level = 0.04, { 9120972321, 0.06, 0.17, 0.107 }, { 9120972444, 0.02, 0.16, 0.046 } },
	hurt = { level = 0.08, speed = 1.05, { 9113490078, 0, 0.15, 0.12 }, { 9113490073, 0.01, 0.2, 0.125 } },
	flesh = { level = 0.05, gap = 0.05, { 9113518748, 0, 0.1, 0.417 }, { 9113520470, 0, 0.12, 0.152 } },
	headshot = { level = 0.075, speed = 0.8, vary = 0.05, { 9117266254, 0.64, 0.09, 0.061 } },
	kill = { level = 0.09, speed = 0.75, vary = 0.05, { 9113481839, 0.1, 0.3, 0.111 } },
	-- guns
	pistol = { level = 0.2, speed = 0.85, vary = 0.06, { 9117402631, 0, 0.85, 0.245 } },
	smg = { level = 0.13, vary = 0.08, { 9114729026, 0.02, 0.4, 0.464 }, { 9114729355, 0, 0.4, 0.467 } },
	rifle = { level = 0.17, speed = 0.85, vary = 0.06, { 9114719032, 0, 0.5, 0.592 } },
	shotgun = { level = 0.24, speed = 0.9, vary = 0.06, { 9112912168, 0, 0.9, 0.274 } },
	revolver = { level = 0.24, speed = 0.7, vary = 0.05, { 9117402631, 0, 0.85, 0.245 } },
	sniper = { level = 0.26, speed = 0.62, vary = 0.04, { 9114719032, 0, 0.5, 0.592 } },
	lmg = { level = 0.16, speed = 0.78, vary = 0.07, { 9114719032, 0, 0.5, 0.592 } },
	tick = { level = 0.05, speed = 1.2, vary = 0.04, gap = 0.02, { 9113104208, 0, 0.12, 0.221 } },
	lock = { level = 0.09, speed = 0.8, vary = 0, { 9112909615, 0, 0.22, 0.155 } },
	flamer = { level = 0.06, gap = 0.28, { 9117984678, 0.58, 0.45, 0.329 } },
	mag_out = { level = 0.05, { 9113104208, 0, 0.12, 0.221 } },
	mag_in = { level = 0.06, { 9113104337, 0, 0.12, 0.356 } },
	slide = { level = 0.06, { 9112909615, 0, 0.22, 0.155 } },
	-- gun skins: inspects and reloads
	skin_buzz = { level = 0.03, speed = 0.9, vary = 0.06, gap = 0.2, { 9114871631, 0, 0.9, 0.01 } },
	skin_zap = { level = 0.05, gap = 0.1, { 9116279560, 0, 0.7, 0.24 }, { 9116279339, 0, 0.45, 0.1 } },
	skin_jet = { level = 0.05, speed = 0.6, gap = 0.3, { 9117984678, 1.05, 0.5, 0.329 } },
	skin_flame = { level = 0.06, speed = 0.75, gap = 0.2, { 9117984678, 0.55, 0.85, 0.329 } },
	skin_growl = { level = 0.09, speed = 0.55, vary = 0.04, gap = 0.3, { 9114624129, 0.45, 0.5, 0.198 } },
	skin_orb = { level = 0.05, speed = 1.7, vary = 0.02, gap = 0.2, { 9126100903, 0.95, 1.5, 0.165 } },
	skin_chord = { level = 0.09, vary = 0, gap = 0.2, { 1848258603, 0, 0.95, 0.24 } },
	dry = { level = 0.04, { 9117396156, 0.04, 0.1, 0.121 } },
	-- the dead
	z_idle = {
		level = 0.045,
		speed = 1.05,
		vary = 0.2,
		gap = 1.1,
		{ 9114624135, 0.1, 0.9, 0.168 },
		{ 9114623923, 0.1, 1.1, 0.166 },
		{ 9114623936, 0.1, 1.2, 0.117 },
	},
	z_hurt = {
		level = 0.06,
		speed = 1.5,
		gap = 0.22,
		{ 9114624135, 0.5, 0.45, 0.168 },
		{ 9114624129, 0.55, 0.35, 0.198 },
		{ 9116311525, 0.03, 0.4, 0.02 },
	},
	z_death = {
		level = 0.075,
		speed = 0.95,
		gap = 0.1,
		{ 9114624129, 0.2, 0.7, 0.198 },
		{ 9116311527, 0.05, 0.5, 0.023 },
	},
	bang = { level = 0.075, speed = 1.4, gap = 0.15, { 9113225979, 0, 0.4, 0.466 }, { 9120885460, 0, 0.18, 0.204 } },
	sting = { level = 0.13, speed = 0.8, vary = 0, { 9126100173, 0.2, 1.5, 0.19 } },
	night = { level = 0.07, speed = 0.8, vary = 0, { 9126100903, 0.95, 1.9, 0.165 } },
	-- animals
	pig = { level = 0.04, { 9117354470, 0.18, 0.5, 0.07 }, { 9117351896, 0.1, 0.35, 0.136 } },
	cow = { level = 0.04, speed = 0.85, { 9113628042, 0.2, 1.5, 0.135 } },
	ambience = { level = 0.016, { 9112775175, 0, 0, 0.082 } },
}
for name, sound in require(script.Parent:WaitForChild("SkinSounds")) do -- each gun skin's own shot
	C.Sounds[name] = sound
end
local function grade(id,base,title,hp,rgb)
 local spec=table.clone(C.Mobs[base])
 spec.title,spec.hp,spec.aura=title,hp,rgb
 C.Mobs[id]=spec
end
grade("Sukuna","FingerBearer","CURSE KING",2600,{245,30,46})
grade("Mahito","VoidColossus","SOUL STITCHER",1550,{119,196,208})
grade("Jogo","ToxicKing","VOLCANO HEAD",2100,{255,91,17})
C.NightBosses={"Mahito","Jogo","Sukuna","Abomination","ToxicKing","FingerBearer","VoidReaper","HiveMother","VoidColossus"}
grade("Naoya","VoidColossus","SPEED DEMON",2200,{180,164,152})
table.insert(C.NightBosses,"Naoya")
-- Boss arts (server: Arts, drawing: ArtFx, gestures: Clips). time = how long the body keeps gesturing.
C.Moves.thornrun = { clip = "root", wind = 0.8, time = 2.2, radius = 3.4, dmg = 0.75, lift = 30, near = 5, far = 44, cool = 9 }
C.Moves.kilnvents = { clip = "kiln", wind = 0.9, time = 2, radius = 4, dmg = 0.8, near = 0, far = 40, cool = 10 }
C.Moves.reelarm = { clip = "reel", wind = 0.55, time = 2.1, reach = 19, dmg = 0.8, near = 0, far = 17, cool = 8 }
C.Moves.staccato = { clip = "draw", wind = 0.5, time = 2.8, radius = 5.5, dmg = 0.7, near = 0, far = 40, cool = 11 }
C.Moves.shoal = { clip = "stir", wind = 0.9, time = 2.3, flight = 1.15, radius = 4.2, dmg = 0.75, near = 6, far = 48, cool = 9 }

-- Once per boss, when its last phase begins: a short scene, then the ground around everyone keeps breaking.
C.Moves.ultimate = { clip = "ult", wind = 4.4, time = 7, radius = 4.4, dmg = 0.8, lift = 24, near = 0, far = 999, cool = 999 }
for id, look in {
	Mahito = "flesh", Jogo = "fire", Sukuna = "cut", Abomination = "thorn", ToxicKing = "tide", FingerBearer = "cut",
	VoidReaper = "tide", HiveMother = "thorn", VoidColossus = "flesh", Naoya = "cut",
} do
	C.Mobs[id].look = look
end
for id, phases in {
	
	Mahito = { { "kilnvents", "scream" }, { "kilnvents", "shoal", "pull" }, { "kilnvents", "shoal", "pull", "call" } },
	Jogo = { { "shoal", "slam" }, { "shoal", "staccato", "slam" }, { "shoal", "staccato", "quake", "slam" } },
	Sukuna = { { "reelarm", "charge" }, { "reelarm", "thornrun", "charge" }, { "reelarm", "thornrun", "quake", "charge" } },
	Abomination = { { "staccato", "bite" }, { "staccato", "kilnvents", "devour" }, { "staccato", "kilnvents", "devour", "charge" } },
	ToxicKing = { { "thornrun", "bigspit" }, { "thornrun", "reelarm", "barrage" }, { "thornrun", "reelarm", "barrage", "call" } },
	FingerBearer = { { "kilnvents", "charge" }, { "kilnvents", "reelarm", "slam" }, { "kilnvents", "reelarm", "quake", "charge" } },
	VoidReaper = { { "shoal", "frost" }, { "shoal", "reap", "nova" }, { "shoal", "staccato", "reap", "nova" } },
	HiveMother = { { "reelarm", "leap" }, { "reelarm", "shoal", "leap", "brood" }, { "reelarm", "shoal", "leap", "brood" } },
	VoidColossus = { { "thornrun", "scream" }, { "thornrun", "pull", "shoal" }, { "thornrun", "pull", "shoal", "call" } },
	Naoya = { { "thornrun", "scream" }, { "thornrun", "kilnvents", "pull" }, { "thornrun", "kilnvents", "reelarm", "pull" } },
} do
	C.Mobs[id].phases = phases
end
-- curses are drawn 1.25x bigger (CurseRig), so they reach that much further; animals stay as they are
for _,spec in C.Mobs do
 if not spec.animal then spec.size*=1.25 end
end
local extra=require(script.Parent:WaitForChild("Materials"))
local ids={}
for id,m in extra do
 local f=m.family
 C.Items[id]={name=m.name,kind="block",hp=m.hp,
  tool=f=="wood" and "axe" or (f=="stone" or f=="metal" or f=="glass") and "pick" or (f=="sand" or f=="snow" or f=="gravel" or f=="grass") and "shovel" or nil,
  tier=m.pattern=="ore" and 2 or (f=="stone" or f=="metal") and 1 or nil}
 table.insert(ids,id)
end
table.sort(ids,function(a,b)
 local la,lb=extra[a].late or false,extra[b].late or false
 if la~=lb then return lb end
 return a<b
end)
for index,id in ids do
 local list=C.Loot[1+(index-1)%#C.Loot]
 table.insert(list,{id,0.65})
end
-- [title, effect, footprint, radius, damage factor, impulse, lift]
C.Midnight = {
 Mahito={{140,93,255},true,{"Idle Transfiguration","palm","point",5,.84,-20,8},{"Body Repel","palm","lane",3.6,.86,34,15},{"Self-Embodiment of Perfection","palm","grasp",4.5,.67,-15,10}},
 Jogo={{255,86,28},true,{"Ember Insects","ember","fan",3.5,.76,14,15},{"Volcanic Vents","lava","line",4,.83,14,36},{"Coffin of the Iron Mountain • Maximum Meteor","meteor","point",7,.92,23,27}},
 Sukuna={{255,40,70},true,{"Dismantle","cut","lane",3,.82,18,8},{"Cleave","cut","cross",3.5,.9,20,12},{"Malevolent Shrine","cut","cross",3.7,.74,16,9}},
 Abomination={{102,238,152},false,{"Root Surge","root","line",4,.76,15,29},{"Cursed Buds","flower","fan",4,.76,-12,8},{"Flower Field","flower","bloom",4,.63,-9,8}},
 ToxicKing={{32,202,255},true,{"Tidal Wall","wave","wall",4.2,.85,30,18},{"Fish Shikigami","fish","fan",3.7,.76,17,9},{"Horizon of the Captivating Skandha • Death Swarm","fish","grasp",4.3,.73,18,14}},
 FingerBearer={{255,190,45},false,{"Energy Blast","orb","point",5,.85,22,20},{"Barrier Pulse","pulse","wall",4,.8,34,9},{"Explosive Discharge","orb","bloom",5,.87,24,25}},
 VoidReaper={{255,125,202},false,{"Heavy Strike","fist","point",6,.94,26,25},{"Protective Grasp","palm","grasp",4,.8,-27,12},{"Pure Love","beam","lane",5,.9,32,14}},
 HiveMother={{178,239,49},false,{"Cockroach Swarm","swarm","fan",4,.71,12,8},{"Festering Life Sword","sword","lane",4,.9,15,17},{"Hatching Burst","swarm","bloom",4.2,.69,14,13}},
 VoidColossus={{226,108,255},false,{"Gate Crush","gate","wall",4.7,.89,21,19},{"Seven Spikes","spike","seven",3,.77,15,27},{"Bell of Ruin","pulse","cross",4,.81,20,19}},
 Naoya={{85,255,229},true,{"Projection Sorcery","frame","cross",3.3,.75,14,7},{"Mach 3 Rush","rush","lane",3.7,.92,35,12},{"Time Cell Moon Palace","frame","fan",4,.72,17,8}},
}
-- Slots 4 and 5: each boss's later attacks. Same row as above; the footprints scatter, ring, lattice and chase
-- land piece by piece, in an order rolled every time.
for kind,rows in {
 Mahito={{"Swollen Crowd","bodies","scatter",3.6,.78,15,16},{"Needle Skin","needle","ring",3.4,.74,16,12}},
 Jogo={{"Cinder Coil","coil","chase",3.8,.76,13,26},{"Slag Rain","meteor","scatter",3.9,.8,18,20}},
 Sukuna={{"Red Lattice","cut","lattice",2.4,.8,16,9},{"Hundred Nicks","cut","scatter",3.2,.72,12,8}},
 Abomination={{"Timber Drop","seed","scatter",3.8,.78,18,14},{"Closing Thicket","root","ring",3.5,.74,13,20}},
 ToxicKing={{"Undertow","whirl","point",6.5,.7,-24,10},{"Breaching Eel","eel","chase",3.8,.78,16,24}},
 FingerBearer={{"Loose Current","bolt","chase",3.6,.76,14,16},{"Static Field","bolt","scatter",3.4,.74,13,14}},
 VoidReaper={{"Grave Hands","palm","ring",3.5,.76,-14,14},{"Pounding","fist","chase",4.4,.82,18,22}},
 HiveMother={{"Swarm Noose","swarm","ring",3.4,.7,-10,10},{"Skitter Line","swarm","chase",3.6,.72,14,12}},
 VoidColossus={{"Slammed Shut","gate","chase",4,.8,16,16},{"Stone Teeth","spike","ring",3.4,.76,14,24}},
 Naoya={{"Skipped Frames","frame","scatter",3.3,.74,14,9},{"Double Back","rush","lattice",2.5,.8,24,10}},
} do
 for _,row in rows do table.insert(C.Midnight[kind],row) end
end
-- one older move per boss that suits it, and what it learns in its last phase
local habits={Mahito={"reelarm","pull"},Jogo={"kilnvents","quake"},Sukuna={"staccato","charge"},Abomination={"thornrun","charge"},ToxicKing={"shoal","bigspit"},
 FingerBearer={"slam","reelarm"},VoidReaper={"reelarm","reap"},HiveMother={"leap","brood"},VoidColossus={"scream","pull"},Naoya={"staccato","charge"}}
for kind,kit in C.Midnight do
 local ids={}
 for _,slot in {1,2,4,5} do
  local id=kind.."Art"..slot
  ids[slot]=id
  C.Moves[id]={clip=slot==1 and "reel" or slot==2 and "draw" or slot==4 and "stir" or "kiln",slot=slot,wind=slot==1 and 1.12 or slot==2 and 1.35 or 1.2,time=.82,near=0,far=48,cool=5}
 end
 local spec=C.Mobs[kind]
 local own,late=habits[kind][1],habits[kind][2]
 spec.phases={{ids[1],ids[2],own},{ids[1],ids[2],ids[4],own},{ids[1],ids[2],ids[4],ids[5],own,late}}
end
return C
