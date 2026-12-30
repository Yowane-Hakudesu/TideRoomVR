"""Sweep secondary, ridged, tapered locks over the crown and nape.
Unlike the underlying solid cap, these have their own tangents and volume
when seen from either side. The heel, edge and filament share deformation.
"""
from hair import *
def layers():
    front=part('22F • Wisps | 前发薄束',TOP,'hair',.87)
    back=part('22R • Breakers | 后发厚束',LOCKS,'hair',1.16)
    back_mid=part('22S • S-waves | 内外层侧发',LOCKS,'hair',.997)
    wisps=part('23 • Ribbons | 散发',SHINE,'fiber',.57)
    fil=part('23B • Ribbon fibers | 发丝边缘',SHINE,'fiber')
    def shape(ob,controls,weight,scale=1.,direction=1,front=False,seed=0,thin=False,threads=.0,light=False):
        n=max(15 if thin else 24,(3 if thin else 4)*len(controls)) if LOW else max(32 if thin else 50,(6 if thin else 9)*len(controls))
        m=(8 if thin else 15) if LOW else (14 if thin else 24)
        t=seq(n)
        params=cat(controls,t)
        x,y,d,width,depth,rot=unpack(params)
        pos=vec(x*direction,y,d)
        # Orientation travels with the tangent, including where the tip turns up.
        ang=rot*(pi/180.)
        direction0=vec(direction*np.sin(ang),.0,(1. if not front else -1.)*np.cos(ang))
        tangent=unit(np.gradient(pos,axis=0))
        across=unit(np.cross(direction0,tangent))
        face=np.cross(tangent,across)
        # Avoid local flips at a bent tip.
        for j in range(1,n):
            if np.dot(across[j],across[j-1])<.0:across[j]*=-1;face[j]*=-1
        width=np.maximum(width,.108)
        depth=np.maximum(depth,.09)
        def sweep(theta,raise_z=0.):
            si=np.sin(theta);co=np.cos(theta)
            slide=np.cos(t[:,None]*5.42+seed+1.7*si)
            ridge=1.+(.092*np.sin(3*theta+slide)+.084*np.sin(5*theta-slide+.2))*np.sin(pi*t[:,None])
            p=pos[:,None]+across[:,None]*(width[:,None]*si)[...,None]
            p+=face[:,None]*((depth[:,None]*ridge+raise_z)*co)[...,None]
            return p
        phi=seq(m,True)[None,:]*TAU
        p=sweep(phi)
        factor=scale*(1.0+.094*np.cos(phi)-.166*np.sin(phi)**4)
        factor=factor*(1.+.028*np.sin(3*phi+seed+t[:,None]*3.41)+.020*np.cos(5*phi-t[:,None]*2.15))
        col=(hairpaint if front else longcolor)(p[...,1])
        if light:col=mix(col,'8cc1ff',.571*smooth(584,660,p[...,1]))
        col=tint(col,factor)
        dist=np.cumsum(np.r_[0,norm(np.diff(pos,axis=0))])/630.
        uv=np.stack(np.broadcast_arrays(phi/TAU,1.-dist[:,None]),-1)
        ob.patch(p,col,weight,True,caps=True,flip=True,uv=uv)
        if threads:
            for j in range(1 if LOW else 2):
                t0=(.72 if j==0 else -.46)+(.2 if j==0 else .092)*np.cos(2.9*t+seed)
                f=sweep(t0[:,None],1.12)[:,0]
                tone=.752 if j==0 else 1.192
                a=clip(np.sin(pi*t))**1.72
                stroke(fil,f,1.026*threads*a,lambda p:tint((hairpaint if front else longcolor)(p[...,1]),tone*scale),weight,raw=True,m=6)
    def fw(p):return chain(p[...,1],['Head','Fringe','FringeTip'],[322,420,499])
    def center(p):return hairw('HairBack',0)(0,p)
    # Two sweeping points in front of the broad central bang and a stray tip.
    shape(front,[(-11,272,-110,4,3,-7),(-19,327,-170,16,6,-9),(-23,379,-187,19,7,-12),
          (-23,414,-194,16,7,-8),(-13,459,-198,11.6,5.6,2),(-3,480,-194,8.,4.5,7),(16,495,-188,4.6,2.5,9),(28,500,-179,.16,.1,12)],fw,.968,front=True,threads=.7)
    shape(front,[(1,291,-130,7,4,7),(19,329,-165,16,7,14),(29,385,-182,21,9,12),
          (32,417,-180,18,8,14),(29,451,-180,12.4,7,11),(16,482,-180,7,4,7),(-6,504,-170,.17,.09,5)],fw,.943,front=True,seed=1.24)
    shape(wisps,[(-42,328,-138,.51,.33,-12),(-54,369,-172,5,4,-21),(-57,401,-184,5.6,4.2,-22),
          (-53,447,-187,5,3.8,-16),(-41,475,-181,3.4,3.1,-13),(-21,498,-164,.15,.1,0)],fw,.997,front=True,thin=True)
    # Central long posterior locks. Depth staggering keeps small islands of
    # negative space around the turning points and exposes the wavy underlayer.
    shape(back,[(-9,238,159,12,7,0),(-17,292,218,55,18,-4),(-21,366,246,69,26,-6),
          (-6,447,254,71,28,0),(7,532,254,57,24,3),(14,601,255,53,30,0),
          (-9,670,265,54,34,-4),(-25,724,274,58,37,-6),(-13,772,262,43,30,-4),
          (-6,802,250,23,18,-3),(-11,821,234,11,12,-6),(-36,835,208,.21,.18,-11)],center,.994,seed=-1,threads=1.2)
    shape(back,[(-14,280,210,6,4,-6),(16,357,250,33,17,3),(23,432,264,41,17,6),
          (22,494,270,39,20,5),(13,549,270,27,18,1),(-3,606,279,17,13,-2),
          (0,646,293,12,9,2),(25,681,289,.31,.16,6)],center,.969,seed=1.3,threads=.84)
    for s in (-1,1):
        def side_w(p):return chain(p[...,1],['Head','Bangs'+side(s)],[360,478])
        def temple(p):return chain(p[...,1],['Head','Temple'+side(s),'TempleTip'+side(s)],[375,483,568])
        def shoulder(p):return chain(p[...,1],['Head','Curl.01'+side(s),'Curl.02'+side(s)],[475,566,635])
        def inner(p):return hairw('HairInner',s)(0,p)
        def outer(p):return hairw('HairWave',s)(0,p)
        shape(front,[(52,281,-101,7,4,14),(76,322,-156,22,7,18),(91,357,-163,24,9,19),(103,399,-162,21,10,18),
              (116,437,-155,14,8,14),(124,461,-139,6.8,5,17),(127,478,-118,.12,.11,21)],side_w,1.,s,True,s*.64,threads=.94)
        shape(front,[(123,291,-102,11,7,27),(151,340,-117,26,12,32),(172,405,-116,32,16,39),(178,468,-112,31,16,42),
              (166,516,-113,27,14,34),(149,543,-119,17,10,29),(126,555,-111,8,6,24),(104,560,-96,.11,.13,16)],temple,.964,s,True,s+.18,threads=.84)
        shape(wisps,[(100,304,-123,3,2,32),(126,349,-142,7,4,31),(134,390,-144,9.5,5.5,29),
              (139,432,-143,8.9,6,27),(136,465,-131,5.8,4,24),(128,486,-125,.22,.2,19)],temple,.973,s,True,1.6,thin=True)
        shape(wisps,[(180,382,-72,4,3,36),(205,426,-74,13,7,43),(212,475,-70,14,8,46),
              (201,519,-80,11,7,52),(184,545,-86,7,5,39),(158,566,-91,.11,.095,19)],temple,.971,s,True,s*3.81,thin=True)
        shape(wisps,[(157,508,-47,3,3,3),(164,551,-64,11,7,11),(148,582,-79,10,6,17),
              (126,610,-94,8.1,5,11),(121,625,-94,7,4,-8),(135,643,-89,.15,.15,-14)],shoulder,.997,s,True,.51,thin=True,light=True)

        tip=11*s
        shape(back,[(29,251,166,13,8,12),(63,302,207,39,19,18),(78,374,234,51,26,21),(94,450,231,60,31,26),
             (91,533,225,65,36,21),(73,596,235,62,37,16),(65,652,249,56,43,11),
             (81,702,249,46,44,18),(100,758,247,40,36,24),(93,798,240,27,25,25),(69+tip,816,226,13,13,22),
             (45+tip,808,213,.16,.13,17)],inner,.966,s,False,s*2.81,threads=1.23)
        shape(back,[(102,285,160,17,9,29),(145,367,182,38,18,47),(164,436,174,44,26,50),(159,521,176,58,31,46),
             (139,590,185,59,37,38),(146,658,199,55,38,37),(170,710,196,49,35,44),
             (164,751+tip,208,32,27,48),(148,788+tip,201,19,18,39),(153,812+tip,193,.19,.18,31)],inner,.997,s,False,s*1.99,threads=1.23)
        shape(back_mid,[(83,266,128,5,6,27),(110,306,186,15,13,26),(121,351,218,20,13,32),
             (117,425,238,21,19,21),(108,463,242,19,18,24),(119,518,221,14,14,31),
             (140,556,210,6,10,37),(151,591,215,.23,.14,42)],inner,.981,s,False,2.61)
        shape(wisps,[(58,496,238,4,3,26),(41,546,265,13,10,15),(48,608,274,16,12,13),
             (65,655,278,19,11,19),(63,714,285,13,10,22),(60,749,276,8,7,19),
             (69+tip,784,258,.22,.13,21)],inner,.985,s,False,2.83,thin=True)
        shape(back_mid,[(164,305,41,8,9,76),(192,354,64,25,17,83),(206,409,85,27,18,89),
             (202,492,109,35,23,87),(190,546,114,41,27,80),(199,608,105,40,28,78),(220,665,96,34,22,85),
             (222,716-tip,111,25,17,86),(211,748-tip,128,12,11,77),(186,760-tip,137,.15,.09,67)],outer,.958,s,False,.65*s,threads=.82)
        shape(wisps,[(174,391,0,4,4,81),(202,468,14,11,12,86),(221,516,33,12,9,84),
             (223,558,53,9,8,77),(212,599,56,7,6,79),(201,641,53,.13,.17,70)],outer,1.016,s,False,.39,thin=True)
        shape(wisps,[(158,505,166,4,3,53),(186,576,161,9,6,63),(197,628,178,13,9,62),(217,681,196,13,9,58),(208,729,207,9,7,57),
             (188,748,213,7,6,51),(166,762,219,.13,.1,49)],inner,.974,s,False,.68,thin=True)
        shape(wisps,[(161,477,14,3,3,30),(184,534,-14,11,8,21),(201,594,-19,17,10,27),(202,636,-26,14,9,27),
              (211,680-tip,-18,9,7,33),(232,703-tip,-4,6,4,43),(249,707-tip,11,.14,.1,46)],outer,.989,s,True,1.396,thin=True)
    # Floating threads rising a little above the Ahoge in the same three joints.
    def crest_w(p):
        x,v,d=unpack(p)
        return chain(smooth(0,-126,x)*.72+smooth(212,142,v)*.20,['Ahoge.01','Ahoge.02','Ahoge.03'],[.02,.46,.78])
    crest=[(-3,224,-62),(-3,177,-79),(-14,144,-100),(-45,130.9,-119),(-81,141.2,-143),(-108,166,-161),(-125.3,194,-169),(-123,207,-164)]
    stroke(fil,crest,[.15,1.5,1.38,1.07,1.4,1.23,.54,.08],'899fde',crest_w,n=89,m=7)


def luster():
    """Trace pearl accents onto the *outer* lock at the root. No always-facing
    planes, images or decal projection in the game. All vertices use Head."""
    from mathutils.bvhtree import BVHTree
    verts=[];faces=[]
    for ob in parts:
        if ob.style not in ('hair','fiber') or ob.group==SHINE:continue
        p=ob.pos()
        if p[:,1].min()>385:continue
        q=len(verts)
        verts.extend(p.tolist())
        faces.extend([[q+i for i in f] for f in ob.fs if min(p[i,1] for i in f)<390])
    skin=BVHTree.FromPolygons(verts,faces)
    out=part('14 • Glints | 碎浪珠光',SHINE,'luster')
    for back in [False,True]:
        d=1 if back else -1
        items=[]
        if not back:
            items=[(-31,346,9.4,20.2,-1.22),(-20,346,7.1,14.1,-.32),(-1,347,5.93,10.54,.18),(18,342,3.47,6.3,.84),
                  (-53,344,2.26,7.06,-1.6),(-101,332,5.8,10.2,-3.6),(-90,337,2.57,6.04,-2.1),
                  (71,332,5.31,10.4,4.5),(79,336,4.01,6.32,3.46),(63,332,1.73,4.53,2.01)]
        for s in (-1,1):
            for x,y,rx,ry,til in ([(140,327,10.,18.,7.),(130,337,7.32,12.2,3.81),(113,344,3.6,6.,1.8),(99,345,2.81,4.5,.5)] if back else [(140,305,8.,18.,9.03),(128,313,6.37,10.21,4.2),(116,316,2.27,6.32,2.5)]):
                items.append((s*x,y,rx,ry,s*til))
        for j,(x0,y0,rx,ry,til) in enumerate(items):
            def source(a,b):
                ripple=1.+.074*np.sin(5.89*b+1.61*a)+.031*np.cos(7.*a+2.*b)
                x=x0+rx*a*ripple+til*b
                y=y0+ry*b+.12*a
                z=np.empty_like(x)
                for i,(xx,yy) in enumerate(zip(x.ravel(),y.ravel())):
                    point=skin.ray_cast((xx,yy,d*600.),(0,0,-d),1198.)[0]
                    assert point is not None,(xx,yy)
                    z.flat[i]=point.z+d*(1.33+.41*clip(1.-a.flat[i]**2-b.flat[i]**2))
                return vec(x,y,z)
            n=N(27,16) if rx>5 else N(20,12)
            m=N(10,6) if rx>5 else N(6,4)
            u,v=grid(m,n,False,True);v=v*TAU;u=.006+u*.994
            p=source(u*np.cos(v),u*np.sin(v))
            col=grad([(0.,'abb8ea'),(.77,'96a9e4'),(1.,'889cdb')],u)
            out.patch(p,tint(col,1. if rx>6 else .972),'Head',True,caps=False,flip=back)

