extends Node3D
const Floor=preload("res://house/floor_map.gd")
const PLAN=Floor.PLAN
const TIME_NAMES=["昼夜","晴天","小雨","黄昏","星夜","飘雪","海雾"]
const FIBRE=preload("res://art/fibre.png")
const COVE="res://art/cove.glb"
const COVE_LITE="res://art/cove_lite.glb"
const TOYS=preload("res://art/toys.glb")
const Ocean=preload("res://house/ocean.gd")
const WALL=preload("res://house/house.gdshader")
const SHOWER=preload("res://house/shower.gdshader")
const CONTACT=preload("res://house/contact.gdshader")
var solid:StaticBody3D
var level=2
var library
var nav
var prop_library
var props={}
var home_mesh
var color_set=[]
var far_colors=[]
var weather=0
var weather_mask=7
var sight=preload("res://house/sight.gd").new()
var lights=true
var time=0.
var hour=16.
var ocean
var school=[]
var feed=0.
var drops=[]
var showers=[]
var minute_hand
var hour_hand
var bean=null
var shadow_lib={}
var lights_beat=.0
var wet=.0
var cold=.0
var fog=.0
var actual_level=1.
var dusk=.0
var night=.0
var fish_timer=.0
var bubbles=[]
var bubble_mat
static func as_vec(c:String)->Vector3:
	var s=Color(c).srgb_to_linear()
	return Vector3(s.r,s.g,s.b)
static func matte(c:String,alpha=1.):
	var m=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color=Color(Color(c),alpha)
	if alpha<1.:m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

func setup(map,bank,quality=2):
	nav=map
	level=quality
	library=bank
	name="Seaglass"
	var world=WorldEnvironment.new()
	world.environment=Environment.new()
	world.environment.background_mode=Environment.BG_COLOR
	world.environment.background_color=Color("#8DBECB")
	world.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color=Color("#FFF3DA")
	world.environment.ambient_light_energy=.9
	add_child(world)
	var paint=ShaderMaterial.new()
	paint.shader=WALL
	paint.set_shader_parameter("fibres",FIBRE)
	color_set.append(paint)
	var inside=paint.duplicate()
	inside.set_shader_parameter("prop",true)
	color_set.append(inside)
	home_mesh=load(COVE if level else COVE_LITE).instantiate()
	add_child(home_mesh)
	for m in home_mesh.find_children("*","MeshInstance3D",true,false):
		m.material_override=paint
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.lod_bias=.69 if level<2 else 1.13
	_seal_joints()
	prop_library=TOYS.instantiate()
	add_child(prop_library)
	prop_library.visible=false
	for m in prop_library.find_children("*","MeshInstance3D",true,false):
		m.material_override=inside
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		props[str(m.name)]=m
	print("Household items ",props.keys())
	_outside()
	_clock()
	_aquarium()
	_rain()
	_solids()
	set_weather(0,16.18,true)

func _seal_joints():
	# A continuous board behind adjoining wall panels. Prevent single-sample
	# light leaks at the corners when distant scenery is outside the field of view.
	var panels=SurfaceTool.new()
	panels.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ends in [[-7.38,5.456,7.38,5.456],[7.26,-1.067,7.26,5.498],[-7.26,-1.067,-7.26,5.498],[7.26,-5.57,7.26,-3.73],[-7.26,-5.57,-7.26,-3.73]]:
		var a=Vector3(ends[0],-.04,ends[1])
		var b=Vector3(ends[2],-.04,ends[3])
		var h=Vector3.UP*3.61
		for v in [a,b,b+h,a,b+h,a+h]:panels.add_vertex(v)
	var mat=matte("A47454")
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	thing(panels.commit(),Vector3.ZERO,mat,home_mesh).name="Panel backing"

func make_prop(key):
	if key in props:
		var obj=props[key].duplicate()
		obj.visible=true
		return obj
	return null

func thing(mesh:Mesh,p:Vector3,material,parent:Node3D=null)->MeshInstance3D:
	var ob=MeshInstance3D.new()
	ob.mesh=mesh
	ob.material_override=material
	ob.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if parent:parent.add_child(ob)
	else:add_child(ob)
	ob.position=p
	return ob

func _outside():
	ocean=Ocean.new()
	add_child(ocean)
	ocean.setup(level)
	far_colors=ocean.far_colors

func _clock():
	var base=nav.sites.clock[0]
	var dark=matte("35466A")
	for i in range(2):
		var pivot=Node3D.new()
		add_child(pivot)
		pivot.position=base+Vector3(0,0,.012+i*.016)
		var v=BoxMesh.new()
		v.size=Vector3(.017+i*.009,.273-i*.094,.011)
		thing(v,Vector3(0,v.size.y*.426,0),dark,pivot)
		if i:hour_hand=pivot
		else:minute_hand=pivot
	var hub=SphereMesh.new()
	hub.radius=.035
	hub.height=.07
	hub.radial_segments=10
	hub.rings=5
	thing(hub,base+Vector3(0,0,.043),matte("DB9652"))

func _aquarium():
	var pane=BoxMesh.new()
	pane.size=Vector3(.018,1.245,3.413)
	thing(pane,Vector3(-6.124,1.439,2.926),matte("77DDE9",.116))
	for j in range(11):
		var obj=make_prop("fish"+str(j%5))
		if obj==null:continue
		obj.scale=Vector3.ONE*(.552+.518*fposmod(j*.39,1.))
		add_child(obj)
		school.append(obj)
	var globe=SphereMesh.new()
	globe.radius=.027
	globe.height=.054
	globe.rings=4
	globe.radial_segments=8
	var fizz=matte("BFF3FF",.43)
	for j in range(24):
		var b=thing(globe,Vector3.ZERO,fizz)
		b.scale*=.27+fposmod(1.7*j,.9)
		drops.append(b)
	wake_fish(.0)
func wake_fish(dt):
	feed=maxf(.0,feed-dt)
	var near=smoothstep(0.,1.,feed)*smoothstep(0.,1.,8.-feed)
	for j in range(school.size()):
		var t=time*(.514+.023*j)+j*3.48
		var m=school[j]
		var z=2.926+sin(t)*(1.4-.026*j)
		var x=-6.399+.094*cos(t*2.+.7*j)
		var y=1.268+.053*j+.119*cos(t*1.5+1.2*j)
		m.position=Vector3(x,y,z).lerp(Vector3(-6.32+.08*cos(t),1.869-.106*sin(j*.692),2.879+.673*cos(t*1.53+1.8*j)),near*.82)
		m.rotation=Vector3(.24*sin(t*4.),atan2(-cos(t),.105*sin(t*2.))+.108*sin(t*12.),.108*sin(4.*t))
	for j in range(drops.size()):
		drops[j].position=Vector3(-6.263+.079*sin(j*.81),.817+fposmod(j*.163+time*.224,1.211),1.539+fposmod(j*1.71,2.817)+.016*sin(time*2.+j))

func _rain():
	var rng=RandomNumberGenerator.new()
	rng.seed=773
	for s in range(3):
		var q=QuadMesh.new()
		q.size=Vector2.ONE
		var rain_mat=ShaderMaterial.new()
		rain_mat.shader=SHOWER
		var batch=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=q
		batch.instance_count=(298 if s else 1048) if level else (146 if s else 539)
		var batch_node=MultiMeshInstance3D.new()
		batch_node.multimesh=batch
		batch_node.material_override=rain_mat
		batch_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(batch_node)
		for j in range(batch.instance_count):
			var p=Vector3(rng.randf_range(-8.68,8.68),rng.randf_range(-1.,5.),rng.randf_range(-18.,-6.018))
			if s:p=Vector3((1. if s==1 else -1.)*rng.randf_range(7.39,10.8),p.y,rng.randf_range(-5.4,3.1))
			batch.set_instance_transform(j,Transform3D(Basis(Vector3.UP,PI/2. if s else 0.)*Basis(Vector3.BACK,.114),p))
		batch_node.extra_cull_margin=4.
		showers.append(batch_node)
func _solids():
	solid=StaticBody3D.new()
	solid.name="Architecture"
	solid.collision_layer=1
	solid.collision_mask=2
	add_child(solid)
	_block(Vector3(0,-.154,0),Vector3(14.7,.306,10.9))
	_block(Vector3(0,4.,0),Vector3(14.7,.23,10.9))
	_block(Vector3(0.,-.155,-7.182),Vector3(12.802,.306,3.517))
	_block(Vector3(0.,.381,-8.841),Vector3(12.66,.762,.133))
	_block(Vector3(0.,1.954,-5.651),Vector3(14.68,3.98,.114))
	_block(Vector3(-4.6,.396,-6.045),Vector3(3.08,.79,.796))
	for s in [-1,1]:
		_block(Vector3(s*6.253,.394,-7.251),Vector3(.17,.789,3.487))
		_block(Vector3(s*4.826,.409,-8.428),Vector3(2.804,.818,.537))
	for s in [-1,1]:
		_block(Vector3(s*7.274,1.912,0),Vector3(.19,4.12,10.9))
		_block(Vector3(0,1.9,s*5.464),Vector3(14.61,4.05,.181))
	for i in range(nav.obstacles.size()):
		var r:Rect2=nav.obstacles[i]
		var h=nav.heights[i]
		var t=nav.furniture[i]
		if t=="tea" or t=="puff" or t=="booktable":h+=.033
		_block(Floor.space(r.get_center(),h*.5),Vector3(r.size.x,h,r.size.y),nav.orientations[i])
func _block(p,size,angle=.0):
	var c=CollisionShape3D.new()
	var box=BoxShape3D.new()
	box.size=size
	c.shape=box
	solid.add_child(c)
	c.position=p
	c.rotation.y=angle
func shade_for(id,strong=.45):
	if id in shadow_lib:return shadow_lib[id]
	var mat=ShaderMaterial.new()
	mat.shader=CONTACT
	mat.set_shader_parameter("opacity",strong)
	var mesh=PlaneMesh.new()
	mesh.size=Vector2.ONE
	var sh=thing(mesh,Vector3.ZERO,mat)
	shadow_lib[id]=sh
	return sh
func guest_shadows(people):
	for i in 10:
		var id="g"+str(i)
		if i>=people.guests.size():
			if id in shadow_lib:shadow_lib[id].visible=false
			continue
		var g=people.guests[i]
		var s=shade_for(id,.488)
		s.visible=g.dock_amount<.22 and g.visible
		if s.visible:
			var y=nav.floor_y(g.location)
			var above=maxf(0.,g.position.y-y)
			s.position=Vector3(g.position.x,y+(.024 if Floor.outside(g.location) else .009),g.position.z-.06*g.height)
			var tilt=g.flight.rolled+.46*g.flight.push if g.phase=="put" else .0
			s.rotation.y=g.rotation.y if tilt>.001 else .0
			s.scale=Vector3(.965+.564*tilt,1.,.712+.216*tilt)*g.height*(1.+.3*above)
			s.material_override.set_shader_parameter("opacity",.485/(1.+above*3.3))
func set_weather(mode:int,clock:float,now=false):
	weather=posmod(mode,TIME_NAMES.size())
	hour=clock
	_tone(1. if now else .085)
func _tone(weight):
	var sunlight=sin((hour-6.)*PI/12.)
	var dusk_target=1.-smoothstep(.02,.423,absf(sunlight))
	var after_dark=1.-smoothstep(-.397,.102,sunlight)
	if weather==1:after_dark=.0;dusk_target=0.
	if weather==3:after_dark=.046;dusk_target=1.
	if weather==4:after_dark=1.;dusk_target=.0
	var factor=minf(1.,weight)
	dusk=lerpf(dusk,clampf(dusk_target,0.,1.),factor)
	night=lerpf(night,clampf(after_dark,0.,1.),factor)
	wet=lerpf(wet,1. if weather==2 else .0,factor)
	cold=lerpf(cold,1. if weather==5 else .0,factor)
	fog=lerpf(fog,1. if weather==6 else .0,factor)
	actual_level=lerpf(actual_level,1. if lights else 0.,factor)
	var cloudiness=clampf(wet*.835+cold*.677+fog*.88,0.,1.)
	var blue=as_vec("51AEE9").lerp(as_vec("E57F83"),dusk).lerp(as_vec("192D66"),night)
	var gold=as_vec("FFE4AD").lerp(as_vec("FFAC68"),dusk)
	var pale=as_vec("C3F2FF").lerp(as_vec("FFC479"),dusk).lerp(as_vec("566AA3"),night)
	var teal=as_vec("209FBA").lerp(as_vec("6C7FA9"),dusk).lerp(as_vec("243C67"),night)
	var grade=Vector3(1.07,1.043,.989).lerp(Vector3(1.244,.754,.562),dusk).lerp(Vector3(.138,.211,.397),night)
	var az=clampf((hour-12.)*.119,-.68,.68)
	var sun_at=Vector3(lerpf(az,-.297,.813),.263-.098*dusk+.025*night,-1.)
	var overcast=as_vec("A7C1D4").lerp(as_vec("30456A"),night)
	for m in far_colors:
		m.set_shader_parameter("zenith",blue.lerp(overcast,cloudiness))
		m.set_shader_parameter("haze",pale.lerp(overcast*1.33,cloudiness))
		m.set_shader_parameter("glass",teal.lerp(overcast*.64,cloudiness))
		m.set_shader_parameter("sun_tint",gold.lerp(Vector3(.69,.798,.926),night))
		m.set_shader_parameter("sun_at",sun_at)
		m.set_shader_parameter("grade",grade*(1.-cloudiness*.346))
		m.set_shader_parameter("rain",cloudiness)
		m.set_shader_parameter("mist",fog+.4*wet+.32*cold)
		m.set_shader_parameter("snow",cold)
		m.set_shader_parameter("wet",wet)
		m.set_shader_parameter("dusk",dusk)
		m.set_shader_parameter("night",night)
	for i in showers.size():
		var b=showers[i]
		b.visible=wet+cold>.019 and (weather_mask&(1<<i))!=0
		b.material_override.set_shader_parameter("amount",minf(wet+cold,1.))
		b.material_override.set_shader_parameter("snow",cold>wet)
		b.material_override.set_shader_parameter("night",night)
	var ambient=Vector3(.58,.556,.547).lerp(Vector3(.53,.384,.364),dusk).lerp(Vector3(.104,.136,.221),night)
	ambient*=Vector3(1.-cloudiness*.32,1.-cloudiness*.23,1.-cloudiness*.107)
	var window=Vector3(.774,.831,.935).lerp(Vector3(1.106,.567,.371),dusk).lerp(Vector3(.093,.165,.337),night)*(1.-cloudiness*.52)
	var bulb=Vector3(1.137,.713,.359)*(1.+.425*night)*actual_level
	for wall in color_set:
		wall.set_shader_parameter("ambient",ambient)
		wall.set_shader_parameter("daylight",window)
		wall.set_shader_parameter("lamps",bulb)
		wall.set_shader_parameter("bulbs",actual_level)
	if library:
		var bounce=Vector3(.994,1.051,1.093).lerp(Vector3(1.118,.825,.753),dusk).lerp(Vector3(.344,.406,.658),night)
		var deck=bounce*Vector3(1.-cloudiness*.213,1.-cloudiness*.116,1.-cloudiness*.067)+night*Vector3(.091,.046,.021)
		var rim=Vector3(.273,.231,.173).lerp(Vector3(1.,.547,.246),dusk).lerp(Vector3(.263,.414,.747),night)
		library.set_light((ambient*.76+window*.17+bulb*.19+Vector3(.232,.235,.257)).clamp(Vector3(.21,.22,.3),Vector3(1.057,1.036,1.021)),deck,rim*(1.-cloudiness*.81))
func tick(dt:float,people):
	time+=dt
	hour=people.clock_hour
	guest_shadows(people)
	minute_hand.rotation.z=-fmod(hour,1.)*TAU
	hour_hand.rotation.z=-fmod(hour,12.)*TAU/12.
	var seen=ocean.whale_visible
	ocean.tick(time,wet,fog+.4*wet+.32*cold,night,dusk)
	people.wet_day=wet>.44
	people.good_outdoor_weather=wet+cold+fog<.44 and night<.65
	if ocean.whale_visible and not seen:people.whale_sighting()
	if wet+cold>.012:
		for b in showers:b.material_override.set_shader_parameter("seconds",time)
	lights_beat+=dt
	if lights_beat>.087:
		_tone(1.-exp(-lights_beat*3.2))
		lights_beat=0.
	fish_timer+=dt
	if fish_timer>.033 or people.eye.x< -3.4:
		wake_fish(fish_timer)
		fish_timer=0.

