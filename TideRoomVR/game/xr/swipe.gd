extends RefCounted
## Two fingers with a tracked controller. The open-hand gesture requires
## a deliberate upright pause. A side squeeze gives a more permissive
## angle. Both the stroke and the pause are measured in tracking space.
var ready=.0
var origin=Vector3.ZERO
var wait=.0
var lifted=false
var used=false
var age=.0
var drawn=false
var progress=.0
var direction=1.
var by_grip=false
var slow=.0
func reset(clear=false):
	ready=.0
	age=.0
	progress=.0
	lifted=false
	drawn=false
	if clear:
		used=false
		slow=.0
func sample(grip,trigger,occupied,cam:Transform3D,t:Transform3D,tracked:Transform3D,dt,closing=false):
	wait=maxf(.0,wait-dt)
	var up=-t.basis.z.y
	if used:
		# Never auto-close on the rebound of an opening motion.
		if not grip and (by_grip or up<.401):
			slow+=dt
			if slow>=.081:used=false
		else:slow=.0
	if trigger or occupied or used or wait>.0 or dt>.087:
		reset()
		return false
	if (lifted or ready>.0) and (by_grip!=grip or closing!=(direction<.0)):reset()
	var relative=cam.affine_inverse()*t.origin
	var distance=t.origin.distance_to(cam.origin)
	var delta=t.origin.y-cam.origin.y
	var coord=tracked.affine_inverse()*t.origin
	var vertical=(.26 if grip else .431) if lifted else (.441 if grip else .691)
	if relative.z>-.144 or relative.z<-.755 or distance>.847 or absf(relative.x)>.626 or delta<-.501 or up<vertical:
		reset()
		return false
	if not lifted:
		var low=-.443 if closing else -.235 if grip else -.209
		var high=.033 if closing else .251
		if delta<low or delta>high or not grip and (absf(relative.x)<.082 or absf(relative.x)>.498):
			reset()
			return false
		if ready<=.0:
			origin=coord
			by_grip=grip
			direction=-1. if closing else 1.
		if not grip and origin.distance_to(coord)>.042:
			origin=coord
			ready=.0
		ready+=dt
		drawn=grip or ready>.122
		if ready>=(.129 if grip else .236):
			lifted=true
			origin=coord
		return false
	var arc=coord-origin
	age+=dt
	if arc.y*direction>.0:
		origin=coord
		arc=Vector3.ZERO
	var lateral=Vector2(arc.x,arc.z).length()
	if lateral>(.118 if grip else .098) or age>1.10 or -arc.y*direction>age*2.184+.033:
		used=true
		slow=.0
		reset()
		return false
	progress=clampf(-arc.y*direction/(.143 if grip else .157),.0,1.)
	if progress<1. or age<.084:return false
	used=true
	slow=.0
	wait=.238
	reset()
	return true

