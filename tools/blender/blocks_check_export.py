# Checks the 45 supplied cubes against Blocks.json, exports them as one GLB. Never saves the source.
import bpy, json, os, sys
out = sys.argv[sys.argv.index("--") + 1]
base = os.path.dirname(bpy.data.filepath)
idx = {b["name"]: b for b in json.load(open(os.path.join(base, "Blocks.json")))}
bad, seen, grass = [], [], []
for o in bpy.data.objects:
    if o.type != "MESH" or o.name not in idx:
        print("OTHER", o.name, o.type); continue
    seen.append(o.name)
    m = o.data
    if max(abs(v - 1) for v in o.dimensions) > 1e-3: bad.append((o.name, tuple(o.dimensions)))
    if sum(len(p.vertices) - 2 for p in m.polygons) != 12: bad.append((o.name, "tris"))
    uv = m.uv_layers.active.data
    for p in m.polygons:
        a = [uv[l].uv for l in p.loop_indices]
        u, v = sum(x.x for x in a) / len(a) * 1000, (1 - sum(x.y for x in a) / len(a)) * 600
        t = int(v // 100) * 10 + int(u // 100)
        face = "top" if p.normal.z > .9 else "bottom" if p.normal.z < -.9 else "side"
        if t != idx[o.name][face]: bad.append((o.name, face, t))
        w = (max(x.x for x in a) - min(x.x for x in a)) * 1000
        if abs(w - 80) > 1.5: bad.append((o.name, "uv width", w))
        if o.name == "GrassBlock" and face == "side":
            top = [round((1 - uv[l].uv.y) * 600) for l in p.loop_indices if m.vertices[m.loops[l].vertex_index].co.z > 0]
            low = [round((1 - uv[l].uv.y) * 600) for l in p.loop_indices if m.vertices[m.loops[l].vertex_index].co.z < 0]
            grass.append(max(top) < min(low))
print("CHECK", len(seen), "of", len(idx), "bad", bad[:10], "grass side upright", grass)
print("MATS", [m.name for m in bpy.data.materials], [(i.name, tuple(i.size), bool(i.packed_file)) for i in bpy.data.images])
bpy.ops.object.select_all(action="DESELECT")
for o in bpy.data.objects: o.select_set(o.name in idx)
bpy.ops.export_scene.gltf(filepath=out, use_selection=True, export_format="GLB", export_yup=True)
print("SIZE", os.path.getsize(out))
