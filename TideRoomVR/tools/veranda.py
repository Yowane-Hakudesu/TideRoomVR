"""Hand-laid planks, brass rail lamps, ropes and wind-tossed window boxes."""
from ports import *
LEFT=-6.35
RIGHT=6.35
FRONT=-8.88
BACK=-5.40
def planter(p,length,angle=0.,palette=None,blossom=None,scale=1.):
 summer=palette or ['5C9755','48985B','87AE49','6FB059','378474','3E7657']
 petals=blossom or ['FB9089','FFA454','FFF6C9','F8CDA3']
 with group(p,angle,scale):
  box((0,.195,.0),(length,.39,.458),'986146',.024,pat=ROCK)
  box((0,.414,.0),(length+.058,.082,.51),'CA8252',.018,pat=ROCK)
  box((0,.46,.0),(length-.06,.034,.421),'6C4635')
  for s in [-1,1]:
   box((length*.432*s,.228,.0),(.088,.364,.485),'DFA062',.009)
   for y in [.115,.335]:oval((length*s*.432,y,.251),.016,'6D3B29',6,4)
  base=round(length*6.)
  for k in range(base):
   x=length*((k+.5)/base-.5)
   z=R(-.147,.103)
   h=R(.161,.365)
   meadow((x,.447,z),h*.937,12,summer)
   if k%2:
    knot((x,.49,z),(.203,.126,.185),pick(summer),9,5)
    for side in [-1,1]:
     tip=(x+side*.051,.493+h,z-.071*side)
     beam((x,.432,z),tip,.009,'5A984B',4,pat=LEAF)
     flowers(tip,R(.114,.157),pick(petals),5,True)
   else:
    tip=(x,.54+h*.224,z)
    knot(tip,(.135,.12,.12),pick(summer),7,4)
    flowers((x,.625+h*.271,z+.037),.147,['B3C9FF','85B5FC','9E96E3','A39DE5','DEE4FF'],9,True)
  for i in range(int(length*2)):
   x=R(-.45,.45)*length
   for j in range(5):
    knot((x+.041*sin(j*1.515),.48-.061*j,.245),(.067,.046,.041),pick(summer),5,3)
def small_pot(p,r,h,flowers_tint):
 with group(p):
  lathe((0,0,0),[(.04,.019),(.77*r,.018),(.92*r,.09*h),(r,.764*h),(1.12*r,.812*h),(1.11*r,.93*h),(.96*r,h),(.85*r,.923*h)],'E58C57',14)
  flat_ring((.0,.718*h,.0),r,.016,'FFF1C9',18,4)
  cyl((.0,.862*h,.0),r*.88,.041,'673F3B',14)
  meadow((0.,h-.081,.0),r*1.37,18)
  flowers((0.,h+.646*r,.0),r*.85,flowers_tint,9,True)
def door_and_bell():
 with group((-2.087,.0,-8.847),name='Deck'):
  cyl((0.,1.218,0.),.049,.718,'1A515D',11,b=.009)
  beam((0.,1.242,.02),(0,1.532,.127),.018,'D58643',9)
  beam((0.,1.593,0.),(0,1.593,.186),.036,'26636C',10)
  for y in [.974,1.477,1.563]:cyl((0,y,0),.063,.034,'ECAC4D',12,b=.005)
  oval((.0,1.628,0.),.047,'F2BF59',9,6)
  ring((0,1.556,.132),.041,.011,'804935',12,6)
 # This shell swings about a real hanger, with an inner lip and clapper.
 with group(name='Ship_bell'):
  ring((0,-.037,0),.036,.012,'F1B155',14,6,(0,90,0))
  lathe((0,0,0),[(.0,-.089),(.068,-.105),(.086,-.142),(.102,-.242),(.15,-.301),(.174,-.301),(.179,-.284),(.138,-.238),(.114,-.116),(.088,-.081),(.038,-.068),(.0,-.068)],'F3A13D',24)
  for r,y in [(.176,-.297),(.116,-.134),(.13,-.215),(.14,-.241)]:flat_ring((0,y,.0),r,.008,'FFE38C',23,6)
  star((0.,-.175,.131),.043,'FFFADA',4,.467,(10,0,0))
  beam((.0,-.089,.0),(.0,-.42,.0),.014,'833F2D',9)
  oval((0,-.322,0),.047,'6F3D2C',11,7)
  ring((0.,-.477,0.),.058,.016,'FDE1A2',14,7)
  for y in [-.391,-.416]:cyl((0.,y,.0),.022,.019,'F16648',10)
def porch():
 door_and_bell()
 with group(name='Deck'):
  box((0,-.182,.5*(BACK+FRONT)),(12.862,.299,BACK-FRONT+.18),'794436',.028)
  for j in range(17):
   z=FRONT+(j+.43)*(BACK-FRONT)/17.
   x=LEFT
   while x<RIGHT-.027:
    d=R(1.512,3.141)
    if RIGHT-x<d+.34:d=RIGHT-x
    col=pick(['BC764B','BC7549','CE8954','D8915D','CC8954','BF825C'])
    box((x+d*.5,-.044,z),(d-.006,.088,.201),col,.006,pat=ROCK,step=.35)
    for end in [x+.063,x+d-.063]:
     cyl((end,.0,z),.009,.004,'744639',6)
    x+=d
  box((0.,-.041,FRONT-.083),(12.784,.17,.14),'DD9158',.013,pat=ROCK,step=.53)
  for side in [-1,1]:
   box((side*6.324,-.041,-7.191),(.141,.168,3.523),'CF8053',.016,pat=ROCK)
  # Curved rope rails. Leave the central axis clear at seated eye heights.
  rail=[(-6.26,-5.693),(-6.26,-7.266)]
  rail.extend([(6.26*(2.*j/9.-1.),FRONT+.033) for j in range(10)])
  rail.extend([(6.26,-7.266),(6.26,-5.693)])
  for i,(x,z) in enumerate(rail):
   cyl((x,-.38,z),.093,2.463,'8A4F38',10,pat=ROCK)
   cyl((x,.767,z),.106,.115,'B97243',11,b=.013)
   cyl((x,.851,z),.121,.049,'274F58',12,b=.012)
   cyl((x,.871,z),.105,.027,'FAB44E',12)
   for j in [.581,.62,.658]:cyl((x,j,z),.109,.041,'E0BA84',12,b=.006)
   if i>0:
    old=rail[i-1]
    t=np.linspace(0.,1.,17)
    for j in [.666,.443]:
     pts=np.stack([old[0]*(1.-t)+x*t,j-.108*4*t*(1-t),old[1]*(1.-t)+z*t],-1)
     tube(pts,.022,'F8D39A' if j>.55 else 'CFA57F',7,ROCK)
   if i in (3,10):
    lamp((x,.889,z),.776)
   elif i in (0,2,11,13):lamp((x,.886,z),.632)
   else:oval((x,.909,z),.035,'FFE5A4',7,4,pat=WINDOW)
  # Little brass compass let into the planks.
  for r in [.604,.674]:flat_ring((0,.008,-7.337),r,.0101,'F7CE80',60,6)
  for j in range(8):
   with group((0.,.009,-7.337),j*45):
    vs=[(-.081,.0,-.144),(0.,.002,-(.573 if not j%2 else .382)),(.081,.0,-.144),(0.,.0,-.115)]
    emit(vs,[[2,1,3]],'FFE69C')
    emit(vs,[[3,1,0]],'C48742')
  flat_disc((0.,.009,-7.337),.143,'2D696E',22)
  star((0,.014,-7.337),.111,'FFE69A',4,.317,(-90,0,0))
 with group(name='Sea_wall'):
  # Board and batten exterior around the existing real arched window.
  for side in [-1,1]:
   box((side*5.056,1.786,-5.544),(4.557,3.571,.039),'255D63')
   for j in range(16):
    box((side*5.056,.125+.222*j,-5.595),(4.557,.216,.076),pick(['4B99A4','4E9CA0','4D97A4','579FA5']),.009,ROCK,step=.59)
   for x in [2.915,6.277,7.244]:
    box((x*side,1.796,-5.669),(.191,3.563,.163),'FAE9C7',.018,step=.54)
    box((x*side,.293,-5.727),(.238,.586,.184),'2C616B',.019)
   box((side*5.07,.13,-5.654),(4.354,.237,.187),'305A5C',.016,step=.66)
   bulb=(side*3.091,2.146,-5.874)
   box((side*3.091,2.29,-5.591),(.156,.672,.174),DEEP,.024)
   box((side*3.091,2.501,-5.768),(.112,.121,.529),DEEP,.016)
   lamp((side*3.091,1.526,-5.886),.916)
   if side==1:
    with group((4.961,0.,-5.705),180):
     box((0,1.223,0),(1.638,2.446,.149),TIMBER,.04)
     box((0,1.187,.086),(1.386,2.361,.093),'398787',.023)
     box((0,1.251,.139),(1.183,1.971,.044),'4C989B',.032)
     for x in [-.301,.301]:box((x,.67,.176),(.467,.743,.075),'388083',.018)
     cyl((0.,1.674,.203),.463,.132,'FAD693',36,(90,0,0),b=.026)
     cyl((0.,1.674,.274),.366,.04,'FFE4AC',33,(90,0,0),pat=WINDOW)
     star((0.,1.674,.301),.207,'FFF8DD',4,.433)
     oval((.547,1.091,.284),.078,'F8A844')
   else:
    # Rescue float with four cloth bands.
    with group((-4.592,1.712,-5.769),180):
     ring((0,0,0),.443,.108,'E86446',33,9)
     ring((0,0,0),.626,.022,'F4CC8E',33,5)
     for j in range(4):
      t=90.*j
      ring((0,0,0),.443,.112,'FFF0D9',6,10,span=(31+t,59+t))
      with group(a=(0,0,t)):beam((.441,.0,0),(.632,.0,.0),.022,'E6B077',6)
  box((0,.358,-5.608),(5.556,.717,.135),'569EAA',.011,step=.49)
  box((0,.77,-5.676),(5.841,.171,.478),IVORY,.033,step=.41)
  # The roof follows the timber pitch so the centre ceiling remains vaulted.
  for sign in [-1.,1.]:
   pitch=(0,0,-sign*8.)
   box((3.787*sign,4.221,0.),(7.724,.173,12.445),'994831',.028,a=pitch,step=.787)
   box((3.787*sign,4.168,-6.244),(7.724,.152,.121),'FED89B',.019,a=pitch)
   for j in range(9):
    x=sign*(j+.5)*.846
    box((x,4.852-.141*abs(x),.0),(.894,.081,12.512),pick(['BA503F','C9583E','CC5F46']),.029,a=pitch)
   # Narrow painted gable above the eaves.
   emit([(0,3.459,-5.67),(sign*7.27,3.459,-5.67),(sign*7.27,3.753,-5.67),(.0,4.778,-5.67)],[[2,1,0],[3,2,0]],'397B81')
  beam((0,4.826,-6.295),(0,4.826,6.295),.134,'C96342',13,pat=ROCK)
  t=np.linspace(0,pi,56)
  rim=np.stack((2.798*np.cos(t),2.278+.99*np.sin(t),-5.638+0.*t),-1)
  tube(rim,.091,'E4A360',9,ROCK)
  tube(rim+v((.0,.0,-.077)),.034,IVORY,7)
  for j in [-1.,1.]:box((j*2.767,1.51,-5.633),(.154,1.591,.142),'ECB56B',.019)
  box((0.,3.528,-5.801),(15.091,.163,.267),'B6653F',.019,step=.398)
  cyl((0.,4.056,-5.729),.39,.108,'E8A45D',27,(90,0,0),b=.027)
  cyl((0.,4.056,-5.786),.32,.06,'357381',26,(90,0,0))
  star((0,4.056,-5.826),.303,'FFDE9B',8,.386,(0,180,0))
  box((0,3.686,-5.864),(15.204,.204,.58),'E7C399',.024,step=.731)
  for j in range(19):
   x=(j-9)*.798
   box((x,3.528,-5.867),(.182,.28,.675),'B7673E',.021)
   if j%3==0 and abs(x)>2.86:beam((x,3.521,-5.91),(x,2.854,-5.589),.079,'C3784D',7)
  # Woven flags facing the water; sewn hems kept distinct up close.
  for side in [-1,1]:
   t=np.linspace(0.,1.,36)
   a=side*(3.061+3.034*t)
   b=3.389-.412*np.sin(pi*t)
   curve=np.stack([a,b,np.full_like(a,-5.931)],-1)
   tube(curve,.012,'F5C787',6)
   for i in range(7):
    a=curve[5*i+1];b=curve[5*i+4]
    mid=(a+b)*.5+v((.061*side,-.311,-.087))
    c=['ED6F52','FFCB69','88CBC0','FFEDD2'][i%4]
    emit([a,b,mid],[[0,1,2]],c,[[0,.157,-.99]]*3,pattern=SAIL)
    knot(a,(.027,.037,.027),'E7AA4A',6,3,pat=0)
 with group(name='Garden'):
  # The outer face of the balustrade stays out of player and NPC paths.
  for s in [-1,1]:
   planter((s*4.838,.0,-8.529),2.489,180)
   planter((s*5.981,.0,-7.061),1.784,s*90.)
   planter((s*1.932,.832,-5.814),1.337,180.,scale=.766)
   small_pot((s*2.642,.0,-5.785),.213,.417,['FFB156','FFF5D9'])
   # Window-side hedges: add parallax through the side windows.
   for k in range(6):
    x=s*(7.821+R(.51,1.864));z=-5.763+k*1.53
    stone((x,SEA,z),(1.31,R(1.59,2.003),1.053),'618B8F')
    if k%2:grove((x,.447,z),R(1.493,2.78),pick(['9BC365','87B667','669C59']),True)
    meadow((x,.812,z),.731,16)
    knot((x,.923,z),(.752,.417,.69),pick(['83A95A','A4B852','4F896B']))
    flowers((x,1.286,z),.625,['FEE6AB','F6A78F','FED477'],11,True)
   if s<0:
    planter((-4.57,0.,-5.954),2.111,180.)
    small_pot((-3.229,0.,-5.978),.285,.56,['FDE9C1','FEBE52'])
    small_pot((-3.723,0.,-6.477),.189,.391,['FF9895','F17F9B'])

