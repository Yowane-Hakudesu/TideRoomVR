"""Handheld versions with real grip points. Coordinates in metres."""
from soft_goods import *
def tea():
 with group(name='cup_pair'):
  lathe((0,0,0),[(.001,-.045),(.028,-.045),(.036,-.041),(.041,-.029),(.048,.033),(.047,.043),(.044,.046),(.041,.042),(.04,.035),(.034,-.031),(.001,-.031)],'4396A1',32)
  flat_ring((0,.043,0),.044,.0042,CREAM,32,7)
  flat_ring((0,.033,0),.0476,.0018,GOLD,32,5)
  cyl((0,.032,0),.042,.004,'B9673B',27)
  flat_ring((0,.034,0),.039,.002,'F8BA60',27,4)
  star((0,0,.046),.0155,SUN,5)
  for sign in [-1,1]:
   oval((sign*.014,-.013,.042),.0023,CREAM,7,4)
 with group(name='cup_grip'):
  # Both ends are attached to the vessel. Furthest point +Z is the palm socket.
  a=np.linspace(.0,pi,24)
  u=.04*np.sin(a)**.719
  t=.023*np.cos(a)
  tube(np.stack([0*a,t,u],-1),.0067,'4BAAB1',9)
  for s in [-1,1]:
   oval((0,.022*s,0),(.009,.009,.009),GOLD,10,6)
   oval((0,.022*s,.004),(.0079,.0079,.0079),TEAL,10,6)
def watering():
 with group(name='pour'):
  # A rigid yoke between both palms. The body hangs forward over the flower bed.
  beam((-.078,0,0),(.078,0,0),.0096,'745346',16)
  for s in [-1,1]:
   beam((s*.023,0,0),(s*.069,0,0),.0114,'B27248',14)
   for dx in [.022,.068]:
    beam((s*dx,0,0),(s*(dx+.003),0,0),.0126,'F0B85C',14)
   pts=[(.075*s,0,.0),(.083*s,-.001,.006),(.083*s,-.004,.019),(.071*s,-.012,.048),(.057*s,-.019,.072),(.046*s,-.052,.089)]
   tube(pts,.0074,'286167',9)
  with group((0,-.079,.092)):
   lathe((0,0,0),[(.0,-.047),(.041,-.047),(.055,-.042),(.058,-.031),(.056,.026),(.052,.037),(.047,.039),(.044,.034),(.045,-.029),(.001,-.032)],'52B0AC',26)
   cyl((0,.011,0),.046,.006,'438391',24)
   flat_ring((0,.036,0),.048,.0048,'FFD286',23,7)
   flat_ring((0,-.038,0),.055,.0021,'236372',24,5)
   for sign in [-1,1]:
    oval((.056*sign,.018,0),.0103,GOLD,9,6)
    star((.053*sign,-.002,.018),.023,CREAM,5,.5,(0,66*sign,0))
   # Gentle flared spout with perforated brass rose.
   a=v((-.021,-.019,.035));b=v((-.067,.042,.145))
   beam(a,b,.0175,TEAL,16,.0111)
   with group(b,frame(b-a)):
    cyl((0,.003,.0),.024,.024,'EDB353',17,top=.032,b=.003)
    cyl((0,.016,.0),.027,.002,'FFE8A8',18)
    for j in range(9):
     t=j*pi*2/9.
     cyl((.019*sin(t),.0175,.019*cos(t)),.0021,.001,'875851',6)
    cyl((0,.0175,0),.004,.002,'875851',8)
def build():
 tea()
 watering()
