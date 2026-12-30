"""Create named Actions, a marker-indexed reel and a facial palette."""
import os,sys,time,json
ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(ROOT)
sys.path.insert(0,os.path.join(ROOT,'source'))
from motion import *
from studio import bpy
def write_curve(action,rig,path,group,index,f,values):
    if len(values)<=1 or float(np.max(values)-np.min(values))<.000009:
        vals=[float(f[0]),float(values[0])]
    else:
        # Delete only runs of unchanging keys. Keep all contacts and turnaround frames.
        delta=abs(np.diff(values))>1e-6
        mask=np.r_[True,delta] | np.r_[delta,True]
        vals=np.stack([f[mask],values[mask]],axis=1).astype('f').ravel()
    fc=action.fcurve_ensure_for_datablock(rig,path,index=index,group_name=group)
    kp=fc.keyframe_points
    kp.add(len(vals)//2)
    kp.foreach_set('co',vals)
    if len(vals)>2:
        for k in kp:
            k.interpolation='LINEAR'
    fc.update()
def action(rig,name,seqdata,loop=False,desc='',visible=True):
    ac=D.actions.new(name)
    rig.animation_data_create()
    rig.animation_data.action=ac
    ac.use_fake_user=True
    ac.use_frame_range=True
    ac.frame_start=1.;ac.frame_end=seqdata[-1][0]
    ac.use_cyclic=loop
    ac['LOOP']=bool(loop)
    ac['Info']=desc
    if visible:
        ac.asset_mark()
        ac.asset_data.description=desc
        ac.asset_data.author='MIO'
        ac.asset_data.tags.new('Mio')
        ac.asset_data.tags.new('Loop' if loop else 'Gesture')
    f=np.array([j for j,p in seqdata],dtype=np.float32)
    for n,sp in specs.items():
        if sp[3]==2 or n=='Face':continue
        b=rig.data.bones[n]
        basis=b.matrix_local.to_quaternion()
        inv=basis.inverted()
        path='pose.bones["'+n+'"].'
        qs=[]
        for j,p in seqdata:
            q=inv@p.r[n]@basis if n in p.r else I
            if qs and q.dot(qs[-1])<0:q=-q
            qs.append(q)
        ar=arr(qs)
        for i in range(4):write_curve(ac,rig,path+'rotation_quaternion',n,i,f,ar[:,i])
        if n in ('Root','Hips'):
            ar=arr([inv@p.l.get(n,Vector((0.,0.,0.))) for _,p in seqdata])
            for i in range(3):write_curve(ac,rig,path+'location',n,i,f,ar[:,i])
    for n,cn,_ in PRESETS:
        ar=np.array([p.f.get(n,0.) for j,p in seqdata])
        path='pose.bones["Face"]["'+exprkey(n)+'"]'
        write_curve(ac,rig,path,'Face',0,f,ar)
    return ac
def strip(name,frames,step=2):
    if name=='Rest':return [(1,Pose()),(frames+1,Pose())]
    if name in ('Walk','Run','Jump','Wave','Joy','Dance','Talk','Spin'):step=1
    track=[(i+1,make_pose(name,i/frames)) for i in range(frames+1)]
    return secondary(track,next(row[3] for row in FILMS if row[0]==name))
def fade(p,k):
    if k>=.999999:return p
    for n in p.r:p.r[n]=I.slerp(p.r[n],k)
    for n in p.l:p.l[n]*=k
    for n in p.f:p.f[n]*=k
    return p
def story(rig):
    markers=C.scene.timeline_markers
    markers.clear()
    seqdata=[(1,Pose()),(12,Pose())]
    markers.new('00 · 平静',frame=1)
    start=13
    shots=[('Idle','呼吸',54),('Wave','问好',53),('Walk','走路',48),('Run','跑步',48),('Jump','跳跃',36),
     ('Wink','眨眼',40),('Cheer','星星眼',42),('Giggle','欢笑',43),('Cry','委屈',59),('Think','思考',42),
     ('TailWag','鲸尾',46),('EarFlap','鳍耳',40),('Dance','舞蹈',68),('Spin','转圈',61),('Bow','鞠躬',49)]
    for j,(name,cn,duration) in enumerate(shots):
        markers.new('%02d · %s'%(j+1,cn),frame=start)
        for i in range(duration):
            t=i/(duration-1)
            count=3 if name=='Run' else 2 if name=='Walk' else 1
            if count>1:t=(t*count)%1.
            p=make_pose(name,t)
            if name in ('Idle','Walk','Run','Dance','TailWag','EarFlap'):
                p=fade(p,min(ss(0.,6.,i),ss(duration-1,duration-7,i)))
            seqdata.append((start+i,p))
        start+=duration
    markers.new('16 · 收尾',frame=start)
    seqdata.extend([(start,Pose()),(start+8,Pose())])
    secondary(seqdata,False,True)
    ac=action(rig,'M00_Showcase   •   动作展演',seqdata,True,'综合演示 · 空格播放，按标记跳转',False)
    C.scene.frame_end=start+8
    C.scene.frame_start=1
    return ac
def facepalette(rig):
    seqdata=[(1,Pose())]
    for j,(n,cn,_) in enumerate(PRESETS):
        p=Pose();p.f[n]=1.
        seqdata.extend([(j*12+5,p),(j*12+11,p)])
    seqdata.append((len(PRESETS)*12+1,Pose()))
    ac=action(rig,'P01_Expressions   •   表情图鉴',seqdata,True,'表情索引，第 8 + 12 × (序号 − 1) 帧',False)
    for i,(n,cn,_) in enumerate(PRESETS):ac.pose_markers.new('%02d %s'%(i+1,cn)).frame=i*12+8
    return ac
def animate(rig,selection=None):
    for i,(name,cn,frames,loop) in enumerate(FILMS):
        if selection and name not in selection:continue
        ac=action(rig,'M%02d_%s   •   %s'%(i+1,name,cn),strip(name,frames),loop,cn+' · '+str(frames)+' 帧 · 24 fps'+(' · 循环' if loop else ''))
        print(name,ac.name,len(ac.slots),time.ctime(),flush=True)
    if not selection:
        action(rig,'P00_Rest   •   归位',strip('Rest',24),True,'站立中性姿势，五官归零',False)
        facepalette(rig)
        ac=story(rig)
    rig.animation_data.action=ac
    C.scene.frame_set(1)
    C.view_layer.update()
    return ac
def main():
    make_specs()
    rig=next(ob for ob in D.objects if ob.type=='ARMATURE')
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    animate(rig,args)
    C.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('work/animated'+('_low' if LOW else '')+'.blend'),compress=True)
if __name__=='__main__':main()

