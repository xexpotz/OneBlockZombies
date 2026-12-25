-- The 45 pixel block models and two kinds of leaves (ReplicatedStorage.OBZBlocks) and which game block each one draws.
-- A block that is not listed here keeps its look from Look.Blocks and PixelArt.
-- The picture sits in each MeshPart's TextureID. Don't add a SurfaceAppearance: with one, every block drew plain grey.
-- The leaf sprays ("Tuft") are 0.02 see-through, which is what cuts out the gaps in their picture.
local folder = game:GetService("ReplicatedStorage"):WaitForChild("OBZBlocks")
local Set = {}

-- Eight colours from each model's side, dark to light, for the chips that fly off it.
Set.Colors = {
Stone="6264667072747f81837f81837f81838d8f918d8f919b9d9f",
Granite="6f44388755468755469c67569c6756b07c69b07c69c79a87",
PolishedGranite="784a3c8755468755469c67569c67569c6756b07c69c0907d",
Diorite="8d8d90adadafadadafc6c6c8c6c6c8dcdcdddcdcddf0f0f0",
PolishedDiorite="a4a4a8bcbcbfbcbcbfcacacccacacccacaccd6d6d8e6e6e7",
Andesite="6b6e6d7b7e7d898c8b898c8b898c8b989b9a989b9aaaadab",
PolishedAndesite="6e70707c7f7e898c8b989b9a989b9a989b9a989b9aa8abaa",
Deepslate="2b2c31393a40393a40484a51484a51575961575961686a73",
CobbledDeepslate="1c1d211c1d2127282d393a40393a40484a51575961686a73",
PolishedDeepslate="2e2e34393a40393a40484a51484a51484a51484a5164666f",
Calcite="c4c5bfd3d4ced3d4cedfe0dadfe0dae9eae5e9eae5f4f4f0",
Tuff="4b4e475c60585c60586c70686c70686c70687d817890948a",
GrassBlock="5a3c266e4b306e4b30835b3b835b3b5d9c3a976c48ab7f58",
Dirt="5a3c266e4b306e4b30835b3b835b3b976c48976c48ab7f58",
CoarseDirt="4a32206042286042287755367755367755368f6a47a9835d",
Podzol="48311f5a3c26734b206e4b30835b3b835b3b976c48ab7f58",
CrimsonNylium="3f14186d0f145a1e2286161a742b2e742b2ea01f21bb2c2a",
WarpedNylium="3f14185a1e225a1e22742b2e742b2e8a3a3b1b867d269d90",
Cobblestone="3f41423f4142515354686a6b7a7c7d8b8d8e9c9e9fb0b2b2",
OakPlanks="6a4f2a8f6f3f947645a5834db2945fb8955bc6a56ad3b57c",
SprucePlanks="35240f4f372062462a62462a73543473543494724b94724b",
BirchPlanks="8c7746b09a63af9c68c2ad74d2be85d2be85ddcb95e8d9a8",
JunglePlanks="5f3a2785573e9b694c9b694cae7b5bac7f61ba9074cfa081",
AcaciaPlanks="662c108f431fa45228a45228b76133b76133c67141d58454",
DarkOakPlanks="1a0e052c1a0c392312392312472d18472d1855382065452a",
CrimsonPlanks="3212234c20365e2a455e2a45713555713555834265975378",
WarpedPlanks="0f35371b4f50236364286b6a2d77762d7776398a874b9f99",
Bedrock="17181a17181a31323531323555575a55575a7c7e81a3a5a7",
Sand="cbb983d7c793e0d2a1e0d2a1e0d2a1e0d2a1e8dcaff1e8c4",
RedSand="a34f16b35a1cc06524c06524c06524c06524cb722fd9853f",
Gravel="4b46444b46445b565368625f7b75728d88848d88849f9a96",
GoldOre="4f50516264667072747f81837f81838d8f91f0b429ffd95a",
DeepslateGoldOre="2b2c3136373c393a40484a51575961575961f0b429fff6c2",
IronOre="4f50516264667072747f81837f81838d8f919b9d9fe8bfa2",
DeepslateIronOre="2b2c3136373c393a40484a51484a51575961a8765ae8bfa2",
CopperOre="4f50516264667072747f81837f81838d8f918d8f91f09c6c",
CoalOre="25272a4547486061637072747f81837f81838d8f919b9d9f",
NetherGoldOre="3f14185a1e225a1e22742b2e742b2e8a3a3bf0b429ffd95a",
OakLog="3226163f2f1b5240276651346651347a63427a63427a6342",
SpruceLog="1a100820140a2d1d103b28173b28174a34204a34205a412a",
BirchLog="2b2a28c3c1b8d6d4cbe4e3dce4e3dce4e3dcefeee9f8f7f3",
JungleLog="30260e3c30124d3f1a4d3f1a5f4f245f4f2471602f71602f",
AcaciaLog="3c3a364b48445c59546d6a646d6a647e7b747e7b74908d85",
DarkOakLog="1711091d150b291e1136281836281844332044332053402a",
CrimsonStem="2f0a123b0d175213206a1b296a1b29842634842634842634",
Leaves="1f47142b5e1b2b5e1b3a77253a77254c91304c913062ab3e",
CryptBricks="1f1830291f43372a5a43356843356843356852427c604f8f",
 MushCap="7d1717971c1caa2020c22a22c22a22c22a22d24a4ae9d9d0",
 PurpleLeaves="33154f471f6b471f6b5f2d8a5f2d8a7a3fab7a3fab9757c9",
}

-- block id in the game -> model. Materials use "build_" and the name in Materials.
Set.Model = {
	dirt = "Dirt",
	grass = "GrassBlock",
	log = "OakLog",
	planks = "OakPlanks",
	stone = "Cobblestone", -- its name in the game is Cobblestone
	coalore = "CoalOre",
	ironore = "IronOre",
	build_crimson_log = "CrimsonStem",
	leaves = "Leaves", -- see-through, with sprays that stick out (child "Tuft")
	purpleleaf = "PurpleLeaves",
	mushcap = "MushCap",
	cryptbricks = "CryptBricks",
	prop = "OakPlanks", -- only for the chips that fly off
}
for _, name in {
	"Stone", "Granite", "Polished Granite", "Diorite", "Polished Diorite", "Andesite", "Polished Andesite",
	"Deepslate", "Cobbled Deepslate", "Polished Deepslate", "Calcite", "Tuff", "Coarse Dirt", "Podzol",
	"Crimson Nylium", "Warped Nylium", "Spruce Planks", "Birch Planks", "Jungle Planks", "Acacia Planks",
	"Dark Oak Planks", "Crimson Planks", "Warped Planks", "Bedrock", "Sand", "Red Sand", "Gravel", "Gold Ore",
	"Deepslate Gold Ore", "Deepslate Iron Ore", "Copper Ore", "Nether Gold Ore", "Spruce Log", "Birch Log",
	"Jungle Log", "Acacia Log", "Dark Oak Log",
} do
	Set.Model["build_" .. name:gsub(" ", "_"):lower()] = name:gsub(" ", "")
end

-- A fresh 4 x 4 x 4 copy of a model by its own name, or nil when it is missing.
function Set.mesh(name)
	local t = folder:FindFirstChild(name)
	return t and t:Clone()
end
-- The same for a block id. nil = draw it the old way.
function Set.part(id)
	local name = Set.Model[id]
	local p = name and Set.mesh(name)
	if p then
		p.Name = id
	end
	return p
end
function Set.has(id)
	return Set.Model[id] ~= nil and folder:FindFirstChild(Set.Model[id]) ~= nil
end
function Set.color(id)
	local list = Set.Colors[Set.Model[id]]
	local i = math.random(0, 7) * 6
	return Color3.fromHex(list:sub(i + 1, i + 6))
end
return Set
