# casa_oggetti.py: one thing from every world, among what a house has anyway. casa_scena.py runs it, with its own shapes and materials.
#   sandbox: the little world of cubes on the desk (casa_scena.py)   valley: the chess game, red and blue   test rooms: the two cups
#   inferno: the stove, lit   arena: the chainsaw   laboratory: the recorder   track: the stopped watch   backrooms: the torch
#   parkour: the rope   islands: the manta   defence: the crystal and its crossbow   shoal: the ship   graveyard: the spade
#   wasteland: the plant in a tin   landa, crypt: the barrel   platform, shooter: the gamepad   threshold: the drawing without a name
# What is called dip_ is painted here and has its colours baked into the group's picture; the rest is one colour, with its own shine.
ro=random.Random(11)
from mathutils.bvhtree import BVHTree
def T(x=0,y=0,z=0): return Matrix.Translation((x,y,z))
def Rz(a): return Matrix.Rotation(math.radians(a),4,'Z')
def Rx(a): return Matrix.Rotation(math.radians(a),4,'X')
def Ry(a): return Matrix.Rotation(math.radians(a),4,'Y')
def move(objs,P):
    for o in objs: o.matrix_world=P@o.matrix_world
    return objs
def plain(name,col,rough=.5,metal=0): M[name]=mat(name,col,rough,metal)
for n_,c_,r_,m_ in (('smalto_blu',(.03,.16,.62),.14,0),('smalto_arancio',(.90,.27,.02),.14,0),('caffe',(.030,.014,.007),.08,0),('petalo',(.90,.90,.86),.7,0),('bottone',(.90,.55,.03),.8,0),('gambo',(.13,.27,.05),.7,0),
    ('sega_arancio',(.83,.22,.02),.35,0),('sega_nero',(.022,.022,.024),.5,0),('sega_barra',(.52,.53,.55),.34,1),('sega_catena',(.17,.17,.18),.42,1),('ghisa',(.05,.045,.042),.6,0),('fuliggine',(.035,.030,.027),.95,0),
    ('noce',(.17,.085,.04),.5,0),('faggio',(.62,.42,.21),.5,0),('piuma',(.03,.12,.42),.7,0),('punta',(.45,.46,.48),.3,1),('grafite',(.10,.10,.115),.6,0)): plain(n_,c_,r_,m_)
# ------------------------------------------------ painted materials: a grain over the thing's own uv, in metres
def dip(name,stops,scale=(1,1,1),detail=6,wave=None,where='uv',emit=0.0,noise=1.0):
    m=mat(name,(.5,.5,.5),.8); nt=m.node_tree; b=next(n for n in nt.nodes if n.type=='BSDF_PRINCIPLED'); L_=nt.links.new
    if where=='uv': c=nt.nodes.new('ShaderNodeUVMap'); c.uv_map='UVMap'; c=c.outputs[0]
    else: c=nt.nodes.new('ShaderNodeNewGeometry').outputs['Position']
    mp=nt.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=scale; L_(c,mp.inputs[0])
    if wave:
        t=nt.nodes.new('ShaderNodeTexWave'); t.wave_type=wave[0]; t.inputs['Scale'].default_value=wave[1]; t.inputs['Distortion'].default_value=wave[2]; t.inputs['Detail'].default_value=3; t.inputs['Detail Scale'].default_value=wave[3]
        if wave[0]=='RINGS': t.rings_direction='SPHERICAL'
        else: t.bands_direction='DIAGONAL'
    else: t=nt.nodes.new('ShaderNodeTexNoise'); t.inputs['Scale'].default_value=noise; t.inputs['Detail'].default_value=detail; t.inputs['Roughness'].default_value=.62
    L_(mp.outputs[0],t.inputs['Vector']); r=nt.nodes.new('ShaderNodeValToRGB'); e=r.color_ramp.elements
    while len(e)<len(stops): e.new(.5)
    for q,(p,k) in zip(e,stops): q.position=p; q.color=(*k,1)
    L_(t.outputs['Fac' if 'Fac' in t.outputs else 0],r.inputs[0]); L_(r.outputs[0],b.inputs['Base Color'])
    if emit: L_(r.outputs[0],b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=emit
    M[name]=m
dip('dip_spacco',((.30,(.42,.25,.11)),(.50,(.66,.45,.23)),(.72,(.78,.58,.34))),(5,90,1),6,noise=1.4)
dip('dip_testa',((.0,(.52,.34,.17)),(.45,(.66,.47,.26)),(1,(.74,.56,.33))),wave=('RINGS',44,3.4,2.2))
dip('dip_corda',((.0,(.20,.13,.065)),(.35,(.46,.34,.19)),(1,(.62,.49,.30))),(30,1,1),wave=('BANDS',1.1,.5,8))
dip('dip_terra',((.32,(.035,.021,.012)),(.55,(.10,.062,.035)),(.78,(.19,.125,.075))),where='pos',noise=55)
dip('dip_pietra',((.30,(.20,.195,.185)),(.52,(.36,.35,.33)),(.74,(.50,.49,.46))),where='pos',noise=70)
dip('dip_brace',((.40,(.013,.010,.009)),(.49,(.22,.018,.003)),(.58,(.95,.16,.012)),(.72,(1,.46,.07))),where='pos',noise=48,emit=4.0)
def bark():
    m=mat('dip_corteccia',(.2,.15,.1),.9); nt=m.node_tree; b=next(n for n in nt.nodes if n.type=='BSDF_PRINCIPLED'); u=nt.nodes.new('ShaderNodeUVMap'); u.uv_map='UVMap'
    mp=nt.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(2.4,2.4,1); mp.inputs['Rotation'].default_value=(0,0,math.pi/2); t=nt.nodes.new('ShaderNodeTexImage'); t.image=img(S+'t/bark_brown_02/col.jpg')
    nt.links.new(u.outputs[0],mp.inputs[0]); nt.links.new(mp.outputs[0],t.inputs[0]); nt.links.new(t.outputs[0],b.inputs['Base Color']); M['dip_corteccia']=m
bark()
m_=mat('cristallo',(.10,.60,.95),.05); b_=next(n for n in m_.node_tree.nodes if n.type=='BSDF_PRINCIPLED'); b_.inputs['Alpha'].default_value=.55; M['cristallo']=m_
# ------------------------------------------------ shapes
def mesh(name,vs,fs,m,g,uv=None,smooth=True):
    me=bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in vs],[],fs)
    if uv: 
        l=me.uv_layers.new(name='UVMap')
        for p in me.polygons:
            for k,li in enumerate(p.loop_indices): l.data[li].uv=uv[p.index][k]
    for p in me.polygons: p.use_smooth=smooth
    return add(name,me,m,g=g)
def tube_(name,pts,r,m,g,n=8,ends=True):                  # a round thing along a line; `r` a number, or one a point
    P=[Vector(p) for p in pts]; k=len(P); R_=r if isinstance(r,(list,tuple)) else [r]*k; vs=[]; fs=[]; uv=[]; s=0; ss=[]
    d=(P[1]-P[0]).normalized(); a=d.orthogonal().normalized()
    for i in range(k):
        t=(P[min(i+1,k-1)]-P[max(i-1,0)]).normalized(); a=(a-t*a.dot(t)).normalized(); b=t.cross(a)
        if i: s+=(P[i]-P[i-1]).length
        ss.append(s)
        for j in range(n): q=2*math.pi*j/n; vs.append(P[i]+(a*math.cos(q)+b*math.sin(q))*R_[i])
    c=2*math.pi*max(R_)
    for i in range(k-1):
        for j in range(n): fs.append((i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j)); uv.append([(ss[i],j/n*c),(ss[i],(j+1)/n*c),(ss[i+1],(j+1)/n*c),(ss[i+1],j/n*c)])
    if ends:
        for f in (list(range(n))[::-1],[(k-1)*n+j for j in range(n)]): fs.append(f); uv.append([(0,0)]*n)
    return mesh(name,vs,fs,m,g,uv)
def turned(name,prof,m,g,n=36):                           # a profile (r,z), from the bottom outside round to the bottom inside
    vs=[]; fs=[]
    for r,z in prof:
        for j in range(n): q=2*math.pi*j/n; vs.append((r*math.cos(q),r*math.sin(q),z))
    for i in range(len(prof)-1):
        for j in range(n): fs.append((i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j))
    o=mesh(name,vs,fs,m,g); bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-5); bm.to_mesh(o.data); bm.free(); return o
def lump(name,r,m,g,at,flat=(1,1,1),sub=1,rough_=.25):    # an uneven crumb
    bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=sub,radius=r)
    for v in bm.verts: v.co*=1+ro.uniform(-rough_,rough_); v.co=Vector((v.co.x*flat[0],v.co.y*flat[1],v.co.z*flat[2]))
    bm.transform(T(*at)@Matrix.Rotation(ro.uniform(0,6.28),4,Vector((ro.uniform(-1,1),ro.uniform(-1,1),1)).normalized()) if flat==(1,1,1) else T(*at)); me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); return add(name,me,m,g=g)
def curve(pts,k=8):                                       # through all of them, round
    P=[Vector(p) for p in pts]; P=[P[0]*2-P[1]]+P+[P[-1]*2-P[-2]]; out=[]
    for i in range(1,len(P)-2):
        for j in range(k):
            t=j/k; a,b,c,d=P[i-1:i+3]; out.append(.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return out+[P[-2]]
# ------------------------------------------------ the low table: the red and the blue, a flower between them, a cup at each end
def tint_pieces(o):
    for m in o.data.materials:
        k='scacchi_rossi' if 'black' in m.name else 'scacchi_blu' if 'white' in m.name else None
        for n in m.node_tree.nodes:
            if k and n.type=='TEX_IMAGE' and n.image and 'diff' in n.image.name: n.image=img(S+f'c/{k}.png')
TX,TY=2.70,3.85; TZ=down(TX,TY,1.0); CP=T(TX,TY,TZ)@Rz(94)@Matrix.Scale(.86,4)
CH=bring('chess_set','shelf',0,0,0); move(CH,CP); SQ=.0578
MOVES={'pawn_white_04':(4,5),'pawn_white_05':(3,5),'pawn_white_07':(1,4),'pawn_white_01':(7,4),'pawn_black_04':(3,2),'pawn_black_06':(5,2),'pawn_black_08':(7,3),'pawn_black_02':(1,3),'knight_white_01':(5,5),'knight_black_01':(2,2),
    'bishop_white_01':(3,6.0),'bishop_black_02':(4,1),'knight_white_02':(2,5),'pawn_black_05':'off','pawn_black_03':'off','pawn_white_03':'off','queen_black':(5,1),'pawn_white_06':(2,6),'king_white':(6,7),'rook_white_01':(5,7)}
off=0
for o in CH:
    tint_pieces(o); k=next((k for k in MOVES if k in o.name),None)
    if k is None: continue
    lo,hi=[Vector(v) for v in ground([o])]; c=CP.inverted()@((lo+hi)/2); to_=MOVES[k]
    if to_=='off': q=Vector(((-.33,.335,.37)[off],(-.10,.06,.155)[off],0)); off+=1; dz=-.017
    else: q=Vector(((to_[0]-3.5)*SQ,(to_[1]-3.5)*SQ,0)); dz=0
    o.matrix_world=CP@T(q.x-c.x,q.y-c.y,dz)@CP.inverted()@o.matrix_world
def cup(m,x,y,rot,level):
    o=[turned('tazza',[(.0,.0025),(.024,.0025),(.026,0),(.030,.002),(.0335,.012),(.0365,.035),(.0385,.066),(.0395,.084),(.0388,.0862),(.0375,.0855),(.0362,.078),(.0345,.045),(.0315,.017),(.026,.0085),(0,.0075)],m,'cose')]
    o.append(tube_('manico',curve([(.0360,0,.072),(.052,0,.0735),(.0645,0,.060),(.0635,0,.040),(.050,0,.0245),(.0345,0,.021)],5),[.0042]*26,m,'cose',10,False)); o.append(turned('caffe_dentro',[(0.0,level),(.0345+(level-.045)*.05,level)][::-1],'caffe','cose',36)); return move(o,T(x,y,TZ)@Rz(rot))
cup('smalto_blu',TX-.405,TY+.035,205,.047); cup('smalto_arancio',TX+.41,TY-.06,-20,.066)
def daisy():
    st=curve([(-.092,-.012,.0022),(-.05,.006,.0024),(0,-.001,.0026),(.045,.004,.006)],6); o=[tube_('gambo',st,.0011,'gambo','cose',6)]
    o.append(lump('bottone',.0072,'bottone','cose',(0,0,.0012),(1,1,.55),2,.05)); vs=[];fs=[]
    for i in range(17):
        a=2*math.pi*i/17+ro.uniform(-.06,.06); l=.0185+ro.uniform(-.0015,.0015); up=ro.uniform(-.0005,.003)+(.0005 if i%2 else 0); c=Vector((math.cos(a),math.sin(a),0)); s=Vector((-math.sin(a),math.cos(a),0)); b=len(vs)
        for r,w,z in ((.0055,.0012,.001),(.0105,.0027,.0022+up*.4),(.0155,.0028,.0022+up*.8),(l,.0010,.0014+up)): vs+=[c*r-s*w+Vector((0,0,z)),c*r+s*w+Vector((0,0,z))]
        for k in range(3): fs+=[(b+2*k,b+2*k+1,b+2*k+3,b+2*k+2),(b+2*k+2,b+2*k+3,b+2*k+1,b+2*k)]
    o.append(mesh('petali',vs,fs,'petalo','cose')); move(o[1:],T(.047,.0045,.0068)@Ry(17)@Rx(-8)@Rz(20)); return o
move(daisy(),CP@T(.030,.002,.0172)@Rz(-7)@Matrix.Scale(1.62,4))
# ------------------------------------------------ the stove: its two leaves open on the embers
SP=T(.74,5.40,0)@Rz(40)@Matrix.Scale(.86,4)
def open_stove():
    o=next(o for o in bpy.data.objects if o.type=='MESH' and o.get('da')=='scandinavian_masonry_heater'); me=o.data; X0,X1,XM,Z0,Z1=-.137,.137,-.006,.427,.738
    bm=bmesh.new(); bm.from_mesh(me); bm.transform(SP.inverted()@o.matrix_world)
    for co,no in (((X0,0,0),(1,0,0)),((X1,0,0),(1,0,0)),((XM,0,0),(1,0,0)),((0,0,Z0),(0,0,1)),((0,0,Z1),(0,0,1))):
        fs=[f for f in bm.faces if all(v.co.y<-.30 for v in f.verts) and min(v.co.z for v in f.verts)<.95 and max(v.co.z for v in f.verts)>.3]
        bmesh.ops.bisect_plane(bm,geom=fs+list({e for f in fs for e in f.edges})+list({v for f in fs for v in f.verts}),plane_co=co,plane_no=no,dist=1e-5)
    inn=lambda f: (lambda c: X0<c.x<X1 and Z0<c.z<Z1 and c.y<-.30)(f.calc_center_median()); hole=[f for f in bm.faces if inn(f)]
    leaves=[]
    for side in (-1,1):
        b2=bm.copy(); kill=[f for f in b2.faces if not(inn(f) and (f.calc_center_median().x-XM)*side>0 and min(v.co.xy.length for v in f.verts)>.4275)]; bmesh.ops.delete(b2,geom=kill,context='FACES'); m2=bpy.data.meshes.new('sportello'); b2.to_mesh(m2); print('SPORTELLO',side,len(b2.faces)); b2.free()
        for m in me.materials: m2.materials.append(m)
        p=add('sportello',m2,None,g='west'); xs=(X0,XM) if side<0 else (XM,X1); vs=[]; n=6      # its back, bent as the stove is
        for r in (.4215,.4285):
            for z in (Z0+.004,Z1-.004):
                for i in range(n+1): x=xs[0]+(xs[1]-xs[0])*i/n; vs.append((x,-math.sqrt(r*r-x*x),z))
        q=n+1; fs=[]
        for i in range(n): fs+=[(i,i+1,q+i+1,q+i)[::-1],(2*q+i,2*q+i+1,3*q+i+1,3*q+i),(i,i+1,2*q+i+1,2*q+i),(q+i,q+i+1,3*q+i+1,3*q+i)[::-1]]
        fs+=[(0,q,3*q,2*q),(n,q+n,3*q+n,2*q+n)[::-1]]; pl=mesh('retro',vs,fs,'ghisa','west',smooth=False)
        hx=X0 if side<0 else X1; H_=T(hx,-.412,0)@Rz(-122 if side<0 else 104)@T(-hx,.412,0); move([p,pl],SP@H_)
    bmesh.ops.delete(bm,geom=hole,context='FACES'); bm.to_mesh(me); bm.free(); o.matrix_world=SP.copy()
    b=[]; ys=lambda x: -math.sqrt(.4215**2-x*x); Q=[(X0,ys(X0)),(X1,ys(X1)),(.11,-.13),(-.11,-.13)]; lo,hi=Z0,Z1; v=[(x,y,z) for z in (lo,hi) for x,y in Q]       # the hearth, seen from inside
    b.append(mesh('focolare',v,[(0,1,2,3),(7,6,5,4),(1,5,6,2),(2,6,7,3),(3,7,4,0)],'fuliggine','west',smooth=False))
    for i in range(9): x=X0+.012+i*(X1-X0-.024)/8; b.append(box(x-.004,-.398,Z0,x+.004,-.390,Z0+.050,'ghisa','west'))
    b.append(box(X0+.006,-.401,Z0+.046,X1-.006,-.388,Z0+.054,'ghisa','west',.001)); move(b,SP)
    e=[]
    for i in range(120):
        r=ro.uniform(.010,.021); y=ro.uniform(-.375,-.15); x=ro.uniform(-.112,.112)*(1-(y+.375)*.5); e.append(lump('brace',r,'dip_brace','cose',(x,y,Z0+.012+ro.uniform(0,.034)*(1-abs(x)/.16)),rough_=.3))
    for a,b_,r in (((-.085,-.33,.492),(.075,-.20,.520),.021),((.088,-.335,.490),(-.055,-.19,.535),.019),((-.03,-.36,.505),(.02,-.17,.555),.017)):
        A,B_=Vector(a),Vector(b_); e.append(tube_('tizzone',[A.lerp(B_,k/9)+Vector((ro.uniform(-.002,.002),)*3) for k in range(10)],[r*ro.uniform(.86,1.1) for k in range(10)],'dip_brace','cose',9))
    move(e,SP)
open_stove()
# ------------------------------------------------ the firewood, against the wall, and the chainsaw
def log(R_,Ln,a0,a1,seed):                                # along y; what is round from a0 to a1 has its bark, the rest is split
    n=max(6,int((a1-a0)/20)); k=5; q=random.Random(seed); full=a1-a0>=359; ang=[math.radians(a0+(a1-a0)*i/n) for i in range(n+(0 if full else 1))]; wob=[1+q.uniform(-.045,.045) for _ in ang]; vs=[]; fs=[]; uv=[]; mi=[]; c=len(ang)
    mid=math.radians((a0+a1)/2+180); core=None if full else Vector((math.cos(mid),0,math.sin(mid)))*R_*(-math.cos(math.radians((a1-a0)/2)) if a1-a0>180 else 0)
    ring=c+(0 if full else 1)
    for j in range(k+1):
        y=-Ln/2+Ln*j/k; b=1+q.uniform(-.02,.02)
        for i in range(c): vs.append((R_*b*wob[i]*math.cos(ang[i]),y,R_*b*wob[i]*math.sin(ang[i])))
        if not full: vs.append((core.x+q.uniform(-.002,.002),y,core.z+q.uniform(-.002,.002)))
    for j in range(k):
        for i in range(ring):
            i2=(i+1)%ring; y0,y1=Ln*j/k,Ln*(j+1)/k; bk=i<c-1 or full; fs.append((j*ring+i,(j+1)*ring+i,(j+1)*ring+i2,j*ring+i2)); s0,s1=(R_*ang[i],R_*(ang[i]+math.radians((a1-a0)/n))) if bk else (i*R_,i*R_+R_); o_=seed*.37
            uv.append([(y0+o_,s0),(y1+o_,s0),(y1+o_,s1),(y0+o_,s1)]); mi.append(0 if bk else 1)
    for f in (list(range(ring)),[k*ring+i for i in range(ring)][::-1]): fs.append(f); uv.append([(vs[i][0]+seed*.0007,vs[i][2]) for i in f]); mi.append(2)
    o=mesh('ceppo',vs,fs,'dip_corteccia','cose',uv); o.data.materials.append(M['dip_spacco']); o.data.materials.append(M['dip_testa'])
    for p,i in zip(o.data.polygons,mi): p.material_index=i; p.use_smooth=i==0
    return o
def slide(objs,to_,under,most):                           # along `to_` until something of theirs touches one of `under`, or as far as `most`
    bpy.context.view_layer.update(); d=Vector(to_); tri=lambda q: ([q.matrix_world@v.co for v in q.data.vertices],[tuple(p.vertices) for p in q.data.polygons])
    A_=[tri(o) for o in objs]; U_=[tri(q) for q in under]
    for X,Y,e in ((A_,U_,d),(U_,A_,-d)):
        pts=[v for vs,_ in X for v in vs]
        for t in [BVHTree.FromPolygons(*y) for y in Y]:
            for v in pts:
                h=t.ray_cast(v,e)
                if h[0] is not None: most=min(most,h[3])
    move(objs,Matrix.Translation(d*most)); return most
def drop(o,under): slide([o],(0,0,-1),under,low([o])); return o    # down until it lies on the floor or on what is under it
RR=.049; sd=0; PILE=[]
for row,(cnt,x0) in enumerate(((5,1.168),(4,1.217),(3,1.266),(2,1.315))):
    for i in range(cnt):
        sd+=1; top=(row,i) in ((3,0),(3,1),(2,2),(1,3)); a=ro.choice(((0,360),(0,360),(-35,215),(150,395))) if not top else ro.choice(((180,360),(200,345),(0,360)))
        z=RR+row*RR*1.732; o=log(RR*ro.uniform(.95,1.0),ro.uniform(.30,.335),*a,sd); move([o],T(x0+i*RR*2,5.80+ro.uniform(-.014,.014),z)@Rz(ro.uniform(-1.5,1.5))); PILE.append(drop(o,PILE))
for i in range(16): lump('scheggia',ro.uniform(.003,.007),'dip_testa','cose',(ro.uniform(1.15,1.62),ro.uniform(5.42,5.62),.002),(ro.uniform(1,2.4),ro.uniform(.6,1.4),.35))
def chainsaw():                                           # the bar towards +x, what is held above
    o=[]; g='cose'; A_,N_,B_,C_='sega_arancio','sega_nero','sega_barra','sega_catena'; bx=lambda *a,b=.004: o.append(box(*a,g,b))
    bx(-.105,-.045,.012,.115,.045,.105,A_,b=.012); bx(-.085,-.040,.095,.060,.040,.135,N_,b=.012); bx(-.045,-.046,.028,.108,-.060,.092,A_,b=.006); bx(-.055,.044,.022,.045,.062,.100,N_,b=.008)
    for i in range(6): bx(-.044+i*.014,.0615,.034,-.038+i*.014,.0640,.088,C_,b=.0008)
    bx(-.095,-.047,.050,-.060,-.044,.066,N_,b=.001); o.append(cyl(-.075,.045,.030,.040,.013,N_,g,18,axis='Y')); o.append(cyl(.075,.048,.045,.058,.013,N_,g,18,axis='Y'))
    for x in (.020,.070): o.append(cyl(x,-.058,.055,.062,.0065,B_,g,6,axis='Y'))
    # the rear handle, a loop with its trigger; the front one, over the body; the guard for the hand
    o.append(tube_('manico',curve([(-.095,0,.100),(-.135,0,.108),(-.185,0,.092),(-.205,0,.055),(-.190,0,.022),(-.140,0,.012),(-.095,0,.020)],6),.0125,N_,g,10)); bx(-.150,-.006,.078,-.128,.006,.094,A_,b=.002)
    o.append(tube_('arco',curve([(.040,-.052,.040),(.040,-.066,.085),(.036,-.060,.150),(.030,-.030,.176),(.028,.020,.178),(.032,.058,.158),(.040,.070,.105),(.044,.058,.040)],6),.0095,N_,g,10))
    bx(.090,-.052,.128,.098,.052,.182,N_,b=.004); bx(.082,-.050,.095,.096,-.034,.140,N_,b=.003); bx(.082,.034,.095,.096,.050,.140,N_,b=.003)
    bx(.112,-.040,.030,.124,-.006,.088,C_,b=.001)
    for i in range(4): bx(.114,-.040,.030+i*.016,.133,-.036,.036+i*.016,C_,b=.0006)
    # the bar, round at its end, and the chain about it
    Lb,Rb,y0=.355,.031,-.020; n=14; out=[(.108,-Rb),(.108+Lb,-Rb*.94)]+[(.108+Lb+Rb*.94*math.sin(math.pi*i/n),-Rb*.94*math.cos(math.pi*i/n)) for i in range(1,n)]+[(.108+Lb,Rb*.94),(.108,Rb)]; k=len(out); zc=.060
    vs=[(x,y0-.0022,zc+z) for x,z in out]+[(x,y0+.0022,zc+z) for x,z in out]; o.append(mesh('barra',vs,[list(range(k)),list(range(k,2*k))[::-1]]+[(i,k+i,k+(i+1)%k,(i+1)%k) for i in range(k)],B_,g,smooth=False))
    P=[Vector((x,0,z)) for x,z in out]; seg=[(P[i],P[i+1]) for i in range(k-1)]; tot=sum((b-a).length for a,b in seg); m=62
    for i in range(m):
        d=tot*(i+.5)/m
        for a,b in seg:
            l=(b-a).length
            if d<=l: break
            d-=l
        p=a.lerp(b,d/l); t=(b-a).normalized(); nn=Vector((t.z,0,-t.x)); X=Matrix(((t.x,0,nn.x,p.x),(0,1,0,y0),(t.z,0,nn.z,zc+p.z),(0,0,0,1))); s=(tot/m)*.46; q=[box(-s,-.0036,-.002,s,.0036,.0048,C_,g)]
        if i%2: q.append(box(-s*.6,-.0052 if i%4==1 else .0008,.0040,s*.7,-.0008 if i%4==1 else .0052,.0098,B_,g))
        o+=move(q,X)
    return o
SAW=chainsaw(); bpy.context.view_layer.update(); LEAN=35; Q_=T(1.292,5.312,0)@Rz(90)@Ry(-LEAN); move(SAW,Q_); move(SAW,T(0,0,-low(SAW))); print('SEGA scivola di %.3f'%slide(SAW,(0,1,0),PILE,.12),flush=True)
# ------------------------------------------------ the desk: the recorder, and the drawing in the notebook
z_=down(1.285,.80,1.2); bring('cassette_player','desk',0,0,0); CS=[o for o in bpy.data.objects if o.get('da')=='cassette_player']; move(CS,T(1.285,.78,z_)@Rz(192)@Rx(-90))
NB=next(o for o in bpy.data.objects if o.get('da')=='binder_notebook'); NP=T(1.62,.72,0)@Rz(170)
def stroke(a,b,w=.00042):                                 # a pencil line on the page, over whatever the page does
    A,B_=Vector((*a,0)),Vector((*b,0)); d=(B_-A).normalized(); s=Vector((-d.y,d.x,0)); A=A-d*ro.uniform(0,.0016); B_=B_+d*ro.uniform(0,.0016); bow=ro.uniform(-.0004,.0004); vs=[];k=7
    for i in range(k+1):
        t=i/k; p=A.lerp(B_,t)+s*(bow*math.sin(math.pi*t)+ro.uniform(-.00006,.00006))
        for e in (-1,1): q=NP@(p+s*e*w*(.5+.18*math.sin(t*9+bow*9000))); vs.append((q.x,q.y,down(q.x,q.y,1.0)+.0005))
    return vs,[(2*i,2*i+2,2*i+3,2*i+1) for i in range(k)]
def drawing():
    cx,cy=.074,.012; L_=[]
    def cube(x,y,s,o_): 
        f=[(x-s,y-s),(x+s,y-s),(x+s,y+s),(x-s,y+s)]; b=[(p+o_[0],q+o_[1]) for p,q in f]
        for i in range(4): L_.extend([(f[i],f[(i+1)%4]),(b[i],b[(i+1)%4]),(f[i],b[i])])
        return f,b
    f,b=cube(cx-.009,cy-.007,.029,(.018,.014)); f2,b2=cube(cx-.0035,cy-.0027,.0112,(.007,.0054))
    L_.append(((cx-.030,-.062),(cx+.030,-.0615))); jobs=[]      # where a name would go, and there is none
    for a,b_ in L_:
        for _ in range(2): j=lambda p:(p[0]+ro.uniform(-.0005,.0005),p[1]+ro.uniform(-.0005,.0005)); jobs.append(stroke(j(a),j(b_)))
    vs=[];fs=[]
    for v,f_ in jobs: fs+=[tuple(i+len(vs) for i in q) for q in f_]; vs+=v
    o=mesh('disegno',vs,fs,'grafite','cose',smooth=False); up=sum(p.normal.z for p in o.data.polygons)
    if up<0: o.data.flip_normals()
drawing()
# ------------------------------------------------ the cabinet: the ship, the watch, the gamepad on the floor before the television
def ship():
    s=.0225; x,y=.30,4.33; z=down(x,y,1.5); P=T(x,y,z+.0135+2.0*s)@Rz(-94)@Matrix.Scale(s,4); o=move(bring('dutch_ship_medium','nave',0,0,0),P); bpy.context.view_layer.update()
    for q in o:
        if 'rigging' not in q.name: continue
        bm=bmesh.new(); bm.from_mesh(q.data); bm.transform(P.inverted()@q.matrix_world); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-4); seen=set(); kill=[]; thick=[]
        for v in bm.verts:                                # at this size the thin ropes are less than a hair: the short ones go, the long ones are made thicker
            if v in seen: continue
            st=[v]; seen.add(v); c=[]
            while st:
                a=st.pop(); c.append(a)
                for e in a.link_edges:
                    b=e.other_vert(a)
                    if b not in seen: seen.add(b); st.append(b)
            fs={f for a in c for f in a.link_faces}; d=[max(a.co[i] for a in c)-min(a.co[i] for a in c) for i in range(3)]; ln=math.sqrt(sum(k*k for k in d)); ar=sum(f.calc_area() for f in fs)/max(ln,.01)
            if ar<.13: (thick if ln>4.2 else kill).append(c)
        for c in thick:
            for a in c: a.co+=a.normal*.028
        bmesh.ops.delete(bm,geom=[a for c in kill for a in c],context='VERTS'); print('NAVE',len(kill),'via',len(thick),'ingrossate',len(bm.faces)); bm.to_mesh(q.data); bm.free(); q.matrix_world=P.copy()
    b=[box(-.13,-.030,0,.15,.030,.010,'noce','nave',.003)]
    for a in (-.075,.095):
        for e in (-1,1): b.append(box(a-.0045,-.0035,0,a+.0045,.0035,.058,'noce','nave',.0015)); b[-1].matrix_world=T(0,e*.006,.007)@Rx(e*-38)@b[-1].matrix_world
    move(b,T(x,y,z)@Rz(-94))
ship()
w_=bring('pocket_watch','nave',0,0,0); move(w_,T(.475,3.19,down(.475,3.19,1.0)+.0102)@Rz(112)@Matrix.Scale(1.25,4)@Rx(-90))
bring('gamepad','nave',1.02,3.66,.001,118)
# ------------------------------------------------ the shelves: the manta, the crystal and the crossbow that guards it, the torch
bring('bronze_ray_statue','shelf',4.335,Y-.045,down(4.335,Y-.05,1.9),14,.46)
def crystal():
    x,y=5.665,Y+.045; z=down(x,y,1.5); o=[box(-.046,-.046,0,.046,.046,.014,'dip_pietra','cose',.003),box(-.036,-.036,.013,.036,.036,.046,'dip_pietra','cose',.004),box(-.043,-.043,.045,.043,.043,.056,'dip_pietra','cose',.003)]
    def gem(r,h,at,tilt,rot,n=6):
        q=random.Random(int(h*1e4)); rs=[1+q.uniform(-.10,.10) for _ in range(n)]; vs=[(0,0,0)]
        for zz,k in ((.16*h,.86),(.70*h,1.0)): vs+=[(r*k*rs[i]*math.cos(2*math.pi*i/n),r*k*rs[i]*math.sin(2*math.pi*i/n),zz*(1+.05*(rs[i]-1)*10)) for i in range(n)]
        vs.append((r*.08,-r*.05,h)); fs=[(0,1+(i+1)%n,1+i) for i in range(n)]+[(1+i,1+(i+1)%n,1+n+(i+1)%n,1+n+i) for i in range(n)]+[(1+n+i,1+n+(i+1)%n,2*n+1) for i in range(n)]
        g=mesh('cristallo',vs,fs,'cristallo','cose',smooth=False); g.matrix_world=T(*at)@Rz(rot)@Ry(tilt); return g
    o+=[gem(.0225,.132,(0,0,.052),3,10),gem(.0125,.066,(.019,-.008,.053),24,-20),gem(.0105,.050,(-.017,-.011,.053),26,205)]; return move(o,T(x,y,z)@Rz(8))
crystal()
def crossbow():                                           # the defence's, as a model one keeps on a shelf: it points at the room
    o=[]; g='cose'; b=lambda *a,m='noce',v=.0012: o.append(box(*a,m,g,v)); W_=.030
    for sx in (-1,1):
        for sy in (-1,1): b(sx*W_-.0045,sy*W_-.0045,0,sx*W_+.0045,sy*W_+.0045,.028)
        b(sx*W_-.0025,-W_,.003,sx*W_+.0025,W_,.009); b(sx*W_-.0025,-W_,.018,sx*W_+.0025,W_,.024); b(-W_,sx*W_-.0025,.003,W_,sx*W_+.0025,.009); b(-W_,sx*W_-.0025,.018,W_,sx*W_+.0025,.024)
    b(-.027,-.027,.001,.027,.027,.021,m='dip_pietra'); o.append(cyl(0,0,.021,.032,.021,'ghisa',g,20,.018)); o.append(cyl(0,0,.031,.054,.0065,'noce',g,12,.0055)); up=[]
    b2=lambda *a,m='noce',v=.001: up.append(box(*a,m,g,v)); b2(-.0065,-.062,.054,.0065,.052,.064,m='faggio'); b2(-.0085,-.050,.052,.0085,-.036,.0665); b2(-.0085,.018,.052,.0085,.030,.0665); b2(-.0022,-.060,.0636,.0022,.018,.0648,m='ghisa',v=.0002)
    tips=[Vector((e*.062,-.018,.0655)) for e in (-1,1)]
    up.append(tube_('arco',curve([tips[0],(-.045,-.036,.063),(-.020,-.0455,.0612),(0,-.047,.061),(.020,-.0455,.0612),(.045,-.036,.063),tips[1]],5),[.0016+.0022*math.sin(math.pi*i/30) for i in range(31)],'faggio',g,8))
    for t_ in tips: up.append(tube_('corda',[t_,t_.lerp(Vector((0,.018,.0668)),.5),(0,.018,.0668)],.00055,'petalo',g,5))
    up.append(tube_('dardo',[(0,.018,.0668),(0,-.030,.0668),(0,-.074,.0668)],.0013,'faggio',g,7)); up.append(tube_('punta',[(0,-.073,.0668),(0,-.076,.0668),(0,-.085,.0668)],[.0014,.0028,.0002],'punta',g,6))
    for a in (90,210,330): q=box(-.0003,.003,.0010,.0003,.016,.0060,'piuma',g); q.matrix_world=T(0,0,.0668)@Ry(a-90); up.append(q)
    move(up,T(0,0,.058)@Rx(5)@T(0,0,-.058)); o+=up; return o
cz=down(5.652,Y-.075,1.5); move(crossbow(),T(5.652,Y-.082,cz)@Rz(-13))
bring('small_plastic_torch','shelf',5.475,Y-.105,down(5.475,Y-.10,2.1)+.0285,-68,1.0)
# ------------------------------------------------ the hooks: the rope
def rope(hx,hz):
    n=7; k=44; pts=[]; y0=L-.052; top=hz+.010
    for i in range(n*k+1):
        t=2*math.pi*i/k; q=i/k; a=2.4*q; dv=(.0125*math.cos(a),.0125*math.sin(a)); h=.5+.5*math.cos(t); z=top-.012-.315*(1-h)-.006*math.sin(1.7*q)*(1-h); w=.078*math.sin(math.pi*min(1,(top-z)/.335))**.75*(.36+.64*min(1,max(0,(top-z-.05)/.15)))+.010
        pts.append((hx+(w+dv[0])*(1 if math.sin(t)>0 else -1)*abs(math.sin(t))**.55,y0+dv[1]*(.35+.65*(1-h)),z+dv[0]*.5*(1 if h>.5 else -1)))
    o=[tube_('corda',pts,.0052,'dip_corda','cose',7)]; m=5*22; wr=[]
    for i in range(m+1): t=2*math.pi*i/22; wr.append((hx+.0445*math.cos(t),y0+.0265*math.sin(t),top-.070-.0108*i/22))
    wr+=[(hx+.040,y0-.024,top-.130),(hx+.036,y0-.026,top-.19),(hx+.040,y0-.022,top-.262)]; o.append(tube_('corda',wr,.0052,'dip_corda','cose',7)); return o
rope(6.55,1.735)
# ------------------------------------------------ by the garden door: the spade, with the earth still on it
def spade():
    s=bring('rusted_spade_01','trim',0,0,0); e=[]
    for i in range(34): x=ro.uniform(-.064,.064); z=-.496+abs(ro.gauss(0,.052)); e.append(lump('terra',ro.uniform(.006,.014),'dip_terra','cose',(x,.0085,z),(1.4,.40,1.05),2,.13))
    P=T(3.36,.215,0)@Rx(9.5); move(s,P); move(e,P); bpy.context.view_layer.update(); lo=ground(s)[0][2]; move(s+e,T(0,0,-lo))
    for i in range(34): r=ro.uniform(.002,.0085); a=ro.uniform(0,6.28); d=abs(ro.gauss(0,.07)); lump('terra',r,'dip_terra','cose',(3.36+d*1.3*math.cos(a),.235+d*.8*math.sin(a)+.02,r*.4),(1,1,.7))
spade()
# ------------------------------------------------ the kitchen: the plant in its tin on the sill, the barrel
TI=(7.50,-.006); zt_=down(*TI,1.6); bring('can_rusted','kitchen',*TI,zt_,150); q_=bring('cheiridopsis_succulent','plants',0,0,0,only=['_d_LOD0']); move(q_,T(*TI,down(*TI,1.6)+.002)@Rz(35)@Matrix.Scale(.37,4)@T(-.1535,.194,0))
for o in q_:                                              # the stones it grew among stay out of the tin
    bm=bmesh.new(); bm.from_mesh(o.data); bm.transform(o.matrix_world); rim=ground([p for p in bpy.data.objects if p.get('da')=='can_rusted'])[1][2]
    bmesh.ops.delete(bm,geom=[v for v in bm.verts if math.hypot(v.co.x-TI[0],v.co.y-TI[1])>.049 and v.co.z<rim+.004],context='VERTS'); bm.to_mesh(o.data); bm.free(); o.matrix_world=Matrix()
bring('wine_barrel_01','kitchen',8.70,4.45,0,-78,.62)
bpy.context.view_layer.update()
