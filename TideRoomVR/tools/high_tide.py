"""Build the art department scene for 潮声小筑. Run with Blender in background.
No VRMs. Transforms and object origins round-trip to the Godot scene in metres.
"""
import bpy, numpy as np, json, struct, math
from math import sin,cos,pi,sqrt,atan2,radians
from mathutils import Matrix,Vector,Euler,Quaternion
from pathlib import Path
root=Path(__file__).resolve().parents[1]
art=root/'game'/'art'
bpy.ops.wm.read_factory_settings(use_empty=True)
s=bpy.context.scene
s.name='潮声小筑 • Harbour House'
s.render.engine='CYCLES'
s.render.resolution_percentage=100
s.render.resolution_x=1920
s.render.resolution_y=1080
s.render.fps=24
s.render.image_settings.file_format='PNG'
s.cycles.samples=12
s.cycles.max_bounces=3
s.cycles.use_denoising=True
s.view_settings.view_transform='Standard'
s.frame_start=1;s.frame_end=576
s.world=bpy.data.worlds.new('海风 • 午后')
s.world.use_nodes=True
s.world.node_tree.nodes.get('Background').inputs['Color'].default_value=(.386,.724,.956,1.)
s.world.node_tree.nodes.get('Background').inputs['Strength'].default_value=1.044
s.unit_settings.system='METRIC';s.unit_settings.scale_length=1.
axis=Matrix(((1,0,0),(0,0,-1),(0,1,0)))
def convert(x,y,z):return (x,-z,y)
def rot(o,x,y,z):
    o.rotation_euler=(axis@Euler((x,y,z),'ZXY').to_matrix()@axis.transposed()).to_euler('XYZ')
def group(name,parent=None):
    c=bpy.data.collections.new(name)
    (parent if parent else s.collection).children.link(c)
    return c
geo=group('01   小屋  /  The cottage')
shell=group('立面和地板',geo)
ceiling=group('屋顶与横梁  •  俯视时可关',geo)
furn=group('家具、摆设和地毯',geo)
props=group('02   互动道具  /  Souvenirs')
fish=group('03   水族箱  /  Fishes')
bay=group('04   海湾  /  The cove')
deck=group('露台、船铃与花园',bay)
isles=group('岛屿、村镇和灯塔',bay)
ocean=group('海面、船只和鲸鱼',bay)
sky=group('云层与飞鸟',bay)
studio=group('05   机位与日光  /  Studio')
anchors=group('06   交互锚点  /  Interaction guides')
plan_text=(root/'game'/'house'/'plan.gd').read_text(encoding='utf8')
plan=json.loads(plan_text[plan_text.index('{'):])
for k,x,y,z in plan["switches"]:
    a=bpy.data.objects.new('交互点 • '+k,None)
    a.location=convert(x,y,z)
    a.empty_display_type='SPHERE';a.empty_display_size=.061
    anchors.objects.link(a)
anchors.hide_viewport=True
def lin(v):return np.where(v<.04045,v/12.92,((v+.055)/1.055)**2.4)
def hexcolor(h):return tuple(lin(np.array([int(h[a:a+2],16)/255. for a in [0,2,4]])))+(1.,)
def look(label,base,glow=.0,rough=.78,metal=.0,vertex=False):
    mat=bpy.data.materials.new(label)
    mat.use_nodes=True;mat.diffuse_color=hexcolor(base)
    t=mat.node_tree
    surf=t.nodes.get('Principled BSDF')
    surf.inputs['Roughness'].default_value=rough;surf.inputs['Metallic'].default_value=metal
    surf.inputs['Specular IOR Level'].default_value=.205
    surf.inputs['Emission Strength'].default_value=glow
    if vertex:
        col=t.nodes.new('ShaderNodeVertexColor');col.layer_name='Harbour_Palette'
        col.location=(-510,290);col.label='Tide • 彩色细节'
        t.links.new(col.outputs['Color'],surf.inputs['Base Color'])
        t.links.new(col.outputs['Color'],surf.inputs['Emission Color'])
    else:
        surf.inputs['Base Color'].default_value=mat.diffuse_color
        surf.inputs['Emission Color'].default_value=mat.diffuse_color
    return mat
interior=look('室内 • 枫木和棉麻','E4B279',.805,.797,.0,True)
outdoors=look('海湾 • 彩绘木屋','66C8BE',.356,.771,.0,True)
treasures=look('生活 • 玩具与软垫','FFB86A',.761,.642,.0,True)
surfmat=look('浅海 • 水波','61BABE',.305,.174,.18,True)
timeblue=look('钟针 • 宝蓝','303951',.747,.41,.012)
hub=look('钟轴 • 黄铜','EAB15A',.688,.282,.643)
def read(scene):
    raw=(art/(scene+'.glb')).read_bytes()
    n=struct.unpack_from('<I',raw,12)[0]
    doc=json.loads(raw[20:20+n])
    raw=memoryview(raw)[28+n:]
    def unpack(a):
        attr=doc["accessors"][a]
        v=doc['bufferViews'][attr['bufferView']]
        fmt={5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[attr['componentType']]
        arr=np.frombuffer(raw[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']],fmt).reshape(attr['count'],-1)
        return arr.astype(np.float32)/np.iinfo(arr.dtype).max if attr.get('normalized') else arr
    for n in doc['nodes']:
        if 'mesh' not in n:continue
        p=doc['meshes'][n['mesh']]['primitives'][0]
        arr={k:unpack(i) for k,i in p['attributes'].items()}
        arr['tri']=unpack(p['indices']).reshape(-1,3)
        yield n['name'],arr
def make(id,arr,mat):
    mesh=bpy.data.meshes.new(id)
    tri=arr['tri'];verts=arr['POSITION'][:,[0,2,1]]*[1,-1,1]
    mesh.vertices.add(len(verts))
    mesh.vertices.foreach_set('co',np.float32(verts).ravel())
    mesh.loops.add(tri.size)
    mesh.loops.foreach_set('vertex_index',np.int32(tri).ravel())
    mesh.polygons.add(len(tri))
    mesh.polygons.foreach_set('loop_start',np.arange(0,tri.size,3,dtype=np.int32))
    mesh.polygons.foreach_set('use_smooth',np.ones(len(tri),dtype=np.bool_))
    mesh.update(calc_edges=True)
    if 'NORMAL' in arr:
        normals=arr['NORMAL'][:,[0,2,1]]*[1,-1,1]
        mesh.normals_split_custom_set_from_vertices(normals.tolist())
    for k,title in [('TEXCOORD_0','Fabric UV'),('TEXCOORD_1','Window and lamp')]:
        if k in arr:
            uv=arr[k][tri.ravel()].copy();uv[:,1]=1.-uv[:,1]
            layer=mesh.uv_layers.new(name=title,do_init=False)
            layer.uv.foreach_set('vector',np.float32(uv).ravel())
    tint=arr['COLOR_0'].copy()
    if mat!=surfmat:
        raw=tint.copy()
        src=mesh.color_attributes.new(name='Original_sRGB',type='FLOAT_COLOR',domain='POINT')
        src.data.foreach_set('color',np.float32(raw).ravel())
        tint[:,:3]=lin(tint[:,:3])
        channel=arr['TEXCOORD_1']
        if mat==interior:
            window=channel[:,0,None]
            glow=channel[:,1,None]
            c= [.516,.472,.493]+window*[1.026,1.133,1.229]+glow*[1.462,.943,.535]
            mode=(7.96875*tint[:,3]).astype(int)
            c[mode==3]=np.array([1.69,1.47,1.15])
            c[mode>4]+=np.array([.18,.34,.46])
            tint[:,:3]*=c
        if mat==outdoors:tint[:,:3]*=.829
        tint[:,3]=1.
    att=mesh.color_attributes.new(name='Harbour_Palette',type='FLOAT_COLOR',domain='POINT')
    att.data.foreach_set('color',np.float32(tint).ravel())
    mesh.color_attributes.active_color=att
    mesh.materials.append(mat)
    return mesh
def place(id,me,c,p=(0.,0.,0.)):
    o=bpy.data.objects.new(id,me)
    o.location=convert(*p)
    o['Tide Room']=id
    c.objects.link(o)
    return o

all_geo={}
for id,arr in read('cove'):
    target=ceiling if id=='Rafters' else shell if id in ['Maple_floor','Window_north','Wall_Kitchen','Wall_Library','Entrance','Doorways'] else furn
    all_geo[id]=place(id,make(id,arr,interior),target)
for id,arr in read('coast'):
    target=deck if id in ['Deck','Sea_wall','Garden','Ship_bell'] else ocean if id in ['Rowboat','Saffron','Deep_blue'] else sky if id in ['Wingbeats','Windblown_clouds'] else isles
    all_geo[id]=place(id,make(id,arr,outdoors),target)
toys={id:make(id,arr,treasures) for id,arr in read('toys') if 'glove' not in id and not id.startswith(('left_','right_'))}
for i,(id,x,y,z,yaw) in enumerate(plan['props']):
    o=place('%02d  '%(i+1)+id,toys[id],props,(x,y,z))
    o.rotation_euler.z=radians(yaw)
for i in range(11):
    id='fish'+str(i%5)
    o=place('小鱼 %02d'%i,toys[id],fish)
    o.scale=Vector((1.,)*3)*(.552+.518*((i*.39)%1.))
    for frame in range(1,578,8):
        t=(frame-1)/24*(.514+.023*i)+i*3.48
        o.location=convert(-6.399+.094*cos(t*2.+.7*i),1.268+.053*i+.119*cos(t*1.5+1.2*i),2.926+sin(t)*(1.4-.026*i))
        rot(o,.24*sin(t*4.),atan2(-cos(t),.105*sin(t*2.))+.108*sin(t*12.),.108*cos(4.*t))
        o.keyframe_insert(data_path='location',frame=frame)
        o.keyframe_insert(data_path='rotation_euler',frame=frame)
def newcube(id,p,d,mat,c):
    bpy.ops.mesh.primitive_cube_add(location=convert(*p))
    a=bpy.context.object
    for col in list(a.users_collection):col.objects.unlink(a)
    c.objects.link(a)
    a.name=id
    a.dimensions=(d[0],d[2],d[1])
    a.data.materials.append(mat)
    return a
switch={k:(x,y,z) for k,x,y,z in plan['switches']}
x,y,z=switch['clock']
for j in range(2):
    length=.273-.094*j
    a=newcube('Minute hand' if not j else 'Hour hand',(x,y+.426*length,z+.012+.016*j),(.017+j*.009,length,.011),timeblue,furn)
    cursor=place('钟轴',None,furn,(x,y,z))
    cursor.empty_display_size=.051
    a.parent=cursor;a.location-=cursor.location
    for frame in [1,577]:
        hr=10.17+(frame-1)/4121.
        cursor.rotation_euler[1]=(hr/12. if j else hr)*2.*pi
        cursor.keyframe_insert(data_path='rotation_euler',frame=frame)
newcube('Brass pin',(x,y,z+.043),(.05,.05,.035),hub,furn)
def swell(x,z,t):
    return .039*np.sin(.861*x+.742*z+1.41*t)+.027*np.cos(1.6*z-.273*x-.88*t)+.013*np.sin(3.37*x+2.43*z+2.66*t)
# A regular wave mesh and editable shape cycle. Includes a separate water colour attribute.
n=264;m=192
X,Z=np.meshgrid(np.linspace(-67.,67.,n),np.linspace(-104.,-3.91,m))
X=X.ravel();Z=Z.ravel()
Q=np.arange(m*n).reshape(m,n)[:-1,:-1].ravel()
tri=np.vstack((np.c_[Q,Q+n,Q+1],np.c_[Q+n,Q+n+1,Q+1]))
shore=np.exp(-((Z+8.)*.067)**2)
N=len(X)
coords=np.c_[X,np.full(N,-1.016),Z]
near=lin(np.array([64.,188.,192.])/255.)
deep=lin(np.array([50.,118.,191.])/255.)
palette=(near-deep)*shore[:,None]+deep
palette*=1.+.075*np.sin((.22*X+.53*Z)[:,None])
water=place('Tidal water • 可调浪高',make('Tide',dict(tri=tri,POSITION=coords,COLOR_0=np.c_[palette,np.ones(N)]),surfmat),ocean)
water.shape_key_add(name='Calm')
for j in range(4):
    key=water.shape_key_add(name='Wave '+str(j+1))
    key.data.foreach_set('co',np.float32(np.c_[X,-Z,-1.016+swell(X,Z,j*1.055)]).ravel())
    for f in range(0,27):
        key.value=float(f%4==j)
        key.keyframe_insert(data_path='value',frame=1+24*f)
def kf(o,t):
    o.keyframe_insert(data_path='location',frame=t)
    o.keyframe_insert(data_path='rotation_euler',frame=t)
for f in range(1,578,6):
    t=(f-1)/24+2.894
    for boat,x,z,r in [('Saffron',8.2*sin(t*.061-.382),-14.541+1.887*cos(t*.061-.382),atan2(1.887*sin(t*.061-.382),8.2*cos(t*.061-.382))),('Rowboat',3.872+.19*sin(.418*t),-18.753+.164*cos(.31*t),1.232+.135*cos(.47*t))]:
        o=all_geo[boat]
        o.location=convert(x,-1.016+swell(x,z,t),z)
        rot(o,.045*cos(t*1.388),r,.039*sin(1.919*t))
        kf(o,f)
    o=all_geo['Ship_bell']
    o.location=convert(-2.087,1.547,-8.716)
    o.rotation_euler.x=.039*cos(t*2.)+.36*sin(13.66*(t-8.))*math.exp(-1.55*max(.0,t-8.))*(t>=8.)
    kf(o,f)
    o=all_geo['Tide_sails']
    o.location=convert(-12.38+.92*sin(pi*.1),4.032,-32.28+.92*cos(pi*.1))
    o.rotation_euler.z=.1*pi;o.rotation_euler.y=t*.364+.631
    kf(o,f)
    o=all_geo['Wingbeats']
    a=.138*t-.521
    o.location=convert(16.738*sin(a),4.444+.539*sin(.792*t)+.716*cos(t*.376),-21.216+6.972*cos(a))
    rot(o,.193*cos(a),atan2(6.972*sin(a),16.738*cos(a)),.128*cos(t*.729))
    kf(o,f)
    whale=all_geo['Deep_blue']
    u=min((t+1.04)/8.9,1.)
    whale.location=convert(-7.264+8.09*u,-1.016-2.568+2.784*sin(pi*u),-19.994+2.115*u)
    rot(whale,-.286*sin(pi*u),-.207,.592*cos(pi*u))
    kf(whale,f)
    clouds=all_geo['Windblown_clouds']
    clouds.rotation_euler.z=.047*sin(.017*t)+.0021*t
    kf(clouds,f)


def cam(name,point,target,focal,frame=0):
    data=bpy.data.cameras.new(name)
    data.lens=focal;data.clip_start=.024;data.clip_end=239.
    o=place(name,data,studio,point)
    o.rotation_euler=(Vector(convert(*target))-o.location).to_track_quat('-Z','Y').to_euler()
    if frame:
        marker=s.timeline_markers.new(name,frame=frame);marker.camera=o
    return o
main=cam('01   小屋  •  Morning',(.68,1.41,2.914),(-.11,1.29,-3.77),21.,1)
cam('02   船铃  •  Sea glass',(-.48,1.41,-7.118),(-1.,1.37,-23.),24.,145)
cam('03   面包房  •  Kitchen',(-2.468,1.14,-.176),(-5.745,1.228,-3.247),20.,289)
cam('04   夜读  •  Corner',(2.89,1.242,-.38),(5.32,1.28,-3.44),19.,433)
cam('05   全景  •  Plan',(2.38,9.44,5.114),(.0,.4,-.4),21.)
s.camera=main
light=bpy.data.lights.new('海风 • Sun','SUN')
light.energy=1.27;light.angle=radians(16);light.color=(1.,.913,.831)
d=place('晴日 • Sun',light,studio,(-2.,11.,-9.))
d.rotation_euler=Vector((.38,-.39,-.73)).to_track_quat('-Z','Y').to_euler()
for j,(x,y,z,p,br) in enumerate(plan['lamps']):
    power=bpy.data.lights.new('暖光 %02d'%j,'POINT')
    power.energy=4.8*br;power.shadow_soft_size=.136
    power.color=(1.,.476,.158)
    obj=place('灯 • %02d'%j,power,studio,(x,y-.146,z))
    obj['radius']=p
s.frame_set(1)
s['Readme']='相机标记切换至客厅、露台、厨房和书角。俯视时隐藏「屋顶与横梁」。游戏以米为单位，Godot 中的实际海水、天气与照明由着色器驱动。'
info=bpy.data.texts.new('使用说明')
info.write("""潮声小筑  ·  场景编辑稿
时间轴第 1、145、289、433 帧分别查看客厅、露台、厨房和书角。
移动或替换道具时保留原点。交互锚点在第六组，默认隐藏。坐标为米。
用于渲染的顶点颜色在 Harbour_Palette，原始游戏色彩和类别在 Original_sRGB。
屋顶与横梁可单独关闭。船、鱼群、风车、云层和水面有演示动画。
游戏的天气、照明、反射、碰撞和交互由 Godot 执行。这个文件不包含住客。
""")
bpy.ops.object.select_all(action='DESELECT')
for scr in bpy.data.screens:
    for area in scr.areas:
        if area.type=='VIEW_3D':
            sp=area.spaces.active
            sp.shading.color_type='VERTEX';sp.shading.light='FLAT'
            sp.overlay.show_overlays=False
            sp.region_3d.view_perspective='CAMERA'
            sp.clip_start=.013;sp.clip_end=247.
            sp.region_3d.view_camera_zoom=12.32
bpy.context.preferences.filepaths.save_version=0
print('COVE objects',len(s.objects),'meshes',len(bpy.data.meshes),'tris',sum(len(o.data.polygons) for o in s.objects if o.type=='MESH'),flush=True)
bpy.ops.wm.save_as_mainfile(filepath=str(root/'Blender'/'Tide_House.blend'),compress=True)

