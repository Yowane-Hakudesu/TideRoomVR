extends Node3D
const Body=preload("res://actor/puppet.gd")
const Floor=preload("res://house/floor_map.gd")
const CLIPS={"guard":"Idle","counter":"Idle","curl":"Idle","retreat":"Idle","eat":"Snack","tea":"Drink","read":"Read","sleep":"Sleep","dance":"Dance","play":"Play","sit":"Sit","listen":"Listen","fish":"FeedFish","wash":"WashHands","watch":"SeaWatch","cook":"Whisk","garden":"WaterPlant","talk":"Talk","rest":"Idle","collect":"Postcard","wake":"Stretch","think":"Think","happy":"Giggle","wave":"Wave","no":"ShakeHead","jump":"Jump","turn":"Spin","hello":"Wave","wag":"TailWag","nod":"Nod","point":"Point","cry":"Cry","angry":"Angry","ear":"EarFlap","pet":"Pet","cheer":"Cheer","search":"ChooseBook","surprise":"Surprised","hug":"Cradle","bubble":"Bubbles","plush":"Cuddle","highfive":"HighFive","catch":"Catch","smile":"Wink","bow":"Bow","stay":"Idle","greet":"Wave","friend":"Talk","look":"Listen","fetch":"Point"}
const TASK_CN={"guard":"护住自己","counter":"挥手挡回","curl":"蜷身护头","retreat":"后退躲开","eat":"吃点心","tea":"喝茶","read":"看书","sleep":"睡觉","dance":"跳舞","play":"玩球","sit":"坐一会儿","listen":"听你说话","fish":"看小鱼","wash":"洗手","terrace":"去露台看海","watch":"看海","cook":"做点心","garden":"照看绿植","talk":"聊天","rest":"休息","collect":"收集明信片","wake":"伸懒腰","think":"想事情","happy":"偷笑","wave":"打招呼","no":"摇头","jump":"蹦一下","turn":"转圈","hello":"回应你","wag":"摆尾巴","nod":"点点头","point":"指路","cry":"抹眼泪","angry":"跺脚","ear":"扇耳鳍","pet":"被摸摸","cheer":"欢呼","search":"选一本书","surprise":"有点惊讶","hug":"被抱着","bubble":"吹泡泡","plush":"抱玩偶","highfive":"击掌","catch":"接球","smile":"眨眨眼","bow":"行礼","stay":"等你","greet":"打招呼","friend":"和同伴聊天","look":"看看你","fetch":"找东西","wander":"散步","follow":"跟着你","come":"来找你","ball":"接球","stretch":"活动一下"}
var director
var nav
var info:Dictionary
var uid=0
var nickname="鲸汐"
var species=0
var height=1.1
var role="温和"
var favorite="read"
var tempo=1.
var hunger=.22
var vigor=.76
var joy=.77
var bond=.31
var lonely=.29
var stress=.0
var last_fun=""
var points=0
var talk_log=[]
var actor
var location:Vector2
var goal={}
var lease=""
var task="rest"
var phase="free"
var timer=0.
var new_task=""
var manual=false
var follow_mode=false
var stay_mode=false
var pause_auto=0.
var visit_cooldown=4.
var greeting_wait=3.
var action_clock=.0
var action_span=.0
var path:PackedVector2Array=[]
var speed=Vector2.ZERO
var min_step=0.
var travel_time=0.
var starting_distance=0.
var travel_deadline=28.
var target_angle=.0
var stuck=.0
var best_distance=INF
var detour_clock=.0
var shortcut=.0
var reaction=""
var response_time=.0
var response_full=.0
var speech=""
var voice_left=0.
var call_span=.0
var call_reason=""
var favorite_at=0.
var speech_wait=0.
var since_contact=9.
var last_reaction=-10.
var sense=preload("res://life/attention.gd").new()
var replies=preload("res://life/replies.gd").new()
var trust_combo=.0
var shake_wait=.0
var dock_amount=0.
var hold=false
var grip_goal=Vector3.ZERO
var supported=false
var support_roll=.0
var support_yaw=.0
var support_offset=Vector3.ZERO
var carry_pitch=.0
var comfort=.0
var comfort_wait=-1.
var grip_seen=false
var held_velocity=Vector3.ZERO
var put_from=Vector3.ZERO
var put_target=Vector3.ZERO
var put_elapsed=.0
var flight=preload("res://life/landing.gd").new()
var hold_weight=.0
var load_surge=.0
var last_lift=0.
var frame_time=.0
var gaze=0.
var stroll=0.
var narrative={}
var hand_token=""
var chain=[]
var chain_timer=0.
var buddy=-1
var learned=""
var last_intent=""
var total_sec=0.
var local_rng=RandomNumberGenerator.new()
var prev_draw_position=Vector3.ZERO
var last_zone=""
var station_celebrated=false
var blanket
var stool
var next_spark=0.
var last_effect_clip=""
var nap_drift=0.
var demonstration=""
var demo_timer=0.

func setup(home,profile:Dictionary,start:Vector2):
	director=home
	nav=home.nav
	info=profile
	uid=info.id
	nickname=info.nickname
	name="Guest_"+str(uid)
	species=info.species if home.library.models.size()>info.species else 0
	role=info.role
	favorite=info.favorite
	height=info.height
	tempo=info.tempo
	local_rng.seed=55462+uid*927
	hunger=local_rng.randf_range(.22,.55)
	vigor=local_rng.randf_range(.65,.94)
	favorite_at=local_rng.randf_range(12.,55.)
	location=nav.nearest(start)
	position=Floor.space(location,nav.floor_y(location))
	prev_draw_position=position
	actor=Body.new()
	add_child(actor)
	actor.setup(home.library,species,height,uid)
	actor.prop_get=home.make_prop
	timer=home.rand(2.4,7.5)
	visit_cooldown=home.rand(7.,34.)
	greeting_wait=home.rand(1.,12.)
	total_sec=uid*.6
func mood()->String:
	if task=="sleep" and phase=="do":return "睡得香"
	if stress>.61:return "有点委屈"
	if vigor<.225:return "困了"
	if hunger>.696:return "肚子饿"
	if lonely>.712:return "想聊聊"
	if joy>.895:return "很开心"
	if joy>.73:return "开心"
	if joy<.37:return "想安静一会"
	return "平静"
func description()->String:
	if hold:return "在怀里"
	if phase=="put":return "在空中" if flight.stage=="flight" else ("慢慢站起来" if flight.age>1.06 else "摔了一跤") if flight.outcome=="fall" else "落地"
	if phase=="travel":
		if task in ["follow","wander","come"]:return TASK_CN[task]
		return "去"+TASK_CN.get(task,task)
	if response_time>.0 and reaction!="":return TASK_CN.get(reaction,"回应你")
	return TASK_CN.get(task,"休息")
func say(line:String,span=3.6,quiet=false,reason=""):
	if line.strip_edges().is_empty():return
	speech=line
	call_reason=reason
	voice_left=span
	speech_wait=span+2.4
	if not quiet:director.speech_event(self,line)
func respond(id,seconds=1.86,emote="",weight=1.):
	if not hold or id not in ["jump","turn","dance"]:
		reaction=id
		response_time=seconds
		response_full=seconds
	if emote!="":actor.emote(emote,seconds*.9375,weight)
	gaze=maxf(gaze,seconds)
func small_talk(choice:String):
	if narrative.has("quiet_task"):return
	if speech_wait<0. and director.rand(0,1)<.42:
		var list=director.words.get(choice,[])
		if not list.is_empty():say(list[local_rng.randi_range(0,list.size()-1)])
func release_spot():
	if not lease.is_empty() and director.booked.get(lease,-1)==uid:director.booked.erase(lease)
	lease=""
func interrupt(want="",chosen=false):
	demonstration=""
	demo_timer=.0
	follow_mode=want=="follow"
	stay_mode=want=="stay"
	manual=chosen
	new_task=want
	response_time=0.
	actor.emote("",0.)
	if hold:return
	if phase in ["put","leave"]:return
	if dock_amount>.002:
		phase="leave"
		actor.sleeping=false
		return
	_clear()
func _clear():
	release_spot()
	phase="free"
	task="rest"
	path.clear()
	goal={}
	speed=Vector2.ZERO
	timer=.07
	dock_amount=0.
	actor.sleeping=false
	actor.relax=.0
	actor.rotation=Vector3.ZERO
	actor.position=Vector3.ZERO
func assign(id:String,record:Dictionary,duration:float):
	release_spot()
	goal=record
	lease=goal.get("key","")
	if not lease.is_empty():director.booked[lease]=uid
	task=id
	action_clock=0.
	action_span=duration
	station_celebrated=false
	timer=duration
	target_angle=goal.angle
	dock_amount=0.
	location=Floor.flat(position)
	path=nav.route(location,goal.entry)
	var prior=location
	starting_distance=.0
	for node in path:
		starting_distance+=prior.distance_to(node)
		prior=node
	travel_deadline=maxf(28.,starting_distance*2.42+8.)
	phase="travel"
	stuck=0.
	best_distance=INF
	detour_clock=0.
	travel_time=0.
	if location.distance_to(goal.entry)<.09:_arrive()

func local(id:String,duration:float,angle):
	assign(id,{"key":"","action":"local","where":position,"angle":angle,"entry":location,"dock":false},duration)
func _arrive():
	speed=Vector2.ZERO
	path.clear()
	if goal.is_empty():return
	target_angle=goal.angle
	location=goal.entry
	position=Floor.space(location,nav.floor_y(location))
	if goal.dock:
		phase="enter"
		dock_amount=.0
		return
	_begin()

func _begin():
	phase="do"
	if task in ["follow","come"]:
		if task=="come":
			if narrative.has("quiet_task"):
				task="look"
				action_span=director.rand(16.1,20.4)
				respond("nod" if uid%3 else "wave",1.427,"Smile",.41)
			else:task="hello"
			if not narrative.has("quiet_task"):say(["我过来啦。","找到你了！","在这里呀。"][uid%3],2.5)
		else:task="look"
		gaze=3.2
		visit_cooldown=director.rand(45.,88.)
	if task=="wander":task="rest"
	timer=action_span
	action_clock=.0
	match task:
		"sleep":
			actor.sleeping=true
			small_talk("sleep")
		"eat","tea":
			small_talk("food")
		"fish","read","play","dance","watch","cook","garden":
			small_talk(task)
		"greet","listen":
			actor.emote("Delight",1.9,.72)
			gaze=3.4
		"jump","turn","point","nod","hello","happy","wake","wave","bow","ear","cheer","smile","wag","cry","angry","no","think":
			gaze=2.1
	director.started(self,task)
	narrative.erase("quiet_task")

func _complete():
	var finished=task
	if finished=="sleep":
		vigor=maxf(vigor,.77)
		if new_task.is_empty():new_task="wake"
	if finished in ["eat","tea"]:hunger=maxf(.01,hunger-.25)
	if finished==favorite:joy=minf(1.,joy+.114)
	if finished in ["play","read","fish","dance","watch","garden","cook","tea","eat"]:
		joy=minf(1.,joy+.071)
		last_fun=finished
		points+=1
	if finished=="wake":actor.emote("Smile",1.,.6)
	director.finished(self,finished)
	manual=false
	if dock_amount>.002:
		phase="leave"
		actor.sleeping=false
	else:
		_clear()
		timer=director.rand(1.,4.)

func _travel(delta:float):
	if path.is_empty():
		_arrive()
		return
	travel_time+=delta
	if not Floor.same(location,path[0]):
		# Cross only at the threshold. A room change must never kick the hair rig.
		var exit_pt=Floor.GATE if Floor.outside(location) else Floor.LOBBY
		if location.distance_to(exit_pt)>.34:
			path=nav.route(location,goal.entry)
			return
		location=path[0]
		path.remove_at(0)
		position=Floor.space(location,nav.floor_y(location))
		prev_draw_position=position
		target_angle=PI if Floor.outside(location) else .0
		rotation.y=target_angle
		speed=Vector2.ZERO
		actor.springs.reset_motion()
		actor.balance.reset()
		best_distance=INF
		detour_clock=.0
		stuck=.0
		return
	shortcut-=delta
	if path.size()>1 and shortcut<0. and location.distance_to(path[0])<.71:
		shortcut=.16
		if nav.clear_line(location,path[1],.236):
			path.remove_at(0)
			best_distance=INF
			detour_clock=.0
	var to=path[0]-location
	if to.length()<(.102 if path.size()==1 else .072):
		best_distance=INF
		detour_clock=.0
		path.remove_at(0)
		if path.is_empty():_arrive()
		return
	target_angle=Floor.yaw(to)
	var walk=(.591+.181*tempo)*sqrt(height)
	var progress=location.distance_to(goal.entry)
	var long_trip=smoothstep(4.,10.,starting_distance)*smoothstep(.551,2.364,progress)
	walk=lerpf(walk,maxf(walk*1.227,.983),long_trip)
	if task in ["come","follow","ball"] and location.distance_to(goal.entry)>1.21:walk*=1.78
	# Look into the next straight before committing to a corner. Never walk
	# backwards at full speed while the character is still turning.
	if path.size()>1 and Floor.same(path[0],path[1]) and to.length()<.72:
		var next=path[1]-path[0]
		if next.length_squared()>.025:
			target_angle=lerp_angle(target_angle,Floor.yaw(next),.39*(1.-smoothstep(.074,.718,to.length())))
	var difference=absf(angle_difference(rotation.y,target_angle))
	walk*=1.-.942*smoothstep(.557,1.861,difference)
	var v=to.normalized()*minf(walk,2.*to.length()+.265)
	var tangent=Vector2(-v.y,v.x).normalized()
	for other in director.guests:
		if other==self or other.hold or other.dock_amount>.62:continue
		var off=location-Floor.flat(other.position)
		var radius=clampf((height+other.height)*.215,.39,.66)
		var dist=off.length()
		if dist>radius*1.7 or dist<.001:continue
		var ahead=-off.normalized().dot(v.normalized())
		var slide=tangent if tangent.dot(off)>0 else -tangent
		var edge=clampf(1.-dist/(radius*1.7),0.,1.)
		if ahead>.03:
			v+=slide*edge*1.17
			v*=1.-.32*edge
		if dist<radius:v+=off.normalized()*(radius-dist)*2.15
	if best_distance>to.length()+.038:
		best_distance=to.length()
		detour_clock=.0
	else:detour_clock+=delta
	if stuck>.44 or detour_clock>.536+.067*(uid%4):v=to.normalized()*walk
	if detour_clock>1.7:
		path=nav.route(location,goal.entry)
		best_distance=INF
		detour_clock=.0
	speed=speed.move_toward(v.limit_length(walk),delta*3.75)
	var trial=location+speed*delta
	var result=nav.slide(location,trial,.237)
	if result.distance_to(path[0])>to.length()-.052*delta:stuck+=delta
	else:stuck=maxf(0.,stuck-1.7*delta)
	location=result
	if stuck>1.12:
		if not nav.fits(location,.237):location=nav.nearest(location)
		path=nav.route(location,goal.entry)
		stuck=.0
		best_distance=INF
	position=Floor.space(location,lerpf(position.y,nav.floor_y(location),1.-exp(-delta*19.)))
	if travel_time>travel_deadline:
		_clear()
		timer=.2
	if follow_mode and travel_time>1.17 and (not Floor.same(goal.entry,Floor.flat(director.eye)) or goal.entry.distance_to(Floor.flat(director.eye))>1.897):
		interrupt("follow",true)

func _dock(delta:float):
	var entering=phase=="enter"
	dock_amount=move_toward(dock_amount,1. if entering else .0,delta*(1.47 if task!="sleep" else .93))
	var u=smoothstep(.0,1.,dock_amount)
	var forward=Floor.space(goal.entry,nav.floor_y(goal.entry))
	var end:Vector3=goal.where
	if goal.action in ["stool","chair","sofa","food"]:end.y+=.092-(.087 if species else .145)*height
	if goal.action=="read":end.y-=.02
	if goal.action in ["cook","wash","fish"]:
		end.y+=stand_height()
		if goal.action!="fish":end.z-=.054*(1.-height)
	if goal.action=="bed":
		end+=Vector3(0.,.274*height,.0)+Floor.space(Floor.dir(goal.angle)*(.616*height-.316))
	position=forward.lerp(end,u)
	position.y+=sin(u*PI)*(.221 if task=="sleep" else .174)
	location=Floor.flat(position)
	if entering and dock_amount>=1.:_begin()
	elif not entering and dock_amount<=0.:
		_clear()
		timer=director.rand(.36,1.33)
func stand_height():
	if goal.get("action","")=="fish":return clampf(1.053-height*.399,.393,.784)
	var sink=goal.get("action","")=="wash"
	var hand_y=(.348 if species else .378) if sink else (.316 if species else .348)
	return clampf((.947 if sink else .968)-height*hand_y,.276,.84)
func _lay():
	if goal.get("action","") in ["wash","cook","fish"] and dock_amount>.013:
		if not is_instance_valid(stool):
			stool=director.make_prop.call("stepstool")
			if stool:add_child(stool)
		if stool:
			stool.visible=true
			var size=clampf(.316+height*.68,.781,1.265)
			var at=goal.where
			if goal.action!="fish":at.z-=.054*(1.-height)
			stool.global_transform=Transform3D(Basis(Vector3.UP,goal.angle+PI).scaled(Vector3(size,stand_height(),size)*smoothstep(.008,.71,dock_amount)),at)
	elif is_instance_valid(stool):stool.visible=false
	var lay=0.
	if goal.get("action","")=="bed" and task=="sleep":
		lay=smoothstep(.31,.995,dock_amount)
	actor.rotation.x=-1.545*lay+carry_pitch
	actor.relax=lay
	if lay>.43:
		if not is_instance_valid(blanket):
			blanket=director.make_prop.call("bedcover")
			if blanket:add_child(blanket)
		if blanket:
			blanket.visible=true
			blanket.position=Vector3(0.,.009+height*.201+.006*sin(total_sec*2.17),-.109*height)
			blanket.scale=Vector3(clampf(height*1.052,.797,1.082),height*1.16,minf(height*1.05,1.267))*smoothstep(.43,.927,lay)
	elif is_instance_valid(blanket):
		blanket.visible=false
	if phase=="do" and task=="sleep" and lay>.85:
		actor.position.y=height*.0048*sin(total_sec*2.17)
	else:actor.position=Vector3.ZERO
	if hold or phase=="put":
		var center=Vector3.UP*height*.474
		actor.position+=center-Basis.from_euler(actor.rotation)*center
		if phase=="put":actor.position.y+=flight.pivot_adjust(self)
	elif lay<=.0:
		actor.rotation.z=.0
		carry_pitch=.0

func _needs(dt):
	var t=director.rate_for_needs()*dt
	var is_busy=phase=="do"
	hunger=clampf(hunger+t*.00232,0.,1.)
	vigor=clampf(vigor-t*(.0015 if phase=="travel" else .00094),0.,1.)
	joy=clampf(joy-.00064*t-.00155*t*maxf(0.,hunger-.78),.07,1.)
	lonely=clampf(lonely+t*.00191,0.,1.)
	stress=clampf(stress-dt*.016,0.,1.)
	if is_busy:
		match task:
			"sleep":
				vigor=move_toward(vigor,1.,.021*t)
				lonely=move_toward(lonely,.0,.008*t)
			"eat","tea":
				hunger=move_toward(hunger,.0,.046*t)
				joy=move_toward(joy,1.,.013*t)
			"play","dance","fish","garden","bubble","plush":
				joy=move_toward(joy,.95,.012*t)
				vigor=move_toward(vigor,0.,.0022*t)
			"read","watch","sit":
				vigor=move_toward(vigor,.83,.004*t)
			"look","listen","hello","friend","talk":
				lonely=move_toward(lonely,0.,.044*t)
	if gaze>0. or hold:lonely=move_toward(lonely,0.,.031*dt)

func grab(target:Vector3):
	if hold:return
	flight.abandon()
	actor.balance.reset()
	hold_weight=flight.mass(self)
	load_surge=.0
	demonstration=""
	hold=true
	supported=false
	support_roll=.0
	support_yaw=.0
	carry_pitch=.0
	comfort=.0
	comfort_wait=.0
	actor.held=true
	actor.sleeping=false
	release_spot()
	phase="held"
	task="hug"
	goal={}
	new_task=""
	dock_amount=0.
	follow_mode=false
	stay_mode=false
	held_velocity=Vector3.ZERO
	grip_goal=target
	grip_seen=true
	last_lift=total_sec
	gaze=4.
	actor.springs.impulse(Vector3(.02,.43,.0))
	actor.emote("Hurt" if sense.wary>.0 else "Surprise",.49,.38 if sense.wary>.0 else .236)
	respond("hug",1.34)
	director.record(self,"抱抱")
func release(target:Vector2,launch:Vector3=Vector3.ZERO,protect=false,hand=-1):
	if not hold:return
	hold=false
	supported=false
	support_roll=.0
	support_yaw=.0
	grip_seen=false
	actor.held=false
	put_from=position
	put_target=Floor.space(target,nav.floor_y(target))
	put_elapsed=.0
	phase="put"
	response_time=.0
	speed=Vector2.ZERO
	actor.springs.impulse(held_velocity*.54)
	flight.start(self,launch,protect,hand)
func _held(dt):
	var steps=maxi(1,ceili(dt/.011))
	var h=dt/steps
	for i in range(steps):
		var k=(401. if supported else 246.)/lerpf(1.,hold_weight,.512)
		var damping=2.*sqrt(k)*(.879 if supported else .795)
		var acceleration=((grip_goal-position)*k-held_velocity*damping+Vector3.DOWN*9.81)
		load_surge=lerpf(load_surge,clampf(acceleration.length()*.034,.0,1.),1.-exp(-h*21.))
		held_velocity+=acceleration*h
		held_velocity=held_velocity.limit_length(5.72 if supported else 5.39)
		position+=held_velocity*h
	var nearest=flight.eye_guard(self,position,held_velocity)
	if not nearest.is_equal_approx(position):
		var inward=(nearest-position).normalized()
		held_velocity-=inward*minf(.0,held_velocity.dot(inward))
		position=nearest
	var p=Floor.flat(position)
	position.y=maxf(nav.floor_y(p),position.y)
	if position.y<=nav.floor_y(p)+.001 and held_velocity.y<0.:held_velocity.y=.0
	if position.y>3.492-height*.964:position.y=3.492-height*.964;held_velocity.y=minf(.0,held_velocity.y)
	location=p
	target_angle=Floor.yaw(Floor.flat(director.eye-position))+support_yaw
	rotation.y=lerp_angle(rotation.y,target_angle,1.-exp(-dt*7.))
	var pitch_goal=held_velocity.dot(basis.z)*.057+.027
	carry_pitch=lerpf(carry_pitch,clampf(pitch_goal,-.131,.161),1.-exp(-dt*9.2))
	var tip=support_roll-held_velocity.dot(basis.x)*(.043 if supported else .078)
	actor.rotation.z=lerpf(actor.rotation.z,clampf(tip,-.254,.254),1.-exp(-dt*9.4))
	comfort_wait-=dt
	if held_velocity.length()<.52 and stress<.25 and sense.wary<=.0 and supported and not sense.support_sent and absf(support_roll)<.17 and position.y>nav.floor_y(location)+.106:
		comfort+=dt*(1. if supported else .38)
		if comfort>3.87 and comfort_wait<=.0 and voice_left<=.0:
			comfort_wait=8.5
			sense.support_sent=true
			comfort=.0
			actor.emote("Smile",1.34,.514)
			bond=minf(1.,bond+.017)
			joy=minf(1.,joy+.024)
			if supported:replies.play(self,"cradle",.334)
	else:comfort=maxf(.0,comfort-dt*2.)
	if held_velocity.length()>2.17 and shake_wait<=0. and total_sec-last_lift>1.21:
		shake_wait=1.81
		stress+=.163
		if stress>.48:
			actor.emote("Hurt",1.87,.82)
			replies.play(self,"dizzy",.66)
		else:
			actor.emote("Surprise",.58,.77)
			replies.play(self,"sway",.26)
func touch(zone:String,velocity:Vector3,side:float,strength:float,deliberate=false):
	# Direct callbacks are physical-only unless a gesture has been qualified.
	if not deliberate or not sense.can_welcome(self):
		actor.springs.contact(zone,basis.inverse()*velocity,side,minf(strength,.26))
		return
	actor.springs.contact(zone,basis.inverse()*velocity,side,strength)
	var delay=total_sec-last_reaction
	since_contact=.0
	replies.begin_contact()
	if delay<.76 and zone==last_zone or delay<.272:
		trust_combo=clampf(trust_combo+.02,0.,1.)
		return
	last_reaction=total_sec
	last_zone=zone
	if phase=="put" and flight.outcome=="fall":
		stress=maxf(.0,stress-.064)
		actor.emote("Hurt" if stress>.528 else "Content",.921,.719)
		return
	var quiet=voice_left>0. or replies.brushed
	gaze=2.26
	if task=="sleep" and phase=="do" and strength<.73:
		actor.springs.impulse(Vector3(.012,.036,.021))
		return
	if not hold and phase in ["travel","free"]:
		interrupt("",false)
		timer=2.93
	if zone=="hand" and (reaction=="highfive" and response_time>.19 or actor.now=="HighFive"):
		if delay>.48:
			bond=minf(1.,bond+.012)
			actor.emote("Laugh",.76,.95)
			if actor.kind==0:actor.faces.accent({"Blush":.249},.84)
		return
	if zone!="hand" and strength>.90 and velocity.length()>1.97:
		stress=minf(.93,stress+.23)
		joy=maxf(.21,joy-.07)
		respond("surprise",1.3,"Hurt",.72)
		if actor.kind==0:actor.faces.accent({"Wet":.24,"Quiver":.26},.731)
		if not quiet:replies.play(self,"gentle",.58,true)
		return
	joy=minf(1.,joy+.039)
	bond=minf(1.,bond+.013)
	lonely=maxf(.0,lonely-.088)
	if delay>=.96:director.record(self,"摸摸" if zone in ["hair","head"] else "互动")
	if dock_amount>.2 and task not in ["sleep","eat","tea"]:
		actor.emote("Smile",1.18,.47)
		if not quiet:replies.play(self,"seated",.256,true)
		return
	if task=="sleep":
		interrupt("wake",true)
		replies.play(self,"wake",.66,true)
		return
	# Don't restart a clip midway through a gentle stroke.
	if response_time>.24 and reaction=="pet" and zone in ["hair","head"]:
		actor.emote("Content",1.06)
		return
	if not quiet:replies.play(self,zone,.183 if zone!="hand" else .278,true)
	if actor.kind==0:
		# Keep these short accents independent of the dialogue visemes.
		var glance="Look_L" if side>.0 else "Look_R"
		match zone:
			"head","hair":actor.faces.accent({"Blush":.119+.127*trust_combo},1.09)
			"tail":actor.faces.accent({"Glint":.62,"BrowUp":.237,glance:.475},1.13)
			"ear":actor.faces.accent({glance:.71,"BrowUp":.265,"Glint":.47},1.26)
			"hand":actor.faces.accent({"Glint":.752,"Blush":.216},1.14)
			"cheek":actor.faces.accent({"Puff":.411,"Blush":.526,glance:.336},1.12)
			_:actor.faces.accent({"BrowUp":.246,"Glint":.238},.873)
	match zone:
		"head","hair":
			respond("pet",1.367,"Smile" if bond<.57 or stress>.125 or local_rng.randf()<.51 else "Content",.52 if bond<.57 else .687)
		"tail":
			respond("wag",2.326,"Smile",.82)
		"ear":
			respond("ear",2.17,"Delight",.87)
		"hand":
			respond("highfive",2.47,"Delight",.7)
		"cheek":
			respond("happy",2.12,"Shy",.72)
		_:
			respond("nod",1.53,"Smile",.86)
func gift(item:String):
	if item in ["biscuit","mug"]:
		hunger=maxf(.0,hunger-.44)
		bond=minf(1.,bond+.048)
		joy=minf(1.,joy+.117)
		if not hold:interrupt("eat" if item=="biscuit" else "tea",true)
		respond("nod",1.22,"Delight",.81)
		replies.play(self,"give_"+item,.663)
	elif item in ["ball","star","whale","ship","wand","shell"]:
		joy=minf(1.,joy+.16)
		bond=minf(1.,bond+.047)
		if item in ["whale","star","ship","shell"] and not hold:
			actor.cuddle_prop=item
			interrupt()
			timer=4.74
			respond("plush",4.57)
		elif item=="wand" and not hold:
			interrupt()
			timer=5.2
			respond("bubble",4.63)
		else:respond("cheer",1.92,"Happy")
		if item=="ball" and not hold:interrupt("play",true)
		replies.play(self,"give_"+item,.56)
	elif item=="book":
		if not hold:interrupt("read",true)
		replies.play(self,"give_book",.681)
	else:
		respond("point",1.88,"Delight",.84)
		say("拿去试试看吧。")
	director.record(self,"分享")
func _visual(delta,eye,quality):
	var state="Idle"
	var added_speed=tempo
	var is_active=response_time>0. and not sleeping_now()
	if hold:
		state="Cradle"
	elif phase=="put":state="Idle"
	elif is_active and (dock_amount<.15 or not goal.get("dock",false)):
		state=CLIPS.get(reaction,"Idle")
	elif phase=="travel" and speed.length()>.065:
		state="Run" if speed.length()>.988 else "Walk"
		added_speed=clampf(speed.length()/((1.31 if state=="Run" else .654)*sqrt(height)),.68,1.46)
	elif phase=="do" or dock_amount>.43:
		state=CLIPS.get(task,"Idle")
		if task in ["rest","stay"] and call_span>.02:state="Talk"
		if goal.get("action","") in ["food","sofa","chair","stool"]:
			state={"eat":"MealSeat","tea":"TeaSeat","sleep":"NapSeat","talk":"ChatSeat","read":"Read"}.get(task,"Sit")
	elif phase=="free" and call_span>.02:state="Talk"
	if demonstration!="" and demo_timer>.0 and not hold and dock_amount<.025:
		state=demonstration
		added_speed=1.
	if state!=actor.now:
		actor.perform(state,.18 if state not in ["Walk","Run"] else .12,added_speed)
	else:actor.player.speed_scale=added_speed
	if not actor.player.is_playing() and state!="Idle" and phase!="travel":
		if response_time>0.:response_time=0.
		elif demonstration!="":demonstration="";actor.perform("Idle",.2)
		elif phase=="do" and task not in ["cook","garden","wash","collect","search","wake"]:timer=minf(.02,timer)
		else:actor.perform("Idle",.21)
	if state!="Cuddle" and actor.now!="Cuddle" and reaction!="plush":actor.cuddle_prop="whale"
	_lay()
	var aim=eye
	var focus=1. if gaze>0. or hold else .0
	if phase=="do" and task=="friend" and buddy>=0 and buddy<director.guests.size():
		var partner=director.guests[buddy]
		aim=partner.position+Vector3.UP*partner.height*.58
		focus=.82
	elif phase=="do" and task in ["rest","stay","look","listen","talk","hello","greet"] and eye.distance_to(position)<2.82:
		focus=maxf(focus,.68)
	if sense.focus>.037 and not hold and phase!="put":
		aim=aim.lerp(sense.point,sense.focus)
		focus=maxf(focus,sense.focus)
	if phase=="travel":focus*=.43
	var local_speed=basis.inverse()*((position-prev_draw_position)/maxf(.001,delta))
	prev_draw_position=position
	actor.view_distance=eye.distance_to(position+Vector3.UP*height*.581) if director.distance_lod else -.1
	actor.step(delta,local_speed.limit_length(4.2),rotation.y,aim,focus,call_span>.018 and not sleeping_now(),quality)
	actor.balance.apply(self)
	if actor.kind:actor.drops.update(actor,delta)
	if phase=="put" or hold:
		actor.ground_plane(nav.floor_y(location)+(.013 if Floor.outside(location) else -.001))
	elif actor.contact_plane.y>.0:actor.ground_plane(-1.)
func sleeping_now():return task=="sleep" and phase=="do"

func update(dt,eye,time_lod):
	total_sec+=dt
	if demonstration!="" and demo_timer>.0:
		demo_timer-=dt
		if demo_timer<=.0:demonstration=""
	visit_cooldown-=dt
	shake_wait-=dt
	speech_wait-=dt
	call_span=maxf(.0,call_span-dt)
	voice_left-=dt
	greeting_wait-=dt
	gaze-=dt
	since_contact+=dt
	replies.tick(dt)
	sense.update(self,dt)
	pause_auto-=dt
	if response_time>0.:response_time=maxf(0.,response_time-dt)
	else:reaction=""
	if voice_left<0.:speech=""
	_needs(dt)
	if phase=="held":_held(dt)
	elif phase=="put":
		put_elapsed+=dt
		flight.update(self,dt)
	else:
		match phase:
			"free":
				if timer>0.:timer-=dt
				if demonstration=="" and response_time<=.0 and (not new_task.is_empty() or timer<=0.):director.decide(self)
			"travel":_travel(dt)
			"enter","leave":_dock(dt)
			"do":
				if response_time<=0. or sleeping_now():timer-=dt
				action_clock+=dt
				if not station_celebrated and action_clock>1.24:
					station_celebrated=true
					director.activity(self,task)
				if task=="stay" and stay_mode:timer=2.
				if task=="look" and follow_mode and (not Floor.same(location,Floor.flat(eye)) or location.distance_to(Floor.flat(eye))>1.892):timer=.0
				if timer<=0.:_complete()
		if (phase=="free" or phase=="do" and task in ["stay","look","hello","greet","listen","talk"]) and dock_amount<=.02:
			if gaze>0. or (position.distance_to(eye)<2.25 and Floor.same(location,Floor.flat(eye))) or task=="greet":
				target_angle=Floor.yaw(Floor.flat(eye-position))
		actor.balance.steer(self,dt)
	frame_time+=dt
	if frame_time>=([0.,.028,.058][time_lod] as float):
		_visual(frame_time,eye,time_lod)
		frame_time=0.
func restore(s:Dictionary):
	hunger=clampf(s.get("hunger",hunger),0.,1.)
	vigor=clampf(s.get("vigor",vigor),0.,1.)
	stress=clampf(s.get("stress",.0),.0,1.)
	joy=clampf(s.get("joy",joy),0.,1.)
	bond=clampf(s.get("bond",bond),.0,1.)
	lonely=clampf(s.get("lonely",lonely),0.,1.)
	points=s.get("points",0)
	learned=str(s.get("learned","")).left(24)
	target_angle=s.get("yaw",0.)
	rotation.y=target_angle
func pack():
	var q=goal.get("entry",location)
	return {"x":q.x,"z":q.y,"key":lease,"task":task,"timer":timer,"phase":phase,"yaw":rotation.y,"height":height,"hunger":hunger,"vigor":vigor,"stress":stress,"joy":joy,"bond":bond,"lonely":lonely,"points":points,"learned":learned,"variant":info.species,"nickname":nickname}

