"""Animator-facing rig, local hand / foot IK and face controls. No runtime scripts."""
from geo import *
from limbs import wrist,digitchain,FINGERS,palm_point,palm_axes
from outfit import SKB
from tail import TAIL
from face import PRESETS
import studio as st
import bpy
from mathutils import Matrix,Vector,Quaternion,Euler
D=bpy.data;C=bpy.context
RIG='00  ·  Controls  /  角色骨架'
WIDGETS='99  ·  Widgets  /  控制器形状'
BC=['01  主控制  ·  Body','02  手脚  ·  FK','03  手脚  ·  IK','04  手指  ·  Fingers','05  鳍耳和呆毛  ·  Ears','06  头发  ·  Hair','07  鲸尾  ·  Tail','08  裙摆  ·  Skirt','09  表情  ·  Face']
specs={}
def make_specs():
    specs.clear()
    def b(name,a,z,parent,group,shape='rod',radius=10,deform=True):
        specs[name]=(arr(a),arr(z),parent,group,shape,radius,deform)
    def line(names,coords,parent,group,shape='rod',rad=11):
        for i,n in enumerate(names):
            b(n,coords[i],coords[i+1],parent,group,shape,rad)
            parent=n
    b('Root',(0,946,0),(0,894,0),None,0,'root',138,False)
    b('Hips',(0,724,0),(0,677,0),'Root',0,'waist',84)
    b('Spine',(0,677,0),(0,640,0),'Hips',0,'waist',56)
    b('Chest',(0,640,0),(0,600,0),'Spine',0,'waist',91)
    b('Neck',(0,600,0),(0,564,0),'Chest',0,'oval',24)
    b('Head',(0,564,0),(0,338,0),'Neck',0,'head',195)
    b('Face',(331,475,-120),(331,416,-120),'Head',8,'face',44,False)
    for s in (1,-1):
        sn=side(s)
        shoulder=(s*79,613,1);elbow=(s*113,673,1);hand=(s*143,727,-14)
        b('Clavicle'+sn,(s*19,611,0),shoulder,'Chest',1,'rod',9)
        b('UpperArm'+sn,shoulder,elbow,'Clavicle'+sn,1,'rod',13.)
        b('Forearm'+sn,elbow,hand,'UpperArm'+sn,1,'rod',12.)
        b('Hand'+sn,hand,palm_point(s,0,25,0),'Forearm'+sn,1,'oval',21.)
        b('Cuff'+sn,wrist(s,0,-7.,0.),wrist(s,0,7.,0.),'Forearm'+sn,1,'oval',26.)
        for j,lab in enumerate(FINGERS+['Thumb']):
            q=digitchain(s,j)
            b(lab+'.01'+sn,q[0],q[1],'Hand'+sn,3,'rod',1.95)
            b(lab+'.02'+sn,q[1],q[2],lab+'.01'+sn,3,'rod',1.67)
            b(lab+'.03'+sn,q[2],q[3],lab+'.02'+sn,3,'rod',1.34)
        hip=(s*40,726,0);knee=(s*46,821,-9);ankle=(s*49,915,0)
        toe=(s*52,932,-33)
        b('Thigh'+sn,hip,knee,'Hips',1,'rod',12.)
        b('Shin'+sn,knee,ankle,'Thigh'+sn,1,'rod',10.)
        b('Foot'+sn,ankle,toe,'Shin'+sn,1,'oval',27)
        b('Toe'+sn,toe,(s*54,932,-57),'Foot'+sn,1,'oval',14)
        b('IK.Hand'+sn,hand,palm_point(s,0,25,0),'Root',2,'box',28,False)
        b('IK.Foot'+sn,ankle,toe,'Root',2,'shoe',44,False)
        def pole(a,b,c,length):
            d=unit(arr(c)-arr(a));u=arr(b)-arr(a)
            return arr(b)+length*unit(u-d*np.dot(d,u))
        for name,pos in [('Pole.Arm',pole(shoulder,elbow,hand,151)),('Pole.Leg',pole(hip,knee,ankle,173))]:
            b(name+sn,pos,arr(pos)+[0,-25,0],'Root',2,'diamond',15,False)
        b('Lace.Crest'+sn,(s*51,220,-44),(s*62,172,-29),'Head',4,'rod',8)
        b('Lace.Flank'+sn,(s*164,276,-12),(s*199,237,13),'Head',4,'rod',8)
        b('Ribbon'+sn,(s*219,404,-46),(s*235,411,-79),'Head',4,'oval',13)
        b('Ribbon.Tail'+sn,(s*235,411,-79),(s*242,451,-85),'Ribbon'+sn,4,'rod',8)
        b('Ear'+sn,(s*137,507,2),(s*168,529,-5),'Head',4,'oval',14)
        b('EarFin'+sn,(s*211,412,-55),(s*254,461,13),'Head',4,'rod',17)
        b('EarFinTip'+sn,(s*254,461,13),(s*312,483,104),'EarFin'+sn,4,'rod',12)
        b('Bangs'+sn,(s*69,316,-132),(s*116,466,-121),'Head',5,'rod',10)
        line(['Temple'+sn,'TempleTip'+sn],[(s*164,364,-87),(s*174,488,-92),(s*111,560,-83)],'Head',5,'rod',11)
        line(['Curl.01'+sn,'Curl.02'+sn],[(s*155,477,-48),(s*142,573,-63),(s*130,649,-73)],'Head',5,'rod',11)
        for name,coords in [('HairWave',[(184,417,41),(176,555,41),(202,668,71),(217,774,140)]),('HairInner',[(96,416,157),(87,559,191),(91,685,196),(105,818,219)])]:
            line([name+'.0'+str(i)+sn for i in (1,2,3)],[(s*x,y,d) for x,y,d in coords],'Head',5,'rod',13)
    b('Bow.Neck',(0,607,-66),(0,637,-81),'Chest',4,'rod',10)
    b('Bow.Sash',(0,691,73),(0,754,92),'Hips',7,'rod',12)
    line(['Fringe','FringeTip'],[(-3,305,-167),(-8,421,-172),(2,496,-176)],'Head',5,'rod',12)
    line(['HairBack.01','HairBack.02','HairBack.03'],[(0,424,197),(0,560,227),(-4,690,244),(4,817,239)],'Head',5,'rod',14)
    line(['Ahoge.01','Ahoge.02','Ahoge.03'],[(-3,221,-59),(-12,151,-87),(-76,141,-131),(-123,208,-164)],'Head',4,'rod',9)
    line(['Tail.0'+str(i) for i in range(1,5)],TAIL[::2],'Hips',6,'rod',14)
    b('Fluke.Dorsal',TAIL[-1],(236,700,279),'Tail.04',6,'rod',14)
    b('Fluke.Outer',TAIL[-1],(320,775,315),'Tail.04',6,'rod',14)
    for j,nm in enumerate(SKB):
        a=j*pi/4
        b(nm,(56*sin(a),688,-46*cos(a)),(173*sin(a),849-20*sin(a)**2,-149*cos(a)),'Hips',7,'rod',11)
    return specs
def custom(id,name,value,info,mi=0.,ma=1.):
    id[name]=float(value)
    id.id_properties_ui(name).update(default=float(value),min=mi,max=ma,soft_min=mi,soft_max=ma,description=info,precision=3)
def exprkey(name):
    i=next(i for i,v in enumerate(PRESETS) if v[0]==name)
    return '%02d %s  ·  %s'%(i+1,PRESETS[i][1],name)
def driver(fcurve,rig,path):
    d=fcurve.driver
    d.type='AVERAGE'
    v=d.variables.new()
    v.name='amount';v.type='SINGLE_PROP'
    v.targets[0].id=rig;v.targets[0].data_path=path
    return d
def make():
    make_specs()
    data=D.armatures.new('MIO  /  海潮骨架')
    rig=D.objects.new('MIO  •  鲸汐  |  RIG',data)
    st.collection(RIG).objects.link(rig)
    rig.show_in_front=True
    rig.data.display_type='OCTAHEDRAL'
    for ob in C.selected_objects:ob.select_set(False)
    C.view_layer.objects.active=rig
    rig.select_set(True)
    for n in BC:data.collections.new(n)
    bpy.ops.object.mode_set(mode='EDIT')
    for name,(h,t,parent,g,shape,r,deform) in specs.items():
        bone=data.edit_bones.new(name)
        bone.head=local(h);bone.tail=local(t)
        bone.use_deform=deform
        if parent:
            par=data.edit_bones[parent];bone.parent=par
            bone.use_connect=False
        vec=bone.tail-bone.head
        if abs(vec.normalized().y)<.975:bone.align_roll(Vector((0,-1,0)))
        else:bone.align_roll(Vector((0,0,1)))
        bone.head_radius=S*r;bone.tail_radius=S*r*.62
    bpy.ops.object.mode_set(mode='OBJECT')
    print('RIG',len(specs),flush=True)
    for name,(h,t,parent,g,shape,r,deform) in specs.items():
        pb=rig.pose.bones[name]
        pb.rotation_mode='QUATERNION'
        pb.lock_scale=(True,)*3
        pb.lock_location=(not (g==2 or name in ['Root','Hips','Face']),)*3
        data.collections[BC[g]].assign(pb.bone)
        col=pb.bone.color
        col.palette='CUSTOM'
        color=['35e6ad','6baeff','ffa342','73ccee','ffc867','9d93fa','39dcf2','f18fda','f8dd57'][g]
        if g==1 and name.endswith('.R'):color='ff747c'
        col.custom.normal=rgb(color).tolist()
        col.custom.select=(.98,.92,.49)
        col.custom.active=(1,1,1)
        widget(pb,shape,r)
    for g in (2,3,5,7):data.collections[BC[g]].is_visible=False
    data.show_names=False
    # Colored animation controls do not enter the render.
    for side_ in ('.L','.R'):
        for b in ('UpperArm','Forearm','Thigh','Shin'):
            rig.pose.bones[b+side_].ik_stretch=.0
    for i,(name,cn,kw) in enumerate(PRESETS):
        custom(rig.pose.bones['Face'],exprkey(name),0.,cn+' | '+name+'   0—1')
    custom(rig,'01  左手 IK  ·  Hand.L',0.,'0 = FK  /  1 = IK.Hand.L 与 Pole.Arm.L')
    custom(rig,'02  右手 IK  ·  Hand.R',0.,'0 = FK  /  1 = IK.Hand.R 与 Pole.Arm.R')
    custom(rig,'03  左脚 IK  ·  Foot.L',0.,'0 = FK  /  1 = IK.Foot.L 与 Pole.Leg.L')
    custom(rig,'04  右脚 IK  ·  Foot.R',0.,'0 = FK  /  1 = IK.Foot.R 与 Pole.Leg.R')
    C.view_layer.update()
    ik(rig)
    rig.data.bones.active=rig.data.bones['Face']
    return rig
def face_drivers(rig,obj):
    from compositor import drive
    drive(rig,obj)
def widget(pb,kind,r):
    h,t,par,g,kind,r,deform=specs[pb.name]
    M=pb.bone.matrix_local.to_3x3().inverted()
    verts=[];edges=[]
    def arc(pts,cyclic=True):
        n=len(pts);off=len(verts)
        for j,p in enumerate(pts):
            v=M @ Vector(local(arr(p))-local(h))
            verts.append(tuple(v))
            if j<n-1:edges.append([off+j,off+j+1])
        if cyclic:edges.append([off+n-1,off])
    def ring(center,rx,ry,rz=0):
        th=seq(36,True)*TAU
        arc(vec(rx*np.cos(th),ry*np.sin(th),rz*np.sin(th))+arr(center))
    if kind=='rod':
        a,b=h,t
        d=unit(b-a)
        x=np.cross(d,[0,0,1])
        if norm(x)<.12:x=np.cross(d,[0,1,0])
        x=unit(x);y=unit(np.cross(d,x))
        c=a+(b-a)*.28
        for ax in (x,y):arc([a,c+ax*r,b,c-ax*r])
    elif kind=='oval':
        mid=(h+t)*.5
        ring(mid,r,r*.95);ring(mid,r,0,r)
    elif kind=='root':
        ring(h,r,0,r);ring(h,r*1.03,0,r*1.03)
        arc([h+[-22,0,-r],h+[0,0,-r-30],h+[22,0,-r]])
    elif kind=='waist':
        ring(h,r,r*.21,r*.79)
    elif kind=='head':
        ring([0,409,0],r*1.187,r*1.006)
        ring([0,409,0],r*1.181,0,r*1.28)
    elif kind=='face':
        ring(h,r,r)
        for s in (1,-1):ring(h+[s*.395*r,-.2*r,0],.075*r,.12*r)
        a=seq(23)*2-1
        arc(vec(a*r*.5,(.5-.237*a*a)*r,0)+h,False)
    elif kind=='diamond':
        arc([h+[0,-r,0],h+[r,0,0],h+[0,r,0],h+[-r,0,0]])
    elif kind in ('box','shoe'):
        z1=-r if kind=='box' else -57
        pos=h if kind=='box' else h+[0,10,0]
        for z in (z1,r):
            arc([pos+arr([i*r,k*r*.66,z]) for i,k in [(-1,-1),(1,-1),(1,1),(-1,1)]])
        for i in range(4):edges.append([i,i+4])
    me=D.meshes.new('CTRL '+pb.name)
    me.from_pydata(verts,edges,[])
    shp=D.objects.new('WGT_'+pb.name,me);shp.hide_render=True
    c=st.collection(WIDGETS);c.objects.link(shp)
    c.hide_render=True;c.hide_viewport=True
    pb.custom_shape=shp;pb.use_custom_shape_bone_size=False
    pb.custom_shape_wire_width=1.55 if g!=3 else 1.

def ik(rig):
    # Match each pole to the bind pose before hooking up its FK/IK slider.
    props=list(sorted(k for k in rig.keys() if 'IK' in k))
    for ix in range(4):
        hand=ix<2
        sn='.L' if ix%2==0 else '.R'
        chain=('Forearm' if hand else 'Shin')+sn
        root=('UpperArm' if hand else 'Thigh')+sn
        pb=rig.pose.bones[chain]
        hd=rig.pose.bones[root]
        goal=('Hand' if hand else 'Foot')+sn
        con=pb.constraints.new('IK')
        con.name='Two bone IK  /  双骨骼反解'
        con.target=rig;con.subtarget='IK.'+goal
        con.chain_count=2;con.iterations=64;con.use_stretch=False
        con.pole_target=rig;con.pole_subtarget=('Pole.Arm' if hand else 'Pole.Leg')+sn
        def score(angle):
            con.pole_angle=(angle+pi)%TAU-pi
            C.view_layer.update()
            return sum((hd.matrix.col[i]-hd.bone.matrix_local.col[i]).length_squared for i in range(3))
        values=[(score(a),a) for a in np.arange(-pi,pi,TAU/8)]
        delta=TAU/8
        for _ in range(13):
            delta*=.5;a=min(values)[1]
            for k in (a-delta,a+delta):values.append((score(k),k))
        score(min(values)[1])
        print('IK',chain,'angle',round(con.pole_angle,5),'rest variance',round(min(values)[0],6))
        rot=rig.pose.bones[goal].constraints.new('COPY_ROTATION')
        rot.name='IK Orientation  /  末端朝向'
        rot.target=rig;rot.subtarget='IK.'+goal
        rot.target_space='POSE';rot.owner_space='POSE'
        for c in [con,rot]:
            c.influence=0.
            driver(c.driver_add('influence'),rig,'["'+props[ix]+'"]')
        C.view_layer.update()
    return rig

