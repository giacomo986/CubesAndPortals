import OpenEXR,numpy as np,sys
def read(p):
    with OpenEXR.File(p) as f:
        c=f.channels(); k=list(c)
        if len(k)==1: return np.asarray(c[k[0]].pixels)[...,:3].astype('f4')
        return np.stack([np.asarray(c[x].pixels) for x in 'RGB'],-1).astype('f4')
if __name__=='__main__':
    for p in sys.argv[1:]: a=read(p); print(p.split('/')[-1],a.shape,a.mean((0,1)).round(4),float(a.max()))
