local S=require(game.ReplicatedStorage.Shared.Sorcerer)
local Mobs=require(script.Parent.Mobs)
local C=require(game.ReplicatedStorage.Shared.Config)
local Progress=require(script.Parent.Progress)
local L={}
local function dress(char,active)
 local old=char:FindFirstChild("GojoUniform")
 if old then old:Destroy() end
 for _,p in char:GetDescendants() do
  if p:IsA("BasePart") or p:IsA("Decal") then
   local saved=p:GetAttribute("BeforeGojo")
   if saved~=nil then
    p.Transparency=saved
    p:SetAttribute("BeforeGojo",nil)
   end
  end
 end
 if not active then return end
 for _,p in char:GetDescendants() do
  if (p:IsA("BasePart") and (p.Parent==char or p:FindFirstAncestorOfClass("Accessory"))) or p:IsA("Decal") then
   p:SetAttribute("BeforeGojo",p.Transparency)
   p.Transparency=1
  end
 end
 S.outfit(char,false)
end
L.dress=dress
function L.spawn(player,char,d)
 d.shield=0
 player:SetAttribute("Gojo",d.gojo==true)
 if d.gojo then dress(char,true) end
 if not player:HasAppearanceLoaded() then
  local connection
  connection=player.CharacterAppearanceLoaded:Connect(function(ready)
   connection:Disconnect()
   if ready==char and d.gojo and char.Parent then dress(char,true) end
  end)
 end
end
function L.install(Do,data,parts,Sync)
 function Do.hero(player,id)
  local d=data[player]
  local char=parts(player)
  if not char or (id~="Gojo" and id~="Survivor") or os.clock()<(d.swap or 0) then return end
  local on=id=="Gojo"
  if on==(d.gojo==true) then return end
  if on and Progress.best(player)<C.GojoNight then return end
  d.swap=os.clock()+.5
  player:SetAttribute('HeroSwap',workspace:GetServerTimeNow()+.5)
  d.gojo=on
  d.shield=0
  dress(char,on)
  player:SetAttribute("Gojo",on)
 end
 function Do.technique(player,i,dir)
  local d=data[player]
  if not d.gojo or type(i)~="number" or not S.moves[i] or typeof(dir)~="Vector3" or not (math.abs(dir.Magnitude-1)<.01) then return end
  local char,root=parts(player)
  if not char or not char:FindFirstChild("Head") then return end
  local now=os.clock()
  local m=S.moves[i]
  d.cooldowns=d.cooldowns or {}
  if now<(d.casting or 0) or now<(d.cooldowns[i] or 0) then return end
  local landing
  local hum=char:FindFirstChildOfClass("Humanoid")
  if i==6 then
   if now<(d.noStep or 0) then return end
   local forward=Vector3.new(dir.X,0,dir.Z)
   if forward.Magnitude<.05 then return end
   forward=forward.Unit
   local params=RaycastParams.new()
   params.FilterType=Enum.RaycastFilterType.Include
   params.FilterDescendantsInstances={workspace.World}
   local wall=workspace:Blockcast(root.CFrame,Vector3.new(1.9,3,1.9),forward*m.range,params)
   local height=hum.HipHeight+root.Size.Y/2
   local overlap=OverlapParams.new()
   overlap.FilterType=params.FilterType
   overlap.FilterDescendantsInstances={workspace.World}
   for distance=wall and wall.Distance-.25 or m.range,3,-1 do
    local floor=workspace:Raycast(root.Position+forward*distance+Vector3.yAxis*2,-Vector3.yAxis*10,params)
    if floor and floor.Normal.Y>.72 and floor.Instance.CanCollide then
     local p=floor.Position+Vector3.yAxis*(height+.12)
     if #workspace:GetPartBoundsInBox(CFrame.new(p),Vector3.new(2,math.min(5,height*1.9),2),overlap)==0 then landing=p break end
    end
   end
   if not landing then
    if now>=(d.noStep or 0) then d.noStep=now+1 Sync:FireClient(player,"technique",{player,0}) end
    return
   end
  end
  d.casting=now+(i==3 and .85 or .46)
  d.cooldowns[i]=now+m.cd
  player:SetAttribute("Technique"..i,workspace:GetServerTimeNow()+m.cd)
  local origin=char.Head.Position
  local target=origin
  if i==1 then
   local params=RaycastParams.new()
   params.FilterType=Enum.RaycastFilterType.Include
   params.FilterDescendantsInstances={workspace.World,Mobs.folder}
   local hit=workspace:Raycast(origin,dir*m.range,params)
   target=hit and hit.Position or origin+dir*26
  elseif i==3 then
   target=origin+dir*m.range
  elseif i==4 then
   d.shield=now+m.duration
  elseif i==6 then
   char:PivotTo(CFrame.new(landing)*root.CFrame.Rotation)
   root.AssemblyLinearVelocity=Vector3.zero
   target=char.Head.Position
  elseif i==7 then
   hum.Health=math.min(hum.MaxHealth,hum.Health+m.heal)
  end
  Sync:FireAllClients("technique",{player,i,origin,target,dir})
  if i==4 or i>=6 then return end
  task.wait(({.29,.22,.62,0,.38})[i])
  if data[player]~=d or not d.gojo or parts(player)~=char then return end
  now=os.clock()
  for _,mob in Mobs.list do
   if mob.spec.animal or mob.state=="fall" or mob.state=="rise" or now<(mob.immune or 0) then continue end
   local center=mob.pos+Vector3.yAxis*mob.box.Size.Y*.5
   local delta=center-target
   if i==3 then
    local along=(center-origin):Dot(dir)
    if along<0 or along>m.range then continue end
    delta=center-(origin+dir*along)
   end
   if delta.Magnitude>m.radius then continue end
   local flat=Vector3.new(delta.X,0,delta.Z)
   local push
   if i==1 then push=-flat*6
   elseif i==2 then push=(flat.Magnitude>.01 and flat.Unit or Vector3.xAxis)*76 end
   Mobs.damage(mob,m.damage,player,push)
   if i==5 and Mobs.list[mob.box] then
    local duration=mob.spec.boss and 2 or m.duration
    mob.box:SetAttribute("VoidUntil",workspace:GetServerTimeNow()+duration)
    Mobs.freeze(mob,duration)
   end
  end
 end
end
return L
