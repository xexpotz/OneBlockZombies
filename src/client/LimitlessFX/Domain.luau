-- Local pocket sky. Keep the real simulation, camera, characters and curse rigs.
local D={}
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Tween=game:GetService("TweenService")
local me=Players.LocalPlayer
local V,F,A=Vector3.new,CFrame.new,CFrame.Angles
local rgb=Color3.fromHex
local tau=2*math.pi
local active
local function ease(o,t,to)
 Tween:Create(o,TweenInfo.new(t,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),to):Play()
end
local function part(folder,cf,size,color,alpha)
 local p=Instance.new("Part")
 p.Anchored=true p.CastShadow=false p.CanQuery=false p.CanTouch=false p.CanCollide=false
 p.Size=size p.CFrame=cf p.Material=Enum.Material.Neon p.Color=rgb(color)
 p.Transparency=alpha or 0 p.Parent=folder
 return p
end
local function mist(p,tint,width,height,alpha,rotation)
 local b=Instance.new("BillboardGui")
 b.Size=UDim2.fromScale(width,height) b.LightInfluence=0 b.Adornee=p b.Parent=p
 local im=Instance.new("ImageLabel")
 im.BackgroundTransparency=1 im.Image="rbxasset://textures/particles/smoke_main.dds"
 im.ImageColor3=rgb(tint) im.ImageTransparency=alpha im.Rotation=rotation
 im.Size=UDim2.fromScale(1,1) im.Parent=b
end
local function sky(folder,origin,dir,ring,surge,low)
 local rand=Random.new(923)
 local function r(a,b) return rand:NextNumber(a,b) end
 local f=V(dir.X,0,dir.Z)
 if f.Magnitude<.04 then f=Vector3.new(0,0,-1) end
 local axis=CFrame.lookAt(origin,origin+f.Unit)
 for _,angle in {A(0,0,0),A(0,math.pi,0),A(0,math.pi/2,0),A(0,-math.pi/2,0),A(math.pi/2,0,0),A(-math.pi/2,0,0)} do
  part(folder,axis*angle*F(0,0,-218),V(438,438,1),"01010a")
 end
 local palette={"6084ff","a2ebff","fbfaff","cd93ff","ffffff"}
 for j=1,(low and 290 or 640) do
  local a=r(0,tau)
  local y=j%3==0 and math.sin(a*2)*.21+r(-.14,.14) or r(-1,1)
  local rad=math.sqrt(1-y*y)
  local pos=axis:PointToWorldSpace(V(math.cos(a)*rad,y,math.sin(a)*rad)*r(72,184))
  local size=r(.09,.43)
  local p=part(folder,F(pos),Vector3.one*size,palette[j%5+1],r(.02,.55))
  if j%17==0 then
   part(folder,F(pos),V(.09,1.55,.09),"bdedff",.18)
   part(folder,F(pos),V(1.2,.09,1.2),"ecf4ff",.18)
  end
 end
 for j=1,(low and 32 or 74) do
  local a=j*2.4
  local pt=axis*F(math.cos(a)*150,math.sin(a*2)*30+r(-15,15),math.sin(a)*150)
  local p=part(folder,pt,Vector3.one,"01010a",1)
  mist(p,({"224aff","4c26ca","0a9ddd","9674f8"})[j%4+1],r(64,130),r(23,59),r(.52,.83),r(-32,32))
 end
 -- Distant event horizon with a white photon ring and a tilted accretion disk.
 local center=axis:PointToWorldSpace(V(14,19,-108))
 local face=CFrame.lookAt(center,origin)
 local core=part(folder,face,Vector3.one*42,"000001")
 core.Shape=Enum.PartType.Ball
 surge(folder,core,20,nil,4.64)
 for j=1,5 do
  ring(folder,face,22+j*.65,({"ffffff","b9edff","749aff","6827ff","3525ad"})[j],j==1 and 1.15 or .4,5.2)
 end
 for j=1,10 do
  local a=face*A(0,0,-.18)*A(1.36,0,0)*A(0,0,j*2.4)
  ring(folder,a,28+2.8*j,({"ffd6ff","5f86ff","d9fbff","ae65ef"})[j%4+1],r(.3,1.7),5.2,2.3,.14,5.2)
 end
 for j=1,(low and 30 or 64) do
  local a=face*A(0,0,j*2.4)
  local p=part(folder,a*F(r(25,52),0,-4),Vector3.one,"ffffff",1)
  mist(p,j%3==0 and "3ebfff" or "5844fc",r(18,48),r(14,38),.62,j*39%360)
 end
 -- Information streams converge behind the trapped targets.
 for j=1,(low and 34 or 76) do
  local ray=face*A(0,0,j*2.4)
  local a=ray:PointToWorldSpace(V(r(22,30),0,0))
  local b=ray:PointToWorldSpace(V(r(80,152),0,r(82,140)))
  local length=(a-b).Magnitude
  local w=r(.06,.27)
  local p=part(folder,CFrame.lookAt((a+b)/2,a),V(w,w,length),({"ff53a1","ffa3e4","e3eeff","895aff"})[j%4+1],r(.07,.47))
  ease(p,r(.56,1.4),{Transparency=.97,Size=V(.04,.04,length)})
 end
 for j=1,(low and 32 or 82) do
  local a=axis*A(0,j*2.4,0)
  local pos=a*F(0,r(-18,17),-r(32,68))
  local p=part(folder,pos,Vector3.one,"ffffff",1)
  mist(p,j%4==0 and "f995ec" or "518aff",r(5,17),r(.15,.85),r(.28,.75),r(-16,16))
  ease(p,5,{CFrame=pos*F(r(-12,12),r(-3,3),0)})
 end
 -- Float fine points through the foreground in every viewing direction.
 local base=part(folder,F(origin),V(86,52,86),"01010a",1)
 local e=Instance.new("ParticleEmitter")
 e.Texture="rbxasset://textures/sparkle.png" e.Rate=0 e.LightEmission=1 e.LightInfluence=0
 e.Color=ColorSequence.new(rgb("bafaff"),rgb("b389ff"))
 e.Size=NumberSequence.new(.17) e.Speed=NumberRange.new(.6,2.6)
 e.Lifetime=NumberRange.new(3.8,5) e.Parent=base e:Emit(low and 90 or 240)
end
function D.open(who,origin,dir,ring,surge)
 local camera=workspace.CurrentCamera
 local char=me.Character
 local root=char and char:FindFirstChild("HumanoidRootPart")
 if not root or (who~=me and (root.Position-origin).Magnitude>38) then return end
 if active then active() end
 local owner=who.Character
 local folder=Instance.new("Folder")
 folder.Name="UnlimitedVoid" folder.Parent=camera
 local old,links,marked,tiles={},{},{},{}
 local grade
 local done=false
 local function close()
  if done then return end
  done=true active=nil
  for _,c in links do c:Disconnect() end
  for o,pair in old do
   if o.Parent and o[pair[1]]==pair[3] then o[pair[1]]=pair[2] end
  end
  if grade then grade:Destroy() end
  folder:Destroy()
 end
 active=close
 task.delay(5.08,close)
 local function change(o,k,value)
  if old[o] or o[k]==value then return end
  old[o]={k,o[k],value} o[k]=value
 end
 grade=Instance.new("ColorCorrectionEffect")
 grade.Name="Crossing" grade.Brightness=.3 grade.TintColor=rgb("ffcafa")
 grade.Parent=camera
 game:GetService("Debris"):AddItem(grade,5.12)
 local lighting=game:GetService("Lighting")
 local function mask(o)
  if o:IsDescendantOf(camera) or o:IsDescendantOf(workspace.Terrain) then return end
  local actor=o:FindFirstAncestorOfClass("Model")
  while actor do
   if Players:GetPlayerFromCharacter(actor) or actor:GetAttribute("VoidActor") then return end
   actor=actor:FindFirstAncestorOfClass("Model")
  end
  if o:IsA("BasePart") or o:IsA("Decal") then
   change(o,"LocalTransparencyModifier",1)
  elseif o:IsA("SurfaceGui") or o:IsA("BillboardGui") or o:IsA("Beam") or o:IsA("Trail") or o:IsA("Light") or o:IsA("Highlight") or o:IsA("ParticleEmitter") then
   change(o,"Enabled",false)
  end
 end
 local function boundary(p)
  if not p:IsA("BasePart") or not p.CanCollide or (p.Position-origin).Magnitude>48 then return end
  local size=p.Size
  local top=part(folder,p.CFrame*F(0,size.Y/2,0),V(size.X,.04,size.Z),"152563",.78)
  local edge=Instance.new("SelectionBox")
  edge.Adornee=top edge.LineThickness=.018 edge.Color3=rgb("5687e4") edge.Transparency=.56 edge.Parent=top
  tiles[p]=top
 end
 local function mark()
  local mobs=workspace:FindFirstChild("Mobs")
  if not mobs then return end
  for _,box in mobs:GetChildren() do
   local untilTime=box:GetAttribute("VoidUntil")
   if untilTime and untilTime>workspace:GetServerTimeNow() and not marked[box] then
    local a=part(folder,box.CFrame,Vector3.one,"ffffff",1)
    marked[box]=a
    local light=Instance.new("PointLight")
    light.Range=10 light.Color=rgb("669eff") light.Brightness=2 light.Parent=a
    for j=1,2 do
     local trail=ring(folder,box.CFrame*A(1.3,j*.38,j*3),box.Size.X*.72+.6,"aaeeff",.085,5,5,.16,4)
     trail.Parent=a
    end
   end
  end
 end
 local function begin()
  local low=game:GetService("UserInputService").TouchEnabled
  sky(folder,origin,dir,ring,surge,low)
  for _,o in lighting:GetChildren() do
   if o:IsA("Atmosphere") then change(o,"Density",0) change(o,"Haze",0) change(o,"Glare",0) end
  end
  change(lighting,"FogEnd",100000)
  change(lighting,"Ambient",rgb("8ba9fb"))
  change(lighting,"OutdoorAmbient",rgb("a2bbff"))
  for _,o in workspace:GetDescendants() do mask(o) end
  table.insert(links,workspace.DescendantAdded:Connect(function(o)
   if done or o:IsDescendantOf(camera) then return end
   mask(o)
   if o.Parent==workspace:FindFirstChild("World") then boundary(o) end
  end))
  local world=workspace:FindFirstChild("World")
  if world then for _,p in world:GetChildren() do boundary(p) end end
  ease(grade,.33,{Brightness=-.025,Contrast=.08,TintColor=rgb("cedcff")})
  local t0=os.clock()
  local nextCheck=0
  table.insert(links,Run.Heartbeat:Connect(function()
   if done then return end
   local age=os.clock()-t0
   if not root.Parent or not owner or not owner.Parent or me.Character~=char or who.Character~=owner or workspace.CurrentCamera~=camera or not folder.Parent or (root.Position-origin).Magnitude>44 or (char:FindFirstChildOfClass("Humanoid") and char:FindFirstChildOfClass("Humanoid").Health<=0) then close() return end
   if age<nextCheck then return end
   nextCheck=age+.09
   if age<1 then mark() end
   for box,a in marked do
    if not box.Parent or box:GetAttribute("State")=="dead" or workspace:GetServerTimeNow()>=(box:GetAttribute("VoidUntil") or 0) then
     a:Destroy() marked[box]=nil
    end
   end
   for p,top in tiles do if not p.Parent then top:Destroy() tiles[p]=nil end end
  end))
  task.delay(4.73,function()
   if not done then ease(grade,.24,{Brightness=.25,TintColor=rgb("eadfff")}) end
  end)
 end
 local ok,err=pcall(begin)
 if not ok then close() warn("Unlimited Void: ",err) end
end
return D
