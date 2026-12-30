from accessory import *
FIN='15  ·  Whale tail  /  鲸尾'
TAIL=[(0,721,83),(14,747,117),(43,782,153),(76,814,198),(112,833,231),(156,835,259),(207,822,272),(236,803,273),(244,790,272)]
def tw(t):
    return chain(t,['Tail.01','Tail.02','Tail.03','Tail.04'],[.085,.369,.651,.953])
def make():
    stalk=part('75 • Fluke peduncle | 鲸尾尾柄',FIN,'hair',1.84)
    under=part('76 • Moonwhite | 鲸尾腹部',FIN,'lace',.58)
    line=part('77 • Luminous rays | 鳍脉',FIN,'thread')
    side=part('78 • Fins | 鲸尾双鳍',FIN,'fin',1.74)
    a=seq(N(68))
    p=path(TAIL,len(a))
    tg=unit(np.gradient(p,axis=0))
    # The white belly is wound around the lower arc of the blue tail.
    u=unit(np.cross(tg,[0.,0.,-1.]))
    v=np.cross(tg,u)
    r=cv([(0,26),(.21,25),(.48,21),(.69,19),(.86,17),(1,22)],a)
    def surface(t,h=0):
        th=t[None,:,None];radial=u[:,None]*np.cos(th)+v[:,None]*np.sin(th)
        return p[:,None]+(r[:,None,None]+h)*radial
    theta=TAU*seq(N(30,14),True)
    q=surface(theta)
    c=grad([(0,'253061'),(.16,'242c5e'),(.52,'23325f'),(.78,'354c91'),(1,'577ac2')],a[:,None])
    stalk.patch(q,c,tw(a[:,None]),True,caps=True)
    t=np.linspace(-.82,.82,N(12,6))
    under.patch(surface(t,.57),grad([(-.82,'7b8bcb'),(-.55,'bbc5ec'),(0,'e2eaff'),(.82,'949fce')],t[None]),tw(a[:,None]))
    # Both leaves use thickness that vanishes gradually into the tip.
    for i in (0,1):
        k=[(226,802,264,9,9),(220,785,262,20,14),(212,760,260,26,12.8),(211,737,259,21,9.6),(214,715,263,10.6,6.5),(218,700,270,.5,.48)] if i==0 else [(221,804,263,10,10),(240,791,271,21,15),(259,788,276,25,13),(282,791,284,20,9.4),(302,787,289,10,6),(317,775,294,.41,.42)]
        k=[(x+(18 if i==0 else 16-13*smooth(223,317,x)),y,d+9+12*smooth(228,310,x),r,depth) for x,y,d,r,depth in k]
        name=['Fluke.Dorsal','Fluke.Outer'][i]
        def w(t):return chain(t,['Tail.04',name],[0.,.5])
        def pt(t,th,h=0):
            x,y,d,r,depth=unpack(cat(k,t))
            tg=unit((cat(k,t+.002)-cat(k,t-.002))[...,:2])
            u=vec(-tg[...,1],tg[...,0],0)
            tilt=(.093 if i==0 else -.17)
            v=unit(vec(*unpack(-tilt*u[...,:2]),1.))
            u=unit(vec(*unpack(u[...,:2]),tilt))
            return vec(x,y,d)+u*((r+h)*np.cos(th))[...,None]+v*((depth+h)*np.sin(th))[...,None]
        t,b=grid(N(40),N(28),False,True);th=TAU*b
        col=grad([(0,'405a99'),(.23,'628fd4'),(.44,'719fe7'),(.75,'527bcb'),(1,'263361')],t)
        col=mix(col,'212c65',.61*abs(np.cos(th))**3)
        col=mix(col,'b1e4ff',.12*np.sin(3.1*th+.9)*np.sin(pi*t)**2+.12)
        side.patch(pt(t,th),col,w(t),True,caps=True)
        for rear in (False,True):
            for j in (-1,0,1):
                t=seq(N(34,12))*.793+.135
                a=(1 if rear else -1)*(pi/2+.509*j+.35*np.sin(pi*t)*j+.29*(t-.5)*(-1 if i else 1))
                P=pt(t,a,.47)
                stroke(line,P,[.04,.61,.91,.58,.02],'395194',w(t[:,None]),raw=True,m=6)
                if not LOW:
                    stroke(line,pt(t,a+.108,.38),[.018,.42,.4,.025],'86b4e9',w(t[:,None]),raw=True,m=5)

