# Re-imports the exported GLBs, checks them against rig.json and renders contact sheets.
import bpy, sys, os, json, math
from mathutils import Vector, Matrix, Quaternion
args = sys.argv[sys.argv.index("--") + 1:]; OUT = os.path.abspath(args[0]); mode = args[1]; names = args[2].split(",") if len(args) > 2 else None
rig = json.load(open(OUT + "/rig.json")); names = names or list(rig)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene; sc.world = bpy.data.worlds.new("w"); sc.world.use_nodes = True
bg = next(n for n in sc.world.node_tree.nodes if n.type == "BACKGROUND"); bg.inputs[0].default_value = (.55, .58, .66, 1); bg.inputs[1].default_value = .9
try: sc.render.engine = "BLENDER_EEVEE"
except TypeError: sc.render.engine = "BLENDER_EEVEE_NEXT"
sc.view_settings.view_transform = "Standard"
sun = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN")); sun.data.energy = 2.2; sun.data.use_shadow = False; sun.rotation_euler = (.7, .2, 2.6); sc.collection.objects.link(sun)
def load(n):
    before = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f"{OUT}/glb/{n}.glb")
    new = [o for o in bpy.data.objects if o not in before]
    return next(o for o in new if o.type == "MESH" and o.find_armature()), next(o for o in new if o.type == "ARMATURE"), new
def shadefix(ob):
    m = ob.data.materials[0]; nt = m.node_tree; b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"); t = next(n for n in nt.nodes if n.type == "TEX_IMAGE")
    a = nt.nodes.new("ShaderNodeVertexColor"); a.layer_name = ob.data.color_attributes[0].name
    x = nt.nodes.new("ShaderNodeVectorMath"); x.operation = "MULTIPLY"; nt.links.new(t.outputs[0], x.inputs[0]); nt.links.new(a.outputs[0], x.inputs[1])
    for l in list(b.inputs["Base Color"].links): nt.links.remove(l)
    nt.links.new(x.outputs[0], b.inputs["Base Color"]); m.use_backface_culling = True
def check(n, ob, ao):
    r = rig[n]; me = ob.data; me.calc_loop_triangles(); W = [ob.matrix_world @ v.co for v in me.vertices]
    R = [(w.x, w.z, -w.y) for w in W]; mn = [min(q[i] for q in R) for i in range(3)]; mx = [max(q[i] for q in R) for i in range(3)]
    bad = sum(1 for v in me.vertices if abs(sum(g.weight for g in v.groups) - 1) > .01 or len([g for g in v.groups if g.weight > 0]) > 4)
    bones = {b.name for b in ao.data.bones}; miss = {b["name"] for b in r["bones"]} - bones
    off = max((Vector((b["pos"][0], -b["pos"][2], b["pos"][1])) - ao.matrix_world @ ao.data.bones[b["name"]].head_local).length for b in r["bones"])
    d = max(abs(a - b) for a, b in zip(mn + mx, r["min"] + r["max"]))
    ok = len(me.loop_triangles) == r["tris"] and not bad and not miss and off < .01 and d < .01 and len(me.color_attributes) == 1 and len(me.uv_layers) == 1
    print("CHECK", n, "OK" if ok else "FAIL", "tris", len(me.loop_triangles), r["tris"], "gpu verts", len(me.vertices), "bad weights", bad, "missing", miss, "bone off", round(off, 4), "bounds off", round(d, 4), [round(x, 2) for x in mn], [round(x, 2) for x in mx], flush=True)
def turn(ao, b, axis, deg, off=None):
    """rotate about the joint in Roblox model axes (x right, y up, z back)"""
    if b not in ao.pose.bones: return
    pb = ao.pose.bones[b]; ax = Vector((axis[0], -axis[2], axis[1])); rest = pb.bone.matrix_local.to_quaternion()
    pb.rotation_mode = "QUATERNION"; q = Quaternion(ax, math.radians(deg)); pb.rotation_quaternion = (rest.inverted() @ q @ rest) @ pb.rotation_quaternion
    if off: pb.location = rest.inverted() @ Vector((off[0], -off[2], off[1]))
X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)
def pose(ao, n, kind):
    r = rig[n]; f = r["family"]; H = r["height"]
    if kind == "neutral":
        for b, q in r["neutral"].items():
            pb = ao.pose.bones[b]; rest = pb.bone.matrix_local.to_quaternion(); Q = Quaternion((q[3], q[0], -q[2], q[1])); pb.rotation_mode = "QUATERNION"; pb.rotation_quaternion = rest.inverted() @ Q @ rest
    if kind in ("open", "all"):   # facing -z: opening the jaw is a negative turn about x
        for j in ("Jaw", "Jaw1", "Jaw2", "Jaw3", "Jaw4"): turn(ao, j, X, -22)
        turn(ao, "Brow", X, 6); turn(ao, "Tongue", X, -10); turn(ao, "JawL", Y, -8, (-.03 * H, 0, 0)); turn(ao, "JawR", Y, 8, (.03 * H, 0, 0)); turn(ao, "Head", X, 14 if f != "Screamer" else 10)
    if kind in ("limbs", "all"):
        for s in "LR":
            turn(ao, "Arm" + s + "1", X, 35 if s == "L" else -30); turn(ao, "Arm" + s + "2", X, 45); turn(ao, "Hand" + s, X, 20)
            turn(ao, "Leg" + s + "1", X, -30 if s == "L" else 30); turn(ao, "Leg" + s + "2", X, -40)
    if kind == "head": turn(ao, "Head", Z, 15); turn(ao, "Head", Y, 15); turn(ao, "Body", X, -6)
def cam(o, d, c, w, h, res):
    ca = bpy.data.objects.get("cam") or bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    if ca.name not in sc.collection.objects: sc.collection.objects.link(ca)
    ca.data.type = "ORTHO"; ca.data.clip_end = 2000; d = Vector(d).normalized(); ca.location = c + d * 300; ca.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    ca.data.ortho_scale = max(w, h) if res[0] >= res[1] else h; sc.camera = ca; sc.render.resolution_x, sc.render.resolution_y = res; sc.render.filepath = o
    bpy.ops.render.render(write_still=True)
if mode == "check":
    for n in names:
        ob, ao, new = load(n); check(n, ob, ao)
        for o in new: bpy.data.objects.remove(o)
elif mode == "roster":
    for i, n in enumerate(names):
        ob, ao, _ = load(n); shadefix(ob); s = 8 / rig[n]["height"]
        e = ao.parent or ao; e.location = Vector((((i // 5) - 2.5) * -13, 0, (2 - i % 5) * 11)); e.scale = (s,) * 3
    cam(OUT + "/preview/roster.png", (-.35, 1, .12), Vector((0, 0, 4)), 80, 58, (1800, 1300))
else:  # poses: one row per kind, columns front / three quarter / side
    kinds = mode.split("+")
    for n in names:
        s = 8 / rig[n]["height"]; allo = []
        for r, kd in enumerate(kinds):
            for c, yaw in enumerate((0, 40, 90)):
                ob, ao, new = load(n); allo += new
                shadefix(ob); pose(ao, n, kd); e = ao.parent or ao
                e.rotation_mode = "XYZ"; e.rotation_euler = (0, 0, math.radians(yaw)); e.scale = (s,) * 3; e.location = Vector(((1 - c) * 13, 0, -r * 12))
        k = len(kinds); cam(f"{OUT}/preview/{n}_pose.png", (0, 1, .1), Vector((0, 0, 4 - (k - 1) * 6)), 39, 12 * k, (1200, int(1200 * 12 * k / 39)))
        for o in allo: bpy.data.objects.remove(o)
