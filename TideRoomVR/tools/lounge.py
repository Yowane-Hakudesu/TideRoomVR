from architecture import *
def rug(p,r,ar=1.,c='5898A0',color2='F9DEA7',type=0):
 with group(p):
  lathe((0,0,0),[(r-.033,.004),(r,.009),(r-.008,.028),(r-.021,.031)],c,68,pat=2,stretch=(1,ar))
  flat_disc((0,.031,0),r-.021,c,123,ar=ar,pat=2,step=.099)
  for rad,wide,col in [(.985,.011,color2),(.963,.013,color2),(.838,.014,color2),(.815,.007,color2)]:
   flat_ring((0,.034,0),r*rad,wide,col,72,5,ar=ar,pat=2)
  n=40 if r>1.9 else 24
  for i in range(n):
   a=i*pi*2/n
   x=cos(a)*r;z=sin(a)*r*ar
   if i%2==0:
    star((x*.90,.035,z*.9),r*.042,color2 if i%4 else WARM,4,.38,(-90,45-math.degrees(a),0),2)
   else:
    flat_disc((x*.90,.035,z*.90),r*.017,color2,9,ar=ar,pat=2)
   if i%2==0:
    for j in [-1,1]:
     t=a+.049*j
     flat_disc((cos(t)*r*.902,.035,sin(t)*r*ar*.902),r*.0073,color2,7,pat=2)
  if type==0:
   # The compass rose is woven into the pile.
   for i in range(8):
    with group((0,.036,0),i*45):
     q=1 if not i%2 else .68
     emit([[-.16,0,.14],[0,0,.075],[0,0,r*.443*q],[.16,0,.14]],[[0,2,1],[1,2,3]],['E6C181','92C9BC'][i%2],pattern=2)
   flat_disc((0,.038,0),r*.119,color2,26,pat=2)
   flat_ring((0,.036,0),r*.535,.008,ASH,63,5,ar=ar)
   star((0,.039,0),r*.087,c,5,.61,(-90,0,0),2)
   for j in range(10):
    t=2*pi*j/10
    star((r*.674*cos(t),.037,r*.674*sin(t)*ar),r*(.036 if j%2 else .047),'A5D4C7',4,.33,(-90,0,0))
def couch():
 with group((0,0,-4.637),name='Seaside_settee'):
  wood((0,.223,0),(4.03,.338,1.05),OAK,.067,.21,bevels=2)
  for x in [-1.837,-.55,.55,1.837]:
   for z in [-.36,.36]:
    cyl((x,.08,z),.079,.159,DARK,9,pat=1,top=.103)
  wood((0,.27,.522),(3.93,.173,.047),HONEY,.015,.185)
  for i in [-1,0,1]:
   x=i*1.208
   soft((x,.638,-.308),(1.243,.842,.315),['529C99','62B5A5','529C99'][i+1],.148,(-10,0,0),.149)
   soft((x,.408,.089),(1.198,.241,.86),'64AAA0',.115,0,.136)
   tube([(x-.545,.414,.523),(x-.316,.414,.524),(x+.33,.414,.524),(x+.544,.414,.523)],.011,CREAM,5)
   for xx in [-.254,.253]:
    oval((x+xx,.789,-.172),(.029,.029,.017),'367872',9,5)
   seat('sofa'+str(i+1),(x,.46,.258),0,'sofa',(x,.984))
  for k in [-1,1]:
   soft((k*1.974,.595,0),(.32,.594,1.12),'347B7B',.154,step=.124,bevels=3)
   pillow((1.648*k,.807,.085),.565,CREAM,(-22,-12*k,-15*k))
   pillow((1.342*k,.742,.216),.416,[WARM,PINK][int(k>0)],(-14,-16*k,14*k),False)
  whale((-.756,.74,.176),.817,'65ACCE',20)
  # Plaid throw blanket tucked over the nearer end.
  coords=[(-.24,.736),(-.13,.64),(-.051,.555),(.155,.551),(.315,.548),(.441,.531),(.52,.502),(.557,.391),(.577,.2),(.598,.136)]
  u=np.linspace(-.28,.28,18)
  pts=v([[[.734+x+.015*sin(z*7),y+.01*cos(36*x),z+.012*sin(x*37)] for x in u] for z,y in coords])
  grid(pts,'E8816C',2)
  for j in [2,3,13,16]:
   curve=pts[:,j,:]+v([0,.008,.008])
   tube(curve,.008 if j not in [2,13] else .015,'F5C173',5)
  for j in [3,4,8]:
   tube(pts[j]+v([0,.009,.014]),.008,CREAM,5)
  for x in u:
   beam((x+.73,.135,.61),(x+.742,.071,.61),.0085,CREAM,5)
  rect(0,0,4.22,1.081,1.03,'sofa')
  spot('sofa',(0,.735,.364))
def table(p,h=.57,r=.64,c=HONEY,oval_z=1.,name='table'):
 with group(p):
  for k in range(4):
   ang=(k+.5)*pi/2
   low=(cos(ang)*r*.844,.017,sin(ang)*r*oval_z*.844)
   high=(cos(ang)*r*.673,h-.064,sin(ang)*r*oval_z*.673)
   beam(low,high,.042,DARK,9,.066,1)
   cyl(low,.046,.048,BRASS,9)
  lathe((0,h,0),[(r*.846,-.164),(r*.86,-.151),(r*.882,-.062)],OAK,32,pat=1,stretch=(1,oval_z),caps=True)
  lathe((0,h,0),[(r-.04,-.101),(r-.011,-.084),(r,-.042),(r-.009,-.014),(r-.026,0)],c,44,pat=1,stretch=(1,oval_z))
  flat_disc((0,h,0),r-.021,c,44,ar=oval_z,pat=1,step=.077)
  flat_ring((0,h,.0),r-.061,.008,SKIN,44,5,oval_z)
  rect(0,0,r*1.735,oval_z*r*1.735,h,name)
  surface(0,h,0,1.70*r,1.70*r*oval_z)
def living():
 couch()
 with group(name='Compass_carpet'):
  rug((0,.001,-1.827),2.874,.736,'478991','EBD8A7')
  table((0,.033,-2.632),.438,.922,ASH,.674,'tea')
  with group((0,.471,-2.632)):
   flat_disc((0,.001,0),.358,'FCEDBF',44,ar=.8,pat=2)
   flat_ring((0,.003,0),.338,.005,TEAL,40,5,.8)
   # Teapot with a curved spout and lacquered lid.
   with group((-.048,0,-.092),14):
    lathe((0,0,0),[(0,.004),(.071,.004),(.118,.049),(.127,.11),(.108,.173),(.066,.207),(0,.202)],'F7E8BD',20)
    cyl((0,.213,0),.072,.015,'438285',18,b=.005)
    oval((0,.239,0),.027,BRASS,10,5)
    ring((.113,.138,0),.073,.017,TEAL,14,6,ar=.997,span=(-111,114))
    tube([(-.104,.091,0),(-.168,.118,0),(-.196,.201,0),(-.23,.22,0)],[.045,.035,.019,.026],'FCE7B3',10)
    flat_ring((0,.075,0),.126,.007,TEAL)
    star((0,.128,.126),.036,COPPER)
   spot('tea',(0,.16,.08))
   platter((.43,.0,.103),.189,True)
   prop('biscuit',(.417,.104,.116),14)
   prop('mug',(-.286,.063,.204),24)
   mug((.224,.051,-.058),PINK,10)
   book((-.61,.036,-.045),1.36,TEAL,-21,False)
   prop('book',(-.587,.103,-.037),-15)
  for j,xx in enumerate([-1.447,1.447]):
   z=-2.06 if j==0 else -2.49
   stools((xx,.031,z),.265,.361,[PINK,SUN][j])
   rect(xx,z,.608,.608,.352,'puff')
   seat('ottoman'+str(j),(xx,.268,z),112 if xx<0 else -76,'stool',(xx,z+.735))
  prop('ball',(-1.921,.154,-.986),0)
  prop('star',(.876,.123,-1.127),17)
  spot('rug',(0,.11,-.884))
 with group(name='Bay_tables'):
  for i in [-1,1]:
   x=i*2.717
   table((x,0,-4.148),.635,.427,HONEY,.94,'side')
   if i<0:
    pot((x,.64,-4.142),.685,2,15,'C2743E')
    stack((x+.21,.64,-3.988),.716,2)
   else:
    # Brass-lit ship's wheel on a weighted plinth, reachable in a seated pose.
    with group((x-.071,.635,-4.194),-16.):
     cyl((0,.027,.0),.158,.053,DARK,18,b=.019,pat=1)
     cyl((0,.063,.0),.114,.028,BRASS,16,b=.008)
     cyl((0,.212,-.018),.046,.294,'345556',11,b=.012)
     for h in [.101,.245,.294]:cyl((0,h,-.018),.059,.027,'FBC26F',14,b=.009)
     light((0,.446,.123),1.6,.975,True)
     with group((0.,.411,.0),-0.,.897):
      cyl((0,0,-.03),.234,.073,'744333',24,(90,0,0),b=.018)
      cyl((0,0,.0),.224,.031,'256471',24,(90,0,0),b=.01)
      ring((0,0,.021),.211,.012,'FFE39E',28,7)
      ring((0,0,.088),.16,.022,'AB6033',36,7)
      ring((0,0,.106),.16,.007,'FFCF7D',36,6)
      for j in range(8):
       with group(a=(0,0,45*j)):
        cyl((0,.141,.088),.011,.216,'EC9D48',9)
        cyl((0,.192,.088),.017,.022,'FFE098',9,b=.004)
        oval((0,.233,.088),(.019,.036,.019),'BD7242',9,6)
        oval((0,.267,.088),.013,'FFC554',7,4)
        oval((0,.16,.11),.008,'FFFFBF',7,4)
      cyl((0,.0,.099),.07,.068,'F79934',16,(90,0,0),b=.009)
      cyl((0,.0,.138),.055,.019,'26838F',16,(90,0,0),b=.006)
      star((.0,.0,.153),.046,'FFFFC9',4,.478,pat=3)
    prop('shell',(x+.13,.727,-3.963),-8)
   plant_x=2.438 if i<0 else 3.059
   pot((i*plant_x,0,-3.313),1.095,1,19,CREAM)
   rect(i*plant_x,-3.313,.369,.369,.887,'green')
   spot('plant',(i*plant_x,.92,-3.313))
  # A wall-mounted clock, hands updated by game time.
  with group((2.997,2.165,-5.1)):
   cyl((0,0,0),.362,.09,DARK,40,(90,0,0),.023,1)
   flat_disc((0,0,.074),.313,CREAM,36,(90,0,0),step=.048)
   ring((0,0,.075),.323,.019,BRASS,42)
   for j in range(12):
    t=pi*2*j/12
    oval((sin(t)*.265,cos(t)*.265,.073),.023 if j%3==0 else .013,NAVY,7,4)
   spot('clock',(0,0,.082))

