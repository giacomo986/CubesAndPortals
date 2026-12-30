# casa_esporta.py: b.blend -> casa/e/GROUP.npz (vertices, both uvs, parts) and mats.json (what each material is)
import bpy,json,os,numpy as np
S=os.environ.get('CASA',os.path.expanduser('~/.cache/cnp-casa'))+'/'; QUI=os.path.dirname(os.path.abspath(__file__))+'/'; REPO=os.path.dirname(os.path.dirname(QUI[:-1]))+'/'; os.makedirs(S+'e',exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=S+'b.blend'); info=json.load(open(S+'gruppi.json')); mats={}
def back(sock,want=None):                                 # the first picture behind a socket, whatever is in the way
    seen=set(); q=[l.from_node for l in sock.links]
    while q:
        n=q.pop(0)
        if n in seen: continue
        seen.add(n)
        if n.type=='TEX_IMAGE' and n.image: return n.image
        for i in n.inputs: q+= [l.from_node for l in i.links]
    return None
def chan(sock):                                           # which channel of an ORM picture
    for l in sock.links: return {'Red':0,'Green':1,'Blue':2}.get(l.from_socket.name,0)
    return None
P=lambda im: bpy.path.abspath(im.filepath) if im else None
for g in info:
    o=bpy.data.objects[g]; me=o.data; me.calc_loop_triangles(); T=me.loop_triangles; n=len(T)
    lo=np.empty(n*3,np.int32); T.foreach_get('loops',lo); vi=np.empty(n*3,np.int32); T.foreach_get('vertices',vi); mi=np.empty(n,np.int32); T.foreach_get('material_index',mi)
    co=np.empty(len(me.vertices)*3,np.float32); me.vertices.foreach_get('co',co); co=co.reshape(-1,3)[vi]
    nr=np.empty(len(me.loops)*3,np.float32); me.corner_normals.foreach_get('vector',nr); nr=nr.reshape(-1,3)[lo]
    uv=[]
    for k in ('UVMap','luce'): a=np.empty(len(me.loops)*2,np.float32); me.uv_layers[k].data.foreach_get('uv',a); uv.append(a.reshape(-1,2)[lo])
    np.savez(S+f'e/{g}.npz',co=co,nr=nr,uv=uv[0],luce=uv[1],mat=mi,names=np.array([m.name for m in me.materials]))
    for m in me.materials:
        if m.name in mats: continue
        b=next((x for x in m.node_tree.nodes if x.type=='BSDF_PRINCIPLED'),None)
        if b is None: mats[m.name]={}; print('SENZA',m.name); continue
        I=b.inputs; r=back(I['Roughness']); me_=back(I['Metallic']); c=back(I['Base Color']); nn=back(I['Normal'])
        mats[m.name]=dict(col=list(I['Base Color'].default_value)[:3],img=P(c),alpha=P(back(I['Alpha'])),aval=I['Alpha'].default_value,rough=I['Roughness'].default_value,rimg=P(r),rch=chan(I['Roughness']),metal=I['Metallic'].default_value,mimg=P(me_),mch=chan(I['Metallic']),nor=P(nn),groups=[g],back=bool(not m.use_backface_culling))
    print('ESPORTA',g,n,flush=True)
json.dump(mats,open(S+'mats.json','w'),indent=1)
