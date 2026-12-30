from soft_goods import *
from bake_cove import export
def toyset():
 import kitchen
 kitchen.build()
 with group(name="mug"):
  lathe((0,0,0),[(.001,-.052),(.033,-.052),(.041,-.049),(.049,-.039),(.056,.037),(.056,.046),(.054,.049),(.049,.05),(.047,.042),(.039,-.035),(.001,-.035)],'53ACB2',36)
  flat_ring((0,.049,0),.052,.0048,CREAM,36,8)
  flat_ring((0,.037,0),.0555,.00131,GOLD,36,5)
  ring((.05,.003,0),.031,.0081,'58B6B9',26,8,span=(-105,106))
  cyl((0,.035,0),.047,.004,'CB7B3C',28)
  flat_ring((0,.0371,0),.044,.002,'EFAB59',26,4)
  star((0,0,.054),.017,SUN,5)
  for sign in [-1,1]:
   oval((sign*.015,-.014,.05),.0024,CREAM,7,4)
 with group(name="book"):book(s=1.21,opened=False,c='CA5B52')
 with group(name="open_book"):book(s=1.29)
 with group(name="ball"):toy_ball()
 with group(name="biscuit"):sweet(c='E5A34F',r=.074)
 with group(name="whale"):whale((0,0,0),.66,'669DCE')
 with group(name="ship"):folded_ship(s=1.36)
 with group(name="shell"):
  for k in range(9):
   with group((0,-.055,.0),(0,0,-40.+k*10)):
    oval((0,.06,0),(.019,.077,.033),[PINK,'FFD0A1','F9A789'][k%3],9,6)
  oval((0,-.051,.001),(.074,.026,.029),'F48462',10,5)
  oval((0,-.023,.039),.029,CREAM,9,6)
 with group(name="star"):
  star((0,0,0),.139,GOLD,5,.61,(-90,0,0),2)
  for i in range(5):
   with group(a=i*72):
    oval((0,0,.057),(.085,.034,.088),SUN,10,5,pat=2)
    oval((0,0,.144),(.043,.031,.085),SUN,10,5,pat=2)
  oval((0,.024,0),(.13,.042,.127),SUN,16,7,pat=2)
  for s in [-1,1]:oval((s*.047,.065,.014),.011,NAVY,8,5)
  tube([(-.025,.067,.041),(0,.067,.051),(.025,.067,.041)],.004,INK,6)
 with group(name="wand"):
  cyl((0,-.016,0),.018,.224,'EE8C62',10,b=.005)
  ring((0,.166,0),.077,.013,GOLD,21,6)
  star((0,.082,.013),.036,CREAM)
  oval((0,-.112,0),.03,SEA,9,5)
 with group(name="feed"):
  cyl((0,0,0),.067,.161,CREAM,15,b=.01)
  cyl((0,.079,0),.073,.04,RED,15,b=.008)
  cyl((0,-.006,0),.068,.093,SEA,18)
  star((0,-.009,.069),.036,CREAM)
 for k,c in enumerate(['FF9753','FFE48E','43BCCB','EA7067','97C5BF']):
  with group(name='fish'+str(k)):
   oval((0,0,0),(.138,.074,.039),c,13,8,pat=5)
   for side in [-1,1]:
    oval((.077,.015,.032*side),.014,NAVY,8,5)
    oval((.079,.018,.044*side),.005,PORCELAIN,6,4)
    oval((-.149,.022*side,0),(.063,.028,.015),c,9,5,a=(0,0,-side*36))
    oval((-.036,.0,.036*side),(.036,.017,.009),tint(c,1.15),8,4,a=(0,26*side,26))
   oval((-.04,.062,0),(.044,.027,.008),c,9,4,a=(0,0,-25))
   if k in [0,2,4]:oval((.011,0,0),(.023,.076,.041),PORCELAIN,10,7,pat=5)
 with group(name='bedcover'):
  z,x=np.meshgrid(np.linspace(-.306,.383,22),np.linspace(-.49,.49,28),indexing='ij')
  # A quilt drapes over both sides, then rounds off to lie on the mattress at the foot.
  u=np.maximum(0.,(z-.085)/.292)
  slope=np.minimum(1.,u**1.84)
  sides=np.minimum(1.,(abs(x)/.457)**2.6)
  y=-.41*(1.-(1.-slope)*(1.-sides))+.016*np.sin(20*x+9*z)+.011*np.cos(14*z)
  z-=.07*slope
  y+=.026*np.exp(-((z+.273)/.022)**2)+.018*np.sin(28*x)*np.exp(-((z+.21)/.098)**2)
  pts=np.stack([x,y,z],axis=-1)
  grid(pts,'62A6B3',2)
  for j in [0,2,18,21]:tube(pts[j]+v([0,.005,.0]),.012 if not j else .007,CREAM,5)
  for j in [2,8,19,25]:tube(pts[:,j]+v([0,.005,.0]),.006,SKIN,5)
  star((0,.026,-.021),.067,WARM,5,.54,(-90,0,0))
 with group(name='watering'):
  cyl((0,0,0),.096,.165,'67BEB1',17,b=.016)
  beam((-.082,-.034,0),(-.199,.134,0),.031,TEAL,9,.023)
  ring((.101,.017,0),.079,.012,TEAL,14,5,span=(-106,106))
  star((0,.012,.097),.034,CREAM)
 with group(name='mix_bowl'):
  lathe((0,0,0),[(0,-.052),(.05,-.052),(.063,-.047),(.078,-.036),(.092,-.014),(.104,.036),(.104,.046),(.098,.051),(.092,.046),(.09,.013),(.078,-.019),(.044,-.041),(0,-.041)],'EC835A',36)
  flat_ring((0,.044,0),.101,.00675,CREAM,36,7)
  flat_ring((0,.027,0),.1027,.00262,SUN,36,5)
  oval((0,.024,0),(.093,.017,.093),'F4D195',16,7)
  for j in range(5):
   with group(a=j*72):star((0,.002,.096),.014,CREAM)
 with group(name='whisk'):
  cyl((0,.01,0),.013,.107,'47AFB9',10,b=.004)
  flat_ring((0,-.034,0),.014,.0026,GOLD,12,4)
  cyl((0,-.055,0),.006,.047,BRASS,8)
  oval((0,.061,0),(.014,.011,.014),GOLD,8,5)
  for j in range(3):
   with group(a=60*j):
    pts=[(-.003,-.057,0),(-.016,-.071,0),(-.023,-.092,0),(-.016,-.109,0),(0,-.114,0),(.016,-.109,0),(.023,-.092,0),(.016,-.071,0),(.003,-.057,0)]
    tube(pts,.0028,'F2E6CA',5)
 with group(name='postcard'):
  box((0,0,0),(.192,.136,.006),CREAM,.002)
  box((0,0,.003),(.174,.119,.002),SKY)
  box((0,-.034,.005),(.174,.05,.002),TEAL)
  oval((.049,.031,.005),(.021,.021,.002),'FFCB6E',14,6)
  for k in range(3):box((-.031,.006+.016*k,.007),(.021,.016,.002),RED if k%2==0 else CREAM)
  box((-.031,.043,.008),(.033,.008,.003),NAVY)
  for x in (-.057,-.017,.034):box((x,-.031+.009*sin(x*89),.007),(.032,.003,.002),MINT)
  box((-.067,.037,-.004),(.028,.031,.002),BLUE)
  star((-.067,.037,-.006),.01,CREAM)
  for j in range(3):box((-.024,-.009-.013*j,-.004),(.105,.003,.001),'966F5A')
 with group(name='stepstool'):
  # Origin on the floor, height scaled to put wrists at worktop level.
  wood((0,.968,0),(.612,.064,.517),ASH,.016)
  box((0,.84,0),(.581,.198,.464),'448F8E',.019)
  for side in (-1,1):
   star((side*.19,.837,.235),.067,CREAM)
   star((side*.293,.837,0),.059,SUN,5,.51,(0,90,0))
   for z in [-.175,.175]:
    plank((side*.26,.026,z*1.19),(side*.202,.855,z*.98),.064,.066,HONEY,.012)
    box((side*.26,.047,z*1.19),(.076,.081,.083),TEAL,.009)
   wood((side*.23,.288,.0),(.051,.056,.464),OAK,.011)
  for i in range(2):
   wood((0,.248+.292*i,.372-.129*i),(.535,.058,.196),LIGHT,.013)
   for s in [-1,1]:
    plank((s*.225,.19+.292*i,.395-.129*i),(s*.22,.31+.292*i,.116),.036,.036,TEAL,.007)
 with group(name='leaf'):
  oval((0,0,0),(.071,.034,.055),'7DB35A',11,5)
 for s,side in [(-1,'left'),(1,'right')]:
  # Cotton mitten with thumb, index and grouped grip fingers at separate pivots.
  with group(name=side+'_glove'):
   oval((0,.003,.002),(.042,.033,.048),'FFF2DC',20,12,q=.76,pat=2)
   oval((0,-.019,-.001),(.032,.012,.03),'F5D5AF',15,8,pat=2)
   with group((0,0,.044),a=(90,0,0)):
    lathe((0,0,0),[(.034,-.022),(.041,-.019),(.044,-.016),(.045,.008),(.048,.021),(.049,.035),(.046,.039),(.031,.042),(.014,.044),(.001,.044)],'244367',30,pat=2,caps=True)
    for z,r in [(-.014,.043),(.024,.0487),(.035,.047)]:
     ring((0,z,0),r,.0022,GOLD,26,5,a=(90,0,0))
    ring((0,.017,0),.0477,.0017,'7CCDC2',26,5,a=(90,0,0))
    for k in range(14):
     with group(a=k*360/14):
      oval((.034,-.021,0),(.007,.007,.0115),'FFF3DD',9,6,pat=2)
   # Stitched, recessed back cap facing the person.
   oval((0,0,.084),(.0395,.0395,.006),'173953',25,8,pat=2)
   ring((0,0,.088),.035,.00115,'73C4C1',26,5)
   for k in range(12):
    a=k*2*pi/12
    oval((.029*cos(a),.029*sin(a),.0887),.0011,'FFDA90',6,4)
   with group((-.002,0,.091)):
    oval((-.004,-.002,0),(.016,.0105,.0022),'80DBDF',15,7)
    oval((-.006,-.006,.0011),(.013,.0068,.0018),'FFF3CB',13,6)
    oval((.014,.002,0),(.004,.009,.0018),'80DBDF',9,6,(0,0,-36))
    oval((.018,.008,0),(.006,.0026,.0018),'80DBDF',9,6,(0,0,35))
    oval((.014,.008,0),(.0055,.0025,.0018),'80DBDF',9,6,(0,0,-55))
    oval((-.012,.001,.0022),.00168,'183651',8,5)
    oval((-.002,-.004,.003),(.005,.002,.0012),'54ACBF',10,6,(0,0,24))
    for k in [-1,1]:oval((-.008+k*.003,.012,0),(.0018,.0033,.0014),'ADE4D2',9,4,(0,0,-35*k))
    star((.004,.016,.0003),.0042,'FFD899',4,.43)
   cyl((0,.045,.05),.0175,.009,GOLD,18,b=.002)
   cyl((0,.051,.05),.014,.005,TEAL,18,b=.002)
   star((0,.054,.05),.011,CREAM,4,.36,(-90,0,0))
   for j in [-1,0,1]:
    oval((j*.016,-.03,-.014),(.006,.004,.008),'F4AD93',9,5)
   oval((0,-.032,.007),(.013,.004,.01),'F49B89',11,6)
   for j in [-1,1]:tube([(j*.015,.032,-.008),(j*.014,.03,-.019),(j*.014,.028,-.022)],.00073,'E9CDA4',5)
  with group(name=side+'_thumb'):
   oval((-.011*s,.002,-.012),(.016,.018,.029),'FFF0DA',14,9,(0,32*s,0),q=.818,pat=2)
  for id0,indices in [('_fingers',[1,2,3]),('_index',[0])]:
   with group(name=side+id0):
    for j in indices:
     x=s*(j-1.5)*.018
     r=.029-abs(j-1.18)*.004
     oval((x,.001,-r+.009),(.0118,.019,r),'FFF5DF',14,9,a=(0,-s*(j-1.5)*5,0),q=.79,pat=2)
     oval((x,-.017,-r+.004),(.007,.002,.009),'F8CBB3',10,6)
 if __name__=='__main__':export('toys',0)
toyset()
