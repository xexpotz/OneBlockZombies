import re
p='src/shared/Config.luau'; s=open(p,encoding='utf8',newline='').read()
a=s.index('-- Zombies. size scales the body'); b=s.index('-- Sound effects: Roblox-licensed')
new='''-- Curses. Six families, five shapes each. size = reach and bulk, speed = studs per second.
-- moves = special attacks (see C.Moves); every special replaces a normal hit, so damage per second stays close.
C.Mobs = {
	-- BRUTE: knuckle-walking bruisers that charge and slam
	Brute = { family = "Brute", hp = 260, speed = 5.5, dmg = 28, size = 1.6, gems = 5, moves = { "charge", "slam" } },
	Walker = { family = "Brute", hp = 60, speed = 6.5, dmg = 10, size = 1, gems = 1, moves = {} },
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
	Screamer = { family = "Screamer", hp = 110, speed = 9, dmg = 18, size = 1.55, gems = 3, moves = { "scream", "call" } },
	Jumper = { family = "Screamer", hp = 60, speed = 9.5, dmg = 12, size = 1.1, gems = 2, moves = { "leap", "scream" } },
	FieldMedic = { family = "Screamer", hp = 80, speed = 7, dmg = 8, size = 1.2, gems = 3, moves = { "heal", "scream" } },
	Quarantine = { family = "Screamer", hp = 170, speed = 6.5, dmg = 18, size = 1.4, gems = 4, moves = { "scream", "call" } },
	-- SPITTER: four faces, four mouths, bad aim made up for with pools
	Spitter = { family = "Spitter", hp = 80, speed = 6, dmg = 12, size = 1.2, gems = 3, moves = { "spit" } },
	Runner = { family = "Spitter", hp = 42, speed = 13, dmg = 9, size = 0.92, gems = 1, moves = {} },
	ToxicSpitter = { family = "Spitter", hp = 120, speed = 6, dmg = 16, size = 1.3, gems = 4, moves = { "bigspit" } },
	ShockTrooper = { family = "Spitter", hp = 90, speed = 9, dmg = 13, size = 1.1, gems = 3, moves = { "shockspit" } },
	-- CRAWLER: low, fast and always about to jump
	Crawler = { family = "Crawler", hp = 34, speed = 9, dmg = 8, size = 0.9, gems = 1, moves = { "leap" } },
	Exploder = { family = "Crawler", hp = 40, speed = 9.5, dmg = 26, size = 0.9, gems = 2, moves = { "fuse" } },
	SporeRunner = { family = "Crawler", hp = 26, speed = 10, dmg = 6, size = 0.55, gems = 1, moves = {} },
	Corsair = { family = "Crawler", hp = 85, speed = 11, dmg = 14, size = 1.1, gems = 3, moves = { "leap" } },
	-- ARMORED: bullets bounce until the mouth opens
	Armored = { family = "Armored", hp = 150, speed = 5.5, dmg = 22, size = 1.4, gems = 5, armor = 0.4, moves = { "bite" } },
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
	RiotWalker = { family = "Armored", hp = 100, speed = 6.5, dmg = 14, size = 1.2, gems = 3, armor = 0.35, moves = { "bite" } },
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
	HiveMonarch = { family = "Frost", hp = 280, speed = 6.5, dmg = 22, size = 1.8, gems = 8, moves = { "frost", "nova", "call" } },
	-- BOSSES: a new move each phase
	InfectedTitan = {
		family = "Brute",
		title = "INFECTED TITAN",
		boss = true,
		aura = { 255, 120, 60 },
		hp = 1500,
		speed = 6.5,
		dmg = 30,
		size = 2.6,
		gems = 25,
		moves = { "charge", "slam" },
		phases = { { "charge", "slam" }, { "charge", "quake", "slam" }, { "quake", "charge", "slam", "call" } },
	},
	VoidColossus = {
		family = "Screamer",
		title = "VOID COLOSSUS",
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
		title = "THE TOXIC KING",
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
		title = "HIVE MOTHER",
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
		title = "THE ABOMINATION",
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
		title = "THE VOID REAPER",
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
	spit = { clip = "spit", wind = 0.65, flight = 0.9, radius = 3.6, dmg = 1, near = 8, far = 42, cool = 5, pool = "toxic" },
	bigspit = { clip = "spit", wind = 0.7, flight = 1, radius = 5.5, dmg = 1, near = 6, far = 46, cool = 6, pool = "toxic" },
	shockspit = { clip = "spit", wind = 0.45, flight = 0.6, radius = 3.4, dmg = 1, near = 6, far = 38, cool = 4, slow = 1 },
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
	devour = { clip = "bite", wind = 0.8, lunge = 12, radius = 6, dmg = 1.4, drain = 0.05, near = 0, far = 17, cool = 8 },
	frost = { clip = "frost", wind = 0.9, radius = 5.5, dmg = 0.7, slow = 2.5, near = 5, far = 34, cool = 6, pool = "ice" },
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
C.NightBosses = { "InfectedTitan", "HiveMother", "VoidColossus", "Abomination", "VoidReaper", "ToxicKing" }

-- { kind, first night, weight }
C.Waves = {
	{ "Walker", 1, 50 },
	{ "Crawler", 1, 16 },
	{ "Runner", 2, 26 },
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

'''
s=s[:a]+new+s[b:]
s=s.replace('guards = { "Sporeling", 6 }','guards = { "SporeRunner", 6 }').replace('guards = { "Stalker", 2 }','guards = { "Screamer", 2 }').replace('guards = { "Gravekeeper", 1 }','guards = { "VoidReaper", 1 }')
open(p,'w',encoding='utf8',newline='').write(s)

p='tests/run.luau'; s=open(p,encoding='utf8',newline='').read()
s=s.replace('check("hand is slow on stone"','''-- curses
local curses, families, bosses = 0, {}, 0
for kind, m in C.Mobs do
	if not m.animal then
		curses += 1
		families[m.family] = (families[m.family] or 0) + 1
		local lists = m.phases or {}
		if m.boss then
			bosses += 1
			check(kind .. " has 3 phases", #lists == 3 and m.title ~= nil)
		end
		for _, list in { m.moves, table.unpack(lists) } do
			for _, id in list do
				local v = C.Moves[id]
				check(kind .. " move " .. id, v ~= nil and v.wind >= 0.4 and v.cool > 0 and v.near < v.far)
				check(id .. " pool", v.pool == nil or C.Pools[v.pool] ~= nil)
			end
		end
	end
end
check("30 curses, 6 bosses", curses == 30 and bosses == 6)
for f, count in families do
	check(f .. " has 5 shapes", count == 5)
end
for _, k in { C.KeyBoss, C.CryptBoss, table.unpack(C.NightBosses) } do
	check("boss exists " .. k, C.Mobs[k].boss == true)
end
local inWaves = {}
for _, w in C.Waves do
	check("wave kind " .. w[1], C.Mobs[w[1]] ~= nil and not C.Mobs[w[1]].boss)
	inWaves[w[1]] = true
end
for kind, m in C.Mobs do
	check(kind .. " can appear", m.animal or m.boss or inWaves[kind])
end
check("no boss before night 3", R.nightBoss(C, 1) == nil and R.nightBoss(C, 2) == nil)
check("night 3 boss", R.nightBoss(C, 3) == "InfectedTitan" and R.nightBoss(C, 21) == "InfectedTitan")
check("hand is slow on stone"''')
open(p,'w',encoding='utf8',newline='').write(s)
p='src/shared/Rules.luau'; s=open(p,encoding='utf8',newline='').read()
s=s.replace('function Rules.waveSize','''function Rules.nightBoss(C, night)
	if night % C.BossEvery ~= 0 then
		return nil
	end
	return C.NightBosses[(night // C.BossEvery - 1) % #C.NightBosses + 1]
end

function Rules.waveSize''')
open(p,'w',encoding='utf8',newline='').write(s)
