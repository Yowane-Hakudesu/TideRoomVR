extends Node3D
## Deterministic open water. Draws true stereo mirror geometry below the surface.
const BAY="res://art/coast.glb"
const LITE="res://art/coast_lite.glb"
const SKY=preload("res://house/firmament.gdshader")
const SEA=preload("res://house/sea.gdshader")
const LAND=preload("res://house/bay.gdshader")
const LAMP=preload("res://house/lightshaft.gdshader")
const WAVE=preload("res://art/wave.png")
const SHORE=preload("res://art/shore.png")
const LIGHT=preload("res://art/footlights.png")
const FIBRE=preload("res://art/fibre.png")
const LEVEL=-1.016
const WATCH=Vector3(3.68,4.20,-24.39)
const VANES=Vector3(-12.38,2.413,-32.28)
const ANGLE=PI*.1
var things={}
var mirrors={}
var far_colors=[]
var lights=[]
var t=.0
var wet=.0
var lamp_power=.0
var shaft
var water
var sky
var sea_mat
var land_mat
var whale_mat
var low=false
var whale_phase=.0
var whale_visible=false
var mirror_root
var group
var whirl_start=0.
var bell_time=-20.
func ring_bell()->bool:
	if t-bell_time<.757:return false
	bell_time=t
	if not whale_visible:whirl_start=t
	return true
func mesh_object(mesh:Mesh,mat:ShaderMaterial,at:Vector3=Vector3.ZERO):
	var m=MeshInstance3D.new()
	add_child(m)
	m.material_override=mat
	m.mesh=mesh
	m.position=at
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m
func material(source:Shader,type=0,reflected=false):
	var mat=ShaderMaterial.new()
	mat.shader=source
	mat.set_shader_parameter("waves",WAVE)
	mat.set_shader_parameter("mobile",low)
	if source==LAND:
		mat.set_shader_parameter("surface_type",type)
		mat.set_shader_parameter("mirror",reflected)
		mat.set_shader_parameter("fibre",FIBRE)
		mat.set_shader_parameter("sunny",LIGHT)
	far_colors.append(mat)
	return mat

func setup(quality:int):
	name="Sound"
	low=quality==0
	var dome=SphereMesh.new()
	dome.radial_segments=48
	dome.rings=23
	dome.radius=113.
	dome.height=226.
	dome.flip_faces=true
	sky=mesh_object(dome,material(SKY))
	sky.name="Daybreak"
	sea_mat=material(SEA)
	sea_mat.set_shader_parameter("bathymetry",SHORE)
	sea_mat.render_priority=-8
	var sea=PlaneMesh.new()
	sea.size=Vector2(183.,183.)
	sea.subdivide_depth=53 if low else 146
	sea.subdivide_width=53 if low else 146
	water=mesh_object(sea,sea_mat,Vector3(0,LEVEL,0))
	water.name="Tides"
	water.extra_cull_margin=.4
	group=load(LITE if low else BAY).instantiate()
	add_child(group)
	land_mat=material(LAND)
	whale_mat=material(LAND,4)
	var deck=material(LAND,3)
	for m in group.find_children("*","MeshInstance3D",true,false):
		things[str(m.name)]=m
		m.material_override=land_mat
		match str(m.name):
			"Wingbeats":m.material_override=material(LAND,1)
			"Windblown_clouds":m.material_override=material(LAND,2)
			"Deep_blue":m.material_override=whale_mat
			"Rowboat","Saffron":m.material_override=material(LAND,5)
			"Sea_wall","Deck","Ship_bell","Wayfinder":m.material_override=deck
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.lod_bias=.754 if low else 1.057
	# Only the silhouette of the near coastline is redrawn. No repeated environment pass.
	var bank=group if low else load(LITE).instantiate()
	var reflected=material(LAND,0,true)
	mirror_root=Node3D.new()
	add_child(mirror_root)
	mirror_root.name="Reflections"
	for part in bank.find_children("*","MeshInstance3D",true,false):
		var id=str(part.name)
		if id in ["Deck","Sea_wall","Ship_bell","Wayfinder","Garden","Distant_hills","Windblown_clouds","Wingbeats","Reef_Dawn","Reef_Dusk"]:continue
		if low and id in ["Western_pines","Eastern_pines","Tide_sails","Rowboat"]:continue
		var draw=MeshInstance3D.new()
		draw.mesh=part.mesh
		draw.material_override=reflected
		draw.name=id
		draw.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		draw.lod_bias=.327 if low else .529
		mirror_root.add_child(draw)
		draw.extra_cull_margin=9.
		mirrors[id]=draw
	if not low:bank.free()
	_lights()
	tick(.0,.0,.0,.0,.0)

func _light(beam:bool,star:bool):
	var m=ShaderMaterial.new()
	m.shader=LAMP
	m.set_shader_parameter("star",star)
	m.set_shader_parameter("beam",beam)
	m.render_priority=-3
	lights.append(m)
	return m
func _lights():
	var volume=CylinderMesh.new()
	volume.top_radius=.22
	volume.bottom_radius=1.612
	volume.height=13.
	volume.rings=3
	volume.radial_segments=18
	volume.cap_top=false
	volume.cap_bottom=false
	shaft=mesh_object(volume,_light(true,false))
	shaft.name="Beacon"
	var star=QuadMesh.new()
	star.size=Vector2.ONE*3.961
	mesh_object(star,_light(false,true),WATCH)
	var glow=QuadMesh.new()
	glow.size=Vector2.ONE*1.286
	var glow_mat=_light(false,false)
	for s in [-1,1]:
		mesh_object(glow,glow_mat,Vector3(s*4.869,1.554,-8.847))
		mesh_object(glow,glow_mat,Vector3(s*6.26,1.426,-8.847))
		mesh_object(glow,glow_mat,Vector3(s*3.091,2.31,-5.886))
	for place in [Vector3(2.042,.377,-17.93),Vector3(2.51,1.147,-22.619),Vector3(-14.057,1.378,-27.73),Vector3(-9.367,1.378,-27.73)]:
		mesh_object(glow,glow_mat,place)
func swell(p:Vector2)->float:
	return (1.+wet*.38)*(.044*sin(t*1.45+p.y*.922+p.x*.37)+.022*sin(p.y*1.334-p.x*.57-t*1.919)+.025*cos(.873*t+p.x*.616-p.y*.291))
func afloat(m:Node3D,p:Vector2,yaw:float,draft:float):
	var right=Vector2(cos(yaw),-sin(yaw))
	var across=Vector2(-right.y,right.x)
	var front=swell(p+right*.677)
	var back=swell(p-right*.677)
	var roll=atan((swell(p+across*.34)-swell(p-across*.34))/.68)
	m.position=Vector3(p.x,LEVEL+.37*swell(p)+.315*(front+back)+draft,p.y)
	m.rotation=Vector3(-roll,yaw,atan((front-back)/1.354))
func _sail():
	var tm=t*.061-.382
	var p=Vector2(8.2*sin(tm),-14.541+1.887*cos(tm))
	var dir=Vector2(8.2*cos(tm),-1.887*sin(tm)).normalized()
	afloat(things.Saffron,p,atan2(-dir.y,dir.x),.007)
	sea_mat.set_shader_parameter("keel",p)
	sea_mat.set_shader_parameter("bow",dir)
	afloat(things.Rowboat,Vector2(3.872+.19*sin(.418*t),-18.753+.164*cos(.31*t)),1.232+.135*cos(.47*t),-.024)
	if "Ship_bell" in things:
		var span=t-bell_time
		var bell=things.Ship_bell
		bell.rotation.x=.492*exp(-1.573*span)*sin(14.1*span)+.019*sin(t*2.132)
		bell.position=Vector3(-2.087,1.547,-8.716)
	var mill=things.Tide_sails
	var bearing=Basis(Vector3.UP,ANGLE)
	mill.position=VANES+bearing*Vector3(.0,1.619,.92)
	mill.basis=bearing*Basis(Vector3.FORWARD,t*(.364+.123*wet)+.631)
	var a=.138*t-.521
	var bird=things.Wingbeats
	bird.position=Vector3(16.738*sin(a),4.444+.539*sin(.792*t)+.716*cos(t*.376),-21.216+6.972*cos(a))
	bird.rotation=Vector3(.193*cos(a),atan2(6.972*sin(a),16.738*cos(a)),.128*cos(t*.729))
	# Surfacing and diving are separate parts of the arc; dip the nose before the flukes.
	whale_phase=fposmod(t-whirl_start+1.04,56.)
	var u=clampf(whale_phase/8.9,0.,1.)
	var whale=things.Deep_blue
	whale.visible=whale_phase<8.9
	whale.position=Vector3(-7.264+8.09*u,LEVEL-2.568+2.784*sin(PI*u),-19.994+2.115*u)
	whale.rotation=Vector3(-.286*sin(PI*u),-.207,.592*cos(PI*u))
	whale_visible=whale.position.y>LEVEL-.46
	sea_mat.set_shader_parameter("visitor",whale.position)
	things.Windblown_clouds.rotation.y=.047*sin(t*.017)+t*.0021
	for key in ["Rowboat","Saffron","Tide_sails","Deep_blue"]:
		if key in mirrors:
			mirrors[key].transform=things[key].transform
			mirrors[key].visible=things[key].visible
func tick(now:float,rainfall:float,mist:float,night:float,dusk:float):
	t=now
	wet=rainfall
	for m in far_colors:m.set_shader_parameter("seconds",t)
	_sail()
	var a=.386*t+.492
	var direction=Vector3(sin(a),-.056,cos(a)).normalized()
	shaft.basis=Basis(Quaternion(Vector3.DOWN,direction))
	shaft.position=WATCH+6.5*direction
	lamp_power=clampf(.96*night+.667*dusk+.78*mist,0.,1.)
	shaft.visible=lamp_power>.02
	for i in lights.size():
		var mat=lights[i]
		mat.set_shader_parameter("pulse",pow(maxf(.0,cos(a+.216)),15.) if i<2 else .284)
		mat.set_shader_parameter("brightness",lamp_power)
		mat.set_shader_parameter("fog",mist)
