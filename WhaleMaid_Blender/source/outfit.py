from accessory import *
from lace import cutwork,stitch_hole
BODY='08  ·  Bodice  /  上衣'
SKIRT='09  ·  Petticoat  /  蓬裙'
APR='10  ·  Pinafore  /  围裙'
TRIM='11  ·  Embroidery  /  刺绣'
SHIRT=[(572,25,26,0),(585,40,32,0),(597,74,48,0),(610,82,57,1),(633,79,60,0),(656,72,55,0),(681,63,50,2),(705,75,59,2)]
SK=[(672,60,48),(683,65,54),(699,84,70),(733,109,98),(770,133,120),(812,158,139),(848,176,152),(854,176.5,153)]
SKB=['Skirt.F','Skirt.FL','Skirt.L','Skirt.BL','Skirt.B','Skirt.BR','Skirt.R','Skirt.FR']
def bodyw(p):
    return chain(p[...,1],['Chest','Spine','Hips'],[621,660,696])
def chestd(x,y):
    w,r,d=unpack(interp(SHIRT,y))
    return d-r*np.sqrt(np.maximum(.004,1-(x/w)**2))
def skirtw(y,a):
    amp=smooth(684,813,y)
    q=(a*4/pi)%8
    w={name:amp*clip(1.-abs((q-i+4)%8-4)) for i,name in enumerate(SKB)}
    w['Hips']=1-amp
    return w
def dressw(p):
    x,y,d=unpack(p)
    a=np.arctan2(x*.89,2-d)
    return skirtw(y+24*np.sin(a)**2*smooth(691,814,y),a)
def skirt(y,a,lift=0.,tweak=1):
    sn=np.sin(a);co=np.cos(a)
    base,r=unpack(interp(SK,y))
    t=clip((y-682)/172.)
    s=16*a+.22*np.sin(2*a)
    fold=tweak*(.4+.6*t)*np.cos(s)
    rad=(.91-np.maximum(0,-fold)*.4+fold)*3.35*t
    x=(base+rad+lift)*sn
    z=y-23*t**1.62*sn**2-1.95*fold*t**2
    d=2-(r+.8*rad+lift)*co
    return vec(x,z,d)
def aprondepth(x,y):
    a=np.arcsin(np.clip(x/cv(SK,y),-.97,.97))
    b=y+23*clip((y-682)/172)**1.62*np.sin(a)**2
    rx,r=unpack(interp(SK,b))
    return 2-(r+3.5)*np.sqrt(np.maximum(.013,1.-(x/(rx+4.6))**2))
def ap(x,y,h=0):
    depth=aprondepth(x,y)-5.75-h
    return vec(x,y,depth)
def make_base():
    o=part('36 • Midnight | 连衣裙上身',BODY,'fabric',1.2)
    ring(o,[(v,x,r,d) for v,x,r,d in SHIRT],lambda p:grad([(579,'242146'),(625,'2d2c62'),(657,'252755'),(684,'202049')],p[...,1]),bodyw,n=62,m=34)
    # Deep, softly fluted and fully lined bell.
    base=part('37 • Bell | 褶裥长裙',SKIRT,'fabric',1.96)
    t,a=grid(N(46,23),N(226,112),False,True)
    a*=TAU;y=674+180*t
    p=skirt(y,a)
    c=grad([(674,'202047'),(705,'292955'),(745,'313263'),(816,'323569'),(847,'252750'),(854,'1f1e46')],y)
    f=np.cos(16*a+.22*np.sin(2*a))
    c=tint(c,.967+.066*f-.105*np.exp(-((f+1)/.185)**2)*t)
    # Return the hem toward the waist to leave an open leg cavity.
    inside=skirt(y,a,-5.2)[::-1]
    p=np.concatenate((p,inside),axis=0)
    c=np.concatenate((c,tint(c[::-1],.66)),axis=0)
    base.patch(p,c,dressw,True,flip=True)
    # Satin waistband
    belt=part('38 • Sash | 白缎围腰',BODY,'satin',1.38)
    ring(belt,[(675,64,53,1),(676,68,57,1),(679,69,58,1),(686,74.8,66.3,1),(692,80,73,1),(693,76,68.7,1)],'f6eaf4',bodyw,n=79,m=21,fn=lambda t,a,p:p-vec(0,5*np.sin(a)**2,0))
    trim=part('39 • Stitching | 滚边',BODY,'thread')
    for y,rx,d in [(678.,69.32,58.6),(690.8,80.15,73.3)]:
        a=seq(N(96,48),True)*TAU
        stroke(trim,vec(rx*np.sin(a),y-5*np.sin(a)**2,1-d*np.cos(a)),.84,'d1bad9',bodyw,raw=True,loop=True)
    # Petticoat with scalloped lower edge, secondary braid and valley pleats.
    skirtlace=part('40 • Chantilly | 波浪衬裙',SKIRT,'lace',1.65)
    needle=part('41 • Guipure | 金丝花边',SKIRT,'thread')
    def lacepos(t,a,h=0):
        u=24*a
        sn,co=np.sin(a),np.cos(a)
        scallop=(.5+.5*np.cos(u))**.525
        h=h+np.sin(pi*t)*1.3+(.63+.37*t)*(4.45*np.cos(u)+.99*np.cos(2*u))
        rx=154+33.5*t+h
        rd=133+32*t+h*.85
        v=830+61*t-(20.+5*t)*sn**2+4.1*np.sin(t*pi)-8.72*t**3*(1-scallop)+.862*np.cos(u*4)*t**6
        return vec(rx*sn,v,2-rd*co)
    z=1 if LOW else 2
    def trim_pos(u,t,side):
        return lacepos(t,(u-1./48)*TAU,-3.91*side)
    def border_color(u,t):
        a=(u-1./48)*TAU
        fac=.966+.043*np.cos(24*a)-.138*(clip(-np.cos(a*24)))**2*(1-.4*t)
        return tint(grad([(0,'b3a6c9'),(.4,'e4d3ee'),(.74,'fff9fa'),(1,'fff4ee')],t),fac)
    holes=[((i*14+5)*z,(i*14+9)*z,5*z,7*z,.0) for i in range(24)]
    rims=cutwork(skirtlace,trim_pos,border_color,dressw,z*14*24,z*11,holes,False,.87,'c0acc6')
    for ring0 in rims:
        stitch_hole(needle,trim_pos,ring0,-.328,.96,'dfc5de',dressw)
        if not LOW:stitch_hole(needle,trim_pos,ring0,1.12,.73,'b6a4b4',dressw)
    # A separate satin lining sinks beneath the cutwork in alternating folds.
    inner=part('40B • Underfolds | 花边内衬',SKIRT,'lace',.97)
    t,a=grid(N(19,8),N(398,186),False,True)
    a=a*TAU
    p=lacepos(.13+.899*t,a,-10.93+2.78*np.cos(24*a+1.8))
    p[...,1]+=2.*np.sin(a*24+.57)*t
    sh=tint('e9deed',.964+.052*np.sin(24*a))
    inner.patch(np.r_[p,p[::-1]*[.984,1.,.984]],np.r_[sh,tint(sh[::-1],.871)],dressw,True,flip=True)
    a=seq(N(540,288),True)*TAU
    for t,r,c in [(1.,1.23,'817185'),(.966,1.04,'fff4e8'),(.914,.99,'d1a558')]:
        stroke(needle,lacepos(t,a,1.04),r,c,dressw,m=6,raw=True,loop=True)
    # Embroidered small loops and satin leaf pleats
    R=part('42 • Petals | 蕾丝花瓣',SKIRT,'thread')
    for i in range(24):
        a0=i*TAU/24
        for j in (-1,0,1):
            u=seq(15 if LOW else 22,True)*TAU
            a=a0+.049*j+.0171*np.cos(u)+.0036*j*np.sin(u)
            t=.872-(.05+.009*(j==0))*(1+np.sin(u))-.021*abs(j)
            stroke(R,lacepos(t,a,1.82),.716,'d7ac81',dressw,raw=True,loop=True,m=6)
        t=seq(9 if LOW else 21)
        stroke(R,lacepos(.307+.58*t,a0+pi/24,.43),[.05,.72,.97,.19],'b5a2b6',dressw,raw=True,m=6)
        if not LOW:
            for j in (-1,1):
                x=a0+j*.083+.016*j*np.sin(t*pi)
                stroke(R,lacepos(.478+t*.261,x,1.36),[.1,.92,.25],'e0c7dc',dressw,raw=True,m=6)
def bib():
    blouse=part('43 • Bib | 白色胸襟',BODY,'lace',1.14)
    cuffs=part('44 • Epaulettes | 飞肩褶边',BODY,'lace',1.12)
    detail=part('45 • Batiste | 褶边线迹',BODY,'thread')
    buttons=part('46 • Pearl buttons | 珍珠双排扣',BODY,'gem',.54)
    def shirt(x,y,h=0):return vec(x,y,chestd(x,y)-h)
    x,y=grid(N(35,18),N(49,27));u=y*2-1
    w=46+2*np.sin(x*pi)
    xx=w*u
    yy=595+62*x+5*np.abs(u)**2-4*x*u*u-4*smooth(.94,1,x)*np.cos(16*pi*y)
    p=shirt(xx,yy,3.1+.96*np.cos(16*pi*y))
    c=tint('fff5f6',.97+.032*np.cos(16*pi*y))
    blouse.patch(p,c,bodyw,flip=True)
    u=seq(N(42))
    stroke(detail,shirt(43*(u*2-1),657-2*np.sin(u*pi*8)**2,4.6),1.04,'c3b5cd',bodyw,raw=True)
    for s in [1,-1]:
        stroke(detail,shirt(s*8.6,seq(N(42))*55+600,5.5),.87,'9c8ba2',bodyw,raw=True)
        # Broad shoulder straps with a rounded seam
        pathbc=[(60,684,-19,12),(56,657,-38,12),(58,624,-43,13),(66,598,-27,13),(68,590,-7,13),(68,594,18,13),(60,616,41,13),(52,655,43,12),(55,682,29,12)]
        t,b=grid(N(62,36),N(19,10),False,True)
        x,v,d,r=unpack(cat(pathbc,t))
        th=b*TAU
        d=d-np.sign(.5-t)*3*np.cos(th)
        u=x+np.sin(th)*r*.53
        d=np.where(t<.451,np.minimum(d,chestd(u,v)-3.+np.cos(th)*1.58+2*(u-x)/7),d)
        p=vec(s*u,v,d)
        blouse.patch(p,'fff8f6',bodyw,True,caps=True,flip=s>0)
        # Shoulder ruff with an embroidered wave on its outer edge.
        def loc(a,k):
            q=(.058+.765*a)
            x,v,d,w=unpack(cat(pathbc,q))
            r=np.cos(TAU*10*a)
            wave=.5+.5*r
            u=x+4.8+k*(12.4+7.5*np.sqrt(wave))
            y=v-k*6.2*np.sin(a*pi)
            fd=d+np.sign(a-.5)*((.36+.65*k)*4.5*r+.31*k)
            fd=np.where(a<.46,np.minimum(fd,chestd(np.minimum(x+10,u),y)-4-3.0*r),fd)
            return vec(s*u,y,fd)
        a,k=grid(N(142,81),N(16,7))
        p=loc(a,k)
        c=tint('fff6f5',.96+.047*np.cos(TAU*10*a))
        cuffs.patch(np.concatenate([p,p[:,::-1]+vec(0,1.8,1.8)],axis=1),np.concatenate([c,c[:,::-1]],axis=1),bodyw,True,caps=True,flip=s<0)
        a=seq(N(172,94))
        stroke(detail,loc(a,.781)+[0,-.36,-1.34],.79,'cdb4cd',bodyw,raw=True,m=6)
        stroke(detail,loc(a,.959)+[0,-.48,-1.11],.96,'fff6ef',bodyw,raw=True,m=6)
        stroke(detail,loc(a,.062)+[0,-.48,-1.86],.86,'ead6d8',bodyw,raw=True,m=6)
    for x in (-22,0,22):
        for y in (662.3,673.6):
            d=chestd(x,y)
            ell(buttons,(x,y,d-2.4),(2.6,3.2,2.1),'ffe8ca',bodyw,n=20,m=13)
    for y in [626,646]:
        d=chestd(0,y)
        ell(buttons,(0,y,d-5.9),(3.1,3.,2.),'282444',bodyw,n=24,m=16)
    # White standing collar
    ring(blouse,[(577,29,28,0),(580,34,32,0),(589,43,40,0),(598,51,46,0),(603,46,43,0)],'f9f1fb',bodyw,n=44,m=11,fn=lambda a,b,p:p+vec(0,6.7*(1-np.abs(np.sin(b)))**4,0))
    ribbono=part('47 • Nocturne | 领结',BODY,'satin',1.35,'Chest')
    brooch=part('48 • Medallion | 胸针金边',BODY,'gold',1.,'Chest')
    sapphire=part('49 • Sea sapphire | 蓝宝石',BODY,'gem',.52,'Chest')
    center=bow(ribbono,brooch,detail,(0,607,-70),91,36.5,{'Chest':.45,'Bow.Neck':.55},('27254d','333b74','13152f'),tails=1.24,kind='gem',knotsize=1.08,tw='Bow.Neck')
    ell(sapphire,center+[0,0,-4.3],(6.7,7.48,4.5),lambda p:grad([(598,'244887'),(606,'2462ae'),(613,'60c4ee')],p[...,1]),{'Chest':.45,'Bow.Neck':.55},38,24)
    jewel(detail,center+[-2.2,-3,-8.2],1.84,'fffbea',{'Chest':.45,'Bow.Neck':.55})
    for j in (-1,1):
        pos=arr([0,691,73])
    bow(ribbono,brooch,detail,pos,133,59,{'Hips':.54,'Bow.Sash':.46},('d4bddb','fff8f4','b4a3c3'),spin=pi,tails=1.83,kind='round',tw='Bow.Sash')
def make():
    make_base()
    bib()
    if 'apron' in globals():apron()

def apron():
    # Gathered cotton front and rounded lace surround
    pan=part('50 • Porcelain apron | 鲸纹围裙',APR,'lace',1.1)
    fr=part('51 • Apron ruff | 围裙荷叶边',APR,'lace',1.12)
    lace=part('52 • Shell lace | 花边虚线',APR,'thread')
    stitch=part('53 • Topstitch | 刺绣暗线',APR,'thread')
    under=part('51B • Veil | 薰衣草薄衬',APR,'lace',.035)
    path1=[(53,690),(61,700),(69,716),(73,735),(72,750),(66,764),(55,776),(40,785),(20,791),(0,793)]
    xy=path(path1,120)
    widths=np.column_stack([xy[:,1],xy[:,0]])
    t,u=grid(N(59,29),N(76,34))
    a=2*u-1
    y=690+103*np.sin(.5*t*pi*.997)
    x=a*cv(widths,y)
    y=y+2*(1-a*a)*smooth(704,690,y)
    h=.77*np.sin(u*6*pi)*np.exp(-4*t)
    p=ap(x,y,h-.64)
    co=tint(grad([(690,'f2e4ef'),(708,'fff8fb'),(743,'fff7f9'),(792,'f7eff7')],y),.974+.023*np.cos(pi*6*u)*np.exp(-7*t)-.084*smooth(.88,1,abs(a)))
    pan.patch(p,co,dressw,flip=True)
    def edge(t):
        q=cat(path1,t)
        v=unit(cat(path1,t+.001)-cat(path1,t-.001))
        return q,vec(v[...,1],-v[...,0],0)[...,:2]
    for s in (1,-1):
        # Raised fan folds along the whole edge.
        def border(t,k,front=0):
            q,no=edge(t)
            wave=np.cos(TAU*7.5*t)
            r=-2+k*(20.-3.8*(1.-np.sqrt(clip(.5+.5*wave))))
            x,y=unpack(q)
            c=ap(s*x,y,-.9)
            c=c+vec(no[...,0]*s*r,no[...,1]*r,0)
            c[...,2]+=1.65-1.1*wave+(.45+.55*k)*3.1*(-wave)+np.sin(t*TAU*15)*1.2
            c[...,2]+=r*(.45-1.03*t)-front-1.9*smooth(.32,.77,t)*k
            c[...,2]=np.minimum(c[...,2],aprondepth(c[...,0],c[...,1])-2.36+.32*wave-front)
            return c
        def post(t,k,z):
            p=border(t,k,.13)
            # Tuck the two seams beneath one another at the centre scallop.
            p[...,0]-=s*.71*smooth(.959,1.,t)
            p[...,2]+=3.14*z
            return p
        def shade(t,r):
            return tint(grad([(0,'c9b4d2'),(.38,'efe2f1'),(.7,'fff5f1'),(1,'fff8f0')],r),.969+.049*np.cos(TAU*7.5*t))
        z=1 if LOW else 2
        holes=[((i*16+1)*z,(i*16+6)*z,3*z,6*z,.0) for i in range(8)]
        tu,ku=grid(N(112,66),N(11,6))
        cover=border(tu,.035+.811*ku,-3.52)
        cover[...,1]-=1.19
        under.patch(cover,tint('dccde7',.877+.103*np.cos(TAU*7.5*tu+.463)),dressw,flip=s>0)
        rims=cutwork(fr,post,shade,dressw,z*120,z*9,holes,s>0,.885,'c4afcd')
        for ring0 in rims:
            stitch_hole(lace,post,ring0,-.293,.852,'dec7d9',dressw)
            if not LOW:stitch_hole(lace,post,ring0,1.1,.66,'b8a0c2',dressw)
        u=seq(N(195,106))
        stroke(stitch,border(u,.94,.9),.74,'cba881',dressw,raw=True,m=5)
        stroke(lace,border(u,1,0),1.15,'fff6ee',dressw,raw=True,m=5)
        q,no=edge(u);x,y=unpack(q)
        stroke(lace,ap(x*s,y,1.),1.1,'b59fb3',dressw,raw=True,m=5)
        for j in range(15):
            u=(j+.11+seq(5)*.51)/15
            q,no=edge(u);x,y=unpack(q-4.3*no)
            stroke(stitch,ap(x*s,y,1.06),.69,'d2a36b',dressw,m=5,raw=True)
        for j in range(7):
            a=TAU*seq(N(16,8),True)
            t=(j+.716+.097*np.cos(a))/7.5
            k=.553+.117*np.sin(a)
            stroke(stitch,post(t,k,-.303),.663,'dabcce',dressw,raw=True,m=5,loop=True)
        u=seq(N(204,109))
        stroke(lace,border(u,.852+.037*np.cos(30*TAU*u),1.35),.721,'e7d8cb',dressw,raw=True,m=6)
        for j in (0,1):
            t,r=grid(N(12),N(5))
            x0=43.+j*6
            x=s*(x0-(13-j*8)*t+(r-.5)*7*np.sin(pi*t)**.75)
            y=693+(15+6*j)*t
            stitch.patch(ap(x,y,1.68),tint('d4bed6',.996+.027*(2*r-1)),dressw,flip=s>0)
    whale()
def whale():
    # Small blue whale applique, built on the curved apron surface.
    motif=part('54 • The little whale | 小鲸鱼贴绣',APR,'satin')
    ink=part('55 • Applique | 鲸纹勾边',APR,'thread')
    def at(x,y,h):return ap(x-1.25,y,h)
    def fill(o,keys,col,h,n=39,m=10):
        t,k=grid(N(n,31),N(m,10))
        x=keys[0][0]+(keys[-1][0]-keys[0][0])*(1-np.cos(t*pi))*.5
        yup,ydown=unpack(interp(keys,x))
        y=yup+(ydown-yup)*k
        rise=.566*np.sin(pi*k)*np.maximum(.0,np.sin(pi*t))**.537
        p=at(x,y,h+rise)
        # Pad the fabric and turn it back under the embroidered perimeter.
        colors=col if not callable(col) else col(t,k,x,y)
        o.patch(p,colors,dressw)
        for points in (p[:,0],p[:,-1]):
            o.patch(np.stack([points,points+[0.,.0,h+.17]],axis=1),'4767ac',dressw)
        return x[:,0],yup[:,0],ydown[:,0]
    body=[(-32,756.2,757.2),(-30,749,767),(-25,743,773),(-18,738.6,777.4),(-9,736.9,780.3),(0,738.6,781),(9,744,780),(16,752,778.5),(22,757,775.5),(27,758,772),(31,753,767.1),(34,755,756)]
    col=lambda t,k,x,y:grad([(736,'688dd9'),(754,'577dd4'),(770,'426bc3'),(781,'344ea9')],y)
    x,u,v=fill(motif,body,col,1.6,49,20)
    stroke(ink,at(np.r_[x,x[::-1]],np.r_[u,v[::-1]],2.23),.813,'345498',dressw,raw=True,loop=True,m=6)
    belly=[(-31,756.8,757.2),(-27,756,767),(-21,756.6,773.5),(-14,759,777),(-5,767,779.5),(4,773,779.3),(11,776.2,778.5),(17,777.3,777.5)]
    x,u,v=fill(motif,belly,lambda a,b,x,y:mix('d8edff','83a9ee',b),2.856,38,11)
    stroke(ink,at(x,u,3.282),.77,'345995',dressw,raw=True)
    for j in range(6):
        u=seq(N(10,5));x0=-29.+4.66*j
        y0,z0=unpack(interp(belly,arr(x0)))
        x=x0+u*(4+j*.69)
        y=y0+u*(cv([[r[0],r[2]] for r in belly],x)-y0)
        stroke(ink,at(x,y,3.661),[.15,.62,.3],'7799d8',dressw,raw=True,m=5)
    # Upturned flukes and pectoral fin.
    for points,r,c,line in [
        ([(32,759),(27,751),(25.7,744),(26,741)],(3.4,5.2,3.3,.04),'426cc9','315397'),
        ([(31,757),(34,753),(41,750),(46,745)],(3.5,5.5,4.2,.05),'5078cf','315397'),
        ([(4,768),(12,773),(21,776),(27,775)],(2.9,5.1,3.2,.09),'547dd1','3b5ea8')]:
        q=path(points,N(32,17));g=unit(np.gradient(q,axis=0));norm=vec(-g[:,1],g[:,0],0)[:,:2]
        q1=q+norm*radii(r,seq(len(q)))[:,None];q2=q-(q1-q)
        b=seq(7 if LOW else 11)[None,:]
        xy=blend(q1[:,None],q2[:,None],b)
        motif.patch(at(*unpack(xy),3.49+.586*np.sin(pi*b)),tint(c,.893+.116*np.sin(pi*b)),dressw)
        stroke(ink,at(*unpack(q1),3.78),(.02,.71,.58,.02),line,dressw,raw=True,m=5)
        stroke(ink,at(*unpack(q2),3.78),(.06,.63,.56,.03),line,dressw,raw=True,m=5)
    # Blowing three little drops and a wet eye
    for j in [-1,0,1]:
        def drop(a,b):
            return at(-3.2+j*6.8+a*3.1*(1-b*.32)-j*2.6*b,724+abs(j)*5+b*(4.1-.79*abs(j)),2.05)
        disk(motif,drop,'4b82d2',dressw,n=28,m=7)
    for x,y,r,c,h in [(-2.,757.7,2.05,'1e2951',3.91),(-2.36,757.13,.82,'faffff',4.2),(-21,743,1.08,'adccff',3.32),(-17,741.4,.66,'c2e2ff',3.5)]:
        disk(ink,lambda a,b:at(x+r*a,y+r*b,h+.23*(1.-a*a-b*b)),c,dressw,n=22,m=5)

