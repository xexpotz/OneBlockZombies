-- Made by tools/make_rig_module.py from the Blender rig. Sizes in studs.
-- neutral = the turn that brings a posed limb back to the family stance (x, y, z, w).
local rigs = {
	Abomination = {
		height = 12.00,
		box = Vector3.new(9.60, 12.00, 8.40),
		neutral = { ArmL1 = { -0.1862, -0.0211, 0.1120, 0.9759 }, ArmR1 = { -0.1862, 0.0211, -0.1120, 0.9759 } },
	},
	Armored = { height = 6.60, box = Vector3.new(5.28, 6.60, 4.62), neutral = {} },
	AshProspector = {
		height = 6.40,
		box = Vector3.new(3.20, 6.40, 2.88),
		neutral = {
			ArmL1 = { -0.4405, -0.0295, 0.0585, 0.8954 },
			ArmR1 = { -0.0942, 0.0062, -0.0647, 0.9934 },
			LegL1 = { -0.1025, 0.0000, -0.0002, 0.9947 },
			LegR1 = { 0.1033, 0.0000, 0.0002, 0.9947 },
		},
	},
	Brute = { height = 7.50, box = Vector3.new(6.00, 7.50, 5.62), neutral = {} },
	Burrower = {
		height = 5.20,
		box = Vector3.new(4.16, 5.20, 3.90),
		neutral = {
			ArmL1 = { -0.4420, -0.0291, 0.0545, 0.8949 },
			ArmR1 = { -0.0943, 0.0063, -0.0644, 0.9934 },
			LegL1 = { -0.1029, -0.0001, -0.0001, 0.9947 },
			LegR1 = { 0.1029, 0.0001, 0.0001, 0.9947 },
		},
	},
	CinderGuard = {
		height = 6.40,
		box = Vector3.new(5.12, 6.40, 4.80),
		neutral = {
			ArmL1 = { -0.0647, -0.0070, 0.1052, 0.9923 },
			ArmR1 = { -0.0647, 0.0070, -0.1052, 0.9923 },
			LegL1 = { 0.0582, 0.0001, 0.0001, 0.9983 },
			LegR1 = { -0.0583, -0.0001, -0.0001, 0.9983 },
		},
	},
	CoalMiner = {
		height = 6.40,
		box = Vector3.new(3.20, 6.40, 2.88),
		neutral = {
			ArmL1 = { -0.0171, -0.0003, 0.0196, 0.9997 },
			ArmR1 = { -0.2944, 0.0063, -0.0179, 0.9555 },
			LegL1 = { 0.0847, 0.0000, 0.0002, 0.9964 },
			LegR1 = { -0.0855, 0.0000, -0.0002, 0.9963 },
		},
	},
	Corsair = {
		height = 4.40,
		box = Vector3.new(4.84, 4.40, 3.08),
		neutral = {
			ArmL1 = { -0.0638, -0.0071, 0.1057, 0.9923 },
			ArmR1 = { -0.0638, 0.0071, -0.1057, 0.9923 },
			LegL1 = { 0.0578, -0.0001, -0.0001, 0.9983 },
			LegR1 = { -0.0587, 0.0001, 0.0001, 0.9983 },
		},
	},
	Crawler = { height = 3.60, box = Vector3.new(3.96, 3.60, 2.52), neutral = {} },
	Exploder = {
		height = 3.80,
		box = Vector3.new(4.18, 3.80, 2.66),
		neutral = {
			ArmL1 = { -0.0170, -0.0003, 0.0196, 0.9997 },
			ArmR1 = { -0.2895, 0.0061, -0.0215, 0.9569 },
			LegL1 = { 0.0844, -0.0002, -0.0002, 0.9964 },
			LegR1 = { -0.0857, 0.0001, 0.0002, 0.9963 },
		},
	},
	FieldMedic = {
		height = 6.40,
		box = Vector3.new(3.07, 6.40, 2.88),
		neutral = {
			ArmL1 = { -0.4468, -0.0284, 0.0546, 0.8925 },
			ArmR1 = { -0.0946, 0.0062, -0.0644, 0.9934 },
			LegL1 = { -0.1029, -0.0001, -0.0002, 0.9947 },
			LegR1 = { 0.1029, 0.0002, 0.0001, 0.9947 },
		},
	},
	FireChief = {
		height = 7.00,
		box = Vector3.new(5.60, 7.00, 4.90),
		neutral = {
			ArmL1 = { -0.0648, -0.0068, 0.1046, 0.9924 },
			ArmR1 = { -0.0648, 0.0068, -0.1046, 0.9924 },
			LegL1 = { 0.0582, 0.0001, 0.0001, 0.9983 },
			LegR1 = { -0.0583, -0.0001, -0.0001, 0.9983 },
		},
	},
	FrostWarden = { height = 8.00, box = Vector3.new(4.00, 8.00, 3.60), neutral = {} },
	HiveMonarch = {
		height = 9.00,
		box = Vector3.new(4.50, 9.00, 4.05),
		neutral = {
			ArmL1 = { -0.0649, -0.0064, 0.1035, 0.9925 },
			ArmR1 = { -0.0649, 0.0064, -0.1035, 0.9925 },
			LegL1 = { 0.0580, 0.0000, 0.0001, 0.9983 },
			LegR1 = { -0.0585, 0.0000, -0.0001, 0.9983 },
		},
	},
	HiveMother = {
		height = 9.00,
		box = Vector3.new(9.90, 9.00, 6.30),
		neutral = { ArmL1 = { -0.1869, -0.0209, 0.1116, 0.9758 }, ArmR1 = { -0.1869, 0.0209, -0.1116, 0.9758 } },
	},
	FingerBearer = {
		height = 13.00,
		box = Vector3.new(10.40, 13.00, 9.75),
		neutral = { ArmL1 = { -0.1864, -0.0210, 0.1117, 0.9759 }, ArmR1 = { -0.1864, 0.0210, -0.1117, 0.9759 } },
	},
	Jumper = {
		height = 6.00,
		box = Vector3.new(2.88, 6.00, 2.70),
		neutral = {
			ArmL1 = { -0.0170, -0.0003, 0.0196, 0.9997 },
			ArmR1 = { -0.2893, 0.0062, -0.0211, 0.9570 },
			LegL1 = { 0.0850, 0.0002, 0.0001, 0.9964 },
			LegR1 = { -0.0851, -0.0002, -0.0002, 0.9964 },
		},
	},
	Quarantine = {
		height = 7.00,
		box = Vector3.new(3.36, 7.00, 3.15),
		neutral = {
			ArmL1 = { -0.0638, -0.0070, 0.1055, 0.9923 },
			ArmR1 = { -0.0638, 0.0070, -0.1055, 0.9923 },
			LegL1 = { 0.0582, 0.0001, 0.0001, 0.9983 },
			LegR1 = { -0.0583, -0.0001, -0.0001, 0.9983 },
		},
	},
	RiotWalker = {
		height = 6.00,
		box = Vector3.new(4.80, 6.00, 4.20),
		neutral = {
			ArmL1 = { -0.4408, -0.0292, 0.0560, 0.8954 },
			ArmR1 = { -0.0942, 0.0062, -0.0645, 0.9934 },
			LegL1 = { -0.1029, -0.0001, -0.0001, 0.9947 },
			LegR1 = { 0.1029, 0.0002, 0.0001, 0.9947 },
		},
	},
	Runner = {
		height = 4.80,
		box = Vector3.new(3.60, 4.80, 3.12),
		neutral = {
			ArmL1 = { -0.0171, -0.0003, 0.0196, 0.9997 },
			ArmR1 = { -0.2930, 0.0059, -0.0206, 0.9559 },
			LegL1 = { 0.0851, 0.0001, 0.0001, 0.9964 },
			LegR1 = { -0.0851, -0.0001, -0.0001, 0.9964 },
		},
	},
	Screamer = { height = 8.20, box = Vector3.new(3.94, 8.20, 3.69), neutral = {} },
	ShockTrooper = {
		height = 5.60,
		box = Vector3.new(4.20, 5.60, 3.64),
		neutral = {
			ArmL1 = { -0.0646, -0.0070, 0.1050, 0.9923 },
			ArmR1 = { -0.0646, 0.0070, -0.1050, 0.9923 },
			LegL1 = { 0.0582, 0.0001, 0.0001, 0.9983 },
			LegR1 = { -0.0583, -0.0001, -0.0001, 0.9983 },
		},
	},
	Spitter = { height = 6.00, box = Vector3.new(4.50, 6.00, 3.90), neutral = {} },
	SporeRunner = {
		height = 2.80,
		box = Vector3.new(3.08, 2.80, 1.96),
		neutral = {
			ArmL1 = { -0.4466, -0.0285, 0.0542, 0.8926 },
			ArmR1 = { -0.0946, 0.0062, -0.0643, 0.9934 },
			LegL1 = { -0.1023, 0.0001, 0.0002, 0.9948 },
			LegR1 = { 0.1035, -0.0001, -0.0001, 0.9946 },
		},
	},
	ToxicKing = {
		height = 13.00,
		box = Vector3.new(9.75, 13.00, 8.45),
		neutral = { ArmL1 = { -0.1864, -0.0210, 0.1118, 0.9759 }, ArmR1 = { -0.1864, 0.0210, -0.1118, 0.9759 } },
	},
	ToxicSpitter = {
		height = 6.40,
		box = Vector3.new(4.80, 6.40, 4.16),
		neutral = {
			ArmL1 = { -0.4424, -0.0290, 0.0551, 0.8947 },
			ArmR1 = { -0.0943, 0.0062, -0.0644, 0.9934 },
			LegL1 = { -0.1029, -0.0001, -0.0001, 0.9947 },
			LegR1 = { 0.1029, 0.0001, 0.0001, 0.9947 },
		},
	},
	VaultBreaker = {
		height = 7.20,
		box = Vector3.new(5.76, 7.20, 5.04),
		neutral = {
			ArmL1 = { -0.0171, -0.0003, 0.0196, 0.9997 },
			ArmR1 = { -0.2943, 0.0060, -0.0198, 0.9555 },
			LegL1 = { 0.0850, 0.0002, 0.0001, 0.9964 },
			LegR1 = { -0.0851, -0.0002, -0.0001, 0.9964 },
		},
	},
	VoidColossus = {
		height = 15.00,
		box = Vector3.new(7.20, 15.00, 6.75),
		neutral = { ArmL1 = { -0.1869, -0.0210, 0.1117, 0.9758 }, ArmR1 = { -0.1869, 0.0210, -0.1117, 0.9758 } },
	},
	VoidReaper = {
		height = 13.00,
		box = Vector3.new(6.50, 13.00, 5.85),
		neutral = { ArmL1 = { -0.1862, -0.0212, 0.1124, 0.9758 }, ArmR1 = { -0.1862, 0.0212, -0.1124, 0.9758 } },
	},
	Walker = {
		height = 5.20,
		box = Vector3.new(4.16, 5.20, 3.90),
		neutral = {
			ArmL1 = { -0.0171, -0.0003, 0.0196, 0.9997 },
			ArmR1 = { -0.2933, 0.0057, -0.0209, 0.9558 },
			LegL1 = { 0.0850, 0.0002, 0.0001, 0.9964 },
			LegR1 = { -0.0851, -0.0002, -0.0001, 0.9964 },
		},
	},
}
-- Every curse stands this much bigger than its model was made. Config grows their reach to match.
for _,r in rigs do
	r.height*=1.25
	r.box*=1.25
end

rigs.Sukuna=rigs.FingerBearer
rigs.Mahito=rigs.VoidColossus
rigs.Jogo=rigs.ToxicKing
rigs.Naoya=rigs.VoidColossus
return rigs
