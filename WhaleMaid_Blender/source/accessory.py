from geo import *
GOLD='f2bf76'
CREAM='fff4e8'
NAVY='252550'
INK='211c37'
def orient(p,center,angle=0,spin=0):
    if angle:p=turn(p,(0,0),(0,1),angle)
    if spin:p=turn(p,(0,0),(0,2),spin)
    return p+arr(center)
def heart(o,center,r,c,w,spin=0,angle=0):
    a,b=grid(N(16,10),N(44,32),False,True)
    theta=b*TAU;h=(a-.5)*(pi-.01)
    x=.924*np.sin(theta)**3+.076*np.sin(theta)
    y=-.064*(13*np.cos(theta)-5*np.cos(2*theta)-2*np.cos(3*theta)-np.cos(4*theta))
    p=vec(r*x*np.cos(h),r*y*np.cos(h),r*.72*np.sin(h))
    o.patch(orient(p,center,angle,spin),c,w,True,caps=True)
def bow(o,knot,edge,center,W,H,w,colors=('5482c3','76c6f4','2e4a94'),angle=0,spin=0,tails=1,kind='heart',knotsize=1,loop=1,twotone=False,tw=None):
    def loc(p,origin=center):return orient(p,origin,angle,spin)
    large=W>=70.
    for s in (-1,1):
        # Voluminous rolled satin, pinched near the brooch and gently bent
        # back at the tips. The contour and piping use the same roll profile.
        def loop_surface(a,th,out=.0):
            size=cv([(0,.253),(.17,.44),(.53,.782),(.79,.961),(.902,1.),(.963,.847),(.992,.465),(1,.08)],a)
            u=np.sin(th)
            along=.043+.934*a-.061*a**3*u*u
            x=s*W*.5*along
            y=H*(.512*size*spow(u,.904)-.078*a+.042*np.sin(a*pi))
            envelope=(.483+.517*size)*smooth(1.018,.922,a)
            d=-.034*H+.085*H*np.cos(1.96*pi*a)-H*.32*np.cos(th)*envelope*(.854+.146*np.cos(2*th))
            d+=H*.153*np.exp(-((u+.056)/.263)**2)*np.maximum(.0,np.sin(a*pi))**.79
            d-=H*.04*np.cos(5.*th)*np.sin(a*pi)**2
            d-=out
            return loc(vec(x,y,d))
        a,b=grid(N(26,14) if large else N(18,10),N(32,18) if large else N(20,11),False,True)
        th=TAU*b;u=np.sin(th)
        p=loop_surface(a,th)
        c=mix(colors[0],colors[1],clip(.33+.84*a-.34*abs(u)))
        c=mix(c,colors[2],clip(.96-.71*a-.54*abs(u))**2)
        c=tint(c,.94+.126*np.cos(th)+.064*np.sin(4.21*th+1.42)-.081*np.cos(TAU*a))
        o.patch(p,c,w,True,caps=True,flip=s<0)
        if edge:
            t=seq(N(23,12))
            rise=.0124*H
            a=.082+.704*t
            path=loop_surface(a,-.022+.086*np.sin(pi*t),rise)
            stroke(edge,path,H*.027*clip(np.sin(t*pi))**.63,colors[2],w,raw=True,m=6)
            if large:
                light=mix(colors[1],'ffffff',.322)
                for sign in [-1,1]:
                    phi=sign*(1.27-.29*np.sin(t*pi))
                    x=loop_surface(.13+.815*t,phi,rise)
                    stroke(edge,x,H*.018*(.15+.85*clip(np.sin(t*pi))**.423),light,w,raw=True,m=7)
                # Rolled return at the outer edge.
                phi=.705*pi*(t-.5)*1.46
                stroke(edge,loop_surface(.931-.017*np.sin(phi),phi,rise*.87),.015*H,colors[1],w,raw=True,m=6)
        if tails:
            weight=tw if tw is not None else w
            def ends(t,k,out=.0):
                u=np.sin(TAU*k)
                x=s*W*(.06+.254*t-.023*np.sin(t*pi)+(.073+.049*t)*u)
                y=H*(.036+tails*(.711*t+.115*np.abs(u)*t**5-.064*abs(u)*np.sin(t*pi)))
                if tails>1.5:x+=s*.036*W*np.sin(1.67*pi*t)
                d=H*(.197-.23*t+.048*np.sin(t*TAU)-.073*np.cos(k*TAU)+.038*np.sin(TAU*k*2.)*t)-out
                return loc(vec(x,y,d))
            t,k=grid(N(22,13),N(22,12),False,True)
            c=grad([(0,colors[2]),(.42,colors[0]),(.886,colors[1]),(1,colors[0])],t)
            c=tint(c,.894+.129*np.sin(TAU*k+.4))
            o.patch(ends(t,k),c,weight,True,caps=True,flip=s>0)
            if large and edge:
                t=seq(N(25,13))
                for a in (-.157,.157):
                    stroke(edge,ends(.05+.935*t,0.*t+a,.34),.0139*H,light,weight,raw=True,m=6)
    center=loc(vec(0,-H*.011,-H*.236))
    if kind=='heart':
        # Rolled knot behind the small heart, inlaid bevel and enamel highlight.
        ell(o,center,(H*.165,H*.241,H*.131),colors[0],w,26,18,tilt=angle,spin=spin)
        heart(knot,loc(vec(0.,-.021*H,-.353*H)),H*.218*knotsize,'e7a04f',w,spin,angle)
        heart(knot,loc(vec(0.,-.024*H,-.406*H)),H*.183*knotsize,'ffd891',w,spin,angle)
        jewel(edge,loc(vec(-.046*H,-.09*H,-.528*H)),.032*H,'fff5dc',w)
    elif kind=='round':
        ell(knot,center,(H*.196*knotsize,H*.203*knotsize,H*.167),GOLD,w,22,16,tilt=angle,spin=spin)
    elif kind=='gem':
        ell(knot,center,(H*.249*knotsize,H*.284*knotsize,H*.141),'ffca72',w,34,20,tilt=angle,spin=spin)
    else:
        ell(knot,center,(H*.177,H*.227,H*.19),colors[0],w,18,12,tilt=angle,spin=spin)
    return center
def hemline(o,func,ts,w,r,col,loop=False):
    return stroke(o,func(ts),r,col,w,m=5,raw=True,loop=loop)
def star(o,center,r,c,w,angle=0.,spin=0.,arms=4):
    a=seq(arms*2,True)*TAU+pi*.5
    rad=np.tile([r,.36*r],arms)
    q=vec(np.cos(a)*rad,np.sin(a)*rad,0)
    p=orient(np.vstack([arr([[0,0,-.36*r]]),q]),center,angle,spin)
    o.add(p,[[0,(i+1)%len(q)+1,i+1] for i in range(len(q))],c,w)
def beadrow(o,points,c,r,w,n=8):
    for p in points:
        ell(o,p,(r,r,.76*r),c,w,n=n,m=6)

