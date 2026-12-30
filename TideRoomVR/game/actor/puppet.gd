extends Node3D
const Springs=preload("res://actor/response.gd")
const Poses=preload("res://actor/retarget.gd")
var model:Node3D
var wardrobe
var coat
var clothing_lod=0
var local_faces=[]
var blue_level=-1
var view_distance=-1.
var sk:Skeleton3D
var player:AnimationPlayer
var expression:MeshInstance3D
var lids:MeshInstance3D
var speech_mesh:MeshInstance3D
const TINT=preload("res://actor/mio_colors.gd").TINT
var springs=Springs.new()
var balance=preload("res://actor/balance.gd").new()
var ears=[]
var head_unroll=Basis.IDENTITY
var drops=preload("res://actor/dewdrops.gd").new()
var native_faces=preload("res://actor/blue_layer.gd").new()
var surfaces=preload("res://interaction/surfaces.gd").new()
var shell_offset=Vector3.ZERO
var shell_radius=Vector3.ONE
var kind=0
var height=1.1
var ratio=1.
var now=""
var clip_scale=1.
var phase=0.
var base_morph:PackedFloat32Array=[]
var index={}
var forced={}
var face_weight=0.
var face_goal=0.
var face_left=-1.
var open_eyes=true
var eye_until=2.1
var blink=0.
var lip=0.
var voiced=-1.
var viseme=PackedFloat32Array()
var faces=preload("res://actor/face_layers.gd").new()
var head_idx=-1
var left_idx=-1
var right_idx=-1
var tail_idx=-1
var ear_idx=[]
var relax=0.
var sleeping=false
var held=false
var hand_item:Node3D
var cuddle_prop="whale"
var hand_name=""
var second_item:Node3D
var utensil_tip=Vector3.ZERO
var hand_keys=[]
var cup_ears=[]
var handle_grip=Vector3.ZERO
var action_cycle=0.
var prop_get:Callable
var old_motion=""
var emoting=""
var contact_plane=Vector2.ZERO
var layers_3d=[]
func ground_plane(h):
	var data=Vector2(h,height) if h>-.1 else Vector2.ZERO
	if contact_plane==data:return
	contact_plane=data
	for ob in layers_3d:ob.set_instance_shader_parameter("contact_plane",data)
var seeded=RandomNumberGenerator.new()

func setup(library,variant:int,size_m:float,id:int):
	wardrobe=library
	kind=variant if library.models.size()>variant else 0
	model=library.create(kind)
	seeded.seed=1061+id*3397
	phase=seeded.randf_range(0.,6.25)
	name="Puppet"
	add_child(model)
	apply_height(size_m)
	sk=model.find_children("*","Skeleton3D",true,false)[0]
	player=model.find_children("*","AnimationPlayer",true,false)[0]
	player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.active=true
	for m in model.find_children("*","MeshInstance3D",true,false):
		layers_3d.append(m)
		if m.mesh.get_blend_shape_count()>5:
			if kind==0 and "Lids" in m.name:lids=m
			elif kind==0 and "Speech" in m.name:speech_mesh=m
			else:expression=m
		elif kind==0:coat=m
	if kind==0:
		local_faces=[expression.mesh,lids.mesh,speech_mesh.mesh]
		if wardrobe.quality==0:change_detail(1)
	for i in range(expression.mesh.get_blend_shape_count()):
		index[str(expression.mesh.get_blend_shape_name(i))]=i
	base_morph.resize(index.size())
	head_idx=sk.find_bone("head" if kind else "Head")
	# The two skeletons have different bind axes and different skulls. Measurements
	# come from skinned vertices in the unrotated space of the head joint.
	head_unroll=sk.get_bone_global_rest(head_idx).basis.orthonormalized().transposed()
	for side in [".L",".R"]:
		var list=[]
		var labels=["ErDuo"+side+".001","ErDuo"+side+".002","ErDuo"+side+".003"] if kind else ["EarFin"+side,"EarFinTip"+side]
		for label in labels:
			var b=sk.find_bone(label)
			if b>=0:list.append(b)
		ears.append(list)
	shell_offset=Vector3(.0,.173,-.063) if kind else Vector3(.0,.196,-.053)
	shell_radius=Vector3(.299,.276,.278) if kind else Vector3(.329,.303,.329)
	left_idx=sk.find_bone("hand.L" if kind else "Hand.L")
	right_idx=sk.find_bone("hand.R" if kind else "Hand.R")
	tail_idx=sk.find_bone("WeiBa.003" if kind else "Tail.04")
	ear_idx=[sk.find_bone("ErDuo.L" if kind else "EarFin.L"),sk.find_bone("ErDuo.R" if kind else "EarFin.R")]
	for side in [".L",".R"]:
		var row=PackedInt32Array()
		for joint in (["hand","index_proximal","little_proximal","middle_intermediate","thumb_distal"] if kind else ["Hand","Index.01","Little.01","Middle.02","Thumb.03"]):
			row.append(sk.find_bone(joint+side))
		hand_keys.append(row)
	if kind:native_faces.setup(self)
	springs.setup(sk,kind==1)
	balance.setup(sk,kind==1)
	eye_until=seeded.randf_range(1.3,4.7)
	perform("Idle",0.)
	player.seek(phase*.54,true)
	player.advance(0.)
	springs.solve(.001,Vector3.ZERO,0.,Vector3.ZERO,phase,false,0)
	_remember()

func detail(lod):
	# Small overlap between bands keeps a resting avatar on one mesh when
	# the observer's head moves around the threshold. Facial meshes never swap.
	var q=wardrobe.quality
	var r=view_distance/maxf(.56,ratio)
	if r<.0:
		if lod==0:return 1 if q==0 else 0
		return 1 if q>0 and lod==1 else 2
	var hd=[.0,1.82,3.53][q]+(.162 if clothing_lod==0 else -.081)
	var near_limit=[1.327,4.05,6.03][q]+(.172 if clothing_lod<2 else -.113)
	if q==0 and not held:
		var limit=(1.794 if wardrobe.crowd_size>4 else 2.352)+(-.137 if clothing_lod==3 else .135)
		if r>limit:return 3
	if r>near_limit and not held:return 2
	if q>0 and (r<=hd or held):return 0
	return 1

func change_detail(level):
	if kind!=0 or coat==null or clothing_lod==level:return
	var paint=coat.get_surface_override_material(0)
	if (level==3)!=(clothing_lod==3):
		var n=0
		for m in [expression,lids,speech_mesh]:
			var shader=m.get_surface_override_material(0)
			var sample=PackedFloat32Array()
			for b in m.mesh.get_blend_shape_count():sample.append(m.get_blend_shape_value(b))
			m.mesh=wardrobe.crowd[1+n] if level==3 else local_faces[n]
			m.set_surface_override_material(0,shader)
			for b in sample.size():m.set_blend_shape_value(b,sample[b])
			n+=1
	coat.mesh=wardrobe.crowd[0] if level==3 else [wardrobe.body_full,wardrobe.body_light,wardrobe.body_far][level]
	coat.set_surface_override_material(0,paint)
	clothing_lod=level

func apply_height(h):
	height=clampf(h,.44,1.58)
	ratio=height/(.9724 if kind else 1.09704)
	scale=Vector3.ONE*ratio

func perform(clip:String,fade=.22,rate=1.,restart=false):
	if not player.has_animation(clip):clip="Idle"
	player.speed_scale=rate
	if now==clip and not restart:return
	old_motion=now
	now=clip
	if restart and old_motion==now:player.seek(0.,true)
	player.play(clip,fade)
	_update_item()

func _update_item():
	var key={"Read":"open_book","Drink":"mug","Snack":"biscuit","TeaSeat":"mug","MealSeat":"biscuit","Play":"ball","Whisk":"mix_bowl","WaterPlant":"watering","FeedFish":"feed","Postcard":"postcard","Cuddle":cuddle_prop,"Bubbles":"wand"}.get(now,"")
	if held or sleeping:key=""
	if key==hand_name:return
	if is_instance_valid(hand_item):hand_item.queue_free()
	hand_item=null
	cup_ears.clear()
	if is_instance_valid(second_item):second_item.queue_free()
	second_item=null
	hand_name=key
	if not key.is_empty() and prop_get.is_valid():
		hand_item=prop_get.call({"mug":"cup_pair","watering":"pour"}.get(key,key))
		if hand_item:
			add_child(hand_item)
			hand_item.scale=Vector3.ONE*({"ball":.644,"mug":.917,"open_book":.742,"biscuit":.705,"mix_bowl":.801,"watering":1.,"feed":.687,"whale":.395,"star":.413,"ship":.647,"shell":.774,"wand":.551,"postcard":.653}.get(key,1.)*(.92 if kind else 1.))
			hand_item.visible=false
			if key=="mug":
				for s in [1.,-1.]:
					var handle=prop_get.call("cup_grip")
					hand_item.add_child(handle)
					cup_ears.append(handle)
			if key=="mix_bowl":
				second_item=prop_get.call("whisk")
				add_child(second_item)
				second_item.visible=false

# Coordinates are in the rest-sized character space before individual size scaling.
# Use actual metacarpal bases, not a fixed offset from a bent wrist.
func contact_frame(side:int)->Transform3D:
	var k=hand_keys[side]
	var w=sk.get_bone_global_pose(k[0]).origin
	var index=sk.get_bone_global_pose(k[1]).origin
	var little=sk.get_bone_global_pose(k[2]).origin
	var across=(index-little).normalized()*(1. if not side else -1.)
	var center=(index+little)*.5
	var palm=(center-w).cross(across).normalized()
	var reach=across.cross(palm).normalized()
	return Transform3D(Basis(across,reach,-palm),center)
func grip(socket:Transform3D):
	return socket.origin-socket.basis.z*(.0218 if kind else .0197)+socket.basis.y*(.004 if kind else .0025)
func _align_item():
	action_cycle=player.current_animation_position/maxf(.001,player.current_animation_length) if player.is_playing() else .0
	if not is_instance_valid(hand_item):return
	hand_item.visible=true
	var a:Vector3=sk.get_bone_global_pose(left_idx).origin
	var b:Vector3=sk.get_bone_global_pose(right_idx).origin
	var left=contact_frame(0)
	var right=contact_frame(1)
	var center=(left.origin+right.origin)*.5
	var head_frame=sk.get_bone_global_pose(head_idx)*sk.get_bone_global_rest(head_idx).affine_inverse()
	var lips=head_frame*(Vector3(.0,.466,.154) if kind else Vector3(.0,.525,.203))
	var bite=smoothstep(.07,.268,action_cycle)*(1.-smoothstep(.559,.835,action_cycle))
	var p=(a+b)*.5
	var item_rot=Vector3(0.,0.,clampf(atan2(a.y-b.y,maxf(.05,a.x-b.x)),-.25,.25))
	match hand_name:
		"open_book":
			p=center+Vector3(.0,.044,.032)
			item_rot.x=-.517
		"mug":
			p=(grip(left)+grip(right))*.5+Vector3(.0,.013,.052)
			item_rot.x=-.251*bite
			var to_lip=lips+Vector3(.0,-.033,.049)*hand_item.scale.x
			to_lip.z=maxf(to_lip.z,center.z+.036)
			p=p.lerp(to_lip,bite)
			p.z+=bite*.004
		"biscuit":
			p=center+Vector3(0.,-.008,.01)
			item_rot.x=1.712+.481*bite
			var offset=Basis(Vector3.RIGHT,item_rot.x)*Vector3(0.,-.012,-.071)*hand_item.scale.x
			p=p.lerp(lips-offset+Vector3(.0,-.003,.004),bite)
		"ball":
			var t=player.current_animation_position/maxf(.001,player.current_animation_length)
			var rise=maxf(0.,sin((t-.092)*2*PI))
			p+=Vector3(.008*cos(t*TAU),.036+rise*.304,.084+.117*sin(sqrt(rise)*1.51))
			item_rot.x=t*TAU*2.
		"mix_bowl":
			var r=hand_item.scale.x
			p=left.origin+Vector3(-.102*r-.003,-.048*r,.028)
			item_rot.z=.026*sin(action_cycle*TAU)
			second_item.visible=true
			var turn=action_cycle*TAU*4.
			var goal=p+Vector3(.029*cos(turn),-.003,.029*sin(turn))
			handle_grip=grip(right)
			var v=handle_grip-goal
			var span=v.length()
			var shaft=Basis(Quaternion(Vector3.UP,v.normalized()))
			var size=clampf(span/.143,.458,1.32)
			second_item.transform=Transform3D(shaft,handle_grip-shaft.y*(.029*size))
			second_item.scale=Vector3(.738,size,.738)
		"watering":
			var k=smoothstep(.11,.34,action_cycle)*(1.-smoothstep(.626,.868,action_cycle))
			var left_hold=grip(left)
			var right_hold=grip(right)
			p=(left_hold+right_hold)*.5
			var axis=(left_hold-right_hold).normalized()
			var front=axis.cross(Vector3.UP).normalized()
			item_rot=(Basis(axis,front.cross(axis),front)*Basis(Vector3.RIGHT,.687*k)).get_euler()
		"feed":
			p=left.origin+Vector3(-.041,-.016,.009)
			item_rot=Vector3(.061,.065,.102)
		"postcard":
			p=center+Vector3(.0,.017,.008)
			item_rot.x=.391
		"star","ship","shell":
			p=center+Vector3(.0,.0,.046)
			item_rot=Vector3(1.311 if hand_name=="star" else .212,-.071,.07*cos(action_cycle*TAU))
		"whale":
			p=center+Vector3(.002,-.005,.059)
			item_rot=Vector3(.19,-.121,.077*cos(action_cycle*TAU))
		"wand":
			handle_grip=grip(right)
			p=handle_grip
			item_rot=Vector3(.659,-.084,-.307)
	hand_item.position=p
	hand_item.rotation=item_rot
	if hand_name=="watering":utensil_tip=hand_item.to_global(Vector3(-.074,-.029,.251))
	if hand_name=="mug":
		for i in cup_ears.size():
			var side0=1. if not i else -1.
			var point=hand_item.transform.affine_inverse()*grip(left if not i else right)
			var socket=Vector3(.034*side0,-.004,-.02)
			var direction=point-socket
			var axis=direction.normalized()
			var across=Vector3.UP.cross(axis).normalized()
			var offset=Basis(across,axis.cross(across),axis*maxf(.5,direction.length()/.04))
			cup_ears[i].transform=Transform3D(offset,socket)
	if hand_name=="wand":utensil_tip=hand_item.to_global(Vector3(.0,.166,.0))

func emote(id:String,duration=2.5,strength=1.):
	if id=="" or id=="Neutral":
		face_goal=0.
		face_left=0.
		emoting=""
		return
	if not faces.styling.is_empty():faces.style_left=0.
	if emoting!=id:
		if kind:face_weight=0.
		elif not faces.exact:faces.start_blend()
	if id=="Blink" and duration>0. and not faces.exact:
		duration=.128
		strength=1.
	emoting=id
	forced=Poses.FACE.get(id,{}) if kind else {id:1.}
	face_goal=clampf(strength,0.,1.)
	face_left=duration
	open_eyes=id not in ["Happy","Laugh","Content","Sleep","Joy","Blink","Wink_L","Wink_R","WinkPlay","Sob","Yawn","SmileLids"]

func _remember():
	for i in range(base_morph.size()):base_morph[i]=expression.get_blend_shape_value(i)
func _restore():
	for i in range(base_morph.size()):
		if expression.get_blend_shape_value(i)!=base_morph[i]:expression.set_blend_shape_value(i,base_morph[i])
func _face(dt,talking:bool):
	if kind==0 and lids and speech_mesh:
		faces.update(self,dt,talking)
		return
	_remember()
	if face_left>0.:
		face_left-=dt
		if face_left<=0.:face_goal=0.
	face_weight=move_toward(face_weight,face_goal,dt*(7.8 if open_eyes else 12.9))
	var mix_amt=face_weight*face_weight*(3.-2.*face_weight)
	var blink_name="blink" if kind else "Blink"
	var mouth_name="aa" if kind else "AA"
	var closed=0.
	for name in (["blink","happy","blinkLeft","blinkRight"] if kind else ["Happy","Laugh","Joy","Content","Blink","Sleep","Wink_L","Wink_R","Yawn"]):
		if index.has(name):closed+=base_morph[index[name]]
	var i_blink=index[blink_name]
	var i_lip=index[mouth_name]
	if mix_amt>.001:
		for i in range(base_morph.size()):
			if base_morph[i]>.001:expression.set_blend_shape_value(i,base_morph[i]*(1.-mix_amt))
		for n in forced:
			if n in index:
				var j=index[n]
				expression.set_blend_shape_value(j,lerpf(base_morph[j],forced[n],mix_amt))
		if not open_eyes:closed=lerpf(closed,1.,mix_amt)
	eye_until-=dt
	if eye_until<-.156:eye_until=seeded.randf_range(2.26,6.13)
	if eye_until<0. and closed<.05 and (not sleeping):
		blink=smoothstep(0.,.061,-eye_until)*(1.-smoothstep(.073,.156,-eye_until))
		if blink>.0:
			var amt=minf(blink,1.-closed)
			if mix_amt>.0:
				for n in forced:
					if n in index and n!=blink_name:
						var idx=index[n]
						expression.set_blend_shape_value(idx,expression.get_blend_shape_value(idx)*(1.-amt*.77))
			expression.set_blend_shape_value(i_blink,amt)
	if sleeping and relax>.72:
		for i in range(base_morph.size()):
			if i!=i_blink:expression.set_blend_shape_value(i,0.)
		expression.set_blend_shape_value(i_blink,1.)
	lip=move_toward(lip,1. if talking and not sleeping else 0.,dt*9.)
	if voiced>=0. and not sleeping and closed<.49:
		var width=(.324 if kind else .363)*(1.-.45*mix_amt)
		expression.set_blend_shape_value(i_lip,clampf(.014+voiced*width,0.,.38))
	elif lip>0. and (now!="Talk" or mix_amt>.3) and closed<.4:
		var openness=(.075+.097*sin(phase*15.)+.217*abs(cos(phase*10.86)))*lip
		expression.set_blend_shape_value(i_lip,clampf(openness,0.,.39))
	# Avoid half-closed, washed-out eyes when a handheld pose crossfades with a VRM preset.
	if kind:
		var j=index["happy"]
		var happy=expression.get_blend_shape_value(j)
		var shut=expression.get_blend_shape_value(i_blink)
		if happy+shut>.66:
			var amount=smoothstep(.58,.89,happy+shut)
			var adjusted=clampf(lerpf(happy+shut,1.,amount),.0,1.)
			expression.set_blend_shape_value(j,adjusted*happy/maxf(.001,happy+shut))
			expression.set_blend_shape_value(i_blink,adjusted*shut/maxf(.001,happy+shut))

	if kind and voiced>=.0 and viseme.size()==6 and not sleeping:
		var names=["aa","ee","ih","oh","ou"]
		for j in names.size():
			if index.has(names[j]):
				var k=index[names[j]]
				var w=expression.get_blend_shape_value(k)
				# Keep the original VRM's expressive range for its own expression clips.
				var talk=clampf(viseme[j]*voiced*.57,.0,.50)
				expression.set_blend_shape_value(k,minf(.70,w*(.12 if j==0 else .68)+talk))

func _color_face():
	var color=Vector4(.18,0.,0.,0.)
	for n in index:
		var v=expression.get_blend_shape_value(index[n])
		if v>.0001 and n in TINT:
			var a=TINT[n]
			color.x+=(a[0]-.18)*v
			color.y+=a[1]*v
			if n in ["Spark","Glint","Wonder","Love","Starry","Resolve"]:color.z+=v
			if n in ["Hurt","Cry","Sob","Tears","Wet"]:color.w+=v
	color=faces.tint(color.clamp(Vector4.ZERO,Vector4.ONE))
	for ob in [lids,expression,speech_mesh]:
		ob.set_instance_shader_parameter("emotion",color)
func point(bone_index:int,offset=Vector3.ZERO):
	return sk.global_transform*(sk.get_bone_global_pose(bone_index)*offset)
func face_center():
	return point(head_idx)+global_basis*Vector3(0.,.106 if kind else .087,.149)
func crown():
	return point(head_idx)+global_basis*Vector3(0.,.36 if kind else .4,-.058)
func tail():
	return point(tail_idx)
func hands():
	return [point(left_idx),point(right_idx)]
func skull_global()->Transform3D:
	var at=sk.global_transform*sk.get_bone_global_pose(head_idx)
	at.basis=at.basis*head_unroll
	at.origin+=at.basis*shell_offset
	return at
func contact_area(hand:Vector3):
	surfaces.prepare(self)
	var contact=surfaces.surface(hand,.019)
	return [contact.id,contact.side] if not contact.is_empty() else []

func step(dt:float,speed:Vector3,yaw:float,aim:Vector3,attention:float,talking:bool,lod:int):
	if kind==0:change_detail(detail(lod))
	elif wardrobe.generated_surfaces>0:
		var r=view_distance/maxf(.56,ratio)
		var level=0 if wardrobe.quality>0 or held or r<1.34 else (2 if r>2.357 else 1)
		if level!=blue_level:
			blue_level=level
			for m in layers_3d:
				if m!=expression:m.lod_bias=[2.2,.126,.061][level]
	phase+=dt
	balance.clear()
	springs.clear_offsets()
	_restore()
	player.advance(dt)
	var gaze=Vector3.ZERO
	if attention>.001 and not sleeping and now not in ["Spin","Jump","Cry"]:
		var to_player=Basis(Vector3.UP,-yaw)*(aim-face_center())
		var yaw_target=atan2(to_player.x,to_player.z)
		var weight=attention*(1.-smoothstep(1.31,2.283,absf(yaw_target)))
		var pitch_target=-atan2(to_player.y,Vector2(to_player.x,to_player.z).length())
		gaze=Vector3(clampf(pitch_target,-.272,.18),clampf(yaw_target,-.465,.465),-.041*sin(phase*.91))*weight
	gaze+=Vector3(.008*sin(phase*1.13),.012*cos(phase*1.43),.012*sin(phase*.831)) if not sleeping else Vector3.ZERO
	if not kind and not faces.exact:
		faces.follow=faces.follow.lerp(Vector2(gaze.y*1.19,gaze.x*1.4),1.-exp(-dt*19.))
	springs.solve(dt,speed,yaw,gaze,phase,held,lod)
	_face(dt,talking)
	if kind:native_faces.apply(self,dt,gaze,talking)
	_align_item()

