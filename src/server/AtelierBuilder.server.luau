local AS=game:GetService("AssetService")
local folder=game.ServerStorage:WaitForChild("AtelierGeometry")
local output=Instance.new("Folder")
output.Name="GojoParts"
output.Parent=game.ReplicatedStorage
local v=Vector3.new
local function bake(name,mirror)
 local data=game:GetService("EncodingService"):Base64Decode(buffer.fromstring(require(folder:WaitForChild(name))))
 local em=assert(AS:CreateEditableMesh(),"mesh budget")
 local points,colors={},{}
 local count=buffer.readu16(data,0)
 local off=3
 for i=0,buffer.readu8(data,2)-1 do
  local c=em:AddColor(Color3.fromRGB(buffer.readu8(data,off),buffer.readu8(data,off+1),buffer.readu8(data,off+2)),1)
  colors[i]={c,c,c}
  off+=3
 end
 for i=0,count-1 do
  points[i]=em:AddVertex(v(buffer.readi16(data,off)*(mirror and -1 or 1),buffer.readi16(data,off+2),buffer.readi16(data,off+4))/5000)
  off+=6
 end
 while off<buffer.len(data) do
  local a,b,c=points[buffer.readu16(data,off)],points[buffer.readu16(data,off+2)],points[buffer.readu16(data,off+4)]
  local face=em:AddTriangle(a,mirror and c or b,mirror and b or c)
  em:SetFaceColors(face,colors[buffer.readu8(data,off+6)])
  off+=7
 end
 local center=em:GetCenter()
 for _,id in points do em:SetPosition(id,em:GetPosition(id)-center) end
 local result,content=AS:CreateDataModelContentAsync(Content.fromObject(em))
 em:Destroy()
 assert(result==Enum.CreateContentResult.Success,tostring(result))
 local p=AS:CreateMeshPartAsync(content,{CollisionFidelity=Enum.CollisionFidelity.Box})
 p.Anchored=true
 p.CanCollide=false
 p.CanQuery=false
 p.CanTouch=false
 pcall(function() p.DoubleSided=true end)
 p.CastShadow=false
 p.Color=Color3.new(1,1,1)
 p.Material=Enum.Material.SmoothPlastic
 p.Name=name..(mirror and "R" or "")
 p:SetAttribute("Origin",center)
 p.Parent=output
end
local ok,err=pcall(function()
   for _,n in {"Eyes","TeacherCoat","Teacher","Upper","Lower","Hand","Leg","LegLow","Foot","BlueCast","RedCast","PurpleCast","InfinityCast","VoidCast","PurpleCoat","StudentCoat"} do
    bake(n,false)
    if n=="Upper" or n=="Lower" or n=="Hand" or n=="Leg" or n=="LegLow" or n=="Foot" then bake(n,true) end
   end
end)
if not ok then warn("Gojo bake failed",err) end
output:SetAttribute("Ready",ok)
