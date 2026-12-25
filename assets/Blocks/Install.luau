-- Studio Command Bar, edit mode. Select the imported BlockSet model only.
local size = 4
local atlas = "" -- optional fallback e.g. rbxassetid://123456
local storage = game:GetService("ServerStorage")
assert(not storage:FindFirstChild("OBZBlocks"), "OBZBlocks already exists. Preserve it before installing another set.")
local expected = {"Stone","Granite","PolishedGranite","Diorite","PolishedDiorite","Andesite","PolishedAndesite","Deepslate","CobbledDeepslate","PolishedDeepslate","Calcite","Tuff","GrassBlock","Dirt","CoarseDirt","Podzol","CrimsonNylium","WarpedNylium","Cobblestone","OakPlanks","SprucePlanks","BirchPlanks","JunglePlanks","AcaciaPlanks","DarkOakPlanks","CrimsonPlanks","WarpedPlanks","Bedrock","Sand","RedSand","Gravel","GoldOre","DeepslateGoldOre","IronOre","DeepslateIronOre","CopperOre","CoalOre","NetherGoldOre","OakLog","SpruceLog","BirchLog","JungleLog","AcaciaLog","DarkOakLog","CrimsonStem"}
local found = {}
local function scan(m)
    if not m:IsA("MeshPart") then return end
    assert(table.find(expected,m.Name), "Unexpected mesh "..m.Name)
    assert(not found[m.Name], "Duplicate "..m.Name)
    found[m.Name] = m
end
for _, root in ipairs(game:GetService("Selection"):Get()) do
    scan(root)
    for _, child in ipairs(root:GetDescendants()) do scan(child) end
end
local folder = Instance.new("Folder")
folder.Name = "OBZBlocks"
for i, name in ipairs(expected) do
    local source = assert(found[name], "Missing "..name)
    local part = source:Clone()
    local surface = part:FindFirstChildOfClass("SurfaceAppearance")
    if surface then
        pcall(function() surface.ResampleMode = Enum.ResamplerMode.Pixelated end)
        if atlas ~= "" then surface:Destroy() end
    end
    if atlas ~= "" then part.TextureID = atlas end
    assert(part.TextureID ~= "" or part:FindFirstChildOfClass("SurfaceAppearance"), "Missing atlas on "..name)
    part.Anchored = true
    part.CanCollide = true
    part.Size = Vector3.one * size
    part.Position = Vector3.zero
    part:SetAttribute("BlockIndex",i)
    part.Parent = folder
end
folder.Parent = storage
print("Installed 45 templates in ServerStorage.OBZBlocks")
