import os,sys,json,bpy,numpy as np,time
sys.path.insert(0,os.path.abspath('source'))
from motion import *
from mathutils import Vector
D=bpy.data;C=bpy.context;sc=C.scene
make_specs()
rig=next(o for o in D.objects if o.type=='ARMATURE')
face=max((o.data.shape_keys for o in rig.children if o.type=='MESH' and o.data.shape_keys),key=lambda a:len(a.key_blocks))
assert len(face.key_blocks)==len(PRESETS)+1
print('ORIGINAL',len(rig.children),len(rig.pose.bones),len(D.actions))
parts=[ob for ob in rig.children if ob.type=='MESH']
rec={'vertexCount':sum(len(ob.data.vertices) for ob in parts),'triangleCount':sum(len(ob.data.loop_triangles) for ob in parts),'meshes':len(parts),'bones':len(rig.pose.bones),'expressions':len(face.key_blocks)-1,'clips':len(FILMS)}
zeros=[];err=0;over=0;vgs=set()
for ob in parts:
    me=ob.data
    for g in ob.vertex_groups:vgs.add(g.name)
    assert ob.modifiers[0].object==rig and ob.modifiers[0].type=='ARMATURE'
    for v in me.vertices:
        sm=sum(g.weight for g in v.groups)
        err=max(err,abs(sm-1))
        if sm<.0001:zeros.append([ob.name,v.index])
        over=max(over,len(v.groups))
print('COVERAGE',rec,'missing',len(zeros),'max weight error',err,'largest group count',over,'groups',len(vgs))
assert len(zeros)==0 and err<.0001 and over<=4
rec.update({'unweighted':len(zeros),'weightErr':err,'maxInfluence':over,'weightedBones':len(vgs)})
C.scene.frame_set(1)
print('STANDARD height',max(v.co.z for ob in parts for v in ob.data.vertices))
rec['height_m']=max(v.co.z for ob in parts for v in ob.data.vertices)
# Hold the full set of skinned meshes out of evaluation while comparing hundreds of poses.
for co in D.collections:
    if co.name.startswith('80 ') or co.name.startswith('99 '):co.hide_viewport=True
for ob in parts:
    if not ob.data.shape_keys and 'Soles' not in ob.name:ob.hide_viewport=True
orig={a.name.split(' ')[0].split('_')[-1]:a for a in D.actions}
bpy.ops.import_scene.gltf(filepath=os.path.abspath('game/Mio.glb'))
other=next(o for o in D.objects if o.type=='ARMATURE' and o!=rig)
oface=next(o.data.shape_keys for o in other.children if o.type=='MESH' and o.data.shape_keys)
for ob in other.children:
    if ob.type=='MESH' and not ob.data.shape_keys:ob.hide_viewport=True
for obj in [other,oface]:
    for tr in obj.animation_data.nla_tracks:tr.mute=True
    obj.animation_data.use_nla=False
shared=[pb.name for pb in other.pose.bones if pb.name in rig.pose.bones]
assert len(shared)==len([n for n,s in specs.items() if s[3]!=2 and n!='Face']),(len(shared),len(specs))
def pick(obj,a):
    obj.animation_data.action=a
    obj.animation_data.action_slot=next(x for x in a.slots if x.target_id_type==obj.id_type)
def joints(o):
    return np.array([list(o.matrix_world@o.pose.bones[n].head) for n in shared])
def morph(o):return np.array([o.key_blocks[n].value for n,c,k in PRESETS])
soles=[ob for ob in parts if 'Soles' in ob.name]
def lowest():
    dg=C.evaluated_depsgraph_get()
    values=[]
    for ob in soles:
        ev=ob.evaluated_get(dg)
        values.append(min(v[2] for v in ev.bound_box))
    return min(values)
result={}
for name,cn,n,loop in FILMS:
    pick(rig,orig[name]);pick(other,D.actions[name]);pick(oface,D.actions[name])
    poses=[];errors=[];values=[];floor=[];deltas=[]
    origin=int(D.actions[name].frame_range[0]); print('start',origin)
    assert origin in (0,1)
    sc.frame_set(origin);Jprev=joints(other);Mprev=morph(oface)
    for f in range(1,n+2):
        sc.frame_set(f)
        J1=joints(rig);Jcur=joints(other)
        M1=np.array([rig.pose.bones['Face'][exprkey(n)] for n,c,k in PRESETS]);Mcur=morph(oface)
        J2=Jprev if origin==0 else Jcur
        M2=Mprev if origin==0 else Mcur
        Jprev=Jcur;Mprev=Mcur
        assert np.all(np.isfinite(J1)) and np.all(np.isfinite(J2)) and np.all(np.isfinite(M1)) and np.all(np.isfinite(M2))
        poses.append(J1)
        d=norm(J1-J2)
        errors.append([float(np.max(d))*1000,f,shared[int(np.argmax(d))]])
        values.append(float(np.max(abs(M1-M2))))
        floor.append(lowest()*1000)
        if f==1:m0=M1
    diff=norm(poses[0]-poses[-1]).max()*1000
    dM=abs(m0-M1).max()
    excursion=float(np.max(norm(np.diff(np.stack(poses),axis=0)))*1000)
    result[name]=[round(max(errors)[0],6),max(errors)[1],max(errors)[2],round(max(values),6),round(float(diff),6),round(float(dM),6),round(min(floor),5),round(max(floor),5),round(excursion,4)]
    print(name,result[name],flush=True)
rec['motionColumns']=['maximum head-position difference (mm)','frame','joint','maximum control value difference (original before layer composition)','loop displacement (mm)','loop morph difference','sole min (mm)','sole max (mm)','largest joint step (mm)']
rec['motion']=result
rec['test_frames']=sum(n+1 for nm,cn,n,loop in FILMS)
rec['shared_joints']=len(shared)
json.dump(rec,open('work/logs/qa.json','w',encoding='utf8'),ensure_ascii=False,indent=2)

