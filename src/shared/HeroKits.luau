-- Original powers for the heroes besides Gojo (his are in Sorcerer). Every number to tune is here.
local Kits = {}
Kits.Toji = {
	{ key = "Z", name = "Rush", title = "Rush Strike", color = "ffb347", cd = 6, hint = "Dash through zombies to solid ground",
		damage = 58, radius = 5.5, range = 26, time = 0.17 },
	{ key = "X", name = "Hook", title = "Iron Hook", color = "c9d6e2", cd = 8, hint = "Yank up to 6 zombies over to you",
		damage = 36, radius = 6, range = 48, most = 6, time = 0.22 },
	{ key = "C", name = "Overdrive", title = "Overdrive", color = "ff7a3d", cd = 24, hint = "6s of extra speed, Rush reloads twice as fast",
		duration = 6, speed = 1.6 },
	{ key = "T", name = "Storm Break", title = "Storm Break", color = "ffe27a", cd = 50, hint = "Hit every zombie around you, then a shockwave",
		damage = 110, again = 40, radius = 30, most = 10, wind = 0.35, beat = 0.11, blast = 55, blastRadius = 16 },
}
Kits.Sukuna = { -- fire: close up and heavy
	{ key = "Z", name = "Quake", title = "Quake Slam", color = "ff6a3d", cd = 8, hint = "Smash the ground, zombies around you fly back",
		damage = 70, radius = 15, wind = 0.24, push = 60 },
	{ key = "X", name = "Embers", title = "Ember Ring", color = "ffa03a", cd = 15, hint = "5s of burning embers that circle you",
		damage = 17, radius = 9, duration = 5, beat = 0.5 },
	{ key = "C", name = "Rage", title = "Rage", color = "ff3b30", cd = 30, hint = "8s of extra damage. Every kill adds more and heals you",
		duration = 8, base = 1.25, each = 0.15, kills = 5, heal = 5 },
	{ key = "T", name = "Eruption", title = "Eruption", color = "ffd23f", cd = 50, hint = "Lava bursts up under every zombie nearby",
		damage = 110, radius = 32, most = 10, wind = 0.4, beat = 0.08, blast = 65, blastRadius = 20 },
}
Kits.Yuta = { -- sunlight: keeps the team alive
	{ key = "Z", name = "Sunfall", title = "Sunfall", color = "ffd76a", cd = 7, hint = "Sunlight crashes down where you aim and slows",
		damage = 50, radius = 9, range = 60, wind = 0.3, slow = 0.4, slowTime = 4 },
	{ key = "X", name = "Mend", title = "Mend", color = "8df7a1", cd = 20, hint = "Heal 30 for you and friends close by",
		heal = 30, radius = 32 },
	{ key = "C", name = "Aegis", title = "Aegis", color = "fff0b8", cd = 26, hint = "4s where you and friends can't be hurt",
		duration = 4, radius = 32 },
	{ key = "T", name = "Daybreak", title = "Daybreak", color = "ffb52e", cd = 55, hint = "A small sun burns zombies and heals the team",
		damage = 36, radius = 34, beats = 6, beat = 0.55, wind = 0.5, heal = 6, slow = 0.5, slowTime = 1.2 },
}
Kits.Megumi = { -- ice: controls the ground
	{ key = "Z", name = "Spikes", title = "Ice Spikes", color = "9fe8ff", cd = 7, hint = "A row of ice hits and freezes for a moment",
		damage = 54, radius = 5, range = 36, wind = 0.12, time = 0.35, freeze = 1.2 },
	{ key = "X", name = "Fog", title = "Frost Fog", color = "c4ecff", cd = 16, hint = "6s of cold fog where you aim. Zombies crawl in it",
		damage = 9, radius = 13, range = 40, duration = 6, beat = 0.5, slow = 0.35, slowTime = 0.8 },
	{ key = "C", name = "Ice Wall", title = "Ice Wall", color = "6fc8ff", cd = 18, hint = "Real ice blocks shut a path for 8s",
		duration = 8, wide = 2, high = 2, ahead = 10 },
	{ key = "T", name = "Deep Freeze", title = "Deep Freeze", color = "e2f7ff", cd = 55, hint = "Freeze everything nearby, then shatter it",
		damage = 125, radius = 32, wind = 0.35, freeze = 3.2, bossFreeze = 1.2 },
}
return Kits
