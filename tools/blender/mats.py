import bpy
m=bpy.data.materials['Curse Ink']
for n in m.node_tree.nodes: print("NODE",n.type,n.name,[ (i.name, tuple(i.default_value) if hasattr(i.default_value,'__len__') and not isinstance(i.default_value,str) else i.default_value) for i in n.inputs if hasattr(i,'default_value')][:6])
for l in m.node_tree.links: print("L",l.from_node.name,l.from_socket.name,'->',l.to_node.name,l.to_socket.name)
img=bpy.data.images['CurseColor']; px=img.pixels[:]
o=bpy.data.objects
for name in ['Brute','Screamer','Spitter','Crawler','Armored','FrostWarden']:
    for ob in o:
        if ob.name.startswith(name+'_'):
            uv=ob.data.uv_layers[0].data; from collections import Counter
            c=Counter((round(u.uv[0],3),round(u.uv[1],3)) for u in uv)
            def col(u):
                x=int(u[0]*256);y=int(u[1]*128);i=(y*256+x)*4;return tuple(int(px[i+k]*255) for k in range(3))
            print(ob.name,[(k,v,col(k)) for k,v in c.most_common(6)])
print([ (s.name,s.render.engine) for s in bpy.data.scenes], [t.name for t in bpy.data.texts])
