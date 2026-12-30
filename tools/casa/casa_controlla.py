# casa_controlla.py: everything in a.blend must touch, through what it touches, the room; and stay inside it. Two things
# got past the eye without this: a cabinet whose body had stayed at the origin, and two dolls ten centimetres up in the air.
import bpy,sys,os,numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
S=os.environ.get('CASA',os.path.expanduser('~/.cache/cnp-casa'))+'/'; bpy.ops.wm.open_mainfile(filepath=S+'a.blend')
NEAR=.004; OK=('fancy_picture_frame','hanging_picture_frame')     # these hang some millimetres off the wall
dg=bpy.context.evaluated_depsgraph_get(); name=[]; P=[]; T=[]
for o in bpy.data.objects:
    if o.type!='MESH' or not o.data.polygons: continue
    e=o.evaluated_get(dg); me=e.to_mesh(); a=np.empty(len(me.vertices)*3,np.float32); me.vertices.foreach_get('co',a); M=np.array(o.matrix_world); p=a.reshape(-1,3)@M[:3,:3].T+M[:3,3]
    if p[:,2].max()>-10: name.append(o.name); P.append(p); T.append(BVHTree.FromPolygons([tuple(v) for v in p],[tuple(f.vertices) for f in me.polygons]))   # (the books left over wait far below)
    e.to_mesh_clear()
N=len(name); lo=[p.min(0) for p in P]; hi=[p.max(0) for p in P]; up=list(range(N))
def root(i):
    while up[i]!=i: i=up[i]
    return i
def touch(i,j):
    if (lo[i]-NEAR>hi[j]).any() or (lo[j]-NEAR>hi[i]).any(): return False
    if T[i].overlap(T[j]): return True
    for a,b in ((i,j),(j,i)):
        q=P[a][((P[a]>lo[b]-NEAR)&(P[a]<hi[b]+NEAR)).all(1)]
        if any(T[b].find_nearest(Vector(v),NEAR)[0] is not None for v in q[::max(1,len(q)//1500)]): return True
    return False
for i in range(N):
    for j in range(i):
        if root(i)!=root(j) and touch(i,j): up[root(i)]=root(j)
r=[root(i) for i in range(N)]; room=max(set(r),key=r.count); bad=0
for k in sorted(set(r)-{room}):
    g=[i for i in range(N) if r[i]==k]; a=np.min([lo[i] for i in g],0).round(3); b=np.max([hi[i] for i in g],0).round(3)
    leaf=a[0]>7.9 and b[0]<8.5 and a[1]>5 and b[2]>1.9          # the front door, ajar: its hinges are not there
    if leaf or name[g[0]].startswith(OK): continue
    bad+=1; print('LOOSE',[name[i] for i in g][:6],a.tolist(),b.tolist(),flush=True)
for i in range(N):
    if (lo[i]<[-.35,-.35,-.15]).any() or (hi[i]>[9.35,6.35,3]).any(): bad+=1; print('OUTSIDE',name[i],lo[i].round(3).tolist(),hi[i].round(3).tolist(),flush=True)
print('CHECKED',N,'things,',bad,'wrong',flush=True)
if bad: raise SystemExit(1)
