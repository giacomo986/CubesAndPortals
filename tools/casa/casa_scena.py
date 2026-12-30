# casa_scena.py: the house, built and lit. blender --background --python casa_scena.py -- OUT.blend
import bpy, bmesh, math, glob, os, sys, random, mathutils
from mathutils import Vector, Matrix
S=os.environ.get('CASA',os.path.expanduser('~/.cache/cnp-casa'))+'/'; QUI=os.path.dirname(os.path.abspath(__file__))+'/'; REPO=os.path.dirname(os.path.dirname(QUI[:-1]))+'/'
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene; W,L,H=9.0,6.0,2.75
rnd=random.Random(3)
# ------------------------------------------------ materials
def img(p,data=False):
    i=bpy.data.images.load(p,check_existing=True)
    if data: i.colorspace_settings.name='Non-Color'
    return i
def mat(name,col=(.8,.8,.8),rough=.5,metal=0,tex=None,scale=1.0,tint=None,bump=0.0,emit=None,bright=None,blend=.15):
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree
    b=next(n for n in nt.nodes if n.type=='BSDF_PRINCIPLED')
    b.inputs['Base Color'].default_value=(*col,1); b.inputs['Roughness'].default_value=rough; b.inputs['Metallic'].default_value=metal
    if emit: b.inputs['Emission Color'].default_value=(*emit[:3],1); b.inputs['Emission Strength'].default_value=emit[3]
    if tex:
        tc=nt.nodes.new('ShaderNodeNewGeometry'); mp=nt.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(scale,)*3
        nt.links.new(tc.outputs['Position'],mp.inputs['Vector'])
        def t(f,data):
            n=nt.nodes.new('ShaderNodeTexImage'); n.image=img(S+'t/'+tex+'/'+f+'.jpg',data) if data else img(S+'c/'+name+'.png'); n.projection='BOX'; n.projection_blend=blend
            nt.links.new(mp.outputs['Vector'],n.inputs['Vector']); return n
        c=t('col',False); out=c.outputs['Color']
        if tint:
            mx=nt.nodes.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; mx.inputs['Factor'].default_value=1
            nt.links.new(out,mx.inputs[6]); mx.inputs[7].default_value=(*tint,1); out=mx.outputs[2]
        nt.links.new(out,b.inputs['Base Color'])
        nt.links.new(t('rough',True).outputs['Color'],b.inputs['Roughness'])
        if bump:
            bp=nt.nodes.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=bump; bp.inputs['Distance'].default_value=.01
            nt.links.new(c.outputs['Color'],bp.inputs['Height']); nt.links.new(bp.outputs['Normal'],b.inputs['Normal'])
    return m
M={
 'floor':mat('floor',tex='herringbone_parquet',scale=.55,bump=.25),
 'wall':mat('wall',tex='beige_wall_001',scale=.5,bump=.1),
 'ceil':mat('ceil',(.86,.85,.82),.9),'trim':mat('trim',(.83,.82,.78),.35),'door':mat('door',(.36,.45,.42),.35),
 'oak':mat('oak',tex='oak_veneer_01',scale=1.2,bump=.1),'front':mat('front',(.30,.40,.38),.4),'steel':mat('steel',(.75,.75,.75),.25,1),
 'brass':mat('brass',(.80,.58,.25),.28,1),'black':mat('black',(.02,.02,.022),.35),'white':mat('white',(.88,.88,.86),.25),
 'tiles':mat('tiles',tex='square_tiles_02',scale=1.4,bump=.3),'linen':mat('linen',tex='rough_linen',scale=2.2,bump=.3),
 'rug':mat('rug',tex='quatrefoil_jacquard_fabric',scale=1.1,bump=.6),'fringe':mat('fringe',(.75,.68,.55),.95),'coat':mat('coat',(.90,.90,.88),.85),
 'glue':mat('glue',(.93,.93,.90),.3),'orange':mat('orange',(.85,.30,.05),.4),'paper':mat('paper',(.93,.92,.88),.9),
}
# ------------------------------------------------ shapes
def add(name,me,m,loc=(0,0,0),g=None):
    o=bpy.data.objects.new(name,me); sc.collection.objects.link(o); o.location=loc
    if m: me.materials.append(M[m] if isinstance(m,str) else m)
    if g: o['g']=g
    return o
def box(x0,y0,z0,x1,y1,z1,m,g,bev=0.0,name='box'):
    bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1)
    for v in bm.verts: v.co=Vector(((v.co.x+.5)*(x1-x0)+x0,(v.co.y+.5)*(y1-y0)+y0,(v.co.z+.5)*(z1-z0)+z0))
    if bev: bmesh.ops.bevel(bm,geom=bm.edges[:],offset=bev,segments=2,affect='EDGES',profile=.6)
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); return add(name,me,m,g=g)
def cyl(x,y,z0,z1,r,m,g,n=20,r2=None,axis='Z',name='cyl'):
    bm=bmesh.new(); bmesh.ops.create_cone(bm,cap_ends=True,segments=n,radius1=r,radius2=r if r2 is None else r2,depth=1)
    for v in bm.verts:
        p=Vector((v.co.x,v.co.y,(v.co.z+.5)*(z1-z0)))
        v.co=(Vector((x,y,z0))+p) if axis=='Z' else (Vector((x,y,z0))+Vector((p.x,-p.z,p.y))) if axis=='Y' else (Vector((x,y,z0))+Vector((p.z,p.x,p.y)))
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth=len(p.vertices)==4
    return add(name,me,m,g=g)
# a wall in the plane across `ax`, from a to b along it, with holes (a0,a1,z0,z1)
def wall(ax,at,out,a,b,holes,g):
    xs=sorted({a,b,*[h[0] for h in holes],*[h[1] for h in holes]}); zs=sorted({0,H,*[h[2] for h in holes],*[h[3] for h in holes]})
    for i in range(len(xs)-1):
        for k in range(len(zs)-1):
            cx,cz=(xs[i]+xs[i+1])/2,(zs[k]+zs[k+1])/2
            if any(h[0]<cx<h[1] and h[2]<cz<h[3] for h in holes): continue
            p=sorted((at,at+out))
            if ax=='x': box(xs[i],p[0],zs[k],xs[i+1],p[1],zs[k+1],'wall',g)
            else: box(p[0],xs[i],zs[k],p[1],xs[i+1],zs[k+1],'wall',g)
A,D,B=(1.2,3.0,.85,2.25),(4.0,5.8,0.0,2.3),(7.1,8.3,1.12,2.25); DOOR=(7.0,8.0,0.0,2.0)
box(-.2,-.25,-.1,W+.2,L+.2,0,'floor','floor'); box(-.2,-.25,H,W+.2,L+.2,H+.1,'ceil','ceil')
wall('x',0,-.25,-.2,W+.2,[A,D,B],'walls'); wall('x',L,.2,-.2,W+.2,[DOOR],'walls'); wall('y',0,-.2,0,L,[],'walls'); wall('y',W,.2,0,L,[],'walls')
# skirting
def skirt(x0,y0,x1,y1): box(x0,y0,0,x1,y1,.09,'trim','trim',.004)
skirt(0,L-.015,DOOR[0]-.09,L); skirt(DOOR[1]+.09,L-.015,W,L); skirt(0,0,.015,L); skirt(W-.015,0,W,L); skirt(0,0,D[0]-.06,.015); skirt(D[1]+.06,0,W,.015)
# windows: casing, two sashes of two panes
def window(h,door=False):
    x0,x1,z0,z1=h; d=.07
    for bx in ((x0-.07,-.0,z0,x0,.02,z1),(x1,-.0,z0,x1+.07,.02,z1),(x0-.07,0,z1,x1+.07,.02,z1+.07)): box(*bx,'trim','trim',.004)
    if not door: box(x0+.001,-.115,z0-.02,x1-.001,.01,z0+.005,'trim','trim'); box(x0-.1,.001,z0-.03,x1+.1,.09,z0+.005,'trim','trim',.006)
    y0,y1=-.17,-.17+d; mid=(x0+x1)/2
    for a,b in ((x0,mid),(mid,x1)):
        w=.055
        box(a,y0,z0,a+w,y1,z1,'trim','trim',.005); box(b-w,y0,z0,b,y1,z1,'trim','trim',.005)
        box(a+w,y0,z1-w,b-w,y1,z1,'trim','trim',.005); box(a+w,y0,z0,b-w,y1,z0+(.22 if door else w),'trim','trim',.005)
        for zz in ([.95,1.6] if door else [z0+(z1-z0)*.62]): box(a+w,y0+.015,zz-.014,b-w,y1-.015,zz+.014,'trim','trim',.003)
    hz=1.05 if door else (z0+z1)/2-.1
    cyl(mid-.03,y1+.045,hz,hz+.047,.011,'brass','trim',12,axis='Y'); box(mid-.040,y1+.03,hz-.10,mid-.020,y1+.045,hz+.012,'brass','trim',.004)
window(A); window(B); window(D,True)
# curtains, gathered at the sides, on a rod
def curtain(x0,x1,z0,z1,seed):
    n,k=90,10; vs=[]; fs=[]
    for j in range(k+1):
        v=j/k; z=z1+(z0-z1)*v
        for i in range(n+1):
            u=i/n; x=x0+(x1-x0)*u; f=1+.25*v
            vs.append((x+.012*math.sin(u*41+seed*3+v*2),.13+.035*f*math.sin(u*(x1-x0)*75+seed)+.012*math.sin(u*23+seed*2+v*3),z))
    for j in range(k):
        for i in range(n): a=j*(n+1)+i; fs.append((a,a+1,a+n+2,a+n+1))
    me=bpy.data.meshes.new('curtain'); me.from_pydata(vs,[],fs)
    for p in me.polygons: p.use_smooth=True
    return add('curtain',me,'linen',g='cloth')
for h,z0 in ((A,.60),(D,.02)):
    cyl(h[0]-.42,.13,2.46,2.46,.013,'black','trim',12,axis='X') if False else box(h[0]-.45,.118,2.448,h[1]+.45,.142,2.472,'black','trim',.010)
    for x in (h[0]-.43,h[1]+.414): box(x,0,2.452,x+.016,.125,2.468,'black','trim')
    curtain(h[0]-.40,h[0]+.06,z0,2.45,1+h[0]); curtain(h[1]-.06,h[1]+.40,z0,2.45,2+h[1])
# the front door: casing, and the leaf swung in
for bx in ((DOOR[0]-.09,L-.02,0,DOOR[0],L,2.0),(DOOR[1],L-.02,0,DOOR[1]+.09,L,2.0),(DOOR[0]-.09,L-.02,2.0,DOOR[1]+.09,L,2.09)): box(*bx,'trim','trim',.004)
leaf=[box(0,-.02,.01,.98,.02,1.99,'door','trim',.004)]
for a,b,z0,z1 in ((.12,.45,.2,.9),(.53,.86,.2,.9),(.12,.45,1.05,1.85),(.53,.86,1.05,1.85)):
    for s in (-1,1): leaf.append(box(a,s*.02-.006,z0,b,s*.02+.006,z1,'door','trim',.006))
for s in (-1,1):
    leaf.append(cyl(.92,s*.05 if s<0 else .05+.0,1.0,1.03,.012,'brass','trim',12)); leaf.append(box(.80,min(s*.055,s*.075),1.005,.935,max(s*.055,s*.075),1.025,'brass','trim',.005)); leaf.append(box(.90,min(s*.02,s*.055),1.0,.94,max(s*.02,s*.055),1.03,'brass','trim',.004))
R=Matrix.Translation((DOOR[1]+.01,L-.03,0))@Matrix.Rotation(math.radians(-72),4,'Z')
for o in leaf: o.matrix_world=R@o.matrix_world
# the switch: a plate, and a lever; the lever by itself, the game turns it
box(6.70,L-.012,1.08,6.80,L,1.24,'brass','trim',.004,name='piastra'); cyl(6.75,L-.012,1.16,1.185,.02,'black','trim',16,axis='Y')
# ------------------------------------------------ the kitchen, along the east wall
K0,K1=.02,2.55
box(8.46,K0,.10,W-.01,K1,.88,'front','kitchen'); box(8.50,K0,0,W,K1,.10,'black','kitchen')
n=4; dw=(K1-K0)/n
for i in range(n):
    y0=K0+i*dw+.006; y1=K0+(i+1)*dw-.006
    if i==1:
        for a,b in ((.115,.35),(.36,.60),(.61,.87)): box(8.44,y0,a,8.46,y1,b,'front','kitchen',.004); box(8.415,(y0+y1)/2-.07,(a+b)/2+.05,8.427,(y0+y1)/2+.07,(a+b)/2+.062,'brass','kitchen',.004); [box(8.42,y-.005,(a+b)/2+.051,8.441,y+.005,(a+b)/2+.061,'brass','kitchen') for y in ((y0+y1)/2-.055,(y0+y1)/2+.055)]
    else:
        box(8.44,y0,.115,8.46,y1,.87,'front','kitchen',.004); box(8.415,y1-.07,.62,8.427,y1-.058,.76,'brass','kitchen',.004); [box(8.42,y1-.069,z-.005,8.441,y1-.059,z+.005,'brass','kitchen') for z in (.635,.745)]
sy0,sy1=.42,1.0                                            # the sink
box(8.42,K0,.88,W-.01,sy0,.92,'oak','kitchen',.004); box(8.42,sy1,.88,W-.01,K1,.92,'oak','kitchen',.004); box(8.42,sy0,.88,8.52,sy1,.92,'oak','kitchen',.003); box(8.88,sy0,.88,W-.01,sy1,.92,'oak','kitchen',.003)
for bx in ((8.52,sy0,.72,8.535,sy1,.915),(8.865,sy0,.72,8.88,sy1,.915),(8.52,sy0,.72,8.88,sy0+.015,.915),(8.52,sy1-.015,.72,8.88,sy1,.915),(8.52,sy0,.715,8.88,sy1,.73)): box(*bx,'steel','kitchen',.003)
cyl(8.93,.71,.92,1.20,.014,'steel','kitchen'); box(8.72,.70,1.185,8.94,.72,1.21,'steel','kitchen',.008); cyl(8.73,.71,1.15,1.19,.012,'steel','kitchen')
box(W-.012,K0,.92,W,3.3,1.50,'tiles','kitchen')
box(8.76,1.0,1.52,W,3.2,1.55,'oak','kitchen',.004); box(8.76,1.0,1.92,W,3.2,1.95,'oak','kitchen',.004)
for y in (1.15,2.1,3.05):
    for z in (1.52,1.92): box(8.80,y-.012,z-.11,W,y+.012,z,'black','kitchen',.003)
# the fridge, with what is stuck on it
box(8.36,3.42,.05,W-.02,4.06,1.72,'white','kitchen',.035,name='frigo'); box(8.352,3.44,1.10,8.362,4.04,1.112,'black','kitchen'); box(8.31,3.50,1.18,8.33,3.52,1.50,'steel','kitchen',.006); box(8.31,3.50,.70,8.33,3.52,1.02,'steel','kitchen',.006)
box(8.40,3.45,0,W-.04,4.03,.06,'black','kitchen'); [box(8.32,3.502,z-.008,8.362,3.518,z+.008,'steel','kitchen') for z in (.73,.99,1.21,1.47)]
# ------------------------------------------------ furniture
def bring(name,g,x,y,z,rot=0,s=1.0,only=None,skip=None,dec=None):
    before=set(bpy.data.objects); f=glob.glob(S+f'm/{name}/*.gltf')
    if f: bpy.ops.import_scene.gltf(filepath=f[0])
    else:
        with bpy.data.libraries.load(glob.glob(S+f'm/{name}/*.blend')[0],link=False) as (a,b): b.objects=a.objects
        for o in b.objects:
            if o and o.name not in sc.collection.objects: sc.collection.objects.link(o)
    bpy.context.view_layer.update()
    new=[o for o in bpy.data.objects if o not in before]
    if not isinstance(s,(tuple,list)): s=(s,)*3
    P=Matrix.Translation((x,y,z))@Matrix.Rotation(math.radians(rot),4,'Z')@Matrix.Diagonal((*s,1)); out=[]
    for o in new:
        if o.type!='MESH': continue
        if (only and not any(k in o.name for k in only)) or (skip and any(k in o.name for k in skip)): continue
        mw=o.matrix_world.copy(); o.parent=None; o.animation_data_clear(); o.matrix_world=P@mw; o['g']=g;   # its animation would take it back to where it was made
        o['da']=name; out.append(o)
        if dec and len(o.data.polygons)>500: md=o.modifiers.new('d','DECIMATE'); md.ratio=dec
    for o in new:
        if o not in out: bpy.data.objects.remove(o,do_unlink=True)
    bpy.context.view_layer.update(); return out
def low(objs):                                            # the lowest point itself: what is turned has a box much larger than it is
    bpy.context.view_layer.update(); return min((o.matrix_world@v.co).z for o in objs for v in o.data.vertices)
def down(x,y,z):                                          # the first thing under there
    dg=bpy.context.evaluated_depsgraph_get(); ok,loc,*_=sc.ray_cast(dg,Vector((x,y,z)),Vector((0,0,-1))); return loc.z if ok else 0.0
def on(name,g,x,y,z,rot=0,s=1.0,lift=0,**k): return bring(name,g,x,y,down(x,y,z)+lift,rot,s,**k)
SX=2.65
SF=bring('sofa_02','sofa',SX,5.38,0,0,(1.08,1.05,1.1))
for o in SF:
    for m in o.data.materials:
        for n in m.node_tree.nodes:
            if n.type=='TEX_IMAGE' and 'diff' in n.image.name: n.image=img(S+'c/sofa.png')
bring('mid_century_lounge_chair','sofa',1.15,2.55,0,128)
def rug(x0,y0,x1,y1):
    n=60; m=40; vs=[]; fs=[]
    for j in range(m+1):
        for i in range(n+1):
            u,v=i/n,j/m; e=min(u,1-u,v,1-v); vs.append((x0+(x1-x0)*u,y0+(y1-y0)*v,.012*min(1,e*40)+.002+.002*math.sin(u*9+v*5)))
    for j in range(m):
        for i in range(n): a=j*(n+1)+i; fs.append((a,a+1,a+n+2,a+n+1))
    me=bpy.data.meshes.new('rug'); me.from_pydata(vs,[],fs)
    for p in me.polygons: p.use_smooth=True
    add('rug',me,'rug',g='rug')
    for s,x in ((-1,x0),(1,x1)):
        for i in range(70):
            y=y0+(y1-y0)*(i+.5)/70; o=box(min(x,x+s*.05),y-.004,.001,max(x,x+s*.05),y+.004,.007,'fringe','rug'); o.rotation_euler[2]=0
rug(1.45,2.75,4.05,4.75)
bring('modern_coffee_table_01','sofa',SX+.05,3.85,.012,90,1.05)
bring('modern_wooden_cabinet','west',.31,3.70,0,90); on('Television_01','west',.33,3.70,1.5,90,1.08); on('boombox','west',.33,2.85,1.5,82,.62); 
on('standing_picture_frame_01','west',.26,4.76,1.5,24,1.1)
bring('scandinavian_masonry_heater','west',.74,5.40,0,40,.86)
bring('steel_frame_shelves_03','shelf',4.62,L-.38,0,0,(.98,.95,1))
bring('metal_office_desk','desk',2.08,.60,0,180,(.93,.9,.95))
on('classic_laptop','desk',2.35,.50,1.5,188,.72); on('desk_lamp_arm_01','desk',1.30,.35,1.5,150,.8,lift=.07); on('binder_notebook','desk',1.62,.72,1.5,170,lift=.0022,skip=['closed'])
for n_,x,y,r in (('screwdriver',2.78,.72,40),('measuring_tape_01',2.90,.55,200),('lightbulb_01',2.74,.44,0)): 
    z=down(x,y,1.5); o=on(n_,'desk',x,y,1.5,r)
    if n_=='screwdriver':
        for q in o: q.matrix_world=Matrix.Translation((x,y,z+.016))@Matrix.Rotation(math.radians(40),4,'Z')@Matrix.Rotation(math.pi/2,4,'Y')
        dz=z-low(o)
        for q in o: q.matrix_world=Matrix.Translation((0,0,dz))@q.matrix_world
bring('modern_arm_chair_01','desk',2.05,1.48,0,10)
bring('round_wooden_table_01','dining',6.05,2.55,0,15,(.92,.92,.76))
bring('dining_chair_02','dining',5.15,2.75,0,78); bring('dining_chair_02','dining',6.35,3.55,0,-14); bring('dining_chair_02','dining',6.55,1.50,0,155)
on('carrot_cake','dining',5.98,2.50,1.5,0,1.15); on('jug_01','dining',6.32,2.72,1.5,200); on('wooden_cutting_board','dining',5.78,2.92,1.5,25,.9); on('croissant','dining',5.78,2.92,1.5,70); on('food_apple_01','dining',6.32,2.33,1.5,0); on('food_apple_01','dining',6.42,2.42,1.5,120)
bring('electric_stove','kitchen',8.68,2.83,0,-90,(1,1,1.06))
on('pot_enamel_01','kitchen',8.78,2.72,1.4,30); on('vintage_electric_kettle','kitchen',8.70,1.55,1.4,-60); on('wooden_bowl_01','kitchen',8.70,2.12,1.4,0); 
for i,(dx,dy,r) in enumerate(((0,.03,0),(.06,-.05,50),(-.05,-.05,170))): bring('food_apple_01','kitchen',8.70+dx,2.12+dy,.955,r)
for n_,y,z,r,s in (('ceramic_vase_02',1.25,2.6,0,.8),('ceramic_vase_04',1.55,2.6,40,.85),('ceramic_vase_01',2.85,2.6,0,.8),('wooden_bowl_02',1.35,1.90,0,1.3),('wooden_bowl_02',1.55,1.90,60,1.3),('brass_pan_01',2.35,1.90,90,.9),('mantel_clock_01',1.95,1.90,-90,1.0),('wicker_basket_01',2.25,2.6,90,.9)): on(n_,'kitchen',8.88,y,z,r,s)
# ------------------------------------------------ the shelves: books, and a life's worth of things
MIC=REPO+'mods/miccia/'
def ground(objs):
    pts=[o.matrix_world@Vector(c) for o in objs for c in o.bound_box]
    return [min(p[i] for p in pts) for i in range(3)],[max(p[i] for p in pts) for i in range(3)]
def books():                                              # every book by itself, to be put where one wants
    b=bring('decorative_book_set_01','books',0,0,-50); out=[]
    for o in b:
        lo,hi=ground([o]); out.append((o,hi[0]-lo[0],hi[2]-lo[2],lo,hi))
    rnd.shuffle(out); return out
BK=books()
def fill(x0,x1,y,z,top):
    x=x0
    for t in list(BK):
        o,w,h,lo,hi=t
        if h>top-.02 or x+w>x1: continue
        o.matrix_world=Matrix.Translation((x-lo[0],y-lo[1]+rnd.uniform(-.004,.012),z-lo[2]+.001))@o.matrix_world; BK.remove(t); x+=w+.0015
    return x
Y=L-.36
fill(3.68,4.14,Y-.02,1.318,1.753-1.317+.5); fill(3.68,4.06,Y-.02,.659,.62)
fill(4.66,5.35,Y-.02,1.754,.54); fill(5.02,5.54,Y-.02,1.088,.62); fill(4.66,5.10,Y-.02,.659,.41)
bring('book_encyclopedia_set_01','books',5.28,Y-.02,.659,0,1.0,dec=.35)
bring('vintage_oil_lamp','shelf',5.70,Y,1.754,0,.62)
bring('rubber_duck_toy','shelf',4.82,Y-.05,1.088,-25,.62); bring('ceramic_vase_01','shelf',4.75,Y,2.302,0,.95); bring('potted_plant_04','plants',5.60,Y,2.302,140,1.25); bring('magnifying_glass_01','shelf',4.33,Y-.10,.675,0,.01) if False else None
# Pepe and Bruno, as two dolls among the books
def doll(who,x,y,z,rot,high):
    before=set(bpy.data.objects)
    for f in (who,who+'_eyes_plain',who+'_mouth_happy'): bpy.ops.import_scene.gltf(filepath=MIC+f+'.gltf')
    new=[o for o in bpy.data.objects if o not in before]; bpy.context.view_layer.update()
    ms=[o for o in new if o.type=='MESH' and not o.name.startswith('Icosphere')]   # those are how the importer draws the bones
    for o in ms: o.modifiers.clear(); o.animation_data_clear()
    bpy.context.view_layer.update(); lo,hi=ground(ms); print('DOLL',who,lo,hi,flush=True); k=high/(hi[2]-lo[2]); P=Matrix.Translation((x,y,z))@Matrix.Rotation(math.radians(rot),4,'Z')@Matrix.Scale(k,4)@Matrix.Translation((-(lo[0]+hi[0])/2,-(lo[1]+hi[1])/2,-lo[2]))
    for o in ms:
        mw=o.matrix_world.copy(); o.parent=None; o.matrix_world=P@mw; o['g']='dolls'; o['da']=who
    for o in new:
        if o not in ms: bpy.data.objects.remove(o,do_unlink=True)
doll('pepe',4.20,Y-.10,.660,192,.22); doll('bruno',4.38,Y-.12,.660,166,.26)
# ------------------------------------------------ on the walls
def hang(name,wall_,a,z,s=1.0,**k):                       # `a` along the wall; the pictures lean on y=0 looking at -y
    x,y,r={'n':(a,L-.002,0),'s':(a,.002,180),'w':(.002,a,90),'e':(W-.002,a,-90)}[wall_]; return bring(name,'pictures',x,y,z,r,s,**k)
hang('fancy_picture_frame_01','n',2.65,1.72,1.55); hang('hanging_picture_frame_02','n',1.72,1.62,.8); hang('hanging_picture_frame_03','n',3.33,1.66,.75,dec=.3)
hang('wall_clock','w',2.35,1.95,1.2); hang('hanging_picture_frame_01','w',1.35,1.55,.95); hang('ornate_mirror_01','n',8.52,1.60,1.35)
hang('hanging_picture_frame_02','e',4.95,1.62,1.05)
# plants on the floor
bring('potted_plant_01','plants',.62,.55,0,30,1.12,dec=.5); bring('potted_plant_02','plants',6.42,.48,0,-20,1.0); bring('side_table_tall_01','shelf',3.95-.0,5.52,0,0,.8) if False else None
bring('wicker_basket_01','sofa',3.95,5.45,0,20,1.5); 
bring('throw_pillows_01','cloth',2.05,5.45,.40,8,.72,only=['pillow01']); bring('throw_pillows_01','cloth',3.10,5.45,.40,-10,.72,only=['pillow02'])
# ------------------------------------------------ the lamps
CX,CY=6.05,2.55
bring('modern_ceiling_lamp_01','lamps',CX,CY,1.58,0,1.0)
cyl(CX,CY,2.70,H,.05,'black','lamps',24)
# a standing lamp by the sofa
FX,FY=.62,4.55+.0
# ------------------------------------------------ on the desk: a small world being glued
def cubelet(x,y,z,r,c,s=.022):
    m='c_%s'%c
    if m not in M: M[m]=mat(m,{'g':(.18,.42,.10),'b':(.10,.25,.60),'r':(.62,.08,.06),'v':(.34,.16,.55),'y':(.80,.55,.10),'n':(.10,.09,.10)}[c],.55)
    o=box(-s/2,-s/2,0,s/2,s/2,s,m,'small',.0012); o.matrix_world=Matrix.Translation((x,y,z))@Matrix.Rotation(math.radians(r),4,'Z')
zt=down(2.0,.75,1.2); print('SCRIVANIA',zt,flush=True)
for i in range(3):
    for j in range(3):
        for k in range(3):
            if (i,j,k) in ((2,2,2),(0,2,2),(2,0,2),(2,2,1)): continue
            cubelet(1.98+i*.0225,.72+j*.0225,zt+k*.0225,0,'gbrvyn'[(i*5+j*3+k*7+i*j)%6])
for x,y,r,c in ((2.10,.80,25,'v'),(2.13,.70,60,'y'),(1.90,.83,10,'r'),(2.17,.77,80,'g')): cubelet(x,y,zt,r,c)
def tube(x,y,z,rot):                                      # the glue: a tube, squeezed at the end
    vs=[];fs=[]; n=16; P=[(0,.018,.0016),(.02,.018,.004),(.06,.015,.011),(.09,.0125,.0125),(.095,.0125,.0125),(.10,.005,.005),(.118,.0035,.0035)]
    for a,w,h in P:
        for i in range(n): t=2*math.pi*i/n; vs.append((a,w*math.cos(t),.0125+h*math.sin(t)))
    for j in range(len(P)-1):
        for i in range(n): fs.append((j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i))
    me=bpy.data.meshes.new('colla'); me.from_pydata(vs,[],fs)
    for p in me.polygons: p.use_smooth=True
    o=add('colla',me,'orange',g='small'); o.matrix_world=Matrix.Translation((x,y,z))@Matrix.Rotation(math.radians(rot),4,'Z')@Matrix.Scale(1.25,4)
tube(2.02,.60,zt,20)
# ------------------------------------------------ a row of hooks, and the coat on one
box(6.07,L-.022,1.70,6.65,L,1.78,'oak','trim',.004)
for x in (6.17,6.36,6.55): cyl(x,L-.022,1.735,1.795,.007,'brass','trim',10,axis='Y') if False else box(x-.008,L-.075,1.725,x+.008,L-.02,1.741,'brass','trim',.004); 
for x in (6.17,6.36,6.55): box(x-.008,L-.078,1.725,x+.008,L-.064,1.765,'brass','trim',.004)
def coat(cx,top):
    M['coat'].node_tree.nodes
    n,k=72,40; vs=[];fs=[]; base=L-.030
    for j in range(k+1):                                  # the body: half a cylinder, folded, wider below
        v=j/k; z=top-v*1.02; w=.045+.175*min(1,(v*6.0))**.6+.035*v; d=.03+.075*min(1,v*5)+.02*v
        for i in range(n+1):
            t=math.pi*i/n; f=.017*v**.7*(math.sin(t*9+1.2)+.6*math.sin(t*15+v*2+.4))
            vs.append((cx+(w+f)*math.cos(t),base-(d+f)*math.sin(t)**.8,z+.012*math.sin(t*7)*v*v-.05*(1-min(1,v*6))*abs(math.cos(t))))
    for j in range(k):
        for i in range(n): a=j*(n+1)+i; fs.append((a,a+1,a+n+2,a+n+1))
    for s in (-1,1):                                      # the sleeves, hanging in front of the sides
        o0=len(vs); n2=20;k2=26
        for j in range(k2+1):
            v=j/k2; z=top-.07-v*.60; x=cx+s*(.165+.055*min(1,v*3)+.012*math.sin(v*5)); y=base-.075-.02*math.sin(v*3); r=.050-.008*v
            for i in range(n2): t=2*math.pi*i/n2; q=r*(1+.10*math.sin(t*3+v*11)+.07*math.sin(v*26+t)); vs.append((x+q*math.cos(t)*.9,y+q*math.sin(t)*.7,z+.01*math.cos(t)*s))
        for j in range(k2):
            for i in range(n2): fs.append((o0+j*n2+i,o0+j*n2+(i+1)%n2,o0+(j+1)*n2+(i+1)%n2,o0+(j+1)*n2+i))
    me=bpy.data.meshes.new('camice'); me.from_pydata(vs,[],fs)
    for p in me.polygons: p.use_smooth=True
    o=add('camice',me,'coat',g='cloth')
    for s in (-1,1): box(cx+s*.10-.055,L-.165,top-.70,cx+s*.10+.055,L-.150,top-.55,'coat','cloth',.004)
coat(6.17,1.745)
exec(open(QUI+'casa_oggetti.py').read())                  # and one thing from every world
# ------------------------------------------------ the garden and the light
import json
def sky(state):
    w=sc.world or bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; nt=w.node_tree; nt.nodes.clear()
    out=nt.nodes.new('ShaderNodeOutputWorld'); bg=nt.nodes.new('ShaderNodeBackground'); tx=nt.nodes.new('ShaderNodeTexEnvironment'); tc=nt.nodes.new('ShaderNodeTexCoord'); mp=nt.nodes.new('ShaderNodeMapping')
    tx.image=bpy.data.images.load(S+'h/meadow_2.hdr',check_existing=True); mp.inputs['Rotation'].default_value=(0,0,math.radians(sc.get('gira',0)))
    nt.links.new(tc.outputs['Generated'],mp.inputs[0]); nt.links.new(mp.outputs[0],tx.inputs[0]); nt.links.new(tx.outputs[0],bg.inputs[0]); nt.links.new(bg.outputs[0],out.inputs[0])
    if state=='sera':
        mx=nt.nodes.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; mx.inputs['Factor'].default_value=1; nt.links.new(tx.outputs[0],mx.inputs[6]); mx.inputs[7].default_value=(.10,.17,.42,1); nt.links.new(mx.outputs[2],bg.inputs[0])
    bg.inputs[1].default_value=1.0 if state=='giorno' else .10
import numpy as np
im=bpy.data.images.load(S+'h/meadow_2.hdr',check_existing=True); a=np.empty(im.size[0]*im.size[1]*4,dtype=np.float32); im.pixels.foreach_get(a); a=a.reshape(im.size[1],im.size[0],4)[:,:,:3].sum(2)
iy,ix=np.unravel_index(a.argmax(),a.shape); print('SOLE px',ix/im.size[0],iy/im.size[1],a.max(),flush=True)
# equirect in Blender: u=.5 looks at +x... azimuth = -(u-.5)*360 from -y? measured by a render instead
sun=bpy.data.lights.new('sole','SUN'); so=bpy.data.objects.new('sole',sun); sc.collection.objects.link(so); sun.angle=math.radians(.6)
SUN=Vector((.42,.80,-.62)).normalized(); so.rotation_euler=SUN.to_track_quat('-Z','Y').to_euler()
def lamp(name,kind,loc,power,col,size=.05):
    l=bpy.data.lights.new(name,kind); l.energy=power; l.color=col
    if kind!='SUN': l.shadow_soft_size=size
    o=bpy.data.objects.new(name,l); sc.collection.objects.link(o); o.location=loc; o['luce']=1; return o
WARM=(1.0,.72,.45)
lamp('l_tavolo','POINT',(CX,CY,1.60),60,WARM,.10); lamp('l_scriv','SPOT',(1.42,.55,1.33),40,WARM,.03); lamp('l_cucina','AREA',(8.86,2.1,1.51),18,WARM); lamp('l_lampada','POINT',(5.70,Y,2.02),6,(1,.55,.25),.02)
fire=lamp('l_stufa','AREA',SP@Vector((0,-.40,.575)),8,(1,.34,.08)); fire.data.shape='RECTANGLE'; fire.data.size=.22; fire.data.size_y=.24; fire.visible_camera=False      # what the embers send out of the stove's door
fire.rotation_euler=(SP.to_3x3()@Vector((0,-1,-.10))).to_track_quat('-Z','Y').to_euler()
def state(st):
    sky(st); sun.energy=4.2 if st=='giorno' else 0; sun.color=(1,.93,.82)
    for o in sc.objects:
        if o.get('luce'): o.hide_render=(st=='giorno'); o.hide_viewport=o.hide_render
state('giorno')
sc.render.engine='CYCLES'; sc.cycles.device='CPU'
bpy.ops.wm.save_as_mainfile(filepath=S+'a.blend')
