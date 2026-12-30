"""Tideglass cape, keeper's cottage, fishers' harbour and tide mill."""
from littoral import *
TOWER=(3.68,.462,-24.39)
MILL=(-12.38,2.413,-32.28)
ROOFS=['BC4538','E96B49','DB513B','CC6148','5A8A98','27798A','307995','414F72']
WALLS=['FFF0CA','FFF4DF','FFD898','FBAF8A','F0DAD2','DFE8D1']
def pane(x,y,z,w,h,t=0):
 box((x,y,z),(w,h,.042),'293F55')
 box((x,y,z+.026),(w*.753,h*.819,.023),'F5AD57',pat=WINDOW)
 if t:
  box((x,y-.04*h,z+.043),(w*.054,h*.823,.026),IVORY)
  box((x,y+.067*h,z+.038),(w*.86,h*.066,.021),IVORY)
  box((x,y-.52*h,z+.049),(w*1.19,h*.122,.113),RUBY)
def cottage(p,w,d,h,roof=None,c=None,angle=0,detail=0):
 roof=roof or pick(ROOFS);c=c or pick(WALLS)
 with group(p,angle):
  high=h+.276*w
  box((0,h*.47,0),(w,h*1.085,d),c)
  for k in [-1,1]:
   z=k*d*.5
   emit([(-w*.5,h,z),(w*.5,h,z),(0,high,z)],[[0,1,2] if k>0 else [0,2,1]],c)
   x=k*w*.281
   box((x,h+.119*w,.0),(.65*w,.097*w,d+.172*w),roof,a=(0,0,-k*29))
   box((x,h+.086*w,.0),(.646*w,.078*w,d+.176*w),tint(roof,.69),a=(0,0,-k*29))
   if detail>1:
    for j in range(5):
     box((k*w*(.095+.106*j),high-w*(.051+.058*j)+.056*w,0),(.026*w,.03*w,d+.179*w),tint(roof,.88))
   with group(a=-90*k):
    for j in [-1.,1.]:
     pane(j*d*.222,h*.571,w*.5,.155*d,.322*h)
  z=d*.5
  box((w*.139,h*.338,z+.006),(w*.203,h*.692,.071),'824737')
  box((-.03*w,.068*h,0.),(w*1.066,h*.149,d*1.039),tint(c,.69))
  if detail or R(.0,1.)<.5:
   block=w*.157
   box((-.271*w,high-.034*w,-.176*d),(block,.413*w,block),'C3886F')
   box((-.271*w,high+.157*w,-.176*d),(block*1.27,.076*w,block*1.27),tint(roof,.72))
  pane(-.252*w,.571*h,z+.01,.22*w,.335*h,detail)
  pane(.359*w,.575*h,z+.01,.145*w,.312*h,detail)
  if detail:
   # Two louvred shutters, flower boxes and a lintel.
   for k in (-1.,1.):
    box(((-.252+.167*k)*w,.579*h,z+.038),(.08*w,.33*h,.046),tint(roof,1.174))
    box(((-.252+.166*k)*w,.683*h,z+.063),(.092*w,.017*h,.019),tint(roof,.7))
   box((-.252*w,.358*h,z+.087),(.318*w,.094*h,.163),COPPER)
   box((-.253*w,.415*h,z+.099),(.319*w,.046*h,.172),SAGE)
   for j in range(5):
    oval(((-.38+.064*j)*w,h*.453,z+.13),.033*w,['FFC176','FF9B77','FFF6BA'][j%3],6,3)
   beam((0,high+.056*w,-d*.5-.072*w),(0,high+.056*w,d*.5+.072*w),.042*w,tint(roof,1.11),7)
   cyl((0,h+.098*w,z+.028),.069*w,.058,BLUE,11,a=(90,0,0))
   cyl((0,h+.098*w,z+.064),.052*w,.032,WHEAT,11,a=(90,0,0),pat=WINDOW)
   box((w*.139,h*.78,z+.134),(.32*w,.05*w,.31),roof,a=(12,0,0))
   oval((.19*w,h*.337,z+.058),.023*w,'F9B553',6,4)
def fence(path,color='FFF0CC',h=.51):
 for i,a in enumerate(path):
  box((a[0],a[1]+h*.51,a[2]),(.092,h*1.16,.092),color)
  if i>0:
   for v0 in [.374,.856]:
    diff=v([0,h*v0,0])
    plank(v(path[i-1])+diff,v(a)+diff,.057,.064,color,0.,0)
def lighthouse():
 # Red and ivory masonry, ribbed canopy, glass lamp and wrap-around gallery.
 with group(TOWER,-16):
  cyl((0,.073,0),1.088,.198,'4D5961',28,b=.033)
  cyl((0,.219,0),.912,.186,'F5C38B',28,b=.024)
  for j in range(5):
   r=.85-j*.062
   col=['FFF0CC','E35340','FFF3DE','DE4D40','FFF1D4'][j]
   cyl((0,.285+.521*(j+.5),.0),r,.523,col,36,top=r-.062)
  for j in range(4):
   with group(a=90*j):
    for k in [0,1]:
     with group((0,1.524+k*1.037,.719-.125*k),(6.7,0,0)):
      box((0,0,.0),(.211,.307,.026),BLUE)
      box((0,.0,.019),(.154,.234,.02),'FFF7AB',pat=WINDOW)
      box((0,-.142,.03),(.256,.045,.086),'B16043')
  box((0,.592,.819),(.479,.827,.079),DEEP)
  cyl((0,.98,.824),.242,.08,DEEP,22,a=(90,0,0))
  cyl((0,.965,.878),.164,.048,'E4BB6C',18,a=(90,0,0),pat=WINDOW)
  box((0,.55,.876),(.365,.703,.051),'3B91A0')
  for i in range(3):box((0,.211-i*.081,1.012+i*.126),(.599,.112,.298),tint('C29978',1.078-.134*i))
  cyl((0,2.972,.0),.607,.235,BLUE,36,top=.89)
  cyl((0,3.132,.0),.943,.113,'243956',34,b=.024)
  cyl((0,3.201,0),.86,.058,'E0844C',28)
  cyl((0,3.292,0),.556,.205,'376480',22)
  cyl((0,3.738,0),.51,.765,'FFE99A',24,pat=WINDOW)
  for j in range(18):
   with group(a=j*20):
    if j%2==0:
     cyl((.512,3.725,0),.032,.815,'21354B',7)
     beam((.543,2.771,0),(.86,3.065,0),.035,DEEP,6)
    cyl((.877,3.449,0),.019,.465,'294253',6)
  for y in (3.41,3.683):flat_ring((0,y,0),.876,.018,'29465F',36,5)
  for y in (3.377,4.133):cyl((0,y,0),.602,.086,'264665',24)
  cyl((0,4.192,0),.796,.112,'622E33',24,top=.712)
  cyl((0,4.434,0),.812,.438,'DE4735',32,top=.154)
  for j in range(12):
   with group(a=30*j):
    beam((.802,4.226,0.),(.102,4.67,.0),.018,'F78446',5)
  cyl((0,4.665,0),.19,.106,BLUE,18)
  cyl((0,4.943,0),.026,.482,'7F4C39',8)
  oval((0,4.779,0),.126,'FFA732',12,7)
  star((0,5.152,0),.143,'FFD064',4,.39,pat=WINDOW)
  emit([[0,4.843,0],[-.447,4.91,0],[0,5.056,0]],[[0,1,2]],RUBY)
def lamp(p,h=1.5,small=False):
 with group(p,s=h):
  cyl((0,.4,0),.027,.803,BLUE,8,top=.017)
  cyl((0,.098,0),.061,.189,DEEP,9,top=.038)
  cyl((0,.775,0),.06,.054,DEEP,9)
  cyl((0,.864,0),.065,.14,'FFF0B4',8,top=.098,pat=WINDOW)
  if not small:
   for i in range(4):
    with group(a=45+i*90):beam((.065,.795,0),(.103,.937,0),.009,DEEP,5)
  cyl((0,.973,0),.133,.091,DEEP,8,top=.023)
  oval((0,1.013,0),.023,COPPER,6,3)
def beacon_cape():
 x,_,z=TOWER
 center=(x-.506,SEA,z+.237);rx=4.351;rz=3.65
 with group(name='Lantern_cape'):
  cliff(center,rx,rz,1.479,'A2C364',.64,59,.17,'878F93','9FAD73')
  shore(center,rx,rz,.64,.727,35)
  # Use the generated surface for a conforming cobble path. Step down to the pier.
  from scipy.interpolate import LinearNDInterpolator
  top=cg.G['Lantern_cape'][1][0]
  ground=LinearNDInterpolator(top[:,[0,2]],top[:,1],fill_value=-.23)
  ts=np.linspace(0.,1.,46)[:,None]
  us=np.linspace(-1.,1.,8)[None,:]
  def centerline(t,u):
   vi=t*2.285+1.016
   xx=x+.173*np.sin(2*pi*t)-.503*t+u*.362
   zz=z+vi+u*.024
   yy=np.maximum(.484-.523*t**2.73,ground(xx,zz)+.062)
   return np.stack([xx,yy-(u*u)*.028,zz],-1)
  grid(centerline(ts,us),'EEC685',ROCK)
  for side in [-1,1]:
   fence([tuple(centerline(k,side*1.23)) for k in [.04,.196,.353,.526,.711,.895]],h=.382)
   for i in range(10):
    k=i*.096
    b0=centerline(k,side*.93)
    box(b0,(.115,.066,.156),'FFECB8',.012,a=15.*sin(k*2*pi))
  lighthouse()
  cottage((x-1.992,.354,z+.46),1.731,1.429,1.038,'318699','FFF2D7',18,2)
  cottage((x-1.803,.332,z-1.029),1.42,1.254,1.295,'DE6745','FFCC9E',29)
  fence([(x+1.069+i*.539,.38-.024*i,z+1.21-i*.231) for i in range(4)])
  lamp((x-1.173,.341,z+1.771),.962)
  for j in range(17):
   a=R(-2.14,2.29)+pi
   xp,zp=rx*.751*sin(a)-.521,rz*.629*cos(a)+.314
   if -2.762<xp<.72 and abs(zp)<1.537:continue
   c=pick(['477D60','307464','498753','618947','6E995C'])
   (needle if j%3 else grove)((x+xp,.079,z+zp),R(1.04,2.18),c,j%2==0)
  for j in range(35):
   a=R(-1.48,1.43)
   xx=x-.587+sin(a)*rx*.841
   zz=z+.174+cos(a)*rz*.788
   if abs(xx-(x-.501))<.889:continue
   w=R(.214,.743)
   knot((xx,.165,zz),(w,.536*w,w*.79),pick(['709544','76AD51','95BB5B','4F854B']),7,4)
   if j%2:flowers((xx,.29+w*.47,zz),.342,['FFF3CF','FFAE64','FF9382'],6)
  with group((x-.53,SEA+.36,z+3.44),-13.):
   dock(3.38,.85,3,light=True)
   for i in range(7):
    box((0,.934-i*.139,.211*i-.328),(.987,.153,.251),'BB7751',.008)
    for s in [-1.,1.]:
     box((.468*s,.987-.139*i,.211*i-.322),(.074,.095,.247),'F1D087',.008)
   for s in [-1.,1.]:
    for k in [0.,.5,1.]:
     beam((s*.436,.87-.837*k,-.292+k*1.278),(s*.436,1.357-.837*k,-.292+k*1.278),.038,IVORY,7)
    beam((s*.436,1.357,-.292),(s*.436,.52,.986),.042,'E8AE6B',8)
def dock(length,width,n=4,light=False):
 for i in range(14):
  box((0,0.,length*(i+.5)/14.),(width,.082,length/14.-.014),pick(['BA7340','BF7B51','D9905A','DD9F69']))
 for s in [-1,1]:
  beam((s*width*.326,-.093,0),(s*width*.326,-.093,length),.083,'75453D',7)
  for j in range(n):
   z=(.06+.896*j/(n-1))*length
   cyl((s*.501*width,-.219,z),.061,.847,'7C4A39',7)
   cyl((s*.501*width,.164,z),.069,.107,IVORY,7)
 if light:lamp((-.502*width,.0,length*.925),1.152,True)
def mill():
 with group(MILL,18.):
  cyl((0,.955,0),.792,1.921,'FFF5DC',16,top=.539)
  cyl((0,2.154,.0),.772,.658,'C55D45',16,top=.102)
  cyl((0,1.942,.0),.771,.085,'833F36',17)
  for j in range(4):
   with group(a=j*90):
    pane(.0,.835,.685,.27,.485,1)
  beam((0,1.619,.242),(0,1.619,.881),.073,BLUE,8)
 # Local origin for the rotation is written into the Godot scene.
 with group(name='Tide_sails'):
  for j in range(4):
   with group(a=(0.,.0,j*90.)):
    box((0,.781,0),(.072,1.57,.074),'794535')
    box((.158,.958,0),(.257,1.064,.047),'FFF2CE')
    for k in range(5):box((.16,.538+.207*k,.028),(.313,.031,.014),'A57657')
    box((.291,.939,.0),(.032,1.108,.081),'BA754E')
  cyl((0.,.0,.085),.152,.14,RUBY,12,(90,0,0))
def port():
 with group(name='Village'):
  c=(-10.14,SEA,-31.733)
  cliff(c,7.873,4.69,1.84,'86B664',1.72,64,.41)
  shore(c,7.873,4.69,1.72,.933,37)
  cliff((-12.572,SEA,-33.033),4.741,3.38,3.43,'90B962',1.066,51,.28)
  mill()
  # Ochre houses on several levels, staggered roof ridges and a quay.
  for x,z,y,w,depth,h,a in [
    (-15.53,-30.65,.622,1.987,1.23,1.855,27),
    (-13.726,-30.311,.778,1.52,1.963,1.46,16),
    (-12.038,-29.986,.729,1.504,1.376,1.404,16),
    (-10.313,-30.19,.75,1.583,1.772,2.04,-12),
    (-8.62,-30.592,.756,1.645,1.998,1.45,-12),
    (-7.41,-32.757,.813,1.921,1.428,2.402,15),
    (-6.77,-30.723,.704,1.52,1.594,1.624,23),
    (-5.283,-31.42,.426,1.459,1.388,1.31,29),
    (-10.259,-32.711,1.625,1.411,1.274,1.832,11),
    (-14.276,-31.766,1.76,1.41,1.346,1.633,38)]:
   cottage((x,y,z),w,depth,h,angle=a,detail=1)
  box((-10.89,-.364,-27.812),(6.514,1.638,.516),'B99975')
  box((-10.89,.46,-27.9),(6.584,.183,.83),'EBCFA4')
  for i in range(9):
   x=-14.057+.781*i
   box((x,.029,-27.56),(.22,1.212,.131),'947666')
   if i%3==0:lamp((x,.435,-27.73),1.129,True)
  with group((-9.353,SEA+.451,-27.52),17.):dock(3.8,1.34,4,True)
  for j in range(51):
   a=R(0,pi*2)
   x=-10.14+sin(a)*R(5.82,7.387)
   z=-32.066+cos(a)*R(3.236,3.941)
   if -15.<x<-7.6 and z>-30.:continue
   h=R(.831,2.779)
   (needle if j%2 else grove)((x,.239,z),h,pick(['52834C','397D72','609847','7FA65B','478561']),False)
  for i in range(21):
   x=R(-15.63,-6.03)
   knot((x,.778,-28.625+R(-.34,.38)),(.47,.596,.475),pick(['7DA351','467F46','B2B34A']),6,4)
  for x,z,y in [(-18.13,-34,.31),(-6.2,-37.45,-.11),(-20.6,-23.8,.174)]:
   stone((x,SEA,z),(2.33,1.88+y,1.71),'78979B')
   for dx in [-.821,.146,.364]:
    needle((x+dx,.0,z+.211),R(1.82,3.36),'4B9167',False)

