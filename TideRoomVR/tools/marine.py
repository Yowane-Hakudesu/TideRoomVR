"""Original sea craft, petrels and coastal geology, in metres."""
from ports import *
def forests():
 # The largest eastern promontory is split by a weathered sea arch.
 with group(name='Azure_arch'):
  x=18.16;z=-25.8
  for j in [-1,1]:
   q=(x+j*3.424,SEA,z-j*1.31)
   cliff(q,2.84,3.48,2.067+.59*j,'7CB363',1.09*j,39,.39)
   shore(q,2.84,3.48,1.09*j,.784,19)
   for i in range(5):
    xx=R(-1.62,1.62)
    needle((q[0]+xx,.814+.475*j,q[2]+R(-1.,1.)),R(1.235,2.414),'42836C',False)
  with group((x,SEA,z),21.):
   a=np.linspace(-.167,pi+.167,39)
   rad=2.116+.066*np.cos(11*a)
   thickness=.554+1.18*np.cos(a)**2
   sec=np.linspace(0.,pi*2,13)[None,:]
   u=rad[:,None]+thickness[:,None]*np.cos(sec)
   pts=np.stack([u*np.cos(a[:,None]),1.29*u*np.sin(a[:,None])+.623+.147*np.cos(13*a[:,None]),1.083*thickness[:,None]*np.sin(sec)],-1)
   co=blend('4B7085','B2B49A',np.clip(pts[...,1]/3.83,.0,1.))
   grid(pts,co.reshape(-1,3),ROCK)
   for j in range(8):
    a=R(.39,2.84)
    knot((2.823*cos(a),3.239*sin(a)+.591,R(-.33,.28)),(.69,.42,.516),'70A358',6,4)
 # Beyond the harbour are smaller, progressively bluer outcrops.
 for side in [-1,1]:
  with group(name='Eastern_pines' if side>0 else 'Western_pines'):
   for j,(xx,z,r,h) in enumerate([(14.,-15.38,3.157,1.625),(22.9,-11.491,4.88,3.034),(18.618,-1.015,3.533,1.814),(25.726,6.318,6.378,3.921),(11.44,15.71,4.47,2.254)]):
    x=side*xx
    fl=R(0.,2*pi)
    if side<0. and not j:x-=1.681;z+=1.71
    if side>0. and not j:x+=1.31
    center=(x,SEA,z)
    cliff(center,r,r*.866,h,pick(['A8C364','73A954','86B567']),fl,26,.394)
    shore(center,r,.866*r,fl,h*.36,13)
    for k in range(12):
     a=k*2*pi/12.
     q=R(.48,.79)
     p=(x+sin(a)*r*q,SEA+h*(1.019-.317*q),z+cos(a)*r*.866*q)
     c=pick(['3F766A','407E62','579445','8CAC61','306D68'])
     (needle if k%3 else grove)(p,R(.39,1.241)*min(h,2.843),c,False)
    if j==2:cottage((x,SEA+h-.112,z),1.785,1.792,1.276,'D15142','FFE7C6',side*-74,1)
    if j==3:
     for m in [-1,1]:cottage((x+.51*m,SEA+h-.201,z+1.665*m),1.882,2.32,R(1.657,2.305),angle=-side*67.)
 for s in [-1.,1.]:
  with group(name='Reef_'+('Dawn' if s>0 else 'Dusk')):
   for k in range(13):
    a=R(.014,2.875)
    r=R(34.,46.)
    y=R(.208,1.057)
    stone((s*r*sin(a),SEA-.015,-r*cos(a)),(y*R(1.11,2.99),y,y*1.91),pick(['6D97A3','729FA5','789888']))
def dinghy(large=True):
 # Local X is the keel direction, bow is +X.
 n=25 if large else 15
 parts=[(-.168,.36,'142E49'),(-.016,.72,'2D5872'),(.044,.813,'D7463F'),(.153,.936,'DF5144'),(.191,.974,'F2D19F'),(.221,1.,'FAF0CC'),(.283,1.024,'9D674C'),(.284,.955,'663B37'),(.2,.887,'BD844E'),(.121,.814,'BC8149'),(.127,.003,'ECD290')]
 a=np.linspace(-pi,pi,n+1)
 pts=[];colors=[]
 for j,(y,r,c) in enumerate(parts):
  x=.936*np.cos(a)*r
  z=.384*r*np.sin(a)*(1.-.379*np.cos(a))
  sy=y+.114*np.maximum(.0,np.cos(a))**3+.04*np.cos(2*a)
  pts.append(np.stack([x,sy,z],-1))
  colors.append(np.tile(rgb(c),(n+1,1)))
 grid(v(pts),v(colors).reshape(-1,3),ROCK)
 for x in [-.4,.034,.42]:box((x,.235,0),(.107,.043,.457),'E2A962')
 if not large:
  for s in [-1,1]:
   beam((-.58,.246,.092*s),(.78,.258,.054*s),.018,'764234',6)
   oval((.725,.264,.047*s),(.206,.043,.082),'9C5941',7,3)
  flat_ring((.075,.304,0),.14,.033,RUBY,14,6)
  return
 cyl((-.138,1.117,0),.023,1.931,'6C524C',10,top=.017)
 beam((-.15,.457,0.),(.81,.467,0.),.021,'694135',7)
 beam((-.15,.457,0.),(-.833,.465,0),.018,'694135',7)
 for side in [1,-1]:
  h=1.482 if side==1 else 1.195
  width=.924 if side==1 else .671
  for j,(lo,hi,c) in enumerate([(0,.069,'DF603D'),(.069,.108,IVORY),(.108,.172,'EB8750'),(.172,.999,'FFFAE4')] if side>0 else [(0.,.116,IVORY),(.116,.823,'FFBE4E'),(.823,.999,IVORY)]):
   t,u=np.meshgrid(np.linspace(lo,hi,6),np.linspace(0.,1.,9),indexing='ij')
   x=-.138+side*(.043+width*u*(1.-t)**.89)
   y=.468+t*h+.034*np.sin(u*pi)*(1.-t)
   z=.169*np.sin(u*pi)*(1.-t*t)
   grid(np.stack((x,y,z),-1),c,SAIL,flip=side==1)
  beam((-.138,1.97,0),(.91 if side>0 else -.885,.367,0.),.006,'F7DFB2',5)
 # Pennant, deck cabin, tow eye and portholes.
 t,u=np.meshgrid(np.linspace(.0,1.,5),np.linspace(.0,1.,3),indexing='ij')
 grid(np.stack((-.13-.398*t,2.025+.176*(1-t)*(u-.5)+.027*np.cos(t*3.32),.037*np.sin(t*6.11)),-1),'EA4D3B',SAIL)
 box((-.397,.312,0),(.313,.159,.399),IVORY,.023)
 box((-.397,.394,0),(.356,.065,.428),'478797',.014)
 for side in [-1,1]:
  for dx in [-.085,.085]:
   box((-.397+dx,.337,side*.199),(.096,.087,.018),BLUE,pat=WINDOW)
  for x in [-.593,.45]:
   ring((x,.217,.288*side),.097,.021,IVORY,13,6)
def petrels():
 for j,(x,y,z,sz) in enumerate([(0,.0,0,1.1),(-1.52,.628,-1.4,.951),(-.72,.387,-.78,.843),(-.86,-.33,1.17,1.021),(-2.121,.181,1.942,.876)]):
  with group((x,y,z),(-9+5*j,0,0),sz):
   oval((.012,.0,.0),(.201,.073,.069),'F9F0DB',8,4)
   oval((.136,.047,.0),.071,'FFFCED',8,4)
   oval((.207,.039,.0),(.083,.025,.029),'E99A3E',6,4)
   for s in [1,-1]:
    t,u=np.meshgrid(np.linspace(0.,1.,9),np.linspace(0.,1.,4),indexing='ij')
    x=.04+.038*np.sin(t*pi*2.)-t**3*.191+.194*(u-.54)*(1.-t**5.11)
    y=.11*np.sin(t*pi*1.031)+.051*t+.026*np.sin(u*pi)
    z=t*.654*s
    co=blend('EFEEE7','3D5975',np.clip((t-.746)*8,.0,1.))
    grid(np.stack([x,y,z],-1),co.reshape(-1,3),SAIL,uv=np.stack([t,np.full_like(t,j*1.673)],-1),flip=s<0)
   emit([(-.148,.0,.0),(-.353,.026,-.078),(-.353,.012,.082)],[[0,1,2]],'EEE9DC')
def visiting_ray():
 # A small blue whale gently rolls to the surface on a long cycle.
 t,u=np.meshgrid(np.linspace(0,1,30),np.linspace(0.,2*pi,23),indexing='ij')
 r=np.power(np.maximum(np.sin(t*pi),0.),.466)*(1.471-t*1.25)
 x=(t-.5)*4.29;y=r*.861*np.cos(u)+.777*t**4
 z=r*np.sin(u)
 co=blend('4069A1','DEE6F3',np.clip((-np.cos(u)-.072)*8,.0,1.))
 grid(np.stack((-x,y,z),-1),co.reshape(-1,3),ROCK)
 for s in (-1,1):
  oval((1.47,.146,s*.824),(.096,.097,.043),'183055',8,4)
  oval((1.497,.181,s*.862),.028,'FFF8ED',7,4)
  oval((.338,.048,s*.908),(.619,.151,.274),'345991',11,6,a=(0,s*27,14))
  with group((-1.945,.643,0),(0,0,-23)):
   t,u=np.meshgrid(np.linspace(0.,1.,11),np.linspace(0.,2*pi,9),indexing='ij')
   r=.16+.174*np.sin(t*pi)-.154*t*t
   x=-t*.615+r*np.cos(u)
   y=.146*np.sin(u)*(1.-t**3)+.517*t*t
   z=s*t*1.11
   grid(np.stack([x,y,z],-1),'4878AD',ROCK,flip=s<0)
def hulls():
 with group(name='Saffron'):
  dinghy(True)
 with group(name='Rowboat'):
  dinghy(False)
 with group(name='Wingbeats'):
  petrels()
 with group(name='Deep_blue'):
  visiting_ray()

