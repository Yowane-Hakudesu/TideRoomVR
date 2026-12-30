from soft_goods import *
W=7.2;D=5.4;H=3.52
WALL='FFE4B9'
TRIM='935538'
LOW='558984'
def arch_points(r,y,rise,n=28):
 t=np.linspace(pi,0,n+1)
 return np.stack([np.cos(t)*r,y+rise*np.sin(t),np.zeros(n+1)],axis=-1)
def crown(r,at,rise,top,thick,c,trim,n=30):
 curve=arch_points(r,at,rise,n)
 # Infill between arch and ceiling, with a real reveal down the edge.
 for sign in [-1,1]:
  points=np.stack([curve[:,:]+v([0,0,sign*thick/2]),curve* v([1,0,0])+v([0,top,sign*thick/2])],axis=1)
  u=np.linspace(0,1,5)[:,None]
  pts=points[:,0:1]*(1-u)+points[:,1:2]*u
  grid(pts,c,flip=sign<0)
  tube(curve+v([0,0,sign*thick/2]),.073,trim,8,1)
 grid(np.stack([curve+v([0,0,-thick/2]),curve+v([0,0,thick/2])],axis=1),trim,1)
def wainscot(x,w,h=.98,c=LOW):
 if w<.03:return
 box((x,h/2,.031),(w,h,.055),c,.005,1,step=.22,grain=1)
 n=max(1,int(w/.225))
 for i in range(n):
  xx=x-w/2+(i+.5)*w/n
  box((xx,h*.5,.062),(.024,h,.016),tint(c,1.14),.005,1,grain=1)
 wood((x,.081,.073),(w,.162,.079),TRIM,.011,.28)
 wood((x,h-.035,.066),(w,.077,.069),ASH,.007,.27)
 wood((x,h+.042,.077),(w+.012,.096,.111),HONEY,.014,.3)
def filled(x,w,c=WALL,low=True):
 box((x,H/2,-.085),(w,H,.17),c,0,4,.218)
 if low:wainscot(x,w)
def window(center=0,r=2.95,base=.67,at=2.22,rise=1.04,c='C07849',div=4,curtains=True):
 with group((center,0,-.085)):
  crown(r,at,rise,H,.17,WALL,c,36)
  box((0,base*.5,0),(r*2,base,.17),WALL,0,4,.2)
  wood((0,base,.128),(r*2+.22,.126,.46),c,.021,.18)
  wood((0,base+.065,.129),(r*2+.24,.025,.459),LIGHT,.008,.23)
  for side in [-1,1]:
   wood((side*r,(base+at)/2,.06),(.151,at-base+.07,.248),c,.023,.22)
  curve=arch_points(r-.104,at-.02,rise-.089,40)
  tube(curve+v((0,0,.099)),.025,LIGHT,7,1)
  for i in range(1,div):
   x=(i/div*2-1)*r
   yhi=at+rise*math.sqrt(max(.0,1.-(x/r)**2))
   wood((x,(base+yhi)/2,.036),(.091 if div>2 else .058,yhi-base,.12),c,.013,.23)
   wood((x,(base+yhi)/2,.093),(.035,yhi-base,.026),LIGHT,.008,.32)
  wood((0,at,.056),(r*2,.089,.125),c,.014,.19)
  wood((0,at+.031,.108),(r*2,.037,.042),LIGHT,.008,.21)
  if div>=4:
   for side in [-1,1]:
    plank((side*r*.05,at,.01),(side*r*.379,at+rise*.94,.01),.042,.057,c,.006)
   ring((0,at+.41,.145),.24,.013,GOLD,32)
   star((0,at+.41,.148),.163,CREAM,4,.37)
  if curtains:
   beam((-r-.27,at+rise+.003,.25),(r+.27,at+rise+.003,.25),.027,BRASS,9)
   for side in [-1,1]:
    oval((side*(r+.25),at+rise,.25),.073,GOLD,10,6)
    for t in range(7):
     ring((side*(r+.16-.14*t),at+rise,.25),.048,.008,BRASS,10,4,a=90)
    curtain(side,r,base,at+rise,'FFEDC6')
def curtain(side,r,lo,hi,c):
 # Draped canvas with gathers, contrasting piping and tasseled tie-backs.
 ts=np.linspace(0,1,30)
 vs=np.linspace(0,1,19)
 u,w=np.meshgrid(ts,vs,indexing='ij')
 pinch=np.exp(-np.power((w-.656)/.222,2.0))
 width=(1.015-.617*pinch)*(.75+.33*np.cos(2*pi*w))
 x=side*(r+.16-u*width+.087*pinch-.22*np.sin(w*pi)**2)
 y=hi-(hi-lo-.12)*w-.062-.034*np.cos(u*10*pi)*(w**2)
 z=.33+.051*np.cos(u*10*pi-.71*w)+.119*np.sin(w*2*pi)+.109*w
 p=np.stack([x,y,z],-1)
 grid(p,c,2,flip=side<0)
 for offset in [0,-.076]:
  tube(p[:,-1]-v([0,offset,-.012]),.013,SEA,5)
 tube(p[-1],.016,CREAM,6)
 s=p[:,12];tube([s[0],s[13]+v([0,0,.14]),s[-1]],.039,'3F8D95',7)
 xy=s[-1]+v([0,0,.032])
 oval(xy,.058,GOLD,10,6)
 beam(xy,xy+v([.028*side,-.19,.032]),.015,GOLD,6)
 oval(xy+v([.028*side,-.206,.032]),(.036,.083,.036),GOLD,8,5)
def side_arch(x0,x1,z,center,r,h=2.12,rise=.88):
 with group((center,0,z)):
  crown(r,h,rise,H,.21,WALL,TRIM,30)
  for side,off in [(-1,center-x0),(1,x1-center)]:
   u=side*(off+r)*.5
   w=off-r
   box((u,H*.5,0),(w,H,.21),WALL,0,4,.178)
   for k in [-1,1]:
    with group((0,0,.105*k),0 if k>0 else 180):
     wainscot(u*k,w)
   wood((side*r,h*.5,0),(.172,h,.284),TRIM,.025,.157)
   for yy,thick in [(.18,.362),(h,.132)]:wood((side*r,yy,0),(.26,thick,.342),HONEY,.019)
   rect(u,0,w+.08,.31,H,'wall')
def hall():
 with group(name='Maple_floor'):
  # Staggered honey-coloured floorboards with soft bevels.
  box((0,-.086,0),(14.48,.116,10.86),'6C4637')
  for j in range(36):
   z=-D+(j+.5)*.30
   b=-W
   while b<W-.02:
    w=min(W-b,R(2.07,3.9))
    if b==-W:w=R(.62,3.25)
    if w<=.002:break
    c=tint(pick(['D79864','E3A66A','DA9863','D69A6F','D39B68','DF9F6E','DEAB76']),R(.962,1.046))
    # Reduced bottomless board mesh, continuous top shading.
    x=b+w*.5
    ys=v([-.15,-.144,-.076,0,.076,.144,.15])
    xs=np.r_[-w*.5+.001,np.linspace(-w*.5+.006,w*.5-.006,max(2,math.ceil(w/.108))),w*.5-.001]
    X,Z=np.meshgrid(xs,ys,indexing='ij')
    border=np.minimum(.15-abs(Z),w*.5-abs(X))
    p=np.stack([X+x,np.where(border<.003,-.006,0),Z+z],-1)
    uv=np.stack([X+R(0,3),Z+R(0,4)],-1)
    grid(p,c,1,norms=np.broadcast_to(v([0,1,0]),p.shape),uv=uv,flip=True)
    b+=w
 with group((0,0,-D),0,name='Window_north'):
  window(r=2.77,base=.77,at=2.28,rise=.98,c=HONEY,div=4)
  for side in [-1,1]:
   filled(side*(W+2.77)*.5,W-2.77)
   wood((side*2.99,H*.5,.09),(.215,H,.19),TRIM,.026,.24)
  # A few golden pinpricks hung along the arch rather than across the view.
  for j in range(37):
   x=-2.72+5.44*j/36
   y=2.28+.98*sqrt(1-(x/2.77)**2)
   oval((x,y,.14),.028,'FFDF9B',8,4,pat=3)
 for sign,name in [(-1,'Kitchen'),(1,'Library')]:
  with group((W*sign,0,0),-90*sign,name='Wall_'+name):
   center=-sign*2.39
   r=1.305
   window(center=center,r=r,base=1.13,at=2.35,rise=.57,c=HONEY,div=2,curtains=False)
   for side in [-1,1]:
    off=D-side*center-r
    filled(center+side*(r+.5*off),off)
 with group((0,0,D),180,name='Entrance'):
  for side in [-1,1]:
   filled(side*(W+.82)*.5,W-.82)
  filled(0,1.64,WALL,False)
  wood((0,1.22,.078),(1.61,2.44,.147),DARK,.058,.255)
  box((0,1.19,.159),(1.37,2.38,.085),'377673',.018,1,.18)
  for x in [-.32,.32]:
   box((x,.566,.213),(.535,.82,.042),'5D9990',.012,1,.11)
   box((x,.566,.235),(.45,.743,.023),'40807A',.006,1,.11)
  cyl((0,1.68,.216),.416,.09,BRASS,44,(90,0,0),b=.018)
  cyl((0,1.68,.281),.351,.042,'92C4CA',40,(90,0,0),pat=3)
  ring((0,1.68,.294),.37,.027,GOLD,36)
  for j in range(8):
   t=j*pi/4;oval((.384*cos(t),1.68+.384*sin(t),.314),.017,CREAM,7,5)
  box((.513,1.12,.276),(.085,.28,.06),BRASS,.022)
  oval((.514,1.117,.351),.075,GOLD)
  star((0,1.66,.317),.145,CREAM,4,.31)
  spot('door',(.35,1.13,.34))
  soft((0,.013,.77),(1.63,.03,.86),'4C9497',.06)
  for i in [-1,1]:box((0,.03,.77+i*.31),(1.54,.004,.032),CREAM)
  for k in [-1,0,1]:star((k*.337,.032,.77),.13,SUN if not k else CREAM,5,.46,(-90,0,0))
  painting((1.863,1.79,.099),.8,1.06,0)
  painting((-1.68,1.93,.121),.948,.696,1)
 with group(name='Doorways'):
  side_arch(2.51,W,.43,4.836,1.294,2.10,.91)
  side_arch(-W,-2.51,.43,-4.836,1.294,2.10,.91)
  for side in [-1,1]:
   wood((2.5*side,H/2,.43),(.264,H,.395),TRIM,.026,.173)
   wood((2.5*side,.18,.43),(.373,.36,.477),HONEY,.018,.15)
   portrait=(side*3.,1.85,.245)
   painting(portrait,.487,.72,2 if side>0 else 1,180)
   # Marker lighting on the projecting piers.
   beam((side*2.52,2.34,.43),(side*2.182,2.34,.43),.037,BRASS)
   pendant((side*2.201,2.36,.43),.21,.15,SEA,False)
 with group(name='Rafters'):
  # Angled timber ceiling with a high, panelled central ridge.
  for side in [-1,1]:
   for j in range(14):
    x=(j+.5)*W/14
    y=4.532-1.01*x/W
    wood((x*side,y+.046,0),(.522,.128,2*D+.26),pick(['F0CD9B','ECC79A','E6BE90','EBC292']),.003,.53,(0,0,-side*8.0))
   wood((side*W,3.45,0),(.296,.223,D*2),TRIM,.022,.324)
  for end in [-1,1]:
   with group((0,0,D*end)):
    emit([(-W,H,0),(W,H,0),(0,4.56,0)],[[0,1,2]] if end<0 else [[2,1,0]],WALL,pattern=4)
    wood((0,H,-end*.074),(14.56,.175,.22),TRIM,.022,.29)
  wood((0,4.441,0),(.248,.229,D*2),TRIM,.024,.35)
  for z in [-5.18,-2.31,.43,3.2,5.18]:
   for side in [-1,1]:wood((side*W*.5,3.89,z),(7.31,.222,.195),TRIM,.023,.3,(0,0,-side*8))
   if z in [-2.31,3.2]:
    wood((0,3.454,z),(14.36,.211,.202),TRIM,.019,.29)
    for side in [-1,1]:
     plank((side*6.,3.47,z),(side*7.19,2.55,z),.14,.15,HONEY,.013)
   if z==.43:wood((0,3.46,z),(14.4,.226,.253),TRIM,.028,.28)
  pendant((0,4.42,-1.8),1.23,.365,'3B8D90')
  for x in [-.79,.79]:
   pendant((x,3.389,-2.31),.372,.179,HONEY,False)
  pendant((0,3.37,3.2),.445,.267,TEAL)
  for x in [-4.8,4.8]:
   for z in [-2.32,3.2]:pendant((x,3.37,z),.61,.278,TEAL if x<0 else COPPER)
  for z in [3.2,-2.325]:
   for side in [-1,1]:
    path=[(side*(1.53+i*.29),3.358-.49*sin(pi*i/18),z+.133) for i in range(19)]
    tube(path,.012,DARK,5)
    for pos0 in path[1:-1]:oval(pos0,.039,'FFECAC',8,5,pat=3)

