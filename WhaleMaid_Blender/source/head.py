from geo import *
HEAD='01  ·  Face  /  面部'
EYES='02  ·  Expressions  /  表情'
# Vertical section, half width, forehead / chin depth and rear skull.
PROFILE=[
 (230,1,24,26),(237,48,-22,60),(265,102,-80,117),
 (300,135,-112,151),(360,156,-139,175),(410,163,-151,181),
 (465,159,-153,174),(498,154,-151,164),(517,152,-151,155),
 (528,151,-157,147),(539,148,-157,138),(551,140,-152,121),
 (564,122,-139,88),(573,96,-119,54),(578,66,-99,20),(581,35,-74,-11),(581.9,1,-44,-42)]
def fd(x,y):
    r,front,back=unpack(interp(PROFILE,y))
    q=x/np.maximum(r,1)
    return front+.5*(back-front)*(1-np.sqrt(np.maximum(.001,1-q*q)))
def skin(p):
    x,y,d=unpack(p)
    c=grad([(236,'ecae9d'),(406,'ffdece'),(460,'fff2e6'),(495,'fff2e9'),(550,'fff0e5'),(581,'ffdecc')],y)
    # Blushing is a driven skin pass on the moving cheeks (see face.py).
    c=mix(c,'edb098',.23*np.exp(-(x/8.5)**2-((y-532)/4.3)**2))
    c=mix(c,'e59d95',.28*smooth(101,152,abs(x)))
    return c
# A common set of boundary vertices for the skull and moving skin patches.
A_MAX=1.226
Y0=387.
Y1=496.
Y2=540.6
Y3=575.7
NL,NE,NR=(11,27,7) if LOW else (20,54,14)
TOP,LWR,MUP,MLW=(14,8,5,7) if LOW else (26,14,10,14)
V_LID=np.r_[Y1+(Y0-Y1)*seq(TOP+1)[::-1]**1.49,Y1+(Y2-Y1)*seq(LWR+1)[1:]**1.37,np.linspace(Y2,553.6,MUP+1)[1:],np.linspace(553.6,Y3,MLW+1)[1:]]
AZ=np.r_[.207*seq(NL+1),.207+(.857-.207)*seq(NE+1)[1:],.857+(A_MAX-.857)*seq(NR+1)[1:]]
def radius(y):return interp(PROFILE,y)[...,0]
def make_head():
    o=part('01 • Porcelain | 后脑与下颌',HEAD,'skin',1.9)
    # The complete anterior region is cut away, including eyes and the mouth.
    # Match the two eyelid borders with the cheek and chin seam without a cap.
    full=np.r_[-AZ[::-1],AZ[1:],np.linspace(A_MAX,TAU-A_MAX,68 if LOW else 116)[1:-1]]
    back=full[2*(len(AZ)-1):]
    y=np.r_[np.linspace(230,Y0,14 if LOW else 30)[:-1],V_LID,np.linspace(Y3,581.9,8 if LOW else 14)[1:]]
    v,a=np.meshgrid(y,full,indexing='ij')
    r,front,rear=unpack(interp(PROFILE,v))
    p=vec(np.sin(a)*r,v,.5*(front+rear)-.5*(rear-front)*np.cos(a))
    f=quads(len(y),len(full),False,True)
    i,j=np.divmod(f[:,0],len(full))
    f=f[(y[i]<Y0)|(y[i]>=Y3)|(j>=len(full)-len(back))]
    # Compact out vertices removed by the opening. Keep the poles capped.
    ids,remap=np.unique(f,return_inverse=True)
    faces=remap.reshape(-1,4).tolist()
    faces+= [list(range(len(full)-1,-1,-1)), list(range(len(ids)-len(full),len(ids)))]
    o.add(p.reshape(-1,3)[ids],faces,skin,flip=True)
    ears=part('02 • Elfin ears | 耳朵',HEAD,'skin',1.7)
    for s in [1,-1]:
        w='Ear'+side(s)
        ell(ears,(s*150,521,-3),(23,25,17),'ffdece',w,28,16,tilt=.25*s)
        ell(ears,(s*159,520,-14),(11,14,6),'f9a996',w,20,14,tilt=.27*s)
        stroke(ears,[(s*158,529,-18),(s*159,523,-21),(s*155,518,-20),(s*161,513,-18)],(1,3,3,.2),'ffd4bc',w)
    neck=part('03 • Neck | 颈部',HEAD,'skin',1.0,'Neck')
    ring(neck,[(540,30,29,0),(556,30,29,0),(583,27,25,0),(595,32,29,0),(605,42,33,0)],lambda p:grad([(556,'e99a8e'),(584,'f6b7a4'),(596,'ffdfca')],p[...,1]),lambda p:chain(p[...,1],['Head','Neck','Chest'],[546,576,604]),32,12)

