# Renders island data. args: glb atlas outdir size ids...   (id 'map' = all ten together)
import bpy, json, math, sys, os
from mathutils import Matrix, Vector
glb, atlas, out, W, *ids = sys.argv[sys.argv.index('--')+1:]; W = int(W)
C = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))  # y-up to z-up
def wipe():
    bpy.ops.wm.read_factory_settings(use_empty=True)
def load():
    bpy.ops.import_scene.gltf(filepath=glb); K = {}
    for o in [o for o in bpy.data.objects if o.type == 'MESH']:
        n = o.name.split('.')[0].replace('OBZ_', ''); me = o.data; M = o.matrix_world.to_3x3(); uv = me.uv_layers.active.data
        v = [C.transposed() @ (M @ x.co) for x in me.vertices]; big = max(max(abs(c) for c in p) for p in v)*2; big /= 1.44 if 'Tuft' in n else 1
        K[n] = ([p/big for p in v], [tuple(p.vertices) for p in me.polygons], [[tuple(uv[l].uv) for l in p.loop_indices] for p in me.polygons])
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    v, f, u = K['Stone']
    def cell(t): return [[((t % 8*128+32+round((a*1024-32)/64)*64)/1024, 1-(t//8*128+32+round(((1-b)*1024-32)/64)*64)/1024) for a, b in q] for q in u]
    K['MushCap'], K['CryptBricks'] = (v, f, cell(62)), (v, f, cell(63)); return K
def mat(name, color=None, kind='s'):
    m = bpy.data.materials.new(name); m.use_nodes = True; T = m.node_tree; p = next(n for n in T.nodes if n.type == 'BSDF_PRINCIPLED'); p.inputs['Roughness'].default_value = .9; p.inputs['Specular IOR Level'].default_value = .1
    if color is None:
        t = T.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(atlas, check_existing=True); t.interpolation = 'Closest'
        T.links.new(t.outputs['Color'], p.inputs['Base Color']); g = T.nodes.new('ShaderNodeMath'); g.operation = 'GREATER_THAN'; g.inputs[1].default_value = .5; T.links.new(t.outputs['Alpha'], g.inputs[0]); T.links.new(g.outputs[0], p.inputs['Alpha']); return m
    lin = [(c/12.92 if c <= .04045 else ((c+.055)/1.055)**2.4) for c in (int(color[i:i+2], 16)/255 for i in (0, 2, 4))]+[1]
    p.inputs['Base Color'].default_value = lin
    if kind.endswith('n') : p.inputs['Emission Color'].default_value = lin; p.inputs['Emission Strength'].default_value = 1.6
    if kind == 'g': p.inputs['Emission Color'].default_value = lin; p.inputs['Emission Strength'].default_value = .8
    if kind == 'w': p.inputs['Alpha'].default_value = .72; p.inputs['Roughness'].default_value = .15; p.inputs['Specular IOR Level'].default_value = .5; p.inputs['Emission Color'].default_value = lin; p.inputs['Emission Strength'].default_value = .12
    return m
CUBE = ([Vector((x, y, z)) for x in (-.5, .5) for y in (-.5, .5) for z in (-.5, .5)], [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)])
CV = [Vector((x, math.cos(i/20*math.tau)*.5, math.sin(i/20*math.tau)*.5)) for x in (-.5, .5) for i in range(20)]
CYL = (CV, [tuple(range(19, -1, -1)), tuple(range(20, 40))]+[(i, (i+1) % 20, 20+(i+1) % 20, 20+i) for i in range(20)])
def rot(r): return Matrix.Rotation(math.radians(r[0]), 3, 'X') @ Matrix.Rotation(math.radians(r[1]), 3, 'Y') @ Matrix.Rotation(math.radians(r[2]), 3, 'Z')
def build(d, K, world, lamps=True, turn=True):
    base = rot((0, d['turn'] if turn else 0, 0)); off = Vector((d['x'], 0, d['z'])) if world else Vector((0, 0, 0))
    buckets = {}
    def add(key, src, pos, size, r, uvs=None):
        V, F, U = buckets.setdefault(key, ([], [], [])); b = len(V); M = base @ r; p0 = base @ Vector(pos)+off
        V += [C @ (M @ Vector((p.x*size[0], p.y*size[1], p.z*size[2]))+p0) for p in src[0]]
        F += [tuple(b+i for i in f) for f in src[1]]; U += [q for f in uvs for q in f] if uvs else []
    I = Matrix.Identity(3)
    def tuft(n, x, y, z): add('tex', K[n+'Tuft'], (x, y, z), (1, 1, 1), rot((0, (x*37+y*61+z*17) % 90, 0)), K[n+'Tuft'][2])
    for n, x, y, z in d['blocks']:
        s = .999 if 'Leaves' in n else 1; add('tex', K[n], (x, y, z), (s, s, s), I, K[n][2])
        if 'Leaves' in n: tuft(n, x, y, z)
    for n, x, y, z, a, b, c, rx, ry, rz in d['extra']: add('tex', K[n], (x, y, z), (a, b, c), rot((rx, ry, rz)), K[n][2])
    for x, y, z, a, b, c, rx, ry, rz, col, k in d['parts']: add((col, k), CYL if k[0] == 'c' else CUBE, (x, y, z), (a, b, c), rot((rx, ry, rz)))
    for key, (V, F, U) in buckets.items():
        me = bpy.data.meshes.new('m'); me.from_pydata(V, [], F)
        if U:
            l = me.uv_layers.new(); l.data.foreach_set('uv', [c for q in U for c in q])
        name = key if key == 'tex' else '%s_%s' % key; me.materials.append(bpy.data.materials.get(name) or (mat('tex') if key == 'tex' else mat(name, *key)))
        bpy.context.scene.collection.objects.link(bpy.data.objects.new(d['id'], me))
    if lamps:
        for x, y, z, col, pw in d['lights']:
            L = bpy.data.lights.new('l', 'POINT'); L.energy = 26*pw*lamps; L.color = [int(col[i:i+2], 16)/255 for i in (0, 2, 4)]; L.shadow_soft_size = .3; L.use_shadow = False
            o = bpy.data.objects.new('l', L); o.location = C @ (base @ Vector((x, y, z))+off); bpy.context.scene.collection.objects.link(o)
def stage(look, dist, az, el, lens=50, dusk=False, h=None, sunaz=None, fit=True):
    S = bpy.context.scene
    try: S.render.engine = 'BLENDER_EEVEE'
    except TypeError: S.render.engine = 'BLENDER_EEVEE_NEXT'
    S.eevee.taa_render_samples = 48
    for k, v in (('use_shadows', True), ('use_raytracing', True)):
        if hasattr(S.eevee, k): setattr(S.eevee, k, v)
    S.view_settings.view_transform = 'Standard'; S.render.resolution_x = W; S.render.resolution_y = h or int(W*.62)
    w = bpy.data.worlds.new('w'); S.world = w; w.use_nodes = True; T = w.node_tree; bg = next(n for n in T.nodes if n.type == 'BACKGROUND')
    c = T.nodes.new('ShaderNodeTexCoord'); s = T.nodes.new('ShaderNodeSeparateXYZ'); m = T.nodes.new('ShaderNodeMapRange'); m.inputs[1].default_value = -.7; m.inputs[2].default_value = .55; r = T.nodes.new('ShaderNodeValToRGB')
    E = r.color_ramp.elements
    st = [(0, (.045, .035, .10)), (.42, (.20, .10, .24)), (.56, (.62, .26, .22)), (1, (.05, .05, .17))] if dusk else [(0, (.42, .66, .90)), (.45, (.55, .78, .96)), (.62, (.30, .58, .90)), (1, (.08, .27, .70))]
    E[0].position, E[0].color = st[0][0], (*st[0][1], 1); E[1].position, E[1].color = st[-1][0], (*st[-1][1], 1)
    for p, q in st[1:-1]: e = E.new(p); e.color = (*q, 1)
    T.links.new(c.outputs['Generated'], s.inputs[0]); T.links.new(s.outputs['Z'], m.inputs[0]); T.links.new(m.outputs[0], r.inputs[0]); T.links.new(r.outputs[0], bg.inputs[0]); bg.inputs[1].default_value = 1.5 if dusk else .85
    L = bpy.data.lights.new('sun', 'SUN'); L.energy = 1.3 if dusk else 3.6; L.color = (1, .62, .45) if dusk else (1, .94, .82); L.angle = .02; o = bpy.data.objects.new('sun', L); S.collection.objects.link(o)
    o.rotation_euler = (math.radians(66 if dusk else 48), 0, math.radians(sunaz if sunaz is not None else az+130))
    a, e = math.radians(az), math.radians(el); t = C @ Vector(look)
    cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); cam.data.lens = lens; cam.data.clip_end = 2000; S.collection.objects.link(cam); S.camera = cam
    if fit:  # frame everything
        d = Vector((math.cos(a)*math.cos(e), math.sin(a)*math.cos(e), math.sin(e))); R = d.to_track_quat('Z', 'Y').to_matrix(); X, Y = R.col[0], R.col[1]
        P = [v.co for o in bpy.data.objects if o.type == 'MESH' for v in o.data.vertices]; tu = 18/lens; tv = tu*S.render.resolution_y/S.render.resolution_x
        u, v = [p.dot(X) for p in P], [p.dot(Y) for p in P]; t = X*(max(u)+min(u))/2+Y*(max(v)+min(v))/2; dist = max(max(abs((p-t).dot(X))/tu, abs((p-t).dot(Y))/tv)+p.dot(d) for p in P)*1.03
    cam.location = t+Vector((math.cos(a)*math.cos(e), math.sin(a)*math.cos(e), math.sin(e)))*dist; cam.rotation_euler = (t-cam.location).to_track_quat('-Z', 'Y').to_euler()
D = {f[:-5]: json.load(open('assets/islands/'+f)) for f in os.listdir('assets/islands') if f.endswith('.json')}
# az 90 looks at the front from straight ahead (game -z)
VIEW = dict(oak=(3.6, 29, 62, 20), farm=(2.5, 33, 118, 24), trader=(1.2, 23, 66, 22), mushroom=(2.5, 34, 64, 22), vending=(2.2, 23, 66, 18), dead=(4, 36, 62, 18), ruin=(3, 34, 62, 24), castle=(3.5, 53, 66, 20), skydock=(3.8, 42, 60, 18), wreck=(1.8, 35, 64, 22))
for i in ids:
    wipe(); K = load()
    if i == 'map':
        for d in D.values(): build(d, K, True, 0)
        build(dict(id='home', x=0, z=0, turn=0, blocks=[['PolishedAndesite', x, 0, z] for x in range(-1, 3) for z in range(-1, 3) if (x, z) != (0, 0)]+[['GrassBlock', 0, 0, 0]], extra=[], parts=[], lights=[]), K, True, 0)
        stage((5, -4, 3), 118, 58, 34, 40, h=int(W*.6), sunaz=150)
    else:
        y, dist, az, el = VIEW[i.split('@')[0]]; dusk = i.endswith('@dusk'); build(D[i.split('@')[0]], K, False, 2.2 if dusk else .8, False); eye = i.endswith('@eye')
        if eye: stage((0, 2.6, 0), D[i.split('@')[0]]['r']+7, az, 9, 24, False, fit=False)
        else: stage((0, y, 0), dist, az, el, 50, dusk)
    bpy.context.scene.render.image_settings.file_format = 'JPEG'; bpy.context.scene.render.image_settings.quality = 93
    bpy.context.scene.render.filepath = os.path.abspath(f"{out}/{i.replace('@', '_')}.jpg"); bpy.ops.render.render(write_still=True); print('DONE', i)
