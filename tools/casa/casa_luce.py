# the two lights of the house: day, and evening
EXP={'giorno':2.35,'sera':2.6}
def state(st):
    bg=next(n for n in sc.world.node_tree.nodes if n.type=='BACKGROUND'); nt=sc.world.node_tree
    tx=next(n for n in nt.nodes if n.type=='TEX_ENVIRONMENT'); mp=next(n for n in nt.nodes if n.type=='MAPPING')
    mp.inputs['Rotation'].default_value=(0,0,math.radians(GIRA))
    for l in list(bg.inputs[0].links): nt.links.remove(l)
    if st=='giorno': nt.links.new(tx.outputs[0],bg.inputs[0])
    else:
        mx=nt.nodes.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; mx.inputs['Factor'].default_value=1; nt.links.new(tx.outputs[0],mx.inputs[6]); mx.inputs[7].default_value=(.10,.17,.42,1); nt.links.new(mx.outputs[2],bg.inputs[0])
    bg.inputs[1].default_value=1.0 if st=='giorno' else .75
    s=bpy.data.objects['sole']; s.data.energy=0
    for o in sc.objects:
        if o.get('luce'): o.hide_render=(st=='giorno')
GIRA=81.6
