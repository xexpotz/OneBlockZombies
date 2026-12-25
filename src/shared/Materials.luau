-- Original 16-pixel building materials. Shared definitions for loot, drops and held items.
-- family = which sounds the block makes: the step_, dig_ and break_ entries in Config.Sounds.
local M={}
local function add(name,color,pattern,family,hp)
 local id="build_"..name:gsub(" ","_"):lower()
 M[id]={name=name,color=color,pattern=pattern,family=family,hp=hp}
end
for name,c in {White="e9e9dc",Orange="e37725",Magenta="b846ba",["Light Blue"]="50add9",Yellow="f5c138",Lime="82bd33",Pink="ed8ba4",Gray="495051",["Light Gray"]="a3a19c",Cyan="189694",Purple="783ca8",Blue="393e96",Brown="794928",Green="526927",Red="ae3028",Black="25242b"} do
 for _,v in {{"Wool","knit","wool",4},{"Concrete","smooth","stone",11},{"Concrete Powder","grain","sand",5},{"Terracotta","clay","stone",9},{"Glazed Terracotta","glaze","stone",11}} do
  add(name.." "..v[1],c,v[2],v[3],v[4])
 end
end
for name,c in {Spruce="81512b",Birch="dac691",Jungle="b17553",Acacia="b9512b",["Dark Oak"]="50321e",Mangrove="853b34",Cherry="e4aba3",["Pale Oak"]="c9c5ba",Oak="b88950",Crimson="773253",Warped="246b66"} do
 for _,v in {{"Planks","boards"},{"Log","bark"},{"Wood","wood"}} do
  if name~="Oak" or v[2]=="wood" then add(name.." "..v[1],c,v[2],"wood",7) end
 end
 add("Stripped "..name.." Log",c,"stripped","wood",8)
end
for name,c in {Granite="a16c59",Diorite="ccc7c3",Andesite="898989",Blackstone="332c3a",Basalt="454450",Deepslate="52525b",Tuff="696e67"} do
 add(name,c,"grain","stone",12)
 add("Polished "..name,c,"tile","stone",13)
end
for name,c in {["Stone Bricks"]="888984",["Mossy Stone Bricks"]="636f4b",["Deepslate Bricks"]="44434c",Bricks="ac5843",["Nether Bricks"]="45212a",["Red Nether Bricks"]="712521",["Prismarine Bricks"]="65a995",["End Stone Bricks"]="d7d491",["Mud Bricks"]="916542",["Quartz Bricks"]="ddd9cf",["Tuff Bricks"]="5d6559",["Deepslate Tiles"]="35333c"} do add(name,c,"brick","stone",13) end
for name,c in {Gold="f4c941",Diamond="44dcd8",Iron="cfcfcf",Copper="bd694e",Emerald="21be67",Netherite="403941",Redstone="b71b17",Coal="29272d",Lapis="2649a4",Quartz="ebe4da",Amethyst="a26cd0"} do add(name.." Block",c,"metal",({Coal="stone",Lapis="stone",Quartz="stone",Amethyst="glass"})[name] or "metal",17) end
for name,c in {Gold="efbc3b",Diamond="5ededa",Copper="d47a4b",Lapis="2e54c5",Redstone="df2216"} do add(name.." Ore",c,"ore","stone",17) end
for name,c in {Sand="dbc98b",["Red Sand"]="b9632a",Gravel="827a76",Mud="514445",Clay="9babb5",Snow="f0faff",["Soul Sand"]="674635",Netherrack="802f33",["End Stone"]="e3dfab",Obsidian="302243",Prismarine="518f86",["Dark Prismarine"]="29534f",["Packed Ice"]="88aede",["Blue Ice"]="4272c9",["Moss Block"]="58782f",["Coarse Dirt"]="81543d"} do
 local family=({Sand="sand",["Red Sand"]="sand",["Soul Sand"]="sand",Snow="snow",["Moss Block"]="grass",["Packed Ice"]="glass",["Blue Ice"]="glass",Gravel="gravel",Mud="gravel",Clay="gravel",["Coarse Dirt"]="gravel"})[name] or "stone"
 add(name,c,"grain",family,7)
end
-- Blocks that came with the 45 models and were not in the game yet. late = they join the loot lists
-- after all the others, so nothing that was already there moves to another phase.
for name,v in {Stone={"757575","stone",12},["Cobbled Deepslate"]={"4d4d51","stone",13},Calcite={"d7dbd4","stone",9},Podzol={"6f502d","grass",6},["Crimson Nylium"]={"990007","stone",8},["Warped Nylium"]={"138479","stone",8},Bedrock={"525252","stone",30}} do
 add(name,v[1],"grain",v[2],v[3])
 M["build_"..name:gsub(" ","_"):lower()].late=true
end
for name,c in {["Deepslate Gold"]="b1b398",["Deepslate Iron"]="ad9898",["Nether Gold"]="d18d7e"} do
 add(name.." Ore",c,"ore","stone",17)
 M["build_"..name:gsub(" ","_"):lower().."_ore"].late=true
end
return M
