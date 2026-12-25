-- Shared client cache. Keep spatial streaming on, request each distinct asset once.
local Provider=game:GetService("ContentProvider")
local RS=game:GetService("ReplicatedStorage")
local Cache={done=false,total=0,finished=0,missed=0}
-- ViewportFrames use the artist's base colour map without waiting for packed PBR maps.
Cache.maps={
 lmg="rbxassetid://105603936926488",shotgun="rbxassetid://103479764921762",flamer="rbxassetid://116486200155090",smg="rbxassetid://113646377210997",sniper="rbxassetid://119926986669163",rifle="rbxassetid://71604691778761",revolver="rbxassetid://84981235285069",pistol="rbxassetid://122357047261711",
 Abductor="rbxassetid://117965728505207",
 Bonesaw="rbxassetid://128487488525578",
 Ciphercube="rbxassetid://113739165899503",
 Dragonblade="rbxassetid://126577162401140",
 Drakefire="rbxassetid://129253914032983",
 Duskwing="rbxassetid://111013007566231",
 Dynamo="rbxassetid://97321480000712",
 Emberskull="rbxassetid://95551487839991",
 Girder="rbxassetid://75439645183878",
 Gravehand="rbxassetid://119670474668833",
 Heartstoker="rbxassetid://131487923525167",
 Hellforge="rbxassetid://79087458727523",
 Hellstring="rbxassetid://139743702218377",
 Hexcat="rbxassetid://132011170364738",
 Hexwood="rbxassetid://131049998402234",
 Hornet="rbxassetid://93355124612571",
 JadeCourt="rbxassetid://95680223169758",
 Nightorb="rbxassetid://83767847400365",
 Onifire="rbxassetid://139945986832562",
 Requiem="rbxassetid://90208628101711",
 Riftclaw="rbxassetid://116495619077800",
 Rotlantern="rbxassetid://86735818942821",
 Skylance="rbxassetid://89512143581731",
 Snowkeeper="rbxassetid://117816105478134",
 Splatter="rbxassetid://129976496778515",
 Stormtalon="rbxassetid://90641521034443",
 Sunbow="rbxassetid://89370058403076",
 Sunclaw="rbxassetid://115296124300925",
 Voidbloom="rbxassetid://75848667366578",
 Voltstag="rbxassetid://127361603637773",
 Watcher="rbxassetid://81980609173054",
 Wishfire="rbxassetid://113443628852492",
}
local meshes,colors={},{}
local function swatch(body,id)
 local copy=body:Clone()
 copy:ClearAllChildren()
 copy.TextureID=id
 copy.Anchored=true
 return copy
end
function Cache.warm(cover)
 local stage=Instance.new("ViewportFrame")
 stage.Size=UDim2.fromOffset(256,128)
 stage.BackgroundTransparency=1
 stage.ZIndex=1
 local cam=Instance.new("Camera")
 cam.CFrame=CFrame.new(0,0,10)
 cam.FieldOfView=27
 cam.Parent=stage
 stage.CurrentCamera=cam
 stage.Parent=cover
 local i=0
 for id,body in colors do
  local copy=swatch(body,id)
  copy.Size=Vector3.new(.85,.8,.4)
  copy.CFrame=CFrame.new((i%8-3.5)*1.1,(math.floor(i/8)-2)*.9,0)
  copy.Parent=stage
  i+=1
  if i%8==0 then task.wait() end
 end
 task.wait(.32)
 stage:Destroy()
end
local state={}
local function request(ids)
 local batch={}
 for _,id in ids do
  if not state[id] or state[id]=="failed" then
   state[id]="busy"
   table.insert(batch,id)
  end
 end
 if #batch==0 then return end
 local failed={}
 local ok=pcall(function()
  local objects={}
  for _,id in batch do
   local source=meshes[id]
   if colors[id] then
    table.insert(objects,swatch(colors[id],id))
   elseif source then
    local copy=source:Clone()
    copy:ClearAllChildren()
    if copy:IsA("MeshPart") then copy.TextureID="" else copy.TextureId="" end
    table.insert(objects,copy)
   else
    local image=Instance.new("ImageLabel")
    image.Image=id
    table.insert(objects,image)
   end
  end
  Provider:PreloadAsync(objects,function(id,status)
   if status~=Enum.AssetFetchStatus.Success then failed[id:match("%d+") or id]=true end
  end)
  for _,obj in objects do obj:Destroy() end
 end)
 for _,id in batch do
  state[id]=(not ok or failed[id:match("%d+") or id]) and "failed" or "ready"
 end
end
local function collect(model,add)
 for _,p in model:GetDescendants() do
  if p:IsA("MeshPart") then meshes[p.MeshId]=p add(p.MeshId) add(p.TextureID)
  elseif p:IsA("SpecialMesh") then meshes[p.MeshId]=p add(p.MeshId) add(p.TextureId)
  elseif p:IsA("Decal") then add(p.Texture) end
 end
end
function Cache.ensure(model,skin)
 local ids={}
 local function add(id) if id and id~="" then table.insert(ids,id) end end
 collect(model,add)
 add(Cache.maps[skin])
 for attempt=1,2 do
  request(ids)
  local ready=true
  for _,id in ids do if state[id]~="ready" then ready=false break end end
  if ready then return true end
  task.wait(.35*attempt)
 end
 return false
end
local function load()
 if not game:IsLoaded() then game.Loaded:Wait() end
 local queue,seen={},{}
 local function add(id)
  if id and id~="" and not seen[id] then
   seen[id]=true
   table.insert(queue,id)
  end
 end
 local skins=RS:WaitForChild("GunSkins")
 for name,id in Cache.maps do
  local m=skins:FindFirstChild(name) or RS:WaitForChild("Guns"):FindFirstChild(name)
  if m and m:FindFirstChild("Body") then colors[id]=m.Body end
  add(id)
 end
 for _,name in {"Guns","MidnightForms","OBZBlocks","GunSkins","ScenerySamples"} do
  local folder=RS:WaitForChild(name,5)
  if folder then collect(folder,add) end
 end
 Cache.total=#queue
 local nextIndex=1
 local remaining=3
 for _=1,remaining do
  task.spawn(function()
   while nextIndex<=#queue do
    local i=nextIndex
    nextIndex+=24
    local ids={table.unpack(queue,i,math.min(i+23,#queue))}
    request(ids)
    Cache.finished+=#ids
    task.wait()
   end
   remaining-=1
   if remaining==0 then
    local retry={}
    for _,id in queue do if state[id]=="failed" then table.insert(retry,id) end end
    if #retry>0 then task.wait(.45) request(retry) end
    for _,id in queue do if state[id]~="ready" then Cache.missed+=1 end end
    Cache.done=true
    script:SetAttribute("Missing",Cache.missed)
    script:SetAttribute("Loaded",Cache.total-Cache.missed)
   end
  end)
 end
end
task.defer(load)
return Cache