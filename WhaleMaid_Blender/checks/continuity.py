"""Check the actual evaluated lid/cheek and mouth surfaces in Blender."""
import os,sys,bpy,numpy as np,json
sys.path.insert(0,os.path.abspath('source'))
from rig import exprkey,PRESETS
from geo import S
from head import AZ
from face import bridge
scene=bpy.context.scene
rig=next(o for o in bpy.data.objects if o.type=='ARMATURE')
rig.animation_data.action=None
face=rig.pose.bones['Face']
oblist=[next(o for o in rig.children if o.name.startswith('FACE') and o.get('Layer')==kind) for kind in ('Lids','Speech')]
for c in bpy.data.collections:
    if c.name.startswith(('80 ','99 ')):c.hide_viewport=True
for o in rig.children:
    if o.type=='MESH' and not o.data.shape_keys:o.hide_viewport=True
def coords(me):
    p=np.empty(len(me.vertices)*3,dtype='f')
    me.vertices.foreach_get('co',p)
    return p.reshape(-1,3)/S
pairs=[]
for ob in oblist:
    p=coords(ob.data)
    indices=np.flatnonzero(abs(946.-p[:,2]-bridge(p[:,0]))<.00045)
    idx=indices[np.argsort(p[indices,0])]
    valid=np.r_[True,np.diff(p[idx,0])>.001]
    idx=idx[valid]
    print(ob.name,len(idx),len(AZ)*2-1)
    assert len(idx)==len(AZ)*2-1
    pairs.append(idx)
cases=[{},dict(Pout=1,Blink=.64,OH=.72),dict(Laugh=1,EE=.7,Wet=.95),dict(Shy=.62,Blush=.52,Look_R=.94),dict(Sob=.7,Hurt=.77,Look_L=.45,Blink_L=.75,AA=.55),{n:1. for n,cn,kw in PRESETS}]
cases.extend({n:1.} for n,c,k in PRESETS)
rng=np.random.default_rng(302)
for i in range(84):
    cases.append({n:float(v) for n,v in zip(rng.choice([n for n,c,k in PRESETS],8,replace=False),rng.uniform(.1,1.,8))})
errors=[]
for params in cases:
    for n,c,k in PRESETS:face[exprkey(n)]=params.get(n,0.)
    rig.update_tag()
    bpy.context.view_layer.update()
    dg=bpy.context.evaluated_depsgraph_get()
    left,right=[coords(obj.evaluated_get(dg).data)[ix] for obj,ix in zip(oblist,pairs)]
    delta=np.linalg.norm(left-right,axis=-1)*S*1000.
    assert np.isfinite(delta).all()
    errors.append(float(delta.max()))
    ft=[obj.data.shape_keys.key_blocks['Puff'].value for obj in oblist]
    assert abs(ft[1]-ft[0])<1.e-4
    for ob in rig.children:
        if ob.type=='MESH' and ob.data.shape_keys:
            for key in ob.data.shape_keys.key_blocks[1:]:
                assert -.00001<=key.value<=1.00001
print("Seam pairs",len(left),"tests",len(errors),"max gap (mm)",max(errors),'parameters',cases[np.argmax(errors)])
assert max(errors)<.01
json.dump({'cases':len(errors),'seam_vertices':len(left),'maximum_gap_mm':max(errors)},open('work/logs/continuity.json','w'),indent=2)

