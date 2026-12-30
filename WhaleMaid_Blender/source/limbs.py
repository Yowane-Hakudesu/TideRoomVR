from outfit import *
ARMS='12  ·  Sleeves  /  衣袖'
HANDS='13  ·  Hands  /  双手'
FEET='14  ·  Stockings & shoes  /  丝袜与鞋'
FINGERS=['Index','Middle','Ring','Little']
def wrist(s,x,v,d):
    a=.496
    return vec(s*(143+x*cos(a)+v*sin(a)),727-x*sin(a)+v*cos(a),-14+d-.174*v)
def palm_axes(s):
    """Unit radial (index/thenar), distal (long finger), dorsal (nail) axes.
    The neutral forearm is pronated just past palms facing the thighs.
    Deliberately no negative bone scales and no post-export hand swap.
    """
    a=.496
    radial=arr([s*cos(a),-sin(a),0.])
    finger=unit(arr([s*sin(a),cos(a),-.174]))
    dorsal=unit(arr([.174*s*sin(a),.174*cos(a),1.]))
    roll=105.*pi/180.
    return (radial*cos(roll)-dorsal*sin(roll),finger,
            radial*sin(roll)+dorsal*cos(roll))
def palm_point(s,x,v,d):
    u,f,n=palm_axes(s)
    return arr([s*143.,727.,-14.])+np.asarray(x)[...,None]*u+np.asarray(v)[...,None]*f+np.asarray(d)[...,None]*n
def finger_local(j):
    # MCP, PIP, DIP, fingertip. Fingers are naturally bent at rest.
    if j==4:return arr([[9.68,7.73,-2.02],[15.57,13.183,-5.07],[19.21,19.84,-8.12],[18.38,26.42,-10.36]])
    x=[11.24,3.78,-3.83,-11.32][j]
    b=[.37,2.42,.96,-2.36][j]
    return arr([[x*.889,14.68+.11*b,.12],[x*1.04,23.22+.35*b,-.687],[x*1.09,29.74+.655*b,-3.34],[x*1.06,34.52+b,-8.186]])
def digitchain(s,j):return palm_point(s,*unpack(finger_local(j)))
def arms(s):
    sn=side(s)
    def W(p):
        x,y,d=unpack(p)
        q=.46*(x*s-85)+.889*(y-617)
        return chain(q,['UpperArm'+sn,'Forearm'+sn,'Hand'+sn],[45,83,124])
    def aw(p):
        x,y,d=unpack(p)
        return chain(.46*(x*s-85)+.889*(y-617),['UpperArm'+sn,'Forearm'+sn],[43,83])
    fore='Cuff'+sn
    cuff=part('63 • Cuffs '+out(s)+' | 袖扣',ARMS,'satin',1.38,fore)
    o=part('62 • Puff sleeve '+out(s)+' | 泡泡袖',ARMS,'fabric',1.6)
    trim=part('64 • Piping '+out(s)+' | 袖口金线',ARMS,'gold',.29,fore)
    lace=part('65 • Frill '+out(s)+' | 袖口褶边',ARMS,'lace',1.03,fore)
    keys=[(62,606,3,11,13),(74,613,2,25,25),(87,622,2,31,31),(95,641,0,32,31),
          (105,659,-1,31,31),(112,668,-3,27,27),(114,672,-4,28,29),(116,679,-5,26,27),
          (120,686,-6,28,27),(129,697,-7,29,29),(134,707,-9,26,26),(136,714,-11,21,23),(140,720,-12,18,18)]
    t,a=grid(N(66,34),N(54,25),False,True);a*=TAU
    x,v,d,r,rz=unpack(cat(keys,t))
    dv=np.gradient(v,axis=0);dx=np.gradient(x,axis=0)
    # Wide upper sleeves, twin gathers at the elbow
    al=.485+.12*np.cos(t*4.71)
    f=(.32+.36*np.cos(t*7.28)+.69*smooth(.65,1,t))*np.cos(8*a+3*t)
    u=(r+1.31*f)*np.sin(a)
    p=vec(s*(x+u*np.cos(al)),v-u*np.sin(al),d-(rz+f)*np.cos(a))
    c=tint(grad([(602,'1f1c45'),(642,'2e305f'),(667,'303061'),(682,'24234d'),(700,'2c2c57'),(727,'29244b')],v),.97+.041*f)
    o.patch(p,c,aw,True,caps=True,flip=s>0)
    for y,off,rx,rz in [(-20,1,27,27),(-5,0,24,24)]:
        a=seq(N(54,28),True)*TAU
        stroke(trim,wrist(s,rx*np.sin(a),y,-rz*np.cos(a)),.96,'f6c48e',fore,raw=True,loop=True,m=6)
    a,b=grid(N(16,9),N(46,23),False,True)
    q=TAU*b
    y=-21+17.3*a
    r=26.6-3.32*a+1.46*np.sin(pi*a)**.33
    p=wrist(s,r*np.sin(q),y,-r*np.cos(q))
    rim=grad([(-20,'363260'),(-16,'312d58'),(-6,'23224c'),(0,'302c59')],y)
    # Turn the cuff inside out into a narrow shirred opening around the wrist.
    a,b=grid(N(12,8),N(46,23),False,True)
    q=TAU*b
    y=-3.62-8.75*a**1.4+1.12*np.sin(pi*a)*np.cos(q*9.)
    r=23.24-14.53*a+.95*np.sin(pi*a)*np.cos(q*9.)
    inner=wrist(s,r*np.sin(q),y,-r*np.cos(q))
    c=tint(grad([(0,'29204c'),(.31,'1d1a37'),(.64,'8d778e'),(.83,'eee1e2'),(1.,'d2b8c5')],a),.938+.066*np.cos(9.*q))
    cuff.patch(np.concatenate([p,inner]),np.concatenate([rim,c]),fore,True,caps=True,flip=s>0)
    for a in [-.76,.1,.96]:
        jewel(trim,wrist(s,26*np.sin(a),-11,-26*np.cos(a)),1.76,'ffe3ad',fore,10)
    t,a=grid(N(19,9),N(144,90),False,True);a*=TAU
    rad=20.5+6.22*t+2.13*np.cos(10*a)*t+2*np.sin(pi*t)
    p=wrist(s,rad*np.sin(a),-7.8+12.13*t-2*t*t*(1.-np.cos(10*a)),-rad*np.cos(a))
    q=wrist(s,(rad-2.72)*np.sin(a),-7.8+12.13*t-2*t*t*(1.-np.cos(10*a)),-(rad-2.72)*np.cos(a))
    col=tint('fff4f3',.974+.049*np.cos(10*a))
    lace.patch(np.concatenate([p,q[::-1]]),np.concatenate([col,col[::-1]]),fore,True,flip=s>0)
    a=seq(N(160,90),True)*TAU
    q=26.97+2.13*np.cos(10*a)
    stroke(lace,wrist(s,q*np.sin(a),4.19-2*(1.-np.cos(10*a)),-q*np.cos(a)),.907,'edd8da',fore,raw=True,m=6,loop=True)
    stroke(lace,wrist(s,q*np.sin(a),1.44-2*(1.-np.cos(10*a)),-q*np.cos(a)),.653,'d9bcaa',fore,raw=True,m=6,loop=True)
def hands(s):
    sn=side(s);hand='Hand'+sn
    palm=part('66 • Palm '+out(s)+' | 手掌与掌垫',HANDS,'skin',.906,hand)
    fingers=part('67 • Fingertips '+out(s)+' | 三节手指',HANDS,'skin',.59,hand)
    details=part('67B • Phalanges '+out(s)+' | 指节与甲面',HANDS,'skin',.0,hand)
    t,b=grid(N(34,24),N(40,24),False,True)
    v,r,d=unpack(cat([(-11.1,.51,.4),(-10.11,6.2,5.63),(-8.6,9.,8.18),(-5.7,11.3,10.81),(-1,11.72,10.82),(4.91,13.28,10.24),(9.92,15.87,10.59),(14.2,16.1,9.83),(17.8,14.89,8.12),(19.82,12.4,5.43),(20.98,6.9,2.98),(21.34,1.3,.36)],t))
    a=b*TAU
    x=r*np.sin(a)
    # Slight heel and thumb mound, scalloped interdigital webs on the distal edge.
    z=-d*np.cos(a)
    z+=np.maximum(np.cos(a),0.)*(1.59*np.exp(-(x/7.4)**2-((v-13.41)/5.41)**2)-2.26*np.exp(-((x-9.)/6.6)**2-((v-11.16)/7.68)**2))
    v+=.739*np.cos((x-4.)*.83)*smooth(14.,20.,v)
    p=palm_point(s,x,v,z)
    co=grad([(-9,'e99c8d'),(3,'f9ceb9'),(9,'ffead5'),(14,'fff0de'),(19,'ffe6d4'),(21.4,'ffddcb')],v)
    palm.patch(p,co,hand,True,caps=True,flip=s>0)
    joint=part('66B • Wrist '+out(s)+' | 腕部',HANDS,'skin',.035,'Forearm'+sn)
    a,b=grid(N(15,10),N(28,18),False,True)
    v,rad=unpack(cat([(-18,11.45),(-11,11.24),(-3.,10.96),(.2,10.93),(4.41,9.48),(7.35,6.48),(8.973,.36)],a))
    p=wrist(s,rad*np.sin(TAU*b),v,-rad*np.cos(TAU*b))
    joint.patch(p,grad([(-18.,'c58d7d'),(-9.,'eeb1a2'),(-3.,'f9c9b6'),(6.,'ffe6d6')],v),'Forearm'+sn,True,caps=True,flip=s>0)
    # Each finger has its own knuckle, pad and rounded tip.
    for j in range(5):
        name=(FINGERS+['Thumb'])[j]
        points=finger_local(j)
        thumb=j==4
        weight=[hand,name+'.01'+sn,name+'.02'+sn,name+'.03'+sn]
        def w(t):return chain(t,weight,[-.076,.192,.506,.851])
        r=5.397 if thumb else [4.23,4.281,4.09,3.79][j]
        q=seq(20 if LOW else 34)
        # Shape the last few stations as a hemispherical pad.
        t=q-.052*np.sin(q*2*pi)
        t=clip(.52*q+.48*t)
        t[-5:]=[.85,.914,.96,.987,1.] if not LOW else [.806,.878,.937,.981,1.]
        t=np.sort(t)
        loc=cat(points,t)
        tangent=unit(np.gradient(loc,axis=0))
        across=unit(np.cross(tangent,[0,0,1.]))
        towards=unit(np.cross(tangent,across))
        ang=TAU*seq(14 if LOW else 20,True)
        curve=interp([(0,.85),(.193,1.),(.305,1.019),(.407,.934),(.526,.913),(.621,.945),(.704,.917),(.766,.903),(.837,.936),(.898,.839),(.947,.64),(.985,.31),(1,.043)],t)[...,0]
        rr=r*curve[:,None]
        P=loc[:,None]+across[:,None]*(rr*np.sin(ang))[:,:,None]+towards[:,None]*((rr*1.061)*np.cos(ang))[:,:,None]
        x,y,d=unpack(P)
        c=grad([(0.,'fcd6c3'),(.17,'ffe4d2'),(.37,'ffeadb'),(.52,'ffefdf'),(.66,'ffdeca'),(.814,'ffe5ce'),(.992,'ffc5ac')],t[:,None])
        shade=np.maximum(.0,np.cos(ang))
        groove=np.exp(-((t[:,None]-.35)/.041)**2)+.84*np.exp(-((t[:,None]-.66)/.038)**2)
        c=mix(c,'e59883',groove*(.091+.164*shade[None,:]**2))
        fingers.patch(palm_point(s,x,y,d),c,w(t[:,None]),True,caps=True,flip=s>0)
        # A short crease across the palm side at the folding joint.
        for u in [.331,.647]:
            q=seq(10 if LOW else 16)
            v=u-.021*np.sin(q*pi)
            phi=(q-.5)*1.448
            center=cat(points,v)
            ty=unit(cat(points,v+.001)-cat(points,v-.001))
            tx=unit(np.cross(ty,[0,0,1.]))
            tz=unit(np.cross(ty,tx))
            sx=r*(1.025 if u<.4 else .961)
            d=center+sx*(tx*np.sin(phi)[:,None]+1.077*tz*np.cos(phi)[:,None])
            stroke(details,palm_point(s,*unpack(d)),.19*np.maximum(0.,np.sin(pi*q))**.75,'f2ae9f',w(v[:,None]),raw=True,m=5)
        # Simplified pale nail follows the distal phalanx, on the dorsal side.
        nail_weights={}
        def nail(x,y):
            q=.829+.094*y
            nail_weights.update(w(q))
            p0=cat(points,q)
            ty=unit(cat(points,clip(q+.006))-cat(points,clip(q-.006)))
            tx=unit(np.cross(ty,[0,0,1.]))
            tz=unit(np.cross(ty,tx))
            cuticle=clip(1.-x*x-y*y)
            radius=r*np.interp(q,t,curve)
            z=radius*1.061*np.sqrt(clip(1.-.382*x*x))+.071+.142*cuticle**.53
            p0=p0+(.618*radius*x)[...,None]*tx-z[...,None]*tz
            return palm_point(s,*unpack(p0))
        disk(details,nail,'ffeddf',nail_weights,n=24,m=6,flip=s>0)

def legs(s):
    sn=side(s)
    thigh,knee,foot,toe=[k+sn for k in ('Thigh','Shin','Foot','Toe')]
    def W(p):
        x,y,d=unpack(p)
        return chain(y,[thigh,knee,foot],[784,839,927])
    def sockW(p):
        return chain(p[...,1],[knee,foot],[896,925])
    def shoeW(p):
        return chain(p[...,2],[toe,foot],[-52,-23])
    x=s*49
    leg=part('68 • Leg '+out(s)+' | 腿',FEET,'skin',1.31)
    ring(leg,[(704,32,37,0,s*37),(743,39,43,-2,s*40),(776,38,37,-5,s*42),(805,34,34,-7,s*45),(821,33,32,-8,s*46),(842,33,33,-4,s*47),(875,32,32,0,x),(894,30,30,1,x),(913,28.4,27,1,x),(921,25,24,1,x)],lambda p:grad([(742,'f3baac'),(827,'ffdbcb'),(886,'ffe7da'),(904,'f8c8b6'),(919,'ecac9f')],p[...,1]),W,n=38,m=42)
    bloom=part('69 • Bloomers '+out(s)+' | 衬裤',FEET,'lace',1.)
    ring(bloom,[(691,33,41,2,s*30),(713,47,56,0,s*36),(753,46,49,-3,s*39),(776,42,42,-5,s*42),(783,38,39,-6,s*44)],'e4d8e7',lambda p:chain(p[...,1],['Hips',thigh],[706,752]),n=27,m=12)
    sock=part('70 • Socks '+out(s)+' | 白袜',FEET,'lace',1.08)
    ring(sock,[(897,29,30,1,x),(900,32,31,1,x),(905,31.2,31,1,x),(912,29.8,31,0,x),(917,29.5,34,-3,x),(923,28.5,38,-7,x),(929,27,40,-10,x)],lambda p:grad([(894,'f0dce8'),(904,'fff9fd'),(919,'fff8fa'),(927,'ebdfea')],p[...,1]),sockW,n=38,m=15)
    detail=part('71 • Sock bands '+out(s)+' | 袜边',FEET,'thread')
    a=seq(N(46,20),True)*TAU
    for v,r,c in [(899,1.44,'edab9e'),(902,1.01,'ffd6cd'),(906,.71,'e7d9ed')]:
        stroke(detail,vec(x+31.76*np.sin(a),v+.96*np.cos(a),1-31.1*np.cos(a)),r,c,sockW,raw=True,loop=True)
    shoe=part('72 • Mary Janes '+out(s)+' | 圆头皮鞋',FEET,'satin',1.7)
    sole=part('73 • Soles '+out(s)+' | 鞋底鞋跟',FEET,'fabric',1.03)
    clasp=part('74 • Buckles '+out(s)+' | 星形鞋扣',FEET,'gold',.72)
    # Heel, non-slip sole, raised vamp and shoe opening
    def turnfoot(t,a,p):
        return turn(p,(x,0),(0,2),s*.084)
    ring(sole,[(930,32,44,-13,x),(938,33,45,-13,x),(943,30.7,43,-13,x),(944.6,27,39,-13,x)],'16162e',shoeW,n=38,m=10,fn=turnfoot,pow=.78)
    ring(sole,[(936,29,15,15,x),(943,28.5,15,15,x),(946,25,14.5,15,x)],'171525',foot,n=24,m=8,pow=.49,fn=turnfoot)
    ring(sole,[(939,28,21,-34,x),(944,27,19,-34,x),(946,21,14,-34,x)],'201c37',shoeW,n=27,m=7,pow=.77,fn=turnfoot)
    t,b=grid(N(24),N(54),False,True)
    a=TAU*b
    # Inner rim to convex toe cap
    k=cat([(26,29,-3,915),(31,33,-2,913),(32,38,-5,916),(33.2,45,-10,920),(33.4,47,-12,927),(32,46,-13,934),(30,44,-13,940)],t)
    r,rd,dc,y=unpack(k)
    raisev=smooth(.03,1,np.cos(a))*11.6*(1-smooth(.12,.72,t))
    px=x+r*spow(np.sin(a),.86)
    p=turnfoot(t,a,vec(px,y+raisev,dc-rd*spow(np.cos(a),.86)))
    col=grad([(910,'161634'),(920,'282859'),(928,'32366a'),(934,'252350'),(941,'1d1a39')],p[...,1])
    shoe.patch(p,col,shoeW,True,flip=True)
    # The satin instep strap crosses the white sock.
    t,b=grid(N(30),N(9),False,True)
    x1=t*2-1
    p=turnfoot(t,b,vec(x+31.2*x1,913.6+6.7*x1**2+2.75*np.sin(TAU*b),-1-34.2*np.sqrt(clip(1-.847*x1**2))+2.1*np.cos(TAU*b)))
    shoe.patch(p,'23234d',shoeW,True,caps=True)
    pt=arr([x+26*s,919.,-34.1])
    pt=turnfoot(0,0,pt)
    ell(clasp,pt,(4.8,5.4,2.57),'f0bd76',shoeW,17,11,spin=s*.46)
    ell(detail,pt+arr([1.32*s,-.52,-1.96]),(2.57,3.4,1.72),'29214a',shoeW,13,9,spin=s*.43)
    star(clasp,pt+arr([1.69*s,-.49,-3.57]),2.9,'ffdaa7',shoeW,spin=.43*s)
    for u,v,r in [(-9.,931.6,1.72),(-2.5,932.1,.79)]:
        jewel(detail,turnfoot(0,0,arr([x+s*u,v,-58.53])),r,'f7f4ff',shoeW,10)
def make():
    for s in (1,-1):
        arms(s)
        hands(s)
        legs(s)

