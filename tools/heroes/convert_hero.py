"""Turn a supplied static hero FBX into a skinned, game-ready one. The source file is only read.
blender --background --factory-startup --disable-autoexec --python tools/convert_hero.py -- <Id> <src.fbx> <outdir>
Shapes come only from the supplied meshes: scaled, thinned, weighted, straightened. `mirror` copies the
straight arm over the bent one."""
import bpy, sys, re, os, json, math
import numpy as np
from mathutils import Vector

ID, SRC, OUT = sys.argv[sys.argv.index("--") + 1:][:3]
S = 0.5  # source units -> studs
# joints are for one side as (distance from the middle, y, z) in source units
CFG = {
 "Gojo":   dict(cx=-11.32, armL=[(.95,-.05,8.35),(1.24,-.07,7.05),(1.62,-.2,5.75)], leg=[(.45,0,5.5),(.8,0,3.3),(1.09,0,.85)], legTo=[(.45,0,5.5),(.53,0,3.3),(.6,0,.85)]),
 "Megumi": dict(cx=11.32, armL=[(.95,-.05,8.35),(1.35,-.07,7.0),(1.3,-.2,5.4)], armR=[(.95,-.05,8.35),(1.6,-.07,7.1),(2.12,-.2,5.75)], leg=[(.5,0,5.2),(.57,0,3.3),(.67,0,1.3)]),
 "Yuta":   dict(cx=0.0, mirror="L", armL=[(.95,-.05,8.4),(1.4,-.05,7.1),(1.3,-.2,5.5)], leg=[(.45,0,5.7),(.68,0,3.3),(.77,0,1.0)]),
 "Toji":   dict(cx=5.62, mirror="L", armL=[(1.05,0,8.45),(1.32,0,7.0),(1.48,-.12,5.65)],
                legL=[(.48,.1,5.6),(.28,.44,3.5),(.09,.78,1.4)], legR=[(.5,-.1,5.6),(.28,-.35,3.4),(.07,-.6,1.1)], legTo=[(.5,0,5.6),(.56,0,3.45),(.6,0,1.25)]),
 "Sukuna": dict(cx=-5.665, mirror="R", armR=[(.95,0,8.3),(1.3,0,6.6),(1.4,-.2,5.0)], leg=[(.55,0,5.3),(.78,0,3.2),(.87,0,1.1)]),
}[ID]
HAND = re.compile(r"^(Palm|Finger|Thumb|Knuckle|Grip)")
BENT = {"Yuta": r"^(LeftSleeve|RaisedArm|Grip|Fingers|Thumb\.001)", "Sukuna": r"^(RaisedSleeve|ElbowCuff|Arm$|WristInk|Fingers|Palm\.001|Palm crease|Thumb\.001)",
        "Toji": r"^(LeftSleeve|Deltoid$|Bicep|Elbow|LeftArm|Knuckle|Finger(\.00[123])?$|Palm$|Thumb$)"}.get(ID)
TORSO = re.compile(r"^(Leather bindings|Canvas|Shoulder|Harness|Armhole|Back yoke|Seat|Belt|Knot|Waist|Drawstring|Stopper|Obi|Brocade|Cowl|PressedPleat|Hakama|Overlap)")
SKIRT = re.compile(r"^(PressedPleat|Hakama|Overlap)")

bpy.ops.object.select_all(action="SELECT"); bpy.ops.object.delete()
bpy.ops.import_scene.fbx(filepath=SRC)
smooth = lambda a, b, x: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1))  # a may be above b
def side(pts, s): return [np.array((p[0]*s, p[1], p[2]), float) for p in pts]
armSrc = {"Left": CFG.get("armL") or CFG["armR"], "Right": CFG.get("armR") or CFG["armL"]}
legSrc = {"Left": CFG.get("legL") or CFG["leg"], "Right": CFG.get("legR") or CFG["leg"]}
sgn = {"Left": 1, "Right": -1}  # the hero looks toward -Y, so its left is +X
def hang(p):  # same lengths, arm straight down and a little outward
    p = [np.array(q, float) for q in p]; d = np.array((.2, 0, -1)); d /= np.linalg.norm(d)
    e = p[0] + d*np.linalg.norm(p[1]-p[0]); return [p[0], e, e + d*np.linalg.norm(p[2]-p[1])]
J, T = {}, {}
for s in sgn:
    J[s+"Arm"], T[s+"Arm"] = side(armSrc[s], sgn[s]), side(hang(armSrc[s]), sgn[s])
    J[s+"Leg"], T[s+"Leg"] = side(legSrc[s], sgn[s]), side(CFG.get("legTo") or legSrc[s], sgn[s])
WAIST, NECK = 6.1, 9.15
HIP = legSrc["Left"][0][2]

def rot(a, b):
    a, b = a/np.linalg.norm(a), b/np.linalg.norm(b)
    return np.array(Vector(a).rotation_difference(Vector(b)).to_matrix())
MOVE = {}  # bone -> (rotation, source pivot, target pivot)
for limb, (up, lo, end) in {"Arm": ("UpperArm","LowerArm","Hand"), "Leg": ("UpperLeg","LowerLeg","Foot")}.items():
    for s in sgn:
        j, t = J[s+limb], T[s+limb]
        r1, r2 = rot(j[1]-j[0], t[1]-t[0]), rot(j[2]-j[1], t[2]-t[1])
        MOVE[s+up] = (r1, j[0], t[0]); MOVE[s+lo] = (r2, j[1], t[1])
        MOVE[s+end] = (r2 if limb == "Arm" else np.eye(3), j[2], t[2])

def chain(P, j, names, first, r=.22):
    """Weights along a limb; `first` = weight of the limb against the body."""
    u1, u2 = [(b-a)/np.linalg.norm(b-a) for a, b in ((j[0],j[1]),(j[1],j[2]))]
    mid = (u1+u2)/np.linalg.norm(u1+u2)
    w1 = smooth(-r, r, (P-j[1])@mid); w2 = smooth(-.12, .12, (P-j[2])@u2)
    return {names[0]: first*(1-w1), names[1]: first*w1*(1-w2), names[2]: first*w1*w2}

def weigh(name, P, c):
    n, one = len(P), np.ones(len(P))
    s = "Left" if c[0] > 0 else "Right"
    if ID == "Toji" and c[2] < 5.2 and not TORSO.match(name) and not HAND.match(name):
        front = re.match(r"^(Front|Ankle$|Slipper|Sole$|SoleTrim$|Pleat\.00[5-9])", name); s = "Right" if front else "Left"
    if c[2] > 9.2 and not TORSO.match(name) and not re.match(r"^(Hem|High|Standing|Collar|Button|Gold|Glint\.00[12]$)", name) or (name.startswith(("Eye","Glint")) and c[2] > 9.5):
        return {"Head": one}, "Head"
    if name == "Neck" or name.startswith("Neck tendon"):
        w = smooth(8.95, 9.35, P[:,2]); return {"Head": w, "UpperTorso": 1-w}, "Body"
    if HAND.match(name): return {s+"Hand": one}, "Body"
    if SKIRT.match(name):
        d = .85*(1-smooth(1.8, HIP, P[:,2]))
        l = smooth(-.7, .7, P[:,0]); k = 1-smooth(2.6, 3.9, P[:,2])
        return {"LowerTorso": 1-d, "LeftUpperLeg": d*l*(1-k), "RightUpperLeg": d*(1-l)*(1-k), "LeftLowerLeg": d*l*k, "RightLowerLeg": d*(1-l)*k}, "Body"
    if (abs(c[0]) > 1.0 and c[2] > 4.6 or name.startswith(("Deltoid", "Sleeve"))) and not TORSO.match(name) and not name.startswith(("Trouser","Front","Rear","Pleat")):
        j = J[s+"Arm"]; u = (j[1]-j[0])/np.linalg.norm(j[1]-j[0])
        f = smooth(-.35, .25, (P-j[0])@u)
        if name.startswith(("Wrist","Stud")) or c[2] < 6.4: f = one
        w = chain(P, j, [s+"UpperArm", s+"LowerArm", s+"Hand"], f)
        if not name.startswith(("Wrist","Forearm")): w[s+"LowerArm"] = w[s+"LowerArm"]+w.pop(s+"Hand")
        w["UpperTorso"] = 1-f; return w, "Body"
    if c[2] < 5.2 and not TORSO.match(name):
        if re.match(r"^(Leather|Welt|Rubber|Quarter|Lace|Slipper|Sole|BackShoe|Sandal|Tabi)", name): return {s+"Foot": one}, "Body"
        f = 1-smooth(HIP-.5, HIP+.35, P[:,2])
        w = chain(P, J[s+"Leg"], [s+"UpperLeg", s+"LowerLeg", s+"Foot"], f, .35)
        w[s+"LowerLeg"] = w[s+"LowerLeg"]+w.pop(s+"Foot"); w["LowerTorso"] = 1-f; return w, "Body"
    if re.match(r"^(Seat|Belt$|BeltT|Knot|Drawstring|Stopper|Obi|Brocade)", name) or (ID == "Toji" and name == "Waist"): return {"LowerTorso": one}, "Body"
    if re.match(r"^(Leather bindings|Canvas|Shoulder strap|Harness)", name): return {"UpperTorso": one}, "Body"
    w = smooth(WAIST-.5, WAIST+.5, P[:,2]); return {"UpperTorso": w, "LowerTorso": 1-w}, "Body"

def new_hand(s, top, k):
    """One clean relaxed hand: wrist, palm, four fingers side by side and a thumb. The palm faces the thigh."""
    down = np.array((.2*sgn[s], 0, -1.)); down /= np.linalg.norm(down)
    fwd = np.array((0, -1., 0)); inn = np.cross(fwd, down); inn *= -sgn[s]*np.sign(inn[0])
    V, F = [], []
    def tube(rings, n):  # rings: centre, half width, half depth, width axis, depth axis
        base = len(V)
        for c, w, d, a, b in rings:
            for i in range(n):
                t = 2*math.pi*(i+.5)/n; x, y = math.cos(t), math.sin(t)
                x, y = np.sign(x)*abs(x)**.75, np.sign(y)*abs(y)**.75
                V.append(c + a*w*x + b*d*y)
        for r in range(len(rings)-1):
            for i in range(n):
                q = base+r*n; F.append((q+i, q+(i+1)%n, q+n+(i+1)%n, q+n+i))
        F.append(tuple(base+i for i in range(n))[::-1]); F.append(tuple(base+(len(rings)-1)*n+i for i in range(n)))
    at = lambda f, d, i=0: fwd*f*k + down*d*k + inn*i*k
    tube([(at(0,z), w*k, t*k, fwd, inn) for z, w, t in ((-.12,.13,.105),(-.02,.15,.125),(.08,.18,.125),(.24,.22,.125),(.40,.225,.115),(.50,.215,.095),(.53,.19,.07))], 14)
    def digit(p, d, side, r, bones, bend, flat=.95):
        rings = []; d = d/np.linalg.norm(d); n = len(bones)
        ax = side/np.linalg.norm(side)
        for i, L in enumerate(bones):
            nrm = np.cross(ax, d); rr = r*(1-.1*i)
            rings.append((p, rr*k, rr*k*flat, ax, nrm)); p = p + d*L*k
            if i == n-1:
                rings.append((p-d*.05*k, rr*.93*k, rr*.9*k*flat, ax, nrm)); rings.append((p-d*.012*k, rr*.7*k, rr*.65*k*flat, ax, nrm)); rings.append((p, rr*.35*k, rr*.3*k*flat, ax, nrm))
            else:
                c, q = math.cos(math.radians(bend[i])), math.sin(math.radians(bend[i]))
                t = inn - d*(inn@d); t /= np.linalg.norm(t); d = d*c + t*q
        tube(rings, 10)
    for i, (f, L) in enumerate(((.158,.95),(.054,1.05),(-.052,1.0),(-.153,.82))):  # index to little finger
        lean = down + fwd*(.05-.035*i) + inn*(.10+.05*i)
        digit(at(f, .40), lean, fwd, .06 if i < 3 else .053, (.24*L, .16*L, .13*L), (20+4*i, 20+4*i))
    digit(at(.13, .10, .03), down*.8 + fwd*.62 + inn*.35, fwd*.7 - down*.5, .066, (.20, .17, .13), (14, 16))
    V = np.array(V) + top
    me = bpy.data.meshes.new("h"); me.from_pydata(V.tolist(), [], F)  # let Blender turn every face outward
    import bmesh
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    return V, [tuple(p.vertices) for p in me.polygons]

def ratio(name, tris):
    if tris < 60: return 1
    if name.startswith("Hem"): return .12
    if re.match(r"^(Stud|Glint|Gold|Button|Stopper|Catch|Concha|Iris shimmer|Limbus)", name): return .14
    if re.match(r"^(Eyelash|Sclera|Lid|Iris|Pupil|Lens)", name): return .3
    if re.match(r"^(ObiEdge|Brocade)", name): return .3
    if name.startswith("SculptHair"): return .5
    if name.startswith("Sculpt"): return .5
    if re.match(r"^(Trousers|Sleeve|RightSleeve)", name) and tris > 2000: return .35
    if re.match(r"^(Backseam|Side seam|Panel)", name): return .3
    return .6

groups, colours, report = {"Head": [], "Body": []}, [], dict(id=ID, source_triangles=0, mirrored=0, left_out=[])
def hexof(m):
    h = re.match(r"^([0-9a-fA-F]{6})", m.name if m else ""); 
    if h: return h.group(1).lower()
    c = m.diffuse_color if m else (1,1,1)  # stored linear, textures are sRGB
    f = lambda v: 12.92*v if v <= .0031308 else 1.055*v**(1/2.4)-.055
    return "%02x%02x%02x" % tuple(round(255*f(min(1,max(0,v)))) for v in c[:3])
HANDS = {}
for o in [o for o in bpy.data.objects if o.type == "MESH"]:
    name = o.name.split("_", 1)[-1]; report["source_triangles"] += sum(len(f.vertices)-2 for f in o.data.polygons)
    if BENT and re.match(BENT, name): report["left_out"].append(name); continue
    tris = sum(len(f.vertices)-2 for f in o.data.polygons)
    if ratio(name, tris) < 1:
        m = o.modifiers.new("d", "DECIMATE"); m.ratio = ratio(name, tris)
    me = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    P = np.array([o.matrix_world@v.co for v in me.vertices], float).reshape(-1, 3); P[:,0] -= CFG["cx"]
    c = (P.min(0)+P.max(0))/2
    if HAND.match(name):  # the supplied hands were balls with cut-off sticks: remember where, build better ones below
        s_ = "Left" if c[0] > 0 else "Right"; r, a, t = MOVE[s_+"Hand"]; q = (P-a)@r.T+t
        old = HANDS.setdefault(s_, dict(top=-9., low=99., col=[])); old["top"] = max(old["top"], q[:,2].max()); old["low"] = min(old["low"], q[:,2].min())
        if name.startswith(("Palm", "Finger")) and "crease" not in name: old["col"] += [hexof(m) for m in o.data.materials]
        continue
    W, grp = weigh(name, P, c)
    Q = np.zeros_like(P)
    for b, w in W.items():
        r, a, t = MOVE.get(b, (np.eye(3), np.zeros(3), np.zeros(3))); Q += w[:,None]*((P-a)@r.T+t)
    mats = [hexof(m) for m in o.data.materials] or ["ffffff"]
    F = [(tuple(p.vertices), mats[min(p.material_index, len(mats)-1)]) for p in me.polygons]
    groups[grp].append((Q, F, W))
    if CFG.get("mirror") and any(("Arm" in b or "Hand" in b) for b in W) and (c[0] > 0) == (CFG["mirror"] == "L"):
        flip = lambda b: b.replace("Left","#").replace("Right","Left").replace("#","Right")
        groups[grp].append((Q*np.array((-1,1,1)), [(v[::-1], m) for v, m in F], {flip(b): w for b, w in W.items()})); report["mirrored"] += 1
    colours += [m for _, m in F]
known = next(iter(HANDS.values()))
for s_ in sgn:
    old = HANDS.get(CFG and {"L": "Left", "R": "Right"}.get(CFG.get("mirror")) or s_, known); d = np.array((.2*sgn[s_], 0, -1.))
    d /= np.linalg.norm(d); a = T[s_+"Arm"][2]; col = max(set(old["col"]), key=old["col"].count); top = a + d*(a[2]-old["top"])
    # the bare forearm: slim its end down to the wrist, so the hand grows out of it without a gap or a step
    bare = [g for g in groups["Body"] if s_+"LowerArm" in g[2] and all(m == col for _, m in g[1])]
    if bare:
        ends = np.concatenate([g[0] for g in bare]); far = (ends@d).max(); rim = ends[ends@d > far-.1]
        mid = (rim.min(0)+rim.max(0))/2; top = mid + d*(far-mid@d); half = (rim.max(0)-rim.min(0))/2
        for Q, _, _ in bare:
            t = smooth(.9, 0, far-Q@d)[:,None]; axis = top + np.outer((Q-top)@d, d); off = Q-axis
            fit = np.array((.128/max(half[0],.01), .155/max(half[1],.01), 1.)); Q[:] = axis + off*(1-t+t*np.minimum(fit, 1.3))
        report.setdefault("forearm", {})[s_] = [round(float(x), 3) for x in (*top, *half)]
    V, F = new_hand(s_, top, 1.05)
    groups["Body"].append((V, [(f, col) for f in F], {s_+"Hand": np.ones(len(V))})); colours.append(col)
report["hands"] = {k: [float(v["top"]), float(v["low"]), sorted(set(v["col"]))] for k, v in HANDS.items()}
colours = sorted(set(colours))
for o in list(bpy.data.objects): bpy.data.objects.remove(o)

# palette: one 128 px texture, one flat cell per colour
N, CELL = 128, 16; img = bpy.data.images.new(ID+"_Palette", N, N); px = np.ones((N, N, 4), np.float32)
assert len(colours) <= (N//CELL)**2, len(colours)
for i, h in enumerate(colours):
    x, y = (i % 8)*CELL, (i//8)*CELL; px[y:y+CELL, x:x+CELL, :3] = [int(h[k:k+2], 16)/255 for k in (0, 2, 4)]
img.pixels.foreach_set(px.ravel()); img.filepath_raw = os.path.abspath(os.path.join(OUT, ID+"_Palette.png")); img.file_format = "PNG"; img.save()
mat = bpy.data.materials.new(ID); mat.use_nodes = True; nt = mat.node_tree
tex = nt.nodes.new("ShaderNodeTexImage"); tex.image = img; tex.interpolation = "Closest"
bs = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"); nt.links.new(tex.outputs[0], bs.inputs["Base Color"]); bs.inputs["Roughness"].default_value = .85

# skeleton, already in the straight pose
arm = bpy.data.objects.new(ID+"_Rig", bpy.data.armatures.new(ID+"_Rig")); bpy.context.scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode="EDIT"); eb = arm.data.edit_bones
def bone(n, a, b, parent):
    e = eb.new(n); e.head, e.tail = [Vector(np.array(q, float)*S) for q in (a, b)]; e.parent = eb.get(parent) if parent else None
bone("LowerTorso", (0,0,HIP), (0,0,WAIST), None); bone("UpperTorso", (0,0,WAIST), (0,0,NECK), "LowerTorso"); bone("Head", (0,0,NECK), (0,0,10.2), "UpperTorso")
for s in sgn:
    a, l = T[s+"Arm"], T[s+"Leg"]
    bone(s+"UpperArm", a[0], a[1], "UpperTorso"); bone(s+"LowerArm", a[1], a[2], s+"UpperArm"); bone(s+"Hand", a[2], a[2]+(a[2]-a[1])*.4, s+"LowerArm")
    bone(s+"UpperLeg", l[0], l[1], "LowerTorso"); bone(s+"LowerLeg", l[1], l[2], s+"UpperLeg"); bone(s+"Foot", l[2], l[2]+np.array((0,-.6,-.3)), s+"LowerLeg")
bpy.ops.object.mode_set(mode="OBJECT")

floor = min(q[:,2].min() for g in groups.values() for q, _, _ in g); report["meshes"] = {}
for grp, items in groups.items():
    V, F, C, A, base = [], [], [], {}, 0
    for Q, f, W in items:
        V.append(Q); F += [tuple(i+base for i in v) for v, _ in f]; C += [m for _, m in f]
        for b, w in W.items(): A.setdefault(b, []).append((base, w))
        base += len(Q)
    V = np.concatenate(V); V[:,2] -= floor; V *= S
    me = bpy.data.meshes.new(ID+"_"+grp); me.from_pydata(V.tolist(), [], F); ob = bpy.data.objects.new(ID+"_"+grp, me); bpy.context.scene.collection.objects.link(ob)
    uv = me.uv_layers.new(name="UVMap")
    for p, col in zip(me.polygons, C):
        i = colours.index(col); m = ((i % 8+.5)*CELL/N, (i//8+.5)*CELL/N)
        for k, li in enumerate(p.loop_indices): uv.data[li].uv = (m[0]+.02*math.cos(k*2.1), m[1]+.02*math.sin(k*2.1))
        p.use_smooth = True
    me.materials.append(mat)
    M = np.zeros((base, len(A))); names = list(A)
    for j, b in enumerate(names):
        for st, w in A[b]: M[st:st+len(w), j] += w
    if len(names) > 4: M[M < np.sort(M, 1)[:, -4][:, None]] = 0
    M /= M.sum(1, keepdims=True)
    for j, b in enumerate(names):
        g = ob.vertex_groups.new(name=b)
        for i in np.nonzero(M[:, j] > .001)[0]: g.add([int(i)], float(M[i, j]), "REPLACE")
    bpy.context.view_layer.objects.active = ob; ob.select_set(True); bpy.ops.object.shade_smooth_by_angle(angle=math.radians(40)); 
    for md in list(ob.modifiers): bpy.ops.object.modifier_apply(modifier=md.name)
    ob.parent = arm; md = ob.modifiers.new("Armature", "ARMATURE"); md.object = arm; ob.select_set(False)
    me.calc_loop_triangles(); report["meshes"][grp] = len(me.loop_triangles)
if floor:
    bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode="EDIT")
    for e in arm.data.edit_bones: e.use_connect = False
    for e in arm.data.edit_bones: e.head.z -= floor*S; e.tail.z -= floor*S
    bpy.ops.object.mode_set(mode="OBJECT")
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, ID+".fbx"), use_selection=True, add_leaf_bones=False, bake_anim=False, mesh_smooth_type="FACE", path_mode="COPY", embed_textures=True)
report["colours"] = len(colours)

# previews: front, side, and a stride with bent joints (only to prove the skeleton works)
sc = bpy.context.scene; sc.render.engine = "BLENDER_WORKBENCH"; sh = sc.display.shading; sh.light = "STUDIO"; sh.color_type = "TEXTURE"; sh.show_cavity = True
sc.render.resolution_x, sc.render.resolution_y = 420, 700; sc.view_settings.view_transform = "Standard"
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.type = "ORTHO"; cam.data.ortho_scale = 5.8
def shot(n, ang):
    a = math.radians(ang); cam.location = (12*math.sin(a), -12*math.cos(a), 2.65); cam.rotation_euler = (math.pi/2, 0, a); sc.render.filepath = os.path.abspath(os.path.join(OUT, f"{ID}_{n}.png")); bpy.ops.render.render(write_still=True)
shot("1front", 0); shot("2side", 90); shot("3back", 180)
def turn(b, ax, deg):
    pb = arm.pose.bones[b]; from mathutils import Matrix
    m = pb.bone.matrix_local.to_3x3(); pb.rotation_mode = "QUATERNION"; pb.rotation_quaternion = (m.inverted()@Matrix.Rotation(math.radians(deg), 3, ax)@m).to_quaternion()
for b, d in dict(LeftUpperLeg=-32, LeftLowerLeg=25, RightUpperLeg=22, RightLowerLeg=30, LeftUpperArm=30, LeftLowerArm=-35, RightUpperArm=-45, RightLowerArm=-70).items(): turn(b, "X", d)
bpy.context.view_layer.update(); shot("4stride", 40)
report["triangles"] = sum(report["meshes"].values()); print("REPORT", json.dumps(report))
