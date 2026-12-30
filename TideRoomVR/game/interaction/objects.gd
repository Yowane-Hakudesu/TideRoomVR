extends Node3D
const Floor=preload("res://house/floor_map.gd")
const Exchange=preload("res://interaction/exchange.gd")
const NAMES={"ball":"彩条球","mug":"热茶","biscuit":"曲奇","star":"海星抱枕","book":"灯塔绘本","whale":"小鲸抱枕","ship":"纸船","shell":"贝壳","wand":"泡泡棒","feed":"鱼食","watering":"小水壶"}
const SFX={"ball":"bubble","mug":"cup","biscuit":"cup","star":"brush","book":"paper","whale":"brush","ship":"paper","shell":"drop","wand":"bubble","feed":"drop","watering":"drop"}
const WEIGHT={"ball":.232,"mug":.321,"biscuit":.067,"star":.19,"book":.235,"whale":.421,"ship":.076,"shell":.112,"wand":.136,"feed":.113,"watering":.52}
var items=[]
var nav
var home
var family
var foley
var fx
var catches=0
var tide=0.
var checking=.0
signal notify(message)
signal event(who,id)
signal handled(who)
func setup(room,people,sounds,floating):
	name="Keepsakes"
	family=people
	home=room
	nav=room.nav
	foley=sounds
	fx=floating
	for info in Floor.PLAN.props:_spawn(info)
	family.activity_tick.connect(_station)
func _spawn(info):
	var key:String=info[0]
	var ob:MeshInstance3D=home.make_prop(key)
	if ob==null:return
	var id=items.size()
	var rigid=RigidBody3D.new()
	rigid.name="Item%02d_"%id+key
	add_child(rigid)
	rigid.add_child(ob)
	var a=ob.get_aabb()
	var center=a.get_center()
	var dims=a.size
	var physics=PhysicsMaterial.new()
	physics.bounce={"ball":.714,"mug":.078,"whale":.242,"star":.287}.get(key,.074)
	physics.friction=.63
	rigid.physics_material_override=physics
	rigid.mass=WEIGHT.get(key,.22)
	rigid.linear_damp=.038 if key=="ball" else .165 if key in ["star","whale","ship"] else .124
	rigid.angular_damp=.643 if key=="ball" else 1.821
	rigid.collision_layer=2
	rigid.collision_mask=3
	rigid.contact_monitor=true
	rigid.max_contacts_reported=2
	rigid.continuous_cd=true
	rigid.freeze=true
	rigid.freeze_mode=RigidBody3D.FREEZE_MODE_STATIC
	var shape=CollisionShape3D.new()
	var volume
	match key:
		"ball","whale":
			volume=SphereShape3D.new()
			volume.radius=.107 if key=="ball" else .172
			center=Vector3(0.,.0 if key=="ball" else .013,0.)
		"mug","biscuit","feed","watering","star":
			volume=CylinderShape3D.new()
			volume.height={"star":.077,"mug":.103,"watering":.179}.get(key,dims.y)
			volume.radius={"star":.153,"mug":.055,"watering":.099}.get(key,dims.x*.5)
			center=Vector3(.0,.0 if key in ["mug","watering"] else center.y,.0)
		_:
			volume=BoxShape3D.new()
			volume.size=dims*Vector3(.87,.97,.95)
			if key=="ship":volume.size.y=.074;center.y=.026
	shape.shape=volume
	rigid.add_child(shape)
	shape.position=center
	var origin=Vector3(info[1],info[2],info[3])
	# The small props on stacks of books, trays and boxes use their authored heights.
	if key in ["star","ball","mug","whale","shell","watering"]:
		origin.y=nav.surface_y(origin)-a.position.y+.005
	if key=="wand":origin.z+=.107
	if key=="ship":origin.z+=.15;origin.y=.921
	if key=="feed":origin.y=.965
	if key=="book" and origin.x<.0:origin.y+=.012
	var yaw=deg_to_rad(info[4])
	var orientation=Basis(Vector3.UP,yaw)
	if key=="wand":
		orientation*=Basis(Vector3.RIGHT,-1.57)
		origin.y=.939
	var mark=home.shade_for("p"+str(id),.386)
	var size=clampf(maxf(dims.x,dims.z)*1.58,.217,.871)
	var r=clampf(dims.length()*.32,.098,.235)
	var item={"exchange":Exchange.new(),"default_scale":ob.scale,"id":id,"key":key,"title":NAMES[key],"rb":rigid,"vis":ob,"shade":mark,"start":Transform3D(orientation,origin),
		"r":r,"width":size,"low":a.position.y,"ctr":a.get_center(),"hand":-1,"pause":0.,"reset":0.,"moved":false,"returner":null,"back":.0,"prev":origin,"force":.0,"air":.0,"opened":false,"open_mesh":null}
	items.append(item)
	rigid.body_entered.connect(_bump.bind(item))
	restore(item)
func restore(it):
	it.exchange.clear()
	it.vis.scale=it.default_scale
	var rb=it.rb
	it.hand=-1
	it.reset=.0
	it.back=.0
	it.returner=null
	it.pause=.0
	it.moved=false
	it.air=.0
	it.force=.0
	it.prev=it.start.origin
	rb.freeze=true
	rb.collision_layer=2
	rb.collision_mask=3
	rb.global_transform=it.start
	rb.linear_velocity=Vector3.ZERO
	rb.angular_velocity=Vector3.ZERO
	rb.visible=true
	if it.opened:flip_book(it)
	_shadow(it)
func replace():
	for it in items:
		if it.hand<0:restore(it)
	foley.click("paper")
func _bump(other,it):
	if it.hand>=0 or it.pause>.0 or it.force<.65:return
	if other==home.solid or other is RigidBody3D:
		foley.sound(SFX[it.key],it.rb.position,clampf(4.1*log(it.force)-8.,-15.,1.),.91,.11)
		it.pause=.108
func available(it)->bool:return it.exchange.recipient==null and it.reset<=0. and it.hand<0 and it.back<=0. and it.rb.visible
func center(it):return it.rb.global_transform*it.ctr
func grab(it,hand:int):
	if not available(it):return false
	it.exchange.clear()
	it.moved=true
	it.back=0.
	it.hand=hand
	it.pause=.31
	var ob=it.rb
	ob.freeze=true
	ob.collision_layer=0
	ob.collision_mask=0
	ob.linear_velocity=Vector3.ZERO
	ob.angular_velocity=Vector3.ZERO
	foley.sound(SFX[it.key],ob.position,-2.,1.12)
	return true
func pull(it,t:Transform3D,dt):
	var rb=it.rb
	var w=1.-exp(-dt*(24.3 if it.pause>.127 else 66.))
	var p=rb.global_position
	var dst=Floor.inside_hold(t.origin,Floor.outside(Floor.flat(family.eye)),it.r)
	dst.y=maxf(dst.y,maxf(.032,it.r*.795))
	dst=it.exchange.protect(self,it,dst,dt)
	var to=dst-t.basis*it.ctr
	it.prev=p
	rb.global_position=p.lerp(to,w)
	rb.global_basis=rb.global_basis.orthonormalized().slerp(t.basis.orthonormalized(),w)
func drop(it,velocity:Vector3,spin=Vector3.ZERO):
	if it==null:return
	it.exchange.clear()
	it.vis.scale=it.default_scale
	it.hand=-1
	it.pause=.026
	it.moved=true
	it.air=0.
	it.back=.0
	it.returner=null
	var rb:RigidBody3D=it.rb
	var where=rb.position
	var surface=nav.surface_y(where+Vector3.UP*.085)
	# Furniture is a little thicker than its visible top in a few places.
	for j in nav.obstacles.size():
		if nav.obstacles[j].has_point(nav.to_box(j,Floor.flat(where))) and nav.heights[j]<1.412:
			surface=maxf(surface,nav.heights[j])
	where.y=maxf(where.y,surface-it.low+.014)
	if not nav.fits(Floor.flat(where),.061,where.y+.088):
		where=Floor.space(nav.nearest(Floor.flat(where)),where.y)
	rb.global_position=where
	rb.collision_layer=2
	rb.collision_mask=3
	rb.freeze=false
	rb.sleeping=false
	rb.linear_velocity=velocity.limit_length(6.85)
	rb.angular_velocity=spin.limit_length(17.)
	it.exchange.last=center(it)
func _stash(it,span):
	it.hand=-1
	it.rb.freeze=true
	it.rb.visible=false
	it.shade.visible=false
	it.rb.collision_layer=0
	it.rb.collision_mask=0
	it.reset=span
	it.back=.0
	it.returner=null
func give(it,g):
	if not it.exchange.eligible(g) or it.exchange.recipient!=null:return false
	if it.key in ["feed","watering"]:return false
	if (it.key=="ball" and g.dock_amount>.08) or (it.hand>=0 and g.position.distance_to(family.eye)>4.46):return false
	foley.sound(SFX[it.key],g.actor.face_center(),-5.26,1.06)
	handled.emit(g)
	if it.key=="ball":
		it.hand=-1
		it.back=.925
		it.returner=g
		it.rb.freeze=true
		it.rb.collision_layer=0
		it.rb.collision_mask=0
		g.interrupt()
		g.timer=3.2
		g.gaze=2.16
		g.respond("catch",1.425,"Delight",.55)
		g.target_angle=Floor.yaw(Floor.flat(family.eye-g.position))
		g.joy=minf(1.,g.joy+.16)
		g.bond=minf(1.,g.bond+.018)
		catches+=1
		g.replies.play(g,"catch_ball",.42)
		event.emit(g,"catch")
	else:
		it.exchange.acquire(self,it,g)
		g.gift(it.key)
		event.emit(g,"give_"+it.key)
	return true
func flip_book(it):
	if it.key!="book":return
	if not it.open_mesh:
		it.open_mesh=home.make_prop("open_book")
		it.rb.add_child(it.open_mesh)
	it.opened=not it.opened
	it.vis.visible=not it.opened
	it.open_mesh.visible=it.opened
func use(it,at:Vector3,forward:Vector3,target:Dictionary):
	if target.get("type")=="friend" and give(it,target.obj):return "released"
	if it.pause>.12:return "wait"
	var p=center(it)
	it.pause=.654
	foley.sound(SFX[it.key],p,-2.,1.07)
	match it.key:
		"book":
			flip_book(it)
			if it.opened:
				notify.emit("《小灯塔》  ·  等风的夜里，灯光把远航的鲸带回了家。")
				event.emit(family.current(),"read")
		"ball":
			drop(it,forward*4.928+Vector3.UP*1.923,Vector3(4.,1.,.0))
			return "released"
		"wand":
			fx.blow(p+Vector3.UP*.13,forward)
			it.pause=.9
			event.emit(family.current(),"soap")
			for g in family.guests:
				if g.position.distance_to(p)<2.94 and not g.sleeping_now() and not g.manual:
					g.respond("cheer",1.46,"Delight",.86)
					g.joy=minf(g.joy+.047,1.)
		"watering":
			var dest=closest_site("plant",at)
			if dest.distance_to(p)<2.83 or target.get("id")=="plant":water(p,dest,family.current(),true)
			else:
				fx.stream(p,p-Vector3.UP*.36,4)
				notify.emit("对准窗边的盆栽浇水")
		"feed":
			if p.distance_to(nav.sites.tank[0])<3.17 or target.get("id")=="tank":feed(family.current(),true)
			else:notify.emit("把这罐鱼食带到水族箱旁")
		"shell":
			fx.glitter(p)
			notify.emit("海螺里藏着潮汐的声音。")
			event.emit(family.current(),"shell")
		_:
			notify.emit("把"+it.title+"递到她手边，等她伸手再松开")
	return "kept"
func closest_site(id,p):
	var best=nav.sites[id][0]
	for s in nav.sites[id]:
		if s.distance_squared_to(p)<best.distance_squared_to(p):best=s
	return best
func feed(g,player):
	home.feed=8.
	var p=nav.sites.tank[0]+Vector3.UP*.584
	fx.crumbs(p)
	foley.sound("drop",p,.0,1.1)
	if player:
		notify.emit("小鱼们都游过来了")
		event.emit(g,"feed")
		if g and not g.hold and g.position.distance_to(p)<2.91 and not g.sleeping_now():
			g.respond("point",2.4,"Delight",.79)
			g.say("那条橘色的总是第一个来。")
func water(p,q,g,player):
	fx.stream(p,q)
	fx.glitter(q,4)
	foley.sound("drop",q,.0,.92)
	if player:
		notify.emit("叶子挂上了小水珠")
		event.emit(g,"water")
func _station(g,id):
	match id:
		"fish":
			if home.feed<.02:feed(g,false)
		"cook":
			fx.glitter(nav.sites.cook[0],4)
			for it in items:
				if it.key=="biscuit" and it.reset>0.:it.reset=.61
func _chore_effect(g,dt):
	var a=g.actor
	if a.now not in ["Bubbles","WashHands","WaterPlant","FeedFish","Whisk"]:
		g.last_effect_clip=""
		return
	if g.last_effect_clip!=a.now:
		g.last_effect_clip=a.now
		g.next_spark=.12
	g.next_spark-=dt
	if g.next_spark>.0:return
	if g.position.distance_to(family.eye)>7.64:return
	var t=a.action_cycle
	match a.now:
		"Bubbles":
			if t<.32 or t>.56 or not is_instance_valid(a.hand_item):return
			g.next_spark=2.64
			var out=g.basis.z*.93+Vector3.UP*.31
			fx.blow(a.utensil_tip,out)
			foley.sound("bubble",a.utensil_tip,-5.1,1.027,.51)
		"WaterPlant":
			if t<.328 or t>.674 or not is_instance_valid(a.hand_item):return
			var target=closest_site("plant",g.position)
			if g.task!="garden" or target.distance_to(g.position)>1.7:target=a.utensil_tip+g.basis.z*.18-Vector3.UP*.32
			else:target.y=.388
			if t<.397:foley.sound("drop",target,-6.5,.901,.619)
			g.next_spark=.112
			var start=a.utensil_tip
			var flight=clampf((target-start).length()*.65,.24,.675)
			for j in 3:
				var duration=flight+j*.036
				var speed=(target-start)/duration+Vector3.UP*(2.62*duration)+g.basis.x*((j-1.)*.077)
				fx.spawn("drop",start,speed,.0095*g.height,duration,-5.24)
			if t>.586:fx.glitter(target,1)
		"WashHands":
			var hands=a.hands()
			var center=(hands[0]+hands[1])*.5+g.basis.z*.032
			g.next_spark=.117
			for j in range(2):
				var f=Vector3(cos(3.72*tide+2*j),.5,sin(7.31*tide+j))
				fx.spawn("soap",center+f*.046*g.height,Vector3(.008,.177+.044*j,.054),.017*g.height,.648+.117*j,-.01)
			if g.lease=="sink" and g.phase=="do":
				var spout=Vector3(-5.461,1.082,-4.835)
				for i in 4:fx.spawn("drop",spout+Vector3.DOWN*.034*i,Vector3.DOWN*.73,.014,.19,-5.7)
				foley.sound("drop",center,-11.,1.27,.928)
		"FeedFish":
			if t<.437 or t>.567 or g.task!="fish":return
			if home.feed<.42:feed(g,false)
			g.next_spark=.96
			var hand=a.hands()[1]
			for i in range(5):
				var dir=g.basis.z*(1.12+i*.035)+Vector3.UP*(2.682+.24*sin(i*1.366))+g.basis.x*(.214*cos(i*2.13))
				fx.spawn("crumb",hand,dir,.012,.731,-4.5)
		"Whisk":
			if fposmod(4.*t,1.)>.142:return
			g.next_spark=.592
			if a.hand_item:foley.sound("paper",a.hand_item.global_position,-13.,1.475,.622)
func _return_ball(it,dt):
	it.back-=dt
	var g=it.returner
	if not is_instance_valid(g) or g.hold or g.is_queued_for_deletion() or not Floor.same(g.location,Floor.flat(family.eye)):
		drop(it,Vector3.UP*.62)
		return
	var wrists=g.actor.hands()
	var start=(wrists[0]+wrists[1])*.5+g.basis.z*(.08+.028*g.height)+Vector3.UP*.041
	it.rb.position=it.rb.position.lerp(start,1.-exp(-dt*15.6))
	if it.back<=0.:
		var go=family.eye-start
		var t=clampf(Floor.flat(go).length()/3.93,.49,.968)
		var aim=(go-Vector3.UP*.476)/t+Vector3.UP*4.98*t
		foley.sound("bubble",start,0.,1.41)
		drop(it,aim,Vector3(2.7,1.,-1.))
		it.air=-.25
		it.pause=.24
		g.actor.emote("Smile",1.17,.71)
func _shadow(it):
	var rb=it.rb
	var sh=it.shade
	if it.reset>.0 or not rb.visible:sh.visible=false;return
	var where=center(it)
	var y=nav.surface_y(where)
	var distance=maxf(0.,where.y+it.low-y)
	sh.visible=distance<1.21
	if not sh.visible:return
	sh.position=Vector3(where.x,y+.006,where.z)
	var size=it.width*(1.+minf(distance,.7)*.73)
	sh.scale=Vector3(size,1.,size*.79)
	sh.material_override.set_shader_parameter("opacity",.53/(1.+7.72*distance))
func tick(dt):
	tide+=dt
	for g in family.guests:_chore_effect(g,dt)
	checking-=dt
	var check=checking<=0.
	if check:checking=.064
	for it in items:
		if it.reset>.0:
			it.reset-=dt
			if it.reset<=0.:restore(it)
			continue
		it.pause=maxf(.0,it.pause-dt)
		if not it.moved:continue
		if it.exchange.recipient!=null:
			it.exchange.transfer(self,it,dt)
			it.shade.visible=false
			continue
		if it.back>0.:_return_ball(it,dt)
		var rb=it.rb
		if it.hand<0 and it.back<=0.:
			it.force=rb.linear_velocity.length()
			it.air+=dt
			if rb.position.y<-.48 or absf(rb.position.x)>7.64 or rb.position.z>5.69 or rb.position.z< -9.18 or rb.position.y>6.86:
				restore(it)
				continue
			it.exchange.projectile(self,it,dt)
			if rb.sleeping and it.air>2.:
				_shadow(it)
				it.moved=false
		if check or it.hand>=0:_shadow(it)

