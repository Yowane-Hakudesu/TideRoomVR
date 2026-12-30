from accessory import *
from lace import cutwork,stitch_hole
HAT='06  ·  Coiffe  /  蕾丝发箍'
WINGS='07  ·  Ear fins  /  鳍耳饰'
def arch(t,h=0.,depth=0.):
    phi=t*1.495
    sn=np.sin(phi);co=np.cos(phi)
    x=231*sn+sn*h*(1-.6*sn**2)
    v=424-212*co-h*co-6*sn**2
    d=-51+70*sn**2+depth+h*(.27+.56*sn**2)
    return vec(x,v,d)
def headdress():
    band=part('26 • Alice band | 绀色发箍',HAT,'satin',1.54)
    veil=part('27 • Ruches | 扇贝褶边',HAT,'lace',1.45)
    lace=part('28 • Pointelle | 蕾丝花眼',HAT,'thread')
    stitch=part('29 • Picot | 花边针脚',HAT,'thread')
    # Padded band, front and back piping.
    t,a=grid(N(130,68),N(30,16),False,True)
    p=arch(t*2-1,np.cos(a*TAU)*10.6,-np.sin(a*TAU)*26)
    band.patch(p,grad([(-1,'38346c'),(0,'252553'),(1,'20234e')],np.sin(a*TAU)),'Head',True,caps=True,flip=False)
    q=seq(N(140,75))*2-1
    stroke(stitch,arch(q,4.1,-23.),1.4,'1b1734',raw=True,m=6)
    stroke(stitch,arch(q,4.1,23.),1.4,'24214b',raw=True,m=6)
    stroke(stitch,arch(q,7.37,-19.13),1.18,'646596',raw=True,m=7)
    stroke(stitch,arch(q,8.13,19.27),.94,'4a4b82',raw=True,m=7)
    for s in (-1,1):
        def trimw(p):
            x,y,d=unpack(p)
            theta=np.arctan2(abs(x)/231.,(424.-y)/212.)
            amount=smooth(.031,.153,np.sqrt((x/231.)**2+((424.-y)/212.)**2)-1.)
            amount=clip(.82*amount+.19*smooth(.36,1.35,theta))
            ring=chain(theta,['Lace.Crest'+side(s),'Lace.Flank'+side(s)],[.47,.992])
            return combine('Head',ring,amount)
        for j in range(5):
            def shell(t,k,offset=0.,back=0):
                # Raised edge and pinched folds radiating out from a gathered foot.
                phi=(j+.5+(t-.5)*(.947+.085*k))*.2
                petal=np.sqrt(np.maximum(.001,1-(t*2-1)**2))
                y=5.+k*(23.74+20.6*petal+1.13*np.cos(12*pi*t)*k**3)-1.4*np.cos(TAU*2*t)
                dep=2.13-7.24*np.cos(t*TAU*2)*(1.-.44*k)+3.32*np.cos(TAU*t)+.79*np.cos(t*TAU*6)+offset+back
                return arch(phi*s,y,dep)
            def pos(a,b,side0):
                return shell(a,b,(side0-.07)*(6.67-.69*b))
            def diffuse(a,b):
                pale=grad([(0,'b7a6ca'),(.25,'e2d6ed'),(.58,'fff6fc'),(.848,'fffefa'),(1,'f2e7ee')],b)
                return tint(pale,1.-.057*np.cos(TAU*2*a+.43)+.028*np.cos(TAU*5*a))
            z=1 if LOW else 2
            holes=[(9,15,3,7,0.),(5,8,5,7,.37),(16,19,5,7,-.37)]
            rims=cutwork(veil,pos,diffuse,trimw,z*24,z*12,[tuple(v*z for v in h) for h in holes],s>0,.973,'d2c2dd')
            # Actual cut-outs have their own lips, with a double picot ring.
            for i,ring in enumerate(rims):
                stitch_hole(lace,pos,ring,-.181,1.13 if not i else .84,'c7afcc' if not i else 'd6c0d8',trimw)
                if not LOW or i==0:stitch_hole(lace,pos,ring,1.146,1.03,'cfbcd6',trimw)
                if i==0:
                    a,b=ring
                    pts=pos(.5+(a-.5)*1.19,5./12+(b-5./12)*1.13,-.2)
                    stroke(stitch,pts,.881,'fff6e8',trimw,raw=True,loop=True,m=7)
            t=seq(N(74,34))*.963+.018
            stroke(lace,pos(t,1.,.472),1.93,'e0d0e3',trimw,raw=True,m=8)
            for dep in (-.154,1.147):
                stroke(stitch,pos(t,.85+.041*np.cos(TAU*6*t),dep),.842,'c8aec9',trimw,raw=True,m=6)
                stroke(stitch,pos(t,.945,dep),1.19,'fffcf3',trimw,raw=True,m=6)
                if not LOW:
                    pts=pos(.051+.898*seq(7),.751,dep)
                    beadrow(stitch,pts,'ead6e2',.825,trimw,n=6)
            time=seq(N(42,20),True)*TAU
            wave=1.+.085*np.cos(time*5.)
            a=.5+.071*wave*np.cos(time);b=.714+.059*wave*np.sin(time)
            stroke(lace,pos(a,b,-.24),.86,'dfbfd0',trimw,raw=True,m=6,loop=True)
            jewel(stitch,pos(.5,.714,-.32),1.67,'ffdfae',trimw)
def fins():
    for s in (1,-1):
        pin=part('30 • Azure ribbon '+out(s)+' | 发带',WINGS,'satin',1.65)
        gold=part('31 • Heart clasp '+out(s)+' | 金心',WINGS,'gold',.28)
        edge=part('32 • Satin crease '+out(s)+' | 缎纹',WINGS,'thread')
        w='EarFin'+side(s);tip='EarFinTip'+side(s)
        center=arr([s*233.7,408.,-72])
        pinw={"Ribbon"+side(s):.922,"Head":.078}
        def bow_tail(p):return chain(p[...,1],["Ribbon"+side(s),"Ribbon.Tail"+side(s)],[411.,444.])
        tube(pin,[(s*219,392,26),(s*224,401,2),(s*222,407,-31),(s*221,408,-68)],[12,13,10,8],'22204b',pinw,n=19,m=15)
        # Ribbon folds overlap the ear root from the front and side.
        for j in (1,-1):
            t,k=grid(N(19,10),N(12,6),False,True)
            z=np.sin(TAU*k)
            x=230-3*np.cos(pi*t)+4.35*np.cos(TAU*k)
            d=-66+39*t+j*(11+10*t)+4*z
            v=405+25*t+z*(6+3.65*t)
            pin.patch(vec(x*s,v,d),tint('4275b1',.93+.14*z),pinw,True,caps=True,flip=s<0)
        bow(pin,gold,edge,center,95,51,pinw,('3471c2','70c8fa','233e8a'),angle=-s*.055,spin=s*.762,tails=1.12,tw=bow_tail)
        jewel(edge,orient(vec(-s*25,-12,-16),center,-s*.055,s*.762),1.97,'ecfcff',pinw)
        # Main wing and three white, independently rounded lower feathers.
        main=part('33 • Swallow fin '+out(s)+' | 深蓝鳍',WINGS,'hair',1.9)
        pearl=part('34 • Plumes '+out(s)+' | 白羽鳍',WINGS,'lace',1.52)
        vein=part('35 • Fluting '+out(s)+' | 细鳍纹',WINGS,'thread')
        def W(t):return chain(t,[w,tip],[.24,.83])
        def col(y):
            return grad([(425,'282453'),(456,'363972'),(479,'393f7e'),(503,'535c9f')],y)
        def wing(o,key,length,base,level=0):
            t,b=grid(N(44,26),N(26,14),False,True)
            vals=cat(key,t)
            y,h,r=unpack(vals)
            a=b*TAU
            v=y+np.cos(a)*h
            dx=np.sin(a)*r
            f=(t*length+base)
            x=208+.628*f+.776*dx+level
            d=-57+.96*f-.634*dx-level*.88
            p=vec(s*x,v,d)
            co=col(v) if o==main else grad([(462,'969bd7'),(482,'c5ccf1'),(496,'e1e8ff'),(516,'f0f4ff')],v)
            o.patch(p,co,W(f/165),True,caps=True,flip=s>0)
        wing(pearl,[(459,5,4),(474,21,13),(493,19,10),(499,15,10),(499,.15,.18)],80,2,-4)
        wing(pearl,[(452,5,4),(468,23,12),(489,22,14),(498,13,11),(497,.21,.18)],95,24,-3.2)
        wing(pearl,[(458,5,4),(475,17,16),(489,16,15),(492,12,10),(489,.21,.18)],112,42,-1.9)
        wing(main,[(408,5,8),(432,29,23),(443,32,22),(453,25,20),(461,22,17),(467,14,14),(477,11,9),(483,6,6),(482,.23,.25)],165,0,.8)
        for j in range(3):
            t=seq(N(19))
            f=19.+j*25.+t*40
            y=457+j*5+np.sin(t*1.51)*(28-j*2)
            p=vec(s*(208+.628*f+12.6),y+8,-57+.96*f-10.9)
            stroke(vein,p,[.08,1.2,.025],'aab1d9',W(f[:,None]/165),raw=True)
def make():
    headdress()
    fins()

