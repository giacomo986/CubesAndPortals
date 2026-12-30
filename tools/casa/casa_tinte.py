# casa_tinte.py: my own colour pictures, from the CC0 ones -> casa/c/NAME.png (sRGB)
import numpy as np, glob, os
from PIL import Image
S=os.environ.get('CASA',os.path.expanduser('~/.cache/cnp-casa'))+'/'; QUI=os.path.dirname(os.path.abspath(__file__))+'/'; REPO=os.path.dirname(os.path.dirname(QUI[:-1]))+'/'; os.makedirs(S+'c',exist_ok=True)
lin=lambda a: np.where(a<=.04045,a/12.92,((a+.055)/1.055)**2.4); srgb=lambda a: np.where(a<=.0031308,a*12.92,1.055*np.clip(a,1e-9,None)**(1/2.4)-.055)
def load(p,n=None):
    i=Image.open(p).convert('RGB')
    if n and i.width!=n: i=i.resize((n,n),Image.LANCZOS)
    return lin(np.asarray(i,dtype=np.float64)/255)
def save(name,a): Image.fromarray((srgb(np.clip(a,0,1))*255+.5).astype('uint8')).save(S+f'c/{name}.png'); print(name,a.mean((0,1)).round(3))
def lum(a): return a@np.array([.2126,.7152,.0722])
def recol(a,col,p=1.0,keep=0.0):                          # the texture's light and dark, in a colour of mine
    l=lum(a); r=(l/l.mean())**p; r/=r.mean(); o=r[...,None]*np.array(col); return o*(1-keep)+keep*a*(np.array(col).mean()/a.mean())
save('floor',load(S+'t/herringbone_parquet/col.jpg',2048)*np.array([1.32,1.22,1.08]))
save('wall',recol(load(S+'t/beige_wall_001/col.jpg',1024),(.80,.775,.72),.45,.0))
save('linen',recol(load(S+'t/rough_linen/col.jpg',1024),(.74,.68,.57),.7))
a=load(S+'t/quatrefoil_jacquard_fabric/col.jpg',1024); l=lum(a); k=np.clip((l-np.percentile(l,8))/(np.percentile(l,92)-np.percentile(l,8)),0,1)[...,None]; save('rug',np.array([.20,.045,.035])*(1-k)+np.array([.52,.36,.22])*k)
save('oak',load(S+'t/oak_veneer_01/col.jpg',1024)*1.15); save('tiles',recol(load(S+'t/square_tiles_02/col.jpg',1024),(.74,.74,.70),.8,.15))
f=glob.glob(S+'m/sofa_02/textures/*diff*')[0]; print(f); save('sofa',recol(load(f),(.115,.215,.175),.55))
for n,c in (('scacchi_rossi',(.42,.028,.020)),('scacchi_blu',(.025,.085,.40))):
    f=glob.glob(S+'m/chess_set/textures/*pieces_%s_diff*'%('black' if 'rossi' in n else 'white'))[0]; save(n,recol(load(f),c,.8))
