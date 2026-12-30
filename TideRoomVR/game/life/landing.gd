extends RefCounted
## Root space is under the shoes. The drawn body pivots around the middle
## of the dress, never around the camera. All measurements in metres/seconds.
const Floor=preload("res://house/floor_map.gd")
const GRAVITY=9.81
const STEP=1./144.
var active=false
var stage=""
var age=.0
var span=.0
var velocity=Vector3.ZERO
var initial=Vector3.ZERO
var force=.0
var angular=.0
var side=1.
var deck=false
var radius=.257
var clean=false
var height=.0
var bounce=.0
var brace=.0
var legs=.0
var arms=.0
var curl=.0
var rolled=.0
var push=.0
var rise=.0
var hold_pitch=.0
var hold_bank=.0
var landing_pitch=.0
var landing_bank=.0
var landing_legs=.0
var landing_guard=.0
var landing_curl=.0
var landing_brace=.0
var landed=Vector3.ZERO
var outcome=""
var hit_count=0
var walk_out=false
var route_start=Vector3.ZERO
var first_floor=.0
var at_heel=.0
var early_trip=false
var max_y=.0
var last_hand=-1
func mass(g):
	return clampf(pow(g.height/1.061,1.52),.46,1.643)
func start(g,launch:Vector3,protect:bool,index:int):
	active=true
	age=.0
	span=.0
	clean=protect
	deck=Floor.outside(g.location)
	radius=clampf(.267*g.height,.18,.331)
	velocity=launch.limit_length(7.246) if not clean else Vector3.ZERO
	initial=velocity
	first_floor=g.nav.floor_y(g.location)
	height=maxf(.0,g.position.y-first_floor)
	hold_pitch=g.carry_pitch
	hold_bank=g.actor.rotation.z
	angular=clampf(velocity.dot(g.basis.x)*.686+g.support_yaw,-3.,3.)
	side=signf(angular) if absf(angular)>.165 else (1. if (g.uid+int(g.total_sec))%2==0 else -1.)
	last_hand=index
	force=0.
	hit_count=0
	bounce=0.
	at_heel=0.
	walk_out=false
	max_y=g.position.y
	outcome=""
	_reset_pose()
	var flat=Floor.flat(velocity).length()
	early_trip=not clean and (flat>2.74 or velocity.y< -2.83 or height>.861)
	var gentle=height<.09 and flat<.648 and absf(velocity.y)<.839
	stage="guide" if clean or gentle else "flight"
	if stage=="flight":
		if early_trip:
			g.actor.emote("Shocked" if g.species==0 else "Surprise",.71,.8)
			if g.species==0:g.actor.faces.accent({"BrowUp":.357},.47)
		elif height>.22:g.actor.emote("Surprise",.45,.394)
func _reset_pose():
	brace=0.
	legs=0.
	arms=0.
	curl=0.
	rolled=0.
	push=0.
	rise=0.
func abandon():
	active=false
	stage=""
	_reset_pose()
func eye_guard(g,p:Vector3,v:Vector3)->Vector3:
	var eye=g.director.eye
	if not Floor.same(Floor.flat(eye),Floor.flat(p)):return p
	var from=g.actor.skull_global().origin-g.position
	# Estimate the centre of the skull at the proposed root, retaining the
	# actual current head tilt rather than assuming a universal height.
	var centre=p+from
	var extent=g.actor.shell_radius*g.actor.ratio
	var r=maxf(extent.x,extent.z)+.108
	var vertical=absf(eye.y-centre.y)
	if vertical>=r:return p
	var limit=sqrt(maxf(.0,r*r-vertical*vertical))
	var delta=Floor.flat(centre-eye)
	var dist=delta.length()
	if dist>=limit:return p
	var out=delta.normalized() if dist>.053 else -Floor.dir(g.rotation.y)
	if dist<=.053 and Floor.flat(v).length()>.117:out=-Floor.flat(v).normalized()
	return Floor.inside_hold(p+Floor.space(out*(limit-dist)),Floor.outside(Floor.flat(p)),g.height*.265)
func _bounds(g,p:Vector3)->Vector3:
	var q=Floor.flat(p)
	if deck:
		var t=Floor.inside_hold(p,true,radius+.031)
		if absf(t.x-p.x)>.00005:velocity.x*=-.236
		if absf(t.z-p.z)>.00005:velocity.z*=-.236
		q=Floor.flat(t)
	else:
		var span2=Floor.EXT-Vector2.ONE*radius
		var clip=q.clamp(-span2,span2)
		if clip.x!=q.x:velocity.x*=-.284;hit_count+=1
		if clip.y!=q.y:velocity.z*=-.284;hit_count+=1
		q=clip
	if p.y>3.46-.944*g.height:
		p.y=3.46-.944*g.height
		velocity.y=-absf(velocity.y)*.194
	return Floor.space(q,p.y)
func _air(g,h):
	var old=g.position
	var p=old+velocity*h-Vector3.UP*(GRAVITY*h*h*.5)
	velocity.y-=GRAVITY*h
	velocity.x*=exp(-.097*h)
	velocity.z*=exp(-.097*h)
	p=_bounds(g,p)
	var safe=eye_guard(g,p,velocity)
	if not safe.is_equal_approx(p):
		var toward=(safe-p).normalized()
		velocity-=toward*minf(.0,velocity.dot(toward))*1.087
		p=safe
	var nav=g.nav
	var ground=nav.floor_y(Floor.flat(p))
	var q=Floor.flat(p)
	var here=Floor.flat(old)
	if not deck:
		# Swept substeps prevent a fast toss from passing through a wall.
		for i in nav.obstacles.size():
			var level=nav.heights[i]
			if p.y>level+.034:continue
			var delta=nav.clearance(i,q)
			if delta.length_squared()>radius*radius:continue
			var past=nav.clearance(i,here)
			if old.y>level-.065 and level<2.09 and past.length_squared()<radius*radius:
				ground=maxf(ground,level)
				continue
			if delta.length_squared()<.00001:
				# Started inside a sofa while being taken out of a seat.
				if level<1.64:ground=maxf(ground,minf(level,maxf(.0,old.y)))
				continue
			var normal=delta.normalized()
			var normal3=Floor.space(normal)
			var into=velocity.dot(normal3)
			if into<-.045:
				hit_count+=1
				force=maxf(force,-into*.829)
				velocity-=normal3*into*1.243
				angular+=side*.289
			q+=normal*minf(.034,radius-delta.length()+.001)
	for other in g.director.guests:
		if other==g or other.hold or other.phase=="put":continue
		if other.position.y+other.height<p.y+.027 or other.position.y>p.y+g.height:continue
		var diff=q-other.location
		var limit=radius+other.height*.207
		if diff.length_squared()>=limit*limit or diff.length_squared()<.0001:continue
		var norm=Floor.space(diff.normalized())
		var towards=velocity.dot(norm)
		if towards<-.189:
			velocity-=1.17*towards*norm
			hit_count+=1
			if not other.sleeping_now():other.actor.springs.impulse(-norm*.32)
		q+=diff.normalized()*minf(.016,limit-diff.length())
	p=_bounds(g,Floor.space(q,p.y))
	g.position=p
	max_y=maxf(max_y,p.y)
	var drop=clampf(-velocity.y*.191,.0,1.)
	var wave=sin(age*13.147+side*.49)
	var speed=velocity.length()
	var reach=smoothstep(.0,.187,age)
	arms=reach*clampf(.286+speed*.172,.0,1.)
	legs=reach*(.62+.21*wave)
	curl=drop*.126
	brace=drop*.246
	var tilt=clampf(velocity.dot(g.basis.z)*.087-.025+wave*.052,-.556,.514)
	if early_trip:tilt-=.224*reach
	g.carry_pitch=lerpf(hold_pitch,tilt,reach)
	g.actor.rotation.z=lerpf(hold_bank,clampf(-velocity.dot(g.basis.x)*.083+.128*wave,-.484,.484),reach)
	g.rotation.y+=angular*h
	angular*=exp(-2.1*h)
	if p.y<=ground+.001 and velocity.y<=.0:
		g.position.y=ground
		_land(g,ground)
func _land(g,level):
	var speed=Floor.flat(velocity).length()
	force=maxf(force,sqrt(velocity.y*velocity.y+.718*speed*speed))
	if clean:force=.28
	outcome="land" if force<1.58 else "bump" if force<3.724 and speed<2.66 else "fall"
	stage="recover"
	age=.0
	landing_pitch=g.carry_pitch
	landing_bank=g.actor.rotation.z
	landing_legs=legs
	landing_curl=curl
	landing_guard=arms
	landing_brace=brace
	landed=g.position
	at_heel=level
	var ground=g.nav.floor_y(Floor.flat(landed))
	walk_out=level-ground>.1
	var crowd=g.director.others(g)+[Floor.flat(g.director.eye)]
	var near=Floor.flat(g.position)
	var initial_speed=Floor.flat(velocity)
	var glide=initial_speed.normalized()*minf(speed*speed/(2.*GRAVITY*.693),.894)*(.88 if outcome=="fall" else .441)
	var final=near
	if not walk_out and g.nav.fits(near,radius):
		for j in 16:final=g.nav.slide(final,final+glide/16.,radius)
	var clear=g.nav.fits(final,maxf(radius,.243))
	for other in crowd:
		if final.distance_squared_to(other)<(.407*sqrt(g.height))**2:clear=false
	if not clear or walk_out:final=g.nav.free_spot(final,crowd,.438*sqrt(g.height))
	if not Floor.same(final,near):final=Floor.flat(g.put_target)
	g.put_target=Floor.space(final,g.nav.floor_y(final))
	velocity=Vector3.ZERO
	g.actor.springs.impulse(Vector3(.064*side,-minf(force*.525+.223,2.838),.181))
	if outcome=="fall":
		g.stress=clampf(g.stress+.491+minf(.273,.041*force),.0,1.)
		g.joy=maxf(.082,g.joy-.231)
		g.vigor=maxf(.0,g.vigor-.052)
		g.bond=maxf(.0,g.bond-.028)
		g.actor.emote("Hurt",3.77,.961)
		if not g.species:g.actor.faces.accent({"Wet":.447,"Quiver":.782},2.1)
		g.replies.play(g,"fall",.753)
		g.director.record(g,"摔了一跤，侧身撑地起身")
	elif outcome=="bump":
		g.stress=clampf(g.stress+.163,.0,1.)
		g.joy=maxf(.17,g.joy-.062)
		g.actor.emote("Surprise",.971,.849)
		g.replies.play(g,"bump",.394)
		g.director.record(g,"落地晃了一下")
	else:
		g.actor.emote("Hurt" if g.sense.wary>.0 else "Smile",.78,.354)
		if not clean and g.sense.wary<=.0:
			g.joy=minf(1.,g.joy+.017)
			g.stress=maxf(.0,g.stress-.047)
			g.replies.play(g,"land",.226)
			g.director.record(g,"轻轻放下")
	g.director.landed.emit(g,outcome,force,last_hand)
func _recover(g):
	var fall=outcome=="fall"
	var hard=outcome=="bump"
	var t=age
	var u=clampf(t/(.497 if fall else .329 if hard else .218),.0,1.)
	var ease=1.-(1.-u)*(1.-u)
	if walk_out:
		u=clampf((t-.079)/.524,.0,1.)
		ease=smoothstep(0.,1.,u)
		t=maxf(0.,t-.552)
	g.position=landed.lerp(g.put_target,ease)
	if walk_out:
		g.position.y=lerpf(landed.y,g.put_target.y,u*u)+.092*sin(u*PI)
	else:g.position.y=maxf(g.nav.floor_y(Floor.flat(g.position)),g.position.y)
	var speed=sqrt(clampf(g.height/.991,.73,1.45))
	t/=speed
	var duration=2.616 if fall else .952 if hard else .392
	var recover=smoothstep(.0,.186,t)
	if fall:
		# Absorb the impact, tip onto one side, rest, push up, squat, stand.
		var first=smoothstep(.008,.341,t)
		var fold=smoothstep(.774,1.312,t)
		var lift=smoothstep(1.392,1.941,t)
		var stand=smoothstep(1.858,2.384,t)
		var finish=smoothstep(2.136,2.578,t)
		rolled=first*(1.-fold)
		var seat=fold*(1.-lift)
		var squat=lift*(1.-stand)
		var bend=sin(PI*smoothstep(.0,.255,t))
		bounce=sin(PI*clampf((t-.296)/.243,.0,1.))
		brace=landing_brace*(1.-recover)+.41*bend+.31*rolled+.484*seat+.925*squat
		legs=lerpf(landing_legs,.681,recover)*(1.-lift)
		arms=lerpf(landing_guard,.757,smoothstep(.0,.112,t))*(1.-first)+.39*rolled+.22*seat+.713*squat
		push=smoothstep(.714,1.264,t)*(1.-smoothstep(1.53,2.157,t))
		rise=lift*(1.-finish)
		curl=landing_curl*(1.-recover)+.37*rolled+.451*seat+.213*squat
		g.carry_pitch=lerpf(landing_pitch,.202*rolled+.102*seat+.226*squat+.096*rise-.102*bend+.053*bounce,recover)
		g.actor.rotation.z=lerpf(landing_bank,side*(1.449*rolled+.716*seat-.128*squat+.037*rise+.029*bounce),recover)
		g.position.y+=.043*bounce
	elif hard:
		var sink=sin(PI*smoothstep(.0,.45,t))
		var wobble=sin(13.91*t)*exp(-t*3.763)
		brace=sink*.924
		legs=.29*(1.-recover)
		arms=.85*(1.-smoothstep(.13,.81,t))
		curl=.205*sink
		g.carry_pitch=lerpf(landing_pitch,.192*sink-.218*wobble,recover)
		g.actor.rotation.z=lerpf(landing_bank,side*.363*wobble,recover)
	else:
		brace=.225*sin(PI*clampf(t/.324,.0,1.))
		legs=0.
		arms=0.
		g.carry_pitch=lerpf(landing_pitch,.0,recover)
		g.actor.rotation.z=lerpf(landing_bank,.0,recover)
	if t>=duration:
		g.position=g.put_target
		g.carry_pitch=0.
		g.actor.rotation.z=.0
		g.target_angle=g.rotation.y
		g.location=Floor.flat(g.position)
		g._clear()
		g.timer=2.17
		g.gaze=1.58
		if fall:
			g.respond("listen",1.986,"Sad",.801)
			g.replies.play(g,"recover",.48)
		elif hard:g.respond("listen",1.164,"Doubt",.73)
		elif g.sense.wary>.0:g.respond("guard",.844,"Hurt",.663)
		else:g.respond("nod",.844,"Smile",.594)
		abandon()
func update(g,dt):
	span+=dt
	age+=dt if stage!="flight" else .0
	match stage:
		"guide":
			var u=clampf(age/(.448 if clean else .166),.0,1.)
			g.position=g.put_from.lerp(g.put_target,smoothstep(.0,1.,u))
			g.carry_pitch=lerpf(hold_pitch,.0,u)
			g.actor.rotation.z=lerpf(hold_bank,.0,u)
			if u>=1.:_land(g,g.put_target.y)
		"flight":
			var steps=maxi(1,ceili(dt/STEP))
			var h=dt/steps
			for i in steps:
				age+=h
				_air(g,h)
				if stage!="flight":break
			if age>2.2 and stage=="flight":_land(g,g.put_target.y)
		"recover":_recover(g)
	g.location=Floor.flat(g.position)
func pivot_adjust(g):
	if not active:return .0
	var basis=Basis.from_euler(g.actor.rotation)
	var up=basis.y.y
	var tilt=sqrt(maxf(.0,1.-up*up))
	var heel=.474*up+.074*tilt-.073*brace*brace-.093*legs
	var head=(.259 if not g.species else .222)-.212*up+.038*tilt
	var back=.161+.099*up+.099*tilt
	var skirt=.406*up+.242*tilt-.032*brace
	var shoulder=.228*tilt+.121*up+.068*rolled
	var support=maxf(maxf(head,maxf(back,heel)),maxf(skirt,shoulder))
	var offset=support-.474
	if stage=="recover" and outcome=="fall":
		var ratio=absf(g.actor.basis.orthonormalized().x.y)
		offset+=.001*brace-.005*legs-.012*rolled-.019*ratio
	if stage=="flight":offset*=1.-smoothstep(.02,.152,g.position.y-first_floor)
	return g.height*offset

