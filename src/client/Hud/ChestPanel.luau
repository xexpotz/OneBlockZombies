-- Slots 101..127 are chest cells. Only the server edits the inventory.
local input=game:GetService("UserInputService")
local Shared=game.ReplicatedStorage.Shared
local C=require(Shared.Config)
local Rules=require(Shared.Rules)
local U=UDim2.fromOffset
local color=Color3.fromHex
local T=Enum.UserInputType
return function(hud,make,icon)
 local gui=hud.gui
 local panel=make("Frame",{Name="Chest",Visible=false,Active=true,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=U(516,490),BackgroundColor3=color("181818"),ZIndex=9},gui)
 local scale=make("UIScale",{},panel)
 local function fit()
  local a=gui.AbsoluteSize
  scale.Scale=math.min(1.55,(a.X-16)/516,(a.Y-24)/490)
 end
 gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
 fit()
 local function rect(parent,x,y,w,h,c)
  return make("Frame",{Position=U(x,y),Size=U(w,h),BackgroundColor3=color(c)},parent)
 end
 rect(panel,0,0,513,487,"555555")
 rect(panel,0,0,510,484,"ffffff")
 rect(panel,4,4,506,480,"c6c6c6")
 local function label(parent,str,x,y,w,h,c,size)
  return make("TextLabel",{BackgroundTransparency=1,Position=U(x,y),Size=U(w,h),Font=Enum.Font.Arcade,TextSize=size,TextColor3=color(c),Text=str,TextXAlignment=Enum.TextXAlignment.Left},parent)
 end
 label(panel,"Chest",16,5,380,37,"383838",23)
 label(panel,"Inventory",16,208,420,37,"383838",23)
 local close=make("TextButton",{Name="Close",Position=U(448,2),Size=U(62,46),Text="X",Font=Enum.Font.Arcade,TextColor3=color("424242"),TextSize=19,BackgroundTransparency=1},panel)
 close.Activated:Connect(function() hud.show(nil) end)
 local slots={}
 local drag,picked,hover
 local sent -- what a drop will look like, shown until the server answers
 local function item(i)
  if not i then return end
  if i>100 then return hud.inv.chest and hud.inv.chest[i-100] end
  return hud.inv.slots[i]
 end
 local function art(parent)
  local own={parent=parent}
  own.set,own.view=icon(parent,U(46,46),U(4,4))
  local shadow=label(parent,"",0,33,54,23,"353535",19)
  local count=label(parent,"",-2,31,54,23,"ffffff",19)
  for _,o in {shadow,count} do o.TextXAlignment=Enum.TextXAlignment.Right o.ZIndex=3 end
  return function(s)
   own.set(s and s.id or nil)
   count.Text=s and s.n>1 and tostring(s.n) or ""
   shadow.Text=count.Text
  end,own
 end
 -- swap two pictures: a new one stays empty until its texture is there, so a dragged item takes its own along
 local function trade(a,b)
  a.set,a.view,b.set,b.view=b.set,b.view,a.set,a.view
  a.view.Parent,b.view.Parent=a.parent,b.parent
 end
 local ghost=make("Frame",{Name="Carried",BackgroundTransparency=1,Size=U(54,54),Visible=false,ZIndex=12},panel)
 local ghostArt,ghostOwn=art(ghost)
 local tip=label(panel,"",0,0,200,28,"ffffff",15)
 tip.BackgroundTransparency=.09 tip.BackgroundColor3=color("170d23") tip.Visible=false tip.ZIndex=14
 local function hit(pos)
  for i,b in slots do
   local q=pos-b.btn.AbsolutePosition
   if q.X>=0 and q.Y>=0 and q.X<b.btn.AbsoluteSize.X and q.Y<b.btn.AbsoluteSize.Y then return i end
  end
 end
 local function paint()
  if not panel.Visible then return end
  if picked and not item(picked) then picked=nil end
  if drag and (not item(drag.i) or item(drag.i).id~=drag.id or item(drag.i).n~=drag.n) then drag=nil end
  ghost.Visible=drag~=nil and drag.moved
  for i,b in slots do
   b.fill.BackgroundColor3=color(i==picked and "d2c99d" or i==hover and "c0c0c0" or "8b8b8b")
   local s=item(i)
   if drag and drag.moved and drag.i==i then s=nil end
   if sent and sent[i]~=nil then s=sent[i] or nil end
   b.set(s)
  end
  tip.Visible=false
 end
 local function send(a,b,half)
  if a and b and a~=b and item(a) then
   local s=item(a)
   hud.act("move",a,b,half==true,s.id,s.n)
  end
  picked=nil
 end
 local function quick(i)
  local s=item(i)
  if not s then return end
  local empty
  local dest={}
  if i>100 then
   for n=10,36 do table.insert(dest,n) end
   for n=1,9 do table.insert(dest,n) end
  else for n=101,127 do table.insert(dest,n) end end
  for _,j in dest do
   local d=item(j)
   if not d then empty=empty or j
   elseif d.id==s.id and d.n<Rules.stack(C,s.id) then send(i,j,false) return end
  end
  send(i,empty,false)
 end
 local function point(obj) return Vector2.new(obj.Position.X,obj.Position.Y) end
 local function cell(i,x,y)
  local b=make("TextButton",{Name="Slot"..i,Text="",AutoButtonColor=false,BackgroundColor3=color("ffffff"),Size=U(54,54),Position=U(x,y)},panel)
  rect(b,0,0,51,51,"373737")
  local fill=rect(b,3,3,48,48,"8b8b8b")
  local set,own=art(b)
  slots[i]={btn=b,fill=fill,set=set,art=own}
  b.InputBegan:Connect(function(obj)
   local typ=obj.UserInputType
   if not panel.Visible or drag or (typ~=T.MouseButton1 and typ~=T.Touch and typ~=T.MouseButton2) then return end
   if picked then send(picked,i,typ==T.MouseButton2) paint() return end
   local s=item(i)
   if not s then return end
   if input:IsKeyDown(Enum.KeyCode.LeftShift) or input:IsKeyDown(Enum.KeyCode.RightShift) then quick(i) paint() return end
   drag={i=i,id=s.id,n=s.n,input=obj,start=point(obj),half=typ==T.MouseButton2,moved=false}
   tip.Visible=false
  end)
  b.Activated:Connect(function(obj)
   if obj and obj.UserInputType==T.Gamepad1 then
    if picked then send(picked,i,false) elseif item(i) then picked=i end
    paint()
   end
  end)
 end
 for n=0,26 do
  local x=15+n%9*54
  cell(101+n,x,45+math.floor(n/9)*54)
  cell(10+n,x,246+math.floor(n/9)*54)
 end
 for n=0,8 do cell(n+1,15+n*54,420) end
 input.InputChanged:Connect(function(obj)
  if not panel.Visible then return end
  if obj.UserInputType~=T.MouseMovement and not (drag and obj==drag.input) then return end
  if drag and drag.input.UserInputType==T.Touch and obj~=drag.input then return end
  local p=point(obj)
  local localPos=(p-panel.AbsolutePosition)/scale.Scale
  local i=hit(p)
  if drag and not drag.moved and (p-drag.start).Magnitude>5 then
   drag.moved=true
   trade(slots[drag.i].art,ghostOwn)
   ghostArt({id=drag.id,n=drag.half and math.ceil(drag.n/2) or drag.n})
   paint()
  end
  if hover~=i then hover=i paint() end
  if drag then ghost.Position=U(localPos.X-27,localPos.Y-27)
  elseif item(i) then
   tip.Text=" "..C.Items[item(i).id].name.." "
   local w=math.max(85,tip.TextBounds.X+14)
   tip.Size=U(w,30) tip.Position=U(math.min(504-w,localPos.X+12),localPos.Y-34) tip.Visible=true
  else tip.Visible=false end
 end)
 input.InputEnded:Connect(function(obj)
  if not drag or obj~=drag.input then return end
  local d=drag drag=nil
  local j=hit(point(obj))
  if d.moved then
   local at=j and j~=d.i and obj.UserInputState~=Enum.UserInputState.Cancel and slots[j]
   local there=at and item(j)
   if not at or there and (there.id==d.id or d.half) then
    trade(slots[d.i].art,ghostOwn) -- back in its slot until the server has moved it
   else
    trade(at.art,ghostOwn)
    if not d.half then trade(slots[d.i].art,ghostOwn) end
    local n=d.half and math.ceil(d.n/2) or d.n
    local mine={[j]={id=d.id,n=n},[d.i]=d.n>n and {id=d.id,n=d.n-n} or there or false}
    sent=mine
    task.delay(1,function() if sent==mine then sent=nil paint() end end)
   end
  end
  if obj.UserInputState~=Enum.UserInputState.Cancel then
   if j and j~=d.i then send(d.i,j,d.half)
   elseif j==d.i and not d.moved then picked=d.i end
  end
  paint()
 end)
 input.WindowFocusReleased:Connect(function() drag=nil picked=nil paint() end)
 return {refresh=function() sent=nil paint() end,show=function(on)
  sent=nil drag=nil picked=nil hover=nil panel.Visible=on
  if on then fit() paint() end
 end}
end
