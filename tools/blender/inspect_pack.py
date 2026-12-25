import bpy, bmesh, json
rows=[]
print("VER",bpy.app.version_string)
for i in bpy.data.images: print("IMG",i.name,i.filepath,tuple(i.size))
print("COLL",[(c.name,len(c.objects)) for c in bpy.data.collections][:45])
n=0
for o in bpy.data.objects:
    if o.type!='MESH': print("OBJ",o.name,o.type,o.parent and o.parent.name); continue
    n+=1
    if n>62: continue
    bm=bmesh.new(); bm.from_mesh(o.data)
    ws=[o.matrix_world@v.co for v in bm.verts]
    mn=[round(min(w[i] for w in ws),2) for i in range(3)]; mx=[round(max(w[i] for w in ws),2) for i in range(3)]
    print(o.name,'|',o.parent and o.parent.name,'v',len(bm.verts),'f',len(bm.faces),mn,mx,'nonman',sum(not e.is_manifold for e in bm.edges),'loose',sum(not v.link_faces for v in bm.verts),'degen',sum(f.calc_area()<1e-9 for f in bm.faces),[m and m.name for m in o.data.materials],len(o.data.uv_layers),[m.type for m in o.modifiers],[round(s,2) for s in o.scale],'smooth',sum(f.smooth for f in bm.faces))
    bm.free()
print("MESHES",n)
