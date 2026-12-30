"""鲸汐动作面板。可选工具，角色本身不需要脚本。
在 Blender 的 Scripting 工作区选中此文本，按 Alt + P，回到布局区按 N，打开「鲸汐」。
"""
bl_info={"name":"鲸汐 · 动作与表情","author":"MIO","version":(3,0,0),"blender":(5,3,0),"location":"3D 视图 > N > 鲸汐","category":"Animation"}
import bpy
def mio_rig(context):
    return next((o for o in context.scene.objects if o.type=='ARMATURE' and 'Face' in o.pose.bones and 'EarFin.L' in o.pose.bones),None)
def face_keys(rig):return sorted(k for k in rig.pose.bones['Face'].keys() if k[:2].isdigit())
def library():
    return sorted((a for a in bpy.data.actions if a.name.startswith(('M0','M1','M2','M3','P00_','P01_')) and '•' in a.name and not a.name[-1].isdigit()),key=lambda x:x.name)
def select_rig(context,rig):
    if context.object and context.object!=rig and context.object.mode!='OBJECT':
        bpy.ops.object.mode_set(mode='OBJECT')
    for o in context.selected_objects:
        if o!=rig:o.select_set(False)
    context.view_layer.objects.active=rig
    rig.select_set(True)
def stop(context):
    if context.screen and context.screen.is_animation_playing:
        bpy.ops.screen.animation_cancel(restore_frame=False)
def clear_ik(rig):
    for k in rig.keys():
        if 'IK' in k:rig[k]=0.
def detach(rig):
    # The saved Action is preserved, and current transforms remain as an editable pose.
    if rig.animation_data and rig.animation_data.action:
        a=rig.animation_data.action
        a.use_fake_user=True
        rig.animation_data.action=None
def clear_face(rig):
    face=rig.pose.bones['Face']
    for key in face_keys(rig):face[key]=0.
class MIO_OT_action(bpy.types.Operator):
    bl_idname='mio.action'
    bl_label='载入动作'
    bl_description='切换当前动作及播放区间，重置 IK 开关。按空格播放'
    bl_options={'REGISTER','UNDO'}
    action_name:bpy.props.StringProperty()
    def execute(self,context):
        rig=mio_rig(context)
        a=bpy.data.actions.get(self.action_name)
        if not rig or not a:return {'CANCELLED'}
        stop(context)
        select_rig(context,rig)
        detach(rig);clear_ik(rig);clear_face(rig)
        ad=rig.animation_data_create()
        ad.action=a;ad.action_slot=a.slots[0]
        sc=context.scene;sc.use_preview_range=False
        sc.frame_start=int(a.frame_range[0])
        sc.frame_end=max(sc.frame_start+1,int(a.frame_range[1])-int(a.use_cyclic))
        sc.frame_set(sc.frame_start)
        rig.update_tag()
        context.view_layer.update()
        return {'FINISHED'}
class MIO_OT_pose(bpy.types.Operator):
    bl_idname='mio.pose'
    bl_label='取姿势'
    bl_description='停止播放，保留当前姿势，原动作仍在动作库中'
    bl_options={'REGISTER','UNDO'}
    mode:bpy.props.StringProperty()
    def execute(self,context):
        rig=mio_rig(context);stop(context)
        select_rig(context,rig)
        if self.mode=='toggle':
            area=context.space_data
            if rig.mode=='POSE':
                bpy.ops.object.mode_set(mode='OBJECT')
                area.overlay.show_overlays=False
            else:
                area.overlay.show_overlays=True
                bpy.ops.object.mode_set(mode='POSE')
        elif self.mode=='snapshot':
            detach(rig)
            self.report({'INFO'},'已提取当前姿势。可继续编辑，原动作保留在动作库中。')
        elif self.mode=='reset':
            detach(rig);clear_ik(rig);clear_face(rig)
            for pb in rig.pose.bones:
                pb.location=(0.,0.,0.)
                pb.rotation_quaternion=(1.,0.,0.,0.)
                pb.scale=(1.,1.,1.)
            context.scene.frame_set(1)
        elif self.mode=='copy':
            a=rig.animation_data.action if rig.animation_data else None
            if a:
                ad=rig.animation_data
                new=a.copy();new.name='MyMio · '+a.name.split('•')[-1].strip()
                if new.asset_data:new.asset_clear()
                new.use_fake_user=True
                ad.action=new;ad.action_slot=new.slots[0]
                self.report({'INFO'},'正在编辑动作副本')
        elif self.mode=='key':
            ad=rig.animation_data_create()
            if ad.action and ad.action in library():
                old=ad.action
                new=old.copy();new.name='MyMio · '+old.name.split('•')[-1].strip()
                if new.asset_data:new.asset_clear()
                new.use_fake_user=True
                ad.action=new;ad.action_slot=new.slots[0]
            if not ad.action:
                ad.action=bpy.data.actions.new('MyMio · 自定义')
                ad.action.use_fake_user=True
            for pb in rig.pose.bones:
                if pb.name=='Face':
                    for k in face_keys(rig):pb.keyframe_insert(data_path='["'+k+'"]',group='Face')
                else:
                    pb.keyframe_insert(data_path='rotation_quaternion',group=pb.name)
                    if not all(pb.lock_location):pb.keyframe_insert(data_path='location',group=pb.name)
            for k in rig.keys():
                if 'IK' in k:rig.keyframe_insert(data_path='["'+k+'"]',group='IK')
            self.report({'INFO'},'已记录当前帧')
        rig.update_tag()
        context.view_layer.update()
        return {'FINISHED'}
class MIO_OT_face(bpy.types.Operator):
    bl_idname='mio.face'
    bl_label='应用表情'
    bl_description='保留当前肢体姿势并应用表情，自动脱离预设动作，原件保留'
    bl_options={'REGISTER','UNDO'}
    index:bpy.props.IntProperty()
    def execute(self,context):
        rig=mio_rig(context);stop(context)
        if rig.animation_data and rig.animation_data.action and rig.animation_data.action in library():detach(rig)
        clear_face(rig)
        if self.index:
            rig.pose.bones['Face'][face_keys(rig)[self.index-1]]=1.
        rig.update_tag()
        context.view_layer.update()
        return {'FINISHED'}
CHANNELS={
 '眼睑与凝视':['Blink','Blink_L','Blink_R','SmileLids','Look_L','Look_R','LookUp','LookDown'],
 '眉眼与光泽':['BrowUp','BrowSad','BrowFrown','Glint','Wet','Tears'],
 '双颊和唇形':['Blush','Puff','SmileLip','Purse','Quiver','Teeth'],
 '说话与闭唇':['AA','EE','IH','OH','OU','LipsPress']}
MIXES=[
 ('轻声问好',{'Smile':.84,'Glint':.53,'AA':.36,'BrowUp':.11}),
 ('忍住眼泪',{'Hurt':.53,'BrowSad':.28,'Wet':.56,'Quiver':.6}),
 ('笑着眨眼',{'Smile':.93,'Blink_L':.98,'Blush':.26}),
 ('赌气偷看',{'Pout':.75,'Puff':.26,'Look_R':.79,'BrowFrown':.13}),
 ('开心说话',{'Laugh':1.,'EE':.76,'Blush':.27}),
 ('害羞低头',{'Shy':.71,'LookDown':.42,'SmileLip':.61,'Blush':.36})]
class MIO_OT_mix(bpy.types.Operator):
    bl_idname='mio.mix'
    bl_label='组合表情'
    bl_description='以独立表情滑块合成，保留原预设动作'
    bl_options={'REGISTER','UNDO'}
    index:bpy.props.IntProperty()
    def execute(self,context):
        rig=mio_rig(context);stop(context)
        if rig.animation_data and rig.animation_data.action and rig.animation_data.action in library():detach(rig)
        if self.index<0:
            keys={n:0. for row in CHANNELS.values() for n in row}
        else:
            clear_face(rig)
            keys=MIXES[self.index][1]
        for prop in face_keys(rig):
            id=prop.split('·')[-1].strip()
            if id in keys:rig.pose.bones['Face'][prop]=keys[id]
        rig.update_tag();context.view_layer.update()
        return {'FINISHED'}
class MIO_PT_main(bpy.types.Panel):
    bl_label="鲸汐   /   MIO"
    bl_space_type='VIEW_3D';bl_region_type='UI';bl_category='鲸汐'
    @classmethod
    def poll(cls,context):return mio_rig(context) is not None
    def draw(self,context):
        rig=mio_rig(context)
        L=self.layout;L.use_property_split=False
        ad=rig.animation_data
        label=ad.action.name if ad and ad.action else '自由摆姿'
        L.label(text=label,icon='ARMATURE_DATA')
        row=L.row(align=True)
        row.operator('mio.pose',text='显示 / 隐藏骨架').mode='toggle'
        row.operator('mio.pose',text='归位').mode='reset'
        row=L.row(align=True)
        row.operator('mio.pose',text='取当前姿势').mode='snapshot'
        row.operator('mio.pose',text='复制动作').mode='copy'
        L.operator('mio.pose',text='记录姿势关键帧',icon='KEY_HLT').mode='key'
        L.operator('screen.animation_play',text='播放 / 暂停',icon='PLAY')
class MIO_PT_library(bpy.types.Panel):
    bl_label='动作库'
    bl_space_type='VIEW_3D';bl_region_type='UI';bl_category='鲸汐'
    bl_parent_id='MIO_PT_main'
    def draw(self,context):
        grid=self.layout.grid_flow(columns=2,align=True,even_columns=True)
        for a in library():
            grid.operator('mio.action',text=a.name.split('•')[-1].strip()).action_name=a.name
class MIO_PT_faces(bpy.types.Panel):
    bl_label='表情与口型'
    bl_space_type='VIEW_3D';bl_region_type='UI';bl_category='鲸汐'
    bl_parent_id='MIO_PT_main'
    def draw(self,context):
        rig=mio_rig(context);L=self.layout
        L.label(text='预设动作会保留，当前帧转为可编辑姿势')
        grid=L.grid_flow(columns=3,align=True,even_columns=True)
        grid.operator('mio.face',text='平静').index=0
        for i,key in enumerate(face_keys(rig)):
            grid.operator('mio.face',text=key.split('·')[0].strip()[3:]).index=i+1
class MIO_PT_layers(bpy.types.Panel):
    bl_label='组合表情与口型'
    bl_space_type='VIEW_3D';bl_region_type='UI';bl_category='鲸汐'
    bl_parent_id='MIO_PT_main'
    def draw(self,context):
        rig=mio_rig(context);L=self.layout
        grid=L.grid_flow(columns=2,align=True,even_columns=True)
        for i,(label,values) in enumerate(MIXES):
            grid.operator('mio.mix',text=label).index=i
        L.operator('mio.mix',text='清除叠加表情').index=-1
        labels={k.split('·')[-1].strip():k for k in face_keys(rig)}
        for name,ids in CHANNELS.items():
            L.label(text=name)
            grid=L.grid_flow(columns=2,align=True)
            for n in ids:
                k=labels.get(n)
                if k:grid.prop(rig.pose.bones['Face'],'["'+k+'"]',text=k.split('·')[0].strip()[3:],slider=True)
class MIO_PT_sliders(bpy.types.Panel):
    bl_label='独立滑块'
    bl_space_type='VIEW_3D';bl_region_type='UI';bl_category='鲸汐'
    bl_parent_id='MIO_PT_main';bl_options={'DEFAULT_CLOSED'}
    def draw(self,context):
        rig=mio_rig(context);L=self.layout
        for k in face_keys(rig):
            L.prop(rig.pose.bones['Face'],'["'+k+'"]',text=k.split('·')[0].strip()[3:],slider=True)
class MIO_PT_ik(bpy.types.Panel):
    bl_label='骨骼分组与 IK'
    bl_space_type='VIEW_3D';bl_region_type='UI';bl_category='鲸汐'
    bl_parent_id='MIO_PT_main';bl_options={'DEFAULT_CLOSED'}
    def draw(self,context):
        rig=mio_rig(context);L=self.layout
        for c in rig.data.collections:
            L.prop(c,'is_visible',text=c.name)
        for k in sorted(rig.keys()):
            if 'IK' in k:L.prop(rig,'["'+k+'"]',text=k.split('·')[0],slider=True)
classes=(MIO_OT_action,MIO_OT_pose,MIO_OT_face,MIO_OT_mix,MIO_PT_main,MIO_PT_library,MIO_PT_faces,MIO_PT_layers,MIO_PT_sliders,MIO_PT_ik)
def register():
    for cls in reversed(classes):
        old=getattr(bpy.types,cls.__name__,None)
        if old:bpy.utils.unregister_class(old)
    for cls in classes:bpy.utils.register_class(cls)
    for s in bpy.context.window_manager.windows:
        for area in s.screen.areas:
            if area.type=='VIEW_3D':area.spaces.active.show_region_ui=True
def unregister():
    for cls in reversed(classes):
        old=getattr(bpy.types,cls.__name__,None)
        if old:bpy.utils.unregister_class(old)
if __name__=='__main__':register()

