import bpy, sys
img, out = sys.argv[sys.argv.index('--')+1:]
new = bpy.data.images.load(img); new.pack()
for m in bpy.data.materials:
    if m.node_tree:
        for n in m.node_tree.nodes:
            if n.type == 'TEX_IMAGE': n.image = new; n.interpolation = 'Closest'
meshes = [o for o in bpy.data.objects if o.type == 'MESH']
worst = 0; done = set()
for o in meshes:
    if o.data.name in done: continue
    done.add(o.data.name)
    uv = o.data.uv_layers.active.data
    for poly in o.data.polygons:
        pts = [(uv[l].uv[0]*1000, (1-uv[l].uv[1])*600) for l in poly.loop_indices]
        cx, cy = sum(p[0] for p in pts)/len(pts), sum(p[1] for p in pts)/len(pts)
        c, r = int(cx//100), int(cy//100); t = r*10+c
        for l, (x, y) in zip(poly.loop_indices, pts):
            fx, fy = (x-c*100-10)/80, (y-r*100-10)/80
            worst = max(worst, abs(fx-round(fx)), abs(fy-round(fy)))
            fx, fy = round(fx), round(fy)
            uv[l].uv = ((t%8*128+32+fx*64)/1024, 1-(t//8*128+32+fy*64)/1024)
bpy.ops.object.select_all(action='DESELECT')
for o in meshes: o.select_set(True); o.location = (0,0,0)
print('MESHES', len(meshes), 'worst uv offset', worst)
bpy.ops.export_scene.gltf(filepath=out, use_selection=True, export_format='GLB', export_yup=True, export_apply=True)
