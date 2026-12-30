import bpy,sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'source'))
from motion import *
for s in [1,-1]:
    m=next(o for o in bpy.context.scene.objects if o.name.startswith("67B") and ("Phalanges "+out(s)) in o.name)
    o=m.data
    u,v,n=palm_frame(s)
    print("NAIL",m.name, "nail direction", n)
    verts=[max(vtx.groups,key=lambda k:k.weight).group for vtx in o.vertices]
    for label in FINGERS+['Thumb']:
        group=m.vertex_groups[label+".03"+side(s)]
        clips=[k for k in o.polygons if verts[k.vertices[0]]==group.index]
        face=sum((k.normal*k.area for k in clips),Vector())/sum(k.area for k in clips)
        assert face.dot(n)>.33,(label,face,n)
        print(label,len(clips),round(face.dot(n),3),face.normalized())
