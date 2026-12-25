local FX={}
local Domain=require(script:WaitForChild("Domain"))
local Tween=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local Sound=require(script.Parent.Sound)
local me=game.Players.LocalPlayer
local v,cf,ang,hex=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local one=Vector3.one
local tau=2*math.pi
local function tween(o,t,props,style)
 Tween:Create(o,TweenInfo.new(t,style or Enum.EasingStyle.Quad,Enum.EasingDirection.Out),props):Play()
end
local function make(parent,c,pos,size,alpha,block)
 local p=Instance.new("Part")
 p.Name="Limitless"
 p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false p.CastShadow=false
 p.Material=Enum.Material.Neon p.Color=hex(c) p.Transparency=alpha or 0
 p.Shape=block and Enum.PartType.Block or Enum.PartType.Ball
 p.Size=size p.CFrame=pos p.Parent=parent
 return p
end
local function glow(p,c,r)
 local light=Instance.new("PointLight")
 light.Color=hex(c) light.Range=r light.Brightness=3 light.Parent=p
end
local function ring(parent,frame,r,c,w,life,spin,radial,span)
 local p=make(parent,c,frame,one*.08,1)
 local last
 local n=span and 10 or 16
 local step=(span or tau)/n
 for j=0,n do
  local a=j*step
  local att=Instance.new("Attachment")
  att.CFrame=ang(0,0,a)*cf(r*(1+(radial or 0)*j/n),0,0)*ang(0,0,math.pi/2)
  att.Parent=p
  if last then
   local beam=Instance.new("Beam")
   beam.Attachment0=last beam.Attachment1=att
   beam.Width0=w*(span and (1-(j-1)/n) or 1)
   beam.Width1=w*(span and (1-j/n) or 1)
   beam.Color=ColorSequence.new(hex(c))
   beam.LightEmission=.16 beam.LightInfluence=0 beam.Brightness=1.32
   beam.CurveSize0=r*step/3 beam.CurveSize1=beam.CurveSize0
   beam.Transparency=NumberSequence.new(.08) beam.Segments=5 beam.FaceCamera=true
   beam.Parent=p
  end
  last=att
 end
 Debris:AddItem(p,life)
 if spin then tween(p,life,{CFrame=frame*ang(0,0,spin)},Enum.EasingStyle.Linear) end
 return p
end
local Void=require(script:WaitForChild("VaultVoid"))
local Arts=require(script:WaitForChild("VaultAbilities"))
local sprites="rbxasset://textures/particles/"
Arts.Textures.glow_soft=sprites.."forcefield_glow_main.dds"
Arts.Textures.flash_hot="rbxasset://textures/sparkle.png"
Arts.Textures.spark_streak=sprites.."SquareParticle.png"
Arts.Textures.spark_square=sprites.."SquareParticle.png"
Arts.Textures.smoke_puff=sprites.."smoke_main.dds"
local function surge(folder,at,radius,tint,life)
 local anchor=Instance.new("Attachment")
 anchor.Parent=at
 local h=Void.VoidOrbCharge(anchor,{radius=radius,tint=tint and hex(tint),parent=folder,ribbons=6})
 task.delay(life,function() h:Cancel() end)
end
local function impact(folder,pos,color,scale)
 Void.VoidImpact(cf(pos),{parent=folder,tint=hex(color),airburst=true,scale=scale,streaks=12})
end
local function line(folder,a,b,width,c,duration)
 local gap=(a-b).Magnitude
 if gap<.01 then return end
 local p=make(folder,c,CFrame.lookAt(a,b)*cf(0,0,-gap/2),v(width,width,gap),.16,true)
 tween(p,duration,{Transparency=1,Size=v(.01,.01,gap)})
 Debris:AddItem(p,duration+.02)
end
local function gather(folder,target)
 -- Pull loose chips in on curved paths while keeping the actual map intact.
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Include
 params.FilterDescendantsInstances={workspace:FindFirstChild("World")}
 for j=1,math.floor(18*Void.Config.quality) do
  local f=cf(target)*ang(0,j*2.4,0)
  local probe=(f*cf(0,6,-math.random(4,14))).Position
  local hit=workspace:Raycast(probe,-Vector3.yAxis*17,params)
  local start=hit and hit.Position or probe-Vector3.yAxis*6
  local p=make(folder,"647fa4",cf(start)*ang(j,3*j,j),v(.6,.4,.5)*(.45+math.random()),0,true)
  p.Material=Enum.Material.SmoothPlastic
  if hit then p.Color=hit.Instance.Color:Lerp(hex("5794cd"),.32) end
  local d=.12+math.random()*.14
  tween(p,d,{CFrame=cf(start:Lerp(target,.35)+f.RightVector*2+Vector3.yAxis*3)*ang(j,1,j)})
  task.delay(d,function()
   tween(p,.22,{CFrame=cf(target)*ang(2,j,3),Size=one*.05},Enum.EasingStyle.Linear)
  end)
  Debris:AddItem(p,d+.23)
 end
end
local function horizon(folder,a)
 local colors={"ff56b0","cba3ff","ffe2ff","8848ff"}
 for j=1,math.floor(62*Void.Config.quality) do
  local f=a*ang(0,0,j*2.4)
  local r=math.random(19,47)
  local p=(f*cf(r,0,math.random(14,26))).Position
  line(folder,p,a.Position,j%7==0 and .15 or .048,colors[j%4+1],.24+math.random()*.33)
 end
end
function FX.play(who,i,origin,target,dir)
 local camera=workspace.CurrentCamera
 if (origin-camera.CFrame.Position).Magnitude>175 and (target-camera.CFrame.Position).Magnitude>125 then return end
 local folder=Instance.new("Folder") folder.Name="GojoFX" folder.Parent=camera
 Debris:AddItem(folder,5.6)
 local function halo(p,c,r)
  local gui=Instance.new("BillboardGui")
  gui.Size=UDim2.fromScale(r,r)
  gui.LightInfluence=0
  gui.Parent=p
  local im=Instance.new("ImageLabel")
  im.Size=UDim2.fromScale(1,1)
  im.Image="rbxasset://textures/particles/forcefield_glow_main.dds"
  im.BackgroundTransparency=1
  im.ImageColor3=hex(c)
  im.ImageTransparency=.25
  im.Parent=gui
 end
 local function pulse(pos,c,r,t,alpha)
  local p=make(folder,c,cf(pos),one*.12,alpha or .45)
  tween(p,t,{Size=one*r,Transparency=1}) Debris:AddItem(p,t)
 end
 local function streak(a,b,c,width,time)
  local delta=b-a
  if delta.Magnitude<.01 then return end
  local p=make(folder,c,CFrame.lookAt(a,b),v(width,width,math.min(2,delta.Magnitude*.41)),.08,true)
  tween(p,time,{CFrame=p.CFrame+delta,Transparency=1,Size=one*.015}) Debris:AddItem(p,time)
 end
 local function rays(pos,r,c,pull,count)
  for k=1,count do
   local a=cf(pos)*ang(0,tau*k/count,0)*ang(math.sin(7*k)*.48,0,0)
   local tip=(a*cf(0,0,-r*(.6+.4*math.random()))).Position
   streak(pull and tip or pos,pull and pos or tip,c,.066,.33+math.random()*.32)
  end
 end
 local aim=CFrame.lookAt(origin,origin+dir)
 local first=who==me and (origin-camera.CFrame.Position).Magnitude<2
 local function socket(x,y,z)
  if first then return camera.CFrame*cf(.84,-.53,-2.6) end
  return aim*cf(x,y,z)
 end
 Sound.play(i==2 and "swing" or "lock",origin)
 if i==1 then
  local a=socket(0,-.62,-1.55)
  local core=make(folder,"54ffff",a,one*.55)
  surge(folder,core,.39,"06cdff",.32)
  task.delay(.1,gather,folder,target)
  glow(core,"009aff",10) halo(core,"00bfff",4)
  for j=1,7 do ring(folder,a*ang(.42*j,.35*j,j),.27+j*.068,j%2==0 and "35cfff" or "dfffff",.085,.35,2.96,1.6,4) end
  task.wait(.18)
  tween(core,.13,{Position=target,Size=one*1.6})
  task.wait(.12)
  Sound.play("bang",target)
  local well=make(folder,"caffff",cf(target),one*1.2)
  halo(well,"009aff",8)
  for j=1,3 do
   local shell=make(folder,({"00cfff","007cff","0624ff"})[j],cf(target),one*(2.55+j*.63),.47+j*.09)
   tween(shell,.54,{Size=one*(3.5+j*.8),Transparency=1})
   Debris:AddItem(shell,.56)
  end
  surge(folder,well,1.22,"00baff",.49)
  tween(well,.64,{Size=one*.03,Transparency=1})
  Debris:AddItem(well,.85)
  rays(target,14,"76edff",true,37)
  for j=1,8 do ring(folder,cf(target)*ang(j*.76,.5,j),.89+.18*j,j%2==0 and "247cff" or "acffff",.21,.67,3,1.8,4.8) end
  tween(core,.61,{Size=one*.06,Transparency=1}) Debris:AddItem(core,.65)
 elseif i==2 then
  local a=socket(.21,-.28,-1.3)
  local core=make(folder,"ff0a19",a,one*.22)
  surge(folder,core,.18,"ff1529",.17)
  glow(core,"ff001c",8) halo(core,"ff0418",1.93)
  ring(folder,a,.132,"ff9288",.015,.24)
  task.wait(.22)
  Debris:AddItem(core,.18)
  impact(folder,origin,"ff1837",.73)
  for j=1,18 do
   local f=aim*ang(0,j*tau/18,0)
   local y=math.random()*3-1.5
   line(folder,(f*cf(0,y,-2)).Position,(f*cf(0,y,-math.random(11,21))).Position,.08,j%3==0 and "fff0dd" or "ff1439",.19)
  end
  Sound.play("bang",origin)
  pulse(origin,"ff2335",41,.42,.66)
  rays(origin,23,"ff5667",false,38)
  for j=1,3 do ring(folder,cf(origin)*ang(math.pi/2,.1,j*.1),j*5.6,"ff2234",.18,.18+j*.065) end
 elseif i==3 then
  local a=socket(.57,-.18,-1.84)
  for _,s in {-1,1} do
   local c=s==1 and "ff173c" or "088cff"
   local p=make(folder,c,a*cf(s*1.27,s*.42,0),one*(s==1 and .31 or .43))
   glow(p,c,7)
   tween(p,.38,{CFrame=a,Size=one*.18},Enum.EasingStyle.Sine) Debris:AddItem(p,.4)
  end
  task.wait(.35)
  local light=make(folder,"ffffff",a,one*.24)
  surge(folder,light,.44,"a647ff",.23)
  glow(light,"a54cff",15) halo(light,"dc6aff",5)
  Debris:AddItem(light,.34)
  for _,r in {.49,1.33} do
   ring(folder,a,r,"ffc3ff",.021,.36,1.1)
   for k=1,23 do
    local p=make(folder,"f1acff",a*ang(0,0,k*tau/23)*cf(r,0,0),one*(.02+.04*math.random()))
    tween(p,.42,{Size=one*.01,Transparency=1})
    Debris:AddItem(p,.43)
   end
  end
  for j=1,5 do
   local p=make(folder,"ffdbff",a*ang(0,0,j*.628),v(1.35,.023,.025),0,true)
   tween(p,.32,{Transparency=1}) Debris:AddItem(p,.34)
  end
  task.wait(.27)
  Sound.play("bang",origin)
  -- The damage query spans the full line on this frame.
  for j=1,9 do
   local offset=(aim*ang(0,0,j*tau/9)).RightVector*(j==1 and 0 or 1.7+math.random()*2)
   line(folder,a.Position+offset*.15,target+offset,j==1 and .47 or .095,j==1 and "fff5ff" or "dd6aff",.24)
  end
  local orb=make(folder,"891bfc",a,one*.5)
  surge(folder,orb,2.15,"ab3aff",.37)
  glow(orb,"ad19ff",18) halo(orb,"ad37ff",17)
  tween(orb,.39,{Position=target,Size=one*10},Enum.EasingStyle.Linear)
  for j=1,7 do
   local r=ring(folder,a*ang(j,.7,j),2+j*.37,"eeacff",.19,.45,nil,.21,5.3)
   tween(r,.39,{CFrame=r.CFrame.Rotation+target},Enum.EasingStyle.Linear)
  end
  for k=1,9 do task.delay(k*.039,pulse,origin+dir*(k*10),"a654ff",10,.38,.72) end
  task.wait(.39)
  impact(folder,target,"b136ff",1.05)
  orb:Destroy() rays(target,13,"e796ff",false,27)
 elseif i==4 then
  local char=who.Character
  if not char then return end
  local shield=Arts.Shield(char,{radius=3.15,duration=4,element="ice"})
  for j=1,8 do
   if not char.Parent or not who:GetAttribute("Gojo") then shield:Destroy() break end
   local pos=char:GetPivot().Position
   ring(folder,cf(pos)*ang(math.pi/2,.1,j),2.56,"8cffff",.029,.49,1.5,.04,2.28)
   for k=1,6 do
    local frame=cf(pos)*ang(0,k*tau/6+j*.33,0)
    local h=math.random()*3-1
    local p=make(folder,"9dfaff",frame*cf(0,h,-5),one*.092)
    tween(p,.45,{CFrame=frame*cf(0,h,-2.3),Transparency=.54},Enum.EasingStyle.Quart)
    Debris:AddItem(p,.51)
   end
   task.wait(.49)
  end
 elseif i==5 then
  local inside=who==me or (who.Character and me.Character and (me.Character:GetPivot().Position-origin).Magnitude<=38)
  if inside then horizon(folder,aim*cf(0,0,-30)) end
  task.wait(.38)
  Sound.play("night",origin)
  if inside then
   Domain.open(who,origin,dir,ring,surge)
  else
   pulse(origin,"583ac9",76,.57,.83)
   ring(folder,cf(origin)*ang(math.pi/2,0,0),38,"bea3ff",.19,5,2)
  end
 elseif i==6 then
  Arts.Teleport(cf(origin),cf(target),{element="ice",delay=.09,scale=.85})
  for j=1,21 do
   local offset=v(math.random()*2-1,math.random()*5-4,math.random()-.5)
   streak(origin+offset,target+offset,"64dfff",.067,.22+math.random()*.17)
  end
  for j=0,2 do
   local p=make(folder,"46baff",cf(origin:Lerp(target,j*.39)-v(0,1.4,0)),v(1.7,5,1.3),.56)
   tween(p,.32,{Size=v(.04,5,.04),Transparency=1}) Debris:AddItem(p,.34)
  end
 else
  if who.Character then Arts.Heal(who.Character,{duration=1.05,scale=.87}) end
  for j=1,26 do
   local pos=origin+v(math.sin(j)*1.34,-4,math.cos(j)*1.34)
   streak(pos,pos+v(0,4+math.random(),0),"84ffd0",.062,1.11)
  end
  pulse(origin,"63ffd0",6,.68,.7)
 end
end
return FX
