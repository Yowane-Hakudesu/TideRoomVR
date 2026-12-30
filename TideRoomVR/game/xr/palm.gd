extends Node3D
## Five fingers and three phalanges per digit. Grip pose controls wrist twist,
## not the world horizon. The controller supplies separate analogue and touch data.
const Grip=preload("res://xr/hand_fit.gd")
const SKIN=preload("res://xr/porcelain.gdshader")
const DIGITS=["Index","Middle","Ring","Little","Thumb"]
const SCENES=[preload("res://art/palm_left.glb"),preload("res://art/palm_right.glb")]
const MOBILE_SCENES=[preload("res://art/palm_left_lite.glb"),preload("res://art/palm_right_lite.glb")]
const SPLAY=[.116,.017,-.076,-.201]
const LENS=[.0184,.0187,.0177,.0157,.0205]
var glove:Node3D
var sleeve=preload("res://xr/sleeve.gd").new()
var rig:Skeleton3D
var joints=[]
var tip_offsets=[]
var pivots=[]
var curve=[.101,.127,.174,.213]
var contact=.0
var station=Vector2.ZERO
var thumb_raised=.0
var pinch=.0
var button=.0
var side=0
var mirror=1.
var track
var halo
var stream
var chalk
var accent
var surface_flex=[.0,.0,.0,.0]
var placement=0.
var curl_target=[.0,.0,.0,.0]
var skin
func setup(home,i):
	clear_contact()
	side=i
	mirror=1. if side else -1.
	name="RightHand" if i else "LeftHand"
	glove=(MOBILE_SCENES[i] if home.level==0 else SCENES[i]).instantiate()
	add_child(glove)
	glove.add_child(sleeve)
	sleeve.setup(home,i)
	rig=glove.find_children("*","Skeleton3D",true,false)[0]
	var mat=ShaderMaterial.new()
	mat.shader=SKIN
	for k in ["ambient","daylight","lamps","bulbs"]:mat.set_shader_parameter(k,home.color_set[0].get_shader_parameter(k))
	home.color_set.append(mat)
	skin=glove.find_children("*","MeshInstance3D",true,false)[0]
	skin.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	skin.material_override=mat
	skin.extra_cull_margin=.126
	for j in 5:
		var picks=[]
		var aux=[]
		for k in range(1,4):
			var b=rig.find_bone(DIGITS[j]+".0"+str(k))
			assert(b>=0)
			picks.append(b)
			aux.append(rig.get_bone_global_rest(b).origin)
		joints.append(picks)
		pivots.append(aux)
		tip_offsets.append((aux[2]-aux[1]).normalized()*LENS[j])
	if i==1:
		accent=home.matte("B4FFF3")
		chalk=home.matte("AFF9EC",.59)
		chalk.cull_mode=BaseMaterial3D.CULL_DISABLED
		stream=ImmediateMesh.new()
		track=home.thing(stream,Vector3.ZERO,chalk,self)
		var disc=TorusMesh.new()
		disc.inner_radius=.131
		disc.outer_radius=.156
		disc.rings=36
		disc.ring_segments=8
		halo=home.thing(disc,Vector3.ZERO,accent,self)
		halo.visible=false
		track.visible=false
	for visual in find_children("*","VisualInstance3D",true,false):visual.layers=1<<18
	visible=false

func landmark(j:int,k:int=3):
	var frame=rig.global_transform*rig.get_bone_global_pose(joints[j][mini(k,2)])
	return frame*tip_offsets[j] if k>=3 else frame.origin
func contacts():
	# Ordered by intent. A pointing index and a closed fist touch at different places.
	var at=glove.global_transform
	var pads=PackedVector3Array()
	if curve[0]<.633:
		pads.append(landmark(0))
		pads.append(landmark(0,2))
	if curve[1]<.664:pads.append(landmark(1))
	pads.append(at*Vector3(0.,-.012,-.028))
	pads.append(at*Vector3(0.,-.016,.009))
	pads.append(landmark(0,1))
	pads.append(landmark(4))
	pads.append(landmark(3,1) if curve[3]>.55 else landmark(3))
	return pads

# Only the rendered hand yields to a soft surface. Input, object sockets, controller
# velocity and arm length continue to use the user's calibrated six-axis pose.
const SOFT_TRAVEL=.024
var grip_correction=Vector3.ZERO
func follow_item(delta:Vector3,dt,held):
	# Keep the visible grip on an obstructed object, without feeding back the
	# constraint into controller position, reach, release velocity or intent.
	if held:
		var target=delta.limit_length(.564)
		var span=target.distance_to(grip_correction)
		var blend=1.-exp(-dt*(81. if span<.129 else 33.))
		grip_correction=grip_correction.lerp(target,blend)
	else:
		grip_correction=grip_correction.lerp(Vector3.ZERO,1.-exp(-dt*29.))
	if grip_correction.length_squared()<.00000024:grip_correction=Vector3.ZERO
	glove.global_position+=grip_correction
var cushioning=Vector3.ZERO
var hinge:Array[Quaternion]=[]
var resting=true
var last_owner=-1
func _rubber(center:Vector3,axis:Basis,radii:Vector3,point:Vector3,pad:float)->Vector3:
	var q=(axis.transposed()*(point-center))/radii
	var dist=q.length()
	if dist<.04 or dist>1.+pad/radii.y:return Vector3.ZERO
	var gradient=(q/radii)
	var units=gradient.length()
	var depth=(1.-dist)*(dist/units)+pad
	if depth<=0.:return Vector3.ZERO
	return axis*(gradient/units)*minf(depth,.068)
func clear_contact():
	resting=true
	last_owner=-1
	cushioning=Vector3.ZERO
	surface_flex.fill(.0)
	hinge.resize(15)
	hinge.fill(Quaternion.IDENTITY)
func feel(hit,dt=1./72.):
	var touching=hit.get("type")=="friend" and is_instance_valid(hit.obj) and hit.id in ["hair","head","cheek","ear"]
	var k=1.-exp(-dt*(87. if touching else 62.))
	var center=Vector3.ZERO
	var axis=Basis.IDENTITY
	var radii=Vector3.ONE
	var shift=Vector3.ZERO
	if touching:
		var actor=hit.obj.actor
		var world=actor.skull_global()
		if last_owner!=hit.obj.uid:clear_contact()
		last_owner=hit.obj.uid
		resting=false
		center=world.origin
		axis=world.basis.orthonormalized()
		radii=actor.shell_radius*world.basis.get_scale()
		# Take a support point on the palm and one on each articulated finger.
		var at=glove.global_transform
		shift=_rubber(center,axis,radii,at*Vector3(.0,-.006,-.028),.0148)
		var normal=shift*shift.length()
		for j in 5:
			var tip=landmark(j)
			var corr=_rubber(center,axis,radii,tip,.0067)
			if corr.length_squared()>shift.length_squared():shift=corr
			var joint=_rubber(center,axis,radii,landmark(j,1),.0094)
			if joint.length_squared()>shift.length_squared():shift=joint
			normal+=joint*joint.length()*.741+corr*corr.length()
			if j<4:
				var push=corr.dot(at.basis.y)
				var curl=clampf(-push*3.62,-.084,.124)
				surface_flex[j]=lerpf(surface_flex[j],curl,k)
		if normal.length_squared()>.000000000001:shift=normal.normalized()*minf(shift.length(),SOFT_TRAVEL)
		else:shift=shift.limit_length(SOFT_TRAVEL)
	else:
		surface_flex.fill(.0)
		if resting:return
	cushioning=cushioning.lerp(shift,k)
	if not touching and cushioning.length_squared()<.0000001:
		clear_contact()
		return
	glove.global_position+=cushioning
	# Solve from proximal to distal. Joint rotations are local, bone lengths stay fixed.
	var xf=rig.global_transform
	for j in 5:
		for seg in 3:
			var idx=joints[j][seg]
			var key=j*3+seg
			var corr=Quaternion.IDENTITY
			if touching:
				var tip=landmark(j)
				var dp=_rubber(center,axis,radii,tip,.0072)
				if dp.length_squared()>.00000021:
					var bone=xf*rig.get_bone_global_pose(idx)
					var q=bone.basis.orthonormalized().get_rotation_quaternion()
					var to_end=tip-bone.origin
					# A near axial push would shorten the segment. Absorb that
					# component with extra joint flexion instead of stretching it.
					var axial=-to_end.normalized().dot(dp.normalized())
					var slide=dp*(1.+1.13*smoothstep(.29,.956,axial))
					var target=to_end+slide.limit_length(to_end.length()*.619)
					if target.length_squared()>.000016:
						var rotation=Quaternion(to_end.normalized(),target.normalized())
						var delta=rotation.get_angle()
						var limit=[.226,.258,.164][seg] if j!=4 else .146
						if delta>.0001 and delta<2.71:
							var weight=minf([.721,.841,.863][seg],limit/delta)
							corr=(q.inverse()*Quaternion.IDENTITY.slerp(rotation,weight)*q).normalized()
			hinge[key]=hinge[key].slerp(corr,k).normalized()
			if hinge[key].w<.9999998:
				rig.set_bone_pose_rotation(idx,(rig.get_bone_pose_rotation(idx)*hinge[key]).normalized())
func _fingers(dt:float):
	for j in 4:
		var speed=[26.7,23.8,22.2,20.4][j] if placement<.53 else 28.1
		curve[j]=lerpf(curve[j],curl_target[j],1.-exp(-dt*speed))
		var u=curve[j]
		var angle=mirror*SPLAY[j]
		var x=Basis(Vector3.UP,angle)*Vector3.RIGHT
		var inward=-angle*smoothstep(.1,.792,u)*.81+mirror*(.042-j*.019)*u
		var joint=joints[j]
		var base=1.283+.095*j/3.
		var rest=clampf((u-.04)*1.042,.0,1.)
		rig.set_bone_pose_rotation(joint[0],Quaternion(Vector3.UP,inward)*Quaternion(x,-u*base))
		rig.set_bone_pose_rotation(joint[1],Quaternion(x,-rest*(1.667-.026*j)))
		rig.set_bone_pose_rotation(joint[2],Quaternion(x,-rest*(.914+.033*j)))
func _thumb(dt:float,loc:Vector2,on:float,raised:float,handle:bool):
	station=station.lerp(loc,1.-exp(-dt*18.4))
	contact=lerpf(contact,on,1.-exp(-dt*23.))
	thumb_raised=lerpf(thumb_raised,raised,1.-exp(-dt*19.))
	var axes=Vector3(mirror,1.,1.)
	var start=tip_offsets[4].normalized()
	# Root abduction, opposition at MCP, independent flexion at the IP.
	var root=Vector3(-.755,-.326,-.612)
	var middle=Vector3(-.581,-.344,-.732)
	var end=Vector3(-.415,-.313,-.846)
	var q=station.x
	var t=station.y
	var close=clampf(pinch*(1.-thumb_raised),.0,1.)
	var anchor=Vector3(-.481+.258*q,-.678+.051*t,-.549-.247*t)
	var link=Vector3(.142+.483*q,-.53+.114*t,-.84-.228*t)
	var pad=Vector3(.693+.291*q-.165*t,-.175+.156*t,-.679+.258*q-.201*t)
	var fist=smoothstep(.55,1.,close)
	if not handle:
		anchor=anchor.lerp(Vector3(-.62+.193*q,-.777,-.307-.227*t),fist)
		link=link.lerp(Vector3(.211+.346*q,-.852-.071*q,-.567-.177*t),fist)
		pad=pad.lerp(Vector3(.9+.121*q,-.394+.097*q,-.271-.237*t),fist)
	else:
		anchor=anchor.lerp(Vector3(-.66,-.64,-.38),.445)
		link=link.lerp(Vector3(-.059,-.643,-.742),.385)
		pad=pad.lerp(Vector3(.451,-.141,-.863),.239)
	var against=maxf(contact,close*.935)
	root=root.lerp(anchor,against).lerp(Vector3(-.978,-.168,.126),thumb_raised)
	middle=middle.lerp(link,against).lerp(Vector3(-.993,-.134,-.053),thumb_raised)
	end=end.lerp(pad,against).lerp(Vector3(-.952,-.085,-.256),thumb_raised)
	var arc=4.*thumb_raised*(1.-thumb_raised)
	middle.y-=.233*arc
	root.y-=.124*arc
	var prev=Quaternion.IDENTITY
	var dirs=[root,middle,end]
	for j in 3:
		var aim=(dirs[j]*axes).normalized()
		var g=Quaternion(start,aim)*Quaternion(start,mirror*.59*against)
		rig.set_bone_pose_rotation(joints[4][j],(prev.inverse()*g).normalized())
		prev=g

func update_hand(t:Transform3D,grabbed:bool,click:bool,has_object:bool,dt:float,pose="",squeeze=-1.,press=-1.,keys={}):
	visible=true
	var hold=Grip.POSES.get(pose)
	var g=clampf(squeeze if squeeze>=.0 else 1. if grabbed else .0,.0,1.)
	var a=clampf(press if press>=.0 else 1. if click else .0,.0,1.)
	var index_near=keys.get("trigger_touch",false) or a>.013 or click
	var ax=keys.get("ax_touch",false) or keys.get("a",false)
	var by=keys.get("by_touch",false) or keys.get("b",false)
	var stick=keys.get("primary_touch",false) or keys.get("stick",false)
	var roll=keys.get("axis",Vector2.ZERO)
	stick=stick or roll.length()>.116
	var thumb_contact=ax or by or stick
	var loc=Vector2(-.453,.284)+Vector2(-mirror*roll.x,roll.y)*.35 if stick else Vector2(.413,.547) if by else Vector2(.768,-.459) if ax else Vector2.ZERO
	placement=lerpf(placement,1. if hold!=null else .0,1.-exp(-dt*21.))
	var amount=hold[0] if hold!=null else g
	pinch=lerpf(pinch,amount,1.-exp(-dt*19.4))
	button=lerpf(button,a,1.-exp(-dt*24.8))
	var rest=.063*(1.-g)
	curl_target[0]=maxf(rest,.238 if index_near else .0)+.762*a
	for j in range(1,4):
		var rest_cur=[.0,.128,.171,.223][j]
		curl_target[j]=lerpf(rest_cur,1.,clampf(g*(.969+j*.023)+.026*a,.0,1.))
	for j in 4:
		curl_target[j]=clampf(curl_target[j]+surface_flex[j]*(1.-curl_target[j]),.0,1.)
	if hold!=null:
		for j in 4:
			curl_target[j]=clampf(amount+.027*(j-1)+(.093*a if j==0 else .0),.076,.961)
		if pose=="friend":
			curl_target[0]=.117+.131*g+.421*a
			for j in range(1,4):curl_target[j]=.133+.203*g+.036*j
	var catch_time=keys.get("catch_progress",-1.)
	if hold==null and not click and keys.get("target_lock",false):
		# As the user locks a target, keep the index extended while
		# closing the remaining fingers and setting the thumb.
		curl_target[0]=.126 if not index_near else .248
		for j in range(1,4):curl_target[j]=.459+.084*j
		thumb_contact=true
	if hold==null and catch_time>=.0:
		var release=1.-smoothstep(.0,.247,catch_time)
		var catch=smoothstep(.747,1.,catch_time)
		for j in 4:curl_target[j]=.047+.029*j+release*(.17+.094*j)+catch*(.111+.038*j)
		thumb_contact=catch>.6
	if keys.get("two_fingers",false) and hold==null:
		curl_target[0]=.027
		curl_target[1]=.038
		curl_target[2]=.891
		curl_target[3]=.948
		thumb_contact=true
	var f=1. if hold!=null else 1. if thumb_contact else .0
	var raised=(1.-smoothstep(.137,.614,a))*smoothstep(.413,.968,g) if hold==null and not thumb_contact and catch_time<.0 else .0
	glove.global_transform=Transform3D(t.basis*Basis(Vector3.FORWARD,mirror*1.477),t.origin)
	_fingers(dt)
	_thumb(dt,loc,f,raised,hold!=null)

func draw_path(points:PackedVector3Array,ok:bool,view:Vector3):
	halo.visible=ok
	track.visible=points.size()>=2
	if points.size()<2:return
	halo.global_position=points[-1]+Vector3.UP*.009
	var col=Color("91FFDC") if ok else Color("FFA782")
	accent.albedo_color=col
	chalk.albedo_color=Color(col,.761)
	stream.clear_surfaces()
	stream.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in range(points.size()):
		var p=points[i]
		var right=(p-view).cross(points[mini(points.size()-1,i+1)]-points[maxi(0,i-1)]).normalized()
		for mult in [-1.,1.]:stream.surface_add_vertex(p+right*.006*mult)
	stream.surface_end()
func hide_path():
	if track:
		track.visible=false
		halo.visible=false

