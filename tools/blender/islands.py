import bpy,bmesh
from mathutils import Vector
import sys
fam=['Brute','Screamer','Spitter','Crawler','Armored','FrostWarden']
for f in fam:
    obs=[o for o in bpy.data.objects if o.type=='MESH' and o.name.startswith(f+'_')]
    allv=[o.matrix_world@v.co for o in obs for v in o.data.vertices]
    legs=[o.matrix_world@v.co for o in obs if 'Leg' in o.name for v in o.data.vertices]
    cx=(min(v.x for v in allv)+max(v.x for v in allv))/2
    cy=sum(v.y for v in legs)/len(legs)
    print("=====",f)
    for o in obs:
        bm=bmesh.new();bm.from_mesh(o.data);uv=bm.loops.layers.uv[0];seen=set()
        isl=[]
        for v in bm.verts:
            if v in seen: continue
            st=[v];seen.add(v);g=[]
            while st:
                a=st.pop();g.append(a)
                for e in a.link_edges:
                    b=e.other_vert(a)
                    if b not in seen: seen.add(b);st.append(b)
            w=[o.matrix_world@a.co-Vector((cx,cy,0)) for a in g]
            fs={x for a in g for x in a.link_faces}
            u=next(iter(fs)); c=(int(sum(l[uv].uv.x for l in u.loops)/len(u.loops)*8),int(sum(l[uv].uv.y for l in u.loops)/len(u.loops)*4))
            isl.append((len(fs),c,[round(min(q[i] for q in w),2) for i in range(3)],[round(max(q[i] for q in w),2) for i in range(3)]))
        print("--",o.name,len(isl))
        lim=26 if 'Shell' in o.name or 'Eyes' in o.name else 12
        for i in sorted(isl,key=lambda t:-t[0])[:lim]: print("  ",*i)
