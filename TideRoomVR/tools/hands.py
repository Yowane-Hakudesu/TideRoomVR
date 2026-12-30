"""Tide Room first-person hands. Run from the game project with Blender.
Metric, right-handed rest frame. In Blender +Y runs from wrist to finger, +Z is
dorsal, +X points toward the little finger of the RIGHT hand. glTF uses Y up.
The same contiguous palm cage, weights and four accessory surfaces supply
the editable .blend and the one-draw skinned hand used by OpenXR.
"""
import bpy,bmesh,math,struct,json
from mathutils import Vector,Matrix,Quaternion
from pathlib import Path
import numpy as np
from math import sin,cos,pi,sqrt
root=Path(__file__).resolve().parents[1]
art=root/'game'/'art'
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
sc.render.fps=24
def xyz(v):return np.array(v,dtype=float)
def unit(v):return xyz(v)/max(np.linalg.norm(v),1.e-8)
def tint(s):return np.array([int(s[i:i+2],16) for i in (0,2,4)])/255.
def mix(a,b,x):return a*(1-x)+b*x
skin=tint('FFE2CD')
palm=tint('FFD8C0')
tip=tint('FFC4B0')
seam=tint('D48376')
nail=tint('FFF3E3')
def weight(a,b,u):
    return {a:1} if a==b else {a:1-u,b:u}
def bridge(ra,rb,closed=True):
    assert len(ra)==len(rb)
    for i in range(len(ra) if closed else len(ra)-1):
        j=(i+1)%len(ra)
        faces.append((ra[i],ra[j],rb[j],rb[i]))
def vert(p,c=skin,w=None,mat=0):
    pts.append(xyz(p))
    colors.append(np.r_[c,mat/7.0])
    weights.append(w or {'Palm':1.})
    return len(pts)-1
def bone(id,base,tip,parent='Palm'):
    bones[id]=(xyz(base),xyz(tip),parent)
def oval(center,u,v,z,r,c,group,kind=1,n=12,t=5):
    last=None
    for j in range(0,t+1):
        beta=pi*((j+.041)/(t+.082)-.5)
        row=[]
        for i in range(n):
            a=i*2*pi/n
            p=center+u*(r[0]*cos(beta)*cos(a))+v*(r[1]*cos(beta)*sin(a))+z*(r[2]*sin(beta))
            row.append(vert(p,c,{group:1.},kind))
        if last:bridge(last,row)
        else:faces.append(row[::-1])
        last=row
    faces.append(last)
def lattice():
    # A continuous 4-way web at the MCP joints and a 12-edge thumb socket.
    # Rows are (y,half-width,centre x,dorsal height,volar depth).
    rules=[(-62,25.1,1.55,16.1,15.8),(-52,25.8,1.,15.9,15.44),
        (-40,27.2,.5,15.7,15.31),(-30,30.8,.83,15.2,16.75),
        (-16,35.,1.,14.72,16.3),(-2,37.75,.41,14.4,14.52),
        (12,39.02,.24,13.91,13.48),(21,39.76,-.2,12.44,11.77),
        (31,39.4,-.5,10.53,10.08)]
    frames=[]
    edges=[-39.9,-19.65,1.91,21.71,38.93]
    base_y=[31.6,34.0,31.6,25.7]
    ridge=[29.3,33.85,33.4,28.6,22.9]
    for j,(y,wide,x0,back,depth) in enumerate(rules):
        rings=[[],[]]
        for top in [0,1]:
            for k in range(17):
                f=k/16.; x=2.*f-1.
                n=min(3,k//4);m=k/4.-n
                knuckle=sin(pi*m)**2
                att=max(0.,(j-3.)/5.)
                q=mix(x0+wide*x,mix(edges[n],edges[n+1],m),att)
                a=y+att**2*(mix(ridge[n],ridge[n+1],m)-31.+1.58*knuckle)
                rim=sqrt(max(.01,1.-.854*abs(x)**3.1))
                arch=-(.7+3.*att)*x*x-1.92*max(0.,x)*att
                loft=math.exp(-((y+10.)/21.)**2)
                thenar=7.75*math.exp(-((x+.56)/.413)**2)*loft
                hypothenar=3.75*math.exp(-((x-.67)/.287)**2)*loft
                tissue=1.97*math.exp(-((y-15.)/6.7)**2)
                b=arch+back*rim+knuckle*(.298+1.62*att**3)
                if top:b=arch-depth*rim-thenar-hypothenar-tissue+1.59*loft-knuckle*1.12*att
                hue=mix(skin,palm,.86 if top else .17)
                hue=mix(hue,tip,(.41*att**3*knuckle+.186*abs(x)**2))
                w={'Palm':1}
                if x<-.2 and j in [2,3,4,5,6]:
                    w=weight('Palm','Thumb.01',min(.81,((1.04-abs(j-4.16)/3.)*max(0.,-x-.16))*(.97 if top else .55)))
                if j>=7:
                    p=('Index','Middle','Ring','Little')[n]+'.01'
                    w=weight('Palm',p,(.117 if j==7 else .293)*(.41+.59*knuckle))
                rings[top].append(vert((q,a,b),hue,w))
        Z=[]
        for k,side in [(0,-1),(-1,1)]:
            pos=(pts[rings[0][k]]+pts[rings[1][k]])*.5+xyz([2.42*side,.0,.0])
            Z.append(vert(pos,mix(palm,tip,.19),weights[rings[1][k]]))
        top,bottom=rings
        frames.append((top,bottom,Z))
        circ=top+[Z[1]]+bottom[::-1]+[Z[0]]
        if j==0:faces.append(circ[::-1])
        else:
            old=frames[j-1]
            bridge(old[0],top,False);bridge(old[1],bottom,False)
            bridge([old[0][-1],old[2][1],old[1][-1]],[top[-1],Z[1],bottom[-1]],False)
            if j not in [3,4,5,6]:
                bridge([old[0][0],old[2][0],old[1][0]],[top[0],Z[0],bottom[0]],False)
    top,bottom,Z=frames[-1]
    divs=[Z[0]]
    for k in [4,8,12]:
        divs.append(vert((pts[top[k]]+pts[bottom[k]])*.5+xyz([0,-3.1,-1.28]),mix(palm,seam,.282),{'Palm':1.}))
    divs.append(Z[1])
    for i,id in enumerate(['Index','Middle','Ring','Little']):
        a=i*4
        join=top[a:a+5]+[divs[i+1]]+bottom[a:a+5][::-1]+[divs[i]]
        p=xyz([(edges[i]+edges[i+1])*.5,base_y[i],(.0,.92,-.64,-3.47)[i]])
        d=unit([(-.117,-.017,.076,.204)[i],1.,(-.028,-.024,-.045,-.066)[i]])
        axes=(unit(np.cross(d,xyz([0.,0.,1.]))),d)
        digit(id,join,p,axes,[9.36,9.73,9.03,8.12][i],[(34.5,21.6,18.4),(38.8,24.6,18.7),(36.3,23.,17.7),(28.9,16.5,15.7)][i])
    cut=frames[2:7]
    join=[q[0][0] for q in cut]+[cut[-1][2][0]]+[q[1][0] for q in cut[::-1]]+[cut[0][2][0]]
    d=unit([-.768,.617,-.207])
    u=unit(np.cross(d,xyz([0.,0.,1.])))
    thumb=xyz([-25.,-20.1,-7.6])
    digit('Thumb',join,thumb,(u,d),11.81,(29.7,21.,20.5),True)

def digit(id,join,p,axes,r,L,thumb=False):
    u,d=axes;z=unit(np.cross(u,d))
    p1,p2,p3=[id+'.0'+str(i) for i in range(1,4)]
    a,b,c=L
    b+=a;c+=b
    bone(p1,p,p+d*a)
    bone(p2,p+d*a,p+d*b,p1)
    bone(p3,p+d*b,p+d*c,p2)
    table=[(6.8,1.,.927,0),(a*.56,.89,.887,0)] if not thumb else [(21.,1.083,1.03,0)]
    table+=[(a-5.34,.885,.878,.01),(a,.98,.978,.483),(a+4.3,.885,.86,.92),
            ((a+b)*.5,.802,.831,1),(b-2.83,.806,.797,1.095),(b,.822,.847,1.49),
            (b+3.,.783,.81,1.915),(c-8.,.779,.796,2),(c-3.76,.705,.678,2),(c-.842,.479,.402,2),(c,.159,.184,2)]
    last=join
    for j,(s,wr,hr,k) in enumerate(table):
        spine=p+d*s
        if thumb:spine[1]+=max(.0,s-a)*.102
        if k<=1:w=weight(p1,p2,k)
        else:w=weight(p2,p3,k-1.)
        if j==0:w=weight('Palm',p1,.87 if not thumb else .753)
        blend=.649*max(0,(s-b)/(c-b))
        row=[]
        for i in range(12):
            ang=pi*(5-i)/6.
            xx=cos(ang);zz=sin(ang)
            roll=(.86 if thumb else .0)*min(1.,s/a)
            T=u*cos(roll)+z*sin(roll);N=z*cos(roll)-u*sin(roll)
            q=spine+T*(xx*wr*r)+N*(zz*hr*r*(1 if zz>=.0 else 1.068))
            if zz<-.26 and (s==a or s==b):q+=N*1.44
            if j==0 and thumb:q=mix(pts[join[i]],q,.701)
            hue=mix(skin,tip,blend+.164*max(.0,-zz))
            if s==a or s==b:hue=mix(hue,seam,.321 if zz<-.331 else .133)
            if j==0:hue=mix(hue,palm,.42)
            row.append(vert(q,hue,w))
        bridge(last,row)
        last=row
    faces.append(last)
    # Curved nail plate with a pale free edge and a warm crescent.
    ext=p+d*(c-8.73)+N*(r*.726)
    if thumb:ext[1]+=max(.0,c-8.73-a)*.102
    forward=unit(d-N*.068)
    oval(ext,T,forward,N,(r*.532,6.41 if thumb else 5.976,1.392),mix(nail,tip,.39),p3,1,n=12,t=4)
    oval(ext+forward*4.07-N*.126,T,forward,N,(r*.395,1.475,1.033),nail,p3,1,n=9,t=3)
    oval(ext-T*(r*.184)-forward*1.36+N*1.198,T,forward,N,(.761,1.476,.34),tint('FFFAF1'),p3,1,n=6,t=3)


def wrist():
    # Rounded ribbed cuff and the compass emblem are part of the skinned draw call.
    prev=None
    for y,x,z,col,mat in [(-46,26,17,'C9E1E6',2),(-45,30.3,20.5,'E4F1EB',2),(-46.9,31.3,20.92,'B8DED8',2),(-50.7,31.4,21.4,'408282',2),
                       (-51.5,33,22.4,'23395C',2),(-53.4,33.4,23.4,'276476',2),(-55.3,32.49,22.2,'184C61',2),(-69,32.9,22.76,'1E5268',2),
                       (-71.4,34.7,23.4,'397985',2),(-72.7,34.81,23.78,'E7AD56',3),(-74.5,34.85,23.91,'FFD37A',3),(-75.3,34.4,23.4,'233456',2),(-79.5,34.37,23.5,'244461',2),
                       (-81.7,34.1,23.3,'1A354D',2),(-82.1,32.21,22.65,'113049',2),
                       (-83.5,32.79,23.5,'236075',2),(-86.5,35.25,24.95,'368991',2),
                       (-91.5,37.5,26.47,'22617A',2),(-96.1,37.6,26.3,'184867',2),
                       (-97.8,36.8,25.7,'17314C',2),(-98.,35.2,24.2,'132A40',2),
                       (-95.4,34.1,23.1,'11223C',2),(-88.4,31.01,20.9,'142744',2),
                       (-86.,28.,18.3,'172E4C',2),(-87.,25.1,16.1,'113153',2),(-84.6,17.1,11.1,'0B1F37',2),
                       (-83.2,6.5,4.7,'0A1D30',2)]:
        ring=[]
        for i in range(32):
            a=2*pi*i/32;cord=.38*cos(a*16)*float(-71.<y<-53.)+(.43*sin(9*a-.5)+1.317*cos(a*8.))*min(1.,max(0.,(-y-81.)*.117))*min(1.,max(0.,(x-22.)*.11))
            ring.append(vert((1.56+(x+cord)*cos(a),y,(z+cord)*sin(a)),tint(col)*(.947+.064*cord if y<-82 and x>25 else 1.),None,mat))
        if prev:bridge(prev,ring)
        else:faces.append(ring[::-1])
        prev=ring
    faces.append(prev)
    o=xyz([1.83,-63.36,23.99]);U,V,N=np.eye(3)
    for dz,r,z,s,m in [(0,9.,2.7,'132B51',2),(1.25,8.52,2.65,'F9BC61',3),(2.854,6.95,1.884,'297789',2)]:
        oval(o+N*dz,U,V,N,(r,r,z),tint(s),'Palm',m,16,4)
    oval(o+N*4.27,U,V,N,(1.361,5.976,1.1),tint('FFD97E'),'Palm',3,8,3)
    oval(o+N*4.27,U,V,N,(4.823,1.38,1.1),tint('FFD97E'),'Palm',3,8,3)
    oval(o+N*4.91,U,V,N,(1.52,1.52,1.36),tint('FFFAE1'),'Palm',3,8,3)

def create(suffix):
    label='Tide_'+suffix
    sign=1 if suffix=='Right' else -1
    S=xyz([sign,1,1])*.001
    mesh=bpy.data.meshes.new(label+'_Cage')
    mesh.from_pydata([p*S for p in pts],[],faces)
    mesh.update()
    bm=bmesh.new();bm.from_mesh(mesh)
    holes=sum(not e.is_manifold for e in bm.edges);print(label,'open edges',holes,flush=True)
    assert holes==0
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
    bm.to_mesh(mesh);bm.free()
    attr=mesh.color_attributes.new(name='Tint',type='FLOAT_COLOR',domain='POINT')
    attr.data.foreach_set('color',np.float32(colors).ravel())
    ob=bpy.data.objects.new(label+'_Surface',mesh)
    sc.collection.objects.link(ob)
    for f in mesh.polygons:f.use_smooth=True
    rigdata=bpy.data.armatures.new(label+'_Armature')
    rig=bpy.data.objects.new(label+'_Rig',rigdata)
    sc.collection.objects.link(rig)
    bpy.context.view_layer.objects.active=rig;rig.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    for id,(p,q,parent) in bones.items():
        b=rigdata.edit_bones.new(id)
        b.head=p*S;b.tail=q*S
        b.align_roll(Vector((0,0,1)))
        if parent:b.parent=rigdata.edit_bones[parent]
        b.use_connect=False
    bpy.ops.object.mode_set(mode='OBJECT')
    rigdata.display_type='OCTAHEDRAL'
    for id in bones:ob.vertex_groups.new(name=id)
    for i,w in enumerate(weights):
        for b,v in w.items():
            if v>.0:ob.vertex_groups[b].add([i],v,'REPLACE')
    ob.parent=rig
    sub=ob.modifiers.new('Soft fingertips','SUBSURF')
    sub.levels=1;sub.render_levels=2
    sub.quality=3
    bpy.context.view_layer.update()
    deps=bpy.context.evaluated_depsgraph_get()
    ev=ob.evaluated_get(deps);baked=ev.to_mesh()
    export(baked,sign,suffix)
    ev.to_mesh_clear()
    arm=ob.modifiers.new('Articulation','ARMATURE')
    arm.object=rig
    mat=bpy.data.materials.get('Shell pink and tide cotton')
    if not mat:
        mat=bpy.data.materials.new('Shell pink and tide cotton');mat.use_nodes=True
        tree=mat.node_tree
        rgb=tree.nodes.new('ShaderNodeVertexColor')
        rgb.layer_name='Tint'
        rgb.location=(-650,250)
        gamma=tree.nodes.new('ShaderNodeGamma')
        gamma.inputs[1].default_value=2.2;gamma.location=(-410,250)
        tree.links.new(rgb.outputs[0],gamma.inputs[0])
        tree.links.new(gamma.outputs[0],tree.nodes.get('Principled BSDF').inputs[0])
    ob.data.materials.append(mat)
    rig.location.x=.117*sign
    rig['Notes']='握把控制后三指，食指跟随扳机。拇指在摇杆与面键之间切换。姿态库在时间轴标记处。'
    rig.select_set(False)
    return rig

def export(mesh,sign,suffix):
    binary=bytearray()
    doc={'asset':{'version':'2.0','generator':'Tide Room / five finger rig'},'scenes':[{'nodes':[0,1]}],'scene':0,
         'nodes':[],'bufferViews':[],'accessors':[]}
    def put(arr,fmt=5126,kind=None,normalized=False,minmax=False):
        a=np.array(arr,dtype={5126:'<f4',5123:'<u2',5121:'<u1'}[fmt])
        v={'buffer':0,'byteOffset':len(binary),'byteLength':a.nbytes}
        ix=len(doc['bufferViews']);doc['bufferViews'].append(v)
        spec={'bufferView':ix,'count':len(a),'componentType':fmt,'type':kind or ('SCALAR' if a.ndim==1 else 'VEC'+str(a.shape[1]))}
        if minmax:spec.update(min=a.min(0).tolist(),max=a.max(0).tolist())
        if normalized:spec['normalized']=True
        doc['accessors'].append(spec)
        binary.extend(a.tobytes())
        binary.extend(bytes(-len(binary)%4))
        return ix
    def to(v,scl=.001):return np.array([v[0]*sign,v[2],-v[1]])*scl
    ibm=[];names=list(bones)
    doc['nodes'].append({'mesh':0,'skin':0,'name':'HandMesh'})
    for k,(o,_,parent) in bones.items():
        n={'name':k,'translation':to(o-(bones[parent][0] if parent else 0)).tolist()}
        children=[i+1 for i,b in enumerate(names) if bones[b][2]==k]
        if children:n['children']=children
        doc['nodes'].append(n)
        mat=np.eye(4);mat[:3,3]=-to(o);ibm.append(mat.T.ravel())
    doc['skins']=[{'joints':list(range(1,len(bones)+1)),'inverseBindMatrices':put(ibm,kind='MAT4'),'skeleton':1}]
    m=len(mesh.vertices)
    jp=np.zeros((m,4),np.uint16);wp=np.zeros((m,4))
    for v in mesh.vertices:
        for j,g in enumerate(sorted(v.groups,key=lambda x:-x.weight)[:4]):
            jp[v.index,j]=g.group;wp[v.index,j]=g.weight
    assert min(wp.sum(-1))>.91
    wp/=wp.sum(-1)[:,None]
    coord=np.array([v.co for v in mesh.vertices])[:,[0,2,1]]*[1,1,-1]
    norms=np.array([v.normal for v in mesh.vertices])[:,[0,2,1]]*[1,1,-1]
    c=np.array([p.color for p in mesh.color_attributes['Tint'].data])
    a={'POSITION':put(coord,minmax=True),'NORMAL':put(norms),'COLOR_0':put(np.c_[np.rint(np.clip(c[:,:3],0,1)*255),np.full(m,255)],5121,normalized=True),
       'TEXCOORD_0':put(np.c_[np.clip(c[:,3],0,1)*7,coord[:,2]]),'JOINTS_0':put(jp,5123),'WEIGHTS_0':put(wp)}
    mesh.calc_loop_triangles()
    tri=np.array([p.vertices[:] for p in mesh.loop_triangles],dtype=np.uint16)
    doc['meshes']=[{'name':'Hand','primitives':[{'attributes':a,'indices':put(tri.ravel(),5123)}]}]
    doc['buffers']=[{'byteLength':len(binary)}]
    s=json.dumps(doc,separators=(',',':')).encode()
    s+=bytes([32])*(-len(s)%4)
    path=art/('palm_'+suffix.lower()+'.glb')
    path.write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(s)+len(binary),len(s),b'JSON')+s+struct.pack('<I4s',len(binary),b'BIN\0')+binary)
    print(path.name,m,'vertices',len(tri),'triangles',len(bones),'bones')
pts=[];colors=[];faces=[];weights=[];bones={}
bone('Palm',(0,-48,0),(0.,24.,0),None)
lattice()
wrist()
rigs=[create("Right"),create("Left")]
sc.frame_start=1;sc.frame_end=120
for frame,text in [(1,'放松'),(25,'指向'),(49,'扳机'),(73,'握拳'),(97,'伸展'),(120,'放松')]:
    sc.timeline_markers.new(text,frame=frame)
    for rig in rigs:
        s=1 if 'Right' in rig.name else -1
        for i,n in enumerate(['Index','Middle','Ring','Little','Thumb']):
            q={1:.14+i*.031,25:.015 if i==0 else .762,49:.614 if i==0 else .18,73:1.,97:0.,120:.14+i*.031}[frame]
            for j,a in enumerate(([.59,.62,.52] if i==4 else [1.25,1.618,.945])):
                pb=rig.pose.bones[n+'.0'+str(j+1)]
                pb.rotation_mode='XYZ';pb.rotation_euler=(-a*q,.0,(-s*.53*q if i==4 and j==0 else 0.))
                pb.keyframe_insert(data_path='rotation_euler',frame=frame)
sc.frame_set(1)
sc.world=bpy.data.worlds.new('Overcast')
sc.world.color=(.69,.782,.873)
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type=='VIEW_3D':
            sp=area.spaces.active
            sp.region_3d.view_rotation=Quaternion((1,0,0,0))
            sp.region_3d.view_distance=.483;sp.clip_start=.0005;sp.region_3d.view_perspective='ORTHO'
            sp.shading.color_type='VERTEX';sp.overlay.show_overlays=False
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(root/'Blender'/'Tide_Hands.blend'),compress=True)

