local A={}

local Players=game:GetService("Players")
local me=Players.LocalPlayer
local Run=game:GetService("RunService")

local cf,v=CFrame.new,Vector3.new
local cache,actors={},{}
local poseNames={"BlueCast","RedCast","PurpleCast","InfinityCast","VoidCast"}
local function place(actor,name,t)
 local item=cache[name]
 if not item then return end
 local p=actor.pieces[name]
 if not p then
  p=item[1]:Clone()
  p.Size*=actor.scale
  actor.pieces[name]=p
  p.Parent=actor.model
 end
 p.CFrame=t*cf(item[2]*actor.scale)
 actor.shown[name]=true
 if p.Transparency~=0 then p.Transparency=0 end
 return p
end
local function pose(a,base,char)
 local scale=a.scale
 local function pivot(frame,x,y,z,part)
  local bone=char and char:FindFirstChild(part)
  if not bone then return frame end
  local offset=cf(v(x,y,z)*scale)
  return frame*offset*base.Rotation:Inverse()*bone.CFrame.Rotation*offset:Inverse()
 end
 a.shown=a.shown or {}
 table.clear(a.shown)
 local id=a.untilTime and os.clock()<a.untilTime and a.id
 local open=id==1 or id==3 or id==5 or id==7 or a.open
 local head=pivot(base,0,2.42,0,"Head")
 place(a,open and "Eyes" or "Teacher",head)
 place(a,id==3 and "PurpleCoat" or a.student and "StudentCoat" or "TeacherCoat",base)
 local cast=id and poseNames[id]
 if cast then place(a,cast,base) end
 for _,s in {-1,1} do
  local suffix=s==1 and "R" or ""
  local part=s==1 and "Right" or "Left"
  local function joint(frame,x,y,z,bone,parent)
   local p=char and char:FindFirstChild(part..parent)
   local b=char and char:FindFirstChild(part..bone)
   if not p or not b then return frame end
   local offset=cf(v(x*s,y,z)*scale)
   return frame*offset*p.CFrame.Rotation:Inverse()*b.CFrame.Rotation*offset:Inverse()
  end
  if not cast then
   local arm=pivot(base,.66*s,1.55,0,part.."UpperArm")
   local fore=joint(arm,.827,.42,0,"LowerArm","UpperArm")
   place(a,"Upper"..suffix,arm)
   place(a,"Lower"..suffix,fore)
   place(a,"Hand"..suffix,fore)
  end
  local thigh=pivot(base,.27*s,-.54,0,part.."UpperLeg")
  local shin=joint(thigh,.345,-2.12,-.04,"LowerLeg","UpperLeg")
  place(a,"Leg"..suffix,thigh)
  place(a,"LegLow"..suffix,shin)
  place(a,"Foot"..suffix,shin)
 end
 for name,p in a.pieces do if not a.shown[name] and p.Transparency~=1 then p.Transparency=1 end end
end
function A.cast(who,i)
 local a=actors[who]
 if not a then
  local old=who.Character and who.Character:FindFirstChild("GojoUniform")
  if old and (i==1 or i==3 or i==5 or i==7) then
   local token=os.clock()
   old:SetAttribute("Reveal",token)
   for _,p in old:GetChildren() do
    if p.Name=="Wrap" then p.Transparency=1 elseif p.Name=="Loose" then p.Transparency=0 end
   end
   task.delay(1.6,function()
    if old.Parent and old:GetAttribute("Reveal")==token and not actors[who] then
     for _,p in old:GetChildren() do
      if p.Name=="Wrap" then p.Transparency=0 elseif p.Name=="Loose" then p.Transparency=1 end
     end
    end
   end)
  end
 end
 if a then a.id=i a.untilTime=os.clock()+(({.84,.7,1.28,1.05,1.5,.32,1.3})[i] or 1) end
end
local function clean(p)
 local a=actors[p]
 if not a then return end
 if a.old.Parent then for _,o in a.old:GetChildren() do if o:IsA("BasePart") then o.Transparency=o.Name=="Loose" and 1 or 0 end end end
 a.model:Destroy()
 actors[p]=nil
end
function A.start(view,rig)
 local preview={scale=1,model=Instance.new("Model"),pieces={},open=true}
 preview.model.Name="AtelierPreview"
 local ready=false
 task.spawn(function()
  local ok,err=pcall(function()
   local folder=game.ReplicatedStorage:WaitForChild("GojoParts",30)
   if not folder then return end
   local start=os.clock()
   while folder:GetAttribute("Ready")==nil and os.clock()-start<45 do task.wait(.1) end
   if not folder:GetAttribute("Ready") then return end
   while #folder:GetChildren()<22 and os.clock()-start<50 do task.wait(.1) end
   for _,o in folder:GetChildren() do cache[o.Name]={o,o:GetAttribute("Origin")} end
   if not cache.Teacher or not cache.Eyes or not cache.TeacherCoat then return end
   pose(preview,cf(0,-2.81,0))
   preview.model.Parent=view
   rig:Destroy()
   ready=true
  end)
  if not ok then warn("Gojo mesh fallback",err) end
 end)
 Players.PlayerRemoving:Connect(clean)
 Run:BindToRenderStep("GojoAtelier",Enum.RenderPriority.Camera.Value+2,function()
  if not ready then return end
  if view.Parent.Visible then
   local phase=math.floor(os.clock()/4)%3
   if preview.phase~=phase then
    preview.phase=phase preview.open=phase~=1 preview.student=phase==2
    pose(preview,cf(0,-2.81,0))
   end
  end
  for _,p in Players:GetPlayers() do
   local char=p.Character
   local root=char and char:FindFirstChild("HumanoidRootPart")
   local old=char and char:FindFirstChild("GojoUniform")
   if actors[p] and (not root or actors[p].old~=old or not p:GetAttribute("Gojo")) then clean(p) end
   if not old or not root or not p:GetAttribute("Gojo") then continue end
   local a=actors[p]
   if not a then
    local model=Instance.new("Model")
    model.Name="GojoAtelier"
    model.Parent=workspace
    a={old=old,model=model,scale=.78,pieces={}}
    actors[p]=a
   end
   for _,o in old:GetChildren() do if o:IsA("BasePart") and o.Transparency~=1 then o.Transparency=1 end end
   local head=char:FindFirstChild("Head")
   if p==me and head and (workspace.CurrentCamera.CFrame.Position-head.Position).Magnitude<2 then
    a.model.Parent=nil
   else
    a.model.Parent=workspace
    local hum=char:FindFirstChildOfClass("Humanoid")
    local h=(hum and hum.HipHeight or 2)+root.Size.Y/2
    pose(a,root.CFrame*cf(0,4*a.scale-h,0),char)
   end
  end
 end)
end
return A
