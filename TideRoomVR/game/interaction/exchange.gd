extends RefCounted
const Floor=preload("res://house/floor_map.gd")
const BIG=["whale","star","ball","book","ship"]
var approach=null
var waiting=.0
var preview=.0
var offered=false
var obstruction=.0
var last_face=-1
var last=Vector3.ZERO
var recipient=null
var pass_age=.0
var from=Transform3D.IDENTITY
var from_scale=Vector3.ONE
var lead=Vector3.ZERO
var wall=.0
var recently=-10.
var pause=.0
var bounced=0
var transfer_time=.37
func clear():
	approach=null
	waiting=.0
	preview=.0
	offered=false
	obstruction=.0
	last_face=-1
	recipient=null
	pass_age=.0
	pause=.0
func eligible(g):
	return is_instance_valid(g) and not g.is_queued_for_deletion() and not g.hold and not g.sleeping_now() and g.phase not in ["put","enter","leave"] and g.sense.wary<=.0
func radius(it):
	return {"star":.143,"whale":.158,"mug":.061,"biscuit":.054,"ball":.107,"book":.097,"ship":.093,"wand":.035}.get(it.key,minf(it.r*.781,.118))
func _cast(a:Vector3,b:Vector3)->float:
	# Hit fraction against a unit sphere in the moving skull's local frame.
	var f=b-a
	var q=f.length_squared()
	var d=a.dot(f)
	var c=a.length_squared()-1.
	if c<=.0:return .0 if d<.0 or b.length_squared()<1. else INF
	if d>=.0 or q<.000001:return INF
	var disc=d*d-c*q
	if disc<.0:return INF
	var t=(-d-sqrt(disc))/q
	return t if t>=.0 and t<=1. else INF
func _block(a,from:Vector3,goal:Vector3,size:float,front:Vector3):
	var head=a.skull_global()
	var basis=head.basis.orthonormalized()
	var inv=basis.transposed()
	var r=a.shell_radius*head.basis.get_scale()+Vector3.ONE*size
	var p=(inv*(from-head.origin))/r
	var q=(inv*(goal-head.origin))/r
	var t=_cast(p,q)
	if t>1.:return goal
	var start=p.lerp(q,t)
	var n=start.normalized() if start.length_squared()>.035 else inv*front
	var to=q-start
	var slide=to.slide(n).limit_length(.56)
	var dst=(n+slide).normalized()*1.003
	return head.origin+basis*(dst*r)
func protect(host,it,dst,dt):
	var eye=host.family.eye
	var from=host.center(it)
	var extent=radius(it)
	var cause=-1
	var stop=dst
	if from.distance_to(dst)>.592:from=eye
	for g in host.family.guests:
		if dst.distance_squared_to(g.position)>(g.height+.57)**2:continue
		if not Floor.same(g.location,Floor.flat(eye)):continue
		var pos=_block(g.actor,from,stop,extent,(eye-g.position).normalized())
		if pos.distance_squared_to(stop)>.000011:
			if last_face!=g.uid and host.tide-recently>.682 and not g.sleeping_now():
				g.sense.see(g,stop,.57,.41)
				if g.phase!="put":g.sense.duck=maxf(g.sense.duck,.276)
				recently=host.tide
			cause=g.uid
		stop=pos
	var view=stop-eye
	var comfort=extent+.144
	if view.length()<comfort and view.length()>.003:stop=eye+view.normalized()*comfort
	obstruction=stop.distance_to(dst)
	last_face=cause
	return stop
func offer(host,it,velocity:Vector3,dt):
	if it.key in ["feed","watering"]:return {}
	var where=host.center(it)
	var focus=null
	var side=0
	var score=INF
	var r=radius(it)
	var slow=velocity.length()<.568
	for g in host.family.guests:
		if not eligible(g) or not Floor.same(g.location,Floor.flat(host.family.eye)):continue
		if g.position.distance_squared_to(where)>(g.height+.44)**2:continue
		var a=g.actor
		var palms=a.hands()
		var mid=(palms[0]+palms[1])*.5
		var z=where-mid
		var reach=g.height
		if z.y<-.201*reach-r*.42 or z.y>.209*reach+r*.23 or z.dot(g.basis.z)<-.081:continue
		if not host.nav.visible_ray(host.family.eye,mid,.123):continue
		var d0=where.distance_to(palms[0])
		var d1=where.distance_to(palms[1])
		var dist=minf(minf(d0,d1),where.distance_to(mid+g.basis.z*.058))
		var proximity=(dist-r)/maxf(.731,reach)
		if proximity>.227 or proximity>score:continue
		focus=g
		score=proximity
		side=1 if d0<d1 else -1
	if focus!=approach or not is_instance_valid(approach):
		waiting=.0
		preview=.0
		approach=focus
		offered=false
	if not focus:return {}
	var s=focus.sense
	s.see(focus,where,.71,.344)
	preview+=dt
	if slow and score<.179:
		waiting+=dt
		s.offer=where
		s.offer_hand=side
		if preview>.099:s.expecting=clampf(waiting*.782+.05,.01,.364)
	else:
		waiting=maxf(.0,waiting-dt*3.15)
	offered=slow and waiting>.278 and score<.173 and (last_face==-1 or obstruction<.036)
	if not offered:return {}
	return {"type":"friend","id":"offer","surface":"gift","obj":focus,"at":where,"dist":.0,"text":"松手递给"+focus.nickname+" · "+it.title}
func acquire(host,it,g):
	recipient=g
	approach=null
	pass_age=.0
	from=it.rb.global_transform
	from_scale=it.vis.scale
	it.rb.freeze=true
	it.rb.collision_layer=0
	it.rb.collision_mask=0
	it.hand=-1
	it.back=.0
	it.returner=null
	it.moved=true
	offered=false
	waiting=.0
	transfer_time=.314 if it.key in BIG else .249
func transfer(host,it,dt):
	if not eligible(recipient):
		abort(host,it)
		return
	pass_age+=dt
	var t=clampf(pass_age/transfer_time,.0,1.)
	var u=smoothstep(.0,1.,t)
	var g=recipient
	var a=g.actor
	var palms=a.hands()
	var dst=(palms[0]+palms[1])*.5+g.basis.z*.068
	var expected={"star":"star","whale":"whale","wand":"wand","book":"open_book","mug":"mug","biscuit":"biscuit"}.get(it.key,"?")
	var attached=a.hand_name==expected and is_instance_valid(a.hand_item)
	var ratio=clampf(g.height*(.481 if it.key in BIG else .737),.285,.86)
	var dest_basis=g.global_basis
	if attached:
		a.hand_item.visible=false
		dst=a.hand_item.global_position
		ratio=a.hand_item.global_basis.get_scale().x
		dest_basis=a.hand_item.global_basis.orthonormalized()
	var d=from.origin.lerp(dst,u)+Vector3.UP*.026*sin(PI*u)
	it.rb.global_position=d
	it.rb.global_basis=from.basis.orthonormalized().slerp(dest_basis.orthonormalized(),u)
	it.vis.scale=from_scale*lerpf(1.,ratio,u)
	if t<1.:return
	if attached:a.hand_item.visible=true
	if not attached and pass_age<.87:return
	recipient=null
	it.vis.scale=from_scale
	host._stash(it,{"mug":13.,"book":23.,"biscuit":16.}.get(it.key,7.))
func abort(host,it):
	recipient=null
	it.vis.scale=from_scale
	host.drop(it,Vector3.DOWN*.106)
func projectile(host,it,dt):
	var here=host.center(it)
	var old=last
	last=here
	pause-=dt
	if pause>.0 or it.air<.019 or it.force<.271 or it.rb.sleeping:return
	var rb=it.rb
	if old.distance_squared_to(here)>.612**2:old=here-rb.linear_velocity*minf(.041,dt)
	var r=radius(it)
	var owner=null
	var best=INF
	var type=""
	var center=Vector3.ZERO
	var hit=Vector3.ZERO
	var n=Vector3.ZERO
	for g in host.family.guests:
		if g.hold or g.phase=="put" or here.distance_squared_to(g.position)>(g.height+.6)**2:continue
		if not Floor.same(g.location,Floor.flat(here)):continue
		var a=g.actor
		var skull=a.skull_global()
		var R=a.shell_radius*skull.basis.get_scale()+Vector3.ONE*r*.958
		var inv=skull.basis.orthonormalized().transposed()
		var q=(inv*(old-skull.origin))/R
		var v=(inv*(here-skull.origin))/R
		var when=_cast(q,v)
		if when<best:
			var radial=q.lerp(v,when)
			if radial.length_squared()<.0001:radial=inv*(-rb.linear_velocity.normalized())
			best=when
			owner=g
			type="head"
			n=(inv.transposed()*(radial/R)).normalized()
			hit=skull.origin+inv.transposed()*(radial.normalized()*R)
		var palms=a.hands()
		var torso=(palms[0]+palms[1])*.5+g.basis.z*.031
		var reach=.184*g.height+r
		var arms=_cast((old-torso)/reach,(here-torso)/reach)
		if arms<best:
			best=arms
			owner=g
			type="hands"
			n=(old.lerp(here,arms)-torso).normalized()
			hit=torso+n*reach
	if not owner:return
	var g=owner
	var closing=-rb.linear_velocity.dot(n)
	if closing<.105:return
	if type=="hands" and it.key=="ball" and g.dock_amount<.06 and eligible(g) and it.air>.076 and g.basis.z.dot(n)>-.182 and it.force<5.771:
		if host.give(it,g):return
	var plush=it.key in ["star","whale","book"]
	var bounce=.558 if it.key=="ball" else .263 if plush else .315
	rb.global_position=hit+n*.009-rb.global_basis*it.ctr
	last=host.center(it)
	rb.linear_velocity=(rb.linear_velocity.slide(n)*.733+n*clampf(bounce*closing,.057,2.8)).limit_length(4.354)
	rb.angular_velocity=rb.angular_velocity*.641+n.cross(Vector3.UP)*2.463
	pause=.198
	bounced+=1
	var level=clampf(closing*.274,.092,.943)
	if not g.sleeping_now():
		g.sense.see(g,here,.631,.381)
		g.actor.springs.impulse(g.basis.inverse()*(-n)*(level*.992))
		if closing>.738 and g.sense.hit_age>1.11:
			g.sense.duck=maxf(g.sense.duck,level*.688)
			g.sense.guard=maxf(g.sense.guard,level*.534)
			g.sense.side=signf(n.dot(g.basis.x))
			var surprise=type=="head" and closing>1.489
			g.actor.emote("Surprise" if surprise else "Blink",.535 if surprise else .126,.48 if surprise else .82)
			if surprise:g.stress=minf(1.,g.stress+.031*level)
	host.foley.sound("bubble" if it.key=="ball" else "brush",hit,-7.21+level*4.621,.947,.124)
	host.event.emit(g,"bounce_"+it.key)
