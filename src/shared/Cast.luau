-- Add Hollow Prayer and the four-armed boss to the existing articulated roster.
return function(original)
 local roster=table.clone(original)
 local dark,ivory="100e16","e6dcc7"
 local function model(id,name,base,color)
  local src=original[base]
  local rows={}
  for _,a in src[3] do
   if a[1]~="Head" then
    local r=table.clone(a)
    if r[2]~="141017" then r[2]=color end
    if name=="Ryomen Sukuna" then
     if r[1]:find("^Arm") or r[1]:find("^Hand") then
      r[2]=color
      if r[1]:find("^Arm") then r[8]*=1.7 r[9]*=1.7 end
     elseif r[1]=="Body" and r[5]>4.13 then continue end
    end
    table.insert(rows,r)
   end
  end
  roster[id]={name,src[2],rows}
  local function p(c,x,y,z,w,h,d,r,j,glow)
   table.insert(rows,{j or "Head",c,glow and "e" or "s",x,y,z,w,h,d,r or 0,0,0})
  end
  local function eye(x,y,z,w,c)
   p(dark,x,y,z,w,w*.91,.18)
   p(ivory,x,y,z+.052,w*.83,w*.72,.14)
   p(c or dark,x,y,z+.124,w*.31,w*.43,.069,0,nil,c~=nil)
  end
  local function mouth(y,w,h,z)
   p("431526",0,y,z,w+.12,h+.13,.32)
   p(dark,0,y,z+.085,w,h,.29)
   for i=-4,4 do
    for _,s in {-1,1} do
     p(ivory,i*w*.102,y+s*h*(.39-.009*i*i),z+.212-.003*i*i,w*.104,.13+.024*((i+5)%3),.108,-s*i*.08)
    end
   end
  end
  return p,eye,mouth
 end
 local p,eye,mouth
 p,eye,mouth=model(14,"Hollow Prayer",4,"a8a294")
 p("c0bbaf",0,4.65,.67,1.72,2.58,1.39,.13)
 mouth(4.38,.93,1.67,1.326)
 for s=-1,1,2 do
  for i=1,5 do p("494340",s*(.17+i*.085),5.42-.058*i,1.24,.04,.226,.049,s*.38) end
  p("c4bfb4",s*.33,3.55,1,.47,1.61,.4,-s*.48,"Body")
 end
 local skin,hair="ca9078","982f43"
 p,eye,mouth=model(19,"Ryomen Sukuna",3,skin)
 p(skin,0,4.79,.695,1.42,1.654,1.26)
 p(skin,0,4.49,.901,1.07,.95,.935)
 p(dark,0,4.356,1.374,.562,.089,.047,.092)
 p(ivory,0,4.37,1.404,.397,.045,.033,.092)
 p(skin,0,4.59,1.366,.163,.3,.198)
 p("582031",0,5.397,.609,1.581,.93,1.46)
 for i=-5,5 do
  p(i%2==0 and hair or "c25a60",i*.135,5.637-.016*i*i,.999,.229,.99,.43,-.39-i*.14)
 end
 for s=-1,1,2 do
  for i=0,1 do
   local y=4.89-i*.218
   p(dark,s*.323,y,1.319,.455-.075*i,.152,.069,s*.27)
   p("ff3d2d",s*.321,y,1.356,.137,.088,.042,0,nil,true)
  end
  p(dark,s*.27,5.09,1.292,.55,.077,.063,s*.31)
  p(dark,s*.113,5.18,1.31,.068,.31,.052,-s*.45)
  p(dark,s*.432,4.497,1.298,.077,.383,.074,-s*.68)
  p(skin,s*.478,3.656,.292,1.078,.877,.818,s*.1,"Body")
  p(dark,s*.49,3.661,.704,.161,.783,.074,-s*.68,"Body")
  p(dark,s*.239,3.47,.705,.116,.431,.066,s*.66,"Body")
  for i=0,2 do p(skin,s*.261,3.237-i*.268,.394,.524,.342,.378,0,"Body") end
  p("211b29",s*.37,1.639,.03,.823,1.592,.862,s*.097,"Leg"..(s<0 and "L" or "R").."1")
  p(skin,s*.86,3.845,.064,.871,.697,.717,0,"Body")
  p(skin,s*.347,2.599,.237,.543,.598,.444,0,"Body")
  local j="Arm"..(s<0 and "L" or "R").."1"
  p(skin,s*1.257,3.59,0,.739,1.13,.749,s*.29,j)
  p(dark,s*1.333,3.383,.017,.783,.168,.772,s*.29,j)
  p(skin,s*.989,3.036,.191,.574,1.429,.664,s*.78,"Body")
  p(skin,s*1.412,2.158,.371,.528,1.32,.566,-s*.09,"Body")
  p(dark,s*1.378,1.808,.375,.555,.151,.589,0,"Body")
  p(skin,s*1.381,1.526,.426,.524,.577,.553,0,"Body")
  for i=-1,1 do p(skin,s*1.38+i*.139,1.324,.602,.145,.378,.21,0,"Body") end
 end
 p("201826",0,2.48,0,1.672,.532,1.148,0,"Body")
 p("603e26",-1.676,2.49,.68,.092,4.05,.11,0,"Body")
 for i=-1,1 do p("c3ac89",-1.676+i*.254,4.791,.68,.098,.785-.203*math.abs(i),.104,-i*.17,"Body") end
 p("be9357",-1.676,4.458,.68,.783,.152,.137,0,"Body")
 p("be9357",-1.563,1.53,.596,.545,.128,.136,0,"Body")
 return roster
end
