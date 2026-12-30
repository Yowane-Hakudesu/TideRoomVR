"""Mio · facial sculpt, v3. Eyelid margins run over an independent stationary
globe. Skin has two orbital openings and a real mouth connected to the palate.
Movable regions share seam samples, not alpha masks. Everything is geometry.
"""
from head import *
from expressions import PRESETS,flush
def globe(x,y):
    # Locally oval cornea at the angle of the skull, with a gently domed vertex.
    t=np.abs(x)-74.
    return fd(np.abs(x),501.5)-12.7+.00565*t*t+.0062*(y-500.5)**2
def bridge(x):
    return 534.35+6.25*smooth(28.,60.,abs(x))
def skin_z(x,y,volume=.0):
    a=np.abs(x)
    # Pin to the same boundary as the rigid posterior mesh.
    edge=smooth(.938,.824,a/np.maximum(radius(y),1))*smooth(Y0,Y0+9.,y)*smooth(Y3,Y3-6.,y)
    f=fd(x,y)
    nose=2.1*np.exp(-((y-527.)/7.45)**2-((x-.1)/10.55)**2)
    # A common cheek pad crosses the join between closed eyes and smile.
    # Keep the free eyelid margin and oral inset independent of its volume.
    cheeks=6.73*volume*np.exp(-((y-548.05)/17.96)**2-((a-89.)/35.8)**2)*smooth(531.6,542.31,y)*smooth(28.5,64.,a)
    # The lid margin is never behind the iris cap. A soft join keeps the lower
    # lid continuous across the cheek as it slides upwards in a smile.
    gap=f-globe(x,y)+3.51+2.42*smooth(535.,504.,y)*smooth(439.,474.,y)
    surround=.5*(gap+np.sqrt(gap*gap+8.)) * smooth(4,26,a)*smooth(143,124,a)*smooth(433,476,y)*smooth(566,535,y)
    return f-edge*(surround+nose+cheeks)
def skin_uv(p):
    return np.stack((.5+p[...,0]/850.,1.-p[...,1]/960.),axis=-1)
def gaze_uv(p):
    return np.stack(((abs(p[...,0])-74.)/96.+.5,(501.-p[...,1])/105.+.5),axis=-1)
class Layers:
    def __init__(self):self.cells={}
    def new(self,name,style,channel='Affect'):
        if name not in self.cells:
            ob=Mesh(name,EYES,style,0,'Head')
            ob.channel=channel
            self.cells[name]=ob
        return self.cells[name]
def oval(ob,fn,c,n=16,m=4,rev=False):
    # A round convex cap with a triangular fan and concentric quad rings.
    theta=seq(n,True)[None,:]*TAU
    r=(np.arange(1,m+1)/m)[:,None]
    x=r*np.cos(theta);y=r*np.sin(theta)
    p=fn(np.r_[0,x.ravel()],np.r_[0,y.ravel()])
    ix=np.arange(n)
    face=np.stack([np.zeros(n,int),(ix+1)%n+1,ix+1],axis=1).tolist()
    face.extend((quads(m,n,False,True)+1).tolist())
    ob.add(p,face,c,flip=rev)
def cord(ob,p,r,w,col,m=7,axis=(.0,.0,1.)):
    # Sweep the flattened ellipsoid along a curve. Identical frame orientation
    # in every morph target also keeps the tapered ends stable in interpolation.
    tg=unit(np.gradient(p,axis=0))
    u=unit(np.cross(tg,axis));v=np.cross(tg,u)
    ang=seq(m,True)[None,:,None]*TAU
    width=np.maximum(arr(r),.003)[...,None,None]
    depth=np.maximum(arr(w),.002)[...,None,None]
    q=p[:,None,:]+width*np.cos(ang)*u[:,None,:]+depth*np.sin(ang)*v[:,None,:]
    if not callable(col) and np.ndim(col)==2:col=col[:,None,:]
    ob.patch(q,col,wrap=True,caps=True)
def drawface(op=1,arc=0,width=4.65,smile=-1.94,opening=.035,lip=0,brow=0,worry=0,lookx=0,looky=0,closeL=0,closeR=0,small=0,cheek=0,angry=0,odd=0,spark=0,heart=0,sweat=0,tear=0,cheer=0,puff=0,teeth=0,tongue=0,rounds=0,skew=0,heavy=0,shine=0,press=0,squeeze=0,volume=0):
    obj=Layers()
    def sk(x,y):return skin_z(x,y,volume)
    def cover(x,y,h=0.):return vec(x,y,sk(x,y)-h)
    skinEye=obj.new('FACE  •  Lid & cheek | 眼睑与双颊','cheeks','Lids')
    lipSkin=obj.new('FACE  •  Smile | 人中与唇周','cheeks','Speech')
    for s in (1,-1):
        sn=side(s)
        O=op*(1-(closeL if s==1 else closeR))
        ex=74.;ew=40.76
        def polar(u):return s*(ex+ew*u)
        def open_top(u):
            return 471.51+9.46*u*u+(2.47+2.3*cheer)*u-angry*(u*13.56-4.21)+heavy*(11.5-10.2*u*u)
        def open_bottom(u):
            return 532.87-4.01*u*u-15.1*u**4-1.72*u-cheer*(8.25-2.1*u*u)+heavy*3.24
        def edge_y(u,lower=False):
            k=np.minimum(np.abs(u),1.)
            taper=np.sqrt(clip(1-k**6))
            rim=496.45-3.85*u-angry*7.1*u
            raw=open_bottom(u) if lower else open_top(u)
            raw=rim+(raw-rim)*taper
            shut=505.98-arc*(1.-u*u)+(.1+2.47*cheer)*u-squeeze*7.2*u
            return shut+O*(raw-shut)
        # Each vertical skin strip ends on a lid. Both halves share the medial
        # and lateral canthi. All the remaining border sites match exactly.
        t=seq(NE+1)*2.-1.
        eye_u=.41*t+.59*np.sin(t*pi*.5)
        edgeR=radius(Y1)*sin(A_MAX)
        xedge=np.r_[(ex-ew)*seq(NL+1)[:-1],ex+ew*eye_u,ex+ew+(edgeR-ex-ew)*seq(NR+1)[1:]]
        def orbit(lower):
            nt=LWR if lower else TOP
            u=clip((xedge-ex+ew)/(2*ew))*2.-1.
            ye=edge_y(u,lower)
            off=np.r_[seq(NL+1)[:-1],np.ones(NE+1),1.-seq(NR+1)[1:]]
            ye=Y1+(ye-Y1)*sm(off)
            cut=radius(ye)*np.sin(AZ)
            w=seq(nt+1)[None,:]
            if lower:
                boundary=bridge(radius(Y2)*np.sin(AZ))
                # Iterate once to match the join above the mouth.
                for _ in range(4):boundary=bridge(radius(boundary)*np.sin(AZ))
                w=w**1.37
            else:boundary=np.full_like(ye,Y0);w=w**1.49
            y=ye[:,None]+(boundary-ye)[:,None]*w
            x=s*(radius(y)*np.sin(AZ)[:,None]+(xedge-cut)[:,None]*(1.-w))
            # Cubic easing at the margin, little cartilaginous roll and sulcus.
            dn=abs(y-ye[:,None])
            weight=(np.sqrt(clip(1-u*u))*off)[:,None]
            roll=weight*((1.55 if lower else 2.06)*np.exp(-((dn-1.78)/2.96)**2)-.37*np.exp(-((dn-6.3)/4.)**2))*(1.-w)
            p=cover(x,y,roll)
            co=skin(p)
            val=weight*(.119 if lower else .294)*np.exp(-dn/4.2)
            co=mix(co,'ed957f',val)
            skinEye.patch(p,co,flip=(s<0)==lower,uv=skin_uv(p))
            # Turn the surface into the orbit to avoid a foil-thin silhouette.
            ids=slice(NL,NL+NE+1)
            rolled=p[ids,0]
            z=seq(4 if LOW else 6)[None,:]
            rshape=weight[ids]
            rim=vec(rolled[:,0,None],rolled[:,1,None]+(-1 if lower else 1)*rshape*.68*np.sin(pi*z),
                    rolled[:,2,None]+(8.1+4.5*cheer)*z)
            col=blend(co[ids,0,None],rgb('f6d0b8' if lower else '6e3541'),z**.82)
            skinEye.patch(rim,col,flip=(s>0)==lower,uv=skin_uv(rim))
            return boundary if lower else None
        orbit(False);join=orbit(True)

        # Fixed sclera and return to the posterior pole. The colored dome and
        # highlights travel along the corneal surface without squashing on blink.
        white=obj.new('ORB  •  Globe | 眼球'+sn,'eye','Rigid')
        ng=34 if LOW else 60
        r,phi=grid(10 if LOW else 17,ng,False,True)
        theta=phi*TAU
        x=s*(ex+53.45*(.002+.998*r)*np.cos(theta))
        y=500.5+51.5*(.002+.998*r)*np.sin(theta)
        vert=vec(x,y,globe(x,y))
        u,k=grid(7 if LOW else 11,ng,False,True)
        ca=np.cos(1.568*u)[1:]
        rear=vec(s*74.+(x[-1:]-s*74.)*ca,500.5+(y[-1:]-500.5)*ca,
              vert[-1:,:,2]+(-93.-vert[-1:,:,2])*(1.-ca)+46*np.sin(u[1:]*1.58))
        p=np.concatenate([vert,rear],axis=0)
        co=grad([(438,'966775'),(469,'c4a3ad'),(482,'eee2e4'),(496,'fffbf9'),(524,'fffefb'),(546,'ffebdb')],p[...,1])
        white.patch(p,co,wrap=True,caps=True,flip=s<0,uv=gaze_uv(p))
        lens=obj.new('ORB  •  Iris | 虹膜'+sn,'eye')
        glow=obj.new('ORB  •  Starlight | 瞳光'+sn,'gloss')
        sc=1.-small
        # The aperture, not a crop of the iris mesh, determines the visible arc.
        def eyept(a,b,h=.0):
            x=s*(ex-2.2+29.43*sc*a)+lookx
            y=501.76+37.11*sc*b+looky-.97*cheer-.73*angry-1.92*heavy
            return vec(x,y,globe(x,y)-.82-h-.43*clip(1.-a*a-b*b))
        rad=np.r_[.003,.151,.293,.41,.527,.633,.728,.812,.889,.938,.955,.978,1.]
        if not LOW:rad=np.sort(np.r_[rad,(rad[:-2]+rad[1:-1])*.5])
        r,t=np.meshgrid(rad,seq(38 if LOW else 66,True)*TAU,indexing='ij')
        a=r*spow(np.cos(t),.874);b=r*spow(np.sin(t),.874)
        iris=grad([(-1.,'201837'),(-.79,'222054'),(-.48,'303977'),(-.09,'394b97'),(.231,'455fb8'),(.38,'5592e4'),(.61,'69b4f0'),(.87,'a9eaff'),(1.,'e7f8ff')],b)
        # Painted limbus and thin radial fibers, brighter under the pupil.
        shine_band=smooth(1.046,.30,(a/.875)**2+((b-.754)/.446)**2)
        iris=mix(iris,'b8ecff',.63*shine_band)
        iris=mix(iris,'313463',.54*smooth(.76,.99,r))
        iris=mix(iris,'201733',smooth(.925,.966,r))
        iris=mix(iris,'a2edff',smooth(.42,.84,r)*smooth(.941,.82,r)*(.047+.05*np.cos(17.*t+.43*np.sin(r*7.))))
        lens.patch(eyept(a,b,0.),iris,wrap=True,flip=s<0)
        # Iris pupil, two nested opal caustics and four parallax glints.
        def dot(o,xx,yy,rx,ry,c,h,thick=.118,n=15,m=2):
            def f(u,v):
                return eyept(xx*s+rx*u,yy+ry*v,h+thick*clip(1.-u*u-v*v))
            oval(o,f,c,n if LOW else 2*n,m if LOW else m+2,s<0)
        dot(lens,-.018,.010,.185,.230,'161741',.316,.034,20,4)
        haze=heavy*.216+.078*cheer+.064*tear
        dot(lens,.016,.606-haze,.596,.322,'84c6fb',.278,.035,23,4)
        dot(lens,.018,.681-haze,.447,.205,'a4dfff',.414,.061,18,3)
        dot(lens,.051, .714-haze,.295,.151,'ffeadd',.569,.021,17,3)
        m=1.+.438*shine+.24*tear+.133*spark
        catch=.338*heavy+.116*angry+.158*tear+.047*cheer
        dot(glow,-.085,-.468+catch,.163*m,.126*m,'fffffd',.625,.281,19,3)
        dot(glow,.272,-.413+catch,.06*m,.044*m,'ecfbff',.583,.186,11,2)
        dot(glow,-.753,.369-.41*haze,.056*m,.039*m,'eaffff',.572,.112,11,2)
        dot(glow,.432,.552-.48*haze,.045*m,.033*m,'f2ffff',.677,.103,9,2)
        # Fine off-axis diamond. Optional heart is a different, shaped insert.
        def insignia(amount,mode=0):
            x0,y0=(.48,-.183) if mode==2 else (0.,-.017)
            t=np.linspace(0.,TAU,32 if mode==1 else 16,endpoint=False)
            if mode==1:
                u=.571*np.sin(t)**3;v=-.027*(13*np.cos(t)-5*np.cos(2*t)-2*np.cos(3*t)-np.cos(4*t))
            else:
                r=np.where(np.arange(16)%2==0,np.where(np.arange(16)%4==0,1.,.51),.27)
                u=.663*r*np.cos(t);v=.548*r*np.sin(t)
            f=amount if mode!=2 else amount*.425
            p=eyept(x0*s+np.r_[0.,u]*f,y0+np.r_[0.,v]*f,1.24+np.r_[.35,np.zeros(len(u))]*f)
            faces=[[0,(i+1)%len(u)+1,i+1] for i in range(len(u))]
            col=np.vstack([rgb('fffcf5'),np.tile(rgb(('ffd568','ff6891','ffffff')[mode]),(len(u),1))])
            glow.add(p,faces,col,flip=s<0)
        insignia(spark);insignia(heart,1);insignia(shine,2)

        # Laminated eyelashes: a sculpted crescent root, outer return, flick
        # and two independent tapered tufts. The lash bulb rolls with the lid.
        lash=obj.new('LID  •  Lashes | 睫毛'+sn,'liner3d','Lids')
        line=obj.new('LID  •  Crease | 重睑褶皱'+sn,'velvet','Lids')
        brow_o=obj.new('BROW  •  Brows | 眉弓'+sn,'liner3d')
        def stroke_lash(t):
            u=(t-.5)*2.
            y=edge_y(u)
            # Prevent a hooked tip where the upper edge turns toward the eye.
            k=smooth(.68,1.,abs(u))
            y-=(O*(9.2+3.25*u)*k+.825*O)
            y+=((1.-O)*(cheer+.28)*1.1*u)
            x=s*(ex+ew*(u*(.914+.086*O)-.01))
            return x,y
        def root(t):
            x,y=stroke_lash(t)
            thickness=(5.49+2.04*O+.68*cheer+.42*squeeze)*np.power(np.maximum(.0,np.sin(pi*t)),.629)
            thickness*=.57+.98*t+.052*np.sin(4.*pi*t)
            thickness+=2.31*smooth(.68,.924,t)*(1.-smooth(.938,1.,t))
            return x,y,thickness
        t=seq(37 if LOW else 68)
        x,y,widths=root(t)
        lc=grad([(0.,'752d36'),(.14,'301220'),(.42,'1b0d1b'),(.741,'220e1d'),(.9,'40141e'),(1.,'6a1f28')],t)
        h=2.31+1.62*t+.92*np.sin(t*pi)
        cord(lash,cover(x,y,h),widths,widths*.398,lc,8 if LOW else 12)
        # Sculpt the wing with a slightly upturned flexible tip.
        def feather(start,dx,dy,size,curve):
            x,y,d=root(arr(start))
            t=seq(11 if LOW else 18)
            px=x+s*(t*dx+curve*np.sin(t*pi))
            py=y+t*dy+1.8*np.sin(t*pi)*(1.05 if dx>9 else -.31)
            r=size*(1.-t)**.746*(.91+.112*np.sin(t*pi))
            cm=grad([(0.,'2b0f1b'),(.51,'371321'),(1.,'681d23')],t)
            cord(lash,cover(px,py,3.64+1.14*np.sin(t*pi)+t*1.6),r,.462*r,cm,7 if LOW else 10)
        feather(.904,16.47+1.52*O,-4.51-1.48*O,6.64+.57*O,1.07)
        feather(.814,8.46,-13.69-1.3*O,4.99,-1.81)
        feather(.704,4.37,-10.56-2.4*O,3.31,-1.66)
        # Outer lash line rolls into the canthus when closed.
        t=seq(17 if LOW else 26)
        xe=polar(.896);ye=edge_y(arr(.896))-4.3
        xx=xe+s*O*(4.67*np.sin(t*pi*.731)+2.1*t)
        yy=ye+O*(edge_y(.968,True)-ye+2.67)*t
        wa=(5.21-4.14*t)*(1.-t**5)*O
        cord(lash,cover(xx,yy,3.47-.62*t),wa,wa*.379,grad([(0,'30101e'),(1,'893735')],t))
        # A narrow colored waterline and a physical upper fold.
        t=seq(24 if LOW else 40)
        u=-.62+1.41*t
        v=edge_y(u,True)
        wt=.46*np.maximum(0.,np.sin(t*pi))**.73*O
        cord(line,cover(polar(u),v+.05,1.1),wt,wt*.65,'e1aa9d',5 if LOW else 7)
        t=seq(21 if LOW else 42)
        u=-.927+t*1.413
        x=polar(u)
        y=edge_y(u)-16.97+1.27*np.sin(pi*t)+.75*(1-O)
        k=np.maximum(0.,np.sin(pi*t))**.851*(.8+.42*t)
        cord(line,cover(x,y,1.53),1.34*k,.696*k,'bb6c65',6 if LOW else 8)
        cord(line,cover(x,y-1.61,1.115),.64*k,.73*k,'ffdac3',5 if LOW else 7)
        t=seq(26 if LOW else 46)
        x=s*(29.64+70.7*t)
        y=416.9+brow+s*odd+4.*t-8.47*np.sin(pi*(t+.04))+worry*(t-.58)*2.224+.97*abs(worry)+.285*abs(odd)
        w=(2.61+.091*abs(worry))*np.maximum(np.sin(pi*t),0.)**.624*(1.17-.34*t)
        cord(brow_o,cover(x,y,2.29),w,w*.61,grad([(0.,'35244c'),(.42,'271d41'),(1.,'46325b')],t),8 if LOW else 10)

        # Cheek hatching is painted by the blush shader too. The faint sculpted
        # strokes catch highlights in the standalone glTF and Blender previews.
        tint_o=obj.new('AURA  •  Cheek tint | 颊色细纹','flush')
        for j in range(4):
            q=seq(5 if LOW else 8)
            a=cheek**1.6
            x=s*(78.+7.33*j)-(q-.5)*a*4.54
            y=544.9+(q-.51)*a*8.31-.67*j
            w=.807*a*np.maximum(.0,np.sin(q*pi))**.69
            cord(tint_o,cover(x,y,1.27),w,.33*w,'ffa09d',5 if LOW else 6)
        # Tears sit on the lower lid. The thin meniscus precedes a longer
        # translucent, tapered stream with a weighted terminal droplet.
        wet=obj.new('AURA  •  Tears | 泪膜与水珠'+sn,'water')
        spark_o=obj.new('AURA  •  Reflection | 泪光'+sn,'gloss')
        start=edge_y(.503,True)-1.12+6.34*squeeze
        f=clip(tear*3.27)
        reach=smooth(.30,.986,tear)
        end=start+(563.41-1.14*s-start)*reach
        def drop(ob,cx,cy,rx,ry,dp,th,color):
            def f(a,b):
                x=s*(cx+rx*a);y=cy+ry*b
                return cover(x,y,dp+np.sqrt(clip(1.-a*a-b*b))*th)
            oval(ob,f,color,15 if LOW else 24,4 if LOW else 7,s<0)
        strength=f+.24*reach
        drop(wet,94.7,start,14.87*strength,5.44*strength,3.2,3.78*strength,'95ceef')
        drop(spark_o,92.,start-.93,8.74*strength,3.22*strength,5.31,2.39*strength,'dcf9ff')
        drop(spark_o,88.,start-1.34,3.66*strength,1.37*strength,7.95,.63*strength,'ffffff')
        n=18 if LOW else 33
        t,u=grid(n,8 if LOW else 13)
        cx=98.79+2.7*np.sin(t*pi*1.4)-6.59*t
        dx=reach**.6*(5.4+6.55*tear+3.4*np.cos(pi*1.38*t)**6)*(u*2.-1.)
        y=start+1.2+(end-start-1.2)*t
        x=s*(cx+dx)
        c=grad([(0.,'6ea3ce'),(.122,'dffcff'),(.36,'9bd5f7'),(.80,'bde8fc'),(.97,'efffff'),(1.,'86b9df')],u)
        p=cover(x,y,2.19+reach*(2.+3.1*np.maximum(np.sin(u*pi),0.)**.72))
        wet.patch(p,c,flip=s>0)
        drop(wet,92.32,end,reach*10.5,reach*6.2,3.17,reach*4.72,'92c7ed')
        drop(spark_o,89.14,end+.94,reach*5.2,reach*2.39,7.8,reach*.77,'f1ffff')
        drop(spark_o,98.4,end-1.85,reach*1.8,reach*1.49,7.4,reach*.79,'d8fbff')
    dew=obj.new('AURA  •  Dew | 汗珠','water')
    for j in range(2):
        def dew_geom(a,b):
            x=88+sweat*((1+.45*b)*a*(6 if not j else 2.4)-j*1.25)
            y=443+sweat*(b*(10 if not j else 3.3)+j*3)
            return cover(x,y,2.67+2.6*np.sqrt(clip(1.-a*a-b*b))+j*1.22)
        oval(dew,dew_geom,['78c0e9','ecfcff'][j],15 if LOW else 22,4)
    # Upper and lower lip loops are the open ends of the skin. Build a
    # continuous inner vermilion, oral vestibule, palate and inset tongue.
    lips=obj.new('LIP  •  Vermilion | 唇缘与嘴角','lip','Speech')
    cavity=obj.new('LIP  •  Oral cavity | 口腔','mouth','Speech')
    ivory=obj.new('LIP  •  Upper teeth | 上齿','ivory','Speech')
    tip=obj.new('LIP  •  Tongue | 舌面','lip','Speech')
    Xb=radius(join)*np.sin(AZ)
    Xb=np.r_[-Xb[:0:-1],Xb]
    Yb=np.r_[join[:0:-1],join]
    az=np.r_[-AZ[:0:-1],AZ]
    u0=seq(2*NL+1)*2.-1.
    U=.285*u0+.715*np.sin(u0*pi*.5)
    # Fan from the moving corner to the angle of the jaw.
    outside=width+(radius(553.6)*sin(A_MAX)-width)*(np.sin(AZ[NL+1:])-sin(AZ[NL]))/(sin(A_MAX)-sin(AZ[NL]))
    x0=np.r_[-outside[::-1],width*U,outside]
    vary=clip(opening*.139)
    def line_y(u,lower=False):
        f=clip(1.-u*u)**(.53+.19*(1.-vary))
        closed=(.39-u*u)*smile
        roller=.5*lip*np.cos(2.6*pi*u)-2.4*skew*u-.85*tongue*np.cos(2.*pi*u)
        top=551.97-3.37*clip(opening/25.)-2.03*tongue+closed*(1.-vary)+roller-opening*(.446-(.451-.269*cheer)*(1.-f))-.62*smile*vary*(1.-f)
        return top+opening*f*float(lower)
    def oral_z(x,y):
        # The lips project a little, with dimples set into the corners.
        ridge=(1.27+3.45*rounds+.62*press)*np.exp(-(x/(width*.89+1.3))**2)
        dimple=(1.41+.9*puff)*np.exp(-((abs(x)-width-1.)/4.9)**2)
        return dimple-ridge
    seam=[]
    for lower in (False,True):
        u=np.clip(x0/width,-1.,1.)
        side_w=smooth(width+27.,width,abs(x0))
        yy=553.6+(line_y(u,lower)-553.6)*side_w
        top=Y3 if lower else Yb
        nt=MLW if lower else MUP
        w=seq(nt+1)[None,:]
        y=yy[:,None]+w*(np.broadcast_to(top,len(x0))-yy)[:,None]
        d=x0-radius(yy)*np.sin(az)
        x=radius(y)*np.sin(az)[:,None]+(1.-w)*d[:,None]
        attr=np.exp(-((y-yy[:,None])/3.63)**2)*(1.-w)
        lift=oral_z(x,y)*attr
        l=attr*np.exp(-((x/width)**4))
        turn=1.78 if lower else 1.23
        mag=turn*4*w*np.exp(-6*w)*(1.-w**3)*smooth(width+9.,width-2.,abs(x))
        p=cover(x,y,-lift+mag)
        c=mix(skin(p),'f4958d',(.38 if lower else .29)*l)
        lipSkin.patch(p,c,flip=not lower,uv=skin_uv(p))
        cut=p[len(outside):len(outside)+len(U),0]
        x,y,d=unpack(cut)
        # Rounded vermilion bevel, with a darker warm seam and inner return.
        shift=(1 if lower else -1)
        height=clip(1.-U*U)**.264
        a,b=grid(len(U),7 if LOW else 12)
        b=b*pi
        x1=x[:,None]
        y1=y[:,None]+shift*height[:,None]*(1.21*np.sin(b)-.11*(b/pi))
        z1=d[:,None]-height[:,None]*1.061*np.sin(b)+.5*(b/pi)
        col=grad([(0.,'984551'),(.215,'9c434a'),(.548,'803644'),(1.,'762e40')],b/pi)
        lips.patch(vec(x1,y1,z1),col,flip=not lower)
        seam.append(cut)
        # Connect a deep oval inner return so the base skin is open even in
        # profile. The rear shell remains in shadow when viewed from below.
        t,w=grid(len(U),6 if LOW else 9)
        inset=1.-.097*w
        drop_y=.15*shift*np.sin(pi*w)*height[:,None]
        v=vec(x[:,None]*inset,y[:,None]+drop_y,d[:,None]+(.25+8.23*w**.76)*(1.-.53*U[:,None]**2))
        cavity.patch(v,grad([(0.,'9c3744'),(.49,'913443'),(1.,'672437')],w),flip=not lower)
    # Palate occupies the rear of the cavity and the tongue is forward of it.
    p,q=seam
    t,k=grid(len(U),10 if LOW else 16)
    core=blend(p[:,None],q[:,None],k)
    core[...,2]+=((2.3+3.78*np.sin(pi*k))*(1.-.55*U[:,None]**2))
    cavity.patch(core,grad([(0.,'772638'),(.43,'b84859'),(.74,'df6569'),(1.,'ff9e97')],k))

    # Two smoothly connected incisors read as one ivory arc at this scale.
    t,k=grid(24 if LOW else 38,6 if LOW else 10)
    u=(t*2.-1.)*(.733-.036*cheer)*teeth
    t0=line_y(u)
    extent=np.sqrt(clip(1.-((t-.5)*2.)**4))
    val=min(opening*.49,1.28+.12*opening)*teeth
    y=t0+extent*val*(.82+.18*clip(abs(u)*3.7))*k-.19
    x=u*width
    z=sk(x,t0)+oral_z(x,t0)+.908+.54*k**2+.44*abs(u)
    inc=vec(x,y,z-.327*np.sin(k*pi))
    ivory.patch(inc,grad([(0.,'eeb3a7'),(.42,'ffebdc'),(1.,'fff6ea')],k))
    ivory.patch(np.stack([inc[:,-1],inc[:,-1]+[0,-.48,1.49]],axis=1),'ffcbbd',flip=True)
    # Convex tongue, center groove, underside. Can pass through the lips on
    # the tongue-out pose. It folds fully behind them in a facial rest pose.
    t,k=grid(22 if LOW else 38,11 if LOW else 19)
    u=(t*2.-1.)*(.80-.03*tongue)
    x=width*u
    ly=line_y(u,True)
    uy=line_y(u)
    dist=np.sqrt(clip(1.-((t-.5)*2.)**2))
    h=opening*dist*(.574+.411*(1.-cheer)*.17)
    y=ly-h*(1.-k)-tongue*1.68+12.1*tongue*k*dist
    travel=clip((y-uy)/np.maximum(.001,ly-uy))
    z=(sk(x,ly)+oral_z(x,ly))*travel+(sk(x,uy)+oral_z(x,uy))*(1.-travel)
    z+=2.18-.78*np.sin(pi*k)+.22*np.exp(-(u/.07)**2)*smooth(.85,.14,k)-tongue*(3.03+4.24*k)*dist
    q=vec(x,y,z)
    col=grad([(0.,'ef8887'),(.24,'f79792'),(.64,'ffa39a'),(1.,'fc888b')],k)
    col=mix(col,'c04956',(.21+.52*tongue)*np.exp(-((u/.062)**2+(k/.42)**2)))
    tip.patch(q,col)
    edge=np.r_[q[0,:],q[1:,-1],q[-1,-2::-1]]
    r=seq(7 if LOW else 9)[None,:]
    outline=vec(edge[:,0,None]*(1.+.044*np.sin(pi*r)),edge[:,1,None]+.63*tongue*np.sin(r*pi),edge[:,2,None]+3.47*r)
    tip.patch(outline,grad([(0.,'b7495a'),(.48,'8f374d'),(1.,'87384e')],r))
    # Subtle corner cups, stronger with cheek air and pursing.
    for s in (-1,1):
        t=seq(10 if LOW else 18)
        y=line_y(s)+(.57+14.81*puff+1.82*skew)*(t-.5)
        x=s*(width+.57+(.73+3.*puff)*((t-.5)*2.)**2)
        d=sk(x,y)+oral_z(x,y)*np.exp(-((y-line_y(s))/3.6)**2)-.731
        w=(.04+1.14*puff+.49*skew)*np.maximum(np.sin(t*pi),0.)**.64
        cord(lips,vec(x,y,d),w,.56*w,'9e4850',6)
    return obj.cells

def make_face():
    base=drawface()
    main=next(iter(base.values()))
    # The controls appear on all the skin objects, while rigid parts such as
    # the sclera are skinned only to Head. Skip unchanged keys on sub-meshes.
    for obj in base.values():
        obj.positions=obj.pos().astype('f')
        parts.append(obj)
    for name,cn,kw in PRESETS:
        target=drawface(**kw)
        assert list(target)==list(base)
        for k,obj in base.items():
            assert target[k].n==obj.n,(name,k)
            p=target[k].pos().astype('f')
            if obj is main or np.max(np.abs(obj.positions-p))>1.e-5:
                obj.keys[name]=p
    return main

