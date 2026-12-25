# Draws the game's own clips on the exported rigs: one sheet per family.
import sys, os, json, math
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "preview.py")).read().split('if mode == "check":')[0]
exec(src)
from mathutils import Euler
clips = json.load(open(OUT + "/clips.json"))
base = {"Brute": "Brute", "Screamer": "Screamer", "Spitter": "Spitter", "Crawler": "Crawler", "Armored": "Armored", "FrostWarden": "Frost"}
C = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))  # model axes -> blender axes
for n in names:
    H = rig[n]["height"]; s = 8 / H; allo = []; cs = clips[base[rig[n]["family"]]]; keys = [k for k in sorted(cs) if k != "hit"]
    half = math.ceil(len(keys) / 2)
    for i, k in enumerate(keys):
        for c, fr in enumerate(cs[k]["frames"]):
            ob, ao, new = load(n); allo += new; shadefix(ob)
            for b, v in fr.items():
                if b not in ao.pose.bones: continue
                pb = ao.pose.bones[b]; rest = pb.bone.matrix_local.to_3x3()
                x, y, z = (math.radians(a) for a in v[:3])
                R = Matrix.Rotation(y, 3, "Y") @ Matrix.Rotation(x, 3, "X") @ Matrix.Rotation(z, 3, "Z")
                R = C @ R @ C.inverted(); T = C @ Vector((v[3] * H, v[4] * H, v[5] * H))
                pb.rotation_mode = "QUATERNION"; pb.rotation_quaternion = (rest.inverted() @ R @ rest).to_quaternion(); pb.location = rest.inverted() @ T
            e = ao.parent or ao; e.rotation_mode = "XYZ"; e.rotation_euler = (0, 0, math.radians(50)); e.scale = (s,) * 3
            e.location = Vector((-(c + (i // half) * 5.3) * 13, 0, -(i % half) * 14))
    print("ORDER", n, keys, flush=True)
    cam(f"{OUT}/preview/{n}_clips.png", (0, 1, .12), Vector((-4.65 * 13, 0, 4 - (half - 1) * 7)), 10.4 * 13, 14 * half, (2400, int(2400 * 14 * half / (10.4 * 13))))
    for o in allo: bpy.data.objects.remove(o)
