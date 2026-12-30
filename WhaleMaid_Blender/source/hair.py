from head import *
TOP='03  ·  Hair  /  刘海与发冠'
LOCKS='04  ·  Waves  /  长发'
SHINE='05  ·  Reflections  /  发丝高光'
AZURE=[(195,'39467f'),(272,'5367a9'),(360,'5265a7'),(417,'515fa0'),(491,'7d83bd'),(555,'4f629d'),(635,'4962a4'),(709,'5975bd'),(772,'7094da'),(829,'8fc3ff')]
def hairpaint(y):
    return grad(AZURE,y)
def longcolor(v):
    return grad([(270,'5367a9'),(408,'5065a7'),(504,'465a9c'),(600,'4d63a6'),(680,'5873b6'),(757,'6e90d4'),(827,'88b9f2')],v)
def capcolor(p):
    return longcolor(p[...,1])
def streak(key,parm,side_,t,yoff=0):
    # Cross sections in the drawing coordinate system. 
    k=cat(key,parm)
    x,y,d,rx,rz,alpha=unpack(k[...,:6])
    alpha=np.deg2rad(alpha)
    xx=np.sin(t);zz=-np.cos(t)
    if k.shape[-1]>6:y=y+k[...,6]*xx
    if k.shape[-1]>7:d=d+k[...,7]*xx**2
    return vec(side_*(x+rx*xx*np.cos(alpha)-rz*zz*np.sin(alpha)),y+yoff,d+rx*xx*np.sin(alpha)+rz*zz*np.cos(alpha))
def strand(o,key,s,w,n=50,m=22,bright=1,root=False,reverse=False,ridge=.02,custom=None,pattern=0,curl=None):
    a,b=grid(N(n,9) if not LOW else max(20,round(n*.61)),N(m,8) if not LOW else max(12,round(m*.621)),False,True)
    theta=b*TAU
    p=streak(key,a,s,theta)
    # Fine sculpture on the mass, with a ridge taper and a long, shallow
    # transition into the roots. Cross sections twist with the flowing locks.
    mid=cat(key,a)
    guide=mid[...,5]*(pi/180.)
    flow=pattern+theta*4.+1.09*np.sin(a*4.17+pattern)
    bulge=.072*np.sin(flow)+.031*np.sin(1.64*flow+.31*np.sin(2.*theta))
    level=bulge*np.maximum(0.,np.sin(a*pi))**.666
    p[...,2]-=np.cos(theta)*level*mid[...,4]*np.cos(guide)
    p[...,0]+=s*(np.sin(theta)*.31*np.cos(guide)+np.cos(theta)*np.sin(guide))*level*mid[...,4]
    if curl is not None:
        # Rotate each section with the centre line at the curling end.
        ks=cat(key,a[:,0])
        tangent=np.gradient(ks[:,:2],axis=0)
        ang=-np.unwrap(np.arctan2(tangent[:,0],tangent[:,1]))*smooth(curl[0],curl[1],a[:,0])
        delta=(p[...,0]*s-ks[:,None,0])
        inner=np.sign(-ang[:,None])*delta
        smallest=smooth(curl[0]+.05,curl[1],a)
        delta*=1.-.53*smallest*smooth(0,16.,inner)
        p[...,0]=s*(ks[:,None,0]+np.cos(ang[:,None])*delta)
        p[...,1]=ks[:,None,1]+np.sin(ang[:,None])*delta
    xx=np.sin(theta)
    col=(hairpaint if root else longcolor)(p[...,1]) if custom is None else custom(p[...,1])
    fac=1.+ridge*np.cos(3.9*xx+3.5*a+pattern)+.013*np.cos(8.5*xx-2.7*a+pattern)
    fac+=.41*level
    fac-=.077*(xx**4)+.033*np.sin(pattern+a*pi*2)*xx
    col=tint(col,fac*bright)
    o.patch(p,col,w(a,p) if callable(w) else w,True,caps=True,flip=(s>0)^reverse)
def filament(o,key,s,poses,width,col,w,back=False):
    p=path(poses,N(len(poses)*6,9))
    P=streak(key,p[:,0],s,(pi-p[:,1] if back else p[:,1]))+arr([0,0,.35 if back else -.35])
    stroke(o,P,width,col,w,raw=True,m=6)

def bangs():
    crown=part('10 • Crown | 发顶',TOP,'hair',2.05)
    # Reduced hairline at the front to make room for the parted fringe.
    k=[(209,2,9,13),(214,50,-36,96),(224,87,-64,139),(245,130,-96,178),(272,161,-123,214),(303,185,-143,237),(341,207,-151,260),(387,222,-128,272),(432,226,-88,276),(479,219,-48,272),(524,190,0,256),(551,137,86,225),(569,37,135,175)]
    k=k[:9]+[(481,220,-48,276),(529,214,27,272),(573,212,95,272),(615,210,129,278),(664,217,151,291),(712,219,165,304),(754,197,181,296),(782,167,188,277),(806,113,203,250),(813,52,214,236),(815,6,222,225)]
    a,b=grid(N(123,68),N(132,74),False,True)
    v,rx,front,back=unpack(cat(k,a))
    phi=b*TAU
    sy=np.sin(phi);cy=np.cos(phi)
    center=40+smooth(390,612,v)*111+smooth(596,823,v)*74
    dep=np.where(cy>0,center-(center-front)*cy,center-(back-center)*cy)
    drift=-8*smooth(500,605,v)+17*smooth(615,704,v)-19*smooth(707,812,v)
    fade=smooth(390,597,v)*smooth(825,752,v)
    streaks=(3.7*np.cos(5*phi+.02*v)+1.7*np.sin(9*phi-.014*v))*fade
    # Recess the buried liner. The old cape-shaped lower skull occluded the
    # independent ringlets. Only the support near the temples stays wide.
    retreat=smooth(435,664,v)
    fall=smooth(654,805,v)
    dep=dep+(smooth(1,-1,cy))*streaks
    dep-=smooth(.42,-1.,cy)*(49*retreat+45*fall)
    rx*=1.-.18*retreat-.28*fall
    v-=fall*18.
    dep+=np.maximum(-cy,0.)*np.cos(phi*15.5-.0137*v+.77)*smooth(235.,411.,v)*3.21
    p=vec(rx*sy+drift-20*smooth(590,746,v)*smooth(.43,1.,sy),v,dep)
    def capW(p):
        return chain(p[...,1],['Head','HairBack.01','HairBack.02','HairBack.03'],[403,541,657,800])
    crown.patch(p,tint(capcolor(p),1+.008*streaks),capW,wrap=True,caps=True,flip=True)
    # No decals on the rear silhouette. Actual locks build the pattern.
    face=part('11 • Silk fringe | 心形刘海',TOP,'hair',1.55)
    lines=part('15 • Filaments | 细发',SHINE,'line')
    def fringeW(t,p):return chain(p[...,1],['Head','Fringe','FringeTip'],[322,420,499])
    key=[(-2,239,-73,18,11,0,0,5),(-10,258,-106,40,17,-2,1,8),(-13,297,-141,54,19,-4,1,9),
         (-12,347,-165,59,20,-4,1,10),(-8,393,-176,58,19,-4,-3,10),(-5,431,-182,54,18,-4,-5,8),
         (-4,464,-184,37,16,1,-8,6),(-1,487,-179,20,10,6,-6,3),(-14,503,-169,.25,.25,12,0,0)]
    key=[(x,y,d,w*(1-.101*smooth(388,479,y)),r,a,b,c) for x,y,d,w,r,a,b,c in key]
    strand(face,key,1,fringeW,61,36,root=True,ridge=.009)
    p=key[:3]+[(-22,366,-161,38,18,-6,3,6),(-24,413,-176,41,16,-1,-1,4),(-19,456,-185,26.1,12,-2,-2,5),(-2,482,-186,16.9,9,-7,-6,3),(13,495,-182,8.8,6,-8,-4,2),(27,501,-176,.18,.14,-7,0,0)]
    # Secondary point in the parted fringe.
    strand(face,p,1,fringeW,55,24,root=True,ridge=.011)
    p2=[(-35,339,-142,27,10,-10),(-46,393,-161,23,14,-10),(-45,441,-172,21,13,-14),(-40,473,-169,15,10,-15),(-23,499,-151,.2,.2,0)]
    strand(face,p2,1,fringeW,29,16,root=True,bright=.98)
    filament(lines,key,1,[(.242,-.65),(.28,-.73),(.368,-.92),(.475,-1.19),(.56,-1.36)],(.03,.5,1.05,.03),'2e3263',lambda p:fringeW(0,p))
    filament(lines,p,1,[(.68,.64),(.756,.46),(.827,.38),(.945,.60)],(.03,.72,.12),'313765',lambda p:fringeW(0,p))
    for s in (1,-1):
        def sideW(t,p):return chain(p[...,1],['Head','Bangs'+side(s)],[360,478])
        main=part('12 • Parted bangs '+out(s)+' | 分缝',TOP,'hair',1.48)
        bang=[(8,241,-72,14,11,2,-2,0),(38,256,-102,33,17,9,-2,4),(65,284,-119,44,22,16,1,8),
              (79,317,-137,50,24,20,2,9),(91,355,-143,48,25,20,2,7),(105,397,-145,42,23,21,1,6),
              (119,433,-139,28,22,23,-4,4),(123,456,-129,15,13,28,-5,2),(127,474,-117,.18,.12,29,0,0)]
        if s<0:
            bang=[(x+7,y+2,d,rx-(3. if rx>4 else 0),r,a,b,c) for x,y,d,rx,r,a,b,c in bang]
        strand(main,bang,s,sideW,54,25,root=True,pattern=.72)
        filament(lines,bang,s,[(.034,-.32),(.093,-.034),(.169,.23),(.228,.62),(.264,.92)],(.04,1.4,1.87,.92,.03),'293264',lambda p:sideW(0,p))
        filament(lines,bang,s,[(.545,-.32),(.62,-.25),(.71,-.22),(.86,-.1)],(.04,.94,.08),'323a6e',lambda p:sideW(0,p))
        def tempW(t,p):return chain(p[...,1],['Head','Temple'+side(s),'TempleTip'+side(s)],[375,483,568])
        temp=part('13 • Temple locks '+out(s)+' | 鬓发',TOP,'hair',1.72)
        lock=[(47,241,-58,16,13,11,0,1),(88,258,-83,41,18,17,1,5),(121,287,-94,45,23,21,2,7),
              (149,330,-97,46,25,29,1,9),(168,388,-90,47,29,35,0,9),(178,442,-88,47,33,36,-3,8),
              (174,490,-88,47,35,30,-6,5),(156,535,-82,41,32,18,0,5),(134,554,-83,25,24,13,-3,4),(99,572,-82,.2,.22,0,0,0)]
        strand(temp,lock,s,tempW,64,30,root=False,bright=.99,ridge=.014,curl=(.67,.94))
        flick=[(139,321,-73,6,6,28),(149,361,-88,12,12,29),(157,404,-100,21,20,30),(156,460,-105,32,23,24),
               (154,507,-103,26.8,23,17),(136,535,-110,18,13,14),(95,549,-119,.15,.2,2)]
        strand(temp,flick,s,tempW,39,23,root=False,bright=1.04,curl=(.54,.92))
        slim=[(151,314,-14,10,14,32),(174,352,-27,21,25,28),(188,394,-41,28,40,29),(196,457,-37,25,39,24),(193,516,-34,22,25,11),(168,561,-35,.23,.18,0)]
        strand(temp,slim,s,tempW,39,20,root=False,bright=.95)
        filament(lines,flick,s,[(.16,-.16),(.31,-.37),(.45,-.53),(.62,-.62)],(.02,.71,.02),'303465',lambda p:tempW(0,p))
        filament(lines,lock,s,[(.53,.71),(.65,.64),(.76,.66),(.905,.63)],(.03,.79,1.03,.04),'292e5a',lambda p:tempW(0,p))
    # Swept little sprout
    o=part('16 • Ahoge | 呆毛',TOP,'hair',1.85)
    plume=[(-3,237,-57),(-3,194,-67),(-6,155,-84),(-27,135,-96),(-61,135,-122),(-101,156,-150),(-124,187,-163),(-126,200,-164),(-123,208,-164)]
    def plumeW(p):
        x,v,d=unpack(p)
        return chain(smooth(0,-126,x)*.72+smooth(212,142,v)*.20,['Ahoge.01','Ahoge.02','Ahoge.03'],[.02,.46,.78])
    tube(o,plume,[6.7,6,10.1,10.2,7.6,8.7,8.,5.7,.22],lambda p:grad([(-126,'5677b1'),(-80,'344985'),(-39,'5467ae'),(-21,'7c8fd0'),(-4,'485f9f')],p[...,0]),plumeW,n=99,m=23,guide=(0,0,1),r2=[6,5.7,8.4,9.5,7.5,7.6,7.8,6.4,.2])

def make():
    bangs()
    if 'waves' in globals():waves()
    import tresses
    tresses.layers()

def hairw(b,s):
    def f(a,p):
        x,y,d=unpack(p)
        return chain(y,['Head']+[b+'.0'+str(i)+(side(s) if s else '') for i in range(1,4)],[410,530,662,790])
    return f
def waves():
    lines=part('25 • Cobalt | 波纹发丝',SHINE,'line')
    # Broad crescent-shaped veil underneath the separate sculpted ringlets.
    under=part('17 • Waterfall | 底层长发',LOCKS,'hair',1.2)
    def fallw(p):return hairw('HairBack',0)(0,p)
    keys=[(370,142,73,147,37),(431,179,76,145,53),(516,186,71,146,64),(598,190,55,156,68),(676,212,61,159,81),(727,211,57,164,72),(781,164,25,198,52),(803,132,7,207,38)]
    t,a=grid(N(48),N(68),False,True)
    y,w,r,d,b=unpack(cat(keys,t));theta=a*TAU
    x=w*np.sin(theta)
    p=vec(x-26*smooth(650,753,y)*smooth(.5,1.,np.sin(theta)),y-14*np.sin(theta)**4*t,d+.15*b*np.cos(theta)**2-r*.54*np.cos(theta)-51*np.sin(theta)**4)
    under.patch(p,lambda q:tint(longcolor(q[...,1]),.77),fallw,True,caps=True,flip=True)
    mid=part('18 • Moon tide | 后发中束',LOCKS,'hair',1.42)
    key=[(1,360,170,81,48,0,0,-8),(0,428,192,112,69,0,0,-25),(3,509,203,122,70,1,0,-27),
         (5,585,208,126,56,1,4,-23),(-9,665,221,115,55,0,4,-18),(-3,722,222,109,60,-1,3,-18),
         (7,776,231,90,46,0,0,-8),(-1,806,224,56,34,-2,-5,-4),(-15,822,215,35,23,0,-4,0),(-46,831,202,.6,.6,0,0,0)]
    strand(mid,key,1,hairw('HairBack',0),79,39,bright=.952,curl=(.71,.95))
    for s in (1,-1):
        hems=part('19 • Sea swell '+out(s)+' | 外卷发',LOCKS,'hair',1.82)
        W=hairw('HairWave',s);WB=hairw('HairInner',s)
        inner=[(79,347,125,51,34,-16,0,-9),(82,430,149,70,59,-16,0,-13),(78,503,166,88,72,-17,0,-12),
               (84,589,178,87,72,-16,-1,-10),(106,663,191,93,75,-16,-4,-12),
               (108,716,202,90,69,-20,-5,-9),(89,758,227,67,66,-15,-4,-6),(85,801,225,37,42,-8,-2,-3),
               (112,818,213,15,20,-8,0,0),(142,801,203,.42,.35,-7,0,0)]
        if s<0:inner=[(x+5,y+(5 if y>650 else 0),d,rx,r,alp,h,k) for x,y,d,rx,r,alp,h,k in inner]
        strand(hems,inner,s,WB,67,30,bright=.986,pattern=2,curl=(.57,.87))
        outside=[(134,355,65,31,43,-39),(166,438,86,60,53,-51),(164,517,83,72,49,-55),
                 (165,590,86,72,52,-54),(186,647,98,82,56,-52),(199,691,125,82,51,-56),
                 (190,743,152,68,51,-43),(195,771,155,38,37,-24),(231,787,151,17,20,-11),(263,777,149,6,8,-9),(269,763,148,.32,.21,-6)]
        if s>0:
            outside[4:]=[(172,641,106,75,56,-52),(171,692,134,72,49,-49),(155,725,155,64,50,-43),(142,755,166,32,34,-34),(116,782,183,15,21,-21),(87,784,195,4,9,-9),(71,773,196,.4,.35,-6)]
        else:
            outside[-3:]=[(232,776,186,18,24,-18),(261,763,205,7,10,-9),(267,741,219,.4,.35,-6)]
        strand(hems,outside,s,W,68,31,bright=.965,pattern=3,curl=(.57,.83))
        # Front face of the wave, tucking beneath the shoulder curls.
        sweep=[(154,405,37,23,40,12),(169,481,29,37,52,18),(169,549,23,42,56,24),
           (169,599,29,46,62,16),(190,649,30,48,67,9),(207,689,44,45,62,9),(220,721,51,36,41,-1),
           (251,743,51,22,29,-9,-12),(282,739,48,11,16,-10,-10),(294,715,47,.36,.4,-10,0)]
        if s>0:
            sweep[4:]=[(181,639,30,46,63,9),(203,665,43,40,52,9),(225,688,54,30,38,0),(253,702,66,19,27,-8),(274,694,79,10,16,-7),(281,679,95,.4,.4,-8)]
        else:
            sweep[-2:]=[(278,729,74,11,16,-10),(289,707,96,.4,.4,-10)]
        sweep=[tuple(k)+(0,)*(7-len(k)) for k in sweep]
        if s<0:sweep=[(x-4,y-(max(0,y-640)/7),d,rx,rz,ang,til) for x,y,d,rx,rz,ang,til in sweep]
        strand(hems,sweep,s,W,62,31,bright=1.016,pattern=.5,curl=(.54,.81))
        filament(lines,sweep,s,[(.24,-.62),(.357,-.58),(.49,-.33),(.57,-.28),(.66,-.42),(.72,-.27)],(.05,.92,.25,.03),'394e89',lambda p:W(0,p))
        # Loose strands, one small and one long open loop on each side.
        loops=part('20 • Ripples '+out(s)+' | 波浪散发',LOCKS,'hair',1.65)
        a=[(181,421,66),(202,485,62),(230,547,83),(265,596,104),(275,651,117),(253,694,130),(223,712,137),(179,695,129)]
        if s<0:a=[(x-8,y-8,d+6) for x,y,d in a]
        else:a=[(x-11,y-24,d+4) for x,y,d in a]
        tube(loops,[(x*s,y,d) for x,y,d in a],[9,8,5.2,6.,5.8,6.5,10,7],capcolor,lambda p:W(0,p),n=72,m=12)
        a=[(172,443,16),(181,545,2),(210,594,8),(266,637,8),(296,681,21),(282,719,35),(241,738,44),(190,711,50)]
        if s<0:a=[(x-30*(y>600),y-6,d) for x,y,d in a]
        if s>0:a=[(172,443,15),(181,545,2),(226,593,8),(274,619,8),(298,652,21),(286,682,39),(251,697,57),(211,668,53)]
        tube(loops,[(x*s,y,d) for x,y,d in a],[12,10,8,9,8.2,9.2,13,7],capcolor,lambda p:W(0,p),n=72,m=13)
        # Fine outer silk arc: the rear side of each lock blends under the veil.
        a=[(162,504,93),(191,556,143),(222,621,192),(236,674,238),(218,727,250),(180,746,230),(145,720,200)]
        if s>0:a=[(x-18,y-19,d-6) for x,y,d in a]
        tube(loops,[(x*s,y,d) for x,y,d in a],[9,8,6.8,7.75,9.8,14,9],lambda p:tint(capcolor(p),.99),lambda p:WB(0,p),n=52,m=13)
        # Curl in front of the shoulder, with a separate blue wash at the point.
        cur=part('21 • Seaglass '+out(s)+' | 肩侧卷发',LOCKS,'hair',1.76)
        key=[(155,466,-25,24,22,17),(158,516,-40,31,29,17),(151,562,-49,33,28,9),
             (132,596,-65,28,23,4),(119,621,-73,21,22,-2),(125,637,-74,14,16,-10,-7),
             (143,646,-74,8,11,-14,-5),(160,641,-72,.42,.28,-4,0)]
        key=[tuple(k)+(0,)*(7-len(k)) for k in key]
        if s<0:key=[(x,y-4,d,rx,rd,ang,b) for x,y,d,rx,rd,ang,b in key]
        def curlcol(y):
            return grad([(502,'38487f'),(545,'465c9e'),(592,'5071bb'),(630,'79a9f0'),(655,'8fc5ff')],y)
        def cw(t,p):
            return chain(p[...,1],['Head','Curl.01'+side(s),'Curl.02'+side(s)],[475,566,635])
        strand(cur,key,s,cw,52,20,custom=curlcol,curl=(.31,.72))
        other=[(136,500,-44,12,14,5),(137,569,-56,26,23,7),(112,609,-63,16,17,-8),(108,635,-64,10,13,-8),(130,657,-65,.22,.25,-4)]
        strand(cur,other,s,cw,31,19,custom=curlcol,bright=.94,curl=(.35,.81))
        filament(lines,key,s,[(.189,-.77),(.30,-.58),(.405,-.51),(.524,-.69)],(.04,.81,.018),'273e74',lambda p:cw(0,p))
