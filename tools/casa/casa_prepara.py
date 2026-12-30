# casa_prepara.py: a.blend -> b.blend: one mesh a group, uv "UVMap" for the colours and "luce" for the light
import bpy,bmesh,math,json,sys,numpy as np
from mathutils import Vector
import os
S=os.environ.get('CASA',os.path.expanduser('~/.cache/cnp-casa'))+'/'; QUI=os.path.dirname(os.path.abspath(__file__))+'/'; REPO=os.path.dirname(os.path.dirname(QUI[:-1]))+'/'
bpy.ops.wm.open_mainfile(filepath=S+'a.blend'); sc=bpy.context.scene; W,L,H=9.0,6.0,2.75
MINE={'floor':.55,'wall':.5,'oak':1.2,'tiles':1.4,'linen':2.2,'rug':1.1}   # my box-projected ones and their scale
SIZE={'floor':2048,'ceil':512,'walls':2048,'trim':2048,'kitchen':2048,'sofa':2048,'west':2048,'shelf':2048,'desk':2048,'dining':1024,'books':1024,'small':1024,'pictures':1024,'cloth':1024,'rug':1024,'lamps':512,'plants':1024,'cose':2048,'nave':1024}
JOIN={'dolls':'small'}
dg=bpy.context.evaluated_depsgraph_get(); G={}
FINE={'gamepad':5200,'pocket_watch_frame':2600,'cassette_player_body':3600,'small_plastic_torch':4200,'dutch_ship_medium_hull':9000,'dutch_ship_medium_rigging':17000,'dutch_ship_medium_sails':3500,'can_rusted':2600,'cheiridopsis':5000,'bronze_ray':3700,'wine_barrel_01':5000,'rusted_spade':3600}      # small, and looked at closely
BIG=[(1.2,9000),(.8,6000),(.45,3500),(.2,2000),(0,900)]
for o in list(sc.objects):
    if o.type!='MESH' or 'g' not in o or len(o.data.polygons)<300 or o['g'] in('dolls','walls','rug','cose') or o.name.startswith(('curtain','camice')): continue
    for md in list(o.modifiers): o.modifiers.remove(md)
    o.data.calc_loop_triangles(); n=len(o.data.loop_triangles); dim=max((o.matrix_world.to_scale()[i]*o.dimensions[i]/max(1e-9,o.scale[i]) if False else o.dimensions[i]) for i in range(3))
    top=next(t for d,t in BIG if dim>=d); top=520 if o['g']=='books' else 16000 if 'leaves' in o.name else 1200 if 'pebbles' in o.name or 'dirt' in o.name else 600 if 'piece_' in o.name else top
    top=next((t for k,t in FINE.items() if o.name.startswith(k)),top)
    if n>top: md=o.modifiers.new('d','DECIMATE'); md.ratio=top/n
bpy.context.view_layer.update()
g_cloth=lambda o: o.name.startswith(('curtain','camice'))
for o in list(sc.objects):
    if o.type!='MESH' or 'g' not in o: continue
    if any(k in o.name.lower() for k in ('_glass','flame','icosphere')): continue
    e=o.evaluated_get(dg); me=bpy.data.meshes.new_from_object(e,preserve_all_data_layers=True,depsgraph=dg); me.transform(o.matrix_world)
    if o.matrix_world.determinant()<0: me.flip_normals()
    uv=me.uv_layers.active
    if uv is None: uv=me.uv_layers.new(name='UVMap')
    if o['g']=='books':                                   # their titles are on a second one, "cover"
        if 'UVMap' not in me.uv_layers: me.uv_layers.active=me.uv_layers['standard_uv']; me.uv_layers.new(name='UVMap')
        uv=me.uv_layers['UVMap']
    else:
        for n in [l.name for l in me.uv_layers if l.name!=uv.name]: me.uv_layers.remove(me.uv_layers[n])
        me.uv_layers[0].name='UVMap'; uv=me.uv_layers[0]
    if o.name.startswith('camice'):                       # the sleeves came inside out: their light was that of the inside
        me.polygons.foreach_get('loop_start',np.empty(len(me.polygons),np.int32))
        b2=bmesh.new(); b2.from_mesh(me); b2.verts.ensure_lookup_table(); bmesh.ops.reverse_faces(b2,faces=[f for f in b2.faces if min(v.index for v in f.verts)>=41*73]); b2.to_mesh(me); b2.free()
    if g_cloth(o):                                        # one sheet each: unfolded whole, not in strips
        at=me.attributes.new('telo','INT','FACE'); at.data.foreach_set('value',np.array([0 if (o.name.startswith('camice') and min(p.vertices)>=41*73) else 1 for p in me.polygons],np.int32))
    names=[m.name if m else '' for m in me.materials]
    for p in me.polygons:                                 # the box projection, written down
        n=names[p.material_index] if names else ''
        if n in MINE:
            k=MINE[n]; a=max(range(3),key=lambda i:abs(p.normal[i]))
            for li in p.loop_indices:
                c=me.vertices[me.loops[li].vertex_index].co*k
                uv.data[li].uv=(c.y,c.z) if a==0 else (c.x,c.z) if a==1 else (c.x,c.y)
    g=JOIN.get(o['g'],o['g']); no=bpy.data.objects.new(g,me); no['da']=o.get('da',o.name); G.setdefault(g,[]).append(no)
for o in list(sc.objects):
    if o.type=='MESH': bpy.data.objects.remove(o,do_unlink=True)
info={}
for g,obs in G.items():
    for o in obs: sc.collection.objects.link(o)
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active=obs[0]; bpy.ops.object.join(); o=bpy.context.view_layer.objects.active; o.name=g; me=o.data; me.name=g
    bm=bmesh.new(); bm.from_mesh(me); dead=[]
    for f in bm.faces:                                    # what nobody can see from inside
        c=f.calc_center_median(); n=f.normal
        if g in ('walls','floor','ceil') and ((n.y<-.9 and c.y<-.2) or (n.y>.9 and c.y>L+.15) or (n.x<-.9 and c.x<-.1) or (n.x>.9 and c.x>W+.1) or (n.z<-.9 and c.z<.01) or (n.z>.9 and c.z>H-.01 and g!='floor')): dead.append(f)
        elif g=='floor' and n.z<.9: dead.append(f)
        elif g=='ceil' and n.z>-.9: dead.append(f)
        elif g=='books' and n.y>.35: dead.append(f)      # the pages, towards the wall
        elif f.calc_area()<1e-10: dead.append(f)
    bmesh.ops.delete(bm,geom=dead,context='FACES')
    if g=='walls':                                        # and the faces two of its boxes share
        seen={}
        for f in bm.faces:
            c=f.calc_center_median(); k=(round(c.x,3),round(c.y,3),round(c.z,3)); seen.setdefault(k,[]).append(f)
        bmesh.ops.delete(bm,geom=[f for v in seen.values() if len(v)>1 for f in v],context='FACES')
    bm.to_mesh(me); bm.free()
    lu=me.uv_layers.new(name='luce'); me.uv_layers.active=lu
    size=SIZE[g]
    if g in ('floor','ceil'):
        for p in me.polygons:
            for li in p.loop_indices: c=me.vertices[me.loops[li].vertex_index].co; lu.data[li].uv=(.002+.996*(c.x+.2)/(W+.4),.002+.996*(c.y+.25)/(L+.45))
    else:
        if g=='books':                                    # the spines are what is seen: flattened, the rest takes less room
            for v in me.vertices: v.co.y*=.22
        bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
        bpy.ops.uv.smart_project(angle_limit=math.radians(60 if g!='plants' else 80),island_margin=.0,area_weight=0,scale_to_bounds=False,margin_method='FRACTION',rotate_method='AXIS_ALIGNED') 
        if g=='cloth':
            bpy.ops.object.mode_set(mode='OBJECT'); me=o.data; at=me.attributes['telo']; t=np.empty(len(me.polygons),np.int32); at.data.foreach_get('value',t); me.polygons.foreach_set('select',t>0); me.update(); print('TELO',int((t>0).sum()),'di',len(t),flush=True)
            bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_mode(type='FACE'); bpy.ops.uv.unwrap(method='ANGLE_BASED',margin=0); bpy.ops.mesh.select_all(action='SELECT')
        bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(rotate=True,rotate_method='CARDINAL',margin_method='FRACTION',margin=(2.2 if g not in('plants','books','small','cose','nave') else 1.2)/size,shape_method='AABB')
        bpy.ops.object.mode_set(mode='OBJECT')
    me=o.data; lu=me.uv_layers['luce']
    if g=='books':
        for v in me.vertices: v.co.y/=.22
        me.update()
    a=np.empty(len(me.loops)*2,dtype=np.float32); lu.data.foreach_get('uv',a); a=a.reshape(-1,2)
    ar=0.0
    me.calc_loop_triangles()
    t=np.empty(len(me.loop_triangles)*3,dtype=np.int32); me.loop_triangles.foreach_get('loops',t); q=a[t.reshape(-1,3)]
    d1=q[:,1]-q[:,0]; d2=q[:,2]-q[:,0]; cover=np.abs(d1[:,0]*d2[:,1]-d1[:,1]*d2[:,0]).sum()/2
    sq=sum(p.area for p in me.polygons)
    info[g]=dict(size=size,tris=len(me.loop_triangles),mats=[m.name for m in me.materials],area=round(sq,2),cover=round(float(cover),2),pxm=round(size*math.sqrt(cover/sq)))
    print('GRUPPO',g,{k:v for k,v in info[g].items() if k!='mats'},len(info[g]['mats']),'uv %.3f..%.3f'%(a.min(),a.max()),flush=True)
json.dump(info,open(S+'gruppi.json','w'),indent=1)
bpy.ops.wm.save_as_mainfile(filepath=S+('b2.blend' if '--prova' in sys.argv else 'b.blend'))
