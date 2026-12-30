"""Bake the house-specific gestures using the same skinned Mio rig.
Run with Blender on a saved Mio.blend. The friend's VRM is never an input.
The provided runtime solves the matching poses on the other skeleton.
"""
import sys,os,math,struct,json
from pathlib import Path
import bpy
ROOT=Path(__file__).resolve().parents[1]
BASE=Path(os.environ.get('MIO_DIR',ROOT.parent/'WhaleMaid_Blender')).resolve()
sys.path.insert(0,str(BASE/'source'))
import gltf as gt
from motion import Pose,secondary,make_pose,gate,hit,side,cos,sin,TAU
ACTIONS=[
 ('Whisk','搅拌面糊',96,True),
 ('WashHands','搓搓手',84,True),
 ('WaterPlant','举壶浇花',96,True),
 ('FeedFish','撒鱼食',102,True),
 ('ChooseBook','挑选图书',108,True),
 ('Postcard','读明信片',120,True),
 ('SeaWatch','眺望海面',144,True),
 ('HighFive','伸手击掌',60,False),
 ('Cuddle','抱紧玩偶',96,True),
 ('Bubbles','吹泡泡',100,True),
 ('Cradle','被抱起',96,True),
 ('Catch','接球回传',42,False),
]
def pose(name,t):
    p=make_pose('Idle',t)
    q=t*TAU;b=sin(q);c=cos(q);s2=sin(2*q)
    p.f.clear()
    p.attr(Blink=hit(t,.841,.038))
    if name=='Whisk':
        travel=q*4
        x,y=cos(travel),sin(travel)
        p.stance(-2.2*x,2.46+1.42*sin(travel-.45))
        p.rot('Spine',3.19+.59*y,-1.23*x,-2.14*b)
        p.rot('Head',4.13+1.28*y,1.87*cos(q-.4),-1.59*x)
        p.arm(1,1.,(3,47,-57),(-23,-7,-61),(-13,3,-19),-.7,-.24)
        p.arm(-1,1.,(-10+8.1*x,9+5*y,-67),(-46+x*10,-19-y*12,-49-y*10),(-14,6,-17),-9,-.478+.054*c)
        p.attr(LookDown=.79-.17*c,Smile=.31+.18*b)
        p.tail(q,1.12,1.15)
    elif name=='WashHands':
        p.stance(.96*b,2.44+1.33*sin(q*4))
        p.rot('Spine',3.55+.42*s2,1.36*b)
        p.rot('Head',4.32+1.39*b,1.11*c,1.27*s2)
        for side_id in (-1,1):
            wave=sin(q*6)*side_id
            p.arm(side_id,1.,(-6,35+wave*9,-55),(-48,4+wave*7,-42+side_id*7*c),(-24,-4+wave*6,-9+8*side_id*c),11+22*c,.72)
            p.ear(side_id,3.8*sin(3*q+side_id*.44))
        p.attr(LookDown=.81,Smile=.61+.19*c,Joy=.54*hit(t,.531,.119))
    elif name=='WaterPlant':
        tilt=gate(t,.11,.34,.626,.868)
        p.stance(3.5*b,3.17+1.88*tilt)
        p.rot('Spine',1.9+2.87*tilt,-2.69*tilt,2.01*b)
        p.rot('Head',2.87+2.41*tilt,3.11*c,3.48*sin(q-.24))
        p.arm(1,1.,(1,34-32*tilt,-53),(-24,-6-13*tilt,-60),(-14,-9,-22),15,-.37)
        p.arm(-1,1.,(7,40-16*tilt,-52),(-27,1+9*tilt,-51),(-15,-8,-22),12,-.31)
        p.attr(LookDown=.337+.478*tilt,Smile=.68-.31*tilt)
        p.tail(q,.78,2.23*tilt)
    elif name=='FeedFish':
        scatter=gate(t,.19,.371,.573,.764)
        collect=gate(t,.027,.123,.21,.334)+gate(t,.695,.783,.88,.974)
        p.stance(2.1*b,2.42+1.41*c)
        p.rot('Spine',1.16+3.47*scatter,2.13*b,5.64*scatter)
        p.rot('Head',5.51*collect-4.83*scatter,1.87*sin(q-.4),-4.94*s2)
        p.arm(1,1.,(2,36,-62),(-23,-11,-52),(-14,-5,-23),12)
        p.arm(-1,1.,(-5*(1-scatter),18-36*scatter,-51),(-42+48*scatter,3-24*scatter,-39-21*scatter),(-16,7-14*scatter,-22),13,.82*scatter)
        p.attr(LookDown=.84*collect,LookUp=.65*scatter,Delight=.59*scatter,Smile=.48*(1-scatter))
        p.ear(-1,2.1+3.7*scatter);p.ear(1,1.43*b)
    elif name=='ChooseBook':
        lift=gate(t,.17,.392,.643,.886)
        p.stance(4.66*b,2.+1.7*c)
        p.rot('Spine',.57+3.14*lift,1.26*b,-2.1*c)
        p.rot('Head',-5.77+4.1*b,1.98*c,-11.*sin(q-.528))
        p.arm(1,lift,(15,-9,-62),(-6,-18+21*b,-57),(-7,-9,-22),22,.54)
        p.arm(-1,.61,(25,45,-44),(-26,4,-56),(-21,7,-19),17)
        p.attr(LookUp=.51-.31*b,Look_L=.55*max(0.,b),Look_R=.55*max(0.,-b),Listen=.55)
    elif name=='Postcard':
        close=gate(t,.225,.43,.596,.828)
        p.stance(2.4*b,2.+.81*s2)
        p.rot('Head',4.8-1.5*close,3.27*cos(q),1.82*s2)
        p.rot('Spine',.83+1.23*close,-1.5*cos(q))
        for s in (-1,1):
            p.arm(s,1.,(6,39-14*close,-57),(-26,-5-19*close+s*6*b,-53),(-9,1,-23),13,.35)
        p.attr(LookDown=.66+.21*c,Look_L=.37*max(0.,s2),Look_R=.37*max(0.,-s2),Smile=.55,Blush=.63*close)
    elif name=='SeaWatch':
        high=gate(t,.226,.428,.62,.829)
        p.stance(2.579*c,1.9+1.16*b,1.53*c)
        p.rot('Spine',-.42-1.65*high,.22*b,5.54*sin(q-.41))
        p.rot('Head',-2.48-4.65*high,-2.11*cos(q),12.1*sin(q+.61))
        p.arm(-1,.91*high,(19,22,-59),(-7,-32,-57),(-13,-12,-21),4,.74)
        p.arm(1,.63,(42,46,9),(-5,22,49),(-15,7,11),19)
        p.attr(Smile=.35+.25*b,LookUp=.49*high,Look_L=.51*max(0.,b),Look_R=.51*max(0.,-b))
        p.tail(q,.93,1.48)
    elif name=='HighFive':
        k=gate(t,.017,.227,.731,.974);slap=hit(t,.54,.103)
        p=make_pose('Wave',t)
        p.f.clear()
        p.stance(-5.8*k,1.7+2.7*slap)
        p.rot('Spine',1.+5.1*slap,3.1*k,-2.87*k)
        p.rot('Head',-1.82*k,3.34*k,2.04*slap)
        p.arm(1,k,(27,46,-42),(-10,25,-55),(-6,16,-17),8,.2)
        p.arm(-1,k,(20,8+6*slap,-61),(13,-38+4*slap,-49),(0,-26,-6),0,.93,True)
        p.attr(Happy=gate(t,.319,.453,.753,.927),Delight=.769*k*(1-gate(t,.32,.453,.753,.927)))
    elif name=='Cuddle':
        soft=gate(t,.084,.327,.671,.912)
        p.stance(3.2*b,2.07+1.66*soft)
        p.rot('Spine',1.2+1.97*soft,1.55*b)
        p.rot('Head',1.82+2.41*soft,2.69*b+3.76*soft,3.71*b)
        for s in (-1,1):
            p.arm(s,1.,(8,41-11*soft,-52),(-32,-4-11*soft,-49+7*soft),(-12,-5,-15),17,-.20-.09*soft)
            p.ear(s,2.11*sin(q+.33*s)-3*soft)
        p.f.clear()
        p.attr(Content=soft,Smile=.71*(1-soft),LookDown=.57*(1.-soft))
        p.tail(q,1.28,1.52)
    elif name=='Bubbles':
        hold=gate(t,.042,.228,.617,.882)
        breath=gate(t,.223,.328,.553,.651)
        p.stance(-1.14*b,1.74+1.19*s2)
        p.rot('Head',4.-3.21*hold,2.38*c,2.74*b)
        p.rot('Spine',-.43+2.21*breath,1.31*b)
        p.arm(-1,1.,(4,43-14*hold,-56),(-40,-8-19*hold,-51),(-19,4,-16),17,-.53)
        p.arm(1,.6,(37,49,-19),(-1,35,-52),(-17,27,-15),10,.68)
        p.attr(OU=.84*breath,Sip=.22*breath,Delight=.73*(1.-hold),LookUp=.51*gate(t,.582,.703,.772,.969))
    elif name=='Cradle':
        p.hips(0,2.+2.75*b,-1.2)
        p.rot('Spine',-3.56+1.3*s2,1.47*b)
        p.rot('Head',-3.61+2.1*cos(q-.58),2.32*b,3.45*c)
        for s in (-1,1):
            p.leg(s,48.+s*15.*s2,17.+7.*s*s2,8,11.+6.1*s*c)
            p.arm(s,1.,(23,19+8*c*s,-59),(-17,-8-9*b*s,-63),(-7,2,-22),8,.51)
            p.ear(s,2.3*sin(2*q+.5*s))
        p.skirts(-8.,2.56,1.88*b)
        p.attr(Smile=.62,LookUp=.52+.15*b)
        p.tail(q,1.52,2.5)
    elif name=='Catch':
        p=make_pose('Cheer',t)
        p.f.clear()
        reach=gate(t,0.,.083,.61,.98)
        pull=gate(t,.089,.244,.387,.563)
        toss=hit(t,.57,.17)
        p.stance(0.,1.5+6.75*pull)
        p.rot('Spine',-2.07*pull+5.31*toss,1.62*pull)
        p.rot('Head',5.61*pull-4.3*toss,2.33*b*reach)
        for s in (-1,1):
            p.arm(s,reach,(6,14+29*pull-28*toss,-61),(-26,-2-9*pull-15*toss,-55),(-14,-2,-11),10,.81)
        p.attr(Smile=.54*(1-toss)*reach,Happy=toss,LookDown=.73*pull)
    return p
def make_track(nm,dur):
    seq=[(j+1,pose(nm,j/dur)) for j in range(dur+1)]
    cyc=next(a[3] for a in ACTIONS if a[0]==nm)
    if not cyc:
        seq[0]=(1,Pose());seq[-1]=(dur+1,Pose())
    return secondary(seq,cyc)
def main():
    gt.make_specs()
    out=ROOT/'dev'/'habits.glb'
    src=BASE/'work/Runtime.glb'
    data=(src if src.exists() else BASE/'game/Mio.glb').read_bytes()
    js=struct.unpack_from('<I',data,12)[0];g=gt.G()
    g.gl=json.loads(data[20:20+js]);g.buf=bytearray(data[28+js:])
    rig=next(o for o in bpy.data.objects if o.type=='ARMATURE')
    face=next(i for i,x in enumerate(g.gl['nodes']) if x['name']=='Mio_Face')
    bmap={g.gl['nodes'][j]['name']:j for j in g.gl['skins'][0]['joints']}
    gt.strip=make_track
    gt.FILMS=ACTIONS
    gt.clips(g,rig,face,bmap)
    g.save(out);print("Saved",out,flush=True)
    if '--library' in sys.argv:
        for j,(nm,cn,frames,loop) in enumerate(ACTIONS):
            gt.action(rig,'T%02d_%s   •   %s'%(j+1,nm,cn),make_track(nm,frames),loop,cn+' · '+str(frames)+' 帧 · 24 fps')
        m=bpy.data.texts.get('Mio_Controls.py')
        if m:
            code=m.as_string().replace("('M0','M1','M2','M3',","('M0','M1','M2','M3','T0','T1',")
            m.clear();m.write(code);m.current_line_index=0
        a=next(a for a in bpy.data.actions if a.name.startswith('T01_'))
        rig.animation_data.action=a;rig.animation_data.action_slot=a.slots[0]
        bpy.context.scene.frame_start=1;bpy.context.scene.frame_end=96
        bpy.context.scene.timeline_markers.clear()
        bpy.context.scene.frame_set(1)
        dest=ROOT/'Blender'/'Tide_Actions.blend'
        dest.parent.mkdir(exist_ok=True)
        bpy.context.preferences.filepaths.save_version=0
        bpy.ops.wm.save_as_mainfile(filepath=str(dest),compress=True)
if __name__=='__main__':main()
