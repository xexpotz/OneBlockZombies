import bpy
import numpy as np
fam={'Brute':['Walker','Burrower','CinderGuard','InfectedTitan'],'Screamer':['Jumper','FieldMedic','Quarantine','VoidColossus'],'Spitter':['Runner','ToxicSpitter','ShockTrooper','ToxicKing'],'Crawler':['Exploder','SporeRunner','Corsair','HiveMother'],'Armored':['VaultBreaker','RiotWalker','FireChief','Abomination'],'FrostWarden':['CoalMiner','AshProspector','HiveMonarch','VoidReaper']}
def V(n,g):
    o=bpy.data.objects[f'{n}_{g}']; a=np.array([v.co[:] for v in o.data.vertices]); m=np.array(o.matrix_world); return a@m[:3,:3].T+m[:3,3]
def isl(o):
    n=len(o.data.vertices);p=list(range(n))
    def f(x):
        while p[x]!=x:p[x]=p[p[x]];x=p[x]
        return x
    for e in o.data.edges:
        a,b=f(e.vertices[0]),f(e.vertices[1]);p[max(a,b)]=min(a,b)
    d={}
    for i in range(n): d.setdefault(f(i),[]).append(i)
    return list(d.values())
def aff(a,b):
    A=np.c_[a,np.ones(len(a))];X,_,_,_=np.linalg.lstsq(A,b,rcond=None);return X,np.abs(A@X-b).max()
for f,vs in fam.items():
    print('=====',f); S=V(f,'Shell')
    for v in vs:
        X,r=aff(S,V(v,'Shell')); print(v,'shell affine\n',np.round(X[:3],3).tolist(),'res',round(r,4))
        for g in ['Crest','Eyes','Tongue','UpperBite','LowerBite']:
            A=np.c_[V(f,g),np.ones(len(V(f,g)))]; print('   ',g,'dev from shell affine',round(np.abs(A@X-V(v,g)).max(),3),end='')
        print()
        for g in ['Arm-1','Arm1','Leg-1','Leg1']:
            o=bpy.data.objects[f'{f}_{g}'];B=V(f,g);C=V(v,g);A=np.c_[B,np.ones(len(B))]
            print('   ',g,[ (len(i),round(np.abs(A[i]@X-C[i]).max(),2)) for i in isl(o)][:9])
    for g in ['Arm1','Leg1','Leg-1']:
        o=bpy.data.objects[f'{f}_{g}'];B=V(f,g)-np.array([S[:,0].mean(),S[:,1].mean(),0])
        for i in isl(o):
            q=o.data.polygons; ids=set(i); nf=sum(1 for p in q if p.vertices[0] in ids)
            if nf in(50,58,72,80,38,46):
                print(g,'tube faces',nf,'verts',len(i)); 
                caps=[len(p.vertices) for p in q if p.vertices[0] in ids and len(p.vertices)>4]; k=caps[0] if caps else 8
                print('  capsize',caps,[np.round(B[i[j:j+k]].mean(0),2).tolist()+[round(float(np.linalg.norm(B[i[j:j+k]]-B[i[j:j+k]].mean(0),axis=1).max()),2)] for j in range(0,len(i),k)])
