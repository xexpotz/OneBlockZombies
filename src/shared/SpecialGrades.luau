local geometry = require(script.Parent:WaitForChild("CurseGeometry"))
geometry=require(script.Parent:WaitForChild("Cast"))(geometry)
geometry[20]={"Naoya Cursed",1.03,{}}

local fallbacks={}
for i=0,3 do
 for id,rows in require(script.Parent:WaitForChild("InkForm"..i)) do
  local merged=table.clone(rows)
  if i==3 then
   for _,r in geometry[id][3] do if r[1]=="Body" or r[1]=="Head" then table.insert(merged,r) end end
  end
  fallbacks[id]=merged
 end
end
local cast = { Naoya=20,
 Sukuna=19,Mahito=4,Jogo=5,FingerBearer=3,

 Walker=3,Brute=9,Burrower=9,CinderGuard=5,
 Screamer=14,Jumper=4,FieldMedic=8,Quarantine=4,
 Spitter=6,Runner=4,ToxicSpitter=6,ShockTrooper=5,
 Crawler=10,Exploder=5,SporeRunner=10,Corsair=10,
 Armored=7,RiotWalker=7,FireChief=5,VaultBreaker=12,
 FrostWarden=12,CoalMiner=3,AshProspector=8,HiveMonarch=2,
 VoidColossus=12,ToxicKing=6,HiveMother=10,Abomination=7,VoidReaper=1,
}
local M = {}
local CF,A=CFrame.new,CFrame.Angles
function M.build(v,model,zero,height)
 local id=assert(cast[v.kind],v.kind)
 local def=geometry[id]
 model:SetAttribute("Curse",def[1])
 local scale=height/(id==19 and 6.2 or 6)
 local width=def[2]
 v.form=id
 v.lean=({[1]=-.46,[3]=-.14,[4]=-.22,[5]=-.18,[6]=-.21,[7]=-.15,[9]=-.47,[10]=-.53,[19]=-.08,[20]=-.31})[id] or (v.spec.family=="Crawler" and -.66 or -.34)
 v.spread=({[1]=.59,[3]=.21,[4]=.18,[5]=.13,[6]=.32,[7]=.22,[9]=.31,[10]=.92,[19]=.42,[20]=.26})[id] or .52
 v.tall,v.left,v.bones,v.chain=height,1,{},{}
 local function node(name,parent,x,y,z)
  local pivot=CF(x*scale,y*scale,z*scale)
  local b={name=name,pivot=pivot,parent=v.bones[parent],now=table.clone(zero),turn=CFrame.identity,items={}}
  b.localFrame=b.parent and b.parent.pivot:ToObjectSpace(pivot) or pivot
  v.bones[name]=b
  table.insert(v.chain,b)
 end
 node("Root",nil,0,0,0)
 node("Body","Root",0,2.28,0)
 node("Head","Body",0,4.13,0)
 
 local reach=({1.3,1.13,1.21,1.19,1.06,1.18,1.22,1.22,1.3,1.24,1.16,1.24,1.21,1.19,1.18,1.3,1.21,1.19,1.21,1.21})[id]
 for _,s in {-1,1} do
  local side=s<0 and "L" or "R"
  local arm,leg="Arm"..side,"Leg"..side
  local x=1.18*width
  node(arm.."1","Body",s*x,3.83,0)
  node(arm.."2",arm.."1",s*(x+.36),3.83-.94*reach,-.09)
  node("Hand"..side,arm.."2",s*(x+.45),3.83-1.89*reach,-.37)
  node(leg.."1","Body",s*.48,2.12,0)
  node(leg.."2",leg.."1",s*.61,1.13,-.03)
  node("Foot"..side,leg.."2",s*.61,.36,0)
 end
 local library=game:GetService("ReplicatedStorage"):FindFirstChild("MidnightForms")
 local form=library and library:FindFirstChild(tostring(id))
 if form and #form:GetChildren()==form:GetAttribute('Count') then
  for _,template in form:GetChildren() do
   local b=v.bones[template.Name]
   local part=template:Clone()
   local frame=CF(template:GetAttribute("Center")*scale)*template.CFrame.Rotation
   part.Size=template.Size*scale
   part.CFrame=v.base*CF(0,-v.half,0)*frame
   part.Parent=model
   table.insert(b.items,{part,b.pivot:ToObjectSpace(frame)})
   if not v.mesh or template.Name=="Body" then v.mesh=part end
  end
  return v.mesh
 end
 for _,r in (fallbacks[id] or def[3]) do
  local b=v.bones[r[1]]
  local part=Instance.new("Part")
  part.Name=r[1]
  part.Anchored=true
  part.CanQuery,part.CanTouch,part.CanCollide=false,false,false
  part.CastShadow=r[7]*r[8]>.42
  local metal=r[3]=="m" or (r[3]=="k" and (r[1]=="ArmL1" or r[1]=="ArmR1"))
  part.Material=r[3]=="e" and Enum.Material.Neon or metal and Enum.Material.Metal or Enum.Material.Fabric
  part.Color=Color3.fromHex(r[2])
  part.Size=Vector3.new(r[7],r[8],r[9])*scale
  if r[3]~="k" then
   local mesh=Instance.new("SpecialMesh")
   mesh.MeshType=Enum.MeshType.Sphere
   mesh.Parent=part
  end
  local frame=CF(r[4]*scale,r[5]*scale,-r[6]*scale)*A(0,0,r[10])*A(r[11],r[12],0)
  part.CFrame=v.base*CF(0,-v.half,0)*frame
  part.Parent=model
  table.insert(b.items,{part,b.pivot:ToObjectSpace(frame)})
  if not v.mesh then v.mesh=part end
 end
 return v.mesh
end
-- M.warp(bone, now) is set by the client: how a limb that was just hit is bent and stretched.
local C=require(script.Parent.Config)
-- Wrist paths, with two segment IK from each rig's own shoulder and elbow pivots.
local signs={Mahito={.034,.57,.72},Jogo={.11,.49,1.36},Abomination={.06,.56,-.58},ToxicKing={.085,.53,1.57},FingerBearer={.09,.54,1.86},VoidReaper={.126,.51,1.18},HiveMother={.058,.61,1.1},Sukuna={.05,.6,1.45},VoidColossus={.14,.5,.9},Naoya={.07,.58,.95}}
local function gestures(v,base,now)
 local sign=signs[v.kind]
 if not sign or v.state~="act" or not v.move then return end
 local ult=v.move==C.Moves.ultimate
 if not ult and not v.move.slot then return end
 local t=(now-v.actAt)/(v.wind or v.move.wind)
 local release=math.clamp((t-(ult and .61 or .64))/(ult and .28 or .38),0,1)
 local w=math.clamp(t*5,0,1)*math.clamp((1.22-t)*5,0,1)
 if w==0 then return end
 local b=v.bones
 local h=v.tall
 local out={}
 local sweep=v.move.slot==2 and -1 or 1
 for _,s in {-1,1} do
  local limb=s<0 and "L" or "R"
  local arm="Arm"..limb
  local a,e,f=b[arm.."1"].pivot.Position,b[arm.."2"].pivot.Position,b["Hand"..limb].pivot.Position
  local x,y,roll=sign[1],sign[2],sign[3]
  if not ult then
   x+=.1+.055*math.sin(t*4+s*sweep)
   y+=s*.11*sweep
   roll+=.55*sweep
   local g=math.clamp(t/.64,0,1)
   if v.move.slot==4 then -- hands circle each other, one always leading
    local a=g*g*9+(s<0 and math.pi or 0)
    x+=.05*math.cos(a) y+=.1*math.sin(a) roll+=.5*math.sin(a)
   elseif v.move.slot==5 then -- one palm climbs overhead while the other presses down
    y+=s*.2*g x+=.08*g roll-=s*.7*g
   end
  end
  local dst=Vector3.new(s*(x+release*(.19+.09*sweep)),y+s*.024+release*(.12*sweep-.08),-.29-.105*release)*h
  local d=dst-a
  local l1,l2=(e-a).Magnitude,(f-e).Magnitude
  local len=math.clamp(d.Magnitude,math.abs(l1-l2)+.01,l1+l2-.01)
  local axis=d.Unit
  local along=(l1*l1-l2*l2+len*len)/(2*len)
  local bias=Vector3.new(s,-1,.35)
  local elbow=a+axis*along+(bias-axis*bias:Dot(axis)).Unit*math.sqrt(math.max(0,l1*l1-along*along))
  local wrist=a+axis*len
  local function segment(p,u,q,r)
   return base*CFrame.new(q)*CFrame.fromRotationBetweenVectors((u-p).Unit,(r-q).Unit)
  end
  out[arm.."1"]=segment(a,e,a,elbow)
  out[arm.."2"]=segment(e,f,elbow,wrist)
  out["Hand"..limb]=base*CF(wrist)*A(.17+release*1.25,s*.18,math.pi+s*roll*(1-release)+.09*math.sin(t*9))
 end
 return out,w
end
function M.draw(v,base,parts,frames,gone)
 local now=os.clock()
 local goal,weight=gestures(v,base,now)
 for _,b in v.chain do
  local n=b.name
  local bias=CFrame.identity
  local lean,spread=v.lean,v.spread
  local breath=math.sin(v.t*2.7)
  if n=="Body" then bias=A(lean+breath*.023,0,.032)
  elseif n=="Head" then bias=A(-lean*.72,math.sin(v.t*1.37)*.11,(v.form==4 and -.26 or -.047)+.064*breath)
  elseif n=="ArmL1" then bias=A(-lean+.08,0,-spread-.03*breath)
  elseif n=="ArmR1" then bias=A(-lean+.16,0,spread+.045*breath)
  elseif n=="ArmL2" then bias=A(.28,0,spread+.17)
  elseif n=="ArmR2" then bias=A(.51,0,-spread-.25)
  elseif n=="LegL1" or n=="LegR1" then bias=A(-lean,0,-.032)
  end
  b.frame=(b.parent and b.parent.frame or base)*b.localFrame*bias*b.turn
  if goal and goal[n] then b.frame=b.frame:Lerp(goal[n],weight) end
  local bend,stretch
  if b.warpAt and M.warp then bend,stretch=M.warp(b,now) end
  for _,row in b.items do
   parts[#parts+1]=row[1]
   if bend then
    row[3]=row[3] or row[1].Size
    row[1].Size=row[3]*stretch
    local at=row[2]
    if b.regrowAt then at=CF(at.Position*stretch)*at.Rotation end
    frames[#frames+1]=b.frame*bend*at
   else
    frames[#frames+1]=b.frame*row[2]
   end
   if gone and gone>0 then row[1].Transparency=gone end
  end
 end
end
return M
