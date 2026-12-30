# casa_foto.py STATE SAMPLES WIDTH NAMES...: pictures of the house
import bpy,sys,math,time
from mathutils import Vector
import os
S=os.environ.get('CASA',os.path.expanduser('~/.cache/cnp-casa'))+'/'; QUI=os.path.dirname(os.path.abspath(__file__))+'/'; REPO=os.path.dirname(os.path.dirname(QUI[:-1]))+'/'
a=sys.argv[sys.argv.index('--')+1:]; st,spp,wd,names=a[0],int(a[1]),int(a[2]),a[3:]
bpy.ops.wm.open_mainfile(filepath=S+'a.blend'); sc=bpy.context.scene
V={'porta':((7.35,5.6,1.62),(3.0,1.6,1.05),74),'divano':((6.4,1.0,1.62),(1.6,5.0,.9),70),'cucina':((3.6,4.6,1.62),(8.6,1.6,1.0),70),'scrivania':((3.0,1.9,1.55),(1.7,.4,.85),62),'scaffale':((4.7,3.7,1.5),(4.75,6,1.25),60),'ingresso':((5.6,3.2,1.6),(7.0,6.0,1.2),66),'tavolo':((4.6,1.3,1.5),(6.1,2.6,.8),50),'fuori':((4.9,2.4,1.6),(4.9,-5,1.3),80),'bamb':((4.45,5.0,1.0),(4.35,5.7,.80),40)}
w=sc.world.node_tree; import numpy as np
exec(open(QUI+'casa_luce.py').read())
state(st)
cam=bpy.data.cameras.new('c'); co=bpy.data.objects.new('c',cam); sc.collection.objects.link(co); sc.camera=co; cam.clip_start=.02
sc.render.resolution_x=wd; sc.render.resolution_y=wd*9//16; sc.cycles.samples=spp; sc.cycles.use_denoising=True; sc.cycles.use_adaptive_sampling=True; sc.cycles.adaptive_threshold=.03
sc.view_settings.view_transform='AgX'; sc.view_settings.look='AgX - Medium High Contrast' ; sc.view_settings.exposure=EXP[st]
sc.render.image_settings.file_format='JPEG'; sc.render.use_persistent_data=True
for n in names:
    p,t,f=V[n]; co.location=p; co.rotation_euler=(Vector(t)-Vector(p)).to_track_quat('-Z','Y').to_euler(); cam.angle=math.radians(f); sc.render.filepath=S+f'foto_{st}_{n}.jpg'; t0=time.time(); bpy.ops.render.render(write_still=True); print('FOTO',n,round(time.time()-t0,1),flush=True)
