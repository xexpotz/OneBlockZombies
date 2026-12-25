local S = {}
S.moves = {
 {key="Z", name="Blue", color="45caff", cd=6, hint="Pull curses into one point", damage=36, radius=16, range=55},
 {key="X", name="Red", color="ff576c", cd=9, hint="Blast nearby curses away", damage=62, radius=22},
 {key="C", name="Purple", color="c383ff", cd=19, hint="Pierce a line of enemies", damage=165, radius=6, range=105},
 {key="T", name="Infinity", color="9cfcff", cd=24, hint="Block curse hits for 4s", duration=4},
 {key="G", name="Void", color="eedaff", cd=55, hint="Freeze nearby curses for 5s", damage=80, radius=38, duration=5},
 {key="Q", name="Blink", color="77ccff", cd=7, hint="Step to solid ground ahead", range=28},
 {key="B", name="Heal", color="8dffd1", cd=28, hint="Recover up to 30 health", heal=30},
}
local cf,rot = CFrame.new,CFrame.Angles
function S.outfit(char,preview)
 local model=Instance.new("Model")
 model.Name="GojoUniform"
 local head=char:FindFirstChild("Head")
 local torso=char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
 if not head or not torso then model:Destroy() return end
 local function piece(base,size,offset,color,shape,glow)
  local p=Instance.new(shape=="wedge" and "WedgePart" or "Part")
  if shape=="ball" then p.Shape=Enum.PartType.Ball end
  p.Size=size
  p.Color=Color3.fromHex(color)
  p.Material=glow and Enum.Material.Neon or Enum.Material.SmoothPlastic
  p.Massless=true
  p.CanCollide=false
  p.CanTouch=false
  p.CanQuery=false
  p.CastShadow=false
  p.Anchored=preview or false
  p.CFrame=base.CFrame*offset
  if base==head then p.Name="Face" end
  p.Parent=model
  if not preview then
   local weld=Instance.new("WeldConstraint")
   weld.Part0,weld.Part1=base,p
   weld.Parent=p
  end
  return p
 end
 local v=Vector3.new
 local function h(x,y,z,w,b,d,color,shape,angle,light)
  piece(head,v(w,b,d),cf(x,y,z)*rot(0,0,angle or 0),color,shape,light)
 end
 h(0,0,0,1.21,1.17,1.12,"ffceb1","ball")
 h(0,-.26,-.512,.23,.023,.035,"643949",nil,.09)
 for _,i in {-1,1} do
  h(i*.237,.005,-.517,.297,.14,.057,"f4fbff","ball")
  h(i*.227,.01,-.552,.123,.132,.037,"00cfff","ball",0,true)
  h(i*.227,.01,-.575,.046,.089,.02,"134679","ball")
  h(i*.20,.04,-.59,.034,.034,.014,"ffffff","ball",0,true)
  h(i*.25,.083,-.558,.31,.037,.031,"3b2c53",nil,i*.13)
  h(i*.25,.15,-.538,.31,.04,.04,"f9faff",nil,i*.17)
 end
 h(0,.32,.045,1.47,1.11,1.36,"edeaff","ball")
 local shades={"ffffff","d6d4f5","f5f8ff","e6e4ff"}
 for j=1,18 do
  local a=j*math.pi/9
  piece(head,v(.34,.36,.73+(j%3)*.1),rot(0,a,0)*cf(0,.49+(j%3)*.07,-.41)*rot(.49+(j%4)*.23,0,0),shades[j%4+1],"wedge")
 end
 for j=-5,5 do
  local x=j*.114
  local p=piece(head,v(.186,.255,.68+.155*math.cos(j*2.34)),cf(x,.756-.46*x*x,-.419+x*x*.46)*rot(0,0,-x*.81-.16)*rot(-1.57,0,0),shades[1+(j+5)%4],"wedge")
  p.Name="Wrap"
 end
 for _,s in {-1,1} do
  piece(head,v(.649,.307,.162),cf(.291*s,.02,-.53)*rot(0,-s*.26,.094*s),"121424").Name="Wrap"
  piece(head,v(.49,.024,.018),cf(.286*s,.088,-.62)*rot(0,-s*.26,.106*s),"444567").Name="Wrap"
  piece(head,v(.14,.28,1.036),cf(.542*s,.075,.015)*rot(-.08,0,0),"17162b").Name="Wrap"
 end
 piece(head,v(1.06,.254,.167),cf(0,.136,.524),"18182b").Name="Wrap"
 for j=-4,4 do
  local x=j*.145
  local b=({.87,.76,.48,.51,.67,.79,.61,.5,.95})[j+5]
  local fringe=piece(head,v(.16,.15,b),cf(x,.62-b/2,-.635+x*x*.55)*rot(0,0,-x*.53-.15)*rot(1.57,0,0),shades[(j+4)%4+1],"wedge")
  fringe.Name="Loose"
  fringe.Transparency=1
 end
 for _,part in char:GetChildren() do
  if part:IsA("BasePart") and part~=head and part.Name~="HumanoidRootPart" then
   local skin=part.Name:find("Hand")
   piece(part,part.Size+v(.025,.025,.025),cf(),skin and "ffceb1" or part.Name:find("Torso") and "211d3b" or "18162e")
  end
 end
 for _,i in {-1,1} do
  piece(torso,v(.8,.63,1.21),cf(.374*i,torso.Size.Y/2-.09,-.02)*rot(0,-i*.12,i*.22),"30264f")
  piece(torso,v(.82,.044,1.23),cf(.435*i,torso.Size.Y/2+.205,-.02)*rot(0,-i*.12,i*.22),"65568d")
 end
 piece(torso,v(.045,torso.Size.Y,.045),cf(.17,0,-torso.Size.Z/2-.025),"584877")
 model.Parent=char
 return model
end
return S
