# casa_cuoci.py STATE SAMPLES [GROUPS]: the light of every group, as a float picture; "colori": the colour atlases; "stanza": the panorama
import bpy,sys,math,time,os
S=os.environ.get('CASA',os.path.expanduser('~/.cache/cnp-casa'))+'/'; QUI=os.path.dirname(os.path.abspath(__file__))+'/'; REPO=os.path.dirname(os.path.dirname(QUI[:-1]))+'/'
a=sys.argv[sys.argv.index('--')+1:]; st,spp,only=a[0],int(a[1]),a[2:]
import json; info=json.load(open(S+'gruppi.json')); os.makedirs(S+'l',exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=S+'b.blend'); sc=bpy.context.scene
exec(open(QUI+'casa_luce.py').read())
sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=spp; sc.cycles.use_denoising=False; sc.cycles.use_adaptive_sampling=False; sc.cycles.sample_clamp_indirect=6; sc.cycles.max_bounces=10; sc.cycles.diffuse_bounces=8; sc.cycles.caustics_reflective=False; sc.cycles.caustics_refractive=False
sc.render.bake.margin=6; sc.render.bake.margin_type='EXTEND'; sc.render.use_persistent_data=True
def exr(im,p): im.filepath_raw=p; im.file_format='OPEN_EXR'; im.save()
if st=='colori':
    for g in ('books','small','cose'):
        o=bpy.data.objects[g]; im=bpy.data.images.new(g,2048,2048,float_buffer=False); im.colorspace_settings.name='sRGB'
        for m in o.data.materials:
            nt=m.node_tree; b=next((n for n in nt.nodes if n.type=='BSDF_PRINCIPLED'),None)
            if b:
                for l in list(b.inputs['Metallic'].links): nt.links.remove(l)
                b.inputs['Metallic'].default_value=0
            n=nt.nodes.new('ShaderNodeTexImage'); n.image=im; nt.nodes.active=n
            for x in nt.nodes: x.select=(x==n)
        bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o; o.data.uv_layers['luce'].active=True
        # the pictures go on looking at their own uv
        for m in o.data.materials:
            nt=m.node_tree; u=nt.nodes.new('ShaderNodeUVMap'); u.uv_map='UVMap'
            for x in nt.nodes:
                if x.type=='TEX_IMAGE' and x.image!=im and not x.inputs[0].is_linked: nt.links.new(u.outputs[0],x.inputs[0])
        for m in o.data.materials:
            nt=m.node_tree; n=next(x for x in nt.nodes if x.type=='TEX_IMAGE' and x.image==im)
            for x in nt.nodes: x.select=(x==n)
            nt.nodes.active=n
        sc.cycles.samples=4; bpy.ops.object.bake(type='DIFFUSE',pass_filter={'COLOR'},use_clear=True); im.filepath_raw=S+f'l/colore_{g}.png'; im.file_format='PNG'; im.save(); print('COLORE',g,flush=True)
    raise SystemExit
HIDE=st=='coperto'
state('giorno' if HIDE else st)
if HIDE: sc.world.light_settings.distance=.03; sc.render.bake.margin=0; only=only or list(info)
grey=bpy.data.materials.new('grey'); grey.use_nodes=True; nt=grey.node_tree; nt.nodes.clear(); d=nt.nodes.new('ShaderNodeBsdfDiffuse'); d.inputs[0].default_value=(.5,.5,.5,1); out=nt.nodes.new('ShaderNodeOutputMaterial'); nt.links.new(d.outputs[0],out.inputs[0]); tg=nt.nodes.new('ShaderNodeTexImage'); nt.nodes.active=tg
glass=bpy.data.materials.new('clear'); glass.use_nodes=True; nt=glass.node_tree; nt.nodes.clear(); d=nt.nodes.new('ShaderNodeBsdfTransparent'); out=nt.nodes.new('ShaderNodeOutputMaterial'); nt.links.new(d.outputs[0],out.inputs[0]); th=nt.nodes.new('ShaderNodeTexImage'); nt.nodes.active=th   # what is behind a glass is lit through it
for g in info:
    if only and g not in only: continue
    t0=time.time(); o=bpy.data.objects[g]; n=info[g]['size']; im=bpy.data.images.new('L_'+g,n,n,float_buffer=True); im.colorspace_settings.name='Linear Rec.709'; tg.image=im; th.image=im
    keep=[s.material for s in o.material_slots]
    for s in o.material_slots: s.material=glass if any(k in s.material.name for k in ('_glass','lens')) and 'ceiling' not in s.material.name else grey
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o; lu=o.data.uv_layers['luce']; o.data.uv_layers.active=lu; lu.active_render=True
    if HIDE: bpy.ops.object.bake(type='AO',use_clear=True)
    else: bpy.ops.object.bake(type='DIFFUSE',pass_filter={'DIRECT','INDIRECT'},use_clear=True)
    exr(im,S+f'l/{g}_{st}.exr')
    for s,m in zip(o.material_slots,keep): s.material=m
    o.data.uv_layers['UVMap'].active_render=True; print('LUCE',st,g,n,round(time.time()-t0),flush=True)
# (last: a bake made after it comes out black, the first one)
if not only or 'stanza' in only:
    t0=time.time(); cam=bpy.data.cameras.new('c'); co=bpy.data.objects.new('c',cam); sc.collection.objects.link(co); sc.camera=co; cam.type='PANO'; cam.panorama_type='EQUIRECTANGULAR'; cam.clip_start=.02; co.rotation_euler=(math.pi/2,0,0); co.location=(4.4,3.1,1.45)
    sc.render.resolution_x=2048; sc.render.resolution_y=1024; sc.cycles.use_denoising=True; sc.cycles.samples=max(spp,96); sc.render.image_settings.file_format='OPEN_EXR'; sc.render.image_settings.color_depth='16'; sc.render.filepath=S+f'l/stanza_{st}.exr'; bpy.ops.render.render(write_still=True); sc.cycles.use_denoising=False; sc.cycles.samples=spp; print('STANZA',st,round(time.time()-t0),flush=True)
