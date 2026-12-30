"""Offline irradiance channels, never needed in the game process."""
from cove_geo import *
from embreex.rtcore_scene import EmbreeScene
from embreex.mesh_construction import TriangleMesh

def grainmap():
 from scipy.ndimage import gaussian_filter,map_coordinates
 random=np.random.default_rng(509)
 w=768
 y,x=np.mgrid[0:w,0:w].astype(F)/w
 def noise(sx,sy=0):
  n=gaussian_filter(random.normal(size=(w,w)),(sy or sx,sx),mode='wrap')
  return n/n.std()
 b=0.67*noise(27)+.2*noise(9)+.13*noise(3)+.075*noise(1)
 a=noise(.2)
 py=(y+.004*b+.0007*noise(4)+.013*np.sin(2*pi*x))*w
 knots=noise(85,4)*.65+noise(43,1)*.46+noise(5,.57)*.24+.12*a
 wood=map_coordinates(knots,[py,x*w],order=1,mode='wrap')
 wood-=np.maximum(0,np.cos((py+np.sin(py*.033)*6)*.088)-.8)*3.
 fabric=.6*noise(.45)+.2*noise(3.3)+.23*np.sin(2*pi*80*x)*np.sin(2*pi*91*y)
 Image.fromarray(np.clip(128+np.stack([wood*44,fabric*57,b*52],axis=-1),0,255).astype('uint8')).save(ART/'fibre.png')
def bake(parts,rays):
 st=time.time()
 print('Irradiance',len(parts),'sections',sum(len(p[0]) for p in parts.values()),'v',sum(len(p[1]) for p in parts.values()),'t',flush=True)
 s=EmbreeScene()
 meshes=[]
 for name,(p,f,*_) in parts.items():
  if not name.startswith('_'):
   meshes.append(TriangleMesh(s,np.ascontiguousarray(p,dtype=F),np.ascontiguousarray(f,dtype=np.int32)))
 for name,(coords,idx,n,col,uv,pat) in parts.items():
  if 0==len(coords):continue
  # Weld irradiance samples, keeping hard normals distinct where needed.
  _,sel,bk=np.unique(np.round(np.c_[coords,n*.14]*1200).astype(np.int32),axis=0,return_index=True,return_inverse=True)
  d=np.ascontiguousarray(n[sel],dtype=F)
  p=np.ascontiguousarray(coords[sel]+d*.003,dtype=F)
  if name in ['Compass_carpet','Reading_nook','Sleep_room','Aquarium_corner','Bakery']:
   carpet=(p[:,1]>.022)&(p[:,1]<.049)&(np.abs(d[:,1])>.71)
   p[carpet,1]=.071;d[carpet]=v([0,1,0])
  def ray(dirs):
   return s.run(p,np.ascontiguousarray(dirs,dtype=F),query='DISTANCE')
  def proj(vv):return np.einsum('ij,ij->i',d,vv)
  def length(vv):return np.linalg.norm(vv,axis=1)
  N=len(p)
  count=max(5,rays)
  ao=np.zeros(N,F)
  sky=np.zeros(N,F)
  if rays>0:
   # Golden-angle cosine lobe with area sources in window recesses.
   for k in range(count):
    z=(k+.5)*2/count-1
    t=2.399963229729*k
    radius=math.sqrt(max(0,1-z*z))
    direction=unit(d+v([math.cos(t)*radius,z,math.sin(t)*radius]))
    dist=ray(direction)
    ao+=1.-np.exp(-dist*2.67)
    sky+=(dist>15.)*(.86+.55*direction[:,1])
   ao=ao/count
   sky=sky/count
   lum=np.full(N,.035,F)
   for center,r,power in LIGHTS:
    delta=center-p
    length_to=length(delta)
    if length_to.min()>r:continue
    di=unit(delta)
    # Smooth practical lighting plus direct visibility; retain bounce in shade.
    h=proj(di)
    vis=ray(di)>length_to-.18
    factor=(.36+.64*vis)*(.24+.12*h+.68*np.clip(h,0,1))*np.clip(1.-(length_to/r)**1.32,0.,1.)**1.8
    lum+=factor*power*1.23
   sky=np.maximum(0,sky)
   dl=np.clip(.185+.105*d[:,1]+1.4*sky,.075,.93)
   # A broad sunset beam, partly softened by the linen curtains.
   sun=0
   for a,b in [(-.31,.38),(-.27,.37),(-.25,.43)]:
    toward=unit(np.broadcast_to(v([a,b,-1]),p.shape))
    hit=ray(toward)
    sun=sun+np.maximum(0,proj(toward))*(hit>24)/3.
   dl+=.68*sun
   occlusion=np.clip(0.42+.65*ao**1.02,.49,1.)
  else:
   occlusion=np.full(N,1,F)
   dl=.31+.14*d[:,1];lum=np.full(N,.28,F)
  cal=occlusion[bk].reshape(-1,1)
  col=np.minimum(1,col*cal)
  coeff=np.stack([np.clip(dl,0,1.5)/1.5,np.clip(lum,0,1.8)/1.8],axis=1)
  yield name,(coords,idx,n,col,uv,pat,coeff[bk])
  print('done',name,len(coords),len(idx),round(time.time()-st,1),flush=True)

def save_glb(dataset,dest):
 blk=bytearray()
 j={'asset':{'version':'2.0','generator':'Tide Room • handcrafted interior'},'scene':0,'scenes':[{'nodes':[]}],'nodes':[],'meshes':[],'buffers':[{}],'accessors':[],'bufferViews':[],
    'materials':[{'name':'Cove • dyed wood / textile','doubleSided':True,'pbrMetallicRoughness':{'metallicFactor':0,'roughnessFactor':1}}]}
 def write(array,mode,limits=False):
  typ={5126:'<f4',5121:'u1',5125:'<u4',5123:'<u2'}[mode]
  a=np.ascontiguousarray(array,dtype=typ)
  size=a.shape[1] if a.ndim>1 else 1
  view={'buffer':0,'byteOffset':len(blk),'byteLength':a.nbytes,'target':34962 if size>1 else 34963}
  blk.extend(a.tobytes())
  blk.extend(b'\x00'*((-len(blk))%4))
  row={'componentType':mode,'count':len(a),'type':['','SCALAR','VEC2','VEC3','VEC4'][size],'bufferView':len(j['bufferViews'])}
  if mode==5121:row['normalized']=True
  if limits:row.update(min=a.min(0).tolist(),max=a.max(0).tolist())
  j['bufferViews'].append(view)
  j['accessors'].append(row)
  return len(j['accessors'])-1
 for name,(p,f,n,c,uv,pat,l) in dataset:
  tri=p[f]
  keep=np.linalg.norm(np.cross(tri[:,2]-tri[:,0],tri[:,1]-tri[:,0]),axis=1)>1e-8
  f=f[keep]
  color=np.rint(np.column_stack([np.clip(c,0,1)*255,pat*32+8]))
  att={'POSITION':write(p,5126,True),'NORMAL':write(n,5126),'COLOR_0':write(color,5121),'TEXCOORD_0':write(uv,5126),'TEXCOORD_1':write(l,5126)}
  pr={'indices':write(f.ravel(),5125 if len(p)>65535 else 5123),'attributes':att,'material':0}
  j['scenes'][0]['nodes'].append(len(j['nodes']))
  j['nodes'].append({'name':name,'mesh':len(j['meshes'])})
  j['meshes'].append({'name':name,'primitives':[pr]})
 j['buffers'][0]['byteLength']=len(blk)
 header=json.dumps(j,separators=(',',':')).encode('utf8')
 header+=b' '*((-len(header))%4)
 file=struct.pack('<4sIII4s',b'glTF',2,28+len(header)+len(blk),len(header),b'JSON')+header+struct.pack('<II',len(blk),0x004e4942)+blk
 dest.write_bytes(file)
 print('GLB',dest,len(file),flush=True)
def export(name='cove',rays=30):
 save_glb(bake(combined(),rays),ART/(name+'.glb'))
 if name=='cove':
  f=ROOT/'game/house/plan.gd'
  f.write_text('extends RefCounted\nconst DATA = '+json.dumps(PLAN,ensure_ascii=False,indent=1,default=float)+'\n',encoding='utf8')

