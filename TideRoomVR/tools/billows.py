"""Small closed, soft silhouettes from a sampled volume. No render-time ray marching."""
import numpy as np
from cove_geo import *
from itertools import product

def net(field,minimum,cell):
 # One feature point per mixed cell; bridge neighbours around each sign flip.
 shape=np.array(field.shape)-1
 mixed=np.zeros(shape,np.uint8)
 corners=list(product([0,1], repeat=3))
 for c in corners:
  mixed+=field[tuple(slice(i,i+n) for i,n in zip(c,shape))]<.0
 ijk=np.stack(np.where((mixed>0)&(mixed<8)),-1)
 index=np.full(shape,-1,np.int32)
 index[tuple(ijk.T)]=np.arange(len(ijk))
 avg=np.zeros_like(ijk,F);weight=np.zeros((len(ijk),1),F)
 quads=[]
 for k in range(3):
  u,vv=np.eye(3,dtype=np.int32)[[(k+1)%3,(k+2)%3]]
  d=np.eye(3,dtype=np.int32)[k]
  for off in [u*0,u,u+vv,vv]:
   a=ijk+off
   lo=field[tuple(a.T)];hi=field[tuple((a+d).T)]
   cross=(lo<0)!=(hi<0)
   t=lo[cross]/(lo[cross]-hi[cross])
   avg[cross]+=off+t[:,None]*d
   weight[cross]+=1
   if not np.any(off):
    p=a[cross]
    q=np.stack([p,p-u,p-u-vv,p-vv],1)
    f=index[tuple(np.moveaxis(q,-1,0))]
    f[lo[cross]>0]=f[lo[cross]>0,::-1]
    quads.append(f)
 idx=np.concatenate(quads)
 assert idx.min()>=0
 faces=idx[:,[0,1,2,2,3,0]].reshape(-1,3)
 q=ijk+avg/weight
 from scipy.ndimage import map_coordinates
 grad=np.stack(np.gradient(field,*cell),-1)
 normal=np.stack([map_coordinates(grad[...,j],q.T,order=1,mode='nearest') for j in range(3)],-1)
 return q*cell+minimum,faces,unit(normal)
def shape(which):
 r=np.random.default_rng(17093+which)
 big=which%5!=3
 axes=(np.linspace(-10.5,10.5,40 if big else 32),np.linspace(-1.86,8.14,21 if big else 17),np.linspace(-4.8,4.8,17 if big else 14))
 x,y,z=np.meshgrid(*axes,indexing='ij')
 d=np.full_like(x,84.)
 def puff(cx,cy,cz,rx,ry,rz,k=.42):
  nonlocal d
  h=(np.sqrt(((x-cx)/rx)**2+((y-cy)/ry)**2+((z-cz)/rz)**2)-1.)*min(rx,ry,rz)
  d=np.minimum(d,h)-np.maximum(k-np.abs(h-d),0.)**2/(4*k)
 puff(.0,.529,0,7.613,1.039,2.36)
 tallest=r.uniform(-4.37,3.3)
 for a in range(9):
  u=(a-4)*1.762
  f=1.-abs(u)/8.
  h=.376+r.uniform(.614,1.478)*(.73*f+1.57*np.exp(-.097*(u-tallest)**2))*(1. if big else .681)
  rad=r.uniform(1.33,1.97)+f*.742
  puff(u,h*.793,r.uniform(-.6,.6),rad,h,rad*.962,r.uniform(.305,.682))
  for side in [-1.,1.]:
   g=r.uniform(.714,1.131)
   puff(u+.504,g*.546,side*rad*.931,1.231*g,g,g,.29)
 # Cumulus bases flatten into a common condensation layer.
 d=np.maximum(d,-.364-y+.105*np.cos(1.719*x+which))
 d+=.062*np.sin(x*3.156+z*2.17)*np.cos(3.23*y)
 for a in range(3):
  d.swapaxes(a,0)[0]=2.
  d.swapaxes(a,0)[-1]=2.
 coord,idx,normal=net(d,v([a[0] for a in axes]),v([a[1]-a[0] for a in axes]))
 tint=np.clip(.879+.015*coord[:,1]+.014*np.cos(coord[:,0]*3.71),0.,1.)
 return coord,idx,normal,tint
def banks():
 rnd=np.random.default_rng(93063)
 cells=[shape(i) for i in range(11)]
 for j in range(20):
  a=j*2*pi/20.+.041
  d=rnd.uniform(48,69)
  h=rnd.uniform(10.,22.31)
  size=rnd.uniform(.789,1.236)
  if j==0:h=19.924;d=53.1;a+=.077;size=1.182
  if j==19:h=16.952;d=58.;a-=.176
  if j in (1,2,18):
   h=10.95+(j%2)*.789
  with group((d*sin(a),h,-d*cos(a)),-math.degrees(a),(size,size*rnd.uniform(.741,1.083),size)):
   coord,idx,normal,pigment=cells[j%11]
   emit(coord,idx,pigment[:,None]*rgb('FFFAEF'),normal,pattern=5)
 for j in range(19):
  a=j*2.*pi/19.+.119
  d=rnd.uniform(55.,66.)
  h=rnd.uniform(7.,12.)
  if j in (0,18):continue
  with group((d*sin(a),h,-d*cos(a)),-math.degrees(a),(.777,.392,.714)):
   coord,idx,normal,pigment=cells[3 if j%2 else 8]
   emit(coord,idx,pigment[:,None]*rgb('FFFAEF'),normal,pattern=5)
