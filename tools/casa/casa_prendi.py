import json,os,sys,urllib.request,concurrent.futures as cf
UA={'User-Agent':'asset-fetcher/1.0'}; S=os.environ.get('CASA',os.path.expanduser('~/.cache/cnp-casa'))+'/'; OUT=S
def get(u,p=None):
    r=urllib.request.urlopen(urllib.request.Request(u,headers=UA),timeout=120).read()
    if p:
        os.makedirs(os.path.dirname(p),exist_ok=True); open(p,'wb').write(r)
    return r
def model(a,res='2k'):
    d=OUT+'m/'+a; 
    if os.path.exists(d+'/ok'): return a+' gia'
    f=json.loads(get('https://api.polyhaven.com/files/'+a)); k='gltf' if 'gltf' in f else 'blend'; f=f[k]; r=res if res in f else '1k'   # the books come as a .blend only
    g=f[r][k]; get(g['url'],d+'/'+a+'.'+k)
    for n,i in g['include'].items():
        assert '..' not in n and not n.startswith('/'); get(i['url'],d+'/'+n)
    open(d+'/ok','w').write('ok'); return a
def tex(a,res='2k'):
    d=OUT+'t/'+a
    if os.path.exists(d+'/ok'): return a+' gia'
    f=json.loads(get('https://api.polyhaven.com/files/'+a))
    for k,n in (('Diffuse','col'),('nor_gl','nor'),('Rough','rough')):
        if k in f and 'jpg' in f[k][res]: get(f[k][res]['jpg']['url'],d+'/'+n+'.jpg')
    open(d+'/ok','w').write('ok'); return a
def hdri(a,res='4k'):
    p=OUT+'h/'+a+('' if res=='4k' else '_'+res)+'.hdr'
    if not os.path.exists(p): get(json.loads(get('https://api.polyhaven.com/files/'+a))['hdri'][res]['hdr']['url'],p)
    return a
jobs=[l.split() for l in open(sys.argv[1]) if l.strip() and l[0]!='#']
with cf.ThreadPoolExecutor(8) as ex:
    fs={ex.submit({'m':model,'t':tex,'h':hdri}[j[0]],*j[1:]):j for j in jobs}
    for f in cf.as_completed(fs):
        try: print(f.result(),flush=True)
        except Exception as e: print('ERR',fs[f],e,flush=True)
