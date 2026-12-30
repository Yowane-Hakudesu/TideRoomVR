from cove_geo import *
CREAM='ffefcd';WARM='F9D295';SKIN='ffe6ba';PORCELAIN='FFF4E5'
BLUE='407CA2';TEAL='389099';NAVY='243F60';INK='34253A';SEA='67BDC1';MINT='A9D9C4';SLATE='49678A'
GOLD='E9AC53';BRASS='BA7940';COPPER='B56342';DARK='694032';OAK='B97144';HONEY='D79158';ASH='E9B981';LIGHT='F4CCA0'
PINK='F59689';RED='D95F4D';BERRY='A53F4A';VIOLET='896A99';SKY='95CEF2';SUN='FFD66F'
LEAVES=['649252','789D56','3D7D56','326557','729464','94B657','4D8463','79995C']
BOOKS=[TEAL,COPPER,SLATE,'597871','DEAD50','963F44','427279','CF7444','776E8B','CC9874','8F4833']
def whale(p,s=1,c=BLUE,a=0,toy=True):
 with group(p,a,s):
  oval((0,.015,0),(.325,.248,.226),c,20,12,pat=2)
  oval((0,-.081,.014),(.293,.162,.219),PORCELAIN,18,10,pat=2)
  for x in [-1,1]:
   oval((.227*x,.025,.159),(.021,.026,.02),INK,10,7)
   oval((.224*x,.034,.181),.006,PORCELAIN,7,5)
   oval((.227*x,-.018,.162),(.039,.016,.012),PINK,9,6,a=x*46)
   oval((.31*x,-.06,-.015),(.131,.043,.083),c,12,7,a=(7,-x*17,-x*22),pat=2)
   oval((.109*x,.05,-.33),(.15,.042,.079),c,10,6,a=(23,25*x,x*29))
  tube([(.018*math.sin(t),-.02-.008*cos(t),.231) for t in np.linspace(-1.2,1.2,7)],.004,INK,4)
  if toy:
   cyl((0,.261,0),.095,.065,CREAM,16,b=.009)
   cyl((0,.236,0),.10,.027,NAVY,16)
   star((0,.252,.104),.022,GOLD)
def painting(p,w,h,style=0,angle=0):
 with group(p,angle):
  wood((0,0,0),(w+.14,h+.14,.07),pick([DARK,HONEY,'cc9256']),.013)
  box((0,0,.036),(w+.055,h+.055,.014),CREAM)
  box((0,0,.045),(w,h,.007),['519CBC','334A73','B7D3BE','EC825C'][style%4])
  flat_disc((.21*w,.21*h,.05),.137*min(w,h),[SUN,CREAM,WARM,'FFDC88'][style%4],24,(90,0,0))
  for j in range(3):
   x=np.linspace(-w*.5,w*.5,22)
   y=(-.06-j*.105+.04*np.sin(x/w*7+j*1.8)+.024*np.cos(x/w*18+j*3))*h
   pts=np.array([[[xx,-h*.5,z],[xx,yy,z]]for xx,yy in zip(x,y) for z in [.052+.002*j]])
   grid(pts,[[SEA,TEAL,BLUE],[BLUE,SLATE,NAVY],[SKY,BLUE,TEAL],[PINK,'CC5A54',BERRY]][style%4][j])
  if style%2==0:
   # A tiny gaff-rigged boat.
   with group((-.13*w,.06*h,.063),0,min(w,h)):
    frontquad([[-.24,-.052,0],[.18,-.052,0],[.25,.004,0],[-.28,.004,0]],'734332')
    wood((-.01,.135,.007),(.014,.31,.009),DARK,0)
    emit([[-.244,.028,.008],[-.034,.028,.008],[-.034,.275,.008]],[[0,1,2]],CREAM)
    emit([[.014,.03,.008],[.17,.03,.008],[.014,.228,.008]],[[0,1,2]],PINK)
  for i in range(5):
   star((R(-.45,.39)*w,R(.17,.44)*h,.062),R(.012,.038)*min(w,h),CREAM,4,.29)
def pot(p,size=.42,style=0,a=0,palette=None):
 with group(p,a,size):
  c=palette or pick([COPPER,TEAL,CREAM,'C37759','3F6774'])
  lathe((0,0,0),[(.14,0),(.18,.031),(.216,.29),(.24,.302),(.242,.355),(.208,.356),(.198,.32),(0,.32)],c,14,caps=True)
  flat_ring((0,.236,0),.213,.011,CREAM,14,4)
  cyl((0,.338,0),.20,.025,'543B33',12)
  for k in range(8 if not style else 12):
   ang=137.5*k
   az=rot(ang)
   height=(.51+.68*(1.-k/(10 if not style else 15)))*R(.8,1.13)
   drift=R(.16,.29)+k*.012
   p0=v([0,.32,0])
   p1=v([drift*.50,height*.81,0])
   p2=v([drift,height,0])
   with group(a=az):
    beam(p0,p1,.009,'466D45',5,.008)
    ts=np.linspace(0,1,6)
    span=R(.066,.123)
    w=(np.sin(ts*pi)**.77)*span+.001
    c=pick(LEAVES)
    along=p1+(p2-p1)*ts[:,None]+v([.21,0,0])*ts[:,None]**2
    along[:,1]+=np.sin(ts*2.68)*.11-ts**4*.09
    pts=np.stack([along-v([0,.25,1])*w[:,None],along,along+v([0,-.25,1])*w[:,None]],axis=1)
    grid(pts,c,flip=True)
    if k%3==0:beam(p1,along[3],.005,'ABBA66',4,.003)
   if style==2 and k<6:
    head=az@v([drift*.87,height+.055,0])
    beam(az@p1,head,.006,'768F4A',5)
    oval(head,.065,pick([PINK,CREAM,SUN,RED]),9,6)
def trailing(p,length=1.):
 for j in range(5):
  x=p[0]+(j-2)*.068
  n=int(R(.45,1)*length/.075)+1
  path=[]
  for i in range(n):
   u=i*.074
   q=v([x+.033*sin(11*u+j),p[1]-u,p[2]+.053*cos(8*u+j)])
   path.append(q)
   if i:
    sign=1 if i%2==0 else -1
    oval(q+v([sign*.029,-.007,.018]),(.043,.067,.017),pick(LEAVES),7,4,(6,sign*26,sign*44))
  if n>1:tube(path,.006,'547644',4)
def pillow(p,size=.55,c=CREAM,ang=(0,0,-7),mark=True):
 with group(p,ang,size):
  cushion((0,0,0),(.52,.51,.204),c,q=.58)
  t=np.linspace(0,2*pi,29)
  pts=np.stack([spow(np.sin(t),.53)*.492,spow(np.cos(t),.53)*.482,.102+t*0],axis=1)
  tube(pts,.012,CREAM,5,2,True)
  if mark:
   star((0,.01,.208),.205,SUN if c!=WARM else CREAM,5,.55)
   for i in [-1,1]:star((.23*i,.18*i,.201),.063,CREAM,4,.34)
def pendant(p,length=.6,r=.26,c=TEAL,shade=True):
 with group(p):
  cyl((0,-.04,0),r*.37,.09,BRASS,12,b=.015)
  beam((0,-.07,0),(0,-length,0),.016,DARK,7)
  cyl((0,-length,0),r*.21,r*.56,BRASS,10,b=.018)
  oval((0,-length-r*.65,0),r*.52,'FFDE9A',14,7,pat=3)
  if shade:
   lathe((0,-length,0),[(r,-r*.85),(r*.996,-r*.72),(r*.77,-r*.47),(r*.56,-r*.18),(r*.34,-r*.085),(.022,0)],c,22)
   flat_ring((0,-length-r*.84,0),r,.014,GOLD,24)
  light((0,-length-r*1.2,0),3.5,.9,True)
def tall_lamp(p,size=1.,c='FFDA98'):
 with group(p,0,size):
  cyl((0,.041,0),.22,.078,DARK,20,b=.021,pat=1)
  cyl((0,.097,0),.136,.067,BRASS,16,b=.016)
  cyl((0,.807,0),.02,1.45,'996543',10)
  oval((0,1.267,0),(.067,.16,.067),HONEY,10,8)
  lathe((0,1.56,0),[(.329,-.205),(.216,.205)],c,24,pat=3)
  for y,r in [(1.355,.329),(1.765,.216)]:flat_ring((0,y,0),r,.011,BRASS,24,5)
  for j in range(14):
   with group(a=j*360/14):beam((.33,1.35,0),(.217,1.765,0),.0065,SKIN,5)
  oval((0,1.47,0),.1,CREAM,12,6,pat=3)
  light((0,1.46,0),max(1.6,size*2.9),1.,True)
def mug(p=(0,0,0),c=TEAL,angle=0,style=0,s=1):
 with group(p,angle,s):
  lathe((0,0,0),[(0,-.051),(.035,-.051),(.049,-.038),(.056,.04),(.055,.051),(.049,.052),(.046,.042),(.04,-.035),(0,-.035)],c,18)
  flat_ring((0,.048,0),.053,.0035,CREAM,18,5)
  ring((.051,.003,0),.029,.008,c,14,5,span=(-105,106))
  cyl((0,.037,0),.046,.004,'723925' if not style else 'E49146',16)
  star((0,0,.055),.017,SUN,5)
def sweet(p=(0,0,0),c='DA8F45',a=0,r=.062):
 with group(p,a,r):
  cyl((0,0,0),1,.39,c,16,b=.10)
  for j in range(7):
   t=j*2.42;d=.1+.1*j
   oval((d*sin(t),.191,d*cos(t)),(.095,.053,.088),'663324',6,4)
def platter(p,r=.184,full=True):
 with group(p):
  lathe((0,0,0),[(0,.004),(.6*r,.005),(r,.041),(.97*r,.051),(.56*r,.014),(0,.014)],CREAM,22)
  flat_ring((0,.046,0),.94*r,.004,TEAL,20,5)
  if full:
   for j in range(4):sweet((sin(j*1.57)*r*.4,.04+j*.004,cos(j*1.57)*r*.4),pick(['B77438','DFA052','E3AA5E']),a=(6,j*90,6),r=r*.31)
def bottle(p,c=SEA,s=1):
 with group(p,0,s):
  lathe((0,0,0),[(0,0),(.068,0),(.078,.015),(.078,.142),(.04,.19),(.035,.253),(.043,.26),(.039,.274),(0,.275)],c,12)
  cyl((0,.28,0),.034,.038,HONEY,10,pat=1)
  cyl((0,.083,0),.079,.079,CREAM,12)
  star((0,.086,.081),.026,TEAL,4)
def book(p=(0,0,0),s=1,c=TEAL,a=0,opened=True):
 with group(p,a,s):
  if not opened:
   box((0,0,0),(.161,.041,.23),CREAM,.004,0)
   box((-.082,0,0),(.018,.054,.243),c,.006)
   for sign in [-1,1]:box((0,.024*sign,0),(.176,.008,.243),c,.003)
   star((0,.029,0),.042,GOLD,5,.55,(-90,0,0))
   return
  for sign in [-1,1]:
   with group((sign*.057,0,0),(0,0,sign*10)):
    box((0,-.012,0),(.126,.013,.159),c,.004)
    box((0,0,0),(.119,.015,.15),CREAM,.005)
    box((0,.009,0),(.118,.003,.148),PORCELAIN)
    for i in range(7):
     if sign>0 and i<4:continue
     box((0,.011,.016*i-.05),(.086 if i not in (2,6) else .054,.0008,.003),SLATE)
    if sign>0:star((0,.012,-.026),.032,TEAL,5,.52,(-90,0,0))
  box((0,-.013,0),(.014,.012,.16),GOLD,.003)
def stack(p,s=1,count=3):
 for i in range(count):book((p[0],p[1]+(.03+i*.059)*s,p[2]),s,pick(BOOKS),R(-13,13),False)
def bookrow(x1,x2,y,z,scale=1.):
 x=x1
 while x<=x2-.05:
  w=R(.036,.09)*scale
  h=R(.217,.35)*scale
  c=pick(BOOKS)
  with group((x+w*.5,y+h*.5,z+R(-.02,.02))):
   box((0,0,0),(w,h,.19*scale),c,.003 if w>.072 else 0)
   for dy in [-.36,.28]:
    box((0,h*dy,.096*scale),(w*.90,.009,.003),pick([GOLD,CREAM,DARK]))
   if w>.066:star((0,.023,.097*scale),.014,CREAM,4)
  x+=w+.005
def toy_ball(p=(0,0,0),r=.108):
 with group(p,0,r):
  for j in range(8):
   ang=np.linspace(j*pi/4,(j+1)*pi/4,5)
   u,t=np.meshgrid(np.linspace(-pi/2,pi/2,13),ang,indexing='ij')
   xyz=np.stack([np.cos(u)*np.sin(t),np.sin(u),np.cos(u)*np.cos(t)],axis=-1)
   grid(xyz,[RED,CREAM,SEA,CREAM,GOLD,CREAM,BLUE,CREAM][j],norms=xyz,flip=True)
  for j in [-1,1]:cyl((0,j*.99,0),.142,.019,SKIN,12)
def folded_ship(p=(0,0,0),s=1):
 with group(p,0,s):
  for i in [-1,1]:
   emit([(-.119,.04,.048*i),(-.082,-.01,.034*i),(.082,-.01,.034*i),(.119,.04,.048*i)],[[0,1,2],[0,2,3]],TEAL)
   emit([(-.053,.016,.03*i),(.065,.016,.03*i),(.014,.109,0)],[[0,1,2]],CREAM)
  box((0,.012,0),(.17,.03,.073),DARK,.007)
def hanging_flags(path,r=.11):
 tube(path,.007,DARK,5)
 for i in range(1,len(path)-1,2):
  q=path[i]
  emit([v(q)+v([-.79*r,0,0]),v(q)+v([0,-1.62*r,.014]),v(q)+v([.79*r,0,0])],[[0,1,2]],[RED,TEAL,WARM,SEA,PINK][(i//2)%5],pattern=2)
def stools(p,h=.42,r=.29,c=SEA):
 with group(p):
  for j in range(4):
   with group(a=j*90+45):
    beam((r*.83,0,0),(r*.59,h-.06,0),.032,HONEY,8,.041,1)
  cyl((0,h-.065,0),r,.091,HONEY,22,b=.023,pat=1)
  oval((0,h,0),(r,.055,r),c,20,8,q=.71,pat=2)
  flat_ring((0,h,0),r,.008,CREAM,20,5)

