extends Node3D
## OpenXR and desktop control layer. Tracking is independent of game time.
const Floor=preload("res://house/floor_map.gd")
const Palm=preload("res://xr/palm.gd")
const START=Vector2(.0,2.223)
const FIRST_PITCH=-.18
const VIEWPOINTS=[
	["客厅",Vector2(.0,2.223),Vector3(.0,.809,-.238)],
	["落地窗",Vector2(-1.028,-3.388),Vector3(-.13,1.221,-7.)],
	["厨房",Vector2(-3.841,-.218),Vector3(-4.934,.782,-2.416)],
	["书角",Vector2(3.63,-.167),Vector3(5.524,.962,-2.942)],
	["水族箱",Vector2(-4.211,1.2),Vector3(-6.36,1.28,3.04)],
	["卧室",Vector2(4.791,.495),Vector3(4.8,.885,3.1)],
	["玄关",Vector2(.737,1.943),Vector3(.0,1.08,4.75)],
	["海风露台",Floor.DECK_EYE,Vector3(-1.13,.25,-24.)]]
var xr
var vr=false
var simulated=false
const Swipe=preload("res://xr/swipe.gd")
var swipe=[Swipe.new(),Swipe.new()]
var swipe_enabled=true
var sleeves=true
var mount=preload("res://xr/mount.gd").new()
var origin:Node3D
var camera:Camera3D
var view
var touch
var home
var nav
var family
var setup_done=false
var aim_nodes=[]
var grip_nodes=[]
var hand_mesh=[]
var cache=[{},{}]
var joystick=[Vector2.ZERO,Vector2.ZERO]
var previous=[{},{}]
var joy_seen=[false,false]
var motion=Vector2.ZERO
var yaw=.0
var pitch=FIRST_PITCH
var crouch=false
var look_sensitivity=.00214
var height=1.27
var speed=1.39
var snap_angle=30.
var locked_turn=false
var hop=false
var destination=null
var smooth_move=true
var seated_boost=.0
var teleport_valid=false
var turn_smooth=false
var turn_cooldown=.0
var disable_movement=false
var marker=Vector2.ZERO
var start_calibration=true
var initial_ok=.0
var last_tracking=[.0,.0]
var is_listening=false
var left_select=false
var active_hand=1
var focus_present=true
var has_input=true
var calm=false
var view_adjust=0.
var reach_height=.0
var simple_mode=false
var motion_off=false
var last_world=Vector2.ZERO
var overlay_enabled=true
var desktop_view=false
var inspecting=false
var jumps=0
var detail=2
signal action(id,down)
signal notice(message)
signal teleported(pos)
signal tracking(status)

static func boot(viewport:Viewport,level:int):
	var iface=XRServer.find_interface("OpenXR")
	if not iface or not iface.is_initialized():return null
	if level==0:
		if iface.has_method("set_render_target_size_multiplier"):iface.set_render_target_size_multiplier(.799 if OS.has_feature("android") else .84)
		var fixed=iface.has_method("is_foveation_supported") and iface.is_foveation_supported()
		if fixed:
			viewport.vrs_mode=Viewport.VRS_XR
			iface.set_foveation_level(3 if OS.has_feature("android") else 2)
			iface.set_foveation_dynamic(not OS.has_feature("android"))
		print("TIDE_RENDER fixed_supported=",fixed," level=",iface.get_foveation_level() if fixed else 0," ratio=",iface.get_render_target_size_multiplier())
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	return iface

func create_view(iface=null,test_vr=false):
	name="Visitor"
	xr=iface
	simulated=test_vr
	vr=iface!=null or simulated
	origin=XROrigin3D.new() if xr else Node3D.new()
	add_child(origin)
	origin.name="Origin"
	origin.position=Floor.space(START)
	camera=XRCamera3D.new() if xr else Camera3D.new()
	camera.near=.033
	camera.far=143.
	camera.fov=67.
	origin.add_child(camera)
	camera.current=true
	if xr:origin.current=true
	if not xr:camera.position.y=height
func setup(room,people,interactions,iface=null,test_vr=false):
	home=room
	nav=room.nav
	family=people
	touch=interactions
	if not is_instance_valid(camera):create_view(iface,test_vr)
	if xr:
		for s in ["session_focussed","session_visible","session_stopping","pose_recentered"]:
			if xr.has_signal(s):xr.connect(s,_session.bind(s))
	if not xr:camera.position.y=height
	if vr:
		for i in range(2):
			var controller="right_hand" if i else "left_hand"
			var aim=_controller(controller,"aim")
			var grip=_controller(controller,"grip")
			aim_nodes.append(aim)
			grip_nodes.append(grip)
			var visual=Palm.new()
			add_child(visual)
			visual.setup(home,i)
			hand_mesh.append(visual)
		touch.haptic.connect(_pulse)
		if simulated:
			start_calibration=false
			camera.rotation.x=FIRST_PITCH
	else:_align()
	last_world=START
	setup_done=true
	print("Visitor setup ",("OpenXR" if xr else "simulation" if simulated else "desktop")," / ",camera.global_position)
func _controller(hand,pose_id):
	var node=XRController3D.new() if xr else Node3D.new()
	node.name=hand+"_"+pose_id
	if xr:
		node.tracker=hand
		node.pose=pose_id
	origin.add_child(node)
	return node
func _session(id):
	if id=="pose_recentered":recenter()
	elif id=="session_focussed":
		focus_present=true
		tracking.emit(true)
	else:
		on_pause()
		tracking.emit(false)
func _pulse(hand,power,span):
	if xr and hand>=0 and hand<aim_nodes.size() and aim_nodes[hand].get_has_tracking_data():
		aim_nodes[hand].trigger_haptic_pulse("haptic",.0,power,span,.0)
func opened()->bool:return view!=null and view.opened()
func eye():return camera.global_position
func heading():
	var v=Floor.flat(-camera.global_basis.z)
	return v.normalized() if v.length_squared()>.005 else -Floor.flat(origin.global_basis.z).normalized()
func _align():
	origin.rotation.y=yaw
	camera.rotation.x=pitch
func _turn(rad:float):
	if absf(rad)<.00001:return
	var q=Floor.flat(eye())
	origin.rotate_y(rad)
	origin.global_position+=Floor.space(q-Floor.flat(eye()))
	yaw=origin.rotation.y
func recenter():
	if vr:
		var at=nav.nearest(last_world)
		var q=Floor.flat(eye())
		origin.global_position+=Floor.space(at-q)
		origin.position.y=seated_boost
		if view and opened():view.place_panel()
	else:
		height=1.27
		crouch=false
		yaw=.0
		pitch=FIRST_PITCH
		_align()
func move_to(q:Vector2,aim_at=null):
	if touch:touch.stop_retrieval()
	var entry=nav.nearest(q)
	if nav.fits(q,.259):entry=q
	if not nav.fits(entry,.239):return false
	motion=Vector2.ZERO
	var old_eye=eye()
	var old_yaw=origin.rotation.y
	origin.global_position+=Floor.space(entry-Floor.flat(old_eye))
	last_world=entry
	if aim_at is Vector3:
		var dir=(aim_at-eye()).normalized()
		var new_yaw=Floor.yaw(-Floor.flat(dir))
		if not vr:
			yaw=new_yaw
			pitch=asin(clampf(dir.y,-.91,.91))
			_align()
		else:
			var v=heading()
			_turn(wrapf(new_yaw-Floor.yaw(-v),-PI,PI))
	if opened():view.place_panel()
	var delta=Basis(Vector3.UP,origin.rotation.y-old_yaw)
	if touch.holding():touch.transfer(old_eye,eye(),delta)
	family.eye=eye()
	for h in touch.hands:h.active=false;h.v=Vector3.ZERO;h.spin=Vector3.ZERO;h.aim={}
	jumps+=1
	teleported.emit(entry)
	return true
func toggle_deck():
	if Floor.outside(Floor.flat(eye())):
		move_to(Floor.LOBBY,Vector3(.0,.95,.0))
		notice.emit("书角   ·   已回到小屋")
	else:visit(7)
func visit(n):
	var dest=VIEWPOINTS[posmod(n,VIEWPOINTS.size())]
	move_to(dest[1],dest[2])
	notice.emit(dest[0])
func go_near(g):
	if not is_instance_valid(g):return
	var head=g.actor.face_center()
	var aim=Floor.flat(head)
	var start=g.location+Floor.dir(g.rotation.y)*clampf(1.45*g.height,1.175,1.89)
	var best=INF
	var pick=g.location
	var others=family.others(g)
	for p in nav.zone(g.location):
		var d=p.distance_to(aim)
		if d<.99 or d>2.46:continue
		var value=p.distance_to(start)+absf(d-clampf(g.height*1.52,1.2,1.92))
		if value>best:continue
		for other in others:
			if p.distance_squared_to(other)<.357:value+=4.
		if value>=best:continue
		if nav.visible_ray(Floor.space(p,height),head):
			best=value
			pick=p
	if best<INF:move_to(pick,head)
	else:notice.emit("附近有点挤，稍后再试")
func _walk(axis:Vector2,dt,fast=false):
	var facing=heading()
	var target=(facing*axis.y+Vector2(-facing.y,facing.x)*axis.x).limit_length(1.)
	target*=speed*(1.7 if fast else 1.)
	if not vr and crouch:target*=.68
	if opened() or disable_movement or motion_off or (vr and not smooth_move):target=Vector2.ZERO
	motion=motion.move_toward(target,(6.8 if vr else 11.2)*dt)
	var here=Floor.flat(eye())
	if not nav.fits(here,.217):
		if motion.length_squared()<.001:return
		# A player who leans inside an object can always walk out or teleport clear.
		here=nav.nearest(here)
	if motion.length_squared()>.000001:
		var there=nav.slide(here,here+motion*dt,.243)
		there=_personal_space(here,there)
		origin.global_position+=Floor.space(there-Floor.flat(eye()))
		last_world=there
	elif nav.fits(here,.264):last_world=here
func _personal_space(here:Vector2,to:Vector2):
	# Stop ONLY artificial stick motion into the face of another avatar.
	# Real 6DoF movement always remains one-to-one with the headset.
	if not family:return to
	for g in family.guests:
		if g.hold or g.phase=="put" or g.location.distance_squared_to(here)>1.622:continue
		var skull=g.actor.skull_global().origin
		var delta=Floor.flat(skull)-here
		var vertical=absf(skull.y-eye().y)
		var radius=clampf(g.height*.297+.142,.267,.566)
		var lower=clampf(g.height*.202+.146,.231,.441)
		var limit=lerpf(radius,lower,smoothstep(.27,.58,vertical))
		if delta.length()>limit+.13 or delta.length()<.001:continue
		var dir=delta.normalized()
		var desired=to-here
		var inward=dir.dot(desired)
		if inward<=.0:continue
		var fraction=smoothstep(limit-.006,limit+.129,delta.length())
		desired-=dir*inward*(1.-fraction)
		to=nav.slide(here,here+desired,.243)
	return to
func _desktop_tick(dt):
	var delta=Vector2.ZERO
	if not opened() and has_input and not disable_movement:
		delta=Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_W))-float(Input.is_physical_key_pressed(KEY_S)))
		if Input.is_physical_key_pressed(KEY_LEFT):yaw+=1.63*dt
		if Input.is_physical_key_pressed(KEY_RIGHT):yaw-=1.63*dt
		if Input.is_physical_key_pressed(KEY_UP):pitch=clampf(pitch+dt,-1.46,1.42)
		if Input.is_physical_key_pressed(KEY_DOWN):pitch=clampf(pitch-dt,-1.46,1.42)
		_align()
	_walk(delta,dt,Input.is_physical_key_pressed(KEY_SHIFT))
	var low=crouch or (not opened() and Input.is_physical_key_pressed(KEY_CTRL))
	camera.position.y=lerpf(camera.position.y,minf(height*.64,.769) if low else height,1.-exp(-dt*10.1))
	var t=camera.global_transform
	touch.set_ray(touch.hands[1],t,t.origin,-t.basis.z,dt,false,not opened() and has_input)
func _axis(v:Vector2,deadzone=.186):
	if v.length()<=deadzone:return Vector2.ZERO
	return v.normalized()*clampf((v.length()-deadzone)/(1.-deadzone),.0,1.)
func _read_inputs(i):
	if simulated:return
	var ctrl=aim_nodes[i]
	var keys={}
	var good=ctrl.get_has_tracking_data() or grip_nodes[i].get_has_tracking_data()
	if good:
		var t=ctrl.get_float("trigger")
		var s=ctrl.get_float("grip")
		keys["press"]=clampf(t,.0,1.)
		keys["squeeze"]=clampf(s,.0,1.)
		keys["trigger"]=ctrl.is_button_pressed("trigger_click") or t>(.38 if previous[i].get("trigger",false) else .665)
		keys["grip"]=ctrl.is_button_pressed("grip_click") or s>(.375 if previous[i].get("grip",false) else .62)
		keys["a"]=ctrl.is_button_pressed("ax_button")
		keys["b"]=ctrl.is_button_pressed("by_button")
		keys["menu"]=ctrl.is_button_pressed("menu_button")
		keys["stick"]=ctrl.is_button_pressed("primary_click")
		for sensor in ["trigger_touch","ax_touch","by_touch","primary_touch"]:
			keys[sensor]=ctrl.is_button_pressed(sensor)
		joystick[i]=ctrl.get_vector2("primary").limit_length(1.)
	else:joystick[i]=Vector2.ZERO
	cache[i]=keys
	joy_seen[i]=good
func simulate_hand(i:int,aim:Transform3D,grip:Transform3D,inputs:Dictionary,axis=Vector2.ZERO,seen=true):
	if not simulated:return
	aim_nodes[i].global_transform=aim
	grip_nodes[i].global_transform=grip
	cache[i]=inputs
	joystick[i]=axis
	joy_seen[i]=seen
func _down(i,id):return cache[i].get(id,false) and not previous[i].get(id,false)
func _up(i,id):return not cache[i].get(id,false) and previous[i].get(id,false)
func _navigation(dt):
	var right=joystick[1]
	var using=opened() or disable_movement
	turn_cooldown-=dt
	if using:
		hop=false
		motion=Vector2.ZERO
		hand_mesh[1].hide_path()
		return
	_walk(_axis(joystick[0]),dt)
	if not locked_turn and right.y>.671 and absf(right.y)>absf(right.x) and joy_seen[1] and not touch.holding():hop=true
	if hop:
		if right.y<.275 or not joy_seen[1]:
			if joy_seen[1] and teleport_valid and right.y>-.321:move_to(destination)
			hop=false
			hand_mesh[1].hide_path()
			touch.pulse(touch.hands[1],.226,.057)
		else:
			var node=aim_nodes[1]
			_arc(node.global_position,-node.global_basis.z)
		return
	if absf(right.x)<.313:locked_turn=false
	if absf(right.x)>.46 and turn_smooth:
		_turn(-signf(right.x)*smoothstep(.46,1.,absf(right.x))*1.796*dt)
	elif absf(right.x)>.677 and not locked_turn and turn_cooldown<.0:
		locked_turn=true
		turn_cooldown=.244
		_turn(-signf(right.x)*deg_to_rad(snap_angle))
		touch.pulse(touch.hands[1],.077,.021)
	if touch.has_hold(touch.hands[1]) and absf(right.y)>.38:
		touch.extend(touch.hands[1],right.y*dt*.872)
func _arc(o:Vector3,d:Vector3):
	var list=PackedVector3Array([o])
	var v=d*4.37+Vector3.UP*1.07
	teleport_valid=false
	for i in range(1,28):
		var t=.049*i
		var p=o+v*t+Vector3.DOWN*4.68*t*t
		if not nav.visible_ray(list[-1],p,.0):
			list.append(p)
			break
		if p.y<=.04:
			p=p.lerp(list[-1],clampf((.04-p.y)/maxf(.001,list[-1].y-p.y),.0,1.))
			destination=Floor.flat(p)
			p.y=nav.floor_y(destination)+.014
			list.append(p)
			teleport_valid=nav.fits(destination,.251) and destination.distance_to(Floor.flat(eye()))>.314
			for g in family.guests:
				if not g.hold and g.location.distance_to(destination)<.314*g.height+.187:teleport_valid=false
			break
		list.append(p)
	hand_mesh[1].draw_path(list,teleport_valid,eye())

func _tracked(i,dt):
	var h=touch.hands[i]
	var proxy=hand_mesh[i]
	if not joy_seen[i]:
		h.magnet.cancel(touch,"untracked")
		if view and opened() and view.has_method("clear_finger"):view.clear_finger(i)
		h.intent.reset()
		swipe[i].reset()
		swipe[i].used=true
		swipe[i].by_grip=true
		swipe[i].slow=.0
		last_tracking[i]-=dt
		if proxy.visible:proxy.clear_contact()
		proxy.sleeve.rest()
		proxy.grip_correction=Vector3.ZERO
		proxy.visible=false
		if last_tracking[i]<.0 and (h.active or touch.has_hold(h)):
			if touch.has_hold(h):touch.release(h,false)
			else:
				h.aim={}
				h.let_go=.0
			h.active=false
			h.pressed=false
		if is_listening and (not i or (view and view.mic_down==i)):cancel_voice()
		return
	last_tracking[i]=.32
	var a=aim_nodes[i]
	var g=grip_nodes[i]
	if xr:
		if not a.get_has_tracking_data():a=g
		if not g.get_has_tracking_data():g=a
	var src:Vector3=a.global_position
	var dir:Vector3=-a.global_basis.z
	var keys=cache[i]
	var grab=keys.get("grip",false)
	var trigger=keys.get("trigger",false)
	var ui=opened()
	var grip_frame=mount.apply(i,g.global_transform,dir)
	keys["axis"]=joystick[i]
	var pose=h.item.key if h.item!=null else "friend" if is_instance_valid(h.friend) else ""
	var sq=keys.get("squeeze",.0)
	var pr=keys.get("press",.0)
	var can_swipe=swipe_enabled and not h.magnet.armed and h.magnet.flying==null and not hop and not is_listening and pose=="" and h.intent.pin=="" and h.aim.get("type") not in ["friend","item"]
	if ui and (view.busy() or view.finger_drag[i]!="" or view.focused() or view.page=="service" or view.countdown>.0):can_swipe=false
	if keys.get("a",false) or keys.get("b",false) or joystick[i].length()>.135:can_swipe=false
	var was_ready=swipe[i].lifted
	var summon=swipe[i].sample(grab,trigger,not can_swipe,camera.global_transform,grip_frame,origin.global_transform,dt,ui)
	if swipe[i].lifted and not was_ready:touch.pulse(h,.084,.022)
	keys["two_fingers"]=swipe[i].drawn
	keys["target_lock"]=h.magnet.armed
	keys["catch_progress"]=h.magnet.clock/h.magnet.duration if h.magnet.flying!=null else -1.
	proxy.update_hand(grip_frame,grab,trigger,h.item!=null,dt,pose,
		1. if grab and sq<.01 else sq,1. if trigger and pr<.01 else pr,keys)
	h.intent.inputs(origin.global_transform,trigger or pr>.619,grab or sq>.644)
	var carrying=touch.has_hold(h)
	touch.set_ray(h,grip_frame,src,dir,dt,true,(not ui or carrying) and not hop,proxy.contacts())
	var retrieving=h.magnet.tick(touch,h,dt,eye(),origin.global_transform,grab,_down(i,"grip"),ui or hop or is_listening or swipe[i].drawn or not focus_present)
	if (ui or hop or pose!="") and not proxy.resting:proxy.clear_contact()
	proxy.feel(h.aim,dt)
	if h.rebound.length_squared()>.0000004 and pose=="" and not ui:proxy.glove.global_position+=h.rebound
	if h.item!=null:
		proxy.follow_item(touch.toys.center(h.item)-touch._target(h),dt,true)
	elif proxy.grip_correction!=Vector3.ZERO:proxy.follow_item(Vector3.ZERO,dt,false)
	if sleeves:proxy.sleeve.follow(camera.global_transform,dt)
	else:proxy.sleeve.rest()
	if summon and not touch.has_hold(h) and h.aim.get("type") not in ["friend","item"]:
		active_hand=i
		touch.pulse(h,.223,.044)
		h.grip_window=.0
		action.emit("menu",true)
		return
	if _down(i,"a") or _down(i,"b") or _down(i,"menu") or _down(i,"trigger") or _down(i,"grip"):active_hand=i
	if _up(i,"trigger"):h.pressed=false
	if _up(i,"grip") and touch.has_hold(h):touch.release(h,not ui)
	if _down(i,"menu") or (i==1 and _down(i,"b")):
		action.emit("menu",true)
		return
	if i==0:
		if _down(i,"a") and not is_listening:voice(true)
		if _up(i,"a"):voice(false)
		if _down(i,"b"):action.emit("residents",true)
		if _down(i,"stick"):action.emit("house",true)
	else:
		if _down(i,"a"):action.emit("chat",true)
		if _down(i,"stick") and not hop:action.emit("next",true)
	if opened():
		h.pressed=false
		if carrying or swipe[i].drawn:return
		var t=view.ray(i,src,dir)
		if view.has_method("fingertip") and view.fingertip(i,proxy.landmark(0),proxy.curve[0]<.34 and not trigger,dt):
			touch.pulse(h,.139,.037)
			return
		if _down(i,"trigger") and t>.0:
			view.hit_ray(i)
			touch.pulse(h,.176,.033)
		return
	if hop or retrieving:return
	if _down(i,"grip") and not swipe[i].drawn:h.grip_window=.167
	if grab and not h.intent.trigger and not swipe[i].drawn and h.grip_window>.0 and not touch.has_hold(h):
		if touch.begin(h):h.grip_window=.0
	elif _down(i,"trigger") and (h.item!=null or (not grab and h.aim.get("type")=="site")):touch.press(h)
func _xr_tick(dt):
	if start_calibration:
		if camera.position.y>.29:initial_ok+=dt
		if initial_ok>.12:
			recenter()
			start_calibration=false
	if not focus_present:return
	if absf(origin.position.y-seated_boost)>.0001:origin.position.y=seated_boost
	for i in range(2):_read_inputs(i)
	_navigation(dt)
	if view and opened():view.ray_begin()
	for i in range(2):
		_tracked(i,dt)
		previous[i]=cache[i].duplicate()
	if view and opened():view.ray_end()
	touch.rim.tick(touch,dt)
func on_pause():
	focus_present=false
	cancel_voice()
	if touch:
		touch.release_all()
		for h in touch.hands:
			h.intent.reset()
			h.pressed=false
			h.active=false
	motion=Vector2.ZERO
	hop=false
	if vr:hand_mesh[1].hide_path()
	previous=[{},{}]
func tick(dt):
	if not setup_done:return
	touch.tick(dt)
	touch.hands_active=not opened() and focus_present
	if vr:_xr_tick(dt)
	elif focus_present:_desktop_tick(dt)
func cancel_voice():
	is_listening=false
	if view:view.mic_down=-1
	action.emit("cancel_voice",false)
func voice(on):
	if on==is_listening:return
	is_listening=on
	action.emit("voice",on)
func event(e)->bool:
	if not setup_done or not has_input:return false
	var h=touch.hands[1]
	if e is InputEventKey and not e.echo and not e.pressed and e.keycode==KEY_V and is_listening:voice(false);return true
	if e is InputEventMouseButton and not e.pressed and e.button_index==MOUSE_BUTTON_LEFT:h.pressed=false
	if opened():return false
	if e is InputEventKey and not e.echo:
		match e.keycode:
			KEY_V:voice(e.pressed);return true
			KEY_E:
				if e.pressed:touch.press(h)
				else:h.pressed=false
				return true
		if not e.pressed:return false
		match e.keycode:
			KEY_ESCAPE,KEY_TAB:action.emit("menu",true)
			KEY_F1:action.emit("help",true)
			KEY_SPACE,KEY_Q,KEY_ENTER,KEY_KP_ENTER:action.emit("chat",true)
			KEY_C:crouch=not crouch
			KEY_R:action.emit("residents",true)
			KEY_J:action.emit("diary",true)
			KEY_H:action.emit("house",true)
			KEY_N:action.emit("weather",true)
			KEY_G:touch.begin(h)
			KEY_X:
				if not touch.pc_throw(h,e.shift_pressed):touch.pc_strike(h,e.shift_pressed,e.alt_pressed)
			KEY_T:action.emit("next",true)
			KEY_F:action.emit("call",true)
			KEY_L:action.emit("lights",true)
			KEY_P:action.emit("photo",true)
			KEY_M:action.emit("map",true)
			KEY_B:action.emit("moods",true)
			KEY_HOME:visit(0)
			KEY_O:toggle_deck()
			KEY_F2:action.emit("overlay",true)
			KEY_F5:action.emit("save",true)
			KEY_F11:action.emit("fullscreen",true)
			KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9,KEY_0:action.emit("select"+str(posmod(e.keycode-KEY_1,10)),true)
			_:return false
		return true
	if vr:return false
	if e is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		yaw=wrapf(yaw-e.screen_relative.x*look_sensitivity,-PI,PI)
		pitch=clampf(pitch-e.screen_relative.y*look_sensitivity,-1.49,1.45)
		_align()
		return true
	if e is InputEventMouseButton and e.pressed:
		if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
			return true
		match e.button_index:
			MOUSE_BUTTON_LEFT:touch.press(h)
			MOUSE_BUTTON_MIDDLE:
				if not touch.pc_throw(h,e.shift_pressed):touch.pc_strike(h,e.shift_pressed,e.alt_pressed)
			MOUSE_BUTTON_RIGHT:touch.begin(h)
			MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP:
				var v=1. if e.button_index==MOUSE_BUTTON_WHEEL_UP else -1.
				if touch.has_hold(h):touch.extend(h,.132*v)
				else:height=clampf(height+.079*v,.729,1.819)
			_:return false
		return true
	return false

