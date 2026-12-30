extends Node3D
const Guest=preload("res://life/guest.gd")
const Floor=preload("res://house/floor_map.gd")
const DATA=[
	["鲸汐",0,1.096,"温柔慢热","read",.957,Vector2(-.52,.389)],
	["小蓝",1,.978,"热心贪吃","cook",1.045,Vector2(.519,.346)],
	["团团",0,.666,"爱闹爱玩","play",1.156,Vector2(-1.66,-.918)],
	["薄荷",1,1.152,"爱照顾大家","garden",.932,Vector2(2.315,-2.112)],
	["星砂",0,.862,"安静好奇","fish",1.012,Vector2(-4.118,1.74)],
	["波波",1,.723,"活泼外向","dance",1.119,Vector2(-.72,1.612)],
	["晚晚",0,1.286,"喜欢午睡","watch",.894,Vector2(4.586,-.885)],
	["阿梨",1,.909,"爱讲故事","read",.98,Vector2(1.06,2.742)],
	["米粒",0,.558,"收集小物","collect",1.13,Vector2(-1.266,3.22)],
	["小满",1,1.372,"好客开朗","tea",1.035,Vector2(.237,-1.12)]
]
const TIMES={"plush":8.,"bubble":8.33,"highfive":2.52,"read":37.,"tea":15.,"eat":16.,"cook":10.,"sleep":49.,"sit":23.,"terrace":27.,"watch":16.,"play":17.,"dance":10.,"collect":14.,"garden":11.,"fish":18.,"wash":6.,"search":5.,"greet":3.1,"hello":3.1,"friend":6.,"look":4.3,"talk":4.2,"listen":4.1,"stay":33.,"come":3.2,"follow":1.57,"wander":1.8,"wake":4.,"rest":3.,"pet":2.8,"jump":1.7,"point":2.6,"smile":2.2,"wave":3.,"cheer":2.4,"nod":1.85,"bow":2.65,"wag":3.5,"turn":3.0,"ear":2.95,"happy":2.44,"cry":3.42,"angry":2.24,"no":2.05,"think":2.94}
const OPTIONS={"eat":["food","stool","sofa"],"tea":["stool","chair","food","sofa"],"read":["chair","read","sofa","stool"],"sit":["sofa","chair","stool","read"],"sleep":["bed","sofa","chair"],"fish":["fish"],"cook":["cook"],"garden":["garden"],"collect":["collect"],"play":["play"],"dance":["dance"],"wash":["wash"],"watch":["sea"],"search":["search"],"wander":["wander"]}
const words={
	"read":["这一页夹着一片海草。","念完这一章再去玩。","这本书里有个发光的岛。"],
	"watch":["海面上有碎银一样的光。","等一艘小船经过。","想把这一刻画下来。"],
	"sleep":["晚安，记得留一盏小灯。","打个小盹儿……","要梦见鲸群了。"],
	"food":["给你留了一块！","好香啊。","这个杯子还暖着。"],
	"fish":["小鱼跟着我的手指游呢。","那条橙色的小鱼睡醒了。","想去海底玩。"],
	"garden":["新芽长出来了。","喝饱水快快长大吧。"],
	"dance":["一起跳呀！","一拍，两拍，摆一摆尾巴。"],
	"cook":["烤箱热起来啦。","等一下就有香香的小饼干。"],
	"play":["要传给你吗？","嘿，接住了！"]
}
signal spoke(person,line)
signal journal_entry(person,event)
signal activity_began(person,event)
signal activity_tick(person,event)
signal roster_changed()
var quality=2
var library
var nav
var make_prop:Callable
var guests:Array=[]
var profiles=[]
var frozen={}
var booked={}
var roll=RandomNumberGenerator.new()
var eye=Vector3(0,1.48,2.14)
signal landed(guest,kind,power,hand)
var selected=0
var clock_hour=16.18
var day=1
var timescale=1.
var simulation=1.
var elapsed=.0
var social_left=18.
var next_visit=17.
var focus_lock=false
var social_log=[]
var history=[]
var appearance=0
var running=true
var distance_lod=true
var hold_target=-1
var allow_chatter=true
var alert=false
var good_outdoor_weather=true
var wet_day=false
var response_gap=.0
var touch_voice=1
var whale_cooldown=.0
func setup(map,bank,prop_factory,detail=2):
	name="Household"
	nav=map
	library=bank
	make_prop=prop_factory
	quality=detail
	roll.randomize()
	for i in DATA.size():
		var a=DATA[i]
		profiles.append({"id":i,"nickname":a[0],"species":a[1],"height":a[2],"role":a[3],"favorite":a[4],"tempo":a[5],"start":a[6]})
func rand(a,b):return roll.randf_range(a,b)
func rate_for_needs():return minf(5.,.72+.28*timescale)
func current():
	if guests.is_empty():return null
	return guests[clampi(selected,0,guests.size()-1)]
func set_count(n:int,start_game=false):
	n=clampi(n,1,10)
	library.crowd_size=n
	while guests.size()>n:
		var a=guests.pop_back()
		if a.hold:hold_target=-1
		a.release_spot()
		frozen[str(a.uid)]=a.pack()
		a.queue_free()
	while guests.size()<n:
		var i=guests.size()
		var p=profiles[i]
		var saved=frozen.get(str(i),{})
		if saved is Dictionary and not saved.is_empty():
			p.height=clampf(saved.get("height",p.height),.49,1.5)
			p.species=clampi(saved.get("variant",p.species),0,1)
			p.nickname=str(saved.get("nickname",p.nickname)).left(10)
		var initial=p.start
		if saved.has("x") and saved.has("z"):initial=Vector2(saved.x,saved.z)
		var a=Guest.new()
		add_child(a)
		guests.append(a)
		a.setup(self,p,nav.free_spot(initial,others(a),.684))
		var restored=false
		if not saved.is_empty():
			a.restore(saved)
			var key=saved.get("key","")
			var id=saved.get("task","rest")
			var station=nav.seats.get(key,nav.deck_spots.get(key))
			if station!=null and not booked.has(key) and id in TIMES:
				a.assign(id,station,clampf(saved.get("timer",5.),.6,78.))
				if saved.get("phase","")=="do":
					a._arrive()
					if a.goal.dock:
						a.dock_amount=1.
						a._dock(.01)
					a.rotation.y=a.target_angle
				restored=true
		if not restored:
			a.rotation.y=Floor.yaw(Floor.flat(eye-a.position))
			a.target_angle=a.rotation.y
			if i<2 and start_game:
				a.gaze=6.
				a.timer=6.+i*2.1
				a.respond("wave" if i==0 else "smile",2.853)
				a.speech_wait=3.1
			elif i==2 and start_game:
				a.new_task="play"
			elif i==3 and start_game:a.new_task="read"
			else:a.timer=rand(.85,2.)
	selected=clampi(selected,0,n-1)
	roster_changed.emit()
func adjust(id:int,height:float=-1.,new_kind=-1):
	if id<0 or id>=guests.size():return
	var a=guests[id]
	if height>0.:
		a.height=clampf(height,.48,1.5)
		profiles[id].height=a.height
		a.actor.apply_height(a.height)
		if a.goal.get("dock",false) and a.phase=="do":
			a.phase="enter"
			a.dock_amount=.997
	if new_kind>=0 and new_kind<library.models.size() and new_kind!=a.species:
		a.species=new_kind
		profiles[id].species=new_kind
		var old=a.actor
		a.actor=Guest.Body.new()
		a.add_child(a.actor)
		a.actor.setup(library,new_kind,a.height,id)
		a.actor.prop_get=make_prop
		a.actor.held=a.hold
		a.actor.sleeping=a.sleeping_now()
		old.queue_free()
		a.actor.emote("Smile",1.3,.83)
		a.say("换好啦！",1.6)
	roster_changed.emit()

func record(a,event):
	history.append({"guest":a.nickname,"event":event,"time":time_string(),"day":day})
	if history.size()>40:history.pop_front()
	journal_entry.emit(a,event)
func speech_event(a,line):spoke.emit(a,line)
func started(a,task):activity_began.emit(a,task)
func activity(a,task):activity_tick.emit(a,task)
func finished(a,task):
	if task=="cook":
		a.say("饼干烤好了，大家来吃吧。",3.1)
		a.new_task="eat"
		var n=0
		for kid in guests:
			if kid!=a and n<2 and kid.hunger>.53 and available(kid):
				kid.interrupt("eat")
				n+=1
	if task=="search":a.new_task="read"
	if task=="wash" and a.hunger>.38:a.new_task="eat"
	if task in ["cook","read","garden","fish","collect","play"]:record(a,{"cook":"烤好点心","read":"读完一章","garden":"给花浇水","fish":"看小鱼","collect":"收起明信片","play":"玩球"}[task])
func others(skip=null):
	var arr=[]
	for g in guests:
		if g!=skip and not g.hold:arr.append(Floor.flat(g.position))
	return arr
func time_string():
	var h=posmod(int(clock_hour),24)
	var m=clampi(int((clock_hour-floor(clock_hour))*60),0,59)
	return "%02d:%02d"%[h,m]

func reset_day(hour:float):
	clock_hour=fposmod(hour,24.)
	for a in guests:
		if a.hold or a.manual or a.follow_mode or a.stay_mode:continue
		if sleeping_hour(a):
			a.interrupt("sleep")
		elif a.sleeping_now():a.interrupt("wake")
		elif eating_hour(a):
			a.hunger=maxf(a.hunger,.65)
			a.interrupt("eat")
func eating_hour(a):
	for h in [7.55,12.18,18.17]:
		if absf(clock_hour-h-(a.uid%4)*.121)<.39 and a.hunger>.29:return true
	return false
func sleeping_hour(a):return clock_hour>=21.72+float(a.uid%4)*.392 or clock_hour<6.25+float(a.uid%5)*.303
func find_station(id:String,a,preferred=""):
	var types=OPTIONS.get(id,[])
	var best=null
	var low=INF
	var wanting_deck=id=="watch" and (preferred=="terrace" or (preferred=="" and (Floor.outside(Floor.flat(eye)) or Floor.outside(a.location) or (good_outdoor_weather and rand(0.,1.)<.397))))
	var pool=nav.deck_spots if wanting_deck else nav.seats
	for key in pool:
		var anchor=pool[key]
		var priority=types.find(anchor.action)
		if priority==-1 or (key in booked and booked[key]!=a.uid):continue
		var score=priority*3.74+anchor.entry.distance_to(a.location)*.185+rand(0.,1.85)
		if preferred==key:score-=50.
		if a.uid%6==int(key.right(1)) and key.begins_with("bed"):score-=2.
		for g in guests:
			if g!=a and not g.hold and anchor.entry.distance_to(g.location)<.55:score+=.73
		if score<low:
			best=anchor
			low=score
	if best==null and wanting_deck:
		# Larger parties share the deck; don't divert a requested visit back inside.
		var busy=others(a)+[Floor.flat(eye)]
		for key in nav.deck_spots:
			if key in booked:busy.append(nav.deck_spots[key].entry)
		var point=nav.free_spot(Vector2(-2.74+.66*(a.uid%10),-7.128),busy,.594)
		best={"key":"","action":"sea","entry":point,"where":Floor.space(point),"angle":PI,"dock":false}
	return best

func available(a):
	return not (a.demonstration!="" or a.pause_auto>0. or a.manual or a.hold or a.sleeping_now() or a.follow_mode or a.stay_mode or a.phase in ["leave","put","enter"] or a.gaze>.0)

func _choice(a):
	if sleeping_hour(a):return "sleep"
	if a.vigor<.184:return "sleep"
	if (a.hunger>.72 or eating_hour(a)):
		return "cook" if a.favorite=="cook" and rand(0.,1.)>.28 else "eat"
	if a.lonely>.68 and a.visit_cooldown<0. and next_visit<=.0 and not focus_lock:
		next_visit=27.
		return "come"
	if a.joy<.43:return ["play","fish","tea","dance"][a.uid%4]
	if a.last_fun!=a.favorite and rand(.0,1.)<.37:return a.favorite
	var list=["read","tea","watch","fish","play","dance","sit","garden","collect","wander","search","cook","wander","wash","bubble","plush"]
	var id=list[roll.randi_range(0,list.size()-1)]
	if id==a.last_fun:id="wander"
	if (a.hunger<.29 and id in ["tea","cook"]):id="sit"
	return id

func decide(a):
	if a.hold:return
	var preferred=a.narrative.get("preferred","")
	a.narrative.erase("preferred")
	var id=a.new_task
	a.new_task=""
	if id.is_empty():
		if a.follow_mode:id="follow"
		elif a.stay_mode:id="stay"
		elif not a.chain.is_empty():
			id=a.chain.pop_front()
			a.manual=true
		else:id=_choice(a)
	if not id in TIMES:id="rest"
	var duration=TIMES[id]*rand(.81,1.19)
	if a.manual:duration=TIMES[id]
	if id=="terrace":
		id="watch"
		preferred="terrace"
	if id=="sleep" and sleeping_hour(a):
		duration=clampf(fposmod(6.32+float(a.uid%5)*.31-clock_hour,24.)*73./maxf(.1,timescale),23.,950.)
	elif id in ["come","follow"]:
		var dst=Floor.flat(eye)
		var look_dir=(a.location-dst).normalized()
		if look_dir.length_squared()<.1:look_dir=Vector2(0,-1)
		var wanted=dst+look_dir*clampf(.62+a.height*.49,.77,1.29)
		if not Floor.same(dst,wanted) or not nav.fits(wanted,.267):
			var alt=Vector2(look_dir.y,-look_dir.x)
			if alt.length_squared()<.2:alt=Vector2.RIGHT
			var candidates=[dst+alt,dst-alt,dst-look_dir,dst]
			for q in candidates:
				if Floor.same(q,dst) and nav.fits(q,.267):wanted=q;break
			if not Floor.same(dst,wanted):wanted=dst
		var pos0=a.narrative.get("gather",Vector2.INF)
		a.narrative.erase("gather")
		if not pos0.is_finite() or not Floor.same(dst,pos0) or not nav.fits(pos0,.259) or pos0.distance_to(dst)>4.25:
			pos0=nav.free_spot(wanted,others(a)+[dst],.617)
		var rec={"key":"","action":"visit","where":Floor.space(pos0),"angle":Floor.yaw(dst-pos0),"entry":pos0,"dock":false}
		a.assign(id,rec,duration)
		return
	if id in OPTIONS:
		var spot=find_station(id,a,preferred)
		if spot!=null:
			a.assign(id,spot,duration)
			return
		if id=="sleep":
			var spare=find_station("sit",a)
			if spare!=null:
				a.assign(id,spare,duration)
				return
		if a.manual and not a.narrative.has("quiet_task"):a.say("那边坐满了，先在这里吧。",2.6)
		if id in ["sit","eat","tea","play","dance","read","sleep"]:
			a.local(id,minf(duration,18.),a.rotation.y)
			return
		id="rest"
		duration=3.26
	a.local(id,duration,Floor.yaw(Floor.flat(eye-a.position)) if a.manual else a.rotation.y)

func command(a,id:String,chosen=true,preferred=""):
	if a==null:return false
	if id=="stop":id="rest"
	if not id in TIMES:return false
	a.chain.clear()
	a.pause_auto=3.5
	a.narrative.erase("gather")
	a.narrative.erase("quiet_task")
	a.narrative["preferred"]=preferred
	a.interrupt(id,chosen)
	if chosen:
		a.gaze=2.4
		a.bond=minf(1.,a.bond+.006)
		a.lonely=maxf(0.,a.lonely-.21)
	return true

func get_nearest(where:Vector3,radius:float):
	var best=null
	for a in guests:
		if a.hold:continue
		var d=where.distance_to(a.position+Vector3.UP*a.height*.58)
		if d<radius:
			radius=d
			best=a
	return best
func _social():
	if guests.size()<2:return
	var people=[]
	for a in guests:
		if available(a) and a.phase in ["do","free"] and a.dock_amount<=0. and not sleeping_hour(a) and a.task in ["wander","rest","watch","fish","listen","play","dance","garden","greet","look"]:
			people.append(a)
	if people.size()<2:return
	var a=people[roll.randi_range(0,people.size()-1)]
	var b=null
	var dist=2.88
	for g in people:
		if g==a:continue
		var d=a.location.distance_to(g.location)
		if d<dist and nav.clear_line(a.location,g.location,.156):
			b=g
			dist=d
	if b==null:return
	var lines=[["一会儿一起去看鱼吗？","好，我去找鱼食。","fish"],["你闻到饼干的香气了吗？","闻到了，去厨房吧。","eat"],["我们读到哪儿了？","小灯塔那一页！","read"],["要不要一起摇摇尾巴？","等我数到三呀。","dance"]]
	if Floor.outside(a.location):lines=[["我们数一数有几只海鸥？","先从灯塔旁边开始！","terrace"],["给小鲸鱼吹一串泡泡吧。","看看谁的泡泡飘得更远。","bubble"]]
	var dialog=lines[roll.randi_range(0,lines.size()-1)]
	for who in [a,b]:
		var other=b if who==a else a
		who.interrupt()
		who.buddy=other.uid
		who.local("friend",5.3,Floor.yaw(other.location-who.location))
		who.chain=[dialog[2]]
	a.say(b.nickname+"，"+dialog[0],2.46)
	b.narrative["answer"]=dialog[1]
	record(a,"邀请"+b.nickname)
func _separate(dt):
	for i in range(guests.size()):
		var a=guests[i]
		if a.hold or a.dock_amount>.08 or not a.phase in ["travel","free","do"]:continue
		for j in range(i):
			var b=guests[j]
			if b.hold or b.dock_amount>.08 or not b.phase in ["travel","free","do"]:continue
			var offset=a.location-b.location
			var span=clampf((a.height+b.height)*.2187,.35,.64)
			var d=offset.length()
			if d>=span:continue
			if d<.003:offset=Vector2(1,0)
			var push=offset.normalized()*minf(.364*dt,(span-d)*.315)
			for who in [a,b]:
				var local_push=push if who==a else -push
				if who.phase=="travel" and who.path.size()==1 and who.path[0].distance_to(who.location)<.26:local_push*=.21
				if who.phase=="travel":
					if who.detour_clock>.41:local_push*=.01
					elif who.uid%3==0:local_push*=.64
				who.location=nav.slide(who.location,who.location+local_push,.237)
				who.position.x=who.location.x
				who.position.z=who.location.y

func tick(dt:float,head:Vector3):
	if not running:return
	eye=head
	var step=dt*simulation
	clock_hour+=step*timescale/73.
	if clock_hour>=24.:
		day+=1
		clock_hour-=24.
	elapsed+=step
	response_gap-=step
	whale_cooldown-=step
	social_left-=step
	next_visit-=step
	for a in guests:
		if a.task=="friend" and a.phase=="do" and a.action_clock>2.46 and a.narrative.has("answer"):
			a.say(a.narrative.answer,2.83)
			a.narrative.erase("answer")
		if a.task=="sleep" and a.phase=="do" and not sleeping_hour(a) and a.timer>90.:a.timer=1.1+a.uid*.36
		var dist=a.position.distance_to(eye)
		var level=0 if dist<2.85 else 1 if dist<5.73 else 2
		if quality==2 and dist<5.:level=0
		if a.hold or a.since_contact<2. or not distance_lod:level=0
		if a.uid==selected and focus_lock:
			a.gaze=1.3
			if a.phase=="free":a.timer=maxf(.66,a.timer)
		a.update(step,head,level)
		if allow_chatter and Floor.same(a.location,Floor.flat(eye)) and a.greeting_wait<=0. and a.visit_cooldown<.0 and next_visit<0. and available(a) and dist<1.914 and a.phase=="free" and not focus_lock:
			a.respond("wave",2.39,"Delight",.79)
			a.greeting_wait=53.
			a.visit_cooldown=51.
			if a.since_contact>6. and response_gap<=.0 and a.speech_wait<=.0:a.say(a.replies.greet(a),3.)
			next_visit=14.
	if social_left<=0. and not focus_lock:
		social_left=rand(14.,29.)
		_social()
	_separate(step)
func whale_sighting():
	if whale_cooldown>.0:return
	var seen=[]
	for a in guests:
		if not Floor.outside(a.location) or a.sleeping_now() or a.phase=="travel" or a.demonstration!="":continue
		if not a.hold and a.phase!="put" and a.response_time<=0.:
			a.respond("point" if seen.is_empty() else "cheer",2.52,"Delight",.86)
			a.gaze=.0
			a.target_angle=Floor.yaw(Vector2(-3.38,-19.24)-a.location)
		if a.voice_left<=0.:seen.append(a)
	if seen.is_empty():return
	var who=seen[0]
	who.say(["快看！小鲸鱼来啦！","它在跟我们打招呼呢！","那串小浪花，是它的尾巴！"][who.uid%3],2.69)
	record(who,"在露台看见了小鲸鱼")
	whale_cooldown=43.
func save_data():
	var roster=frozen.duplicate(true)
	for a in guests:roster[str(a.uid)]=a.pack()
	return {"v":2,"cast":library.models.size(),"residents":roster,"selected":selected,"count":guests.size(),"day":day,"hour":clock_hour,"speed":timescale,"events":history.slice(-24)}
func restore_data(d,first_pair=false):
	clock_hour=clampf(d.get("hour",16.18),0.,23.999)
	day=maxi(1,int(d.get("day",1)))
	timescale=clampf(d.get("speed",1.),0.,8.)
	selected=clampi(d.get("selected",0),0,9)
	history=d.get("events",[])
	frozen=d.get("residents",{}).duplicate(true)
	# Before 1.1 the fallback mesh was recorded as the preferred model.
	# Restore only the named default partner on first import to that old room.
	if first_pair and not d.has("cast") and library.models.size()>1 and frozen.get("1",{}).get("nickname","")==DATA[1][0]:
		var prior_pair=false
		for slot in frozen.values():
			if slot is Dictionary and slot.get("variant",0)==1:prior_pair=true
		if not prior_pair:frozen["1"].variant=1
	set_count(d.get("count",4),true)

