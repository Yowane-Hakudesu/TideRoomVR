extends RefCounted
## Remote retrieval of free props. Selection is separate from the actual
## contact map. It can never address a person, station or a menu button.
const Floor=preload("res://house/floor_map.gd")
const Grip=preload("res://xr/hand_fit.gd")
const REACH=3.85
const LOCK=.109
var target=null
var dwell=.0
var wait=.0
var armed=false
var anchor=Vector3.ZERO
var axis=Vector3.ZERO
var aim_up=.0
var age=.0
var flying=null
var start=Vector3.ZERO
var end=Vector3.ZERO
var rot=Basis.IDENTITY
var twist=Basis.IDENTITY
var velocity=Vector3.ZERO
var clock=.0
var duration=.5
var rise=.3
var clearance=.1
var arc_side=Vector3.ZERO
var last=Vector3.ZERO
var rearm=false
var launches=0
var catches=0
var aborted=0
var reason=""
func target_node():
	return target.vis if target!=null and target.hand<0 else null
func clear():
	dwell=.0
	age=.0
	target=null
	armed=false
func cancel(ctx,why="clear",soft=false):
	if armed or flying!=null:
		rearm=true
		reason=why
		aborted+=1
	if flying!=null:
		if flying.hand>=0:
			var v=velocity.limit_length(1.51) if soft else Vector3.ZERO
			ctx.toys.drop(flying,v,Vector3.ZERO)
		flying=null
		wait=.257
	clear()
func _visitor(ctx,a:Vector3,b:Vector3,pad:float):
	for g in ctx.family.guests:
		if not is_instance_valid(g) or not g.visible:continue
		var puppet=g.actor
		var h=puppet.ratio
		var ctr=puppet.skull_global().origin
		var radius=puppet.shell_radius.y*h+pad
		var hit=Geometry3D.get_closest_point_to_segment(ctr,a,b)
		if ctr.distance_squared_to(hit)<radius*radius:return true
		var body=g.position+Vector3.UP*(.277*h)
		var extent=.229*h+pad
		if body.distance_squared_to(Geometry3D.get_closest_point_to_segment(body,a,b))<extent*extent:return true
	return false
func _find(ctx,h,eye:Vector3):
	var min_cost=INF
	var picked=null
	var forward=h.dir
	var hand=h.origin
	# Pointing below the hips or behind the head is not a selection.
	if hand.y<eye.y-.887 or hand.distance_to(eye)>.97:return null
	if (hand-eye).dot(forward)<-.004:return null
	var partner=ctx.hands[1-h.i].magnet
	for it in ctx.toys.items:
		if not ctx.toys.available(it) or (partner.armed and partner.target==it):continue
		if it.rb.linear_velocity.length_squared()>2.1:continue
		var p=ctx.toys.center(it)
		var off=p-hand
		var t=off.dot(forward)
		if t<maxf(.302,it.r+.186) or t>REACH:continue
		var d2=(off-forward*t).length_squared()
		var hot=target==it
		var tolerance=minf(.32,it.r*.831+t*(.073 if hot else .054))
		if d2>tolerance*tolerance:continue
		var cost=sqrt(d2)/tolerance+.076*t-(.179 if hot else .0)
		if cost>=min_cost:continue
		if not ctx.nav.visible_ray(hand,p,.04) or not ctx.nav.visible_ray(eye,p,.052):continue
		if _visitor(ctx,hand,p,.015) or _visitor(ctx,eye,p,.005):continue
		picked=it
		min_cost=cost
	return picked
func _grip(h,it):
	var g={"i":h.i,"item":it,"t":h.t}
	g["rotate"]=Grip.rotation(g)
	return g
func _arc(u):
	return start.lerp(end,u)+(Vector3.UP*rise+arc_side)*(4.*u*(1.-u))
func _blocked(ctx,a,b,u,eye):
	# The takeoff point is frequently a shelf or table. Allow the item to
	# leave its own support vertically. Never move it past a face or wall.
	if not ctx.nav.visible_ray(a,b,.0):return true
	if Geometry3D.get_closest_point_to_segment(eye,a,b).distance_to(eye)<.154+clearance:return true
	if _visitor(ctx,a,b,clearance*.936):return true
	if u>.134 and not ctx.nav.fits(Floor.flat(b),clearance*.82,b.y-clearance*.593):return true
	return b.y<.015 or b.y>3.41
func _launch(ctx,h,eye):
	var it=target
	if not it or not ctx.toys.available(it):return false
	var g=_grip(h,it)
	start=ctx.toys.center(it)
	last=start
	end=Grip.contact(g)
	if end.distance_to(eye)<.177+it.exchange.radius(it) or end.distance_to(start)<.357:return false
	var distance=end.distance_to(start)
	clearance=it.exchange.radius(it)
	var mass=it.rb.mass
	var spread=clampf(.268+distance*.096+mass*.134,.349,.764)
	var side=Vector3.UP.cross(end-start).normalized()*(1. if h.i else -1.)
	var safe=false
	for turn in [.0,.21,-.21]:
		duration=spread+absf(turn)*.534
		rise=clampf(1.226*duration*duration,.154,.794)
		arc_side=side*turn
		var last_point=start
		safe=true
		for j in range(1,17):
			var p=_arc(j/16.)
			if _blocked(ctx,last_point,p,j/16.,eye):
				safe=false
				break
			last_point=p
		if safe:break
	if not safe or not ctx.toys.grab(it,h.i):return false
	flying=it
	clock=.0
	rot=it.rb.global_basis.orthonormalized()
	twist=g.rotate
	velocity=Vector3.ZERO
	launches+=1
	reason="flight"
	clear()
	ctx.pulse(h,.194,.035)
	ctx.foley.sound("sweep",start,-9.6,1.141-mass*.306,.24)
	return true
func _move(ctx,h,eye,dt):
	if flying.hand!=h.i:
		flying=null
		cancel(ctx,"owner changed")
		return
	clock+=dt
	var u=clampf(clock/duration,.0,1.)
	var g=_grip(h,flying)
	var near=Grip.contact(g)
	if near.distance_to(end)>.473 or near.distance_to(eye)<.151+clearance:
		cancel(ctx,"no space")
		return
	end=end.lerp(near,1.-exp(-dt*(13.7+u*14.81)))
	twist=twist.slerp(g.rotate,1.-exp(-dt*17.))
	var pt=_arc(u)
	if _blocked(ctx,last,pt,u,eye):
		cancel(ctx,"obstructed")
		ctx.pulse(h,.072,.018)
		return
	velocity=(pt-last)/maxf(.001,dt)
	last=pt
	var rb=flying.rb
	var final_rot=(h.t.basis*twist).orthonormalized()
	var orientation=rot.slerp(final_rot,smoothstep(.018,.939,u))
	orientation*=Basis(Vector3.RIGHT,sin(PI*u)*.201)
	flying.prev=rb.position
	rb.global_transform=Transform3D(orientation,pt-orientation*flying.ctr)
	if u<1.:return
	if near.distance_to(pt)>.114:
		cancel(ctx,"missed",true)
		return
	h.item=flying
	h.rotate=g.rotate
	h.reach=.117
	h.grace=.104
	h.item.pause=.21
	h.history.clear()
	h.release_speed=Vector3.ZERO
	flying=null
	wait=.35
	rearm=true
	catches+=1
	reason="caught"
	ctx.pulse(h,.208+rb.mass*.341,.048)
	ctx.foley.sound(ctx.toys.SFX[h.item.key],pt,-6.23,1.132,.13)
func tick(ctx,h,dt,eye:Vector3,space:Transform3D,grip,pressed,blocked):
	wait=maxf(.0,wait-dt)
	if not grip:rearm=false
	if not ctx.gravity or blocked or not ctx.hands_active or h.ui_guard or ctx.has_hold(h) or not h.active or h.intent.trigger or h.intent.pin!="" or dt>.079:
		cancel(ctx,"interrupted")
		return false
	if flying!=null:
		if grip:_move(ctx,h,eye,dt)
		else:cancel(ctx,"released",true)
		return true
	if h.aim.get("type") in ["friend","item","site"] or h.let_go>.0 or h.grace>.0 or wait>.0 or rearm:
		cancel(ctx,"close")
		return false
	if armed:
		age+=dt
		if not grip or age>.96 or not ctx.toys.available(target):
			cancel(ctx,"timeout")
			return true
		var movement=space.affine_inverse()*h.point-anchor
		var inward=movement.dot(axis)
		var lateral=movement.slide(axis).length()
		if lateral>.179 or inward<-.091 or movement.length()>.33 or not h.intent.continuous:
			cancel(ctx,"turn")
			return true
		# Measured in controller tracking space. Walking, snap-turning or
		# turning the stick cannot by themselves pull the object.
		var curl=h.dir.y-aim_up
		var pull=inward>.078 and lateral<.07+inward*.83
		var flick=inward>.035 and curl>.258 and lateral<.108
		if age>=.068 and (pull or flick):
			if not _launch(ctx,h,eye):
				cancel(ctx,"blocked")
				ctx.pulse(h,.065,.026)
		return true
	if grip and not pressed:
		clear()
		return false
	var pick=_find(ctx,h,eye)
	if pick!=target:
		target=pick
		dwell=.0
	if target==null:return false
	dwell+=dt
	if not pressed or dwell<LOCK:return false
	armed=true
	reason="locked"
	age=.0
	anchor=space.affine_inverse()*h.point
	axis=space.basis.inverse()*(h.point-ctx.toys.center(target)).normalized()
	aim_up=h.dir.y
	h.intent.armed=false
	h.intent.blocked=true
	h.grip_window=.0
	ctx.pulse(h,.113,.025)
	return true

