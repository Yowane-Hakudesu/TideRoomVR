"""Compact glTF 2 character. Merges the costume and hair by skin, bakes the FK curves,
retains all facial targets and stores a silhouette width attribute for toon renderers."""
import os,sys,struct,json,time
ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(ROOT)
sys.path.insert(0,os.path.join(ROOT,'source'))
from animate import *
from collections import OrderedDict
from pathlib import Path
def arrayof(data,key,count=3,dtype='f'):
    a=np.empty((len(data),count),dtype=dtype)
    data.foreach_get(key,a.ravel())
    return a
def yz(p):return p[...,[0,2,1]]*np.array([1.,1.,-1.])
def qgl(q):return [q.x,q.z,-q.y,q.w]
def xyz(p):return [p.x,p.z,-p.y]
def clean(arr):
    return [0. if abs(n)<1.e-8 else float(n) for n in arr]
class G:
    def __init__(self):
        self.buf=bytearray()
        self.gl={
         'asset':{'version':'2.0','generator':'Mio / Blender 5.3 • character edition'},
         'scene':0,'scenes':[{'name':'Mio','nodes':[]}],'nodes':[],'meshes':[],'skins':[],
         'extensionsUsed':['KHR_materials_unlit'],'materials':[],'accessors':[],'bufferViews':[],'animations':[],
         'extras':{'unit':'m','up':'+Y','forward':'+Z','character':'鲸汐 / Mio','fps':24,
          'customAttributes':{'_INK':'outline width in metres, extrude along normalized vertex normal'},
          'expressions':{k:c for k,c,_ in PRESETS}}
        }
    def add(self,key,v):
        ix=len(self.gl[key]);self.gl[key].append(v);return ix
    def view(self,ar,target=None):
        while len(self.buf)%4:self.buf.append(0)
        raw=ar.tobytes()
        v={'buffer':0,'byteOffset':len(self.buf),'byteLength':len(raw)}
        if target:v['target']=target
        self.buf.extend(raw)
        return self.add('bufferViews',v)
    def attr(self,ar,fmt='f',bounds=False,kind=None,norm=False,target=None,name='',sparse=False):
        ar=np.asarray(ar,dtype=np.dtype(fmt).newbyteorder('<'))
        if ar.ndim==1:ar=ar.reshape((-1,1))
        if kind is None:kind={1:'SCALAR',2:'VEC2',3:'VEC3',4:'VEC4',16:'MAT4'}[ar.shape[1]]
        typ={'f':5126,'B':5121,'H':5123,'I':5125}[fmt]
        v={'componentType':typ,'count':len(ar),'type':kind}
        if name:v['name']=name
        if bounds:v.update({'min':ar.min(0).tolist(),'max':ar.max(0).tolist()})
        if norm:v['normalized']=True
        if sparse:
            idx=np.nonzero((abs(ar)>0).any(axis=-1))[0]
            if len(idx):
                v['sparse']={'count':len(idx),'indices':{'bufferView':self.view(idx.astype('<u2')),'componentType':5123},'values':{'bufferView':self.view(ar[idx])}}
        else:v['bufferView']=self.view(ar,target)
        return self.add('accessors',v)
    def save(self,path):
        self.gl['buffers']=[{'byteLength':len(self.buf)}]
        doc=json.dumps(self.gl,ensure_ascii=False,separators=(',',':')).encode('utf8')
        doc+=b' '*((-len(doc))%4)
        self.buf.extend(bytes((-len(self.buf))%4))
        with open(path,'wb') as f:
            f.write(struct.pack('<4sII',b'glTF',2,len(doc)+len(self.buf)+28))
            f.write(struct.pack('<I4s',len(doc),b'JSON'));f.write(doc)
            f.write(struct.pack('<I4s',len(self.buf),b'BIN\x00'));f.write(self.buf)
def skeleton(g,rig):
    names=[k for k,sp in specs.items() if sp[3]!=2 and k!='Face']
    bmap={n:i for i,n in enumerate(names)}
    ibm=[]
    H=Matrix(((1,0,0,0),(0,0,1,0),(0,-1,0,0),(0,0,0,1)))
    for n in names:
        b=rig.data.bones[n]
        W=b.matrix_local
        M=(b.parent.matrix_local.inverted()@W) if b.parent else W
        ibm.append(list(np.array((H@W@H.transposed()).inverted()).T.ravel()))
        ob={'name':n,'translation':clean(xyz(M.translation)),'rotation':clean(qgl(M.to_quaternion()))}
        if b.children:
            ch=[bmap[v.name] for v in b.children if v.name in bmap]
            if ch:ob['children']=ch
        g.add('nodes',ob)
    g.gl['scenes'][0]['nodes'].append(bmap['Root'])
    g.add('skins',{'inverseBindMatrices':g.attr(ibm,kind='MAT4'),'joints':list(range(len(names))),'skeleton':bmap['Root'],'name':'Mio_Rig'})
    return bmap
def ribbon_frame(pts,normal,uv,tris):
    # Averaged across-section direction, stable at folds and UV wraps. The
    # strand tangent in the game is the bitangent of this local frame.
    i,j,k=tris.T
    u=uv[j]-uv[i];v=uv[k]-uv[i]
    for delta in (u,v):
        x=delta[:,0]
        x[abs(x)>.75]-=np.sign(x[abs(x)>.75])
    x=pts[j]-pts[i];y=pts[k]-pts[i]
    cross=u[:,0]*v[:,1]-u[:,1]*v[:,0]
    t=unit((x*v[:,1:2]-y*u[:,1:2])*np.sign(cross)[:,None])
    accum=np.zeros_like(pts)
    for indices in (i,j,k):np.add.at(accum,indices,t)
    tangent=accum-normal*(normal*accum).sum(-1)[:,None]
    bad=norm(tangent)<1.e-5
    defaults=np.cross(normal,np.where((abs(normal[:,0])>.91)[:,None],[0.,1.,0.],[1.,0.,0.]))
    tangent[bad]=defaults[bad]
    return np.c_[unit(tangent),np.ones(len(pts))]

def mesh(g,rig,bmap,face):
    attrs=defaultdict(list)
    tris=[];n=0;meta=[];keys=[];surfaces=[]
    for ob in sorted(rig.children,key=lambda ob:ob.name):
        if ob.type!='MESH' or bool(ob.data.shape_keys)!=bool(face):continue
        if face and face!='All' and ob.get('Layer','Affect')!=face:continue
        me=ob.data;me.calc_loop_triangles()
        pts=yz(arrayof(me.vertices,'co'))
        normal=yz(arrayof(me.vertices,'normal'))
        normal[norm(normal)<.01]=[0,0,1]
        normal=unit(normal)
        col=arrayof(me.color_attributes['Color'].data,'color',4)
        uv=np.zeros((len(pts),2),dtype='f')
        uv[arrayof(me.loops,'vertex_index',1,'i').ravel()]=arrayof(me.uv_layers.active.data,'uv',2)
        uv[:,1]=1-uv[:,1]
        ix=arrayof(me.loop_triangles,'vertices',3,'i')
        if not face:
            # Keep saturated hand-painted washes in unlit runtimes.
            s=me.materials[0].name
            ramp=(normal@unit(arr([-.41,.715,.69])))
            if 'Peach' in s:fac=.95+.071*ramp
            elif 'Liner' in s or 'Cel' in s:fac=np.ones(len(pts))
            elif 'Chantilly' in s:fac=.955+.087*ramp
            elif 'Gilt' in s:fac=.99+.32*ramp
            else:fac=.92+.178*ramp+ .045*np.abs(normal[:,0])
            col[:,:3]*=fac[:,None]
        col=clip(col)
        C=np.zeros((len(pts),4),dtype=np.uint8)
        W=np.zeros((len(pts),4),dtype=np.float32)
        groupmap={v.index:bmap[v.name] for v in ob.vertex_groups}
        for j,v in enumerate(me.vertices):
            for k,l in enumerate(v.groups):
                C[j,k]=groupmap[l.group];W[j,k]=l.weight
        assert np.min(W.sum(-1))>.999
        order=np.argsort(-W,axis=1)
        C=np.take_along_axis(C,order,axis=1)
        W=np.take_along_axis(W,order,axis=1)
        W/=W.sum(1)[:,None]
        ink=np.full(len(pts),ob.get('Contour_m',0.),dtype=np.float32)
        if ob.name.startswith(('66 •','67 •')):
            x,y,d=unpack(pts/S)
            v=.47591*(np.abs(x)-143)+.87949*(219.-y)
            ink*=smooth(-7.,5.,v) if ob.name.startswith('66') else smooth(17.9,24.7,v)
        for k,ar in [('POSITION',pts),('NORMAL',normal),('TEXCOORD_0',uv),('COLOR_0',col),('JOINTS_0',C),('WEIGHTS_0',W),('_INK',ink)]:attrs[k].append(ar)
        if not face:attrs['TANGENT'].append(ribbon_frame(pts,normal,uv,ix))
        tris.append(ix+n)
        meta.append([ob.name,n,len(pts)])
        n+=len(pts)
        surfaces.append(ob.get('Surface','fabric'))
        if face:keys.append((me.shape_keys.key_blocks,len(pts)))
    nm={'Speech':'Mio_Speech','Lids':'Mio_Lids'}.get(face,'Mio_Face' if face else 'Mio_Body')
    A={k:np.concatenate(v,axis=0) for k,v in attrs.items()}
    # 16-bit linear vertex colors prevent banding in the deep navy gradients.
    codes={}
    for k in A:
        if k=='COLOR_0':i=g.attr(np.rint(A[k]*65535),'H',norm=True,target=34962)
        elif k=='JOINTS_0':i=g.attr(A[k],'B',target=34962)
        else:i=g.attr(A[k],bounds=k=='POSITION',target=34962)
        codes[k]=i
    tr=np.concatenate(tris).ravel()
    mat={'name':'Mio • '+('Expressions' if face else 'Painted silks'),
         'pbrMetallicRoughness':{'metallicFactor':0.,'roughnessFactor':.74},
         'doubleSided':True,'extensions':{'KHR_materials_unlit':{}}}
    mid=g.add('materials',mat)
    prim={'attributes':codes,'indices':g.attr(tr,'H' if n<65536 else 'I',target=34963),'material':mid,'mode':4}
    me={'primitives':[prim],'name':nm,'extras':{'regions':meta,'surfaces':surfaces}}
    if face:
        from expressions import BULK
        targets=[];morph=[]
        for name,cn,kw in PRESETS:
            delta=np.zeros_like(A['POSITION'])
            normals=np.zeros_like(delta)
            s=0
            for group,count in keys:
                k=group.get(name)
                if k:
                    pts=yz(arrayof(k.data,'co'))
                    delta[s:s+count]=pts-A['POSITION'][s:s+count]
                    pose_n=yz(np.array(k.normals_vertex_get()).reshape(-1,3))
                    enabled=norm(pose_n)>.04
                    normals[s:s+count][enabled]=unit(pose_n[enabled])-A['NORMAL'][s:s+count][enabled]
                if face=='All' and name in BULK and group.get('Puff'):
                    pad=group.get('Puff')
                    delta[s:s+count]+=BULK[name]*(yz(arrayof(pad.data,'co'))-A['POSITION'][s:s+count])
                s+=count
            delta[abs(delta)<1.e-8]=0.
            normals[abs(normals)<.00018]=0.
            morph.append(name)
            result={'POSITION':g.attr(delta,bounds=True,sparse=True,name=name)}
            if np.any(normals):result['NORMAL']=g.attr(normals,sparse=True,name=name+' • normals')
            targets.append(result)
        assert morph==[n for n,c,kw in PRESETS]
        me['weights']=[0.]*len(morph)
        me['extras']['targetNames']=morph
        prim['targets']=targets
    mi=g.add('meshes',me)
    ni=g.add('nodes',{'mesh':mi,'skin':0,'name':nm})
    g.gl['scenes'][0]['nodes'].append(ni)
    print(nm,n,'vertices',len(tr)//3,'triangles',np.sum(A['_INK']>0),'ink',flush=True)
    return ni
def clips(g,rig,face,bmap):
    bases={b.name:b.matrix_local.to_quaternion() for b in rig.data.bones}
    for j,(nm,cn,dur,loop) in enumerate(FILMS):
        seqdata=strip(nm,dur)
        keys=np.array([i-1 for i,p in seqdata],dtype=np.float32)/24.
        anim={'name':nm,'channels':[],'samplers':[],'extras':{'label':cn,'fps':24,'loop':loop,'frames':dur}}
        def channel(i,path,data,default):
            values=np.asarray(data,dtype=np.float32)
            d=abs(np.diff(values,axis=0)).max(axis=1)>2.e-6
            # Include a rest track for stationary joints so a clip switch clears prior gestures.
            mask=np.r_[True,d]|np.r_[d,True]
            ts=keys[mask]
            array=values[mask]
            if path=='weights':array=array.ravel()
            ti=g.attr(ts,bounds=True)
            oi=g.attr(array)
            si=len(anim['samplers'])
            anim['samplers'].append({'input':ti,'output':oi,'interpolation':'LINEAR'})
            anim['channels'].append({'sampler':si,'target':{'node':i,'path':path}})
        for n,i in bmap.items():
            par=specs[n][2]
            qpar=bases[par].inverted() if par else I
            rest=bases[n]
            if n in bmap:
                quats=[]
                for f,p in seqdata:
                    q=(qpar@p.r.get(n,I)@rest).normalized()
                    q=qgl(q)
                    if quats and np.dot(q,quats[-1])<0:q=[-k for k in q]
                    quats.append(q)
                channel(i,'rotation',quats,qgl(qpar@rest))
            if n in ('Root','Hips'):
                tr=np.asarray(g.gl['nodes'][i]['translation'])
                channel(i,'translation',[tr+xyz(qpar@p.l.get(n,Vector((0.,0.,0.)))) for f,p in seqdata],tr)
        w=np.array([[p.f.get(k,0.) for k,c,kw in PRESETS] for f,p in seqdata])
        channel(face,'weights',w,0)
        g.add('animations',anim)
        print('CLIP',nm,dur,len(anim['channels']))
def main():
    make_specs()
    rig=next(ob for ob in D.objects if ob.type=='ARMATURE')
    g=G()
    bmap=skeleton(g,rig)
    base=mesh(g,rig,bmap,False)
    runtime=os.getenv('MIO_RUNTIME')=='1'
    face=mesh(g,rig,bmap,'Affect' if runtime else 'All')
    if runtime:
        mesh(g,rig,bmap,'Lids')
        mesh(g,rig,bmap,'Speech')
    from expressions import flush,BULK
    g.gl['extras']['cheekVolume']=BULK
    g.gl['extras']['facialTints']={n:flush(n,kw) for n,cn,kw in PRESETS}
    clips(g,rig,face,bmap)
    out=Path(ROOT)/('work/Runtime.glb' if runtime else 'game/Mio.glb')
    g.save(out)
    print('EXPORTED',out.stat().st_size,len(bmap),'bones',len(g.gl['animations']),'clips')
if __name__=='__main__':main()

