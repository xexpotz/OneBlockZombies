# The 45 supplied cubes with the HD atlas, plus leaf cubes and the crossed sprays that stick out of them.
import bpy, sys, math
img, out = sys.argv[sys.argv.index('--')+1:]
new = bpy.data.images.load(img); new.pack()
for m in bpy.data.materials:
    if m.node_tree:
        for n in m.node_tree.nodes:
            if n.type == 'TEX_IMAGE': n.image = new; n.interpolation = 'Closest'
at = lambda t, fx, fy: ((t%8*128+32+fx*64)/1024, 1-(t//8*128+32+fy*64)/1024)
meshes = [o for o in bpy.data.objects if o.type == 'MESH']
done = set()
for o in meshes:
    if o.data.name in done: continue
    done.add(o.data.name)
    uv = o.data.uv_layers.active.data
    for poly in o.data.polygons:
        pts = [(uv[l].uv[0]*1000, (1-uv[l].uv[1])*600) for l in poly.loop_indices]
        cx, cy = sum(p[0] for p in pts)/len(pts), sum(p[1] for p in pts)/len(pts)
        c, r = int(cx//100), int(cy//100)
        for l, (x, y) in zip(poly.loop_indices, pts):
            uv[l].uv = at(r*10+c, round((x-c*100-10)/80), round((y-r*100-10)/80))
stone = next(o for o in meshes if o.name.split('.')[0].endswith('Stone') and 'obble' not in o.name)
dim = max(stone.dimensions)
extra = []
for name, t in (('Leaves', 58), ('PurpleLeaves', 59)):
    o = stone.copy(); o.data = stone.data.copy(); o.name = o.data.name = name
    bpy.context.scene.collection.objects.link(o)
    uv = o.data.uv_layers.active.data
    for l in uv:  # stone is tile 0: same corners, other cell
        fx, fy = (l.uv[0]*1024-32)/64, ((1-l.uv[1])*1024-32)/64
        l.uv = at(t, round(fx), round(fy))
    extra.append(o)
for name, t in (('LeavesTuft', 60), ('PurpleLeavesTuft', 61)):
    v, f, uvs = [], [], []
    h, w = .72, .98  # reaches past the block, in block widths
    quads = [[(-w*.7,-w*.7,-h),(w*.7,w*.7,-h),(w*.7,w*.7,h),(-w*.7,-w*.7,h)], [(-w*.7,w*.7,-h),(w*.7,-w*.7,-h),(w*.7,-w*.7,h),(-w*.7,w*.7,h)]]
    for q in quads:
        for flip in (False, True):
            b = len(v); v += [tuple(c*dim for c in p) for p in q]
            order = [0,1,2,3]; f.append(tuple(b+i for i in (reversed(order) if flip else order)))
            corner = [(0,1),(1,1),(1,0),(0,0)]
            uvs += [corner[i] for i in (reversed(order) if flip else order)]
    me = bpy.data.meshes.new(name); me.from_pydata(v, [], f)
    layer = me.uv_layers.new()
    for l, (x, y) in zip(layer.data, uvs): l.uv = at(t, x, y)
    me.materials.append(stone.data.materials[0])
    me.normals_split_custom_set([(0,0,1)]*len(me.loops))
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); extra.append(o)
bpy.ops.object.select_all(action='DESELECT')
for o in meshes+extra: o.select_set(True); o.location = (0,0,0)
print('MESHES', len(meshes), '+', len(extra), 'from', stone.name, dim, [tuple(round(x,2) for x in o.dimensions) for o in extra])
bpy.ops.export_scene.gltf(filepath=out, use_selection=True, export_format='GLB', export_yup=True, export_apply=True)
