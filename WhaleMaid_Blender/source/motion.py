"""Pose vocabulary, contact-aware gait and secondary movement at 24 fps."""
from rig import *
from functools import lru_cache
from mathutils import Vector,Matrix,Quaternion,Euler
from math import pi,sin,cos,radians,sqrt
DEG=pi/180
I=Quaternion((1.,0.,0.,0.))
@lru_cache(None)
def palm_frame(s):
    radial,distal,dorsal=palm_axes(s)
    return (pt(*radial)*s,pt(*distal),pt(*dorsal))
def euler(x=0,y=0,z=0):
    return Euler((x*DEG,y*DEG,z*DEG),'XYZ').to_quaternion()
def pt(x,y,d):
    return Vector((x,d,-y))
def interpval(a,b,t):return a+(b-a)*t
def ss(a,b,t):
    q=max(0.,min(1.,(t-a)/(b-a)))
    return q*q*(3-2*q)
def gate(t,a=.02,b=.27,c=.72,d=.975):
    return ss(a,b,t)*ss(d,c,t)
def hit(t,place,width):
    return ss(width,0,abs(t-place))
def bend(t,a,b,u,v):
    return u+(v-u)*ss(a,b,t)
def rest(n):
    h,t=specs[n][:2]
    return pt(*(t-h))
def aim(a,b):
    return a.normalized().rotation_difference(b.normalized())
FILMS=[
 ('Idle','待机呼吸',96,True),
 ('Walk','原地走路',24,True),
 ('Run','原地跑步',16,True),
 ('Jump','蓄力跳跃',40,False),
 ('Wave','挥手问好',72,False),
 ('Bow','鞠躬致意',66,False),
 ('Curtsey','提裙行礼',72,False),
 ('Joy','开心蹦跳',54,False),
 ('Giggle','掩嘴轻笑',66,False),
 ('Cry','委屈抹泪',90,False),
 ('Surprised','吓一跳',48,False),
 ('Angry','生气跺脚',56,False),
 ('Think','歪头思考',72,False),
 ('Nod','连连点头',48,False),
 ('ShakeHead','摇头拒绝',48,False),
 ('TailWag','摆动鲸尾',72,True),
 ('EarFlap','鳍耳扇动',60,True),
 ('Spin','旋身转圈',72,False),
 ('Sleep','打瞌睡',96,True),
 ('Talk','说话口型',96,True),
 ('Cheer','双手加油',60,False),
 ('Wink','俏皮眨眼',60,False),
 ('Point','伸手指路',66,False),
 ('Dance','左右摇摆',96,True),
 ('Pet','摸头回应',72,False),
 ('Snack','吃点心',84,True),
 ('Drink','喝茶',96,True),
 ('Sit','坐下休息',96,True),
 ('Read','捧书阅读',120,True),
 ('Listen','侧耳聆听',96,True),
 ('Stretch','起床伸懒腰',96,False),
 ('Play','接抛嬉戏',60,True),
]
class Pose:
    def __init__(self):
        self.r={};self.l={};self.f={}
        self.hip=Vector((0,0,0))
    def put(self,n,q):
        self.r[n]=q
        return q
    def rot(self,n,x=0,y=0,z=0):
        return self.put(n,euler(x,y,z))
    def add(self,n,x=0,y=0,z=0):
        return self.put(n,self.r.get(n,I)@euler(x,y,z))
    def attr(self,**kw):
        for k,v in kw.items():self.f[k]=max(0.,min(1.,float(v)))
    def root(self,x=0,y=0,d=0):
        self.l['Root']=pt(x,y,d)*S
    def hips(self,x=0,y=0,d=0):
        self.hip=pt(x,y,d)
        self.l['Hips']=self.hip*S
    def leg(self,s,forward=0,lift=0,spread=0,pitch=0,yaw=0):
        sn=side(s);a='Thigh'+sn;b='Shin'+sn;c='Foot'+sn
        origin=pt(*specs[a][0])+self.hip
        ankle=pt(*specs[c][0])+pt(spread*s,-lift,-forward)
        # Keep the rotated heel or toe clear of the floor.
        rq=euler(pitch,0,yaw*s)
        sole=[pt(0,31,-53),pt(0,31,30),pt(0,25,-60)]
        dz=min((rq@q).z for q in sole)
        ankle.z+=max(0,-31-dz)
        r=ankle-origin
        L1=rest(a).length;L2=rest(b).length
        dist=min(r.length,L1+L2-.003)
        f=r.normalized()
        d=(L1*L1-L2*L2+dist*dist)/(2*dist)
        base=pt(s*5,-.2,-100)
        axis=(base-f*base.dot(f)).normalized()
        thigh=f*d+axis*sqrt(max(.0,L1*L1-d*d))
        shin=f*dist-thigh
        q1=aim(rest(a),thigh)
        q2=aim(q1@rest(b),shin)@q1
        self.put(a,q1)
        self.put(b,q1.inverted()@q2)
        self.put(c,q2.inverted()@rq)
        self.rot('Toe'+sn,-.46*max(0,pitch))
    def stance(self,x=0,down=0,depth=0):
        self.hips(x,down,depth)
        for s in (1,-1):self.leg(s)
    def arm(self,s,f,aa,bb,cc=None,twist=0,open=0,palm=False):
        sn=side(s);a='UpperArm'+sn;b='Forearm'+sn;c='Hand'+sn
        def at(q):return pt(s*q[0],q[1],q[2])
        qa=aim(rest(a),at(aa))
        qb=aim(qa@rest(b),at(bb))@qa
        qc=qb if cc is None else aim(qb@rest(c),at(cc))@qb
        if palm:
            axis=(qc@rest(c)).normalized()
            normal=Vector((0,-1,0))
            before=qc@(-palm_frame(s)[2])
            before=(before-axis*axis.dot(before)).normalized()
            want=(normal-axis*axis.dot(normal)).normalized()
            angle=atan2(axis.dot(before.cross(want)),before.dot(want))
            qc=Quaternion(axis,angle)@qc
        if twist:
            axis=(qc@rest(c)).normalized()
            qc=Quaternion(axis,s*twist*DEG)@qc
        self.put(a,I.slerp(qa,f))
        self.put(b,I.slerp(qa.inverted()@qb,f))
        self.put(c,I.slerp(qb.inverted()@qc,f))
        if open:self.spread(s,open*f)
    def spread(self,s,f):
        sn=side(s)
        axis,distal,dorsal=palm_frame(s)
        for j,name in enumerate(FINGERS):
            # Rotate about the width of the hand so bent fingers follow the palm.
            curl=[-1.,-.32,.43,1.][j]
            strength=f*(1.+(.13*curl if f<.0 else -.043*curl))
            self.put(name+'.01'+sn,Quaternion(dorsal,s*max(f,-.11)*(j-1.5)*4.6*DEG)@Quaternion(axis,(7.16 if f>0 else 30.)*strength*DEG))
            self.put(name+'.02'+sn,Quaternion(axis,(11.26 if f>0 else 40.)*strength*DEG))
            self.put(name+'.03'+sn,Quaternion(axis,(20.71 if f>0 else 22.9)*strength*DEG))
        # Thumb abduction when open, saddle opposition in a fist. The pad always
        # closes toward the index finger from the palmar side of the hand.
        close=max(0.,-f)
        wide=max(0.,f)
        def thumb(n,flex,fan,opposition):
            q=Quaternion(dorsal,s*fan*DEG)@Quaternion(distal,s*opposition*DEG)@Quaternion(axis,flex*DEG)
            self.put('Thumb.0'+str(n)+sn,q)
        thumb(1,8.6*wide-39.*close,-9.4*wide+17.*close,-7.*wide+31.*close)
        thumb(2,7.9*wide-17.*close,-2.4*wide+7.*close,0.)
        thumb(3,3.7*wide-3.*close,-5.8*wide+9.*close,0.)
    def skirts(self,forward=0,out=0,swing=0,spin=0):
        for j,n in enumerate(SKB):
            a=j*pi/4
            self.rot(n,forward-out*cos(a),swing-out*sin(a),spin)
    def ear(self,s,v=0,w=0,f=0):
        sn=side(s)
        self.rot('EarFin'+sn,w,-s*v,s*f*.6)
        self.rot('EarFinTip'+sn,w*1.22,-s*v*.79,s*f)
        self.rot('Ear'+sn,w*.36,-s*v*.34,0)
    def hair(self,forward=0,sideways=0,twist=0,phase=0,amount=0):
        # Secondary movement with a small lag from the crown to the tips.
        for s in [-1,1,0]:
            for name in (['HairInner','HairWave'] if s else ['HairBack']):
                f=.83 if name=='HairWave' else .89 if s else 1
                for j in [1,2,3]:
                    sn=side(s) if s else ''
                    g=amount*sin(phase+1.05*s-.68*j+.12*f)
                    self.rot(name+'.0'+str(j)+sn,forward*f*[.56,.30,.14][j-1]+g*.52,sideways*[.54,.37,.22][j-1]+g*.57,twist*[.36,.37,.28][j-1]+g*.33)
            if not s:continue
            sn=side(s)
            self.rot('Curl.01'+sn,forward*.24+.49*amount*cos(phase+s),sideways*.6+.82*amount*sin(phase+s),twist*.36)
            self.rot('Curl.02'+sn,forward*.18,sideways*.47+amount*sin(phase-.79+s),twist*.33)
            self.rot('TempleTip'+sn,amount*.51*sin(phase-.63),sideways*.14,twist*.27)
            self.rot('Bangs'+sn,-.28*amount*(1+sin(phase+s)),sideways*.08,twist*.08)
        self.rot('Fringe',-.41*amount*(1+sin(phase)),sideways*.18,twist*.14)
        self.rot('FringeTip',-.61*amount*(1+sin(phase-.48)),sideways*.19,twist*.22)
        self.rot('Ahoge.01',-forward*.29,sideways*.36,twist*.20)
        self.rot('Ahoge.02',-forward*.62+2.6*amount*cos(phase),sideways*.59+1.6*amount*sin(phase),twist*.62)
        self.rot('Ahoge.03',-forward*.63+2.5*amount*cos(phase-.82),sideways*.76+2.56*amount*sin(phase-.56),twist*.67)
    def tail(self,phase,amount=1,up=0,back=0):
        for j in range(1,5):
            k=j-1
            self.rot('Tail.0'+str(j),
              up*(.25 if j<3 else .04)+amount*(.31+k*.55)*sin(phase-k*.56),
              -up*(.13+.084*k)+amount*(.77+.47*k)*sin(phase-k*.61-.35),
              -back*.25+amount*(.77+.19*k)*cos(phase-k*.51))
        self.rot('Fluke.Dorsal',-3.2*amount*cos(phase-1.7),2.7*amount*cos(phase-1.85),4.9*amount*sin(phase-1.68))
        self.rot('Fluke.Outer',3.5*amount*cos(phase-2.2),-2.98*amount*sin(phase-2.65),3.48*amount*cos(phase-2.59))
    def gait(self,t,run):
        z=t*TAU;step=sin(z)
        stride=57 if run else 38
        air=max(0.,-cos(2*z))
        lowering=12.2 if run else 6.6
        self.hips((-4 if run else -5)*cos(z),lowering+(-1.54 if run else -1.67)*cos(2*z),0.)
        if run:self.root(0,-air*12)
        self.rot('Spine',6.2 if run else 1.35,1.26*cos(z),-7.4*step)
        self.rot('Chest',2.62 if run else 1.12,.36*cos(z),-3.3*step)
        self.rot('Head',(-6.72 if run else -2.5)+1.12*cos(2*z-.4),-1.99*cos(z-.32),7.1*step)
        for s in [1,-1]:
            f=-s*step
            swing=s*cos(z)
            forward=stride*f
            up=(33.4 if run else 16.5)*max(0.,-swing)**2.1
            self.leg(s,forward,up,1.4 if run else .8,(10.3 if run else 6.9)*(1.-.93*f)*max(0.,-swing)**2.25)
            sn=side(s)
            self.rot('UpperArm'+sn,f*(39 if run else 24)+(14 if run else 3),-s*(6 if run else 2),-s*1.4)
            self.rot('Forearm'+sn,(-61 if run else -11)-max(0,-f)*(13 if run else 15),s*(9 if run else 3),2*s)
            self.rot('Hand'+sn,1.3*f,0,2.24*f)
            self.spread(s,(-.49 if run else -.09)+.061*swing)
            self.ear(s,1.2+(4 if run else 2.3)*sin(2*z-1.11+s*.081),1.7*cos(2*z-.7))
        self.tail(z,1.83 if run else 1.19,up=3.85 if run else 1.6)
        self.hair((9.2 if run else 1.93)+1.5*sin(2*z-.54),2.5*cos(z),4.5*step,2*z,1.58 if run else 1.25)
        self.skirts(2.9 if run else 1.44,2.6 if run else .78,1.67*cos(z-.34),-2.7*step)
        for s,n in [(1,'Skirt.FL'),(-1,'Skirt.FR')]:
            self.add(n,-max(0,-s*step)*(11.6 if run else 6.87),-s*1.4,0)
        self.add('Skirt.F',-abs(step)*(6 if run else 2.31)-1.8,0,0)
        self.attr(Determined=.74 if run else .0,Smile=.0 if run else .65)

def make_pose(name,t):
    p=Pose();q=TAU*t
    if name=='Rest':return p
    if name in ('Walk','Run'):
        p.gait(t,name=='Run')
        return p
    loop=name in ['Idle','TailWag','EarFlap','Sleep','Dance','Talk']
    k=gate(t)
    a=1. if loop else gate(t,0.,.18,.82,1.)
    b=sin(q)
    sway=sin(q-.43)
    p.stance(0.,(1.5+.79*b)*a,0.)
    p.rot('Spine',.75*a*b,.47*a*cos(q),.61*a*b)
    p.rot('Chest',-.79*a*b,.06*a,-.38*a*b)
    p.rot('Head',-.91*a*sin(q-.38),a*1.46*sway,a*2.4*cos(q-.18))
    p.tail(q,a*.89,up=.52*a)
    p.hair(.78*a*(1+b),-1.3*a*sway,-.48*a*cos(q),q,.74*a)
    p.skirts(.38*a*b,.2*a,-.51*a*b,-.28*a*sway)
    for s in [-1,1]:
        p.ear(s,a*1.65*sin(q-.52+.15*s))
        p.spread(s,a*(-.073+.074*sin(q-.56*s)))
        p.rot('UpperArm'+side(s),a*.56*cos(q),-s*a*1.13*(1.+b),.0)
    if name=='Idle':
        p.attr(Blink=hit(t,.345,.034)+hit(t,.724,.033),Look_L=.54*gate(t,.439,.491,.552,.612))
        for s in (-1,1):
            p.ear(s,1.6*sin(q-.52+.15*s)+hit(t,.47+.061*s,.075)*6.5)
    elif name=='Jump' or name=='Joy':
        joy=name=='Joy'
        times=[(.19,.455),(.515,.799)] if joy else [(.235,.733)]
        air=0;windup=0;up=0;drop=0;flight=0;push=0
        for start,end in times:
            windup+=hit(t,start-(.065 if joy else .096),.121 if joy else .146)
            drop+=hit(t,end+.049,.088 if joy else .139)
            height=(68. if joy else 118.)
            u=(t-start)/(end-start)
            if 0<=u<=1:
                flight=height*4*u*(1-u)
                air=gate(u,-.056,.21,.75,1.07)
                up=sin(u*pi*2)
            push+=gate(t,start-.063,start+.076,end-.062,end+.094)
        windup*=a;drop*=a;push*=a
        squash=windup*16+drop*(13 if joy else 20)
        p.root(0,-flight,0);p.hips(0,squash,0)
        for s in (-1,1):
            p.leg(s,forward=-air*(25+11*s),lift=air*(17+9*s),spread=air*9.8,pitch=air*18)
            p.arm(s,min(1.,push),(54,4,-39),(44,-31,-39),(26,-17,-13),-27,.86)
            p.add('UpperArm'+side(s),windup*16,0,0)
            p.ear(s,6*push-10*up-7.6*drop,-4*up)
        p.rot('Spine',windup*6.4+drop*5.1-2.1*push)
        p.rot('Head',windup*2.5+drop*4.1-4.5*air,3.*air,0)
        p.skirts(up*6,4.2*air+2.97*drop,0,b*3*air)
        p.hair(6.8*windup+6*drop-7.2*up,-2*air,2*push,2*q,1.64*a)
        p.tail(2*q,1.54*a,12*push+6*drop)
        if joy:p.attr(Laugh=k)
        else:p.attr(Determined=windup*.78,Delight=min(1,push),Blink=drop*.93)
    elif name=='Wave' or name=='Wink':
        wink=name=='Wink'
        amp=gate(t,.052,.26,.759,.974)
        wave=sin(3.4*q-.35)
        s=1 if not wink else -1
        p.stance(4.2*amp*s,3.8*amp)
        p.rot('Spine',.81*b,2.21*s*amp,2.37*amp*s)
        p.rot('Head',-2*amp+1.58*amp*cos(2*q),-s*8*amp,-3*amp*s)
        p.arm(s,amp,(38,12,-56),(30+13*wave,-32,-48),(11+20*wave,-34,-11),7+7*wave,1.1,True)
        p.arm(-s,amp,(42,57,-7),(38,52,-8),(21,26,-6),0,.31)
        p.add('Curl.01'+side(s),19*amp,-s*15*amp,0)
        p.ear(s,amp*(9+4.6*wave),1.3*wave*amp)
        p.ear(-s,amp*(2.1-2*wave))
        p.tail(q*1.9,1.38*a,2.3*k)
        if wink:
            u=gate(t,.28,.36,.665,.75)
            p.attr(Wink_R=u,Smile=k*(1-u))
        else:
            g=gate(t,.219,.346,.643,.762)
            p.attr(Happy=g,Smile=(1-g)*k)
    elif name in ('Bow','Curtsey'):
        cur=name=='Curtsey'
        k=gate(t,.067,.41,.62,.949)
        down=(14.5 if cur else 6)*k
        p.stance(-4.2*k if cur else 0,down,k*6)
        p.rot('Spine',k*(6.7 if cur else 12.7))
        p.rot('Chest',k*(2.34 if cur else 4.8),0,0)
        p.rot('Head',k*(3.1 if cur else 4.7),2.7*k if cur else 0,0)
        for s in (1,-1):
            if cur:
                p.arm(s,k,(54,46,-19),(9,44,-44),(-15,23,-8),22,.09)
                p.add('Skirt.'+out(s),-4*k,-s*9.6*k,0)
            else:
                p.arm(s,k,(39,44,-46),(-22,20,-56),(-15,17,-19),18,.38)
            p.ear(s,-6.4*k,5.8*k)
            p.add('Curl.01'+side(s),-8.2*k,s*3.6*k,0)
        p.hair(-15.6*k,-1.3*k,-2.8*k,q,.6*a)
        p.tail(q,1.13*a,8*k)
        p.attr(Sleep=.998*k,Smile=.0)
    elif name in ('Giggle','Cry','Think'):
        cry=name=='Cry';think=name=='Think'
        g=gate(t,.05,.273,.754,.958)
        beat=sin((4 if cry else 3)*q)
        p.stance(2*k if not think else -5*k,(5+1.7*beat)*g)
        p.rot('Head',((3.8 if cry else -1.9)+beat*(.64 if think else 1.36))*g,(8.7 if think else 3.61*cos(q))*g,(-6 if think else 2.2*b)*g)
        p.rot('Spine',.8*k+(.37 if think else 1.22)*beat*g,-1.64*g)
        p.tail(1.7*q,.8*a,3*k)
        for s in (1,-1):
            p.ear(s,(-9.2 if cry else (6.4*s if think else 4.84))*g,2.1*g)
            sn=side(s)
            if think and s<0:
                p.arm(s,g,(37,52,-9),(28,54,-12),None,18,.5)
            elif cry:
                p.arm(s,g,(17,13,-67),(-14+11*beat,-41+6.4*beat,-47),(-9,-20,-25),8,.14)
            else:
                p.arm(s,g,(4.,14,-65),(-35,-31+3*beat,-41),(-19,-15,-21),-5,.13)
            p.add('Curl.01'+sn,9*g,-s*9.*g,0)
        if cry:
            sob=gate(t,.36,.45,.64,.743);w=gate(t,.16,.26,.72,.85)
            p.attr(Hurt=(1-w)*k,Cry=w*(1-sob),Sob=sob)
        elif think:p.attr(Doubt=k)
        else:p.attr(Laugh=k)
    elif name=='Surprised':
        strong=gate(t,.089,.235,.643,.926)
        p.stance(0.,hit(t,.12,.105)*9.6+hit(t,.481,.122)*6.)
        p.rot('Spine',-4.8*strong)
        p.rot('Head',-4.9*strong+2.8*hit(t,.5,.18),-3.7*strong)
        for s in (1,-1):
            p.arm(s,strong,(53,19,-37),(47,-23,-38),(27,-15,-23),44,1.)
            p.ear(s,12.7*strong)
            p.add('Curl.01'+side(s),13*k,-s*8*k)
        p.tail(2*q,1.31*a,13*strong)
        p.attr(Shocked=strong)
    elif name=='Angry':
        foot=hit(t,.337,.136)+hit(t,.648,.136)
        pound=hit(t,.45,.078)+hit(t,.758,.078)
        p.hips(-4*foot,1.46*k+7.2*pound)
        p.leg(1,12*foot,21*foot);p.leg(-1)
        p.rot('Spine',2.7*k,-2.1*k)
        p.rot('Head',-1.93*k+2.2*pound,3.4*k,-5*k)
        for s in (-1,1):
            p.arm(s,k,(52,37,-19),(-32,22,-48),(-18,12,-6),18,-.62)
            p.ear(s,-6.5*k+5*pound)
        p.tail(2*q,1.1*a,9.5*k)
        p.attr(Angry=k)
    elif name in ('Nod','ShakeHead'):
        p.rot('Head',3*k-6.1*k*cos(q*2.1) if name=='Nod' else -.82*k,1.71*k*sin(q*2.01),14*k*sin(q*2.28) if name!='Nod' else 0)
        p.hair(-4.6*k+3*k*cos(q*2),-1.8*k*sin(q*2),-7*k*sin(q*2.25),q*2,1.3*a)
        if name=='Nod':p.attr(Smile=k,Blink=hit(t,.274,.071)+hit(t,.725,.068))
        else:p.attr(Pout=.96*k)
    elif name in ('TailWag','EarFlap'):
        ears=name=='EarFlap'
        p.rot('Head',-.86*sin(q*2),3*sin(q),3*cos(q))
        for s in (1,-1):p.ear(s,(13.4 if ears else 5.23)*sin(3*q+.24*s)+2.,3.1*cos(3*q-.47*s))
        p.tail(2*q,1.2 if ears else 3.72,up=2.1 if ears else 10.4+6.7*sin(2*q),back=5.31*cos(2*q))
        p.attr(Smile=.78,Blink=hit(t,.5,.045)*.93)
    elif name=='Spin':
        turn=ss(.063,.949,t)
        p.rot('Root',0,0,360*turn)
        p.stance(0,3.82*k)
        p.rot('Head',-2.1*k,-3*k,-10*k*cos(q*.73))
        for s in (-1,1):
            p.arm(s,k,(58,25,-16),(54,14,-17),(22,8,-4),16,.92)
            p.ear(s,7.2*k)
            p.leg(s,18*s*k,5.6*k,1.2*k,7*k)
        p.tail(q,1.68*a,8*k,12*k)
        p.hair(4.3*k,4.1*k,-12*k,2*q,a*1.71)
        p.skirts(0.,7.9*k,0.,-9*k)
        p.attr(Joy=k)
    elif name=='Sleep':
        p.rot('Head',5.35+1.71*sin(q),8+.67*sin(q),-3.2)
        p.rot('Spine',1.9+1.42*sin(q),1.35)
        for s in (1,-1):
            p.ear(s,-8.34-1.7*sin(q))
            p.arm(s,.916,(29,46,-44),(-35,18,-53),(-22,5,-12),0,-.23)
        p.hair(-7,-7.8,1.,q,.5)
        p.tail(q,.34)
        p.attr(Sleep=1.)
    elif name=='Talk':
        p.rot('Head',1.7*sin(3*q)+.63*sin(5*q),2.1*cos(q),4.52*sin(q))
        p.arm(1,k,(48,39,-19),(37,23,-46),(24,4,-18),36,.95)
        p.ear(1,2.1+4.3*sin(2*q))
        for j,v in enumerate(['AA','IH','EE','OU','AA','OH','IH','EE','AA','OH','OU','EE']):
            p.f[v]=max(p.f.get(v,0.),hit(t,.068+j*.078,.063)*(.73+.16*cos(2.5*j)))
        p.attr(Blink=hit(t,.282,.033)+hit(t,.813,.036),BrowUp=.38*(1-cos(2*q)))
    elif name=='Cheer':
        p.stance(0,k*(3.68+3.24*sin(3*q)))
        p.rot('Head',-.41*k+.93*k*cos(3*q),3.2*k)
        for s in (-1,1):
            p.arm(s,k,(29,42,-46),(-14,-41+18*cos(3*q),-43),(-4,-21,-18),0,-.65)
            p.ear(s,6*k+3*a*sin(3*q))
        p.tail(q*2,1.7*a,5*k)
        p.attr(Starry=k)
    elif name=='Point':
        p.rot('Spine',.04,-2.1*k,2.8*k)
        p.rot('Head',-2.6*k,4*k,12*k)
        p.arm(1,k,(62,18,-23),(59,-8,-26),(27,-3,-9),18,.08)
        p.spread(1,-.63*k)
        for j,angle in enumerate([11.9,15.62,21.13]):
            p.put('Index.0'+str(j+1)+'.L',Quaternion(palm_frame(1)[0],angle*k*DEG))
        p.ear(1,6*k)
        p.attr(Smile=k,Look_L=k)
    elif name=='Dance':
        f=sin(q*2);r=cos(q*2)
        p.hips(12*f,6+4.7*cos(4*q))
        p.rot('Spine',1.2,-4.1*f,6*r)
        p.rot('Chest',2.1*cos(4*q),-.76*f,3*r)
        p.rot('Head',-1.72+2.29*cos(4*q-.36),10.3*f,-7*r)
        for s in (-1,1):
            p.leg(s,-8*f*s,19*max(0.,-s*f)**2,3,11.4*max(0.,-s*f)**2)
            p.arm(s,1.,(48,23+s*f*17,-38),(48,4+30*s*f,-31),(20,9+12*s*f,-27),26,.91)
            p.ear(s,6+5.82*cos(4*q+.14*s))
            p.add('Curl.01'+side(s),12.,-s*10.)
        p.tail(2*q,1.68,9.)
        p.hair(1.68,-4*f,-4*r,q*2,1.9)
        p.skirts(0.,3.2,2.5*f,-5*r)
        p.attr(Delight=1.-.92*max(0,-sin(q)),Joy=.92*max(0,-sin(q)))
    elif name=='Pet':
        fl=gate(t,.06,.295,.766,.975)
        lean=sin(q*1.6-.36)*fl
        p.stance(-3*fl,(8.1+3.4*sin(q*2))*fl)
        p.rot('Spine',1.9*fl,1.8*lean)
        p.rot('Head',(2.6+2.55*sin(q*2-.83))*fl,-5.8*fl+3.1*lean,-5.8*lean)
        for s in (1,-1):
            p.arm(s,fl,(24,49,-42),(-38,9,-53),(-19,7,-9),12,-.31)
            p.ear(s,(6.48*sin(2*q+s*.42)-3.61)*fl,-2.1*fl)
        p.tail(q*2,1.83*a,6.2*fl)
        p.hair(-5.7*fl,-4.61*lean,-3.2*lean,2*q,1.29*a)
        p.attr(Content=fl,Smile=(1.-fl)*k)
    elif name in ('Snack','Drink'):
        drink=name=='Drink'
        g=gate(t,.07,.281,.552,.83)
        chew=.5-.5*cos(q*5)
        p.stance(1.3*b,1.4+.83*sin(q*2))
        p.rot('Spine',1.2-1.25*g)
        p.rot('Head',2.7-6.2*g if drink else 2.4+1.2*chew,2.46*b,1.47*cos(q))
        for s in (-1,1):
            p.arm(s,1.,(3,38-31*g,-61),(-36,-9-23*g,-48),(-16,-5-13*g,-19),9.8,-.28+.09*g)
            p.ear(s,1.8*sin(q*2+s*.31)+1.29*g)
            p.add('Curl.01'+side(s),3.1,-4.7*s)
        p.tail(q,.83,1.6)
        if drink:
            p.attr(Sip=g,Smile=.62*(1-g),Blink=hit(t,.8,.049)*.91)
        else:
            val=gate(t,.33,.52,.86,.976)
            p.attr(Munch=val*chew,AA=.44*g*(1-val),Smile=.47*(1.-g)*(1.-val),Joy=val*(1.-chew)*.7)
    elif name in ('Sit','Read'):
        read=name=='Read'
        p.hips(0,74.5+.62*b,0)
        for s in (-1,1):
            p.leg(s,90+3.6*sin(q)*s,1.4+1.4*sin(q)*s,3.9,4.5+2.4*s*sin(q))
            if read:p.arm(s,1.,(5,41,-54),(-34,5,-57),(-11,-4,-22),13.,.58)
            else:p.arm(s,1.,(26,41,-51),(-19,35,-47),(-11,14,-25),12,.73)
            p.ear(s,1.63*sin(q*2+.64*s))
        p.skirts(-9,1.83,1.33*b)
        p.rot('Skirt.F',-46.4+.83*b,0)
        p.rot('Skirt.FL',-39.,-5.53)
        p.rot('Skirt.FR',-39.,5.53)
        p.rot('Spine',.36 if read else -1.91,b)
        p.rot('Head',5.2+1.34*b if read else 1.26*b,1.81*cos(q),3.32*cos(q))
        p.tail(q,1.14,9.3)
        p.hair(3.37,-1.05*cos(q),-.9*b,q,1.03)
        if read:p.attr(LookDown=.86,Look_L=.4*max(0.,cos(q*2)),Look_R=.4*max(0.,-cos(q*2)),Blink=hit(t,.519,.044),Listen=.61)
        else:p.attr(Smile=.58,Blink=hit(t,.33,.044))
    elif name=='Listen':
        p.stance(4.7+1.62*b,3.37+1.65*b)
        p.rot('Head',1.03+1.56*b,5.42+1.92*b,3.4*cos(q))
        p.tail(q,1.1,2.3)
        p.ear(1,6.7+3*sin(2*q),1.45)
        p.ear(-1,-1.96+2.64*cos(q))
        p.attr(Listen=.8,Look_R=.41*max(0.,cos(q)),Blink=hit(t,.74,.04)*.96)
    elif name=='Stretch':
        k=gate(t,.08,.36,.591,.89)
        p.stance(0,5.2*(a-k)+.47*k)
        p.rot('Spine',-3*k,3.82*b*k)
        p.rot('Head',-4.9*k,4.91*k*cos(q),3.12*b*k)
        for s in (-1,1):
            p.arm(s,k,(55,7,-41),(35,-34,-39),(16,-23,-18),-5,.85,True)
            p.ear(s,(6.4+1.31*s)*k)
            p.add('Curl.01'+side(s),17.2*k,-s*15.2*k)
        p.tail(q,a,12*k)
        p.attr(Yawn=k,Sleepy=(a-k)*.62)
    elif name=='Play':
        up=.5-.5*cos(q*2)
        p.stance(3.72*b,2.63+3.87*up)
        p.rot('Spine',1.3,2.9*b,4*cos(q))
        p.rot('Head',-5*up,2.32*b,-1.91*cos(q))
        for s in (-1,1):
            p.arm(s,1.,(8,49-24*up,-56),(-37,28-48*up,-52),(-13,3-9*up,-28),-9,.93)
            p.ear(s,up*6)
        p.tail(2*q,1.45,3)
        p.attr(Delight=.95,LookUp=.51*up)
    return p

def secondary(track,loop,showcase=False):
    """Damped rotational springs. Substeps keep the tips stable at 24 fps."""
    if len(track)<4:return track
    from clearance import fit
    fit(track,loop)
    count=len(track)
    h=np.asarray([p.r.get('Head',I).to_euler('XYZ')[:] for i,p in track])
    b=np.asarray([p.r.get('Spine',I).to_euler('XYZ')[:] for i,p in track])
    z=np.array([(p.l.get('Root',Vector((0,0,0))).z+p.l.get('Hips',Vector((0,0,0))).z)/S for _,p in track])
    h+=b
    turn=np.unwrap(np.array([p.r.get('Root',I).to_euler('XYZ').z for _,p in track]))
    pivot=np.gradient(h,axis=0)
    pivot[:,2]+=np.gradient(turn)*.33
    jerk=np.gradient(np.gradient(z))*.002
    props={}
    for n in specs:
        if n.startswith(('Hair','Curl.','TempleTip','Ahoge.')):
            j=int(n.split('.')[1]) if '.' in n and n.split('.')[1].isdigit() else 1
            props[n]=(4.19-.54*j,.69-.069*j,.56 if n.startswith('Hair') else .41,7.6)
        elif n.startswith('Lace.'):
            props[n]=(5.06,.604,.352,4.8)
        elif n.startswith('Ribbon'):
            props[n]=(3.82 if 'Tail' in n else 4.36,.504,.44,8.4 if 'Tail' in n else 5.7)
        elif n.startswith('Bow.'):
            props[n]=(4.66,.58,.29,4.35)
        elif n.startswith('EarFinTip'):
            props[n]=(4.52,.49,.38,8.9)
        elif n.startswith('Tail.') or n.startswith('Fluke.'):
            props[n]=(3.27 if n.startswith('Tail') else 3.83,.67,.2,7.6)
        elif n.startswith('Skirt.'):
            props[n]=(4.11,.64,.21,4.6)
    names=list(props)
    params=np.asarray(list(props.values()))
    freq=params[:,0:1]*TAU
    damp=params[:,1:2]
    gain=params[:,2:3]
    limit=params[:,3:4]*DEG
    goal=np.asarray([[p.r.get(n,I).to_euler('XYZ')[:] for n in names] for i,p in track])
    force=-gain[None,:,:]*pivot[:,None,:]
    for k,n in enumerate(names):
        if n.startswith('Skirt.'):
            a=SKB.index(n)*pi/4
            force[:,k,:]*=.24
            force[:,k,0]-=jerk*cos(a)*1.2
            force[:,k,1]-=jerk*sin(a)*1.2
        elif n.startswith(('Ribbon','Lace','Bow.')):
            force[:,k,0]-=jerk*(1.18 if 'Tail' in n else .75)
            force[:,k,1]+=(1 if n.endswith('.L') else -1)*jerk*.7
        elif n.startswith('EarFinTip'):
            force[:,k,1]+=(1 if n.endswith('.L') else -1)*jerk*1.9
        elif n.startswith('Ahoge'):
            force[:,k,1]-=jerk*.94
        elif n.startswith(('Tail.','Fluke.')):
            force[:,k,1]+=jerk*.78
        elif n.startswith('Hair'):
            force[:,k,0]-=jerk*1.13
    q=goal[0].copy()
    vel=np.zeros_like(q)
    poses=np.empty_like(goal)
    dt=1./96.
    for it in range(3 if loop else 1):
        for i in range(count):
            dr=4 if i==0 else max(4,4*(track[i][0]-track[i-1][0]))
            old=max(0,i-1)
            if i==0 and it:old=count-1
            for j in range(dr):
                sub=(j+1.)/dr
                tar=goal[old]*(1-sub)+goal[i]*sub+np.clip(force[i],-limit,limit)
                vel+=((tar-q)*freq**2-2*damp*freq*vel)*dt
                q+=vel*dt
            k=1 if loop else min(ss(0,4,i),ss(count-1,count-6,i))
            poses[i]=goal[i]+np.clip(q-goal[i],-limit,limit)*k
    if loop:poses[-1]=poses[0]
    for i,(fr,p) in enumerate(track):
        for j,n in enumerate(names):
            val=poses[i,j]
            if abs(val).max()>.000001 or n in p.r:p.put(n,Euler(tuple(val),'XYZ').to_quaternion())
    return track

