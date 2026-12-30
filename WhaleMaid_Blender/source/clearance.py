"""Deflect the forearm and hand away from the moving apron, before export.
All points are authored in the same orthographic reference frame as the rig.
Baked clips work even when no procedural controllers are running in the game.
"""
from math import sqrt,cos,sin
from mathutils import Quaternion, Vector
from limbs import wrist
from rig import specs,side

I=Quaternion((1.,0.,0.,0.))
def pt(v):return Vector((v[0],v[2],-v[1]))
def start(n):return pt(specs[n][0])
def end(n):return pt(specs[n][1])
def smooth(a,b,t):
    u=min(1.,max(0.,(t-a)/(b-a)))
    return u*u*(3.-2.*u)

def garment(p,torso):
    x,z,h=p
    y=-h
    if y<576. or y>856.:return 1000.,Vector()
    if y>=683.:
        z-=2.
        f=-z/max(.0001,sqrt(x*x+z*z))
        t=min(1.,max(0.,(y-682.)/172.))
        yy=y+23.*t**1.62*(1.-f*f)
        apron=12.69*smooth(.52,.704,f)
        rx=min(180.,84.9+.762*(yy-699.),112.+.631*(yy-733.))+apron*.78
        rz=min(155.,71.7+.829*(yy-699.),99.9+.582*(yy-733.))+apron
        slope=.714
    else:
        x,z,h=(torso[0]@(p-torso[1]))
        y=-h
        if y<576.:return 1000.,Vector()
        rx=min(80.,64.+.34*(681.-y))
        rz=min(65.,52.+.26*(681.-y))+6.2*smooth(38.,64.,-z)
        slope=-.23
    length=max(.001,sqrt(x*x+z*z))
    d=max(.0001,sqrt(x*x/rx**2+z*z/rz**2))
    sep=(length-length/d)*(.842 if slope>0. else .97)
    n=Vector((x*rz/rx/length,z*rx/rz/length,slope)).normalized()
    return sep,n if slope>0. else torso[0].inverted()@n

def fit(seqdata,loop):
    for s in (1,-1):
        suf=side(s)
        a,b,c,frill=['UpperArm'+suf,'Forearm'+suf,'Hand'+suf,'Cuff'+suf]
        aa,bb,cc=start(a),start(b),start(c)
        am=start('Spine')
        bm=start('Chest')
        axes=end(c)-cc
        order=['Thumb','Index','Middle','Little']
        digits=[[finger+'.0'+str(j)+suf for j in range(1,4)] for finger in order]
        kin=[]
        for fr,p in seqdata:
            r=p.r
            # Give the lace a share of wrist swing without twisting the sleeve.
            swing=axes.rotation_difference(r.get(c,I)@axes)
            r[frill]=I.slerp(swing,.373)
            spine=r.get('Spine',I)
            chest=spine@r.get('Chest',I)
            origin=am+spine@(bm-am)-chest@bm
            torso=(chest.inverted(),origin)
            upper=chest@r.get('Clavicle'+suf,I)
            shoulder=origin+chest@aa
            fg=r.get(b,I)
            hand=fg@r.get(c,I)
            elbow=bb-aa
            palm=elbow+fg@(cc-bb)
            points=[(elbow+fg@(pt((122.*s,688.,-5.))-bb),27.4),
                    (elbow+fg@(pt((144.*s,728.5,-14.))-bb),29.),
                    (palm+hand@(pt((149.5*s,739.,-16.))-cc),15.35)]
            for j,(u,v,w) in enumerate(digits):
                qa=hand@r.get(u,I)
                qb=qa@r.get(v,I)
                qc=qb@r.get(w,I)
                finger=palm+hand@(start(u)-cc)+qa@(start(v)-start(u))+qb@(start(w)-start(v))+.44*(qc@(start(w)-start(v)))
                points.append((finger,7. if not j else 6.41))
            kin.append((upper,shoulder,points,torso))
        def solve(i,addition):
            fr,p=seqdata[i]
            upper,shoulder,points,torso=kin[i]
            qp=upper@p.r.get(a,I)
            rot=Quaternion(addition.normalized(),addition.length) if addition.length>1.e-7 else I.copy()
            for it in range(5):
                shortest=500.
                for pos,r in points:
                    lever=rot@(qp@pos)
                    sep,n=garment(lever+shoulder,torso)
                    if sep-r<shortest:
                        shortest=sep-r
                        axis=lever.cross(n)
                if shortest>.76:break
                angle=min(.148,(1.12-shortest)/max(30.,axis.length))
                if axis.length<.001:break
                rot=Quaternion(axis.normalized(),angle)@rot
            return rot.to_exponential_map()
        def avg(src,j):
            k=len(src)
            index=lambda i:(i%(k-1) if loop else max(0,min(k-1,i)))
            return sum((g*src[index(j+i-2)] for i,g in enumerate([.085,.227,.376,.227,.085])),Vector())
        first=[solve(i,Vector()) for i in range(len(seqdata))]
        for i,(fr,p) in enumerate(seqdata):
            offset=solve(i,avg(first,i))
            upper=kin[i][0]
            if offset.length<.000001:continue
            q=upper.inverted()@Quaternion(offset)@upper
            p.r[a]=q@p.r.get(a,I)

