# Builds rigged, optimised, outlined Roblox versions of all 30 curses from Roster.blend (read only).
# blender --background --factory-startup Roster.blend --python build_rigs.py -- <out dir>
import bpy, bmesh, sys, os, json, math
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

OUT = os.path.abspath(sys.argv[sys.argv.index("--") + 1])
os.makedirs(OUT + "/glb", exist_ok=True)
os.makedirs(OUT + "/preview", exist_ok=True)
FAMILY = {
    "Brute": ["Brute", "Walker", "Burrower", "CinderGuard", "InfectedTitan"],
    "Screamer": ["Screamer", "Jumper", "FieldMedic", "Quarantine", "VoidColossus"],
    "Spitter": ["Spitter", "Runner", "ToxicSpitter", "ShockTrooper", "ToxicKing"],
    "Crawler": ["Crawler", "Exploder", "SporeRunner", "Corsair", "HiveMother"],
    "Armored": ["Armored", "VaultBreaker", "RiotWalker", "FireChief", "Abomination"],
    "FrostWarden": ["FrostWarden", "CoalMiner", "AshProspector", "HiveMonarch", "VoidReaper"],
}
HEIGHT = dict(Brute=7.5, Walker=5.2, Burrower=5.2, CinderGuard=6.4, InfectedTitan=13, Screamer=8.2, Jumper=6,
    FieldMedic=6.4, Quarantine=7, VoidColossus=15, Spitter=6, Runner=4.8, ToxicSpitter=6.4, ShockTrooper=5.6,
    ToxicKing=13, Crawler=3.6, Exploder=3.8, SporeRunner=2.8, Corsair=4.4, HiveMother=9, Armored=6.6,
    VaultBreaker=7.2, RiotWalker=6, FireChief=7, Abomination=12, FrostWarden=8, CoalMiner=6.4, AshProspector=6.4,
    HiveMonarch=9, VoidReaper=13)
GROUPS = ["Shell", "Crest", "Eyes", "Tongue", "UpperBite", "LowerBite", "Arm1", "Arm-1", "Leg1", "Leg-1"]
INK_UV = (0.0625, 0.125)
INK = 0.027  # outline thickness in source units

def smooth(a, b, x):
    t = min(max((x - a) / (b - a), 0), 1)
    return t * t * (3 - 2 * t)

def verts(name, group):
    o = bpy.data.objects[f"{name}_{group}"]
    a = np.array([v.co[:] for v in o.data.vertices])
    m = np.array(o.matrix_world)
    return a @ m[:3, :3].T + m[:3, 3]

def islands(o):
    n = len(o.data.vertices); p = list(range(n))
    def f(x):
        while p[x] != x:
            p[x] = p[p[x]]; x = p[x]
        return x
    for e in o.data.edges:
        a, b = f(e.vertices[0]), f(e.vertices[1]); p[max(a, b)] = min(a, b)
    d = {}
    for i in range(n): d.setdefault(f(i), []).append(i)
    faces = {k: [] for k in d}
    for q in o.data.polygons: faces[f(q.vertices[0])].append(q)
    uv = o.data.uv_layers[0].data
    res = []
    for k, ids in d.items():
        q = faces[k]
        cell = {}
        for g in q:
            u = np.mean([uv[l].uv[:] for l in g.loop_indices], axis=0)
            c = (int(u[0] * 8), int(u[1] * 4)); cell[c] = cell.get(c, 0) + 1
        res.append(dict(ids=ids, faces=[list(g.vertices) for g in q], cell=max(cell, key=cell.get), cells=len(cell)))
    return res

def layout(ids, faces):
    """(ring size, ring count) when the piece is a stack of rings, else None"""
    es = {tuple(sorted((f[i], f[i - 1]))) for f in faces for i in range(len(f))}
    if ids[-1] - ids[0] != len(ids) - 1: return None
    base = ids[0]
    for k in range(5, len(ids) // 2 + 1):
        if len(ids) % k: continue
        r = len(ids) // k
        if all((base + j * k + i, base + j * k + i + 1) in es for j in range(r) for i in range(k - 1)) and \
           all((base + j * k + i, base + (j + 1) * k + i) in es for j in range(r - 1) for i in range(k)):
            return k, r
    return None

def rings(ids, k, seg, rows):
    v = [[ids[j * k + i] for i in range(0, k, seg)] for j in rows]
    n = len(v[0]); f = [v[0][::-1], v[-1][:]]
    for a, b in zip(v, v[1:]):
        for i in range(n):
            f.append([a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]])
    return f

def hull_subset(P, ids, n):
    """n well spread vertices and their convex hull"""
    pick = [int(np.argmax(np.linalg.norm(P[ids] - P[ids].mean(0), axis=1)))]
    d = np.linalg.norm(P[ids] - P[ids[pick[0]]], axis=1)
    while len(pick) < n:
        j = int(np.argmax(d)); pick.append(j)
        d = np.minimum(d, np.linalg.norm(P[ids] - P[ids[j]], axis=1))
    bm = bmesh.new()
    vs = [bm.verts.new(P[ids[j]]) for j in pick]
    bm.verts.index_update()
    m = {v: ids[j] for v, j in zip(vs, pick)}
    r = bmesh.ops.convex_hull(bm, input=vs)
    f = [[m[v] for v in q.verts] for q in bm.faces]
    bm.free()
    return f

def outward(P, faces):
    c = np.mean([P[i] for f in faces for i in f], axis=0); vol = 0
    for f in faces:
        a = P[f[0]] - c
        for i in range(1, len(f) - 1): vol += np.dot(a, np.cross(P[f[i]] - c, P[f[i + 1]] - c))
    return faces if vol > 0 else [f[::-1] for f in faces]

ELBOW = dict(Brute=3, Screamer=2, Spitter=2, Crawler=3, Armored=2, FrostWarden=4)
KNEE = dict(Brute=2, Screamer=2, Spitter=2, Crawler=1, Armored=2, FrostWarden=2)
# joints in base space (front is -y), parent
J = {
 "Brute": dict(Body=("Root", 0, -.25, 1.75), Head=("Body", 0, -.95, 1.95), Crest=("Body", 0, .0, 2.8), Eyes=("Head", 0, -1.6, 2.25),
    Jaw=("Head", 0, -1.15, 1.72), Tongue=("Jaw", 0, -1.6, 1.4), Brow=("Head", 0, -1.4, 1.85)),
 "Screamer": dict(Body=("Root", 0, 0, 1.6), Head=("Body", 0, .1, 3.0), Crest=("Head", 0, -.6, 4.5), Eyes=("Head", 0, -.75, 4.0),
    Jaw=("Body", 0, -.5, 1.75), Tongue=("Jaw", 0, -.95, 1.6), JawL=("Body", .5, -.8, 2.5), JawR=("Body", -.5, -.8, 2.5)),
 "Spitter": dict(Body=("Root", 0, -.15, 1.9), Head=("Body", 0, 0, 2.5), Face1=("Head", 0, -.8, 2.9), Face2=("Body", -1.1, -.6, 1.9),
    Face3=("Body", 1.12, -.6, 1.78), Face4=("Body", -.1, -1.1, 1.15), Jaw1=("Face1", .02, -1.2, 2.62), Jaw2=("Face2", -.9, -.85, 1.75),
    Jaw3=("Face3", 1.07, -.9, 1.52), Jaw4=("Face4", -.06, -1.3, .97)),
 "Crawler": dict(Body=("Root", 0, .3, 1.5), Head=("Body", 0, .7, 1.95), Crest=("Head", 0, 0, 2.7), Eyes=("Crest", 0, -.55, 2.88),
    Jaw=("Body", 0, .15, 1.75), Tongue=("Jaw", 0, -.4, 1.4), Brow=("Head", 0, -.3, 1.85)),
 "Armored": dict(Body=("Root", 0, 0, 1.7), Head=("Body", 0, .8, 1.95), Crest=("Head", 0, -1.2, 2.85), Eyes=("Head", 0, -1.0, 3.25),
    Jaw=("Body", 0, .35, 1.8), Tongue=("Jaw", 0, -1.25, 1.6), Brow=("Head", 0, -1.1, 2.4)),
 "FrostWarden": dict(Body=("Root", 0, .2, 2.3), Head=("Body", 0, .2, 3.1), Crest=("Head", 0, -.35, 3.5), Eyes=("Crest", 0, -.8, 2.95),
    Jaw=("Body", 0, .1, 2.35), Tongue=("Jaw", 0, -.5, 2.0), Brow=("Body", 0, -.4, 2.6)),
}
FACE = np.array([[0, 2.9], [-1.1, 1.9], [1.12, 1.78], [-.1, 1.15]])

def mix(*parts):
    d = {}
    for w, x in parts:
        if w > 0:
            for k, v in (x.items() if isinstance(x, dict) else [(x, 1)]): d[k] = d.get(k, 0) + w * v
    return d

def field(fam, p):
    """how the skin of the body follows the skeleton at a point"""
    x, y, z = p
    if fam == "Brute":
        h = smooth(-.85, -1.35, y) * (1 - smooth(.75, 1.25, abs(x)))
        j = h * smooth(1.75, 1.35, z) * smooth(-1.25, -1.7, y) * .85
        return mix((h - j, "Head"), (j, "Jaw"), (1 - h, "Body"))
    if fam == "Screamer":
        h = smooth(1.9, 3.9, z); front = smooth(-.2, -.8, y)
        s = .45 * front * smooth(.15, .6, abs(x)) * smooth(1.2, 1.9, z) * smooth(4.0, 3.2, z)
        j = .55 * front * smooth(1.6, 1.0, z)
        return mix((h * (1 - s - j), "Head"), ((1 - h) * (1 - s - j), "Body"), (s, "JawL" if x > 0 else "JawR"), (j, "Jaw"))
    if fam == "Spitter":
        h = smooth(2.3, 3.2, z)
        return mix((h, "Head"), (1 - h, "Body"))
    if fam == "Crawler":
        h = smooth(1.55, 1.95, z); j = .75 * (1 - h) * smooth(.5, -.3, y) * smooth(1.75, 1.25, z)
        return mix((h, "Head"), (j, "Jaw"), (1 - h - j, "Body"))
    if fam == "Armored":
        h = smooth(1.55, 2.25, z); j = .9 * (1 - h) * smooth(.6, -.6, y) * smooth(2.0, 1.2, z)
        return mix((h, "Head"), (j, "Jaw"), (1 - h - j, "Body"))
    h = smooth(2.9, 3.7, z) * (1 - .7 * smooth(.45, .95, abs(x)))
    j = .75 * smooth(.3, -.4, y) * smooth(2.35, 1.75, z)
    return mix((h, "Head"), (j, "Jaw"), (1 - h - j, "Body"))

def mouth(fam, p):
    """lips and mouth lining stretch between the jaws"""
    x, y, z = p; f = field(fam, p)
    if fam == "Brute": lo, hi, top = 1.45, 1.8, "Brow"
    elif fam == "Crawler": lo, hi, top = 1.35, 1.95, "Brow"
    elif fam == "Armored": lo, hi, top = 1.75, 2.45, "Brow"
    elif fam == "FrostWarden": lo, hi, top = 1.95, 2.55, "Brow"
    else:
        s = .8 * smooth(.1, .55, abs(x)) * smooth(1.3, 1.9, z) * smooth(3.95, 3.3, z)
        j = (1 - s) * smooth(1.9, 1.45, z); h = smooth(1.9, 3.9, z)
        return mix((s * (1 - h), "JawL" if x > 0 else "JawR"), (s * h * .6, "JawL" if x > 0 else "JawR"), (s * h * .4, "Head"), (j, "Jaw"),
                   ((1 - s - j) * h, "Head"), ((1 - s - j) * (1 - h), "Body"))
    t = smooth(lo, hi, z); back = smooth(-.9, -.3, y) if fam in ("Armored",) else 0
    return mix(((1 - back) * (1 - t), "Jaw"), ((1 - back) * t, top), (back, f))

def limb(pts, joints, chain, p):
    """weights from the nearest spot along a limb tube"""
    best, at = 1e9, 0
    for i in range(len(pts) - 1):
        a, b = pts[i], pts[i + 1]; t = np.clip(np.dot(p - a, b - a) / np.dot(b - a, b - a), 0, 1)
        d = np.linalg.norm(p - a - t * (b - a))
        if d < best: best, at = d, i + t
    mid, end = joints
    if at < 1 and mid > 1: return mix((.55 - .5 * at, "Body"), (.45 + .5 * at, chain[0]))
    if at < 1: return mix((.5 * (1 - at), "Body"), (.5 + .5 * at - .5 * smooth(mid - .8, mid + .8, at), chain[0]), (.5 * smooth(mid - .8, mid + .8, at), chain[1]))
    lower = smooth(mid - .85, mid + .85, at)
    hand = .6 * smooth(end - .7, end, at)
    return mix((1 - lower, chain[0]), (lower * (1 - hand), chain[1]), (lower * hand, chain[2]))

def build_family(fam):
    """shared topology + weights, worked out once on the base model"""
    S = verts(fam, "Shell"); allv = np.vstack([verts(fam, g) for g in GROUPS])
    legs = np.vstack([verts(fam, "Leg1"), verts(fam, "Leg-1")])
    c = np.array([(allv[:, 0].min() + allv[:, 0].max()) / 2, legs[:, 1].mean(), 0])
    pieces = []; tubes = {}
    shells = [i for i in islands(bpy.data.objects[f"{fam}_Shell"])]
    main = max(shells, key=lambda i: np.ptp(S[i["ids"]], axis=0).prod())
    c[0] = S[main["ids"]][:, 0].min() / 2 + S[main["ids"]][:, 0].max() / 2
    foot = []
    for g in ("Leg1", "Leg-1"):
        P = verts(fam, g)
        foot += [P[i["ids"]].mean(0) for i in islands(bpy.data.objects[f"{fam}_{g}"]) if len(i["ids"]) == 234 and P[i["ids"]][:, 2].mean() < .5]
    for g in GROUPS:
        o = bpy.data.objects[f"{fam}_{g}"]; P = verts(fam, g) - c
        for n, isl in enumerate(islands(o)):
            ids = isl["ids"]; Q = P[ids]; mid = Q.mean(0); size = np.ptp(Q, axis=0); lay = layout(ids, isl["faces"])
            pieces.append(dict(group=g, n=n, ids=ids, faces=isl["faces"], cell=isl["cell"], cells=isl["cells"], lay=lay, mid=mid, size=size, P=P))
    return dict(c=c, pieces=pieces, main=[p for p in pieces if p["group"] == "Shell" and p["ids"] == main["ids"]][0], foot=foot)

def classify(fam, F):
    for g, chain in (("Arm1", ("ArmL1", "ArmL2", "HandL")), ("Arm-1", ("ArmR1", "ArmR2", "HandR")), ("Leg1", ("LegL1", "LegL2", "FootL")), ("Leg-1", ("LegR1", "LegR2", "FootR"))):
        ps = [p for p in F["pieces"] if p["group"] == g]
        tube = max([p for p in ps if p["lay"] and p["lay"][0] >= 11 and p["lay"] != (18, 13)], key=lambda p: p["size"].prod())
        k, r = tube["lay"]; tube["tube"] = True
        pts = [tube["P"][tube["ids"][j * k:(j + 1) * k]].mean(0) for j in range(r)]
        arm = g.startswith("Arm"); m = (ELBOW if arm else KNEE)[fam]
        end = r - 1
        if fam == "Crawler" and arm:  # forearm is its own piece
            hand = [p for p in ps if p["lay"] == (18, 13)][0]
            pts.append(hand["mid"]); end = r
        F.setdefault("limbs", {})[g] = dict(tube=tube, chain=chain, mid=m, pts=pts, ps=ps)
        for p in ps:
            p["w"] = {}
            stray = not arm and p is not tube and p["mid"][2] > pts[0][2] + .3
            if stray:
                p["stray"] = True; continue
            ext = p is not tube and (p["lay"] == (18, 13) or p["lay"] == (8, 5) or (p["lay"] == (7, 4) and not arm))
            for i in p["ids"]:
                q = p["P"][i]
                if ext: p["w"][i] = {chain[2]: 1}
                elif p["lay"] == (7, 4): p["w"][i] = limb(pts, (m, end), chain, p["mid"])
                else: p["w"][i] = limb(pts, (m, end), chain, q)
            p["kind"] = "tube" if p is tube else "limb"
    for p in F["pieces"]:
        if "w" in p and not p.get("stray"): continue
        g = p["group"]; mid = p["mid"]; ring = p["lay"] == (18, 13); w = {}
        if fam == "Spitter" and not (g == "Shell" and p is F["main"]):
            i = int(np.argmin(np.linalg.norm(FACE - mid[[0, 2]], axis=1))) + 1
            for v in p["ids"]:
                q = p["P"][v]
                if g == "LowerBite": w[v] = {f"Jaw{i}": 1}
                elif g == "Tongue":
                    t = smooth(p["P"][p["ids"]][:, 2].min(), p["P"][p["ids"]][:, 2].max(), q[2]); w[v] = mix((1 - t, f"Jaw{i}"), (t, f"Face{i}"))
                elif g == "Shell" and ring:
                    lo, hi = p["P"][p["ids"]][:, 1].min(), p["P"][p["ids"]][:, 1].max()
                    t = smooth(hi, lo + (hi - lo) * .4, q[1])
                    zl, zh = p["P"][p["ids"]][:, 2].min(), p["P"][p["ids"]][:, 2].max(); j = .6 * t * smooth(zl + (zh - zl) * .3, zl, q[2])
                    w[v] = mix((t - j, f"Face{i}"), (j, f"Jaw{i}"), (1 - t, field(fam, q)))
                else: w[v] = {f"Face{i}": 1}
        elif p.get("stray"):
            for v in p["ids"]:
                if fam == "Crawler": w[v] = {"Head": 1} if mid[0] < 0 else {"ArmL1": 1}
                else: w[v] = {"Crest": 1} if len(p["ids"]) == 18 else field(fam, p["P"][v])
        else:
            for v in p["ids"]:
                q = p["P"][v]
                if g == "LowerBite":
                    if fam == "Screamer": h = smooth(1.9, 3.9, mid[2]); w[v] = mix((.35 * h, "Head"), (1 - .35 * h, "JawL" if mid[0] > 0 else "JawR"))
                    else: w[v] = {"Jaw": 1}
                elif g == "UpperBite":
                    if fam == "Screamer": h = smooth(1.9, 3.9, mid[2]); w[v] = mix((.35 * h, "Head"), (1 - .35 * h, "JawL" if mid[0] > 0 else "JawR"))
                    else: w[v] = {"Brow": 1}
                elif g == "Tongue":
                    tongue = (fam == "Brute" and p["cell"] == (4, 0)) or (fam == "Screamer" and mid[2] < 2.2) or fam == "Armored"
                    if tongue:
                        t = smooth(p["P"][p["ids"]][:, 1].max(), p["P"][p["ids"]][:, 1].min(), q[1]) * .4 + .6; w[v] = mix((t, "Tongue"), (1 - t, "Jaw"))
                    else: w[v] = mouth(fam, q)
                elif g == "Eyes":
                    w[v] = {"Eyes": 1} if not (fam == "FrostWarden" and len(p["ids"]) == 24) else field(fam, q)
                elif g == "Crest":
                    if fam == "FrostWarden" and len(p["ids"]) != max(len(x["ids"]) for x in F["pieces"] if x["group"] == "Crest"): w[v] = field(fam, q)
                    else: w[v] = {"Crest": 1}
                else:
                    lips = (fam == "Crawler" and ring and p is not F["main"]) or (fam == "Armored" and ring and p is not F["main"]) or (fam == "FrostWarden" and p["cell"] == (0, 0))
                    if lips: w[v] = mouth(fam, q)
                    elif p["lay"] == (7, 4): w[v] = field(fam, mid)
                    else: w[v] = field(fam, q)
        p["w"] = w
    # topology
    for p in F["pieces"]:
        g, lay, ids = p["group"], p["lay"], p["ids"]; big = p["size"].max(); f = None; ink = False
        if lay == (18, 13):
            if g == "Shell":
                rows = range(13) if p is F["main"] else range(0, 13, 2)
                f = rings(ids, 18, 1, list(rows)); ink = fam in ("Spitter",) or p is F["main"]
            elif g == "Eyes":
                if fam == "Crawler": f = rings(ids, 18, 2, [0, 3, 6, 9, 12])
                elif fam == "FrostWarden": f = rings(ids, 18, 1 if big > .2 else 2, [0, 3, 6, 9, 12] if big > .2 else [0, 4, 8, 12])
                elif big > .6: f = rings(ids, 18, 1, [0, 2, 4, 6, 8, 10, 12] if p["cell"] != (0, 0) and p["cell"] != (1, 2) else [0, 4, 6, 8, 12])
                elif big > .3: f = rings(ids, 18, 1, [0, 3, 6, 9, 12] if p["cell"] != (0, 0) else [0, 4, 6, 8, 12])
                elif big > .2: f = rings(ids, 18, 2, [0, 3, 6, 9, 12])
                else: f = rings(ids, 18, 3, [0, 4, 8, 12])
            elif g == "Tongue": f = rings(ids, 18, 1 if fam != "Spitter" else 2, [0, 2, 4, 6, 8, 10, 12] if fam != "Spitter" else [0, 3, 6, 9, 12])
            elif g == "Crest": f = rings(ids, 18, 1, list(range(0, 13, 2))); ink = True
            elif p.get("stray"): f = rings(ids, 18, 1, [0, 2, 4, 6, 8, 10, 12]); ink = True
            else: f = rings(ids, 18, 2, [0, 3, 6, 9, 12]); ink = True
        elif g in ("UpperBite", "LowerBite") or (fam == "FrostWarden" and g == "Eyes" and len(ids) == 40):
            f = hull_subset(p["P"], ids, 14 if fam == "Spitter" else 12 if g == "Eyes" else 18 if fam == "Brute" else 24)
        elif lay == (8, 5): f = rings(ids, 8, 2 if fam in ("Spitter", "Crawler") or "Leg" in g else 1, [0, 2, 4] if g.startswith(("Arm", "Leg")) else [0, 1, 2, 3, 4]); ink = g == "Crest"
        elif lay == (7, 4) and fam == "Crawler":
            f = hull_subset(p["P"], ids, 10 if "Leg" in g else 8)
        elif lay == (6, 4): f = rings(ids, 6, 2, [0, 1, 2, 3])
        elif lay == (6, 3): f = rings(ids, 6, 2, [0, 1, 2])
        else: f = p["faces"]; ink = g in ("Shell", "Crest", "Arm1", "Arm-1", "Leg1", "Leg-1") and len(ids) > 24
        if g == "Crest" and fam == "Brute": f = rings(ids, 8, 2, [0, 1, 3, 4]); ink = True
        if fam == "FrostWarden" and p["cell"] == (0, 0) and g == "Shell": ink = False
        p["out"] = outward(p["P"], f); p["ink"] = ink

def affine(a, b):
    X, *_ = np.linalg.lstsq(np.c_[a, np.ones(len(a))], b, rcond=None); return X
def app(X, a): return np.c_[a, np.ones(len(a))] @ X

def kabsch(a, b):
    A, B = a - a.mean(0), b - b.mean(0); s = np.sqrt((B ** 2).sum() / (A ** 2).sum())
    U, _, Vt = np.linalg.svd((A * s).T @ B); d = np.sign(np.linalg.det(Vt.T @ U.T)); return Vt.T @ np.diag([1, 1, d]) @ U.T

def to_rbx(p): return [round(float(-p[0]), 4), round(float(p[2]), 4), round(float(p[1]), 4)]

img = bpy.data.images["CurseColor"]; img.pack()
mat = bpy.data.materials.new("CurseInk"); mat.use_nodes = True
nt = mat.node_tree; bs = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
tx = nt.nodes.new("ShaderNodeTexImage"); tx.image = img; tx.interpolation = "Closest"
nt.links.new(tx.outputs["Color"], bs.inputs["Base Color"]); bs.inputs["Roughness"].default_value = .8; mat.use_backface_culling = True

report = []
def make(fam, F, name, variant):
    src = {g: verts(name, g) for g in GROUPS}; base = {g: verts(fam, g) - F["c"] for g in GROUPS}
    X = affine(base["Shell"], src["Shell"])
    origin = app(X, np.zeros((1, 3)))[0]
    fixed = 0
    # pieces that were grouped with a leg but belong to the body or shoulder
    armT = {g: affine_rigid(F, base, src, g) for g in ("Arm1",)}
    for p in F["pieces"]:
        if p.get("stray"):
            g = p["group"]; T = armT["Arm1"] if fam == "Crawler" and p["mid"][0] > 0 else None
            new = app(X, base[g][p["ids"]]) if T is None else T(base[g][p["ids"]])
            if np.abs(new - src[g][p["ids"]]).max() > 1e-3: fixed += 1
            src[g][p["ids"]] = new
    # weights for limbs that needs no stray; geometry to studs
    zmin = min(src[p["group"]][p["ids"]][:, 2].min() for p in F["pieces"])
    top = src["Shell"][F["main"]["ids"]][:, 2].max(); k = HEIGHT[name] / (top - zmin)
    feet = np.mean([src[g][[p for p in F["limbs"][g]["ps"] if p["lay"] == (18, 13) and not p.get("stray")][0]["ids"]].mean(0) for g in ("Leg1", "Leg-1")], axis=0)
    o0 = np.array([origin[0], feet[1], zmin])
    G = {g: (src[g] - o0) * k for g in GROUPS}
    def joint(p): return (app(X, np.array([p]))[0] - o0) * k
    bones = {"Root": (None, np.zeros(3))}
    for b, (par, *pos) in J[fam].items(): bones[b] = (par, joint(pos))
    neutral = {}
    for g, L in F["limbs"].items():
        t = L["tube"]; kk, r = t["lay"]; ring = lambda j: G[g][t["ids"][j * kk:(j + 1) * kk]].mean(0)
        hand = [p for p in L["ps"] if p["lay"] == (18, 13) and not p.get("stray")][0]
        end = G[g][hand["ids"]].mean(0) if fam == "Crawler" else ring(r - 1)
        par = "Body" if g.startswith("Arm") else "Root"; c = L["chain"]
        first = ring(0) * .6 + ring(1) * .4
        bones[c[0]] = (par, first); bones[c[1]] = (c[0], ring(L["mid"])); bones[c[2]] = (c[1], end)
        R = kabsch(G[g][t["ids"]], app(X, base[g][t["ids"]]))
        C = np.array([[-1, 0, 0], [0, 0, 1], [0, 1, 0]]); Rr = C @ R @ np.linalg.inv(C)
        q = Matrix(Rr.tolist()).to_quaternion(); neutral[c[0]] = [round(v, 4) for v in (q.x, q.y, q.z, q.w)]
    V, faces, cells, W, soft = [], [], [], [], []
    inkfaces = []
    for p in F["pieces"]:
        P = G[p["group"]]; used = sorted({i for f in p["out"] for i in f}); m = {i: len(V) + n for n, i in enumerate(used)}
        V += [P[i] for i in used]; W += [p["w"][i] for i in used]
        fs = [[m[i] for i in f] for f in p["out"]]
        faces += fs; cells += [p["cell"]] * len(fs)
        if p["ink"]: inkfaces.append((fs, list(m.values())))
    V = np.array(V); nv = len(V)
    # AO and top light from the visible surface
    tri = [[f[0], f[i], f[i + 1]] for f in faces for i in range(1, len(f) - 1)]
    N = np.zeros_like(V)
    for f in tri:
        n = np.cross(V[f[1]] - V[f[0]], V[f[2]] - V[f[0]]); N[f] += n
    N /= np.maximum(np.linalg.norm(N, axis=1), 1e-9)[:, None]
    tree = BVHTree.FromPolygons([Vector(v) for v in V], tri)
    dirs = []
    for i in range(40):
        z = 1 - 2 * (i + .5) / 40; a = i * 2.39996; s = math.sqrt(1 - z * z); dirs.append(np.array([s * math.cos(a), s * math.sin(a), z]))
    H = HEIGHT[name]; shade = np.ones(nv)
    for i in range(nv):
        hit = tot = 0
        for d in dirs:
            c = d @ N[i]
            if c <= .1: continue
            tot += c
            r = tree.ray_cast(Vector(V[i] + N[i] * H * .006), Vector(d), H * .3)
            if r[0] is not None: hit += c * (1 - r[3] / (H * .3)) ** .5
        ao = 1 - (hit / tot if tot else 0)
        shade[i] = min(1, (.5 + .5 * ao) * (.86 + .14 * (N[i][2] * .5 + .5) + .04))
    # ink outline: flipped copy pushed outwards
    t = INK * H / np.ptp(F["main"]["P"][F["main"]["ids"]][:, 2]) * .8
    allV = [*V]; allF = [*faces]; allC = [*cells]; col = [*shade]; W2 = [*W]; visible = len(faces)
    for fs, vs in inkfaces:
        n = {v: np.zeros(3) for v in vs}
        for f in fs:
            for i in range(1, len(f) - 1):
                q = np.cross(V[f[i]] - V[f[0]], V[f[i + 1]] - V[f[0]])
                for v in (f[0], f[i], f[i + 1]): n[v] += q
        m = {}
        for v in vs:
            m[v] = len(allV); allV.append(V[v] + n[v] / max(np.linalg.norm(n[v]), 1e-9) * t); W2.append(W[v]); col.append(1)
        for f in fs: allF.append([m[v] for v in f[::-1]]); allC.append(None)
    # turn to face +y, so glTF faces -z
    pts = [(-v[0], -v[1], v[2]) for v in allV]
    me = bpy.data.meshes.new(name); me.from_pydata(pts, [], allF); me.materials.append(mat)
    uv = me.uv_layers.new(name="UVMap")
    for q, c in zip(me.polygons, allC):
        u = INK_UV if c is None else ((c[0] + .5) / 8, (c[1] + .5) / 4)
        for l in q.loop_indices: uv.data[l].uv = u
        q.use_smooth = True
    ca = me.color_attributes.new("Shade", "FLOAT_COLOR", "POINT")
    for i, s in enumerate(col): ca.data[i].color = (s, s, min(1, s * 1.0), 1)
    me.color_attributes.active_color = ca
    me.set_sharp_from_angle(angle=math.radians(62))
    assert not me.validate(verbose=True), name
    ob = bpy.data.objects.new(name, me); scene.collection.objects.link(ob)
    for i, w in enumerate(W2):
        top4 = sorted(w.items(), key=lambda a: -a[1])[:4]; s = sum(a[1] for a in top4); assert s > 0, (name, i)
        for b, a in top4:
            if a / s < .004: continue
            vg = ob.vertex_groups.get(b) or ob.vertex_groups.new(name=b); vg.add([i], a / s, "REPLACE")
    arm = bpy.data.armatures.new(name + "Rig"); ao = bpy.data.objects.new(name + "Rig", arm); scene.collection.objects.link(ao)
    bpy.context.view_layer.objects.active = ao; bpy.ops.object.mode_set(mode="EDIT")
    for b, (par, pos) in bones.items():
        e = arm.edit_bones.new(b); e.head = (-pos[0], -pos[1], pos[2]); e.tail = e.head + Vector((0, H * .05, 0)); e.roll = 0
        if par: e.parent = arm.edit_bones[par]
    bpy.ops.object.mode_set(mode="OBJECT"); arm.show_names = False
    ob.parent = ao; md = ob.modifiers.new("Rig", "ARMATURE"); md.object = ao
    A = np.array(pts); tris = sum(len(f) - 2 for f in allF)
    B = np.c_[A[:, 0], A[:, 2], -A[:, 1]]
    rig = dict(family=fam, variant=variant, height=H, tris=tris, outlineTris=sum(len(f) - 2 for f in allF[visible:]), verts=len(allV), min=B.min(0).round(3).tolist(), max=B.max(0).round(3).tolist(),
        neutral=neutral, bones=[dict(name=b, parent=par, pos=to_rbx(pos)) for b, (par, pos) in bones.items()], strayFixed=fixed)
    empty = [b for b in bones if b != "Root" and b not in ob.vertex_groups]
    print("BUILT", name, "tris", tris, "ink", rig["outlineTris"], "verts", len(allV), "bones", len(bones), "unweighted bones", empty, "fixed", fixed, flush=True)
    return rig, ob, ao

def affine_rigid(F, base, src, g):
    ids = F["limbs"][g]["tube"]["ids"]; T = affine(base[g][ids], src[g][ids]); return lambda a: app(T, a)

scene = bpy.data.scenes.new("Curses"); bpy.context.window.scene = scene
rigs = {}; objs = {}
only = os.environ.get("ONLY", "").split(",") if os.environ.get("ONLY") else None
for fi, (fam, names) in enumerate(FAMILY.items()):
    F = build_family(fam)
    classify(fam, F)
    for vi, n in enumerate(names):
        if only and n not in only: continue
        r, ob, ao = make(fam, F, n, vi); rigs[n] = r; objs[n] = (ob, ao)
json.dump(rigs, open(OUT + "/rig.json", "w"), indent=1)
for n, (ob, ao) in objs.items():
    bpy.ops.object.select_all(action="DESELECT"); ob.select_set(True); ao.select_set(True); bpy.context.view_layer.objects.active = ao
    bpy.ops.export_scene.gltf(filepath=f"{OUT}/glb/{n}.glb", export_format="GLB", use_selection=True, export_yup=True, export_apply=False,
        export_skins=True, export_animations=False, export_normals=True, export_texcoords=True, export_vertex_color="ACTIVE", export_all_influences=False,
        export_def_bones=False, export_rest_position_armature=True, export_image_format="AUTO")
# lay them out in a grid and keep an editable copy
for i, (n, (ob, ao)) in enumerate(objs.items()): ao.location = ((i // 5) * 24, -(i % 5) * 24, 0)
for s in list(bpy.data.scenes):
    if s != scene: bpy.data.scenes.remove(s)
for o in list(bpy.data.objects):
    if o.name not in scene.objects: bpy.data.objects.remove(o)
bpy.ops.outliner.orphans_purge(do_recursive=True)
bpy.ops.wm.save_as_mainfile(filepath=OUT + "/CursesRigged.blend", check_existing=False)
print("DONE", len(objs))
