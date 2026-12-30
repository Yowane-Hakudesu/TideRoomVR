"""Curved surfaces, lofts and painted trims in sheet coordinates (x, down, depth)."""
import numpy as np
from math import *
from functools import lru_cache
import os,sys,time
from collections import defaultdict,Counter
V=np.asarray
TAU=2*pi
S=1.1/822
FLOOR=946.
LOW = os.environ.get("WHALE_LOD","0")=="1"
DETAIL=.425 if LOW else 1.
def N(n,minimum=3):
    return max(minimum,int(round(n*DETAIL)))
def arr(x):return np.asarray(x,dtype=float)
def vec(x,y,z):
    return np.stack(np.broadcast_arrays(x,y,z),axis=-1)
def unit(x):return x/np.maximum(1e-12,np.linalg.norm(x,axis=-1,keepdims=True))
def norm(x):return np.linalg.norm(x,axis=-1)
def clip(x):return np.clip(x,0.,1.)
def sm(t):
    t=clip(t)
    return t*t*(3-2*t)
def smooth(a,b,t):return sm((t-a)/(b-a))
def blend(a,b,t):
    a,b=arr(a),arr(b)
    return a+(b-a)*arr(t)[...,None]
def spow(t,p):return np.sign(t)*np.power(abs(t),p)
def seq(n,wrap=False):return np.linspace(0.,1.,n,endpoint=not wrap)
def grid(n,m,wr=False,wc=False):return np.meshgrid(seq(n,wr),seq(m,wc),indexing='ij')
def rot(a):
    c,s=cos(a),sin(a)
    return arr([[c,-s],[s,c]])
def turn(p,o,axes,a):
    p=arr(p).copy()
    p[...,list(axes)]=(p[...,list(axes)]-arr(o))@rot(a).T+arr(o)
    return p
def cat(points,t):
    p=arr(points)
    if len(p)==1:return np.broadcast_to(p[0],np.shape(t)+p.shape[1:]).copy()
    t=clip(t)*(len(p)-1)
    i=np.minimum(t.astype(int),len(p)-2); q=t-i
    if p.ndim>1:q=q[...,None]
    b=p[i];c=p[i+1]
    a=p[np.maximum(i-1,0)];d=p[np.minimum(i+2,len(p)-1)]
    return b+.5*q*(c-a+q*(2*a-5*b+4*c-d+q*(3*b-3*c+d-a)))
def interp(keys,t,hermite=True):
    k=arr(keys);x=k[:,0];p=k[:,1:]
    a=np.clip(t,x[0],x[-1]);j=np.clip(np.searchsorted(x,a,side='right')-1,0,len(k)-2)
    w=(x[j+1]-x[j])[...,None]
    q=(a-x[j])[...,None]/w
    if not hermite:return p[j]+q*(p[j+1]-p[j])
    m=(p[1:]-p[:-1])/(x[1:]-x[:-1])[:,None]
    if len(p)>2:
        c=(p[2:]-p[:-2])/(x[2:]-x[:-2])[:,None]
        c=np.sign(c)*np.minimum(np.abs(c),2*np.minimum(np.abs(m[:-1]),np.abs(m[1:]))) * (m[:-1]*m[1:]>0)
        m=np.concatenate([m[:1],c,m[-1:]])
    else:m=np.concatenate([m,m])
    return p[j]+q*(m[j]*w+q*(3*(p[j+1]-p[j])-w*(m[j+1]+2*m[j])+q*(2*(p[j]-p[j+1])+w*(m[j]+m[j+1]))))
def cv(k,t):return interp(k,t)[...,0]
def path(points,n=20,loop=False):
    if loop:
        p=[points[-1]]+list(points)+list(points[:2])
        return cat(p,(seq(n,True)*len(points)+1)/(len(p)-1))
    return cat(points,seq(n))
@lru_cache(None)
def hx(c):
    c=c.strip('#')
    if len(c)==3:c=''.join(2*x for x in c)
    return np.array([int(c[i:i+2],16)/255 for i in range(0,6,2)])
def rgb(c):
    return hx(c) if isinstance(c,str) else arr(c)
def mix(a,b,t):return blend(rgb(a),rgb(b),t)
def tint(c,t):return np.clip(rgb(c)*arr(t)[...,None],0,1)
def grad(keys,t):
    keys=[(k,*rgb(c)) for k,c in keys]
    return interp(keys,t)
def chain(t,bones,positions=None):
    t=arr(t)
    if len(bones)==1:return {bones[0]:np.ones(t.shape)}
    if positions is None:positions=seq(len(bones))
    return {b:np.interp(t,positions,np.eye(len(bones))[i]) for i,b in enumerate(bones)}
def weights(w,shape):
    if isinstance(w,str):w={w:1.}
    return {k:np.broadcast_to(v,shape).ravel().astype('f') for k,v in w.items() if np.any(arr(v)>1e-6)}
def combine(w1,w2,f):
    if isinstance(w1,str):w1={w1:1.}
    if isinstance(w2,str):w2={w2:1.}
    return {b:w1.get(b,0)*(1-f)+w2.get(b,0)*f for b in set(w1)|set(w2)}
def side(s):return '.L' if s==1 else '.R'
def out(s):return 'L' if s==1 else 'R'
def unpack(p):return np.moveaxis(p,-1,0)
def local(p):
    x,v,d=unpack(p)
    return vec(x,d,FLOOR-v)*S
def absolute(a):
    x,y,z=unpack(a/S)
    return vec(x,FLOOR-z,y)
def lin(c):
    c=clip(c)
    return np.where(c<.04045,c/12.92,((c+.055)/1.055)**2.4)
class Mesh:
    def __init__(self,name,group,style,outline,bone):
        self.name,self.group,self.style,self.outline,self.bone=name,group,style,outline,bone
        self.ps=[];self.fs=[];self.cs=[];self.uv=[];self.ws=defaultdict(list);self.n=0;self.keys={};self.regions=[]
    def add(self,p,f,c,w=None,uv=None,flip=False):
        p=arr(p);shape=p.shape[:-1];n=p.size//3
        if w is None:w=self.bone
        if callable(w):w=w(p)
        if callable(c):c=c(p)
        self.ps.append(p.reshape(-1,3))
        self.cs.append(np.broadcast_to(rgb(c),p.shape).reshape(-1,3))
        if uv is None:uv=vec(p[...,0]/850+.5,1-p[...,1]/960,0)[...,:2]
        self.uv.append(np.broadcast_to(uv,shape+(2,)).reshape(-1,2))
        for k,r in weights(w,shape).items():
            a=np.flatnonzero(r>1.e-6)
            self.ws[k].append((a+self.n,r[a]))
        if isinstance(f,np.ndarray) and f.ndim==2:
            if flip:f=f[:,::-1]
            self.fs.extend((f+self.n).tolist())
        else:
            self.fs.extend([[self.n+int(i) for i in (poly[::-1] if flip else poly)] for poly in f])
        self.n+=n
    def thread_uv(self,p,wrap=False,wrapu=False):
        # In fabric styles UV spacing is in decimetres of the undeformed
        # cloth. Fold a cyclic coordinate on the rear seam, never across the
        # full texture. No UV jump on the closing polygon of a hem.
        def distance(q,loop):
            delta=norm(np.diff(q,axis=0))
            delta=np.median(delta,axis=1)
            coord=np.r_[0.,np.cumsum(delta)]
            if loop:
                total=coord[-1]+np.median(norm(q[0]-q[-1]))
                coord=np.minimum(coord,total-coord)
            return coord*S*10.
        v=distance(p,wrapu)
        u=distance(np.swapaxes(p,0,1),wrap)
        return np.stack(np.broadcast_arrays(u[None,:],1.-v[:,None]),-1)
    def patch(self,p,c,w=None,wrap=False,wrapu=False,caps=False,flip=False,uv=None):
        n,m=p.shape[:2]
        if uv is None and self.style in ['fabric','satin','lace','thread','gold','stitch']:
            uv=self.thread_uv(p,wrap,wrapu)
        if uv is None:
            a,b=grid(n,m,wrapu,wrap)
            uv=np.stack((b,1-a),-1)
        f=quads(n,m,wrapu,wrap)
        if caps:
            f=f.tolist()
            f.extend([list(range(m-1,-1,-1)),list(range((n-1)*m,n*m))])
        self.add(p,f,c,w,uv,flip)
        return p
    def pos(self):return np.concatenate(self.ps)
    def cols(self):return np.clip(np.concatenate(self.cs),0.,1.)
    def wdata(self):
        return {k:(np.concatenate([i for i,r in v]),np.concatenate([r for i,r in v])) for k,v in self.ws.items()}
    def validate(self):
        assert np.isfinite(self.pos()).all(),self.name
        assert np.isfinite(self.cols()).all(),self.name
        w=np.zeros(self.n);ct=np.zeros(self.n)
        for k,(i,v) in self.wdata().items():
            w[i]+=v;ct[i]+=1
        assert np.max(abs(w-1))<1.e-4,(self.name,np.min(w),np.max(w))
        return max(ct)
    def mirror(self):
        self.ps=[p*[-1,1,1] for p in self.ps]
        self.fs=[f[::-1] for f in self.fs]
@lru_cache(None)
def quads(n,m,wu,wv):
    q=np.arange(n*m).reshape(n,m)
    if wu:q=np.vstack((q,q[0]))
    if wv:q=np.column_stack((q,q[:,0]))
    return np.stack([q[:-1,:-1],q[:-1,1:],q[1:,1:],q[1:,:-1]],axis=-1).reshape(-1,4)
parts=[]
def part(name,group,style='fabric',ink=0,bone='Head'):
    o=Mesh(name,group,style,ink,bone)
    parts.append(o)
    return o
def ell(o,center,r,c,w=None,n=20,m=12,tilt=0,spin=0,pow=1):
    n=N(n,7);m=N(m,5)
    a,b=grid(m,n,False,True)
    th=b*TAU;ph=(a-.5)*(pi-.022)
    p=vec(spow(np.cos(ph)*np.sin(th),pow),spow(np.sin(ph),pow),-spow(np.cos(ph)*np.cos(th),pow))*arr(r)+arr(center)
    if tilt:p=turn(p,center[:2],(0,1),tilt)
    if spin:p=turn(p,[center[0],center[2]],(0,2),spin)
    return o.patch(p,c,w,True,caps=True,flip=True)
def ring(o,keys,c,w=None,n=40,m=32,fn=None,pow=1):
    t,b=grid(N(m,6),N(n,8),False,True)
    a=b*TAU
    k=cat(keys,t)
    v,rx,rd,dc=unpack(k[...,:4])
    xc=k[...,4] if k.shape[-1]>4 else 0
    p=vec(xc+rx*spow(np.sin(a),pow),v,dc-rd*spow(np.cos(a),pow))
    if fn is not None:p=fn(t,a,p)
    return o.patch(p,c,w,True,caps=True,flip=True)
def radii(x,t):
    if np.ndim(x)==0:return x
    x=arr(x)
    if x.shape==t.shape:return x
    return np.interp(t,seq(len(x)),x)
def tube(o,points,r,c,w=None,n=None,m=8,loop=False,guide=None,r2=None,raw=False):
    if raw:p=arr(points)
    else:
        if n is None:n=max(8,4*len(points))
        p=path(points,N(n,4),loop)
    n=len(p);m=N(m,4)
    t=seq(n,loop)
    tg=unit(np.roll(p,-1,0)-np.roll(p,1,0)) if loop else unit(np.gradient(p,axis=0))
    if guide is None:
        guide=np.eye(3)[np.argmin(np.abs(tg[0]))]
        u=np.zeros_like(p);last=guide
        for j in range(n):
            q=last-tg[j]*tg[j].dot(last)
            u[j]=last=q/max(1.e-9,float(q.dot(q))**.5)
    else:
        v=unit(np.cross(tg,guide))
        u=np.cross(v,tg)
    v=np.cross(tg,u)
    theta=seq(m,True)[None,:,None]*TAU
    ra=radii(r,t);rb=ra if r2 is None else radii(r2,t)
    rg=np.maximum(.006,np.broadcast_to(ra,(n,)))[:,None,None]
    rg2=np.maximum(.006,np.broadcast_to(rb,(n,)))[:,None,None]
    q=p[:,None]+rg*u[:,None]*np.cos(theta)+rg2*v[:,None]*np.sin(theta)
    return o.patch(q,c,w,True,wrapu=loop,caps=not loop)
def stroke(o,coords,r,c,w=None,n=None,**kw):
    return tube(o,coords,r,c,w,n=n,m=kw.pop('m',6),**kw)
def disk(o,fun,c,w=None,n=24,m=5,flip=False):
    n=N(n,8);m=N(m,2)
    u,a=grid(m,n,False,True);u=.003+u*.997;a=a*TAU
    p=fun(u*np.cos(a),u*np.sin(a))
    f=quads(m,n,False,True).tolist()
    f.append(list(range(n-1,-1,-1)))
    o.add(p,f,c,w,flip=flip)
    return p
def polygon(o,coords,c,w=None,flip=False):
    o.add(arr(coords),[list(range(len(coords)))],c,w,flip=flip)
def jewel(o,center,r,c,w=None,n=10,depth=None):
    ell(o,center,(r,r,depth if depth else r),c,w,n=n,m=7)
def hull(o,a,b,r,c,w=None,n=22,m=8):
    return tube(o,[a,b],r,c,w,n=m,m=n)
def ribbon(o,edges,c,w=None,n=20,m=8,flip=False):
    a,b=grid(N(n,4),N(m,2))
    return o.patch(edges(a,b),c,w,flip=flip)
def check():
    n=f=tri=0;mx=0
    for o in parts:
        if not o.n:continue
        mx=max(mx,o.validate());n+=o.n;f+=len(o.fs);tri+=sum(len(q)-2 for q in o.fs)
    print('geometry',len(parts),'parts',n,'verts',f,'polygons',tri,'triangles',mx,'influences',flush=True)
