"""Pierced Chantilly patches with true returns and smooth eyelet stitching."""
from geo import *
def cutwork(obj,position,color,w,nu,nv,holes,reverse=False,back_scale=.939,edge='e4d4e2'):
    """position(t,k,side) accepts arbitrary UV arrays, side ranges 0..1.
    holes are (u0,u1,v0,v1,tilt) in *grid indices* before deformation.
    Every hole has a perimeter and a lining from front to back."""
    u,v=np.meshgrid(np.arange(nu+1),np.arange(nv+1),indexing='ij')
    t=u.astype(float);k=v.astype(float)
    face=quads(nu+1,nv+1,False,False)
    rings=[]
    for lo,hi,a,b,slant in holes:
        assert lo>0 and hi<nu and a>0 and b<nv
        x=(u-.5*(lo+hi))*2./(hi-lo)
        y=(v-.5*(a+b))*2./(b-a)
        use=(abs(x)<=1.)&(abs(y)<=1.)&((abs(x)>.992)|(abs(y)>.992))
        ang=np.arctan2(y[use],x[use])
        t[use]=.5*(lo+hi)+.5*(hi-lo)*np.cos(ang)
        k[use]=.5*(a+b)+.5*(b-a)*np.sin(ang)+slant*np.cos(ang)
        q=face[:,0]
        i=u.ravel()[q];j=v.ravel()[q]
        face=face[~((i>=lo)&(i<hi)&(j>=a)&(j<b))]
        order=np.argsort(ang)
        rings.append((t[use][order]/nu,k[use][order]/nv))
    ids,remap=np.unique(face,return_inverse=True)
    face=remap.reshape(-1,4)
    t=t.ravel()[ids]/nu;k=k.ravel()[ids]/nv
    st,su=np.meshgrid(seq(nu+1),seq(nv+1),indexing='ij')
    cloth=position(st,su,0.)
    ulen=np.median(norm(np.diff(cloth,axis=0)).sum(axis=0))
    vlen=np.median(norm(np.diff(cloth,axis=1)).sum(axis=1))
    uv=np.stack([t*ulen*S*10.,1.-k*vlen*S*10.],-1)
    p=position(t,k,0.)
    q=position(t,k,1.)
    c=color(t,k)
    obj.add(p,face,c,w,uv,reverse)
    obj.add(q,face,tint(c,back_scale),w,uv,not reverse)
    # A split normal on the narrow return gives a rounded seam and a clean
    # outline even in the most economical VR topology.
    edges=set()
    for ij in face:
        for a,b in zip(ij,np.roll(ij,-1)):
            if (b,a) in edges:edges.remove((b,a))
            else:edges.add((a,b))
    ix=np.array(sorted(edges))
    ids,remap=np.unique(ix,return_inverse=True)
    i,j=remap.reshape(-1,2).T
    wall=np.stack([j,i,i+len(ids),j+len(ids)],axis=1)
    obj.add(np.vstack([p[ids],q[ids]]),wall,edge,w,np.tile(uv[ids],(2,1)),reverse)
    return rings
def stitch_hole(o,position,ring,z,r,col,w):
    a,b=ring
    pts=position(a,b,z)
    stroke(o,pts,r,col,w,raw=True,m=6,loop=True)

