"""Evaluate both hands, every baked clip, plus the transition velocities at 24 fps."""
import bpy,os,sys,json
from pathlib import Path
root=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(root/'source'))
from animate import *
from math import degrees
from itertools import combinations
if '--life' in sys.argv:
    sys.path.insert(0,str(root.parent/'TideRoomVR/tools'))
    import habits
make_specs()
def signed(q):
    q=q.normalized()
    return min(q.angle,2*pi-q.angle)
def rest_at(n):return pt(*specs[n][0])
def inspect(name,seq,loop):
    maxvel=0
    extent=0
    swing=0
    flip=0
    ext=None
    worst=None
    n=0
    worst_gap=None
    gap=100.
    for s in [1,-1]:
        sn=side(s)
        a,b,c=['UpperArm'+sn,'Forearm'+sn,'Hand'+sn]
        u,v,d=palm_frame(s)
        old=None
        for fr,p in seq:
            n+=1
            q=p.r.get(c,I)
            amount=degrees(signed(q))
            extent=max(extent,amount)
            velocity=degrees(signed(old.inverted()@q)) if old else 0
            if velocity>maxvel:
                maxvel=velocity
                worst=[sn,fr]
            old=q
            reach=q@v
            bend=degrees(v.angle(reach))
            if bend>swing:swing=bend
            if amount>155.:flip+=1
            t=[]
            for j,lab in enumerate(FINGERS+['Thumb']):
                path=[lab+'.0'+str(i+1)+sn for i in range(3)]
                loc=rest_at(path[0])-rest_at(c)
                joint=I
                row=[]
                for i,key in enumerate(path):
                    joint=joint@p.r.get(key,I)
                    row.append(loc+.54*(joint@rest(key)))
                    loc+=joint@rest(key)
                row.append(loc)
                t.append(row)
            for k in range(4):
                for i in [1,2,3]:
                    for j in [1,2,3]:
                        sep=(t[k][i]-t[4][j]).length
                        space=sep-([4.,3.9,3.81,3.6][k]*(1. if i<3 else .336)+5.351*(1. if j<3 else .338))
                        if space<gap:
                            gap=space
                            worst_gap=[sn,fr,k,i,j]
    result=dict(clip=name,samples=n,angle=round(extent,2),swing=round(swing,2),over_155=flip,velocity=round(maxvel,2),at=worst,thumb_gap=round(gap,2),thumb_at=worst_gap)
    return result
tracks=[(name,strip(name,frames),loop) for name,cn,frames,loop in FILMS]
if '--life' in sys.argv:
    tracks.extend((name,habits.make_track(name,frames),loop) for name,cn,frames,loop in habits.ACTIONS)
out=[inspect(*a) for a in tracks]
print("GESTURES",len(tracks),"MEASUREMENTS",sum(x['samples'] for x in out))
for name in ('angle','swing','velocity','thumb_gap'):
    print(name,[(v['clip'],v[name]) for v in sorted(out,key=lambda v:v[name],reverse=name!='thumb_gap')[:10]])
(root/'work/logs/hand_anatomy.json').write_text(json.dumps(out,indent=2),encoding='utf8')
bad=[a for a in out if a['velocity']>26 or a['angle']>135 or a['thumb_gap']<-.85 or a['swing']>82]
print("inspect",len(bad),[a['clip'] for a in bad],flush=True)
if '--strict' in sys.argv:assert not bad,bad
