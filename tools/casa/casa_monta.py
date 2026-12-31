# casa_monta.py [GROUPS...]: geometry, colours and light -> games/casa/mods/casa (glTF, .bin, .jpg)
import numpy as np, json, os, sys, glob, io, math
from PIL import Image
from scipy import ndimage as nd
import oidn; from exr import read
S=os.environ.get('CASA',os.path.expanduser('~/.cache/cnp-casa'))+'/'; QUI=os.path.dirname(os.path.abspath(__file__))+'/'; REPO=os.path.dirname(os.path.dirname(QUI[:-1]))+'/'; OUT=os.environ.get('CASA_OUT',REPO+'games/casa/mods/casa')+'/'; os.makedirs(OUT,exist_ok=True); os.makedirs(S+'d',exist_ok=True)
EXP={'giorno':3.0,'sera':2.6}; LIM=1024*1024-2048; ONLY=sys.argv[1:]
info=json.load(open(S+'gruppi.json')); mats=json.load(open(S+'mats.json'))
code=lambda a: np.clip((np.log2(np.maximum(a,1e-9))+7)/10.5,0,1)
def jpg(name,a,q=92,sub=0):                               # under the size a media file may have
    im=a if isinstance(a,Image.Image) else Image.fromarray((np.clip(a,0,1)*255+.5).astype('uint8'))
    im=im.convert('RGB')
    while True:
        b=io.BytesIO(); im.save(b,'JPEG',quality=q,subsampling=sub,optimize=True)
        if len(b.getvalue())<LIM: break
        q-=3
        if q<74: im=im.resize((im.width*3//4,im.height*3//4),Image.LANCZOS); q=90
    open(OUT+name,'wb').write(b.getvalue()); return name
dev=oidn.NewDevice(); oidn.CommitDevice(dev)
def clean(a):
    a=np.ascontiguousarray(a,dtype='f4'); r=np.zeros_like(a); f=oidn.NewFilter(dev,'RTLightmap'); oidn.SetSharedFilterImage(f,'color',a,oidn.FORMAT_FLOAT3,a.shape[1],a.shape[0]); oidn.SetSharedFilterImage(f,'output',r,oidn.FORMAT_FLOAT3,a.shape[1],a.shape[0]); oidn.CommitFilter(f); oidn.ExecuteFilter(f); e=oidn.GetDeviceError(dev); oidn.ReleaseFilter(f)
    assert r.max()>0,e; return r
def fill(a,w):                                            # holes take a smooth colour from what is round them, the nearer the more
    lv=[(a*w[...,None],w)]
    while min(lv[-1][1].shape)>2:
        x,k=lv[-1]; f=lambda q: q.reshape(q.shape[0]//2,2,q.shape[1]//2,2,*q.shape[2:]).sum((1,3)); x,k=f(x),f(k); m=np.maximum(k,1); lv.append((x/m[...,None],k/m))
    x,k=lv[-1]; c=x/np.maximum(k,1e-6)[...,None]
    for x,k in lv[-2::-1]:
        u=np.repeat(np.repeat(c,2,0),2,1); u=(np.roll(u,1,0)+2*u+np.roll(u,-1,0))/4; u=(np.roll(u,1,1)+2*u+np.roll(u,-1,1))/4
        t=np.clip(k,0,1)[...,None]; c=x+u*(1-t)
    return c
def inside(g,n):                                          # the picture's points that are on a piece, its very edge left out
    from PIL import ImageDraw
    z=np.load(S+f'e/{g}.npz'); m=Image.new('L',(n,n)); d=ImageDraw.Draw(m)
    for t in z['luce'].reshape(-1,3,2): d.polygon([(x*n-.5,(1-y)*n-.5) for x,y in t],fill=1,outline=1)
    return nd.binary_erosion(np.asarray(m)>0)
def light(g,st):
    p=S+f'l/{g}_{st}.exr'; h=S+f'l/{g}_coperto.exr'
    if not os.path.exists(p): return None
    c=S+f'd/{g}_{st}.npy'
    if not os.path.exists(c) or os.path.getmtime(c)<os.path.getmtime(p) or (os.path.exists(h) and os.path.getmtime(c)<os.path.getmtime(h)):
        a=read(p).astype('f4'); a=np.where(a<=.04045,a/12.92,((a+.055)/1.055)**2.4).astype('f4')   # Blender saves a baked picture with the screen's curve, EXR too
        lum=a.sum(2); ok=lum>1e-6
        if os.path.exists(h):
            see=read(h)[...,0]
            if see.shape==ok.shape: ok&=(see>.10)|~inside(g,see.shape[0])   # outside the pieces the bake's own margin holds: filled in from all round, a piece took its neighbour's light at its edge
        q=np.log(np.maximum(a,1e-6)); smooth=np.exp(fill(q,ok.astype('f4')))
        # a grain far brighter than all round it is a stray ray, not light
        near=np.stack([nd.median_filter(smooth[...,i],5) for i in range(3)],-1); a=np.where(ok[...,None],np.minimum(a,near*4+.02),smooth); np.save(c,clean(a).astype('f2'))
    a=np.load(c).astype('f4')*2**EXP[st]
    if g in ('walls','ceil','floor'):                      # the cleaning mixes a piece's edge with its neighbour's: the edge again, from four points further in
        inn=inside(g,a.shape[0]); core=nd.binary_erosion(inn,iterations=4); lab,k=nd.label(inn); thin=~np.isin(lab,np.unique(lab[core])); core|=inn&thin
        far,at=nd.distance_transform_edt(~core,return_indices=True); near=far<14; a=np.where(near[...,None],a[at[0],at[1]],a)
    if g=='lamps' and st=='sera': a=a+GLOBE()
    if g=='cose': m=EMBERS(); a=a*(1-m)+m*(3.4 if st=='sera' else 4.2)
    rng=np.random.default_rng(5); x=code(a); x=x+(rng.random(x.shape[:2])[...,None]-.5)/255
    return jpg(f'luce_{g}_{st}.jpg',x,94,2)
def GLOBE():                                              # the lit globe gives light and does not only take it: more towards its bottom
    z=np.load(S+'e/lamps.npz'); names=z['names']; n=info['lamps']['size']; from PIL import ImageDraw
    m=Image.new('F',(n,n)); d=ImageDraw.Draw(m); co=z['co'].reshape(-1,3,3); uv=z['luce'].reshape(-1,3,2)
    for t,u,k in zip(co,uv,z['mat']):
        if 'glass' in names[k] or 'globe' in names[k]:
            h=t[:,2].mean(); d.polygon([(x*n,(1-y)*n) for x,y in u],fill=float(max(.0,2.6-1.5*max(0,(h-1.80)/.42))),outline=float(max(.0,2.6-1.5*max(0,(h-1.80)/.42))))
    return np.asarray(m)[...,None]*np.array([1.0,.80,.52])
def EMBERS():                                             # the stove's: they shine by themselves, whatever light falls on them
    z=np.load(S+'e/cose.npz'); names=z['names']; n=info['cose']['size']; from PIL import ImageDraw; m=Image.new('L',(n,n)); d=ImageDraw.Draw(m)
    for t,k in zip(z['luce'].reshape(-1,3,2),z['mat']):
        if names[k]=='dip_brace': d.polygon([(x*n,(1-y)*n) for x,y in t],fill=1,outline=1)
    return nd.binary_dilation(np.asarray(m)>0,iterations=2).astype('f4')[...,None]
def pic(p,n=None):
    im=Image.open(p); im=im.convert('RGB')
    if n and max(im.size)>n: im=im.resize((n,n),Image.LANCZOS)
    return im
def size_of(name,g):                                      # how big a material's pictures are, by what wears them
    if name in ('floor',): return 2048
    if name in ('wall','oak','linen','rug','tiles') or name.startswith(('sofa_02','mid_cent','modern_','round_','dining','metal_off','steel','Telev','scandi','electric_stove','potted','dutch_ship','wine_barrel')): return 1024
    return 512
done={}
def surface(name,m,g):                                    # -> base picture, grain picture, colour, rough, metal, alpha
    base=name.split('.')[0] if '.' in name else name
    n=size_of(name,g); col=m.get('col',[.5,.5,.5]); a=1.0
    if any(k in name for k in ('_glass','lens')) and 'ceiling' not in name: return dict(col=[.02,.02,.02],alpha=.06,rough=.04,metal=0)
    if name=='cristallo': return dict(col=[.10,.60,.95],alpha=.55,rough=.05,metal=0)
    if g in ('books','small') or name.startswith('dip_'):
        if g not in done: done[g]=jpg(f'c_{g}.jpg',pic(S+f'l/colore_{g}.png'),90,2)
        return dict(img=done[g],luce=True,col=[1,1,1],alpha=1,rough=.62 if g=='books' else .7 if g=='small' else .85,metal=0)
    if not m.get('img'): return dict(col=col,alpha=1,rough=max(.08,m.get('rough',.5)),metal=m.get('metal',0))
    key=(m['img'],m.get('rimg'))
    if key in done: return done[key]
    short=os.path.splitext(os.path.basename(m['img']))[0].replace('_diff','').replace('_2k','').replace('_1k','').lower()
    img=pic(m['img'],n); arm=None; rough,metal=m['rough'],m['metal']; r={}
    if m.get('rimg'):
        A=np.asarray(pic(m['rimg'],n//2 if name!='floor' else 1024),dtype='f4')/255; R=A[...,m['rch'] or 0]; Mt=A[...,2] if m.get('mimg') and 'arm' in m['mimg'] and m.get('mch')==2 else np.zeros_like(R)
        N=None
        if m.get('nor') and 'nor_gl' in m['nor']: N=pic(m['nor'],R.shape[0])
        elif name in ('floor','wall','oak','linen','rug','tiles'): N=pic(m['rimg'].replace('rough.jpg','nor.jpg'),R.shape[0])
        N=np.asarray(N,dtype='f4')/255 if N is not None else np.full(R.shape+(3,),.5,'f4')
        if name=='floor': R=np.clip(R*.62+.02,.12,1); N[...,:2]=.5+(N[...,:2]-.5)*.45       # waxed
        if name=='wall': R=np.clip(R,.86,1); N[...,:2]=.5+(N[...,:2]-.5)*.5
        B=np.where(Mt>.5,.5+.5*np.clip(R,0,1),.5*np.clip(R,0,1)*.98); r['grain']=jpg('g_'+short+'.jpg',np.stack([N[...,0],N[...,1],B],-1),90)
    r.update(img=jpg('c_'+short+'.jpg',img,90,2 if n>512 else 0),col=[1,1,1],alpha=1,rough=rough,metal=metal); done[key]=r; return r
BOX=(0,0,-6.0,9.0,2.75,0.0, 4.4,1.45,-3.1)
def room(st):
    p=S+f'l/stanza_{st}.exr'
    if not os.path.exists(p): return None
    return jpg(f'stanza_{st}.jpg',code(read(p)*2**EXP[st]),92)
def gltf(name,prims,lights,rooms):                        # prims: (pos,nrm,uv,luce,surface)
    buf=bytearray(); views=[]; acc=[]; mat=[]; pr=[]; images=[]; tex=[]; ix={}
    def image(uri,nm=None):
        if uri not in ix: ix[uri]=len(tex); images.append({'uri':uri,**({'name':nm} if nm else {})}); tex.append({'source':len(images)-1})
        return ix[uri]
    def put(a,tgt,typ,ct,mm=False,st=0):
        while len(buf)%4: buf.append(0)
        views.append({'buffer':0,'byteOffset':len(buf),'byteLength':a.nbytes,'target':tgt,**({'byteStride':st} if st else {})}); buf.extend(a.tobytes()); d={'bufferView':len(views)-1,'componentType':ct,'count':len(a),'type':typ}
        if mm: d['min']=a.min(0).tolist(); d['max']=a.max(0).tolist()
        acc.append(d); return len(acc)-1
    for p,n,u,l,s in prims:
        full=np.concatenate([p,n,u,l],1).astype('f4'); full=np.round(full,5); q,inv=np.unique(full,axis=0,return_inverse=True); q=q.astype('f4'); inv=inv.reshape(-1).astype('u2' if len(q)<65536 else 'u4')
        at={'POSITION':put(q[:,:3],34962,'VEC3',5126,True),'NORMAL':put(np.concatenate([np.round(np.clip(q[:,3:6],-1,1)*32767),np.zeros((len(q),1))],1).astype('<i2'),34962,'VEC3',5122,st=8),'TEXCOORD_0':put(q[:,6:8],34962,'VEC2',5126),'TEXCOORD_1':put(np.round(np.clip(q[:,8:10],0,1)*65535).astype('<u2'),34962,'VEC2',5123)}
        for a_ in ('NORMAL','TEXCOORD_1'): acc[at[a_]]['normalized']=True
        pbr={'baseColorFactor':[*map(float,s['col']),s['alpha']],'metallicFactor':float(s['metal']),'roughnessFactor':float(s['rough'])}
        if s.get('img'): pbr['baseColorTexture']={'index':image(s['img'])}
        k={'name':s.get('name','m'),'pbrMetallicRoughness':pbr,'doubleSided':bool(s.get('both',False))}
        if lights: k.update({'emissiveFactor':[1,1,1],'emissiveTexture':{'index':image(lights[0]),'texCoord':1}})
        if lights and lights[1]: k['occlusionTexture']={'index':image(lights[1]),'texCoord':1}
        if s.get('grain'): k['normalTexture']={'index':image(s['grain'])}
        if s['alpha']<1: k['alphaMode']='BLEND'
        mat.append(k); pr.append({'attributes':at,'indices':put(inv,34963,'SCALAR',5123 if inv.dtype==np.uint16 else 5125),'material':len(mat)-1})
    for r in rooms:
        if r: image(r,'room '+' '.join(f'{v:g}' for v in BOX))
    json.dump({'asset':{'version':'2.0','generator':'tools/casa'},'scene':0,'scenes':[{'nodes':[0]}],'nodes':[{'mesh':0,'name':name}],'meshes':[{'primitives':pr}],'materials':mat,'textures':tex,'images':images,'accessors':acc,'bufferViews':views,'buffers':[{'uri':name+'.bin','byteLength':len(buf)}]},open(OUT+name+'.gltf','w'),separators=(',',':'))
    open(OUT+name+'.bin','wb').write(buf); return len(buf)
to=lambda a: np.stack([a[:,0],a[:,2],-a[:,1]],-1)         # Blender's axes to the game's
rooms=[room('giorno'),room('sera')]; listed=[]
for g in info:
    if ONLY and g not in ONLY: continue
    z=np.load(S+f'e/{g}.npz'); names=[str(x) for x in z['names']]; lights=[light(g,'giorno'),light(g,'sera')]
    if not lights[0]: print('senza luce',g); continue
    by={}
    for k in np.unique(z['mat']):
        s=dict(surface(names[k],mats[names[k]],g)); s['name']='casa'; s['both']=g in ('cloth','plants')
        tri=np.where(z['mat']==k)[0]; ii=(tri[:,None]*3+np.arange(3)).reshape(-1); uv=z['luce'][ii] if s.get('luce') else z['uv'][ii]
        by.setdefault(json.dumps(s,sort_keys=True),[]).append((to(z['co'][ii]),to(z['nr'][ii]),np.stack([uv[:,0],1-uv[:,1]],-1),np.stack([z['luce'][ii][:,0],1-z['luce'][ii][:,1]],-1)))
    prims=[tuple(np.concatenate([q[i] for q in v]) for i in range(4))+(json.loads(k),) for k,v in by.items()]
    parts=[[]]; count=0
    for p in sorted(prims,key=lambda p:-len(p[0])):       # no more than 65535 corners a file
        a=0
        while a<len(p[0]):
            n=min(len(p[0])-a,3*4000); u=len(np.unique(np.round(np.concatenate([x[a:a+n] for x in p[:4]],1).astype('f4'),5),axis=0))
            if count+u*32+n*2>1000000: parts.append([]); count=0
            piece=tuple(x[a:a+n] for x in p[:4])+(p[4],)
            if parts[-1] and parts[-1][-1][4] is p[4]: q=parts[-1].pop(); piece=tuple(np.concatenate([q[k_],piece[k_]]) for k_ in range(4))+(p[4],)
            parts[-1].append(piece); count+=u*32+n*2; a+=n
    for i,p in enumerate(parts):
        nm=f'casa_{g}'+(f'_{i+1}' if len(parts)>1 else ''); b=gltf(nm,p,lights,rooms); listed.append(nm); print(nm,len(p),'materiali',sum(len(x[0]) for x in p)//3,'triangoli',b//1024,'KB',flush=True)
# ------------------------------------------------ the garden: the photographed field, laid on a ground and a wall of air
def hdr():                                                # radiance .hdr, by hand: rows of RLE
    c=S+'h/8k.npy'
    if os.path.exists(c): return np.load(c,mmap_mode='r')
    b=open(S+'h/meadow_2_8k.hdr','rb').read(); i=b.index(b'\n\n')+2; j=b.index(b'\n',i); h,w=int(b[i:j].split()[1]),int(b[i:j].split()[3]); d=np.frombuffer(b,np.uint8); q=j+1; o=np.zeros((h,4,w),np.uint8)
    for y in range(h):
        assert d[q]==2 and d[q+1]==2; q+=4
        for ch in range(4):
            x=0
            while x<w:
                n=int(d[q])
                if n>128: n-=128; o[y,ch,x:x+n]=d[q+1]; q+=2
                else: o[y,ch,x:x+n]=d[q+1:q+1+n]; q+=1+n
                x+=n
    e=o[:,3].astype('i4'); a=np.where(e[...,None]>0,np.moveaxis(o[:,:3],1,2)*np.exp2((e-136)[...,None].astype('f4')),0).astype('f4'); np.save(c,a); return a
if not ONLY or 'fuori' in ONLY:
    a=hdr(); hh,ww=a.shape[:2]; G=math.radians(81.6); C=np.array([4.5,.6,1.62]); prims={}
    AZ=(-88,88); EL=(-66,46); NX,NY=2,2; PX=22.0
    def look(az,el):                                      # az from south (-y) towards east (+x), radians -> the picture's u, v
        d=np.stack([np.sin(az)*np.cos(el),-np.cos(az)*np.cos(el),np.sin(el)],-1); x=d[...,0]*math.cos(G)-d[...,1]*math.sin(G); y=d[...,0]*math.sin(G)+d[...,1]*math.cos(G)
        return d,(np.arctan2(-y,x)/(2*math.pi)+.5)%1,np.arccos(np.clip(d[...,2],-1,1))/math.pi
    for i in range(NX):
        for j in range(NY):
            a0,a1=[math.radians(AZ[0]+(AZ[1]-AZ[0])*(i+k)/NX) for k in (0,1)]; e0,e1=[math.radians(EL[0]+(EL[1]-EL[0])*(j+k)/NY) for k in (0,1)]
            w=int(math.degrees(a1-a0)*PX); h=int(math.degrees(e1-e0)*PX); u=(np.arange(w)+.5)/w; v=(np.arange(h)+.5)/h; az,el=np.meshgrid(a0+(a1-a0)*u,e1+(e0-e1)*v); _,tu,tv=look(az,el)
            fx=tu*ww-.5; fy=tv*hh-.5; x0=np.floor(fx).astype(int); y0=np.floor(fy).astype(int); dx=(fx-x0)[...,None]; dy=(fy-y0)[...,None]; g_=lambda yy,xx: a[np.clip(yy,0,hh-1),xx%ww]
            t=(g_(y0,x0)*(1-dx)+g_(y0,x0+1)*dx)*(1-dy)+(g_(y0+1,x0)*(1-dx)+g_(y0+1,x0+1)*dx)*dy
            day=jpg(f'prato_{i}{j}_giorno.jpg',code(t*2**EXP['giorno']*.55),90,2); n8=np.array([.10,.17,.42])*.75; dusk=Image.fromarray((code(t*n8*2**EXP['sera'])*255+.5).astype('uint8')).resize((w//2,h//2),Image.LANCZOS); eve=jpg(f'prato_{i}{j}_sera.jpg',dusk,90,2)
            m=24; els=np.linspace(e1,e0,m+1); vs=np.linspace(0,1,m+1)
            if j==NY-1: up=np.linspace(math.radians(89.9),e1,7)[:-1]; els=np.r_[up,els]; vs=np.r_[up*0,vs]      # over the picture's top its last row goes on to the zenith
            gu,gv=np.meshgrid(np.linspace(0,1,m+1),vs); el=np.repeat(els[:,None],m+1,1); d,_,_=look(a0+(a1-a0)*gu,el); R=45.0
            r=R/np.maximum(np.hypot(d[...,0],d[...,1]),.25); low=np.where(d[...,2]<-1e-4,(C[2]+.14)/np.maximum(-d[...,2],1e-4),1e9); r=np.minimum(r,low); r=np.where(el>math.radians(46.01),47/np.maximum(d[...,2],.1),r); P=C+d*r[...,None]
            q=[]; 
            for y in range(len(els)-1):
                for x in range(m): q+=[(y,x),(y+1,x),(y+1,x+1),(y,x),(y+1,x+1),(y,x+1)]
            q=np.array(q); pos=P[q[:,0],q[:,1]]; uv=np.stack([gu[q[:,0],q[:,1]],gv[q[:,0],q[:,1]]],-1)*.998+.001; nr=np.repeat([[0.,1.,0.]],len(pos),0)
            gltf(f'casa_prato_{i}{j}',[(to(pos),to(nr),uv,uv,dict(name='prato',col=[1,1,1],alpha=1,rough=1,metal=0,both=True))],[day,eve],[])
    print('prato',flush=True)
if not ONLY or 'leva' in ONLY:                            # the lever's hand, which turns
    jpg('luce_leva_giorno.jpg',np.broadcast_to(code(np.array([.62,.58,.52])),(8,8,3))); jpg('luce_leva_sera.jpg',np.broadcast_to(code(np.array([1.1,.80,.52])),(8,8,3))); T=[]; N=[]
    def bx(x0,y0,z0,x1,y1,z1):
        c=np.array([[x,y,z] for x in (x0,x1) for y in (y0,y1) for z in (z0,z1)])
        for f,n in (((0,1,3,2),(-1,0,0)),((4,6,7,5),(1,0,0)),((0,4,5,1),(0,-1,0)),((2,3,7,6),(0,1,0)),((0,2,6,4),(0,0,-1)),((1,5,7,3),(0,0,1))):
            for k in (0,1,2,0,2,3): T.append(c[f[k]]); N.append(n)
    bx(-.007,-.007,0,.007,.007,.055); bx(-.012,-.012,.05,.012,.012,.075)
    T=np.array(T,'f4'); N=np.array(N,'f4'); z=np.full((len(T),2),.5,'f4'); gltf('leva_mano',[(T,N,z,z,dict(name='leva',col=[.8,.58,.25],alpha=1,rough=.25,metal=1))],['luce_leva_giorno.jpg','luce_leva_sera.jpg'],rooms)
prm=[]
def bx(x0,y0,z0,x1,y1,z1,mat,c=.006):                 # game axes, its front towards +z; the edges cut, or it would look like a block too
    lo=np.array([x0,y0,z0]); hi=np.array([x1,y1,z1]); c=min(c,(hi-lo).min()*.3); T=[]; N=[]
    def tri(P,n):
        P=np.array(P); g=np.cross(P[1]-P[0],P[2]-P[0]); P=P if g@n>0 else P[::-1]
        T.extend(P); N.extend([n]*3)
    def quad(P,n): tri((P[0],P[1],P[2]),n); tri((P[0],P[2],P[3]),n)
    for a in range(3):
        u,v=(a+1)%3,(a+2)%3
        for s_ in (0,1):
            n=np.zeros(3); n[a]=2*s_-1; P=[]
            for uu,vv in ((0,0),(1,0),(1,1),(0,1)):
                p=np.zeros(3); p[a]=(lo,hi)[s_][a]; p[u]=(lo[u]+c,hi[u]-c)[uu]; p[v]=(lo[v]+c,hi[v]-c)[vv]; P.append(p)
            quad(P,n)
        for su in (0,1):
            for sv in (0,1):                          # the cut edges along a
                n=np.zeros(3); n[u]=2*su-1; n[v]=2*sv-1; n/=np.linalg.norm(n); P=[]
                for k,e in ((0,0),(1,0),(1,1),(0,1)):
                    p=np.zeros(3); p[a]=(lo[a]+c,hi[a]-c)[k]; ou,ov=(lo,hi)[su][u],(lo,hi)[sv][v]; iu,iv=ou-(2*su-1)*c,ov-(2*sv-1)*c; p[u],p[v]=(ou,iv) if e==0 else (iu,ov); P.append(p)
                quad(P,n)
    T=np.array(T,'f4'); z=np.zeros((len(T),2),'f4'); prm.append((T,np.array(N,'f4'),z,z,mat))
if not ONLY or 'porta' in ONLY:                           # the door as the worlds of blocks see it, about the foot of its cell's middle, its front at z .5
    white=dict(name='telaio',col=[.80,.77,.70],alpha=1,rough=.5,metal=0); green=dict(name='anta',col=[.43,.55,.47],alpha=1,rough=.5,metal=0); brass=dict(name='ottone',col=[.72,.50,.20],alpha=1,rough=.3,metal=1); wood=dict(name='soglia',col=[.42,.27,.15],alpha=1,rough=.6,metal=0)
    import shutil
    def done(nm):
        gltf(nm,prm,[],[]); D=os.environ.get('CASA_OUT',REPO+'mods/miccia')+'/'
        for e in ('gltf','bin'):
            if OUT!=D: shutil.move(OUT+nm+'.'+e,D+nm+'.'+e)
    # The opening is flat (core.room_portal_set): what is seen through it is on that front face, in a box a quarter of a node deep
    # behind it. Behind the face goes the frame, all round that box and never inside it, and its back, where the door is shut. The game
    # cuts what is half through an opening, so what stands before the face is a model of its own.
    prm=[]; F=.4995
    for s_ in (-1,1): bx(min(s_*.503,s_*.60),0,.12,max(s_*.503,s_*.60),2.10,F,white,.003); bx(min(s_*.49,s_*.63),0,.085,max(s_*.49,s_*.63),2.13,.12,white)
    bx(-.60,2.003,.12,.60,2.10,F,white,.003); bx(-.63,1.99,.085,.63,2.13,.12,white); bx(-.67,2.13,.06,.67,2.165,F,white)
    bx(-.503,.0,.12,.503,2.003,.155,green,.003)
    for x0,x1 in ((-.38,-.05),(.05,.38)):
        for y0,y1 in ((.22,.86),(1.06,1.80)): bx(x0,y0,.107,x1,y1,.125,green,.006)
    done('casa_porta')
    # The frame's front, with a step the leaf shuts against: no light round its edge. Its back a hair before the face: on it, one
    # way round of the four, rounding cut it off, and from the room one looked into a hollow frame.
    prm=[]; B=.502
    for s_ in (-1,1): bx(min(s_*.488,s_*.63),0,B,max(s_*.488,s_*.63),2.13,.507,white,.001); bx(min(s_*.503,s_*.63),0,.506,max(s_*.503,s_*.63),2.13,.54,white)
    bx(-.63,1.988,B,.63,2.13,.507,white,.001); bx(-.63,2.003,.506,.63,2.13,.54,white); bx(-.67,2.13,B,.67,2.165,.565,white)
    bx(-.60,0,B,.60,.012,.60,wood,.004)
    done('casa_cornice')
    prm=[]; T=.034                                        # the leaf, about its hinge: the outer edge, on the left of whoever stands before it
    bx(0,.014,-T,1.002,2.0,0,green,.003)
    for x0,x1 in ((.12,.45),(.55,.88)):
        for y0,y1 in ((.22,.86),(1.06,1.80)): bx(x0,y0,-.004,x1,y1,.010,green,.006); bx(x0,y0,-T-.010,x1,y1,-T+.004,green,.006)
    for z0,s_ in ((0,1),(-T,-1)):                         # a plate, a neck and a handle on either face
        q=lambda x0,y0,a,x1,y1,b,c: bx(x0,y0,min(z0+s_*a,z0+s_*b),x1,y1,max(z0+s_*a,z0+s_*b),brass,c)
        q(.915,.90,-.002,.955,1.08,.006,.002); q(.928,.985,.004,.942,.999,.05,.003); q(.80,.985,.04,.942,.999,.055,.004)
    for y in (.25,1.0,1.75): bx(-.010,y-.05,-.012,.006,y+.05,.008,brass,.003)      # its hinges
    done('casa_anta')
if not ONLY or 'uscio' in ONLY:                           # the outer door, shut: seen from inside, lit as the wall beside it is
    prm=[]; g_=np.linspace(1,.55,32)[:,None,None]; jpg('luce_uscio_giorno.jpg',np.broadcast_to(code(np.array([.80,.74,.66])*g_),(32,8,3)),95); jpg('luce_uscio_sera.jpg',np.broadcast_to(code(np.array([.62,.46,.30])*g_),(32,8,3)),95)
    green=dict(name='anta',col=[.37,.50,.42],alpha=1,rough=.45,metal=0); brass=dict(name='ottone',col=[.72,.50,.20],alpha=1,rough=.3,metal=1)
    bx(-.5,0,0,.5,2.0,.035,green,.003)
    for x0,x1 in ((-.40,-.05),(.05,.40)):
        for y0,y1 in ((.20,.86),(1.06,1.82)): bx(x0,y0,.03,x1,y1,.047,green,.007)
    bx(-.445,.92,.034,-.405,1.10,.042,brass,.003); bx(-.432,1.0,.04,-.418,1.014,.085,brass,.004); bx(-.432,1.0,.075,-.31,1.014,.09,brass,.005)
    by={}
    for t,n,u,l,m in prm: by.setdefault(m['name'],[m,[],[]]); by[m['name']][1].append(t); by[m['name']][2].append(n)
    out=[]
    for m,t,n in by.values(): t=np.concatenate(t); n=np.concatenate(n); l=np.stack([np.full(len(t),.5),1-t[:,1]/2.0],-1).astype('f4'); out.append((t,n,np.zeros((len(t),2),'f4'),l,m))
    gltf('uscio',out,['luce_uscio_giorno.jpg','luce_uscio_sera.jpg'],rooms)
if listed: json.dump(listed,open(S+'modelli.json','w'))
tot=sum(os.path.getsize(f) for f in glob.glob(OUT+'*')); print('TOTALE %.1f MB'%(tot/1e6),len(glob.glob(OUT+'*')),'file')
