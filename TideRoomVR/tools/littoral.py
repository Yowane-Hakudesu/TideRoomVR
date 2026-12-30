"""Three-dimensional landscape for Tide Room. Metres, +Y up, -Z points to sea."""
import cove_geo as cg
from cove_geo import *
SEA=-1.016
IVORY='FFF2D0'
RUBY='D95140'
BLUE='265776'
SAGE='63A572'
COPPER='D49157'
WHEAT='FED881'
DEEP='214553'
TIMBER='714044'
SPRUCE='216C68'
# Per-vertex materials. Values 1-7 are preserved in the packed alpha bits.
ROCK,LEAF,WINDOW,SAIL,CLOUD,ALPINE,FOAM=range(1,8)
COASTLINES=[]
FOG='82BFD3'
def mul(a,b):
 return np.asarray(a)[...,None]*v(b)
def blend(a,b,w):
 return mul(1.-np.array(w),tint(a))+mul(w,tint(b))
def flow(a):
 return .074*np.sin(3*a+.91)+.057*np.cos(5*a-.65)+.042*np.cos(8*a+.11)+.022*np.sin(13*a+1.36)+.011*np.cos(21*a+.38)
def cliff(p,rx,rz,h,c='88BF73',phase=0.,n=47,high=.43,rock='628897',edge='8FB589',name=None):
 # Every tier shares a shoreline but has a unique undercut and grass lip.
 # Local coordinates of p are already in world space.
 x,_,z=p
 t=np.linspace(0,2*pi,n+1)
 f=1.+flow(t+phase)
 turn=.088*np.sin(3*t+.47*phase)
 light=(.94+.081*np.cos(t*4+phase)+.042*np.sin(8*t+.14))
 rough=flow(t*1.+phase*2.)
 shore=np.stack([x+rx*f*np.sin(t),z+rz*f*np.cos(t)],-1)
 COASTLINES.append(shore)
 layers=[(-.33,.96,'30586D',.38),(-.055,1.01,'486879',.10),(.067,1.,rock,.42),(.231,.962,rock,1.12),(.387,.91,'899D9C',1.06),(.669,.881,'9CAD98',.99),(.728,.866,edge,1.),(.81,.875,c,1.),(.86,.765,c,.937),(.961,.62,c,.283),(1.,.48,c,.043),(1.006,.25,c,0.),(1.,.0,c,0.)]
 pts=[];cols=[]
 for j,(lift,ratio,col,noise) in enumerate(layers):
  ang=t+(turn*noise)*.21
  radius=(1.+(f-1)*(.78+.27*noise))*ratio+.18*rough*noise
  depth=lift if j<2 else h*(lift+high*rough*noise)
  height=np.broadcast_to(depth,t.shape)
  pts.append(np.stack([rx*radius*np.sin(ang),height,rz*radius*np.cos(ang)],-1))
  bright=.979+(.367 if j>7 else 1.13)*(light-1.)
  cols.append(mul(bright,rgb(col)))
 p0=v(pts)
 c0=v(cols)
 grid(p0[:7],c0[:7].reshape(-1,3),ROCK,p=p,flip=True)
 grid(p0[6:],c0[6:].reshape(-1,3),LEAF,p=p,flip=True)
def stone(p,size,c=None,angle=None,detail=1):
 if c is None:c=pick(['608397','799597','607A8C','6A8491','8EA39C','73919E'])
 x,y,z=p;rx,ry,rz=size
 if y-.52*ry<SEA<y+ry:
  a=np.linspace(0.,pi*2,15)
  COASTLINES.append(np.stack([x+rx*.89*np.sin(a),z+rz*.89*np.cos(a)],-1))
 n=7 if detail else 5
 a=R(0.,6.21) if angle is None else angle
 t=np.linspace(0.,2*pi,n+1)+a
 scale0=v([R(.84,1.12) for i in range(n)]+[0]);scale0[-1]=scale0[0]
 height=v([R(-.16,.16) for i in range(n)]+[0]);height[-1]=height[0]
 pts=[];cols=[]
 for j,(lift,r,drift) in enumerate([(-.67,.78,0.),(-.075,1.,0.),(.51,.849,.063),(.826,.584,.15),(.971,.276,.16),(1.,.0,.175)]):
  r=r*scale0
  pts.append(np.stack([rx*(drift+r*np.sin(t)),ry*(lift+height*np.minimum(.94,np.abs(r)*2.8)),rz*r*np.cos(t)],-1))
  mul0=[.47,.735,.973,1.08,1.162,1.16][j]
  cols.append(mul(mul0+.062*np.sin(3*t),tint(c)))
 arr=np.stack(pts)
 grid(arr[:4],v(cols)[:4].reshape(-1,3),ROCK,p=p,flip=True)
 grid(arr[3:],v(cols)[3:].reshape(-1,3),ROCK,p=p,flip=True)
def shore(p,rx,rz,phase,s=.84,n=35):
 x,_,z=p
 for j in range(n):
  a=j*2*pi/n
  r=(1.+flow(a+phase))*R(.89,1.113)
  k=s*R(.31,.946)
  px=x+rx*r*sin(a);pz=z+rz*r*cos(a)
  stone((px,SEA-.085,pz),(k*1.02,k*R(.521,1.24),k*.897))
  if j%3==1:
   stone((px+k*.631,SEA-.042,pz+k*.623),(k*.51,k*R(.21,.56),k*.61),detail=0)
def knot(p,rad,c,n=8,m=5,seed=None,base=.7,pat=LEAF):
 # Irregular tuft with shadowed undersides and highlighted, folded leaf tops.
 if seed is None:seed=R(.1,71.)
 pts,norms,uv,idx=cg.sphere_mesh(n,m,.88)
 pts=pts.reshape(-1,3)
 r=v(rad)*np.ones(3,F)
 t=pts[:,1]
 w=.093*np.sin(pts[:,0]*9.17+seed)*np.cos(pts[:,2]*9.+t*3.9+seed*.16)
 f=1.+w+.047*np.sin(pts[:,2]*11.-seed)
 col=mul(base+(1.156-base)*np.clip(.65+.6*t+w*1.72,0.,1.),tint(c))
 col+=mul(np.maximum(0.,t)*.079,(.969,.781,.368))
 emit(pts*r*f[:,None],idx,col,norms/r,uv,pat,p)
def needle(p,h,c,near=True):
 x,y,z=p
 tall=R(.91,1.16)
 radi=h*.249*tall
 beam((x,y-.316*h,z),(x,y+.688*h,z),h*.049,'76503E',6 if near else 5,h*.023)
 n=9 if near else 7
 a=R(0,pi)
 for k in range(4 if near else 3):
  t=np.linspace(0,2*pi,n+1)+k*.7
  tier=.186*k if near else .228*k
  r=radi*(1.19-.202*k)*(.95+.118*np.sin(3*t+a))
  h1=h*(tier+.241)
  skirt=h1+h*(.034*np.cos(5*t+a)+.015*np.cos(3*t))
  rows=[]
  for alt,q in [(h1+.04*h,.30),(skirt-.04*h,1.),(skirt+.05*h,.81),(h1+.398*h,.014)]:
   rows.append(np.stack([q*r*np.sin(t),np.broadcast_to(alt,t.shape),q*r*np.cos(t)],-1))
  color=v([mul((.856+.072*k)*factor*(.979+.073*np.sin(3*t+1.1)),tint(c)) for factor in (.43,.821,1.04,1.18)])
  grid(v(rows),color.reshape(-1,3),LEAF,flip=True,p=p)
def grove(p,h,c,near=True):
 beam(v(p)-v((0.,h*.303,.0)),v(p)+v((h*.04,h*.66,.0)),.054*h,'715333',7 if near else 5,.027*h)
 if near:
  beam(v(p)+v((.02*h,h*.31,.0)),v(p)+v((-.21*h,h*.726,.06*h)),.026*h,'84543F',5,.013*h)
 for dx,dy,dz,r in ([(-.17,.692,.0,.262),(.197,.738,.056,.241),(.0,.859,-.069,.293),(.052,.713,.144,.216)] if near else [(.0,.728,.0,.329),(-.218,.621,.061,.21)]):
  knot(v(p)+h*v((dx,dy,dz)),h*r*v((1.11,.98,.952)),tint(c,R(.846,1.142)),11 if near else 7,7 if near else 4)
 if near:
  # Small outer bunches break up the skyline, warm on the sunward side.
  state=rng.getstate()
  for j in range(9):
   a=2*pi*j/9.
   q=R(.767,.968)
   kn=v(p)+h*v((.37*sin(a)*q,R(.654,.951),.241*cos(a)*q))
   knot(kn,h*v((.139,.119,.147)),tint(c,R(1.04,1.237))*v([1.12,1.,.91]),7,5)
  rng.setstate(state)
def meadow(p,r=1,n=12,palette=None,dense=1):
 colors=palette or ['6EA75B','9BBD60','5C9B57','7DB858','9DBC59']
 pts=[];faces=[];col=[];norm=[]
 for j in range(n):
  a=R(.0,pi*2)
  q=r*R(.235,1.)
  start=v(p)+q*v((.41*sin(a),-.016,.41*cos(a)))
  top=start+q*v((.865*sin(a),R(.521,1.15),.863*cos(a)))
  mid=(start+top)*.5+q*v((0,.19,0))
  side=q*.162*v((cos(a),.0,-sin(a)))
  i=len(pts);pts.extend([start,mid-side,top,mid+side])
  faces.extend([[i,i+1,i+2],[i,i+2,i+3]])
  if dense:
   mid[1]+=q*.071
   pts.append(mid);faces[-2:]=[[i,i+1,i+4],[i+1,i+2,i+4],[i+2,i+3,i+4],[i+3,i,i+4]]
  c=pick(colors)
  col.extend([tint(c,.513),tint(c,.919),tint(c,1.226),tint(c,1.092)])
  if dense:col.append(tint(c,1.084))
  norm.extend([[.142,.93,.161],[-.47,.78,.3],[.0,1.,.0],[.47,.789,.36]])
  if dense:norm.append([.0,.866,.5])
 emit(pts,faces,col,unit(norm),pattern=LEAF)
def flowers(p,r,c,n=5,detail=False):
 # A branched spray with concave rolled petals and gold stamens.
 for i in range(n):
  t=i*2.39996
  u=r*sqrt((i+.05)/n)
  x=p[0]+u*cos(t);z=p[2]+u*sin(t);y=p[1]+R(-.11,.167)*r
  q=r*R(.192,.319)
  a=(R(-78.,-31.),R(-116.,116.),R(-39.,40.))
  col=pick(c) if type(c)==list else c
  stem=v((x,y,z))
  if detail or n<10:
   beam(v(p)-v((0,r*1.319,.0)),stem,.089*q,'488656',4,.074*q,LEAF)
   if detail:
    mid=(v(p)*.48+stem*.52)-v((0.,.517*r,.0))
    offset=v((cos(t),.763,sin(t)))
    side=v((-sin(t),.0,cos(t)))*.51
    emit([mid,mid+q*(offset*.75+side),mid+q*offset*1.56,mid+q*(offset*.75-side)],[[0,1,2],[0,2,3]],'7CB550',pattern=LEAF)
  with group((x,y,z),a,q):
   m=25 if detail else 15
   theta=np.linspace(.0,2*pi,m+1)
   petal=np.maximum(.0,.5-.5*np.cos(5*theta))
   rr=.346+.672*np.power(petal,.362)
   vs=np.stack([rr*np.sin(theta),rr*np.cos(theta),.065+.25*rr+.066*np.sin(5*theta)],-1)
   k=np.arange(1,len(theta))
   vtx=np.vstack([v([0,0,-.056]),vs])
   cols=np.vstack([tint(col,.678),mul(.95+.248*rr,tint(col))])
   ns=np.vstack([v([0,0,1.]),np.stack([-.28*np.sin(theta),-.28*np.cos(theta),np.ones_like(theta)],-1)])
   emit(vtx,np.stack([k+1,k,k*0],-1),cols,ns,pattern=LEAF)
   if detail:oval((0.,.0,.128),(.336,.337,.21),'FFBD49',6,3,pat=LEAF)
def long_form(start,angles,radius,heights,deep,basecolor,topcolor,phase,n=55):
 # Undulating headland with sharply descending flanks, not a cylindrical shell.
 t=np.linspace(0.,1.,n+1)
 phi=np.radians(start+angles*t)
 grain=.034*np.sin(t*64.+phase)+.026*np.cos(t*31.-phase)+.065*np.sin(t*25.7+phase*.63)+.028*np.cos(t*45.)
 profile=np.interp(t,np.linspace(0,1,len(heights)),heights)*np.clip(1.+grain,.76,1.24)
 from scipy.ndimage import gaussian_filter1d
 profile=gaussian_filter1d(profile,1.35)
 profile[0]=profile[-1]=-.4
 dist=radius*(1.+.043*np.sin(t*13.25-phase)+.056*np.sin(t*6.6+phase))
 pts=[];cols=[]
 for k,(q,s) in enumerate([(-.64,-.08),(-.493,.062),(-.411,.254),(-.27,.424),(-.16,.722),(.0,1.),(.16,.941),(.21,.712),(.41,.239),(.69,-.1)]):
  d=dist+deep*(q+.136*grain)
  y=SEA+profile*s
  if not k or k==9:y=np.full_like(t,SEA-.32)
  shade=np.clip(.969+.448*grain+.089*np.sin(t*21.2+phase),.72,1.18)
  col=blend(basecolor,topcolor,min(1.,max(.0,s)))
  cols.append(mul(shade,col))
  pts.append(np.stack((np.sin(phi)*d,y,-np.cos(phi)*d),-1))
 grid(v(pts),v(cols).reshape(-1,3),ALPINE,flip=True)
def uplands():
 # Back range divided into independent islands for full binocular parallax.
 for j in range(12):
  a=j*30.-55
  h=R(7.9,15.473)
  y=[.0,h*.33,h*.67,h*.52,h*.69,h*.77,h*.96,h*.87,h*.94,h*.69,h*.76,h*.54,h*.63,h*.47,.0]
  if j in [0,1,2]:y=np.asarray(y)*.674
  if j==1:y=[.0,2.1,3.6,4.9,5.5,7.43,8.3,7.42,7.84,5.86,4.9,4.44,2.56,2.5,0.]
  long_form(a,38.,R(76.,86.),y,18.,'A7C6DA','6084B6',R(0.,9.))
 for j in range(11):
  a=j*32.72-57.
  ys=[.0,1.5,2.03,2.56,2.4,3.97,4.63,4.01,3.,3.67,3.05,1.59,.0]
  ys=np.asarray(ys)*R(1.12,2.23)
  if j==1:ys=np.array([0.,2.32,3.28,2.8,3.17,2.1,1.6,1.24,.61,.56,.31,.28,.0])
  long_form(a,30.1,R(47.2,59.36),ys,13.,'81C5C7','458590',R(0,8.),44)
def clouds():
 # Cumulus banks at many depths. Each cell has a level base, billowing
 # shoulders and an ivory crown, lit in the shader as the day advances.
 for i in range(29):
  a=i*2.*pi/29.+.077
  d=R(41,71)
  x,z=d*sin(a),-d*cos(a)
  h=R(9.,23.)
  size=R(.84,1.79)
  if i in [2,3,26,27]:
   h=R(8.124,12.3);size=R(.94,1.346)
  if i in [28,0,1]:
   h=R(16.,21.)
  with group((x,h,z),-math.degrees(a),size):
   for j in range(8):
    k=j-3.627
    width=R(1.36,3.03)
    tall=(1.-abs(k)*.187)*R(1.6,4.21)
    pt=(1.656*k,tall*.863,R(-.61,.91))
    knot(pt,(width,tall,width*.86),'FFFAEF',11,7,base=.829,pat=CLOUD)
   for j in range(4):
    oval((R(-6.,6.),R(-.241,1.13),R(.7,1.76)),(R(1.56,3.),R(.36,.881),1.4),'FFF3E4',9,4,pat=CLOUD)

