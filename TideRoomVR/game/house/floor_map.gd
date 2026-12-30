extends RefCounted
const PLAN=preload("res://house/plan.gd").DATA
const EXT=Vector2(7.04,5.23)
const CELL=.15
const START=Vector2(-6.9,-5.1)
const DIMS=Vector2i(93,69)
const BODY=.267
# The book corner and brass compass are linked by a door, not an open floor.
const LOBBY=Vector2(2.4,-3.45)
const GATE=Vector2(4.95,-6.75)
const DECK_WALK=-7.35
const DECK_EYE=Vector2(.0,-7.07)
var terrace:PackedVector2Array=[]
var deck_spots={}
static func outside(q:Vector2)->bool:return q.y< -5.45
static func same(a:Vector2,b:Vector2)->bool:return outside(a)==outside(b)
static func in_deck(q:Vector2,r:float=.267)->bool:
	if absf(q.x)+r>5.644 or q.y-r< -8.673 or q.y+r> -6.116:return false
	if absf(q.x)+r>3.398 and q.y-r< -8.161:return false
	if q.x-r< -3.081 and q.y+r> -6.731:return false
	return true
static func inside_hold(v:Vector3,deck:bool,pad:float):
	if not deck:return v.clamp(Vector3(-6.89,.014,-5.05),Vector3(6.89,3.49,5.05))
	var p=flat(v)
	p.x=clampf(p.x,-5.651+pad,5.651-pad)
	p.y=clampf(p.y,(-8.141 if absf(p.x)+pad>3.398 else -8.652)+pad,(-6.717 if p.x-pad< -3.081 else -6.09)-pad)
	return space(p,clampf(v.y,.014,3.52))
func zone(q:Vector2):return terrace if outside(q) else spaces
var graph=AStarGrid2D.new()
var obstacles=[]
var heights=[]
var orientations=PackedFloat32Array()
var seats={}
var sites={}
var furniture=[]
var spaces:PackedVector2Array=[]
var blocked=PackedInt32Array()
var healthy=true
var rng=RandomNumberGenerator.new()

static func flat(p:Vector3)->Vector2:return Vector2(p.x,p.z)
static func space(q:Vector2,y:float=0.)->Vector3:return Vector3(q.x,y,q.y)
static func dir(yaw:float)->Vector2:return Vector2(sin(yaw),cos(yaw))
static func yaw(v:Vector2)->float:return atan2(v.x,v.y)

func _box(id:String,mid:Vector2,size:Vector2,h:float,angle=.0):
	obstacles.append(Rect2(mid-size*.5,size))
	heights.append(h)
	orientations.append(angle)
	furniture.append(id)
func to_box(i:int,q:Vector2):
	if orientations[i]==.0:return q
	var mid=obstacles[i].get_center()
	return mid+(q-mid).rotated(orientations[i])
func clearance(i:int,q:Vector2)->Vector2:
	var rect:Rect2=obstacles[i]
	var at=to_box(i,q)
	var delta=at-at.clamp(rect.position,rect.end)
	return delta if orientations[i]==.0 else delta.rotated(-orientations[i])
func _init():
	rng.seed=384009
	for r in PLAN.rects:
		var mid=Vector2(r[1],r[2])
		if r[0]=="chair":
			# Authored chair is rotated 43 degrees. Its enclosing box used to
			# block the empty space in front as high as the backrest.
			var angle=deg_to_rad(-43.)
			_box("chair",mid,Vector2(1.192,1.063),.577,angle)
			_box("chair",mid+Vector2(.0,-.384).rotated(-angle),Vector2(1.315,.36),1.245,angle)
			for s in [-1.,1.]:
				_box("chair",mid+Vector2(.593*s,.001).rotated(-angle),Vector2(.269,1.078),.819,angle)
		else:_box(str(r[0]),mid,Vector2(r[3],r[4]),float(r[5]))
	graph.region=Rect2i(0,0,DIMS.x,DIMS.y)
	graph.cell_size=Vector2(CELL,CELL)
	graph.offset=START
	graph.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	graph.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	graph.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	graph.update()
	for x in range(DIMS.x):
		for z in range(DIMS.y):
			var id=Vector2i(x,z)
			var q=point(id)
			if not fits(q,BODY):
				graph.set_point_solid(id,true)
				continue
			if not fits(q,.392):graph.set_point_weight_scale(id,1.87)
			elif not fits(q,.466):graph.set_point_weight_scale(id,1.23)
			spaces.append(q)
	# Remove narrow disconnected spaces behind cupboards and headboards.
	var comp={cell(Vector2.ZERO):true}
	var queue=comp.keys()
	var here=0
	while here<queue.size():
		var q=queue[here]
		here+=1
		for side in [Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN,Vector2i.RIGHT]:
			var q2=q+side
			if graph.is_in_boundsv(q2) and not graph.is_point_solid(q2) and not comp.has(q2):
				comp[q2]=true
				queue.append(q2)
	var clean=PackedVector2Array()
	for q in spaces:
		var id=cell(q)
		if id in comp:clean.append(q)
		else:graph.set_point_solid(id,true)
	spaces=clean
	for id in PLAN.seats:
		var a=PLAN.seats[id]
		var pt=Vector3(a[1],a[2],a[3])
		var entry=nearest(Vector2(a[5],a[6]))
		seats[id]={"key":id,"action":a[0],"where":pt,"entry":entry,"angle":deg_to_rad(a[4]),"dock":true}
	for d in PLAN.switches:
		var point3=Vector3(d[1],d[2],d[3])
		if not sites.has(d[0]):sites[d[0]]=[]
		sites[d[0]].append(point3)
	_station("bake","cook",Vector2(-4.215,-3.957),PI)
	_station("sniff","pantry",Vector2(-6.42,-3.8),PI)
	_station("sink","wash",Vector2(-5.52,-3.838),PI)
	for k in ["bake","sink"]:
		seats[k].dock=true
		seats[k].where=Vector3(-4.016 if k=="bake" else -5.459,.0,-4.197 if k=="bake" else -4.266)
	_station("window","sea",Vector2(-1.968,-3.437),PI)
	_station("window2","sea",Vector2(1.89,-3.497),PI)
	_station("shelf","search",Vector2(4.232,-4.106),PI)
	_station("green1","garden",Vector2(-2.795,-2.554),2.698)
	_station("green2","garden",Vector2(2.753,-2.473),2.795)
	_station("aquarium","fish",Vector2(-5.177,2.323),-PI/2)
	_station("aquarium2","fish",Vector2(-5.113,3.494),-PI/2)
	for k in ["aquarium","aquarium2"]:
		seats[k].dock=true
		seats[k].where=Vector3(-5.543,0.,seats[k].entry.y)
	_station("paints","collect",Vector2(-4.392,3.923),0.)
	_station("game1","play",Vector2(-3.999,1.5),-1.41)
	_station("game2","play",Vector2(-.821,-.583),.42)
	_station("game3","play",Vector2(.754,1.468),-1.58)
	_station("step","dance",Vector2(.717,-.634),.1)
	_station("step2","dance",Vector2(-.617,2.08),2.53)
	_station("step3","dance",Vector2(.618,2.877),-2.46)
	_station("welcome","greet",Vector2(-.081,1.13),0.)
	_station("arrival","greet",Vector2(.2,3.934),PI)
	_station("walk1","wander",Vector2(-2.57,-1.726),.736)
	_station("walk2","wander",Vector2(2.78,-1.377),-.54)
	_station("walk3","wander",Vector2(-4.69,.443),PI)
	_station("walk4","wander",Vector2(4.82,.415),PI)
	_station("walk5","wander",Vector2(-1.345,3.821),2.912)
	_station("walk6","wander",Vector2(1.327,2.457),-1.316)
	for i in range(-36,37):
		for j in range(-56,-41):
			var v=Vector2(i,j)*CELL
			if in_deck(v,BODY):terrace.append(v)
	for i in range(6):
		var edge=Vector2([-4.761,-2.625,-1.278,1.284,2.615,4.528][i],-7.65 if i in [0,5] else -8.027)
		var spot=nearest(edge)
		var key="tide"+str(i)
		deck_spots[key]={"key":key,"action":"sea","where":space(spot),"entry":spot,"angle":PI+atan2(spot.x-1.62,15.),"dock":false}
	sites["terrace"]=[Vector3(2.632,1.046,-4.108)]
	sites["return"]=[Vector3(4.925,1.279,-5.982)]
	sites["view"]=[Vector3(-2.079,1.206,-8.678)]
	health_check()

func _station(key:String,action:String,p:Vector2,angle:float):
	var e=nearest(p)
	seats[key]={"key":key,"action":action,"where":space(e,floor_y(e)),"entry":e,"angle":angle,"dock":false}

func health_check():
	if not fits(LOBBY,BODY) or not in_deck(GATE,BODY) or nearest(LOBBY).distance_to(LOBBY)>.025 or nearest(GATE).distance_to(GATE)>.025:healthy=false
	for pt in seats.values()+deck_spots.values():
		var nav=route(Vector2.ZERO,pt.entry)
		if nav.is_empty() and pt.entry.length()>.28:healthy=false
		if pt.dock and pt.entry.distance_to(flat(pt.where))>1.93:
			push_warning("Distant approach "+pt.key+" / "+str(pt.entry))
	if not healthy:push_error("Unreachable activity station")

func cell(q:Vector2)->Vector2i:return Vector2i(((q-START)/CELL).round()).clamp(Vector2i.ZERO,DIMS-Vector2i.ONE)
func point(id:Vector2i)->Vector2:return Vector2(id)*CELL+START
func nearest(q:Vector2)->Vector2:
	var id=cell(q)
	if not outside(q) and not graph.is_point_solid(id):return point(id)
	var best=INF
	var chosen=Vector2.ZERO
	for p in zone(q):
		var d=q.distance_squared_to(p)
		if d<best:
			best=d
			chosen=p
	return chosen
func free_spot(q:Vector2,others:Array=[],radius=.48)->Vector2:
	var best=INF
	var chosen=nearest(q)
	for v in zone(q):
		var d=q.distance_squared_to(v)
		if d>=best:continue
		for other in others:
			if v.distance_squared_to(other)<radius*radius:
				d=INF
				break
		if d<best:
			chosen=v
			best=d
	return chosen

func fits(q:Vector2,r:float,height=0.)->bool:
	if outside(q):return in_deck(q,r)
	if absf(q.x)+r>EXT.x or absf(q.y)+r>EXT.y:return false
	for i in range(obstacles.size()):
		if height>heights[i]:continue
		var b:Rect2=obstacles[i]
		if orientations[i]==.0:
			if q.distance_squared_to(q.clamp(b.position,b.end))<r*r:return false
		elif q.distance_squared_to(b.get_center())<(1.16+r)**2:
			var local=to_box(i,q)
			if local.distance_squared_to(local.clamp(b.position,b.end))<r*r:return false
	return true
func slide(q:Vector2,goal:Vector2,r:float=.248):
	if not same(q,goal):return q
	var dx=goal.x-q.x
	var dz=goal.y-q.y
	var pieces=clampi(ceili(q.distance_to(goal)/.116),1,40)
	dx/=pieces
	dz/=pieces
	for step in range(pieces):
		var a=Vector2(q.x+dx,q.y)
		if fits(a,r):q=a
		var b=Vector2(q.x,q.y+dz)
		if fits(b,r):q=b
	return q

func clear_line(a:Vector2,b:Vector2,r:float=.251):
	if not same(a,b) or not fits(a,r) or not fits(b,r):return false
	for i in range(1,ceili(a.distance_to(b)/.111)):
		if not fits(a.move_toward(b,i*.111),r):return false
	return true
func visible_ray(a:Vector3,b:Vector3,ignore_end=.1):
	if not same(flat(a),flat(b)):return false
	if outside(flat(a)):return true
	var e=a.move_toward(b,maxf(0.,a.distance_to(b)-ignore_end))
	for i in range(obstacles.size()):
		if minf(a.y,b.y)>heights[i] or furniture[i] not in ["wall","fridge","bookcase","aquarium","cabinet","bed"]:continue
		var r=obstacles[i]
		var volume=AABB(Vector3(r.position.x,0,r.position.y),Vector3(r.size.x,heights[i],r.size.y))
		if volume.has_point(a):continue
		if volume.intersects_segment(a,e)!=null:return false
	return true
func route(a:Vector2,destination:Vector2)->PackedVector2Array:
	var end=nearest(destination)
	var straight=PackedVector2Array()
	if clear_line(a,end):
		straight.append(end)
		return straight
	if not same(a,end):
		var gate=GATE if outside(a) else LOBBY
		var landing=LOBBY if outside(a) else GATE
		straight=route(a,gate)
		straight.append(landing)
		straight.append_array(route(landing,end))
		return straight
	if outside(a):
		# A continuous clear strip runs between the flower boxes and window.
		for p in [Vector2(a.x,DECK_WALK),Vector2(end.x,DECK_WALK),end]:
			if (a if straight.is_empty() else straight[-1]).distance_to(p)>.014:straight.append(p)
		return straight
	var origin=nearest(a)
	var path=graph.get_point_path(cell(origin),cell(end))
	if path.is_empty():return straight
	if origin.distance_to(a)>.121:straight.append(origin)
	var last=0
	while last<path.size()-1:
		var next=mini(path.size()-1,last+19)
		while next>last+1 and not clear_line(path[last],path[next]):next-=1
		straight.append(path[next])
		last=next
	if straight.is_empty():straight.append(end)
	return straight

func floor_y(q:Vector2)->float:
	if ((q-Vector2(0,-1.827))/Vector2(2.862,2.106)).length_squared()<1.:return .037
	if ((q-Vector2(4.958,-2.184))/Vector2(1.74,1.493)).length_squared()<1.:return .038
	if ((q-Vector2(-4.003,2.643))/Vector2(1.62,1.438)).length_squared()<1.:return .036
	if absf(q.x-4.83)<.55 and absf(q.y-2.916)<2.026:return .034
	if absf(q.x)<.81 and absf(q.y-4.63)<.433:return .03
	return 0.
func surface_y(world:Vector3)->float:
	var q=flat(world)
	var h=floor_y(q)
	for surface in PLAN.surfaces:
		if absf(q.x-surface[0])*2<surface[3] and absf(q.y-surface[2])*2<surface[4] and world.y>surface[1]-.045:h=maxf(h,surface[1])
	for seat in seats.values():
		if not seat.dock:continue
		if flat(seat.where).distance_squared_to(q)<.17 and world.y>=seat.where.y:h=maxf(h,seat.where.y+.042)
	return h

