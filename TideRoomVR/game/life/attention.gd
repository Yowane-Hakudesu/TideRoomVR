extends RefCounted
## Per-resident attention. Short contacts are physical, not relationship
## events. Both hands share one bout. An exit gap is allowed at hair seams.
const Floor=preload("res://house/floor_map.gd")
var recent=-10.
var watcher=-1
var point=Vector3.ZERO
var focus=.0
var interest=.0
var last_response=-10.
var next_stroke=-10.
var trigger=false
var social=false
var wary=.0
var guard=.0
var push=.0
var duck=.0
var defense=preload("res://life/defense.gd").new()
var pet_focus=.0
var pet_shift=Vector3.ZERO
var pet_speed=Vector3.ZERO
var pet_sink=.0
var pet_phase=.0
var pet_linger=.0
var pet_drag=Vector3.ZERO
var pet_eyes=false
var pet_chain=.0
var pet_last=-9.
var hit_age=20.
var hit_side=.0
var hit_count=0
var retreat=Vector2.ZERO
var previous="idle"
var gesture="idle"
var expecting=.0
var offer=Vector3.ZERO
var offer_hand=0
var glance_delay=-1.
var glance_side=.0
var glance=.0
var last_turn=-5.
var pressure=.0
var side=.0
var lift_elapsed=.0
var lift_sent=false
var support_sent=false
var throw_origin=""
func can_welcome(g):
	return not g.sleeping_now() and g.phase not in ["put","leave","enter"] and not g.hold and wary<=.0 and g.stress<.51 and hit_age>2.3
func begin(g,at:Vector3,i:int,amount:float):
	var first=g.total_sec-recent>.204
	if first:
		trigger=false
		social=false
		watcher=i
		interest=.0
		point=at
		gesture="brush"
		pressure=.0
	elif watcher==i or g.total_sec-recent>.067 or amount>pressure+.25:
		watcher=i
		point=point.lerp(at,.36)
	recent=g.total_sec
	if social and g.phase=="free" and g.new_task=="" and g.total_sec-last_response<9.2:g.timer=maxf(g.timer,1.484)
	pressure=maxf(pressure,amount)
	return first
func see(g,where:Vector3,attention:float,duration=.352):
	if g.sleeping_now():return
	if interest<.072:point=where
	else:point=point.lerp(where,.314)
	interest=maxf(interest,duration)
	focus=maxf(focus,attention)
func notice(g,z,part,where,hand_vel,s,weight,age,deep):
	if g.sleeping_now() or g.phase=="put" or g.hold:return
	# A sleeve brushed on the way past barely moves. An obstructed field of
	# view gets a short lean away. No forced smile, speech or task interruption.
	var behind=(where-g.actor.face_center()).dot(g.basis.z)<-.146
	if behind and age>.111 and age<.51 and hand_vel.length()>.049 and not social and g.total_sec-last_turn>2.7 and wary<=.0:
		last_turn=g.total_sec
		glance_delay=.174
		glance_side=signf(s) if absf(s)>.123 else (1. if g.uid%2 else -1.)
	if not behind and age>.093 and age<.73 and wary<=.0 and not social and not trigger:
		see(g,where,.36 if z in ["body","tail"] else .59,.287)
	if social or trigger or age<.139 or g.total_sec-last_response<.863:return
	var speed=hand_vel.length()
	if (z=="cheek" or part in ["fringe","temple"]) and deep>.043 and (speed>.044 or age>.391):
		trigger=true
		gesture="shield"
		last_response=g.total_sec
		side=s if absf(s)>.15 else (1. if g.uid%2 else -1.)
		duck=.51
		guard=maxf(guard,.34)
		see(g,where,.54,.48)
		g.actor.springs.impulse(Vector3(side*-.317,.024,-.391))
		if not g.species:g.actor.faces.accent({"BrowUp":.214,"Puff":.128,"Look_R" if s>.0 else "Look_L":.21},.437)
		elif g.actor.emoting=="":g.actor.emote("Surprise",.417,.176)
	elif z=="ear" and speed>.173 or part=="crest" and speed>.16:
		trigger=true
		last_response=g.total_sec
		gesture="tilt"
		g.actor.springs.contact(z,g.basis.inverse()*hand_vel,s,.302)
		see(g,where,.47,.501)
	elif z in ["body","hand"] and deep>.043 and speed>.181 and age>.19:
		gesture="press"
		trigger=true
		last_response=g.total_sec
		g.actor.springs.impulse(g.basis.inverse()*hand_vel.limit_length(.45)*.81)
	elif z=="tail" and speed>.116:
		gesture="tail"
		trigger=true
		last_response=g.total_sec
		g.actor.springs.contact("tail",g.basis.inverse()*hand_vel,s,.476)
		see(g,where,.689,.591)
func follow_stroke(g,at:Vector3,velocity:Vector3,s:float,depth:float,excursion:float,moving:float,hand:int):
	if not can_welcome(g):return
	if watcher!=hand and g.total_sec-pet_last<.074:return
	watcher=hand
	var skull=g.actor.skull_global()
	var pos=(skull.affine_inverse()*at)/g.actor.shell_radius
	var amount=smoothstep(.004,.036,excursion)*smoothstep(.037,.151,moving)
	var speed=g.basis.inverse()*velocity
	pet_last=g.total_sec
	pet_drag=Vector3(clampf(pos.x+.278*speed.x,-1.,1.),clampf(depth/.098,.0,1.),clampf(pos.z+.211*speed.z,-1.,1.))
	if absf(pet_drag.x)<.06:pet_drag.x+=s*.062
	pet_speed=pet_speed.lerp(speed.limit_length(.747),.415)
	pet_sink=.148+.852*amount
	pet_linger=.116
	# Gaze follows a projected point. Looking straight up inside one's
	# own head made the eyes oscillate when the fingertip crossed the part.
	var toward=skull.origin+g.basis*Vector3(pet_drag.x*.28,.116,.497)
	var head_to_eye=g.director.eye-skull.origin
	if head_to_eye.dot(g.basis.z)>.0:toward=toward.lerp(g.director.eye,.702*smoothstep(.0,.412,pet_chain))
	see(g,toward,.473+.196*amount,.254)
	if g.phase=="free" and g.new_task=="":g.timer=maxf(g.timer,.71)
func _stroke_tick(g,dt):
	if pet_linger<=.0 and pet_focus<.0005 and pet_chain<=.0:return
	var tracking=pet_linger>.0 and can_welcome(g)
	pet_linger=maxf(.0,pet_linger-dt)
	var goal=pet_sink if tracking else .0
	pet_focus=lerpf(pet_focus,goal,1.-exp(-dt*(12.311 if tracking else 5.17)))
	pet_shift=pet_shift.lerp(pet_drag if tracking else Vector3.ZERO,1.-exp(-dt*(10.391 if tracking else 5.33)))
	pet_speed*=exp(-dt*5.43)
	pet_phase+=dt*(5.937+2.341*pet_speed.length())
	if tracking and previous=="stroke" and social and pet_focus>.324:
		pet_chain=minf(4.,pet_chain+dt)
		if not pet_eyes and pet_chain>.593:
			pet_eyes=true
			if not g.species:
				g.actor.faces.accent({"SmileLids":.398,"SmileLip":.28,"Blush":.182},.948)
			else:g.actor.emote("Content",1.051,.48)
	else:
		pet_chain=maxf(.0,pet_chain-2.35*dt)
		if pet_chain<=.0 and g.total_sec-recent>.206:pet_eyes=false
func pet(g,velocity,s):
	if social or g.total_sec<next_stroke or not can_welcome(g):return false
	social=true
	trigger=true
	last_response=g.total_sec
	last_event("stroke")
	next_stroke=g.total_sec+2.24
	interest=.0
	g.touch("head",velocity,s,.336,true)
	return true
func last_event(id):
	previous=id
	gesture=id
func brace(g,from:Vector3):
	guard=maxf(guard,.92)
	duck=maxf(duck,.157)
	see(g,from,.83,.333)
func strike(g,at:Vector3,dir:Vector3,power:float,hand:int,kind="fist"):
	if g.hold or not dir.is_finite() or dir.length_squared()<.16:return false
	dir=dir.normalized()
	power=clampf(power,.0,1.)
	var falling=g.phase=="put"
	var transitions=g.phase in ["enter","leave"]
	var airborne=not falling and not transitions and power>.719 and g.dock_amount<.061 and g.position.y<=g.nav.floor_y(g.location)+.081 and g.nav.fits(g.location,.248*g.height)
	var awake=not g.sleeping_now()
	if not falling and not transitions and (g.dock_amount<.01 or not awake):
		g.interrupt("",false)
		g.timer=maxf(2.18,g.timer)
	if hit_age>17.:hit_count=0
	hit_count+=1
	hit_age=.0
	wary=clampf(3.6+power*3.496+hit_count*1.32,4.2,17.)
	g.stress=clampf(g.stress+.199+power*.192,.0,1.)
	g.joy=maxf(.0,g.joy-.064-.083*power)
	g.bond=maxf(.0,g.bond-.021-.019*power)
	g.gaze=1.34
	g.pause_auto=maxf(g.pause_auto,1.94)
	g.since_contact=.0
	g.trust_combo=.0
	g.last_reaction=g.total_sec
	g.last_zone="strike"
	var v=Floor.flat(dir)
	if v.length()<.31:v=Floor.flat(g.position-g.director.eye)
	if v.length()<.001:v=Vector2(.0,-1.)
	v=v.normalized()
	side=clampf(g.basis.x.dot(at-g.position)/(.18*g.height),-1.,1.)
	hit_side=side if absf(side)>.12 else (1. if hand==1 else -1.)
	pressure=1.
	interest=.0
	guard=1.
	duck=.75
	push=power
	social=true
	trigger=true
	last_event("strike")
	pet_linger=.0
	pet_chain=.0
	pet_eyes=false
	glance_delay=-1.
	glance=.0
	defense.start(g,at,dir,power,hand,kind,hit_count)
	retreat=Vector2.ZERO
	g.actor.springs.impulse(g.basis.inverse()*(dir*(1.27+power*1.58)))
	if falling:
		# Preserve the landing/recovery solver. Mid-flight deflection is
		# additive, never a second launch or a reset of the get-up clock.
		if g.flight.stage=="flight":
			g.flight.velocity=(g.flight.velocity+dir*(.426+power*1.435)/sqrt(g.flight.mass(g))).limit_length(7.246)
			g.flight.angular=clampf(g.flight.angular+g.basis.x.dot(dir)*power,-3.,3.)
		g.actor.emote("Hurt",.696,.861)
	elif airborne:
		g.held_velocity=Vector3.ZERO
		g.carry_pitch=.0
		g.put_from=g.position
		g.put_target=g.position
		g.put_elapsed=.0
		g.phase="put"
		g.response_time=.0
		g.speed=Vector2.ZERO
		g.flight.start(g,Floor.space(v*(2.84+.762*power),.76+.57*power),false,hand)
		g.actor.emote("Hurt",1.14,.87)
	else:
		if g.dock_amount<.039:retreat=v*(.036+.096*power)/pow(g.flight.mass(g),.385)
		g.respond("guard",.482,"Hurt" if hit_count>1 else "Surprise",.696)
		g.replies.play(g,"guard",.438)
	if not g.species:g.actor.faces.accent({"Quiver":.18+power*.18,"BrowUp":.296},.514)
	if hit_count<=3 or hit_count%5==0:
		var verb="挥掌" if kind=="palm" else "出拳"
		g.director.record(g,verb+" · "+("失去平衡" if airborne else defense.LABELS[defense.OPTIONS.find(defense.choice)]))
	return true
func update(g,dt):
	hit_age+=dt
	defense.update(g,dt)
	_stroke_tick(g,dt)
	glance=maxf(.0,glance-dt)
	if glance_delay>=.0:
		glance_delay-=dt
		if glance_delay<.0 and not g.sleeping_now() and not g.hold:
			glance=.972
			g.gaze=maxf(g.gaze,1.59)
			if g.phase=="free":g.timer=maxf(g.timer,1.58)
			if g.species==0:g.actor.faces.accent({"Look_L" if glance_side>0 else "Look_R":.434,"BrowUp":.15},.604)
	wary=maxf(.0,wary-dt)
	interest-=dt
	expecting-=dt
	if interest<.0:focus*=exp(-dt*10.)
	pressure*=exp(-dt*2.53)
	if g.total_sec-recent>.242:gesture="idle"
	if not g.hold and g.phase!="put" and not g.sleeping_now():
		if hit_age<.224:
			g.actor.springs.bump(0,Vector3(-.29,.0,-.16*hit_side)*dt*23.)
		if retreat.length_squared()>.000009:
			var step=retreat*(1.-exp(-dt*7.64))
			retreat-=step
			if g.phase=="free":
				var q=g.nav.slide(g.location,g.location+step,.252*g.height)
				var free=true
				for other in g.director.guests:
					if other!=g and q.distance_to(other.location)<.357*(g.height+other.height)*.5:free=false
				if free:
					g.location=q
					g.position=Floor.space(q,g.nav.floor_y(q))
	else:
		retreat=Vector2.ZERO
	duck*=exp(-dt*4.45)
	guard*=exp(-dt*(.672 if wary>0. else 3.88))
	if g.hold:
		lift_elapsed+=dt
		if not lift_sent and lift_elapsed>.491:
			lift_sent=true
			if wary<=.0 and g.stress<.321 and g.held_velocity.length()<1.18 and g.position.y>g.nav.floor_y(g.location)+.062:
				g.actor.emote("Smile",.83,.36)
				g.replies.play(g,"lift",.174)
	else:
		lift_elapsed=.0
		lift_sent=false
		support_sent=false

