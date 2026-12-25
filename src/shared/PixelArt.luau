-- Sampled 16 x 16 colour grids from the supplied inventory sheet.
local grids=require(script.Parent:WaitForChild("Pixels"))
local Set=require(script.Parent:WaitForChild("BlockSet"))
local Art={}

-- Our own 16 x 16 pictures for items the sheet has no right one for. One letter = one colour.
local drawn={
 leather={{d="4f2512",m="99502d",l="b5683a",h="cf8550",s="7b3b20"},{
  "................",
  "...ddd....ddd...",
  "..dhlld..dllsd..",
  "..dlhlmddmllsd..",
  "...dlllllllmd...",
  "...dllhllllsd...",
  "...dlhllllmsd...",
  "....dlllmlsd....",
  "....dllllmsd....",
  "...dllllmlmsd...",
  "...dlhlllmlsd...",
  "..dllllmmlmssd..",
  "..dlllmddmlssd..",
  "..dmmsd..dmssd..",
  "...ddd....ddd...",
  "................",
 }},
 key={{d="6e4207",g="f5c542",h="fff0a0",s="c98a1c"},{
  "................",
  ".........ddddd..",
  "........dhhggsd.",
  "........dhd.dgd.",
  "........dg...sd.",
  "........dgd.dsd.",
  "........dgggssd.",
  ".......dggdddd..",
  "......dggd......",
  ".....dggd.......",
  "....dhgd........",
  "...dhggsd.......",
  "..dhgdgsd.......",
  "..dggsdd........",
  "..dsdgsd........",
  "...d.dd.........",
 }},
 bandage={{d="5f5b55",w="f2efe8",s="c9c3b8",r="d8323c"},{
  "................",
  "................",
  ".....dddddd.....",
  ".....d....d.....",
  "..dddddddddddd..",
  ".dwwwwwwwwwwwsd.",
  ".dwwwwwrrwwwwsd.",
  ".dwwwwwrrwwwwsd.",
  ".dwwwrrrrrrwwsd.",
  ".dwwwrrrrrrwwsd.",
  ".dwwwwwrrwwwwsd.",
  ".dwwwwwrrwwwwsd.",
  ".dwwwwwwwwwwwsd.",
  ".dssssssssssssd.",
  "..dddddddddddd..",
  "................",
 }},
 ammo={{d="262c17",o="566235",l="76854b",s="3f4926",b="f2b84a",h="ffe2a0",c="b5651d"},{
  "................",
  "...c...c...c....",
  "..hbc.hbc.hbc...",
  "..hbc.hbc.hbc...",
  "..hbc.hbc.hbc...",
  ".ddddddddddddd..",
  ".dllllllllllod..",
  ".dlooooooooosd..",
  ".dloobbbbboosd..",
  ".dloobbbbboosd..",
  ".dlooooooooosd..",
  ".dlooooooooosd..",
  ".dsssssssssssd..",
  ".ddddddddddddd..",
  "................",
  "................",
 }},
}
-- axes and shovels, one shape each, in the colours of the pickaxes
local AXE={
  "................",
  "................",
  ".........aa.....",
  "........abca....",
  ".......abcdaef..",
  "......abcddehi..",
  "......acdddei...",
  "......gcddehg...",
  ".......ggehi....",
  "........ehi.....",
  ".......efi......",
  "......ehi.......",
  ".....efi........",
  "....ehi.........",
  "...efi..........",
  "...ii...........",
}
local SHOVEL={
  "................",
  "...........aaa..",
  "..........abcca.",
  ".........abcddg.",
  ".........acdddg.",
  ".........acddg..",
  ".........ehgg...",
  "........ehi.....",
  ".......efi......",
  "......ehi.......",
  ".....efi........",
  "....ehi.........",
  "...efi..........",
  "..ehi...........",
  "..ii............",
  "................",
}
for id,c in {
 wood={a="362810",b="866526",c="745721",d="694f1e",g="20180a"},
 stone={a="484848",b="989898",c="878787",d="7d7d7d",g="181818"},
 iron={a="434343",b="fcfcfc",c="d5d5d5",d="bfbfbf",g="181818"},
 hull={a="4a2a14",b="f0a06a",c="d9824a",d="c66d33",g="24120a"},
} do
 c.e,c.f,c.h,c.i="483515","674d1e","876627","281e0b"
 drawn[id.."axe"],drawn[id.."shovel"]={c,AXE},{c,SHOVEL}
end
for id,d in drawn do
 local out={}
 for _,row in d[2] do
  for i=1,16 do table.insert(out,d[1][row:sub(i,i)] or "......") end
 end
 grids[id]=table.concat(out)
end

local alias={emeraldore="crystal",emberore="crystal",purpleleaf="leaves",rot="dirt",plate="stone",hullpick="ironpick",hullvest="ironvest"}
local vests={ironvest={"33373d","f6f8fa"},hullvest={"1c3231","9fd6cf"}} -- the sheet's vest is gold: dark and light tone
local tint={emeraldore="7cff90",emberore="ff9951",purpleleaf="bb68ff",rot="924658",plate="89b2c0"}
local q={"................","................",".....######.....","....########....","...###....###...","...###....###...",".........####...","........####....",".......####.....","......###.......","......###.......","................","......###.......","......###.......","................","................"}
local function lucky(x,y)
 local edge=math.min(x,y,15-x,15-y)
 if edge==0 then return "b95b08" end
 if (x==1 or x==14) and (y==1 or y==14) then return "fff6ae" end
 if q[y+1]:sub(x+1,x+1)=="#" then return "ffffed" end
 if x>0 and y>0 and q[y]:sub(x,x)=="#" then return "bf5914" end
 if edge==1 then return "ed8912" end
 return ({"ffbd19","ffca32","ffd63e","ffcf29"})[(x*3+y*5+x*y)%4+1]
end
local cache={}
-- Color3 has no * operator, so scale a colour by hand
local function shade(c,r,g,b) return Color3.new(c.R*r,c.G*(g or r),c.B*(b or r)) end
local mats=require(script.Parent:WaitForChild("Materials"))
local function materialPixel(m,face,x,y)
 local bright=1
 if face=="" then
  local u,v=(x+.5)/16,(y+.5)/16
  local a=math.abs(u-.5)
  if v<a*.5 or v>1-a*.5 then return end
  if v<.5-a*.5 then face="Top" x,y=math.floor((v+u*.5-.25)*32),math.floor((v-u*.5+.25)*32)
  else face="Side" bright=u<.5 and .84 or .62 x,y=x*2%16,math.floor((v+a*.5-.5)*32) end
 end
 local c=Color3.fromHex(m.color)
 local t=m.pattern
 local n=((x*83+y*131+x*y*43+x*x*7+y*y*17)%101)/100-.5
 local k=1+n*.3
 local edge=math.min(x,y,15-x,15-y)
 if t=="boards" then k=y%4==3 and .55 or (x+8*(y//4))%16==0 and .64 or 1+n*.12+(y%4==0 and .09 or 0)
 elseif t=="wood" or t=="bark" or t=="stripped" then
  if face=="Top" and t~="wood" then k=.86+edge%2*.24+n*.1
  else k=(t=="stripped" and .97 or .63)+math.sin(x*8+y*.17)*.16+n*.18 end
 elseif t=="glaze" then local a,b=math.abs(x-7.5),math.abs(y-7.5)
  if (a+b)%5<2 then c=c:Lerp(Color3.fromRGB(255,219,136),.62) elseif a*b%7<3 then k=.51 end
 elseif t=="knit" then k=.86+.16*((x+y)%2)+n*.16
 elseif t=="clay" then c=c:Lerp(Color3.fromRGB(155,77,53),.38) k=.94+n*.11
 elseif t=="smooth" then k=.98+n*.05
 elseif t=="tile" or t=="metal" then k=edge==0 and .71 or (x==1 or y==1) and 1.17 or .92+n*.08+(t=="metal" and (x+y)%11<3 and .12 or 0)
 elseif t=="brick" then k=(y%4==3 or (x+(y//4)*4)%8==0) and .53 or 1+n*.18
 elseif t=="ore" and ((x//2)*3+(y//2)*7+x//2*(y//2))%11>2 then c=Color3.fromRGB(108,106,108)
 end
 local v=shade(c,k*bright) return Color3.new(math.clamp(v.R,0,1),math.clamp(v.G,0,1),math.clamp(v.B,0,1))
end
local grain={
 "22331111221144","11332211443322","33211122233311","11224433221122",
 "22221111443322","33111222334411","21122233441122","44332221113344",
 "32114433112222","21122333311442","11223344112233","44221133322211",
 "22233441111222","33221122334411"}
local function sample(id,face,x,y)
 if id=="chest" and face~="" then
  local top=face=="Top"
  if x==0 or x==15 or y==0 or y==15 then return Color3.fromHex(top and "443824" or "302719") end
  if not top and y==5 then return Color3.fromHex("23190f") end
  local k=tonumber(grain[y]:sub(x,x))
  return Color3.fromHex((top and {"986023","ae7229","ba8031","c28c39"} or {"86541b","965f21","a86d27","b57b2c"})[k])
 end
 if mats[id] then return materialPixel(mats[id],face,x,y) end
 if id=="crate" then return Color3.fromHex(lucky(x,y)) end
 local src=grids[(alias[id] or id)..face]
 if not src then return end
 local j=y*16+x
 local col=src:sub(j*6+1,j*6+6)
 if col=="......" then
  -- the coal picture has pinholes in it: close every gap that has coal on all four sides
  if id~="coal" or face~="" then return end
  local row=src:sub(y*96+1,y*96+96)
  local up,down=false,false
  for k=0,15 do
   if src:sub((k*16+x)*6+1,(k*16+x)*6+6)~="......" then up=up or k<y down=down or k>y end
  end
  if up and down and row:sub(1,x*6):find("%x") and row:sub(x*6+7):find("%x") then return Color3.fromHex("34373d") end
  return
 end
 local c=Color3.fromHex(col)
 if vests[id] then return Color3.fromHex(vests[id][1]):Lerp(Color3.fromHex(vests[id][2]),(c.R+c.G+c.B)/3) end
 if id=="hullpick" and x-y>1.3 then return c:Lerp(Color3.fromHex("c66d33"),.6) end
 if tint[id] then
  if id=="emeraldore" or id=="emberore" then
   if c.B>c.R+.09 or c.G>c.R+.1 then c=shade(Color3.fromHex(tint[id]),math.max(.48,c.G)) end
  elseif id=="purpleleaf" then c=shade(Color3.fromHex(tint[id]),c.G)
  else local k=Color3.fromHex(tint[id]) c=shade(c,k.R,k.G,k.B) end
 end
 return c
end
-- One random pixel of a block's side, for chips. nil when the block has no pixel art.
function Art.color(id)
 if Set.has(id) then return Set.color(id) end
 return sample(id,"Side",math.random(0,15),math.random(0,15))
end
local function stripe(parent,x,y,width,height,colors)
 local row=Instance.new("Frame")
 row.BorderSizePixel=0
 row.BackgroundColor3=Color3.new(1,1,1)
 row.Position=UDim2.fromScale(x,y)
 row.Size=UDim2.fromScale(width,height)
 local keys={}
 for i,c in colors do
  if i==1 or colors[i-1]~=c then table.insert(keys,ColorSequenceKeypoint.new((i-1)/#colors,c)) end
  if i==#colors or colors[i+1]~=c then table.insert(keys,ColorSequenceKeypoint.new(i==#colors and 1 or i/#colors-.0001,c)) end
 end
 local g=Instance.new("UIGradient")
 g.Color=ColorSequence.new(keys)
 g.Parent=row
 row.Parent=parent
end
local function tile(id,face,N)
 local key=id..face..N
 if cache[key] then return cache[key] end
 local f=Instance.new("Frame")
 f.BackgroundTransparency=1
 f.Size=UDim2.fromScale(1,1)
 f.Name="Pixels"
 local step=16/N
 for y=0,N-1 do
  local run={}
  for x=0,N do
   local c=x<N and sample(id,face,x*step,y*step)
   if #run==8 or not c then
    if #run>0 then stripe(f,(x-#run)/N,y/N,#run/N,1/N,run) run={} end
   end
   if c then table.insert(run,c) end
  end
 end
 cache[key]=f
 return f
end
function Art.icon(id,parent,dim)
 if Set.has(id) then return end -- its model is the icon
 if not mats[id] and not grids[alias[id] or id] and id~="crate" then return end
 local f=tile(id,"",16):Clone()
 if dim then
  for _,r in f:GetChildren() do r.BackgroundColor3=Color3.fromRGB(16,16,20) end
 end
 f.Parent=parent
 return f
end
local watched=setmetatable({},{__mode="k"})
local dt=0
-- Paint on the next frame instead of the next regular pass.
function Art.refresh() dt=1 end
local faces=Enum.NormalId:GetEnumItems()
local function paint(p,id,face,tiles,N)
 local gui=Instance.new("SurfaceGui")
 gui.Name="PixelFace"
 gui.Face=face
 gui.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
 gui.CanvasSize=Vector2.new(128*tiles,128)
 gui.LightInfluence=1
 gui.MaxDistance=85
 gui.Active=false
 local top=face==Enum.NormalId.Top or face==Enum.NormalId.Bottom
 local template=tile(id,top and "Top" or "Side",N)
 for k=0,tiles-1 do
  local layer=template:Clone()
  layer.Size=UDim2.fromScale(1/tiles,1)
  layer.Position=UDim2.fromScale(k/tiles,0)
  layer.Parent=gui
 end
 gui.Parent=p
 return gui
end
-- Only some rows of a block's side, for a part that is a slice of that block: from = first row, 0 to 15.
function Art.slice(p,id,face,from,rows)
 local gui=paint(p,id,face,1,16)
 gui.CanvasSize,gui.ClipsDescendants=Vector2.new(128,rows*8),true
 gui.Pixels.Size,gui.Pixels.Position=UDim2.fromScale(1,16/rows),UDim2.fromScale(0,-from/rows)
end
local function hideDetail(p,hide)
 for _,a in p:GetChildren() do
  if a:IsA("BasePart") and a.Name=="Part" then a.LocalTransparencyModifier=hide and 1 or 0 end
 end
end
function Art.block(p,id)
 if not p:IsA("BasePart") or p:GetAttribute("BlockIndex") then return end -- the block models bring their own pixels
 local held=id~=nil
 id=id or p.Name
 if id=="LootChest" then id="chest" end
 local terrain=false
 if id=="Part" and p.Size.X>=4 and p.Size.Z>=3.99 then
  id=({["6aa63a"]="grass",["6b4d36"]="dirt",["55595e"]="stone"})[p.Color:ToHex():lower()]
  terrain=true
 end
 if not id or (not mats[id] and not grids[(alias[id] or id).."Side"] and id~="crate") then return end
 if held then
  for _,face in faces do paint(p,id,face,1,16) end
  return true
 end
 if not watched[p] then watched[p]={id=id,terrain=terrain,surfaces={}} end
end
function Art.start(world)
 for _,p in world:GetDescendants() do Art.block(p) end
 world.DescendantAdded:Connect(function(p) if p:IsA("BasePart") then Art.block(p) end end)
 game:GetService("RunService"):BindToRenderStep("VoxelSurfacePass",3100,function(delta)
  dt+=delta
  if dt<.12 then return end
  dt=0
  local cam=workspace.CurrentCamera
  if not cam then return end
  local pos=cam.CFrame.Position
  local candidates={}
  for p,d in watched do
   if not p.Parent then watched[p]=nil continue end
   if p:GetAttribute("Gap") or p:GetAttribute("Lid") then continue end -- hidden for a moment after a break, or an open chest
   local dist=(pos-p.Position).Magnitude
   if dist<62 and (dist<13 or cam.CFrame.LookVector:Dot(p.Position-pos)>0) then
    d.dist=dist
    table.insert(candidates,p)
   end
  end
  table.sort(candidates,function(a,b)return watched[a].dist<watched[b].dist end)
  local used={}
  local budget=150
  for _,p in candidates do
   local d=watched[p]
   local v=p.CFrame:PointToObjectSpace(pos)
   local show=false
   for _,face in faces do
    local dir=Vector3.FromNormalId(face)
    local tiles=dir.X==0 and math.max(1,math.round(p.Size.X/4)) or 1
    if (not d.terrain and d.dist<9 or v:Dot(dir)>math.abs(dir:Dot(p.Size))*.5) and budget>=tiles then
     local detailed=not d.terrain and (d.dist<16 or d.id=="crate" or d.id=="chest" or d.id=="table")
     local n=detailed and 16 or 8
     local entry=d.surfaces[face]
     if not entry or entry.n~=n then
      if entry then entry.gui:Destroy() end
      entry={gui=paint(p,d.id,face,tiles,n),n=n}
      d.surfaces[face]=entry
     end
     used[entry]=true
     show=true
     budget-=tiles
    end
   end
   if not d.terrain and d.id~="chest" and d.id~="plate" and d.hidden~=show then hideDetail(p,show) d.hidden=show end
  end
  for p,d in watched do
   for face,entry in d.surfaces do
    if not used[entry] then entry.gui:Destroy() d.surfaces[face]=nil end
   end
   if not next(d.surfaces) and d.hidden then hideDetail(p,false) d.hidden=false end
  end
 end)
end
-- An item's picture as rows of same-coloured pixels: { x, y, length, colour }, y counted from the bottom.
function Art.runs(id)
 local list={}
 for y=0,15 do
  local last
  for x=0,15 do
   local c=sample(id,"",x,y)
   if c and last and last[1]+last[3]==x and last[4]==c then last[3]+=1
   elseif c then last={x,15-y,1,c} table.insert(list,last) end
  end
 end
 return list
end
return Art
