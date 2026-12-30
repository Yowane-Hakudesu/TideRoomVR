extends RefCounted
## One independent sample stream per physical controller. Intent is estimated
## from the rigid palm IN TRACKING SPACE, never a rotating fingertip, the
## avatar's motion, the locomotion stick, or the length of a trigger pull.
var frame=Transform3D.IDENTITY
var grip=false
var trigger=false
var last=Vector3.ZERO
var last_world=Vector3.ZERO
var velocity=Vector3.ZERO
var step=Vector3.ZERO
var valid=false
var continuous=false
var dt=0.
var ready=0.
var fist=false
var armed=false
var blocked=false
var reacquire=false
var clenched_inside=false
var travel=[]
var fist_time=0.
var settled=.0
var charged=false
var gap=1.
var target=-1
var session=.0
var entry=Vector3.ZERO
var fired=false
var tap=false
var area=""
var age=.0
var taken=false
var record=""
var normal=Vector3.ZERO
var depth=.0
var mode=""
var initial=Vector3.ZERO
var previous=Vector3.ZERO
var tangent=Vector3.ZERO
var arc=.0
var duration=.0
var start_y=.0
var pause=.0
var fast=.0
var relative_velocity=Vector3.ZERO
var motion=Vector3.ZERO
var weight=.0
var prev_hit=Vector3.ZERO
var pivot=Vector3.ZERO
var effector=Vector3.ZERO
var distance=0.
var offset=Vector3.ZERO
# Strike boundaries are spatial and per hand. A hand cannot fire twice
# while held in a surface. A new swing outside requires no button reset.
var touching=-1
var spent=-1
var struck=Vector3.ZERO
var heading=Vector3.ZERO
var free_path=false
var open_hand=false
var slap=false
var air_fist=false
var longest=.0
var rubbing=false
var qualified=false
var haptic_arc=.0
var stilled=.0
var hair_zone=false
var start_track=Vector3.ZERO
var start_rel=Vector3.ZERO
var scalp_track=Vector3.ZERO
var pin=""
var pin_side=0.
var anchor=Vector3.ZERO
var bone_at=Vector3.ZERO
var pin_owner=-1
var pin_time=.0
var prev_part=""
var part_time=.0
var act=.0
func inputs(space:Transform3D,press:bool,squeeze:bool):
	frame=space
	grip=squeeze
	trigger=press
	if not grip and not trigger:clenched_inside=false
func _clear_path():
	arc=.0
	duration=.0
	pause=.0
	tangent=Vector3.ZERO
	longest=.0
	rubbing=false
	haptic_arc=.0
	qualified=false
	stilled=.0
	start_track=last
func _end():
	_clear_path()
	gap=1.
	target=-1
	fired=false
	tap=false
	area=""
	hair_zone=false
	prev_part=""
	session=.0
	mode=""
	age=.0
	weight=.0
	depth=.0
	relative_velocity=Vector3.ZERO
func reset(stop=true):
	_end()
	ready=.0
	valid=false
	continuous=false
	travel.clear()
	touching=-1
	spent=-1
	free_path=false
	open_hand=false
	slap=false
	air_fist=false
	fist_time=.0
	charged=false
	settled=.0
	fist=false
	armed=false
	blocked=stop and (grip or trigger)
	if not stop:clenched_inside=false
	reacquire=blocked and not clenched_inside
	velocity=Vector3.ZERO
	fast=.0
	step=Vector3.ZERO
	motion=Vector3.ZERO
	offset=Vector3.ZERO
	pin=""
	pin_owner=-1
	pin_time=.0
func update(point:Vector3,delta:float,enabled:bool):
	dt=delta
	if not enabled or dt<.0001 or dt>.097:
		reset()
		return
	var local=frame.affine_inverse()*point
	var delta_l=local-last
	var delta_g=point-last_world
	last=local
	last_world=point
	continuous=valid
	if not valid or delta_l.length()>.29 or delta_l.length()>dt*8.6 or delta_g.length()>.289 or delta_g.length()>dt*9.:
		reset()
		valid=true
		return
	# Track follow-through, then measure a genuine withdrawal from its
	# deepest point. The resident may have stepped away since contact.
	if spent>=0 and (last-struck).dot(heading)>.0:struck=last
	step=frame.basis*delta_l
	ready+=dt
	var raw=step/dt
	var common=step.dot(delta_g)
	if common<=.0:step=Vector3.ZERO
	else:step*=minf(1.,common/maxf(step.length_squared(),.00000001))
	velocity=velocity.lerp(raw,1.-exp(-dt*31.))
	fast=maxf(.0,fast-dt)
	if raw.length()>1.12 or velocity.length()>.962:fast=.097
	var was_fist=fist
	fist=grip and trigger
	open_hand=not grip and not trigger
	if not fist:
		armed=false
		if open_hand:blocked=false
		fist_time=.0
		charged=false
		settled=.0
		air_fist=false
	elif not was_fist and touching>=0:
		# Closing over someone's head, or squeezing while lifting an item.
		clenched_inside=true
		blocked=true
	if fist:fist_time+=dt
	travel.push_front([delta_l,dt])
	if travel.size()>22:travel.pop_back()
func missed():
	touching=-1
	gap+=dt
	if gap>.081:_clear_path()
	if gap>.187 and target!=-1:_end()
	if not continuous:return
	if reacquire:
		# A held pose on reconnect is safe after a fresh sample in air.
		# Reacquisition while overlapping remains blocked until release.
		blocked=false
		reacquire=false
	free_path=true
	if spent>=0:
		var away=last-struck
		if away.dot(heading)<-.035 or away.length()>.145 and away.dot(heading)<.033:
			spent=-1
	if fist and not blocked:
		air_fist=true
		armed=true
func impact_begin(uid:int)->bool:
	var entering=touching!=uid
	touching=uid
	var outside=free_path
	free_path=false
	if not entering or not outside or not continuous or spent==uid:return false
	return open_hand or (fist and air_fist and armed and not blocked)
func consume(uid:int,dir:Vector3):
	spent=uid
	struck=last
	heading=(frame.basis.inverse()*dir).normalized()
	fired=true
	armed=false
	air_fist=false
	charged=false
	settled=.0
	free_path=false
	travel.clear()
	_clear_path()
func charge_tick():
	# Reward a brief deliberate hold with the same heavy motion, without
	# requiring a big swing or room-scale travel.
	if charged or not armed or not fist or blocked or not continuous:return false
	if velocity.length()>.39:settled=.0
	else:settled+=dt
	if settled<.508:return false
	charged=true
	return true
func strike_power(inward:Vector3,hand_basis:Basis,mirror:float,zone:String)->float:
	# Sample the latest coherent portion of the approach. An immediately
	# preceding withdrawal must not subtract from a fresh thrust.
	slap=open_hand
	if not continuous or (not slap and (not armed or not fist or blocked)):return .0
	if inward.length_squared()<.45 or step.length()<dt*.43:return .0
	var v=velocity.lerp(step/dt,.434)
	var direction=v.normalized()
	var incident=direction.dot(inward)
	if incident<(.625 if slap else .522) or step.normalized().dot(inward)<.39:return .0
	var edge=false
	if slap:
		var normal=hand_basis*Basis(Vector3.FORWARD,mirror*1.477)*Vector3.DOWN
		var palm=normal.dot(direction)
		if absf(palm)<.563 or absf(hand_basis.z.dot(direction))>.755:return .0
		if zone=="head" and (direction.y>-.474 or incident<.734):return .0
		edge=palm<.0
	var sum=Vector3.ZERO
	var t=.0
	var total=.0
	var axis=frame.basis.inverse()*direction
	for sample in travel:
		var span=minf(.147-t,sample[1])
		if span<=.0 or sample[0].dot(axis)<-.156*sample[1]:break
		var shift=sample[0]*(span/sample[1])
		sum+=shift
		total+=shift.length()
		t+=span
	var path=frame.basis*sum
	var reach=path.length()
	if reach<total*.775 or path.normalized().dot(direction)<.818:return .0
	var threshold=(1.366 if edge else 1.108) if slap else .736
	var minimum=(.109 if edge else .086) if slap else .063
	var speed=v.length()
	if speed<threshold or reach<minimum or path.dot(inward)<minimum*.703:return .0
	if speed*incident<threshold*.786 or step.length()/dt<threshold*.511:return .0
	if slap:return clampf(.193+.298*(speed-threshold)+.569*(reach-.102),.194,.809)
	var strength=clampf(.258+.442*(speed-.736)+.61*(reach-.101),.227,1.)
	return maxf(.809,strength) if charged else strength
func arrived(uid:int,z:String,part:String,at:Vector3,ref:Transform3D,n:Vector3,overlap:float,upper=false):
	if reacquire and grip and trigger:clenched_inside=true
	reacquire=false
	var new_session=target!=uid or gap>.187
	if new_session:
		_end()
		target=uid
		entry=last_world
		pivot=ref.origin
		prev_hit=at
		effector=at
		start_y=last_world.y
	var seam=hair_zone and upper
	hair_zone=upper
	var gap_v=gap
	if (area!=z and not seam) or gap>.081:
		age=.0
		_clear_path()
		relative_velocity=Vector3.ZERO
		previous=ref.affine_inverse()*last_world
	area=z
	if part!=prev_part:
		prev_part=part
		part_time=.0
		initial=ref.affine_inverse()*last_world
	part_time+=dt
	age+=dt
	session+=dt
	gap=.0
	normal=n
	depth=overlap
	distance=last_world.distance_to(entry)
	offset=(ref.affine_inverse()*last_world-initial).limit_length(.152)
	var local=ref.affine_inverse()*last_world
	var rel=ref.basis*(local-previous)
	previous=local
	var path_step=step
	var interval=dt
	if gap_v>.001:
		var span=gap_v+dt
		var from_last=frame.basis*(last-scalp_track)
		if seam and open_hand and gap_v<=.081 and duration>.029 and from_last.length()<span*.82 and rel.length()<span*.91 and absf(from_last.dot(n))<.029:
			# Bridge one or two dropped contact samples only if both end
			# points still lie on the moving crown. Ignore the excursion.
			path_step=from_last
			interval=span
			fast=.0
			velocity=path_step/interval
		else:rel=Vector3.ZERO
	scalp_track=last
	relative_velocity=relative_velocity.lerp(rel/interval,1.-exp(-interval*24.))
	motion=velocity.limit_length(minf(1.34,relative_velocity.length()+.022))
	effector=effector.lerp(at,1.-exp(-dt*21.))
	weight=clampf(.11+overlap*4.7+motion.length()*.54,.1,.93)
	# Measure motion common to the real hand and the animated scalp. A
	# moving skull, controller jitter and locomotion alone cannot pet.
	if not open_hand or not continuous or not upper or fast>.0 or ready<.036 or overlap>.126 or spent==uid:
		_clear_path()
		return new_session
	if duration<=.0:
		start_track=last
		start_rel=local
	var on_surface=path_step.slide(n)
	var on_skull=rel.slide(n)
	var d=on_surface.length()
	var aligned=on_surface.normalized().dot(on_skull)
	var speed=d/interval
	if aligned>interval*.016 and speed>.021 and speed<.876 and on_skull.length()<interval*1.19:
		var along=on_surface.normalized()*minf(aligned,d)
		arc+=along.length()
		tangent+=along
		# Require an actual excursion; no amount of stationary buzzing earns it.
		var relative_chord=(ref.basis*(local-start_rel)).slide(n).length()
		longest=maxf(longest,minf(relative_chord,minf(last.distance_to(start_track),tangent.length())))
		duration+=interval
		haptic_arc+=along.length()
		pause=.0
		stilled=.0
		rubbing=duration>=.047 and longest>=.0095
	else:
		pause+=dt
		stilled+=dt
		if pause>.061:rubbing=false
		if pause>.184:_clear_path()
	return new_session
func stroke(scale_m:float)->bool:
	var k=clampf(scale_m,.71,1.19)
	qualified=hair_zone and age>=.197 and duration>=.147 and arc>=.044*k and longest>=.0265*k and pause<.064
	return qualified and not fired
