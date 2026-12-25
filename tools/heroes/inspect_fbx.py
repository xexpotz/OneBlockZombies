"""Checks a delivered hero model and prints a JSON report. Reads only: it never saves anything.

blender --background --factory-startup --disable-autoexec --python tools/inspect_fbx.py -- path/to/Gojo.fbx

The JSON sits between the lines BEGIN_REPORT and END_REPORT, because Blender prints its own text too.
"""

import json
import os
import re
import sys

try:
    import bpy
except ImportError:  # plain python: the name mapping can still be tested
    bpy = None

MAX_TRIANGLES = 20000
MAX_TEXTURE = 1024
MAX_INFLUENCES = 4
STANDARD_HEIGHT = 5.1
RIGMAP = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "src", "shared", "RigMap.luau")
SIDES = {"l": "Left", "left": "Left", "r": "Right", "right": "Right"}
NOISE = {"def", "mixamorig", "bip", "bip01", "bip001", "bone", "jnt"}


# Name mapping: the tables come from RigMap.luau, the rules below mirror RigMap.split and RigMap.resolve.
def read_table(source, name):
    body = re.search(r"RigMap\.%s = \{\n(.*?)\n\}" % name, source, re.S).group(1)
    rows = re.findall(r'^\s*(\w+) = \{ "(\w+)", (\d+) \}', body, re.M)
    return {key: (part, int(rank)) for key, part, rank in rows}


def load_rigmap(path=RIGMAP):
    with open(path, encoding="utf-8") as handle:
        source = handle.read()
    parts = re.search(r"RigMap\.parts = \{(.*?)\n\}", source, re.S).group(1)
    return {
        "core": read_table(source, "core"),
        "sided": read_table(source, "sided"),
        "parts": re.findall(r'"(\w+)"', parts),
    }


def match(name, rigmap):
    text = re.sub(r"^.*[:|]", "", name)
    text = re.sub(r"([a-z])([A-Z])", r"\1 \2", text)
    text = re.sub(r"([A-Z])([A-Z][a-z])", r"\1 \2", text).lower()
    side, words = None, []
    for word in re.findall(r"[a-z0-9]+", text):
        if word in SIDES and side is None:
            side = SIDES[word]
        elif word.isdigit():
            if int(word) > 0:
                words.append(str(int(word)))
        elif word not in NOISE and not re.fullmatch(r"mixamorig\d*", word):
            words.append(word)
    core = "".join(words)
    if side is None:
        for long in ("left", "right"):
            if core.startswith(long) and len(core) > len(long):
                side, core = SIDES[long], core[len(long):]
                break
    entry = rigmap["sided" if side else "core"].get(core)
    return ((side or "") + entry[0], entry[1]) if entry else None


def resolve(names, rigmap):
    best, spines = {}, []
    for name in names:
        found = match(name, rigmap)
        if not found:
            continue
        part, rank = found
        if part not in best or rank < best[part][1]:
            best[part] = (name, rank)
        if part == "UpperTorso":
            spines.append((name, rank))
    if "LowerTorso" not in best and len(spines) > 1:
        spines.sort(key=lambda item: item[1])
        best["LowerTorso"], best["UpperTorso"] = spines[0], spines[1]
    matched = {part: best[part][0] for part in rigmap["parts"] if part in best}
    return matched, [part for part in rigmap["parts"] if part not in best]


def open_model(path):
    if path.lower().endswith(".blend"):
        bpy.ops.wm.open_mainfile(filepath=path, load_ui=False, use_scripts=False)
        return
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if hasattr(bpy.ops.wm, "fbx_import"):
        bpy.ops.wm.fbx_import(filepath=path)
    else:
        bpy.ops.import_scene.fbx(filepath=path)


def transform_problems(obj):
    problems = []
    if any(abs(s - 1) > 0.001 for s in obj.scale):
        problems.append("scale %s is not applied" % [round(s, 4) for s in obj.scale])
    if any(abs(a) > 0.001 for a in obj.matrix_local.to_euler()):
        problems.append("rotation is not applied")
    if obj.matrix_world.determinant() < 0:
        problems.append("negative scale (mirrored)")
    return problems


def mesh_report(obj, depsgraph, bone_names):
    evaluated = obj.evaluated_get(depsgraph)  # with modifiers, which is what an export contains
    mesh = evaluated.to_mesh()
    mesh.calc_loop_triangles()
    triangles = len(mesh.loop_triangles)
    corners = [evaluated.matrix_world @ v.co for v in mesh.vertices]
    low = [min(c[i] for c in corners) for i in range(3)] if corners else None
    high = [max(c[i] for c in corners) for i in range(3)] if corners else None
    evaluated.to_mesh_clear()

    skinned = any(m.type == "ARMATURE" for m in obj.modifiers) or bool(obj.parent and obj.parent.type == "ARMATURE")
    groups = {group.index for group in obj.vertex_groups if group.name in bone_names}
    unweighted = crowded = 0
    if skinned:
        for vertex in obj.data.vertices:
            count = sum(1 for g in vertex.groups if g.group in groups and g.weight > 0.0001)
            unweighted += count == 0
            crowded += count > MAX_INFLUENCES
    report = {
        "name": obj.name,
        "triangles": triangles,
        "vertices": len(obj.data.vertices),
        "materials": [slot.material.name if slot.material else None for slot in obj.material_slots],
        "has_uv": bool(obj.data.uv_layers),
        "skinned": skinned,
        "vertices_without_weights": unweighted,
        "vertices_over_4_influences": crowded,
        "transform_problems": transform_problems(obj),
    }
    return report, low, high


def image_report(image):
    path = bpy.path.abspath(image.filepath, library=image.library) if image.filepath else ""
    packed = image.packed_file is not None
    return {
        "name": image.name,
        "size": list(image.size),
        "packed": packed,
        "file": os.path.basename(path.replace("\\", "/")),
        "missing": image.source == "FILE" and not packed and not os.path.isfile(path),
    }


def inspect(path):
    rigmap = load_rigmap()
    open_model(path)
    objects = list(bpy.context.scene.objects)
    armatures = [o for o in objects if o.type == "ARMATURE"]
    bone_names = {bone.name for arm in armatures for bone in arm.data.bones}
    depsgraph = bpy.context.evaluated_depsgraph_get()
    problems, warnings, meshes, lows, highs = [], [], [], [], []

    for obj in (o for o in objects if o.type == "MESH"):
        report, low, high = mesh_report(obj, depsgraph, bone_names)
        meshes.append(report)
        if low:
            lows.append(low)
            highs.append(high)
        name = report["name"]
        if report["triangles"] > MAX_TRIANGLES:
            problems.append("%s has %d triangles, the limit is %d" % (name, report["triangles"], MAX_TRIANGLES))
        if report["vertices_without_weights"]:
            problems.append("%s: %d vertices have no weight" % (name, report["vertices_without_weights"]))
        if report["vertices_over_4_influences"]:
            problems.append("%s: %d vertices use more than 4 bones" % (name, report["vertices_over_4_influences"]))
        problems.extend("%s: %s" % (name, text) for text in report["transform_problems"])
        if len(report["materials"]) > 1:
            warnings.append("%s has several materials; Roblox wants one per mesh" % name)
        if not report["has_uv"]:
            warnings.append("%s has no UV map, so a texture cannot show" % name)
    if not meshes:
        problems.append("no meshes found")

    skeletons = []
    for arm in armatures:
        bones = arm.data.bones
        matched, missing = resolve([bone.name for bone in bones], rigmap)
        used = set(matched.values())
        facing = None
        if "LeftUpperArm" in matched and "RightUpperArm" in matched:
            left = arm.matrix_world @ bones[matched["LeftUpperArm"]].head_local
            right = arm.matrix_world @ bones[matched["RightUpperArm"]].head_local
            across = left - right
            if abs(across.x) >= abs(across.y):
                facing = "-Y" if across.x > 0 else "+Y"
            else:
                facing = "+X" if across.y > 0 else "-X"
            if facing != "-Y":
                warnings.append("%s faces %s in Blender, expected -Y" % (arm.name, facing))
        skeletons.append({
            "name": arm.name,
            "bone_count": len(bones),
            "matched": matched,
            "missing_parts": missing,
            "unused_bones": [bone.name for bone in bones if bone.name not in used],
            "facing": facing,
            "transform_problems": transform_problems(arm),
        })
        if missing:
            problems.append("%s has no bone for %s" % (arm.name, ", ".join(missing)))
        problems.extend("%s: %s" % (arm.name, text) for text in transform_problems(arm))

    if not armatures:
        owners = {match(m["name"].split("_")[0], rigmap) for m in meshes}
        parts = {found[0] for found in owners if found}
        missing = [part for part in rigmap["parts"] if part not in parts]
        if missing:
            problems.append("no skeleton, and no separate mesh for %s" % ", ".join(missing))

    images = [image_report(i) for i in bpy.data.images if i.source in {"FILE", "TILED"}]
    for image in images:
        if image["missing"]:
            problems.append("texture file is missing: %s" % image["name"])
        if max(image["size"]) > MAX_TEXTURE:
            warnings.append("%s is %dx%d, use at most %d" % (image["name"], *image["size"], MAX_TEXTURE))

    size = [round(max(h[i] for h in highs) - min(l[i] for l in lows), 3) for i in range(3)] if lows else None
    floor = round(min(low[2] for low in lows), 3) if lows else None
    if size and not 0.8 <= size[2] / STANDARD_HEIGHT <= 1.4:
        warnings.append("height is %.2f units, a normal hero is about %.1f" % (size[2], STANDARD_HEIGHT))
    if floor is not None and abs(floor) > 0.1:
        warnings.append("the lowest point is at %.2f, the feet should be at 0" % floor)
    units = bpy.context.scene.unit_settings

    return {
        "file": os.path.basename(path),
        "ok": not problems,
        "problems": problems,
        "warnings": warnings,
        "size_xyz": size,
        "lowest_z": floor,
        "unit_scale": units.scale_length,
        "total_triangles": sum(m["triangles"] for m in meshes),
        "meshes": meshes,
        "skeletons": skeletons,
        "textures": images,
    }


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if bpy is None:
        report = {"ok": False, "problems": ["run this with Blender, see the top of the file"]}
    elif len(args) != 1 or not os.path.isfile(args[0]):
        report = {"ok": False, "problems": ["give one existing .fbx or .blend file after --"]}
    elif not args[0].lower().endswith((".fbx", ".blend")):
        report = {"ok": False, "problems": ["only .fbx and .blend files are supported"]}
    else:
        try:
            report = inspect(os.path.abspath(args[0]))
        except Exception as error:  # a broken file must still give readable JSON
            report = {"ok": False, "problems": ["could not read the file: %s" % error]}
    print("BEGIN_REPORT")
    print(json.dumps(report, indent=2))
    print("END_REPORT")


if __name__ == "__main__":
    main()
