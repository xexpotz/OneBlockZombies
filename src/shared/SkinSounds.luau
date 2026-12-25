-- Every gun skin's own sounds, made for this game (made by guns/sounds/make_shots.py). Config adds them to C.Sounds.
-- shot_<skin> is its gunshot. fx_<skin> is the skin's voice alone, for inspects and reloads.
-- Four recordings hold them all. Each row: skin, shot start, shot seconds, shot loudness, voice start, seconds, loudness.
local PISTOLS, SMGS, RIFLES, HEAVY = 140608099984358, 83982414063135, 70983138328659, 112453219559314
local Guns = {
	{ id = PISTOLS, level = 0.2, -- pistol
		{ "Hornet", 0.05, 0.547, 0.502, 0.752, 0.797, 0.27 },
		{ "Snowkeeper", 1.704, 0.547, 0.522, 2.406, 0.797, 0.319 },
		{ "Abductor", 3.358, 0.547, 0.503, 4.06, 0.797, 0.422 },
		{ "Riftclaw", 5.012, 0.547, 0.51, 5.714, 0.797, 0.544 },
	},
	{ id = PISTOLS, level = 0.24, -- revolver
		{ "Dragonblade", 6.666, 0.847, 0.511, 7.668, 0.797, 0.327 },
		{ "Gravehand", 8.62, 0.847, 0.505, 9.622, 0.797, 0.211 },
		{ "Wishfire", 10.574, 0.847, 0.52, 11.576, 0.797, 0.409 },
		{ "Sunclaw", 12.528, 0.847, 0.538, 13.53, 0.797, 0.351 },
	},
	{ id = SMGS, level = 0.13, -- smg
		{ "Emberskull", 0.05, 0.337, 0.533, 0.542, 0.797, 0.215 },
		{ "Duskwing", 1.494, 0.337, 0.45, 1.986, 0.797, 0.406 },
		{ "Voidbloom", 2.938, 0.337, 0.519, 3.43, 0.797, 0.48 },
		{ "Splatter", 4.382, 0.337, 0.474, 4.874, 0.797, 0.459 },
	},
	{ id = SMGS, level = 0.24, -- shotgun
		{ "Watcher", 5.826, 0.947, 0.521, 6.928, 0.797, 0.327 },
		{ "Requiem", 7.88, 0.947, 0.528, 8.982, 0.797, 0.338 },
		{ "Hexwood", 9.934, 0.947, 0.53, 11.036, 0.797, 0.383 },
		{ "Heartstoker", 11.988, 0.947, 0.567, 13.09, 0.797, 0.463 },
	},
	{ id = RIFLES, level = 0.17, -- rifle
		{ "Nightorb", 0.05, 0.447, 0.518, 0.652, 0.797, 0.396 },
		{ "Girder", 1.604, 0.447, 0.46, 2.206, 0.797, 0.301 },
		{ "JadeCourt", 3.158, 0.447, 0.482, 3.76, 0.797, 0.35 },
		{ "Ciphercube", 4.712, 0.447, 0.462, 5.314, 0.797, 0.389 },
	},
	{ id = RIFLES, level = 0.26, -- sniper
		{ "Skylance", 6.266, 1.247, 0.487, 7.668, 1.097, 0.271 },
		{ "Stormtalon", 8.92, 1.247, 0.495, 10.322, 1.097, 0.366 },
		{ "Sunbow", 11.574, 1.247, 0.548, 12.976, 1.097, 0.342 },
		{ "Voltstag", 14.228, 1.247, 0.561, 15.63, 1.097, 0.371 },
	},
	{ id = HEAVY, level = 0.16, -- machine gun
		{ "Hellstring", 0.05, 0.417, 0.567, 0.622, 0.797, 0.419 },
		{ "Rotlantern", 1.574, 0.417, 0.511, 2.146, 0.797, 0.417 },
		{ "Dynamo", 3.098, 0.417, 0.497, 3.67, 0.797, 0.236 },
		{ "Bonesaw", 4.622, 0.417, 0.538, 5.194, 0.797, 0.414 },
	},
	{ id = HEAVY, level = 0.07, gap = 0.36, -- flamethrower: one long breath at a time
		{ "Drakefire", 6.146, 0.617, 0.372, 6.918, 0.597, 0.299 },
		{ "Onifire", 7.67, 0.617, 0.418, 8.442, 0.597, 0.35 },
		{ "Hellforge", 9.194, 0.617, 0.323, 9.966, 0.597, 0.264 },
		{ "Hexcat", 10.718, 0.617, 0.284, 11.49, 0.597, 0.261 },
	},
}

local Sounds = {}
for _, gun in Guns do
	for _, s in ipairs(gun) do
		Sounds["shot_" .. s[1]] = { level = gun.level, vary = 0.05, gap = gun.gap, { gun.id, s[2], s[3], s[4] } }
		Sounds["fx_" .. s[1]] = { level = 0.05, vary = 0.03, gap = 0.1, { gun.id, s[5], s[6], s[7] } }
	end
end
return Sounds
