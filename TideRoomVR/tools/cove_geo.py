"""Modular, metric set-building primitives. Right-handed, +Y up, +Z toward visitor."""
from contextlib import contextmanager
from pathlib import Path
from functools import lru_cache
import sys,math,struct,json,random,os,time
import numpy as np
from math import sin,cos,pi,sqrt,radians,atan2
from collections import defaultdict
from PIL import Image
ROOT=Path(__file__).resolve().parents[1]
ART=ROOT/'game/art'
DEV=ROOT/'dev'
rng=random.Random(7153)
R=rng.uniform
pick=rng.choice
F=np.float32
def v(a):return np.asarray(a,dtype=F)
def unit(a):
 a=v(a)
 return a/np.maximum(1e-10,np.linalg.norm(a,axis=-1,keepdims=True))
def rot(angle,axis=1):
 t=radians(angle);a=cos(t);b=sin(t)
 if axis==0:return v([[1,0,0],[0,a,-b],[0,b,a]])
 if axis==1:return v([[a,0,b],[0,1,0],[-b,0,a]])
 return v([[a,-b,0],[b,a,0],[0,0,1]])
def asmat(r):
 if r is None:return np.eye(3,dtype=F)
 if isinstance(r,np.ndarray) and r.ndim==2:return r
 if isinstance(r,(float,int)):return rot(r)
 a,b,c=r
 return rot(b)@rot(a,0)@rot(c,2)
def frame(up,axis=(0,0,1)):
 up=unit(up)
 x=np.cross(up,axis)
 if np.linalg.norm(x)<.001:x=np.cross(up,(1,0,0))
 x=unit(x)
 return np.stack([x,up,np.cross(x,up)],axis=-1)
M=asmat(0);T=v([0]*3);ZONE='Main';G=defaultdict(list)
LIGHTS=[];PLAN={'rects':[],'seats':{},'switches':[],'props':[],'lamps':[],'surfaces':[]}
def pos(p):return T+M@v(p)
@contextmanager
def group(p=(0,0,0),a=None,s=1.,name=None):
 global T,M,ZONE
 prev=(T,M,ZONE)
 if name:ZONE=name
 T=pos(p);M=M@asmat(a)*s
 try:yield
 finally:T,M,ZONE=prev
def light(p,r,brightness=1.,lamp=False):
 xyz=pos(p)
 LIGHTS.append((xyz,r,brightness))
 if lamp:PLAN['lamps'].append([*map(float,xyz),float(r),float(brightness)])
def rect(x,z,w,d,h,tag='solid'):
 p=pos((x,0,z));size=np.abs(M)@v([w,0,d])
 PLAN['rects'].append([tag,*map(float,[p[0],p[2],size[0],size[2],h])])
def surface(x,y,z,w,d):
 p=pos((x,y,z));size=np.abs(M)@v([w,0,d])
 PLAN['surfaces'].append(list(map(float,[p[0],p[1],p[2],size[0],size[2]])))
def seat(name,p,yaw=0,action='sit',entry=None):
 pt=pos(p);dr=M@rot(yaw)@v((0,0,1));ang=math.degrees(atan2(dr[0],dr[2]))
 end=pt+dr*.72 if entry is None else pos((entry[0],0,entry[1]))
 PLAN['seats'][name]=[action,*map(float,[pt[0],pt[1],pt[2],ang,end[0],end[2]])]
def prop(kind,p,yaw=0):
 pt=pos(p);dr=M@rot(yaw)@v((0,0,1));ang=math.degrees(atan2(dr[0],dr[2]))
 PLAN['props'].append([kind,*map(float,pt),ang])
def spot(kind,p):
 PLAN['switches'].append([kind,*map(float,pos(p))])
@lru_cache(None)
def rgb(c):
 c=c.lstrip('#')
 if len(c)==3:c=''.join(x*2 for x in c)
 return v([int(c[i:i+2],16) for i in (0,2,4)])/255.
def tint(c,t=1.):return np.clip((rgb(c) if isinstance(c,str) else v(c))*t,0,1)
def emit(verts,faces,col,norms=None,uv=None,pattern=0,p=(0,0,0),a=None):
 verts=v(verts).reshape(-1,3);faces=np.asarray(faces,np.int32).reshape(-1,3)
 if norms is None:
  q=verts[faces]
  norms=np.zeros_like(verts)
  cross=np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0])
  for i in range(3):np.add.at(norms,faces[:,i],cross)
  norms=unit(norms)
 else:norms=v(norms).reshape(-1,3)
 mat=M@asmat(a)
 world=verts@mat.T+pos(p)
 ns=unit(norms@np.linalg.inv(mat))
 if np.linalg.det(mat)<0:faces=faces[:,::-1]
 if uv is None:
  uv=verts[:,[0,1]].copy()
  uv[:,0]+=verts[:,2]*.34
  uv[:,1]+=verts[:,2]*.68
 else:uv=v(uv).reshape(-1,2)
 c=tint(col)
 if c.ndim==1:c=np.broadcast_to(c,verts.shape)
 G[ZONE].append((world,faces,ns,c,uv,np.full(len(verts),pattern,dtype=F)))
@lru_cache(8192)
def quads(n,m,flip=False):
 a=np.arange((n+1)*(m+1),dtype=np.int32).reshape(n+1,m+1)[:-1,:-1].ravel()
 b=a+(m+1)
 f=np.stack((a,b,b+1,a,b+1,a+1),axis=-1).reshape(-1,3)
 return f[:,::-1] if flip else f
def grid(pts,col,pat=0,norms=None,uv=None,flip=False,**kwargs):
 pts=v(pts)
 emit(pts,quads(pts.shape[0]-1,pts.shape[1]-1,flip),col,norms,uv,pat,**kwargs)
def frontquad(points,col,pat=0):
 p=v(points)
 emit(p,[[0,1,2],[0,2,3]],col,pattern=pat)
@lru_cache(8192)
def cube_mesh(dim,r,step,bevels,grain):
 size=v(dim)
 vs=[];ns=[];fs=[];uvs=[];idx=0
 # Rounded edges and extra planar samples for broad baked light gradients.
 for k in range(3):
  i=(k+1)%3;j=(k+2)%3
  def axis(n):
   h=size[n]/2
   if step<=0:x=v([-h+r,h-r])
   else:x=np.linspace(-h+r,h-r,max(2,int(np.ceil((2*h-2*r)/step))+1),dtype=F)
   if r>0:
    y=np.linspace(h-r,h,bevels+1,dtype=F)[1:]
    x=np.concatenate((-y[::-1],x,y))
   return np.unique(x)
  u,w=axis(i),axis(j)
  for side in (-1,1):
   q=np.empty([len(u),len(w),3],dtype=F)
   q[:,:,k]=side*size[k]/2
   q[:,:,i]=u[:,None];q[:,:,j]=w[None,:]
   q=q.reshape(-1,3)
   if r>0:
    b=size*.5-r
    c=np.clip(q,-b,b)
    n=unit(q-c)
    q=c+n*r
   else:
    n=np.zeros_like(q);n[:,k]=side
   vs.append(q);ns.append(n)
   first,second=(i,j) if (size[i]>=size[j] and grain<0) or grain==i or (grain>=0 and grain!=j) else (j,i)
   uvs.append(q[:,[first,second]])
   fs.append(quads(len(u)-1,len(w)-1,side<0)+idx)
   idx+=len(q)
 return tuple(np.concatenate(x) for x in (vs,fs,ns,uvs))
def box(p,size,col,r=0,pat=0,step=0,bevels=1,a=None,grain=-1):
 size=tuple(round(float(x),6) for x in size)
 r=round(min(r,min(size)*.496),6)
 vs,fs,ns,uvs=cube_mesh(size,r,step,bevels,grain)
 emit(vs,fs,col,ns,uvs,pat,p,a)
def wood(p,size,col='AD6B48',r=.014,step=0,a=None,bevels=1,grain=-1):
 box(p,size,col,r,1,step,bevels,a,grain)
def soft(p,size,col,r=.095,a=None,step=0,bevels=2):
 box(p,size,col,r,2,step,bevels,a)
def spow(x,q):
 return np.sign(x)*np.power(abs(x),q)
@lru_cache(100)
def sphere_mesh(n,m,q):
 t,u=np.meshgrid(np.linspace(-pi*.5,pi*.5,m+1),np.linspace(0,2*pi,n+1),indexing='ij')
 d=np.stack([np.cos(t)*np.sin(u),np.sin(t),np.cos(t)*np.cos(u)],axis=-1)
 d[np.abs(d)<1e-9]=0
 return v(spow(d,q)),v(spow(d,2-q)),v(np.stack([u,t],axis=-1)),quads(m,n,True)
def oval(p,rad,col,n=12,m=8,a=None,q=1.,pat=0):
 d,b,uv,f=sphere_mesh(n,m,q)
 radius=np.ones(3,dtype=F)*rad
 emit(d*radius,f,col,unit(b/radius),uv*radius[[0,1]],pat,p,a)
def cushion(p,rad,col,a=0,q=.61,n=16,m=10):oval(p,rad,col,n,m,a,q,2)
def lathe(p,profile,c,n=16,a=None,pat=0,stretch=(1.,1.),caps=False,rev=False):
 # (radius, height) low to high, outer wall to inner
 if caps:profile=[(0,profile[0][1]),*profile,(0,profile[-1][1])]
 arr=v(profile);r=arr[:,0];y=arr[:,1]
 t=np.linspace(0,2*pi,n+1,dtype=F)
 sx=np.sin(t);sz=np.cos(t)
 pts=v(np.stack([r[:,None]*sx*stretch[0],np.repeat(y[:,None],n+1,axis=1),r[:,None]*sz*stretch[1]],axis=-1))
 edge=unit(arr[1:]-arr[:-1])
 dr,dy=(np.vstack([edge[:1],unit(edge[:-1]+edge[1:]),edge[-1:]])).T
 norms=unit(np.stack([dy[:,None]*sx/stretch[0],np.repeat(-dr[:,None],n+1,axis=1),dy[:,None]*sz/stretch[1]],axis=-1))
 grid(pts,c,pat,norms*(-1 if rev else 1),flip=not rev,p=p,a=a)
def cyl(p,r,h,c,n=16,a=None,b=0,pat=0,top=None):
 top=r if top is None else top
 lo=-h*.5;hi=h*.5
 if b>0:
  b=min(b,r*.7,top*.7,h*.41)
  lathe(p,[(r-b,lo),(r-.27*b,lo+.25*b),(r,lo+b),(top,hi-b),(top-.27*b,hi-.25*b),(top-b,hi)],c,n,a,pat,caps=True)
 else:
  lathe(p,[(r,lo),(top,hi)],c,n,a,pat)
  t=np.linspace(0,2*pi,n+1)
  for yy,rr,ss in [(lo,r,-1),(hi,top,1)]:
   pts=np.vstack([v([0,yy,0]),np.stack([rr*np.sin(t),t*0+yy,rr*np.cos(t)],axis=-1)])
   tri=np.stack([np.zeros(n,int),np.arange(1,n+1),np.arange(2,n+2)],axis=1)
   emit(pts,tri if ss==1 else tri[:,::-1],c,np.tile(v([0,ss,0]),(len(pts),1)),pts[:,[0,2]],pat,p,a)
def beam(a,b,r,col,n=10,rt=None,pat=0):
 a=v(a);b=v(b)
 if np.linalg.norm(a-b)<1e-6:return
 cyl(.5*(a+b),r,float(np.linalg.norm(a-b)),col,n,frame(b-a),0,pat,rt)
def plank(a,b,w,d,col,r=.006,pat=1):
 a=v(a);b=v(b)
 box(.5*(a+b),(w,float(np.linalg.norm(a-b)),d),col,r,pat,a=frame(b-a))
def tube(path,r,col,n=7,pat=0,closed=False):
 path=v(path)
 d=unit(np.gradient(path,axis=0))
 if closed:d[0]=d[-1]=unit(path[1]-path[-2])
 f=frame(d[0])[:,0]
 X=[]
 for tangent in d:
  f=unit(f-tangent*(tangent@f));X.append(f)
 X=v(X)
 if closed:X[-1]=X[0]
 Z=np.cross(X,d)
 t=np.linspace(0.,2.*pi,n+1)
 vec=X[:,None,:]*np.sin(t)[None,:,None]+Z[:,None,:]*np.cos(t)[None,:,None]
 pts=path[:,None,:]+vec*np.broadcast_to(v(r),(len(path),))[:,None,None]
 grid(pts,col,pat,vec,flip=True)
def ring(p,radius,r,c,n=24,m=6,a=None,ar=1.,span=(0,360),pat=0):
 t=np.linspace(*map(radians,span),n+1)
 with group(p,a):
  tube(np.stack([np.cos(t)*radius,np.sin(t)*radius*ar,np.zeros(len(t))],axis=-1),r,c,m,pat,span==(0,360))
def flat_ring(p,radius,r,c,n=24,m=6,ar=1.,pat=0):ring(p,radius,r,c,n,m,(90,0,0),ar,pat=pat)
def flat_disc(p,r,col,n=32,a=None,ar=1.,pat=0,step=0):
 d=max(1,math.ceil(r/step)) if step else 1
 u,t=np.meshgrid(np.linspace(0,r,d+1),np.linspace(0,pi*2,n+1),indexing='ij')
 pts=np.stack([u*np.cos(t),np.zeros_like(t),u*np.sin(t)*ar],axis=-1)
 grid(pts,col,pat,np.broadcast_to(v((0,1,0)),pts.shape),pts[:,:,[0,2]],flip=True,p=p,a=a)
def star(p,r,c,points=5,inner=.48,a=None,pat=0,phase=0):
 t=np.linspace(0,pi*2,2*points+1)+radians(phase)
 R=np.full(len(t),float(r))
 R[1::2]*=inner
 pts=np.vstack([v([0,0,r*.16]),np.stack([np.sin(t)*R,np.cos(t)*R,t*0],axis=1)])
 f=[[0,i+2,i+1] for i in range(2*points)]
 emit(pts,f,c,pattern=pat,p=p,a=a)
def combine(chunks):
 idx=0;faces=[]
 for pts,f,*_ in chunks:
  faces.append(f+idx)
  idx+=len(pts)
 P,_,N,C,U,A=zip(*chunks)
 return [np.concatenate(k) for k in [P,faces,N,C,U,A]]
def combined():
 return {name:combine(chunks) for name,chunks in G.items()}

