import json
r=json.load(open('assets/build/rig.json',encoding='utf8'))
BOX={'Brute':(.8,.75),'Screamer':(.48,.45),'Spitter':(.75,.65),'Crawler':(1.1,.7),'Armored':(.8,.7),'Frost':(.5,.45)}
out=['-- Made by tools/make_rig_module.py from the Blender rig. Sizes in studs.','-- neutral = the turn that brings a posed limb back to the family stance (x, y, z, w).','return {']
for n,e in sorted(r.items()):
    f='Frost' if e['family'].startswith('Frost') else e['family']; h=e['height']; w,d=BOX[f]
    ne=', '.join('%s = { %.4f, %.4f, %.4f, %.4f }'%(k,*[x+0.0 for x in v]) for k,v in e['neutral'].items() if abs(v[3])<.9999)
    out.append('\t%s = { height = %.2f, box = Vector3.new(%.2f, %.2f, %.2f), neutral = { %s } },'%(n,h,h*w,h,h*d,ne))
out.append('}')
open('src/shared/CurseRig.luau','w').write('\n'.join(out)+'\n')
