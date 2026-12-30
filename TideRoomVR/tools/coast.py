"""Build the moving bay, its terrace and signed coastline textures in metres."""
from marine import *
from veranda import porch
from bake_cove import save_glb,bake
from itertools import chain
from scipy.ndimage import gaussian_filter,distance_transform_edt
from scipy.spatial import cKDTree
from PIL import ImageDraw

def water_maps():
 # One 90 m atlas for all shoals and rippling surf around every outcrop.
 w=1024
 mask=Image.new('1',(w,w),0)
 pen=ImageDraw.Draw(mask)
 for coastline in COASTLINES:
  pts=(v(coastline)/90.+.5)*w
  pen.polygon([tuple(pt) for pt in pts],fill=1)
 for x in np.linspace(-6.26,6.26,10):
  cx,cz=v([x,-8.847])/90*w+w*.5
  pen.ellipse((cx-1,cz-1,cx+1,cz+1),fill=1)
 inside=np.asarray(mask)
 dist=(distance_transform_edt(~inside)-distance_transform_edt(inside))*90/w
 shore=gaussian_filter(dist,.53)
 Image.fromarray(np.uint8(np.clip((shore+1)*31.875,0,255))).save(ART/'shore.png')
 # Periodic gradients and rippled Voronoi distances. No photographed textures.
 w=512
 rand=np.random.default_rng(713)
 def noise(s,x=0):
  d=gaussian_filter(rand.normal(size=(w,w)),(s,x or s),mode='wrap')
  return d/d.std()
 y,x=np.mgrid[0:w,0:w].astype(F)/w
 flow=.48*noise(16)+.23*noise(6)+.13*noise(3)+.047*noise(1)
 px=x+.019*noise(22)+.008*np.sin(2*pi*y*4)
 py=y+.019*noise(26)+.009*np.sin(2*pi*x*5)
 tree=cKDTree(rand.random((134,2)),boxsize=1.)
 ds,_=tree.query(np.c_[px.ravel()%1.,py.ravel()%1.],k=2)
 caustic=np.exp(-np.square((ds[:,1]-ds[:,0])*112.)).reshape(w,w)
 white=(.458*noise(7,19)+.30*noise(2.3,11)+.126*noise(1.1,6)+.08*noise(.47,2))
 field=np.stack([.5+.297*flow,.5+.318*white,caustic],-1)
 Image.fromarray(np.uint8(np.clip(255*field,0,255))).save(ART/'wave.png')

def footlights(parts):
 from embreex.rtcore_scene import EmbreeScene
 from embreex.mesh_construction import TriangleMesh
 # Plane receivers are sampled in world units. This preserves the fine rope shadows
 # and silhouette of the post caps at seated height, without stereo shadow maps.
 stage=EmbreeScene()
 geom=[TriangleMesh(stage,np.ascontiguousarray(parts[n][0],dtype=F),
      np.ascontiguousarray(parts[n][1],dtype='i')) for n in ['Deck','Garden','Sea_wall']]
 w,h=1024,288
 z,x=np.mgrid[.5:h:.9999999,.5:w:.9999999]
 p=v(np.stack([-6.5+13.*x/w,np.full_like(z,.017),-9.02+3.66*z/h],-1)).reshape(-1,3)
 def shoot(d):
  return stage.run(p,np.ascontiguousarray(np.broadcast_to(unit(d),p.shape),dtype=F),query='DISTANCE')
 colors=[]
 for a,b in [(-.251,.729),(-.184,.262)]:
  rays=16
  total=np.zeros(len(p),F)
  for j in range(rays):
   th=j*2.39996
   r=.0341*sqrt(j/rays)
   k=shoot([a+r*sin(th),b+r*cos(th),-1.])
   total+=1.-np.exp(-k*.057)
  colors.append(total/rays)
 total=np.zeros(len(p),F)
 for j in range(32):
  th=j*2.39996
  r=sqrt((j+.5)/32.)
  k=shoot([r*sin(th),sqrt(1.-r*r),r*cos(th)])
  total+=1.-np.exp(-k*2.875)
 colors.append(total/32.)
 array=np.stack(colors,-1).reshape(h,w,3)
 array=gaussian_filter(array,(.864,.864,.0))
 Image.fromarray(np.uint8(np.clip(255*array,0,255))).save(ART/'footlights.png')
def coast(samples=26):
 beacon_cape()
 port()
 forests()
 with group(name='Distant_hills'):uplands()
 from billows import banks
 with group(name='Windblown_clouds'):banks()
 hulls()
 porch()
 water_maps()
 static=combined()
 footlights(static)
 local={n:static.pop(n) for n in ('Ship_bell','Tide_sails','Saffron','Rowboat','Wingbeats','Deep_blue','Windblown_clouds','Distant_hills')}
 for _,(_,_,n,*rest) in chain(static.items(),local.items()):
  n[np.linalg.norm(n,axis=1)<.01]=(0,1,0)
 save_glb(chain(bake(static,samples),bake(local,0)),ART/'coast.glb')

if __name__=='__main__':
 coast(int(sys.argv[1]) if len(sys.argv)>1 else 26)
