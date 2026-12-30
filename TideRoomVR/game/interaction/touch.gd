extends Node
## The desktop pointer and both tracked hands share targeting and item ownership.
const Floor=preload("res://house/floor_map.gd")
const ThrowSpeed=preload("res://interaction/throw_speed.gd")
const Grip=preload("res://xr/hand_fit.gd")
const ZONES={"cheek":"轻点脸颊","body":"打个招呼","head":"摸摸头","hair":"顺顺头发","ear":"碰碰耳鳍","hand":"击掌","tail":"摸摸尾巴"}
const SITES={
	"terrace":["去海风露台",.257,"terrace"],"return":["回到小屋",.81,"terrace"],"view":["摇响船铃，唤来小鲸鱼",.348,"whale"],
	"door":["打开小屋手册",.62,"menu"],"sofa":["坐在沙发上",.66,"sit"],"tea":["一起喝茶",.51,"tea"],
	"rug":["来跳个舞",.658,"dance"],"plant":["照看盆栽",.44,"garden"],"clock":["调整时间",.32,"house"],
	"cook":["烤曲奇",.43,"cook"],"sink":["洗手",.32,"wash"],"pantry":["找点心",.57,"eat"],
	"table":["一起吃饭",.55,"eat"],"books":["挑一本书",.824,"read"],"chair":["在这儿阅读",.44,"read"],
	"lamp":["开关灯",.411,"lamp"],"notes":["小屋日记",.45,"diary"],"journal":["小屋日记",.61,"diary"],
	"bed":["盖好被子休息",.52,"sleep"],"album":["潮汐纪念册",.452,"album"],"tank":["投喂小鱼",.885,"fish"],
	"couch":["歇一会儿",.528,"sit"],"play":["玩球",.548,"play"]}
var family
var home
var nav
var foley
var fx
var toys
var hands=[]
var stations=[]
var range_m=4.25
var stroke=.0
var touch_enabled=true
var attacks=true
var gravity=true
var rim=preload("res://interaction/rim.gd").new()
const Magnet=preload("res://interaction/magnet.gd")
const FLEX=["crest","ribbon","fin","strand","back","temple","fringe","curl","fluke","tail","lace","bow","apron","skirt","cuff"]
const Intent=preload("res://interaction/gesture.gd")
var haptic_level=1.
var hold_smoothing=true
var hands_active=true
var elapsed=0.
var pop_cooldown=.0
signal notice(message)
signal page(id)
signal terrace
signal event(person,id)
signal haptic(hand,power,seconds)
signal interact(person)
func setup(room,people,objects,sounds,floating):
	name="Contact"
	nav=room.nav
	home=room
	family=people
	toys=objects
	foley=sounds
	fx=floating
	for i in range(2):
		hands.append({"i":i,"magnet":Magnet.new(),"intent":Intent.new(),"ui_guard":false,"active":false,"t":Transform3D.IDENTITY,"origin":Vector3.ZERO,"dir":Vector3.FORWARD,"point":Vector3.ZERO,
			"v":Vector3.ZERO,"spin":Vector3.ZERO,"aim":{},"item":null,"friend":null,"offset":Vector3.ZERO,"reach":.0,"vr":false,
			"rebound":Vector3.ZERO,"help_velocity":Vector3.ZERO,"help_time":-5.,"help_lever":Vector3.ZERO,"load_beat":.0,"initial_lift":.0,"settled":.0,"hand_side":1.,"history":[],"release_speed":Vector3.ZERO,"grace":.0,"grip_window":.0,"pads":PackedVector3Array(),
			"bell_touch":false,"rebase":false,"rub":.0,"pressed":false,"pulse":.0,"last_touch":.0,"zone":"","who":-1,"let_go":.0,"rotate":Basis.IDENTITY,"phase":.0,"last":Vector3.ZERO})
	for id in nav.sites:
		if not id in SITES:continue
		var j=-1
		for p in nav.sites[id]:
			j+=1
			var preferred=""
			match id:
				"bed":preferred="bed"+str(j)
				"couch":preferred="studio1"
				"sofa":preferred="sofa1"
				"chair":preferred="chair"
				"plant":preferred="green"+str(j+1)
				"play":preferred="mat"
			stations.append({"id":id,"point":p,"title":SITES[id][0],"r":SITES[id][1],"action":SITES[id][2],"preferred":preferred})
	family.landed.connect(_landed)
	toys.notify.connect(func(msg):notice.emit(msg))
	toys.handled.connect(focus)
	toys.event.connect(func(g,id):event.emit(g,id))
	fx.burst_near.connect(_pop)
func _landed(g,kind,power,hand):
	var heavy=kind=="fall"
	if not g.flight.clean:
		foley.sound("step",g.position,.537 if kind=="land" else 6.3 if heavy else 3.617,.738 if heavy else 1.036)
		if heavy:foley.sound("brush",g.position,1.8,.731)
		if hand>=0 and hand<hands.size() and g.flight.span<.72 and not has_hold(hands[hand]):
			pulse(hands[hand],clampf(.033*power,.037,.183),.056 if heavy else .033)
func focus(g):
	if is_instance_valid(g):
		family.selected=g.uid
		interact.emit(g)
func _pop(p):
	foley.sound("bubble",p,-1.,1.41,.03)
	if pop_cooldown>.0:return
	pop_cooldown=.26
	event.emit(family.current(),"pop")
func pulse(h,power=.2,sec=.04):
	if h.vr and h.pulse<=0. and haptic_level>.001:
		h.pulse=sec+.035
		haptic.emit(h.i,clampf(power*haptic_level,.02,1.),sec)
func has_hold(h):return h.item!=null or is_instance_valid(h.friend)
func holding():return has_hold(hands[0]) or has_hold(hands[1])
func best_actor(i:int=1):
	var h=hands[i]
	if is_instance_valid(h.friend):return h.friend
	if h.aim.get("type")=="friend" and is_instance_valid(h.aim.obj):return h.aim.obj
	return family.current()
func _sphere(a:Vector3,v:Vector3,center:Vector3,r:float):
	var w=a-center
	var b=w.dot(v)
	var c=w.length_squared()-r*r
	var h=b*b-c
	if h<0. or b>0. and c>0.:return INF
	return maxf(.001,-b-sqrt(h))
func _oval(a:Vector3,v:Vector3,center:Vector3,half:Vector3):
	var w=(a-center)/half
	var f=v/half
	var d=f.length_squared()
	var b=w.dot(f)
	var c=w.length_squared()-1.
	var h=b*b-d*c
	if h<0. or b>0. and c>0.:return INF
	return maxf(.001,(-b-sqrt(h))/maxf(d,1.e-7))
func trace_friend(g,o:Vector3,d:Vector3,lim:float):
	var actor=g.actor
	if (g.position-o).length()>lim+g.height*1.07:return {}
	var inv=actor.global_transform.affine_inverse()
	var origin=inv*o
	var ray=inv.basis*d
	var head=actor.sk.get_bone_global_pose(actor.head_idx).origin
	var mid=Vector3(0.,.174 if actor.kind else .201,-.038)
	var dist=_oval(origin,ray,head+mid,Vector3(.298,.298,.29))
	var zone="hair"
	var point=origin+ray*minf(dist,10.)-head
	if point.y>.374:zone="head"
	elif point.z>.128 and point.y<.18:zone="cheek"
	var body=_oval(origin,ray,Vector3(.0,.241,-.016),Vector3(.239,.244,.189))
	if body<dist:
		zone="body"
		dist=body
	var locks=_oval(origin,ray,head+Vector3(.0,-.134,-.182),Vector3(.328,.223,.192))
	if locks<dist:
		dist=locks
		zone="hair"
	if _sphere(o,d,g.position+Vector3.UP*(g.height*.56),g.height*.815)>lim and dist>lim:return {}
	for idx in [actor.left_idx,actor.right_idx]:
		var palm=actor.sk.get_bone_global_pose(idx).origin
		var t=_oval(origin,ray,palm,Vector3.ONE*.081)
		if t<dist+.019:dist=t;zone="hand"
	for side in [-1.,1.]:
		var t=_oval(origin,ray,head+Vector3(.317*side,.188,-.004),Vector3(.126,.093,.119))
		if t<dist:dist=t;zone="ear"
	var tail=actor.sk.get_bone_global_pose(actor.tail_idx).origin
	var tx=_oval(origin,ray,tail,Vector3(.134,.143,.159))
	if tx<dist:dist=tx;zone="tail"
	if dist>lim:return {}
	var target=o+d*dist
	if not nav.visible_ray(o,target,.087):return {}
	var side=clampf((origin+ray*dist).x/.267,-1.,1.)
	return {"type":"friend","obj":g,"id":zone,"side":side,"at":target,"dist":dist,"text":g.nickname+"   ·   "+ZONES[zone]}
func trace(o:Vector3,d:Vector3,limit:float,skip=null,get_item=true):
	var found={}
	var reach=limit
	for g in family.guests:
		if g==skip or not Floor.same(Floor.flat(o),g.location):continue
		var hit=trace_friend(g,o,d,reach)
		if not hit.is_empty():
			reach=hit.dist
			found=hit
	if get_item:
		for it in toys.items:
			if not toys.available(it):continue
			var p=toys.center(it)
			var t=_sphere(o,d,p,it.r+.019+minf(o.distance_to(p)*.013,.052))
			if t>reach or not nav.visible_ray(o,p,.146):continue
			reach=t
			found={"type":"item","obj":it,"id":it.key,"at":o+d*t,"dist":t,"text":"拿起"+it.title}
	if not found.is_empty():return found
	for site in stations:
		var t=_sphere(o,d,site.point,site.r)
		if t>reach or not nav.visible_ray(o,site.point,site.r*.94):continue
		reach=t
		found={"type":"site","obj":site,"id":site.id,"at":o+d*t,"dist":t,"text":site.title}
	return found
func _mark(h,g,hit:Dictionary,p:Vector3,j:int):
	hit.type="friend"
	hit.obj=g
	hit.dist=.0
	hit.at=p
	hit.part=j
	hit.text=g.nickname+"   ·   "+ZONES[hit.id]
	return hit
func near_touch(h):
	if not h.intent.fist and (fx.pop_near(h.point) or (h.pads.size() and fx.pop_near(h.pads[0]))):pulse(h,.067,.023)
	if not touch_enabled or h.let_go>.0 or has_hold(h):return {}
	var candidates=[]
	for g in family.guests:
		if not Floor.same(g.location,Floor.flat(family.eye)):continue
		if g.position.distance_squared_to(h.point)>(g.height*1.18+.208)**2:continue
		g.actor.surfaces.prepare(g.actor)
		candidates.append(g)
	if candidates.is_empty():return {}
	# A leading fingertip can brush an ear while the palm crosses the crown.
	# Pick the actual touching pad and stay with that resident across seams.
	var best={}
	var score=INF
	for j in range(h.pads.size()+1):
		var pos=h.pads[j] if j<h.pads.size() else h.point
		for g in candidates:
			var hit=g.actor.surfaces.surface(pos,.0185 if j<3 else .022)
			if hit.is_empty():continue
			var d=float(j)*.006+minf(.055,hit.depth)*.12
			if h.intent.target==g.uid:d-=.033
			if h.intent.area==hit.id:d-=.0068
			if d>=score or not nav.visible_ray(family.eye,pos,.102):continue
			best=_mark(h,g,hit,pos,j)
			score=d
		if not best.is_empty() and (h.intent.target==-1 or best.obj.uid==h.intent.target) and j>=1:break
	if best.is_empty() and (h.intent.armed or h.intent.open_hand) and h.intent.continuous and h.intent.free_path:
		# Continuous collision for occasional low-rate frames during a quick swing.
		var travel=h.intent.step
		var n=mini(5,ceili(travel.length()/.042))
		for j in range(1,n):
			var p=h.point-travel*(1.-float(j)/n)
			for g in candidates:
				var hit=g.actor.surfaces.surface(p,.037)
				if not hit.is_empty() and nav.visible_ray(family.eye,p,.085):return _mark(h,g,hit,p,0)
	return best
func _nearest_item(h):
	var close=.085
	var found={}
	for it in toys.items:
		if not toys.available(it):continue
		var where=toys.center(it)
		var t=where.distance_to(h.point)-it.r*.871
		if t>.215:continue
		for pt in h.pads:t=minf(t,where.distance_to(pt)-it.r*.83+.014)
		if t>close or not nav.visible_ray(family.eye,where,.213):continue
		close=t
		found={"type":"item","obj":it,"id":it.key,"at":where,"dist":.0,"text":"拿起"+it.title}
	return found
func _near_fixture(h):
	if h.let_go>.0:return {}
	var pos=h.pads[0] if h.pads.size() else h.point
	var close=INF
	var hit={}
	for site in stations:
		if site.id=="view" or Floor.outside(Floor.flat(site.point))!=Floor.outside(Floor.flat(family.eye)):continue
		var delta=site.point-pos
		var d=delta.length()
		if d>minf(close,site.r*.89+.063):continue
		if not nav.visible_ray(family.eye,pos,.15):continue
		close=d
		hit={"type":"site","obj":site,"id":site.id,"at":pos,"dist":.0,"text":site.title}
	return hit
func _speed(h,velocity,dt):
	var samples=h.history
	samples.push_front([velocity,dt])
	if samples.size()>14:samples.pop_back()
	var t=.0
	var sum=Vector3.ZERO
	var weight=.0
	for s in samples:
		var span=minf(s[1],.105-t)
		if span<=.0:break
		var w=span*(1.13-.58*t/.105)
		sum+=s[0]*w
		weight+=w
		t+=span
	h.release_speed=(sum/maxf(.001,weight)).limit_length(7.21)

func _impact(h,g,at:Vector3,dir:Vector3,power:float,kind="fist"):
	if not attacks or holding() or hands[0].intent.pin!="" or hands[1].intent.pin!="" or not hands_active or not touch_enabled or g.hold:return false
	if not g.sense.strike(g,at,dir,power,h.i,kind):return false
	focus(g)
	h.intent.consume(g.uid,dir)
	h.grip_window=.0
	if kind=="palm":
		foley.sound("brush",at,-.42+power*.94,1.386,.034)
		foley.sound("step",at,-1.82+power*1.436,1.248,.037)
	else:foley.sound("step",at,-.26+power*1.867,.791+power*.106,.033)
	h.pulse=.0
	pulse(h,(.213 if kind=="palm" else .31)+.326*power,(.023 if kind=="palm" else .043)+.017*power)
	event.emit(g,"strike")
	return true
func pc_throw(h,strong=false):
	if h.vr or not h.active or not has_hold(h):return false
	var lift=Vector3.UP*(.89 if strong else .675)
	var direct=(h.dir*(4.328 if strong else 2.866)+lift).limit_length(5.28)
	release(h,true,direct)
	return true
func pc_strike(h,heavy=false,slap=false):
	if h.vr or not h.active or not attacks or has_hold(h):return false
	var hit=trace(h.origin,h.dir,1.69)
	if hit.get("type")!="friend":
		notice.emit("靠近后，按 X 出拳，Shift + X 重击，Alt + X 挥掌")
		return false
	if slap:
		var cross=h.dir.cross(Vector3.UP).normalized()
		return _impact(h,hit.obj,hit.at,(h.dir-cross*.86).normalized(),.521 if heavy else .322,"palm")
	return _impact(h,hit.obj,hit.at,h.dir,.858 if heavy else .386)
func _bend_part(h,g,hit):
	var u=h.intent
	if not u.continuous or u.fist or h.let_go>.0 or u.spent==g.uid:return
	var part=hit.surface
	var s=hit.side
	if part=="face" or part=="torso":return
	g.actor.springs.local_motion.apply_input(h.i,part,s,hit.at,u.offset,u.motion,u.depth,hit.normal)
func _pin(h,g,hit):
	var u=h.intent
	if not u.grip or hit.get("surface","") not in FLEX or g.phase=="put" or u.trigger:return false
	if g.hold and hands[1-h.i].friend==g and g.actor.surfaces.support(h.point):return false
	u.pin=hit.surface
	u.pin_owner=g.uid
	u.pin_side=hit.side
	u.pin_time=.0
	u.bone_at=hit.ref.affine_inverse()*hit.at
	u.anchor=hit.ref.affine_inverse()*h.point
	u.mode=hit.id
	u.armed=false
	u.blocked=true
	u.fired=true
	h.grip_window=.0
	pulse(h,.087,.029)
	return true
func _pin_tick(h,dt):
	var u=h.intent
	if u.pin=="":return false
	var g=null
	for candidate in family.guests:
		if candidate.uid==u.pin_owner:g=candidate;break
	if g==null or not u.grip or u.trigger or not touch_enabled or g.phase=="put" or has_hold(h) or not u.continuous:
		u.pin=""
		u.pin_owner=-1
		u.armed=false
		u.blocked=true
		return false
	var a=g.actor
	var frame=a.skull_global() if u.mode in ["hair","ear","head"] else a.sk.global_transform
	var at=frame*u.bone_at
	var shift=frame.affine_inverse()*h.point-u.anchor
	u.pin_time+=dt
	if shift.length()>.209 or h.point.distance_to(at)>.324 or not nav.visible_ray(family.eye,at,.12):
		u.pin=""
		u.pin_owner=-1
		h.let_go=.138
		pulse(h,.092,.024)
		return true
	a.springs.local_motion.apply_input(h.i,u.pin,u.pin_side,at,shift,u.velocity,.0,Vector3.ZERO,true)
	if u.pin_time<.691:g.sense.see(g,h.point,.41,.241)
	h.aim={"type":"friend","id":u.mode,"surface":u.pin,"obj":g,"at":at,"dist":.0,"side":u.pin_side,"text":g.nickname}
	if shift.length()>.105 and h.rub<=.0 and u.velocity.length()>.071:
		pulse(h,.11,.019)
		h.rub=.169
	return true
func _local_contact(h,hit,dt):
	var u=h.intent
	var g=hit.obj
	var a=g.actor
	var upper=hit.id=="head"
	var head=hit.id in ["head","cheek","ear","hair"]
	if hit.id=="hair":
		var q=(hit.ref.affine_inverse()*hit.at)/a.shell_radius
		upper=q.y>(.327 if q.z>.317 else .144) and q.length()<1.245
	var entering=u.arrived(g.uid,hit.id,hit.surface,hit.at,hit.ref,hit.normal,hit.depth,upper)
	var first=g.sense.begin(g,hit.at,h.i,u.weight)
	h.who=g.uid
	h.zone=hit.id
	h.last_touch=elapsed
	var high=hit.id=="hand" and (g.reaction=="highfive" and g.response_time>.173 or a.now=="HighFive")
	if u.impact_begin(g.uid) and attacks and not high:
		var core=a.skull_global().origin if head else g.position+Vector3.UP*(.326*g.height)
		var radial=(core-h.point).normalized()
		var inward=radial
		if hit.surface in ["torso","crown","face","apron","skirt","fringe","temple","side","lace"]:
			inward=(radial-hit.normal*.437).normalized()
		var power=u.strike_power(inward,h.t.basis,1. if h.i else -1.,hit.id)
		if power>.0:
			var direction=u.velocity.lerp(u.step/dt,.434).normalized()
			if _impact(h,g,hit.at,direction,power,"palm" if u.slap else "fist"):return
	if g.phase=="put" or u.spent==g.uid:return
	_bend_part(h,g,hit)
	if entering:
		if u.ready>.042 and not g.hold and not u.fist:
			pulse(h,.037+.062*u.weight,.024)
			if first and u.velocity.length()>.103:
				a.springs.contact(hit.id,g.basis.inverse()*u.velocity.limit_length(1.48),hit.side,.083+.156*u.weight)
	elif u.age>.122 and u.velocity.length()>.112 and not u.fist and h.rub<=.0:
		h.rub=.123
		a.springs.contact(hit.id,g.basis.inverse()*u.motion,hit.side,.052*u.weight)
	if u.grip or u.trigger or g.hold:return
	var pet=u.stroke(a.ratio)
	if upper and u.rubbing and g.sense.can_welcome(g):
		g.sense.follow_stroke(g,hit.at,u.motion,hit.side,u.depth,u.longest,u.duration,h.i)
		if u.haptic_arc>.037 and u.pause<.022 and h.pulse<=.0:
			pulse(h,.034+.035*clampf(u.motion.length()*2.6,.0,1.),.016)
			u.haptic_arc=.0
	else:g.sense.notice(g,hit.id,hit.surface,hit.at,u.motion,hit.side,u.weight,u.age,u.depth)
	if pet and g.sense.pet(g,u.motion,hit.side):
		u.fired=true
		focus(g)
		foley.sound("brush",hit.at,-8.2,1.062,.46)
		event.emit(g,"touch_head")
		h.pulse=.0
		pulse(h,.104,.033)
	elif hit.id=="hand" and not u.fired and not g.sense.social and g.sense.can_welcome(g):
		if high and u.velocity.length()>.217 and u.step.dot(hit.normal)<-.0014:
			u.fired=true
			g.sense.social=true
			g.touch("hand",u.velocity,hit.side,.485,true)
			focus(g)
			event.emit(g,"highfive")
			pulse(h,.316,.051)
		elif not high and u.age>.38 and u.velocity.length()<.21 and u.distance<.098 and g.total_sec-g.sense.last_response>1.2 and g.phase=="free":
			u.fired=true
			g.sense.social=true
			g.sense.last_response=g.total_sec
			g.respond("highfive",1.574,"Smile",.36)
			pulse(h,.084,.04)
func _stroke(h,hit,tap=false):
	# Mouse click is an explicit desktop action. Holding it never auto-repeats.
	if h.vr or not tap or hit.get("type")!="friend" or not is_instance_valid(hit.obj):return
	var g=hit.obj
	focus(g)
	var v=.29*g.basis.x-Vector3.UP*.103
	g.sense.begin(g,hit.at,h.i,.43)
	if hit.id in ["hair","head"] and not g.hold:
		if g.sense.pet(g,v,hit.side):
			foley.sound("brush",hit.at,-7.4,1.074,.41)
			event.emit(g,"touch_head")
	else:
		if g.sense.social:return
		g.sense.social=true
		if hit.id in ["hand","tail","ear"]:g.touch(hit.id,v,hit.side,.334,true)
		else:
			g.actor.springs.contact(hit.id,g.basis.inverse()*v,hit.side,.38)
			g.sense.see(g,hit.at,.52,.56)
			if g.phase=="free" and g.sense.can_welcome(g):g.respond("nod",.91)
func begin(h):
	if h.vr and h.ui_guard and not has_hold(h):return false
	if has_hold(h):
		release(h,false)
		return true
	var hit=h.aim
	if h.vr:
		if h.intent.trigger:return false
		# A tracked hand never selects a remote guest or pulls an object from a ray.
		if hit.get("type")!="friend" or hit.get("dist",1.)>.001 or h.point.distance_to(hit.get("at",Vector3.INF))>.177:
			hit=_nearest_item(h)
	if hit.is_empty():return false
	if hit.type=="friend" and is_instance_valid(hit.obj):
		var g=hit.obj
		if h.vr:
			g.actor.surfaces.prepare(g.actor)
			var soft=hit.get("surface","")
			var able=g.actor.surfaces.support(h.point)
			var covered=soft=="curl" and g.actor.surfaces.at_waist(h.point)
			if not able or (not covered and soft in ["fluke","tail","crest","ribbon","fin","strand","back","fringe","temple","lace","curl"] and not g.hold):
				return _pin(h,g,hit)
			if g.phase=="put" or g.sense.hit_age<1.13:return false
		if g.hold:
			var partner=hands[1-h.i]
			if not h.vr or not partner.active or partner.friend!=g:return false
			var span=h.point.distance_to(partner.point)/g.height
			if span<.129 or span>.741:return false
			h.friend=g
			h.hand_side=1. if h.i else -1.
			h.reach=.019
			partner.reach=h.reach
			h.rebase=false
			partner.rebase=false
			g.support_offset=g.grip_goal-(_target(h)+_target(partner))*.5
			g.supported=true
			g.support_roll=.0
			g.support_yaw=.0
			g.comfort=.0
			pulse(h,.255,.064)
			pulse(partner,.132,.046)
			if g.sense.wary<=.0:g.sense.see(g,h.point,.41,.342)
			return true
		h.rebase=false
		focus(g)
		h.friend=g
		h.reach=clampf(hit.dist,.18,.57) if h.vr else clampf(.68+.46*g.height,.86,1.385)
		h.offset=Vector3(0.,-.534*g.height,.0)
		if h.vr and hit.dist<=.19:
			h.reach=.0
			h.initial_lift=h.point.y
			h.settled=.0
			var local=g.basis.x.dot(h.point-g.position)
			h.hand_side=signf(local) if absf(local)>.096*g.height else (1. if h.i else -1.)
			h.offset=(g.global_position-h.point).limit_length(1.12*g.height)
		g.grab(_target(h)+h.offset)
		foley.sound("sweep",g.actor.face_center(),-8.46,1.03,.59)
		event.emit(g,"hug")
	elif hit.type=="item" and toys.grab(hit.obj,h.i):
		h.item=hit.obj
		h.reach=(.117 if hit.dist<.23 else .354) if h.vr else .892
		h.rotate=h.t.basis.inverse()*Basis(Vector3.UP,h.t.basis.get_euler().y)
		if hit.id in ["book","star"]:h.rotate*=Basis(Vector3.RIGHT,.58)
		if hit.id=="ship":h.rotate*=Basis(Vector3.UP,PI)
		if h.vr:h.rotate=Grip.rotation(h)
	else:return false
	pulse(h,.33,.064)
	return true
func _target(h):
	if h.vr and h.item!=null:return Grip.contact(h)
	var at=h.point if h.vr else h.origin
	return at+h.dir*h.reach+(Vector3.ZERO if h.vr else h.t.basis*Vector3(.0 if h.friend else .193,-.217,0.))
func extend(h,amount):
	if h.vr and is_instance_valid(h.friend):return
	h.reach=clampf(h.reach+amount,.045 if h.vr else .446,1.98)
	if is_instance_valid(h.friend) and h.friend.supported:hands[1-h.i].reach=h.reach
func _pull(h,dt):
	var to=_target(h)
	if not nav.visible_ray(family.eye,to,.131):
		to=family.eye.move_toward(to,.495)
	if is_instance_valid(h.friend):
		var g=h.friend
		if h.vr and g.supported:
			var other=hands[1-h.i]
			if other.friend==g and h.point.distance_to(other.point)>.817*g.height+.116:
				var far=h if h.point.distance_to(g.position)>other.point.distance_to(g.position) else other
				release(far,false)
				if h==far:return
		h.load_beat-=dt
		if h.vr and h.load_beat<=.0 and g.position.y>.093 and g.load_surge>.187:
			pulse(h,(.04+.183*g.load_surge)*g.hold_weight*(.69 if g.supported else 1.),.047)
			h.load_beat=.119+.051*float(g.supported)
		var normal=Vector3.DOWN*(.534*g.height)
		if h.vr:
			# Change support from the exact first contact to the side of the rib
			# cage only as the player lifts. The wrists retain their tracked pose.
			h.settled=maxf(h.settled,smoothstep(.031,.227,h.point.y-h.initial_lift))
			var front=Floor.space(Floor.flat(family.eye-g.position).normalized())
			if front.length()<.8:front=g.basis.z
			var side_axis=Vector3.UP.cross(front)
			normal=-(side_axis*h.hand_side*.164+Vector3.UP*.315+front*.105)*g.height
			if not h.rebase and not g.supported:h.offset=h.offset.lerp(normal,1.-exp(-dt*10.1*h.settled))
		var dst=to+h.offset
		var partner=hands[1-h.i]
		if g.supported and partner.friend==g:
			if h.i!=1:return
			var edge=hands[1].point-hands[0].point
			var span=Vector2(edge.x,edge.z).length()
			var face=Floor.yaw(Floor.flat(family.eye-g.position))
			var roll=atan2(edge.y,maxf(.167,span))
			var turn=angle_difference(face,Floor.yaw(Floor.flat(edge.cross(Vector3.UP))))
			var steady=smoothstep(.116,.31,span)*(1.-smoothstep(1.03,1.55,absf(turn)))
			g.support_roll=clampf(roll,-.34,.34)*.721*steady
			g.support_yaw=clampf(turn,-.68,.68)*.7*steady
			var distance=lerpf(.169,.055,smoothstep(.115,.396,span/g.height))
			var cradle=-(Vector3.UP*.315+g.basis.z*distance)*g.height
			g.support_offset=g.support_offset.lerp(cradle,1.-exp(-7.458*dt))
			dst=(to+_target(partner))*.5+g.support_offset
		elif h.rebase:
			h.offset=h.offset.lerp(normal,1.-exp(-4.64*dt))
			if (normal-h.offset).length()<.003:h.rebase=false
			dst=to+h.offset
		var delta=Floor.flat(dst-family.eye)
		var skull_y=dst.y+g.height*.639
		var eye_overlap=1.-smoothstep(.275*g.height,.58*g.height,absf(family.eye.y-skull_y))
		var room=(.291+.081*eye_overlap if h.vr else .31)*g.height+.139
		if delta.length()<room:
			var push=delta.normalized() if delta.length()>.07 else Floor.flat(h.dir).normalized()
			if push.length_squared()<.01:push=-Floor.dir(g.rotation.y)
			dst+=Floor.space(push*(room-delta.length()))
		g.grip_goal=Floor.inside_hold(dst,Floor.outside(Floor.flat(family.eye)),g.height*.273)
		g.grip_goal.y=minf(g.grip_goal.y,3.396-.934*g.height)
	if h.item!=null:
		var view=h.t.basis*h.rotate
		toys.pull(h.item,Transform3D(view,to),dt)
		if h.vr and hands_active:
			var offer=h.item.exchange
			var ready=offer.offered
			h.aim=offer.offer(toys,h.item,h.v,dt)
			if offer.offered and not ready:pulse(h,.162,.042)
			elif offer.obstruction>.048 and h.rub<=.0 and h.v.length()>.067:
				pulse(h,.063,.024)
				h.rub=.216
func release(h,allow_gift=true,throw_force=Vector3.ZERO):
	var item=h.item
	if item!=null:
		var near=family.get_nearest(toys.center(item),item.r+.422) if not h.vr else null
		if h.vr and item.exchange.offered and h.v.length()<.622 and h.grace<=.0:near=item.exchange.approach
		if allow_gift and near and throw_force==Vector3.ZERO and toys.give(item,near):pass
		else:
			var vel=ThrowSpeed.launch(h,item.rb.mass,false,toys.center(item)-h.point) if h.vr and h.grace<=.0 and allow_gift else Vector3.ZERO
			toys.drop(item,vel+throw_force,h.spin)
		h.item=null
	if is_instance_valid(h.friend):
		var g=h.friend
		var partner=hands[1-h.i]
		if g.supported and partner.friend==g:
			# If the second grip opens a few frames later, release the pair at
			# its centre velocity. Never kick an object on loss or on a handoff.
			partner.help_velocity=ThrowSpeed.launch(h,g.hold_weight,true) if h.vr and allow_gift and h.active and h.grace<=.0 else Vector3.ZERO
			partner.help_time=elapsed if partner.help_velocity!=Vector3.ZERO else -5.
			partner.help_lever=h.point-partner.point
			partner.offset=g.grip_goal-_target(partner)
			partner.settled=1.
			partner.rebase=true
			g.supported=false
			g.support_roll=.0
			g.support_yaw=.0
			pulse(partner,.139,.036)
		else:
			var spot=nav.free_spot(Floor.flat(g.position),family.others(g)+[Floor.flat(family.eye)],.524*sqrt(g.height))
			var safe=not allow_gift or not h.active or not hands_active
			var launch=Vector3.ZERO
			var turn=.0
			if h.vr and not safe and h.grace<=.0:
				var weight=g.hold_weight
				var intent=ThrowSpeed.launch(h,weight,true)
				var paired=(1.-smoothstep(.029,.088,elapsed-h.help_time)) if elapsed>=h.help_time else .0
				if paired>.0 and intent.length()>.12:
					var pair=h.help_velocity
					var concord=pair.normalized().dot(intent.normalized())
					var lever=h.help_lever
					turn=clampf(lever.cross(pair-intent).y/maxf(.048,lever.length_squared()),-2.7,2.7)*paired
					intent=intent.lerp(pair,.5*paired*smoothstep(-.672,.232,concord))
				if intent.length()>.373:
					launch=intent*.915+g.held_velocity*.085
				if launch.length()<.363:launch=Vector3.ZERO
			if not safe:launch+=throw_force
			g.release(spot,launch,safe,h.i if h.vr else -1)
			if not safe and g.flight.stage=="flight":
				g.flight.angular=clampf(g.flight.angular+turn*.712+h.spin.y*.106,-3.316,3.316)
			if launch.length()>1.744:foley.sound("sweep",g.position,-2.66,1.101)
	h.friend=null
	h.help_time=-5.
	h.let_go=.39
	h.pressed=false
	h.aim={}
	pulse(h,.142,.034)
func transfer(from:Vector3,to:Vector3,delta:Basis):
	stop_retrieval()
	# Move a two-handed hold exactly once, preserving the relative lift and yaw.
	var shifted=[]
	var deck=Floor.outside(Floor.flat(to))
	for hand in hands:
		hand.intent.reset()
		hand.v=Vector3.ZERO
		hand.history.clear()
		hand.grace=.19
		hand.release_speed=Vector3.ZERO
		if is_instance_valid(hand.friend):
			hand.offset=delta*hand.offset
		if is_instance_valid(hand.friend) and hand.friend not in shifted:
			var g=hand.friend
			shifted.append(g)
			g.support_offset=delta*g.support_offset
			g.position=Floor.inside_hold(to+delta*(g.position-from),deck,g.height*.273)
			g.location=Floor.flat(g.position)
			g.grip_goal=Floor.inside_hold(to+delta*(g.grip_goal-from),deck,g.height*.273)
			g.held_velocity=Vector3.ZERO
			g.prev_draw_position=g.position
			g.rotation.y=Floor.yaw(Floor.flat(to-g.position))
			g.target_angle=g.rotation.y
			g.actor.springs.reset_motion()
			g.actor.balance.reset()
		if hand.item!=null:
			var item=hand.item
			var target=Floor.inside_hold(to+delta*(toys.center(item)-from),deck,item.r)
			item.rb.global_basis=delta*item.rb.global_basis
			item.rb.global_position=target-item.rb.global_basis*item.ctr
			item.prev=item.rb.global_position
func stop_retrieval():
	rim.clear()
	for h in hands:h.magnet.cancel(self,"menu")
func secure_menu():
	stop_retrieval()
	hands_active=false
	for h in hands:
		h.intent.reset()
		h.grip_window=.0
		h.pressed=false
		h.aim={}
		h.ui_guard=not has_hold(h)
		h.history.clear()
		h.release_speed=Vector3.ZERO
		if h.item:h.item.exchange.clear()
func release_all():
	stop_retrieval()
	for h in hands:
		h.intent.reset()
		h.grip_window=.0
		release(h,false)
func interact_site(site):
	match site.action:
		"menu","album","house","diary":page.emit(site.action)
		"terrace":
			foley.click("sweep",.86)
			terrace.emit()
		"whale":
			if home.ocean.ring_bell():
				foley.sound("bell",site.point,.0,1.,.615)
				notice.emit("往灯塔左边看，水面有动静！")
		"lamp":
			home.lights=not home.lights
			foley.click("drop")
			notice.emit("暖灯已点亮" if home.lights else "暖灯已熄灭")
		_:
			var g=family.current()
			if g==null:return
			if site.id=="tank":toys.feed(g,true)
			if site.id=="plant":toys.water(site.point+Vector3(.14,.26,.0),site.point,g,true)
			if g.hold:return
			if family.command(g,site.action,true,site.preferred):
				var label=g.TASK_CN.get(site.action,site.title)
				notice.emit(g.nickname+"准备去"+label)
				event.emit(g,"ask_"+site.action)
				g.say({"sleep":"好呀，晚安。","eat":"那我去拿餐具。","dance":"跟我一起跳吧。","read":"让我去选一本。","fish":"来看看它们！","sit":"留个位置给你。","garden":"我去帮忙！"}.get(site.action,"好呀，我来啦。"),2.18)
func press(h):
	if h.vr and h.item==null:
		# Triggers only operate nearby furnishings or an item that is already in hand.
		if not is_instance_valid(h.friend) and h.aim.get("type")=="site" and h.aim.get("dist",1.)<.01:
			interact_site(h.aim.obj)
			pulse(h,.184,.04)
		return
	h.pressed=true
	if h.item!=null:
		if h.vr and h.item.exchange.offered:
			h.pressed=false
			return
		var result=toys.use(h.item,_target(h),h.dir,h.aim)
		if result=="released":h.item=null;h.let_go=.226
		pulse(h,.19,.046)
		return
	if is_instance_valid(h.friend):
		var g=h.friend
		_stroke(h,{"type":"friend","obj":g,"id":"head","at":g.actor.crown(),"side":1.},true)
		return
	var hit=h.aim
	match hit.get("type",""):
		"friend":_stroke(h,hit,true)
		"item":begin(h)
		"site":interact_site(hit.obj);pulse(h)
		_:
			for f in fx.flying:
				if f.k=="soap" and _sphere(h.origin,h.dir,f.m.position,f.s+.038)<range_m:
					fx.pop_near(f.m.position);pulse(h,.137,.04);return
			var g=family.get_nearest(family.eye,1.42)
			if g and not g.sleeping_now():
				focus(g)
				g.respond("hello",2.25,"Smile",.77)
			else:notice.emit("对准小伙伴或物件再试试")
func set_ray(h,t:Transform3D,origin:Vector3,dir:Vector3,dt:float,tracked:bool,live=true,pads=PackedVector3Array()):
	var v=Vector3.ZERO
	var angular=Vector3.ZERO
	var palm=t.origin-t.basis.z*.056
	h.pads=pads
	h.grace=maxf(.0,h.grace-dt)
	h.grip_window=maxf(.0,h.grip_window-dt)
	if h.active and dt>.0001:
		v=(palm-h.point)/dt
		if v.length_squared()>127.69 or (palm-h.point).length()>.454:
			v=Vector3.ZERO
			h.v=Vector3.ZERO
			h.history.clear()
			h.grace=.136
		v=v.limit_length(7.85)
		var q=(t.basis*h.t.basis.inverse()).orthonormalized().get_rotation_quaternion()
		if q.w<0.:q=-q
		if absf(q.w)<.99999:angular=q.get_axis()*q.get_angle()/dt
	var phys=h.intent.frame.affine_inverse()*palm
	var real_axis=h.intent.frame.basis.inverse()*t.basis
	if tracked and h.active and live and h.has("last_track") and dt<.082 and dt>.00025:
		if h.has("real_axis"):
			var q=(real_axis*h.real_axis.inverse()).orthonormalized().get_rotation_quaternion()
			if q.w<.0:q=-q
			angular=h.intent.frame.basis*q.get_axis()*q.get_angle()/dt if absf(q.w)<.99999 else Vector3.ZERO
		var local=(phys-h.last_track)/dt
		if local.length_squared()<76.4 and (phys-h.last_track).length()<.246:_speed(h,h.intent.frame.basis*local,dt)
		else:
			h.release_speed=Vector3.ZERO
			h.history.clear()
			h.grace=maxf(h.grace,.094)
	else:
		h.release_speed=Vector3.ZERO
		h.history.clear()
	if tracked:
		h.real_axis=real_axis
		if not live or not h.active or h.grace>.0:
			h.spin=Vector3.ZERO
			angular=Vector3.ZERO
	h.last_track=phys
	h.active=live
	h.vr=tracked
	h.point=palm
	h.origin=origin
	h.dir=dir.normalized()
	h.t=t
	h.v=h.v.lerp(v,1.-exp(-dt*22.51))
	h.spin=h.spin.lerp(angular.limit_length(18.),1.-exp(-dt*17.))
	h.pulse-=dt
	h.rub-=dt
	h.phase+=dt
	h.let_go-=dt
	if tracked:h.intent.update(palm,dt,live and hands_active and not has_hold(h) and h.let_go<=.0 and h.grace<=.0)
	if not live or not hands_active:
		h.aim={}
		if live and tracked and has_hold(h):
			h.release_speed=Vector3.ZERO
			h.history.clear()
			h.grace=.104
			_pull(h,dt)
		return
	h.aim={} if tracked else trace(origin,h.dir,range_m,h.friend,h.item==null)
	if tracked and h.magnet.flying!=null:
		h.intent.reset()
		return
	if tracked and not has_hold(h):
		var to_bell=palm-nav.sites.view[0]
		if to_bell.length_squared()>.119:h.bell_touch=false
		if not h.bell_touch and Vector3(to_bell.x,to_bell.y*.625,to_bell.z).length()<.196 and h.v.length()>.095 and Floor.outside(Floor.flat(family.eye)):
			h.bell_touch=true
			interact_site({"action":"whale","point":nav.sites.view[0]})
			pulse(h,.33,.06)
		if _pin_tick(h,dt):return
		var direct=near_touch(h)
		if h.ui_guard:
			if not direct.is_empty() or h.intent.grip or h.intent.trigger:
				h.grip_window=.0
				h.intent.reset()
				return
			h.ui_guard=false
		if not direct.is_empty():
			h.aim=direct
			_local_contact(h,direct,dt)
		else:
			h.intent.missed()
			if attacks and not holding() and h.intent.charge_tick():
				pulse(h,.142,.043)
		if direct.is_empty() and not h.pressed and not h.intent.fist:
			var near=_nearest_item(h)
			h.aim=near if not near.is_empty() else _near_fixture(h)
	if has_hold(h):_pull(h,dt)
	elif not tracked and h.pressed and h.aim.get("type")=="friend":_stroke(h,h.aim)
func _parry(g,d):
	d.burst=false
	if not attacks or not touch_enabled or not hands_active or g.hold or g.phase=="put":return
	var b=g.actor.balance
	var tag=".L" if d.local_side*b.limb>.0 else ".R"
	if not b.bones.has("Hand"+tag):return
	var hand=b.rig.global_transform*b.rig.get_bone_global_pose(b.bones["Hand"+tag][0]).origin
	var away=-d.incoming
	var marked=hand
	var near=.238*sqrt(g.height)
	var candidate=null
	for h in hands:
		if not h.vr or not h.active or has_hold(h) or h.magnet.flying!=null:continue
		var dist=h.point.distance_to(hand)
		for at in h.pads:dist=minf(dist,at.distance_to(hand))
		if dist>=near:continue
		candidate=h
		marked=h.point
		near=dist
	if candidate!=null:
		candidate.rebound=(away*.57+(marked-hand).normalized()*.43).limit_length(1.)*.023
		pulse(candidate,.291,.058)
		foley.sound("step",hand,-4.62,1.323,.129)
	else:foley.sound("brush",hand,-7.81,1.143,.257)
func tick(dt):
	elapsed+=dt
	for g in family.guests:
		if g.sense.defense.burst:_parry(g,g.sense.defense)
	pop_cooldown-=dt
	for h in hands:
		h.rebound*=exp(-dt*17.87)
		if h.friend!=null and not is_instance_valid(h.friend):h.friend=null
		if h.aim.get("type")=="friend" and not is_instance_valid(h.aim.obj):h.aim={}

