"""Build fully skinned geometry with a rest pose and facial drivers."""
import os,sys,time,traceback
ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(ROOT)
sys.path.insert(0,os.path.join(ROOT,'source'))
from geo import *
import studio as st
from rig import make as makerig,face_drivers,exprkey
from face import make_head,make_face,PRESETS
from mathutils import Vector
import bpy
def build():
    st.init()
    rig=makerig()
    make_head()
    fa=make_face()
    for mod in ('hair','headdress','outfit','trim','limbs','tail'):
        __import__(mod).make()
    import tresses
    tresses.luster()
    check()
    print('creating objects',time.ctime(),flush=True)
    for o in parts:st.obj_for(o,rig)
    obj=st.objmap[fa.name]
    from compositor import warm
    warm(st.MATS['cheeks'],rig)
    for ob in st.objmap.values():
        if ob.type=='MESH' and ob.data.shape_keys:
            face_drivers(rig,ob)
    st.lights()
    st.backdrop()
    st.camera(0,2,972,535,0,22)
    st.sc.render.film_transparent=False
    # Test expression values before saving.
    bpy.context.view_layer.update()
    for name in ['Happy','Sob','Wink_R','AA','Blush']:
        fc=rig.pose.bones['Face']
        fc[exprkey(name)]=1.
        rig.update_tag()
        bpy.context.view_layer.update()
        value=obj.data.shape_keys.key_blocks[name].value
        print('DRIVER',name,value)
        assert abs(value-1.)<1.e-5
        fc[exprkey(name)]=0.
        rig.update_tag()
    bpy.context.view_layer.update()
    st.sc.render.resolution_x=1504;st.sc.render.resolution_y=1800
    st.sc.cycles.samples=24
    st.sc.render.filepath='//preview/Mio_'
    st.sc.camera.data.ortho_scale=964*S
    print('SAVING',time.ctime(),flush=True)
    save='work/rest_low.blend' if LOW else 'work/rest.blend'
    bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(save),compress=True)
    print('DONE',save,time.ctime(),flush=True)
if __name__=='__main__':build()

