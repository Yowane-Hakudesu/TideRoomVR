import os,sys
sys.path.insert(0,os.path.abspath('source'))
import Mio_Controls as ui
import bpy
ui.register()
ctx=bpy.context
rig=ui.mio_rig(ctx)
print('UI verbs',len(ui.library()),len(ui.face_keys(rig)))
for a in ui.library():
    assert bpy.ops.mio.action(action_name=a.name)=={'FINISHED'}
    assert rig.animation_data.action==a
    ctx.scene.frame_set((ctx.scene.frame_end+1)//2)
assert bpy.ops.mio.pose(mode='reset')=={'FINISHED'}
ks=max((o.data.shape_keys.key_blocks for o in rig.children if o.type=='MESH' and o.data.shape_keys),key=len)
assert len(ks)==len(ui.face_keys(rig))+1==66
for i in range(len(ks)):
    assert bpy.ops.mio.face(index=i)=={'FINISHED'}
    if i:assert ks[i].value>.999,(i,ks[i].name,ks[i].value)
for i,(title,controls) in enumerate(ui.MIXES):
    assert bpy.ops.mio.mix(index=i)=={'FINISHED'}
    for k in ui.face_keys(rig):assert abs(rig.pose.bones['Face'][k]-controls.get(k.split('·')[-1].strip(),0.))<1e-5
    print(title,controls)
bpy.ops.mio.pose(mode='key')
print('KEYS',rig.animation_data.action)
bpy.ops.mio.action(action_name=ui.library()[5].name)
bpy.ops.mio.pose(mode='copy')
print('COPY',rig.animation_data.action)
bpy.ops.mio.pose(mode='snapshot')
print('DETACHED',rig.animation_data.action)
ui.unregister()
print('OK')
