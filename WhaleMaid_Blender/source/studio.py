"""Blender scene builder. All model data is internal to the .blend."""
import bpy,os,sys,math,time
from mathutils import Vector,Matrix,Euler,Quaternion
from geo import *
D=bpy.data; C=bpy.context
MATS={}
COLS={}
objmap={}
def init():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    global sc
    sc=C.scene
    sc.name='MIO  •  鲸汐'
    sc.render.fps=24
    sc.unit_settings.system='METRIC'
    sc.render.engine='CYCLES'
    sc.cycles.samples=12
    sc.cycles.max_bounces=3
    sc.cycles.diffuse_bounces=1
    sc.cycles.glossy_bounces=2
    sc.cycles.transparent_max_bounces=10
    sc.cycles.use_denoising=True
    sc.render.image_settings.file_format='PNG'
    sc.render.image_settings.color_mode='RGBA'
    sc.render.resolution_percentage=100
    sc.render.resolution_x=1280;sc.render.resolution_y=1440
    sc.view_settings.view_transform='Standard'
    sc.view_settings.look='None'
    sc.view_settings.exposure=0.
    sc.render.film_transparent=True
    sc.world=D.worlds.new('Pearl • 柔光')
    sc.world.use_nodes=True
    w=sc.world.node_tree.nodes.get('Background')
    w.inputs['Color'].default_value=(.76,.83,1,1)
    w.inputs['Strength'].default_value=.64
    sc.render.filepath='//preview/Mio_'
    sc.render.use_persistent_data=False
    sc.eevee.taa_render_samples=16
    bpy.context.preferences.filepaths.save_version=0
def gpu():
    if os.environ.get("WM_CPU"):return
    try:
        p=C.preferences.addons['cycles'].preferences
        p.compute_device_type='OPTIX'
        p.get_devices()
        used=False
        for d in p.devices:
            d.use=d.type=='OPTIX'
            if d.use:used=True
        if used:C.scene.cycles.device='GPU'
    except Exception as e:print('GPU',e)
def collection(name,parent=None):
    if name not in COLS:
        c=D.collections.new(name)
        (parent or sc.collection).children.link(c)
        COLS[name]=c
    return COLS[name]
def shnode(nodes,kind,x,y=0,title=''):
    nd=nodes.new('ShaderNode'+kind);nd.location=(x,y)
    if title:nd.label=title
    return nd
def yarn_height(style):
    # One 10 cm repeat. The packed height tile is computed from crossing
    # warp and weft threads. It contains no input photo or external path.
    name='Mio / '+dict(fabric='Herringbone',lace='Braid',satin='Satin')[style]
    existing=D.images.get(name)
    if existing:return existing
    N=512
    im=D.images.new(name,width=N,height=N,alpha=False,float_buffer=False)
    im.colorspace_settings.name='Non-Color'
    x,y=grid(N,N,True,True)
    n=dict(fabric=40,lace=56,satin=64)[style]
    u=x*TAU*n;v=y*TAU*n
    under=np.cos((u-v)*.5+.34*np.sin((u+v)*.5))
    if style=='satin':
        h=np.cos(u+.18*np.sin(v))*.34+.072*np.sin(v-.11*np.cos(u))
    else:
        h=.195*np.cos(u+.64*np.cos(v))+.176*np.sin(v-.52*np.cos(u))+.064*under
        if style=='fabric':h+=.075*np.cos((u-v)*.25)
        else:h+=.049*np.cos((u+v)*.5)
    t=clip(.514+h)
    pix=np.stack([t,t,t,np.ones_like(t)],axis=-1)
    im.pixels.foreach_set(pix.astype('f').ravel())
    im.update()
    im.pack()
    return im

def material(style):
    if style in MATS:return MATS[style]
    names={'hair':'Sapphire  •  海蓝长发','skin':'Peach  •  肌肤','fabric':'Twill  •  藏青织物','satin':'Satin  •  缎带','lace':'Chantilly  •  蕾丝','luster':'Sea glass  •  流光','fiber':'Ribbon fibers  •  丝线','paint':'Cel  •  图案','eye':'Iris  •  琉璃虹膜','cheeks':'Shell  •  颊色与眼睑','gloss':'Glimmer  •  瞳光','liner3d':'Velour  •  睫毛眉弓','velvet':'Rose  •  重睑线','lip':'Peony  •  唇舌','mouth':'Garnet  •  口腔','ivory':'Ivory  •  珍珠齿','water':'Dew  •  泪滴','flush':'Petal  •  颊色','gem':'Cabochon  •  蓝宝石','gold':'Gilt  •  鎏金','ink':'Ink  •  绀色勾线','fin':'Opal  •  珍珠鳍光','thread':'Silk  •  刺绣','line':'Liner  •  细描'}
    mat=D.materials.new('Mio / '+names[style])
    MATS[style]=mat
    mat.use_nodes=True
    nt=mat.node_tree;nd=nt.nodes;nd.clear();L=nt.links.new
    def node(k,x,y=0,t=''):return shnode(nd,k,x,y,t)
    out=node('OutputMaterial',1000,120)
    def vecop(typ,x,y,a,b):
        m=node('VectorMath',x,y);m.operation=typ;L(a,m.inputs[0])
        if hasattr(b,'node'):L(b,m.inputs[1])
        else:m.inputs[1].default_value=b
        return m.outputs[1 if typ=='DOT_PRODUCT' else 0]
    def ramp(a,x,y,stops):
        m=node('ValToRGB',x,y);L(a,m.inputs[0]);r=m.color_ramp;r.interpolation='EASE'
        r.elements.remove(r.elements[1])
        for i,(pos,col) in enumerate(stops):
            it=r.elements.new(pos) if i else r.elements[0]
            it.position=pos;it.color=(*col,1.)
        return m.outputs[0]
    if style=='ink':
        mat.diffuse_color=(*lin(rgb('1b142c')),1)
        mat.use_backface_culling=True
        if hasattr(mat,'use_backface_culling_shadow'):mat.use_backface_culling_shadow=True
        a=node('NewGeometry',-600,200);b=node('LightPath',-600,-240)
        combine=node('Math',-250,100);combine.operation='MAXIMUM'
        L(a.outputs['Backfacing'],combine.inputs[0]);L(b.outputs['Is Shadow Ray'],combine.inputs[1])
        sh=node('Emission',180,180);sh.inputs[0].default_value=(*lin(rgb('19142b')),1.)
        tr=node('BsdfTransparent',160,-70);mixs=node('MixShader',580,190)
        L(combine.outputs[0],mixs.inputs[0]);L(sh.outputs[0],mixs.inputs[1]);L(tr.outputs[0],mixs.inputs[2]);L(mixs.outputs[0],out.inputs[0])
        return mat
    vc=node('VertexColor',-1050,440,'Painted gradients / 颜色');vc.layer_name='Color'
    co=vc.outputs['Color']
    if style=='cheeks':
        # Region masks reside on the skin, and are driven independently per
        # face by shader values. The head and ears keep normal skin shading.
        blend0=node('MixRGB',-1330,602,'Reacting blush / 情绪红晕')
        L(co,blend0.inputs[1]);blend0.inputs[2].default_value=(1.,.245,.208,1.)
        factor=node('Math',-1580,719,'Blush');factor.operation='ADD';factor.use_clamp=True
        for i,zone in enumerate(['Cheeks','Bridge']):
            y=1250-i*475
            level=node('Value',-2240,y,zone);level.name='Mood'+zone
            level.outputs[0].default_value=.214 if i==0 else 0.
            mask=node('Attribute',-2240,y-76,'Cheek volume');mask.attribute_name='Mood'+zone
            m=node('Math',-1900,y-68);m.operation='MULTIPLY'
            L(level.outputs[0],m.inputs[0]);L(mask.outputs['Fac'],m.inputs[1])
            L(m.outputs[0],factor.inputs[i])
        L(factor.outputs[0],blend0.inputs[0])
        vc.location=(-1690,426)
        co=blend0.outputs[0]
    if style in ('paint','line'):
        em=node('Emission',600,200)
        L(co,em.inputs[0]);L(em.outputs[0],out.inputs[0])
        return mat
    # Diffuse rolloff plus a low contrast reflected blue edge.
    settings={
     'hair':(.552,.358,.137,.038,.363,.074),
     'luster':(.601,.401,.213,.021,.318,.081),
     'fiber':(.57,.366,.107,.018,.47,.060),
     'skin':(.746,.211,.067,.0,.564,.012),
     'fabric':(.58,.434,.077,.0,.816,.029),
     'satin':(.554,.436,.202,.0,.336,.059),
     'lace':(.623,.319,.088,.0,.627,.017),
     'gold':(.41,.77,.37,.56,.31,.1),
     'gem':(.45,.68,.47,.35,.23,.18),
     'thread':(.66,.42,.23,.22,.51,.06),
     'fin':(.57,.42,.16,.12,.42,.129),
     'eye':(.856,.164,.109,.0,.244,.008),
     'cheeks':(.745,.203,.058,.0,.558,.019),
     'gloss':(.924,.144,.204,.0,.208,.028),
     'liner3d':(.792,.197,.013,.0,.70,.0),
     'velvet':(.801,.186,.01,.0,.62,.0),
     'lip':(.806,.214,.071,.0,.463,.012),
     'mouth':(.862,.173,.026,.0,.639,.0),
     'ivory':(.864,.177,.058,.0,.423,.007),
     'water':(.827,.237,.33,.05,.215,.08),
     'flush':(.786,.154,.02,.0,.661,.0)}
    lit,df,sp,metal,rough,edge=settings[style]
    bs=node('BsdfPrincipled',650,420,'Porcelain finish / 色彩')
    bs.inputs['Metallic'].default_value=metal
    bs.inputs['Roughness'].default_value=rough
    bs.inputs['Specular IOR Level'].default_value=sp
    ao=node('AmbientOcclusion',-1070,10,'Contact / 接触暗部');ao.samples=6;ao.inputs['Distance'].default_value=28*S
    ao.inside=False
    dark=(.79,.57,.54) if style in ('skin','cheeks','lip','mouth','ivory','flush') else ((.58,.52,.63) if style=='lace' else (.40,.43,.61))
    shade=ramp(ao.outputs['AO'],-810,80,[(0,dark),(.79,(.975,.985,.998)),(1.,(1.,1.,1.))])
    co=vecop('MULTIPLY',-490,360,co,shade)
    if edge>0:
        lw=node('LayerWeight',-1100,-320);lw.inputs['Blend'].default_value=.5
        rim=ramp(lw.outputs['Facing'],-790,-240,[(0,(0.,0.,0.)),(.52,(0,0,0)),(.95,(edge*.32,edge*.63,edge))])
        co=vecop('ADD',-220,320,co,rim)
    if style in ('fabric','lace','satin'):
        uv=node('UVMap',-1080,-802,'Thread scale / 织纹尺度');uv.uv_map='Surface'
        grain=node('TexImage',-800,-791,'Warp and weft  /  经纬')
        grain.image=yarn_height(style)
        grain.interpolation='Linear';grain.extension='REPEAT'
        L(uv.outputs[0],grain.inputs[0])
        bump=node('Bump',204,-413,'Weave / 细纹起伏')
        bump.inputs['Distance'].default_value=.000109
        bump.inputs['Strength'].default_value=.23 if style!='satin' else .149
        L(grain.outputs[0],bump.inputs['Height']);L(bump.outputs['Normal'],bs.inputs['Normal'])
        span={'fabric':.204,'lace':.11,'satin':.085}[style]
        weave=ramp(grain.outputs[0],-338,-645,[(.0,(1.-.5*span,)*3),(1.,(1.+.5*span,)*3)])
        co=vecop('MULTIPLY',-26,104,co,weave)
        if 'Sheen Weight' in bs.inputs:bs.inputs['Sheen Weight'].default_value=.036 if style=='fabric' else .022
    if style in ('hair','fiber','satin','fin','thread','gem'):
        if 'Anisotropic' in bs.inputs:bs.inputs['Anisotropic'].default_value=.41
        if 'Anisotropic IOR Level' in bs.inputs:bs.inputs['Anisotropic IOR Level'].default_value=.45
        axis=node('Tangent',176,-843,'Anisotropy / 丝光方向')
        axis.direction_type='UV_MAP';axis.uv_map='Surface'
        L(axis.outputs[0],bs.inputs['Tangent'])
    if 'Coat Weight' in bs.inputs and style in ('gem','gloss','eye','lip','water'):
        bs.inputs['Coat Weight'].default_value=.011 if style in ('lip','eye') else .097
        bs.inputs['Coat Roughness'].default_value=.236
    dc=vecop('MULTIPLY',255,497,co,(df,df,df))
    L(dc,bs.inputs['Base Color']);L(co,bs.inputs['Emission Color'])
    bs.inputs['Emission Strength'].default_value=lit
    L(bs.outputs[0],out.inputs[0])
    return mat
def obj_for(o,rig=None):
    if not o.n:return
    me=D.meshes.new(o.name);ob=D.objects.new(o.name,me)
    collection(o.group).objects.link(ob);objmap[o.name]=ob
    me.from_pydata(local(o.pos()).tolist(),[],o.fs)
    me.update()
    if o.style not in ['paint','line','thread']:
        me.polygons.foreach_set('use_smooth',np.ones(len(me.polygons),dtype=bool))
    c=me.color_attributes.new(name='Color',type='BYTE_COLOR',domain='POINT')
    vc=np.ones((o.n,4),dtype='f');vc[:,:3]=o.cols()
    c.data.foreach_set('color_srgb',vc.ravel())
    me.color_attributes.active_color=c
    me.materials.append(material(o.style))
    if o.style=='cheeks':
        x,y,d=unpack(o.pos())
        for name,mask in [('MoodCheeks',np.exp2(-1.27*(((abs(x)-88)/33)**2+((y-541)/18)**2))),
                          ('MoodBridge',np.exp2(-1.64*((x/113)**2+((y-538)/19)**2)))]:
            a=me.attributes.new(name,'FLOAT','POINT')
            a.data.foreach_set('value',mask.astype('f'))
    uv=me.uv_layers.new(name='Surface')
    ind=np.empty(len(me.loops),dtype='i');me.loops.foreach_get('vertex_index',ind)
    uv.data.foreach_set('uv',np.concatenate(o.uv)[ind].astype('f').ravel())
    if o.keys:
        ob.shape_key_add(name='Basis',from_mix=False)
        for name,p in o.keys.items():
            k=ob.shape_key_add(name=name,from_mix=False)
            k.data.foreach_set('co',local(p).astype('f').ravel())
        me.shape_keys.name='Mio · Expressions'
    if rig is not None:
        ob.parent=rig
        for name,(idx,w) in o.wdata().items():
            assert name in rig.data.bones,('MISSING',name,o.name)
            g=ob.vertex_groups.new(name=name)
            ids=w>=.999999
            if ids.any():g.add(idx[ids].tolist(),1.,'REPLACE')
            for j,r in zip(idx[~ids],w[~ids]):g.add([int(j)],float(r),'REPLACE')
        mod=ob.modifiers.new('Skin  /  蒙皮','ARMATURE')
        mod.object=rig
        mod.use_deform_preserve_volume=False
    ob['Contour_m']=float(o.outline*S)
    ob['Layer']=getattr(o,'channel','Rigid')
    ob['Surface']=o.style
    if o.outline>0 and os.getenv('NO_INK')!='1':
        outline(ob,o.outline)
    return ob
STAGE='90  ·  Studio  /  摄影棚'
def point(ob,target):
    ob.rotation_euler=(Vector(target)-ob.location).to_track_quat('-Z','Y').to_euler()
def light(name,where,energy,size,color):
    data=D.lights.new(name,'AREA');data.energy=energy;data.shape='DISK';data.size=size
    data.color=color
    ob=D.objects.new(name,data);collection(STAGE).objects.link(ob)
    ob.location=where;point(ob,(0.,0.,.6));ob.hide_set(True)
def lights():
    light('Key  •  柔光',(-1.3,-2.1,2.9),112,2.0,(1,.89,.83))
    light('Sea  •  冷补光',(1.5,-1.45,1.5),50,1.65,(.77,.88,1))
    light('Moon  •  轮廓',(.6,1.2,2.1),58,1.8,(.72,.82,1))
    light('Shell  •  反射',(-1.8,.6,.85),33,1.6,(1,.81,.73))
def camera(angle=0,pitch=0,span=948,v=536,x=0,d=10):
    cam=sc.camera
    if not cam:
        dat=D.cameras.new('Portrait  /  正交')
        cam=D.objects.new('Portrait  /  正交',dat);collection(STAGE).objects.link(cam)
        sc.camera=cam;cam.hide_set(True)
        dat.type='ORTHO';dat.lens=80;dat.clip_start=.05;dat.clip_end=100
        dat.passepartout_alpha=1.
    a,h=radians(angle),radians(pitch)
    target=local(arr((x,v,d)))
    cam.location=target+arr([sin(a)*cos(h),-cos(a)*cos(h),sin(h)])*4.
    point(cam,target)
    cam.data.ortho_scale=span*S
    return cam
def render(path,dim=850,angle=0,pitch=0,span=948,v=536,x=0,d=10,samp=5,trans=False):
    camera(angle,pitch,span,v,x,d)
    sc.render.resolution_x,sc.render.resolution_y=(dim,dim) if isinstance(dim,int) else dim
    sc.cycles.samples=samp
    sc.render.film_transparent=trans
    sc.render.filepath=os.path.abspath(path)
    bpy.ops.render.render(write_still=True)
def backdrop():
    w=sc.world.node_tree;nd=w.nodes;L=w.links.new
    lp=shnode(nd,'LightPath',-660,-190)
    bg=nd['Background'];bg.location=(-250,170)
    out=nd['World Output'];out.location=(440,270)
    paper=shnode(nd,'Background',-260,-80)
    paper.inputs['Color'].default_value=(.927,.948,1.,1.)
    m=shnode(nd,'MixShader',120,200)
    L(lp.outputs['Is Camera Ray'],m.inputs[0]);L(bg.outputs[0],m.inputs[1]);L(paper.outputs[0],m.inputs[2]);L(m.outputs[0],out.inputs[0])

INKS='80  ·  Outline  /  轮廓线'
def outline(ob,thickness):
    label='Mio • Silhouette  /  法线描边'
    g=D.node_groups.get(label)
    if g is None:
        g=D.node_groups.new(label,'GeometryNodeTree')
        g.is_modifier=True
        q=g.interface
        q.new_socket(name='Geometry',in_out='OUTPUT',socket_type='NodeSocketGeometry')
        q.new_socket(name='Geometry',in_out='INPUT',socket_type='NodeSocketGeometry')
        q.new_socket(name='Mesh',in_out='INPUT',socket_type='NodeSocketObject')
        f=q.new_socket(name='Thickness',in_out='INPUT',socket_type='NodeSocketFloat')
        f.default_value=.002
        f.min_value=.0;f.max_value=.03
        def node(kind,x,y=0):
            nd=g.nodes.new(kind);nd.location=(x,y);return nd
        L=g.links.new
        inp=node('NodeGroupInput',-750,0)
        info=node('GeometryNodeObjectInfo',-510,160);info.transform_space='RELATIVE'
        normal=node('GeometryNodeInputNormal',-520,-260)
        mul=node('ShaderNodeVectorMath',-230,-160);mul.operation='SCALE'
        pos=node('GeometryNodeSetPosition',-15,140)
        flip=node('GeometryNodeFlipFaces',210,140)
        mat=node('GeometryNodeSetMaterial',420,140);mat.inputs['Material'].default_value=material('ink')
        end=node('NodeGroupOutput',660,140)
        L(inp.outputs['Mesh'],info.inputs['Object'])
        L(inp.outputs['Thickness'],mul.inputs['Scale'])
        L(normal.outputs[0],mul.inputs[0]);L(mul.outputs[0],pos.inputs['Offset'])
        L(info.outputs['Geometry'],pos.inputs[0]);L(pos.outputs[0],flip.inputs[0])
        L(flip.outputs[0],mat.inputs[0]);L(mat.outputs[0],end.inputs[0])
    hull=D.objects.new('Ink • '+ob.name,D.meshes.new('Contour'))
    collection(INKS).objects.link(hull)
    hull.hide_select=True
    hull.visible_shadow=False;hull.visible_diffuse=False;hull.visible_glossy=False
    hull.visible_transmission=False;hull.visible_volume_scatter=False
    mod=hull.modifiers.new('Silhouette','NODES')
    mod.node_group=g
    pass
    for s in g.interface.items_tree:
        if s.name=='Mesh':mod.properties.inputs[s.identifier]['value']=ob
        if s.name=='Thickness':mod.properties.inputs[s.identifier]['value']=S*thickness
    return hull

