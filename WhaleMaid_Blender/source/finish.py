"""Finalize the presentation, studio and default viewport without requiring add-ons."""
import os,sys,time,json
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
os.chdir(ROOT);sys.path.insert(0,str(ROOT/'source'))
import studio as st
from geo import *
from face import PRESETS
from motion import FILMS
from mathutils import Vector,Euler,Quaternion
import bpy
D=bpy.data;C=bpy.context;sc=C.scene;st.sc=sc
rig=next(o for o in D.objects if o.type=='ARMATURE')
def lightbox():
    # A camera-only pearly world wash and a translucent floor shadow.
    w=sc.world.node_tree;nd=w.nodes;L=w.links.new
    bg=next(x for x in nd if x.type=='BACKGROUND' and x.name!='Background')
    tex=st.shnode(nd,'TexCoord',-1310,290)
    sub=st.shnode(nd,'VectorMath',-1080,270);sub.operation='DISTANCE'
    L(tex.outputs['Window'],sub.inputs[0]);sub.inputs[1].default_value=(.48,.48,0)
    ramp=st.shnode(nd,'ValToRGB',-793,250).color_ramp
    ramp.elements[0].position=.13;ramp.elements[0].color=(*lin(rgb('fffefa')),1)
    ramp.elements[1].position=.75;ramp.elements[1].color=(*lin(rgb('dce9fb')),1)
    r=ramp.elements.new(.49);r.color=(*lin(rgb('eff6ff')),1)
    rn=next(x for x in nd if x.type=='VALTORGB')
    L(sub.outputs['Value'],rn.inputs[0]);L(rn.outputs[0],bg.inputs[0])
    # Keep a very light floor contact visible in orthographic views.
    t,s=grid(70,74)
    x=(2*s-1)*245;d=(2*t-1)*204
    pos=vec(x*S,d*S,-.0014)
    alpha=.27*np.exp(-((x-8)/125)**2-((d-7)/99)**2)
    alpha+=.342*np.exp(-((np.abs(x)-49)/32.)**2-((d+13)/58.)**2)
    me=D.meshes.new('Soft contact • 落影')
    flat=pos.reshape(-1,3)
    me.from_pydata(flat.tolist(),[],quads(len(t),t.shape[1],False,False).tolist())
    ob=D.objects.new('Soft contact • 落影',me)
    coll=next(c for c in D.collections if c.name.startswith('90 '))
    coll.objects.link(ob)
    ob.hide_set(True)
    ob.hide_select=True
    ob.visible_shadow=False;ob.visible_diffuse=False;ob.visible_glossy=False
    ob.visible_transmission=False
    mask=me.attributes.new('Opacity','FLOAT','POINT')
    mask.data.foreach_set('value',alpha.astype('f').ravel())
    mat=D.materials.new('Mio / Soft contact')
    mat.use_nodes=True;ns=mat.node_tree.nodes;ns.clear();L=mat.node_tree.links.new
    out=st.shnode(ns,'OutputMaterial',650,100)
    m=st.shnode(ns,'MixShader',390,130)
    clear=st.shnode(ns,'BsdfTransparent',130,150)
    dark=st.shnode(ns,'Emission',130,-20);dark.inputs['Color'].default_value=(*lin(rgb('6174a3')),1)
    attr=st.shnode(ns,'Attribute',80,450);attr.attribute_name='Opacity'
    L(attr.outputs['Fac'],m.inputs[0]);L(clear.outputs[0],m.inputs[1]);L(dark.outputs[0],m.inputs[2]);L(m.outputs[0],out.inputs[0])
    me.materials.append(mat)
def solid(sh):
    sh.color_type='VERTEX';sh.light='FLAT'
    sh.show_specular_highlight=False;sh.show_shadows=False
    sh.show_cavity=True;sh.cavity_type='BOTH';sh.curvature_ridge_factor=.11;sh.curvature_valley_factor=.29
    sh.cavity_ridge_factor=.45;sh.cavity_valley_factor=.72
    sh.show_object_outline=True;sh.object_outline_color=(.011,.009,.033)
    sh.show_backface_culling=False;sh.show_xray=False
    sh.background_type='WORLD'
def view():
    # Make the native Solid view as readable as the render on the first open.
    sc.world.color=(.82,.882,.964)
    sc.display.matcap_ssao_distance=.034
    sc.display.matcap_ssao_attenuation=1.
    solid(sc.display.shading)
    sc.sync_mode='FRAME_DROP'
    sc.frame_set(1)
    # Inverted hulls are reserved for final rendering.
    contour=next(c for c in D.collections if c.name.startswith('80 '))
    for ob in contour.objects:ob.hide_set(True)
    for ob in C.selected_objects:ob.select_set(False)
    C.view_layer.objects.active=rig
    rig.select_set(True)
    st.camera(0,3.8,1040,502,4,32)
    sc.render.resolution_x=1600;sc.render.resolution_y=1700
    sc.render.resolution_percentage=100
    sc.render.film_transparent=False
    sc.render.filepath='//preview/render/Mio_'
    sc.cycles.samples=36
    sc.cycles.use_denoising=True
    sc.cycles.device='CPU'
    sc.render.use_persistent_data=True
    sc.render.engine='CYCLES'
    for screen in D.screens:
        for area in screen.areas:
            s=area.spaces.active
            if area.type=='VIEW_3D':
                s.shading.type='SOLID'
                solid(s.shading)
                s.region_3d.view_rotation=Euler((radians(86.3),0,radians(2.55)),'XYZ').to_quaternion()
                s.region_3d.view_location=Vector((.0,.036,.59))
                s.region_3d.view_distance=2.17
                s.region_3d.view_perspective='ORTHO'
                s.clip_start=.007;s.clip_end=200
                s.overlay.show_overlays=False
                s.overlay.show_floor=False;s.overlay.show_axis_x=False;s.overlay.show_axis_y=False
                s.overlay.show_cursor=False
                s.show_gizmo=False
                s.show_region_ui=False
            elif area.type=='PROPERTIES':
                try:s.context='OBJECT'
                except:pass
            elif area.type=='TEXT_EDITOR':
                s.text=D.texts['Mio_Controls.py']
                s.show_line_numbers=True;s.show_word_wrap=True
            elif area.type=='DOPESHEET_EDITOR':
                if s.mode!='TIMELINE':
                    s.mode='ACTION'
                    s.show_region_ui=False
                s.show_markers=True
            elif area.type=='OUTLINER':
                try:s.show_restrict_column_viewport=True;s.show_restrict_column_render=True
                except:pass
    # Pose mode has its own shortcut. Overlays can be toggled with Shift+Alt+Z.
    for c in D.collections:
        if c.name[:2].isdigit():
            i=int(c.name[:2]);c.color_tag='COLOR_'+str([5,3,3,5,5,5,6,6,4,4,4,2,4,3,4,5][i]).zfill(2) if i<=15 else 'COLOR_08'
    rig['使用说明']='空格播放 • 动画工作区切换动作 • Scripting 工作区选中 Mio_Controls.py，Alt+P 启用可选面板。'
    rig['控制器']='姿态模式选择 Face 修改骨骼自定义属性。头发、手指、裙摆及 IK 分组可在骨架数据内打开。'
    for b in rig.pose.bones:b.select=False
    rig.pose.bones['Face'].select=True
    rig.data.bones.active=rig.data.bones['Face']
def embed():
    t=D.texts.new('Mio_Controls.py');t.write((ROOT/'source'/'Mio_Controls.py').read_text(encoding='utf-8-sig'));t.use_module=False;t.current_line_index=0
    txt=D.texts.new('00 • 先读我  START HERE')
    lines=['鲸汐   /   MIO     •     Blender 5.3','',
      '打开文件后，把鼠标移到三维视图，按空格播放 M00_Showcase。再按一次暂停。','按 F12 渲染当前帧。使用顶点颜色，灯光、颜料和描边均已内置。','',
      '可选中文工具：打开 Scripting / 脚本工作区，把鼠标放在 Mio_Controls.py 文本上，按 Alt + P。','回到 Layout / 布局，在三维视图中按 N，选择「鲸汐」。如果侧栏已打开，直接点标签即可。','点动作、按空格。点「取当前姿势」可从某个瞬间继续摆姿。原动作有保留。','点选表情会让预设动作停在当前姿势。使用复制动作和插入关键帧功能可做自己的动画。','',
      '无需脚本：在 Animation / 动画工作区底部动作编辑器中切换动作，M01 至 M32 是独立片段。','回到 P00_Rest，再解除动作链接可自由编辑。按 Ctrl+Tab 切到姿态模式。','以 Shift+Alt+Z 或右上角双圆图标开关叠加层，显示彩色骨骼。','选右侧笑脸 Face，在骨骼自定义属性中调整表情。主表情建议一次一个，切换时从 0 到 1。','骨架数据 > 骨骼集合可显示手指、散发、裙摆及 IK 控制组。IK 权重在骨架对象自定义属性。','L/R 以角色自身左右为准。头发、鳍耳、鲸尾及衣摆采用分段骨骼和阻尼弹簧烘焙。','',
      '动作  /  24 fps']
    lines += ['M%02d   %-15s  %s    %d 帧  %s'%(i+1,k,cn,n,'循环' if loop else '') for i,(k,cn,n,loop) in enumerate(FILMS)]
    lines+=['','P01_Expressions    第 1 帧平静，以下是各表情停留帧']
    lines+=['%3d  %s  /  %s'%(i*12+8,n,cn) for i,(n,cn,_) in enumerate(PRESETS)]
    txt.write('\n'.join(lines));txt.current_line_index=0
def finish():
    C.preferences.filepaths.save_version=0
    lightbox()
    embed()
    view()
    sc.frame_set(1)
    C.view_layer.update()
    dest=ROOT/'Mio.blend'
    print('save',dest,sc.frame_end,len(D.actions),len(D.texts))
    bpy.ops.wm.save_as_mainfile(filepath=str(dest),compress=True)
if __name__=='__main__':finish()

