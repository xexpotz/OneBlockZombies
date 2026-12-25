local Stone=require(script.Parent:WaitForChild("Stone"))
local S=require(game.ReplicatedStorage.Shared.Sorcerer)
local me=game.Players.LocalPlayer
local Sound=require(script.Parent.Sound)
local C=require(game.ReplicatedStorage.Shared.Config)
local function locked() return (me:GetAttribute("BestNight") or 0)<C.GojoNight end
local H={}
local Atelier=require(script.Parent.Atelier)
local visuals=require(script.Parent.LimitlessFX)
local hex=Color3.fromHex
local xy=UDim2.fromOffset
local function ui(parent,kind,pos,size,col,label,fontSize)
 local o=Instance.new(kind)
 o.Position,o.Size=pos,size
 o.BorderSizePixel=0
 if col then o.BackgroundColor3=hex(col) else o.BackgroundTransparency=1 end
 if label then
  o.Text=label
  o.TextColor3=hex("f6f3ff")
  o.Font=Enum.Font.Arcade
  o.TextSize=math.floor(fontSize*.8)
 end
 o.Parent=parent
 return o
end
function H.start(hud,action,remote)
 local page=hud.heroes
 local view=ui(page,"ViewportFrame",xy(24,12),xy(355,370),"312856")
 local grad=Instance.new("UIGradient")
 grad.Color=ColorSequence.new(hex("ffffff"),hex("b1adff"))
 grad.Rotation=90
 grad.Parent=view
 view.Ambient=hex("beb1df")
 view.LightColor=hex("fff3e8")
 view.LightDirection=Vector3.new(1,-1,1)
 local cam=Instance.new("Camera")
 cam.CFrame=CFrame.lookAt(Vector3.new(-1.15,.34,-4.8),Vector3.new(0,-.35,0))
 cam.FieldOfView=37
 cam.Parent=view
 view.CurrentCamera=cam
 local rig=Instance.new("Model")
 for _,n in {"Head","Torso","Left Arm","Right Arm"} do
  local p=Instance.new("Part")
  p.Name=n
  p.Size=n=="Torso" and Vector3.new(2,2,1) or Vector3.new(1,2,1)
  p.Position=Vector3.new(n=="Left Arm" and -1.5 or n=="Right Arm" and 1.5 or 0,n=="Head" and 0 or -1.5,0)
  p.Transparency=1
  p.Parent=rig
 end
 S.outfit(rig,true)
 rig.Parent=view
 Atelier.start(view,rig)
 ui(page,"TextLabel",xy(24,382),xy(355,68),"181627","SATORU GOJO",28)
 local function selectHero(id)
  if id=="Gojo" and locked() then Sound.play("dry") return end
  if workspace:GetServerTimeNow()<(me:GetAttribute("HeroSwap") or 0) then return end
  remote:FireServer("hero",id)
  hud.show(nil)
  Sound.play("click")
 end
 local equip=ui(page,"TextButton",xy(402,382),xy(258,68),"6441ad","PLAY AS GOJO",21)
 local back=ui(page,"TextButton",xy(672,382),xy(264,68),"204a51","SURVIVOR",21)
 Stone.bevel(equip)
 Stone.bevel(back)
 equip.Activated:Connect(function() selectHero("Gojo") end)
 back.Activated:Connect(function() selectHero("Survivor") end)
 local strip=ui(hud.play,"Frame",UDim2.fromScale(.014,.25),xy(176,260))
 hud.strip=strip
 local scale=Instance.new("UIScale",strip)
 local touch,spots,keys=false,{},{}
 local function resize()
  local size=hud.gui.AbsoluteSize
  scale.Scale=math.clamp(math.min(size.Y/810,size.X/1150),.55,1.35)
  touch=hud.touch
  if touch then scale.Scale=.8*(math.min(size.X,size.Y)>500 and 1.35 or math.min(1,size.Y/360)) end
  -- thumbs: two short columns under LIVES. mouse: one list
  strip.Position=touch and xy(14,math.floor(130*scale.Scale)+8) or UDim2.fromScale(.014,.25)
  for i,b in spots do
   b.Position=touch and xy((i-1)%2*114,(i-1)//2*41) or b:GetAttribute("Spot")
   b.Size=touch and xy(110,38) or b:GetAttribute("Box")
   b.TextWrapped,b.TextSize=touch,touch and 13 or b:GetAttribute("Ink")
  end
  for _,k in keys do k[1].Visible=not touch k[2].BackgroundColor3=hex(touch and k[3] or "201e2a") end
 end
 -- every button on this strip signs up here, in order
 function hud.stripButton(i,b)
  spots[i]=b
  b:SetAttribute("Spot",b.Position) b:SetAttribute("Box",b.Size) b:SetAttribute("Ink",b.TextSize)
  resize()
 end
 hud.laidOut.Event:Connect(resize)
 local toggle=ui(strip,"TextButton",xy(0,0),xy(176,40),"21323c","H   CHARACTERS",17)
 hud.stripButton(2,toggle)
 local function open()
  hud.show(hud.open=="heroes" and nil or "heroes")
 end
 action("Characters",{Enum.KeyCode.H,Enum.KeyCode.DPadLeft},toggle,open)
 local buttons={}
 for i,m in S.moves do
  local y=9+(i-1)*52
  local keyBox=ui(page,"Frame",xy(402,y),xy(62,49),"201e2a")
  local key=ui(page,"TextLabel",xy(402,y),xy(62,49),nil,m.key,23)
  key.TextColor3=hex(m.color)
  table.insert(keys,{key,keyBox,m.color})
  local name=({"Blue","Red","Hollow Purple","Infinity","Unlimited Void","Teleport","Reverse Cursed Technique"})[i]
  local row=ui(page,"Frame",xy(464,y),xy(472,49),"282630")
  ui(row,"Frame",xy(0,0),xy(5,49),m.color)
  ui(row,"TextLabel",xy(20,0),xy(445,25),nil,name.."   /   "..m.cd.."s",20).TextXAlignment=Enum.TextXAlignment.Left
  local hint=ui(row,"TextLabel",xy(20,23),xy(435,24),nil,m.hint,18)
  hint.TextXAlignment=Enum.TextXAlignment.Left
  hint.TextColor3=hex("c4bed3")
  local b=ui(strip,"TextButton",xy(0,7+i*36),xy(176,34),"181829","",18)
  b.BackgroundTransparency=.15
  ui(b,"Frame",xy(0,0),xy(5,40),m.color)
  buttons[i]=b
  hud.stripButton(i+2,b)
  action("Limitless"..i,{Enum.KeyCode[m.key]},b,function()
   if not hud.inLobby and not hud.open and me:GetAttribute("Gojo") then
    remote:FireServer("technique",i,workspace.CurrentCamera.CFrame.LookVector)
   end
  end)
 end
 resize()
 local last=0
 game:GetService("RunService").Heartbeat:Connect(function()
  if os.clock()-last<.1 then return end
  last=os.clock()
  local on=me:GetAttribute("Gojo")==true
  strip.Visible=not hud.open
  toggle.Text=touch and "HEROES" or "H   CHARACTERS"
  equip.Text=on and "EQUIPPED" or locked() and "SURVIVE NIGHT "..C.GojoNight or (C.GojoNight==0 and "GOJO  /  FREE" or "PLAY AS GOJO")
  equip.BackgroundColor3=hex(locked() and "33313d" or "6441ad")
  back.Text=on and "USE SURVIVOR" or "SURVIVOR  /  ON"
  for i,b in buttons do
   b.Visible=on
   if not on then continue end
   local m=S.moves[i]
   local t=(me:GetAttribute("Technique"..i) or 0)-workspace:GetServerTimeNow()
   b.Text=(touch and "" or m.key.."   ")..m.name..(t>0 and "  "..math.ceil(t) or "")
   b.TextColor3=hex(t>0 and "aaa6b8" or m.color)
  end
 end)
end
function H.effect(info)
 local who,i=info[1],info[2]
 if i==0 then require(script.Parent.Hud).toast("Aim toward solid ground","77ccff") return end
 Atelier.cast(who,i)
 visuals.play(table.unpack(info))
end
return H
