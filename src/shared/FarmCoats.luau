-- Coordinates in coat pixels. Front points toward -Z.
local farm = {}
local function build(kind, unit, center)
 local rig = {}
 farm[kind] = rig
 local limb, joint
 local function bone(name,y,z)
  limb = {}
  rig[name]=limb
  joint=Vector3.new(0,y,z+center)*unit
 end
 local function box(x,y,z,w,h,d,color)
  table.insert(limb,{w*unit,h*unit,d*unit,x*unit,y*unit,(z+center)*unit,color,pivot=joint})
 end
 -- Coat rectangles, measured from the upper left of each face.
 local function coat(x,y,z,w,h,d,base,front,side,top,back)
  box(x,y,z,w,h,d,base)
  local function paint(list,face,k)
   if not list then return end
   for i,r in list do
    local a,b,u,v,c=table.unpack(r)
    local e=.029+i*.002
    local X,Y,Z=w/2-a-u/2,h/2-b-v/2,-d/2+a+u/2
    if face==1 then box(x+X,y+Y,z+k*(d/2+e-.025),u,v,.05,c)
    elseif face==2 then box(x+k*(w/2+e-.025),y+Y,z+Z,.05,v,u,c)
    else box(x+X,y+h/2+e-.025,z-d/2+b+v/2,u,.05,v,c) end
   end
  end
  paint(front,1,-1)
  paint(back,1,1)
  paint(side,2,-1)
  paint(side,2,1)
  paint(top,3,1)
 end
 local black,white="100e11","fffdf8"
 bone("torso",0,0)
 if kind=="Cow" then
  local b,l,w,g,d="483324","583c29","cec8bd","b0aca3","2b1d17"
  coat(0,17,0,12,10,18,b,
   {{0,0,3,3,l},{3,5,6,5,w},{2,7,2,3,g},{9,3,3,5,w},{10,2,2,2,g}},
   {{0,2,2,5,g},{1,3,2,3,w},{0,6,1,2,w},{3,8,5,1,g},{5,6,6,2,g},{7,5,5,2,w},{10,7,2,1,g},{7,0,3,4,g},{7,1,2,4,w},{12,0,4,2,d},{14,7,4,3,d},{3,0,2,2,l}},
   {{0,15,12,3,g},{1,16,8,2,w},{4,14,3,2,g},{2,3,5,6,g},{3,4,5,4,w},{1,5,2,3,w},{4,8,2,2,g},{6,1,3,5,w},{7,4,2,2,g},{9,7,3,3,g},{10,9,1,3,w},{0,12,4,1,l},{9,1,3,2,d}},
   {{1,0,3,4,w},{0,0,1,3,g},{5,0,2,7,d},{8,7,4,3,g}})
  box(0,11.5,5,4,1,5,"ca9288")
  bone("head",18,-9)
  coat(0,18,-12,8,8,6,b,
   {{2,0,4,2,w},{3,2,2,1,w},{3,3,1,1,g},{0,2,2,2,white},{6,2,2,2,white},{0,3,1,1,black},{7,3,1,1,black},{1,4,2,2,l},{5,4,2,2,l}},
   {{2,2,1,2,"915954"},{3,1,1,2,d},{0,5,2,3,d}},
   {{2,0,4,2,w},{3,2,3,4,g},{4,3,2,3,w},{1,1,1,1,g},{6,1,1,2,l}})
  coat(0,15.5,-16,6,3,2,l,{{1,0,4,1,g},{0,1,6,2,g},{1,1,1,1,black},{4,1,1,1,black},{1,2,4,1,"665f62"},{2,1,2,1,"898384"}})
  for _,k in {-1,1} do
   box(k*4.5,22,-13.5,1,2,1,"655f5c")
   box(k*4.5,21,-12.5,1,1,1,d)
  end
  for _,s in {-1,1} do for _,k in {-1,1} do
   bone((s<0 and "arm" or "leg")..(k<0 and "L" or "R"),12,s*6.5)
   local x,z=k*4,s*6.5
   box(x,.5,z,4,1,4,"191419")
   coat(x,6.5,z,4,11,4,b,{{1,0,2,5,g},{1,1,1,4,w},{2,5,1,1,g},{0,8,2,2,d}},
    {{0,0,1,3,l},{0,7,1,2,g},{1,6,1,2,w},{2,6,1,1,g},{2,9,2,2,d}},nil,{{2,3,2,4,g},{1,4,1,2,w}})
  end end
 elseif kind=="Pig" then
  local p,q,r,a,n="eb887a","dc786e","f59484","cc695e","884846"
  coat(0,10,0,10,8,16,p,{{0,3,10,2,q},{2,6,6,2,r}},
   {{0,6,16,2,q},{3,3,7,1,q},{7,4,6,1,r},{0,0,1,6,r},{11,2,4,1,q},{14,5,2,2,a}},
   {{1,1,8,2,r},{2,4,1,8,q},{5,3,1,7,q},{8,3,1,10,q},{6,12,2,2,r},{0,14,10,2,q},{4,7,1,1,r}},
   {{3,2,4,1,a},{6,3,1,2,a},{4,4,2,1,a},{3,3,1,3,a},{2,6,2,1,a}})
  bone("head",12,-8)
  coat(0,12,-10,8,8,8,p,
   {{0,3,8,1,q},{0,4,2,1,white},{6,4,2,1,white},{0,4,1,1,black},{7,4,1,1,black},{2,1,3,1,r},{0,7,8,1,q}},
   {{1,2,3,3,q},{2,3,1,2,a},{1,5,2,1,q},{4,6,3,2,r},{6,0,2,2,q}},
   {{1,0,3,1,r},{1,4,1,2,q},{3,6,3,1,r},{4,2,2,1,r}})
  coat(0,10.5,-14.5,4,3,1,r,{{0,1,4,2,p},{0,1,1,1,n},{3,1,1,1,n},{1,1,2,1,q}})
  for _,s in {-1,1} do for _,k in {-1,1} do
   bone((s<0 and "arm" or "leg")..(k<0 and "L" or "R"),6,s*6)
   local f={{0,2,4,1,q},{0,4,4,1,r},{0,5,1,1,n},{2,5,1,1,n}}
   coat(3*k,3,6*s,4,6,4,p,f,{{0,3,4,1,q},{1,0,3,1,r},{2,5,2,1,q}},nil,f)
  end end
 else
  local g,w,y="dad9d8","f4f3f1","ffda68"
  coat(0,8,0,6,6,8,w,{{0,4,6,2,g},{4,3,1,2,g}},{{0,2,8,2,g},{0,5,8,1,g}},{{1,1,2,1,g},{4,0,1,3,g},{2,6,2,1,g},{0,4,1,1,g}})
  for _,k in {-1,1} do
   coat(3.5*k,9,0,1,4,6,w,nil,{{0,3,6,1,g},{1,1,1,2,g},{2,1,2,1,g},{4,0,1,1,g}})
   bone(k<0 and "legL" or "legR",5,0)
   box(k*1.5,2.5,0,1,5,.18,y)
   box(k*1.5,.08,-1,3,.16,2,y)
   box(k*1.5,.08,-2.5,1,.16,1,"efbf54")
  end
  bone("head",10,-4)
  coat(0,12,-4,4,6,3,w,{{0,1,1,1,"060607"},{3,1,1,1,"060607"},{0,4,4,2,g}},{{1,1,1,1,g},{0,4,3,2,g}},{{1,0,1,1,g},{2,2,1,1,g}})
  coat(0,12,-6.5,4,2,2,"dfa441",{{0,1,4,1,"b8792f"}},nil,{{0,0,1,1,"875e2e"},{3,0,1,1,"875e2e"}})
  box(0,10,-6,2,2,1,"e5000a")
 end
end
build("Cow",.18,3.5)
build("Pig",.204,3.5)
build("Chicken",.19,1.75)
return farm
