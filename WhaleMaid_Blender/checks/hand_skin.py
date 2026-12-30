import bpy,json,os,sys,time
from pathlib import Path
from mathutils.bvhtree import BVHTree
from mathutils import Vector
import numpy as np
root=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(root/'source'))
from motion import *
sc=bpy.context.scene
rig=next(o for o in sc.objects if o.type=='ARMATURE')
names=[m for m in sc.objects if m.name.startswith("67 • Fingertips")]
assert len(names)==2
selected=['Rest','Wave','Wink','Point','Run','Angry','Cheer','Read','Snack','Drink','Whisk','WashHands','WaterPlant','HighFive','Bubbles','Cuddle']
measurements=[]
context={}
for o in names:
    m=o.data
    assert len(m.vertices)%5==0
    size=len(m.vertices)//5
    side0='.L' if 'tips L' in o.name else '.R'
    polys=[[],[]]
    for p in m.polygons:
        pcs=list(p.vertices)
        digit=pcs[0]//size
        assert all(i//size==digit for i in pcs)
        # Ignore the proximal first 24% inside the common webbing.
        if min(i%size for i in pcs)<int(.24*size):continue
        polys[int(digit==4)].append(pcs)
    context[o]=(side0,polys,size)
    for j,lab in enumerate(FINGERS+['Thumb']):
        vertex=m.vertices[size*j+size-1]
        group=max(vertex.groups,key=lambda g:g.weight).group
        assert o.vertex_groups[group].name==lab+'.03'+side0
    # Check the mid-palm mesh normals separately from the skinned tips.
    print(o.name,'per digit',size,'faces',list(map(len,polys)))
graph=bpy.context.evaluated_depsgraph_get()
for act in sorted(bpy.data.actions,key=lambda a:a.name):
    if '_' not in act.name:continue
    k=act.name.split('_',1)[1].split()[0]
    if k not in selected:continue
    rig.animation_data.action=act
    rig.animation_data.action_slot=act.slots[0]
    actual=[]
    for j in ([1] if k=="Rest" else np.linspace(act.frame_start,act.frame_end,14,dtype=int)):
        sc.frame_set(int(j))
        for o in names:
            sn,polys,size=context[o]
            ob=o.evaluated_get(graph)
            mesh=ob.data
            arr=np.empty(len(mesh.vertices)*3,'f')
            mesh.vertices.foreach_get("co",arr)
            assert np.isfinite(arr).all()
            pts=arr.reshape(-1,3).tolist()
            a,b=[BVHTree.FromPolygons(pts,p) for p in polys]
            crosses=a.overlap(b)
            tip=Vector(pts[5*size-1])
            q=a.find_nearest(tip)
            actual.append(dict(hand=sn,frame=int(j),overlaps=len(crosses),tip_to_digits=round(q[-1]*1000,4)))
    print(k,len(actual),max(a['overlaps'] for a in actual),min(a['tip_to_digits'] for a in actual),flush=True)
    measurements.append(dict(clip=k,samples=actual))
(root/'work/logs/hand_skin.json').write_text(json.dumps(measurements,indent=1),encoding="utf8")
count=sum(len(k['samples']) for k in measurements)
errors=[a for k in measurements for a in k['samples'] if a['overlaps']]
print("THUMB MESH",count,"overlaps",len(errors),flush=True)
assert count>=350 and not errors
