extends RefCounted
## Three real apertures. Conservative margins for positional tracking and head turn.
const SEA=1
const PORT=2
const STARBOARD=4
const ALL=7
const OPENINGS=[
	[Vector3(0.,2.05,-5.35),Vector3(2.93,1.41,.24)],
	[Vector3(-7.16,2.05,-2.39),Vector3(.22,1.14,1.524)],
	[Vector3(7.16,2.05,-2.39),Vector3(.22,1.14,1.524)]]
var last=-1
var old=Vector3.INF
var look=Vector3.ZERO
var stride=0.
func walk(room,camera:Camera3D,vr:bool,dt:float):
	stride+=dt
	var b=camera.global_basis
	var where=camera.global_position
	if stride<.125 and look.dot(b.z)>.9993 and old.distance_squared_to(where)<.002:return
	old=where
	look=b.z
	stride=.0
	var mask=ALL
	if where.z> -5.06 and absf(where.x)<6.91 and where.y<3.53 and where.z<5.33:
		var ar=camera.get_viewport().get_visible_rect().size.aspect()
		var half=tan(.5*deg_to_rad(camera.fov))
		var limits=Vector2(half*ar,half)
		if camera.keep_aspect==Camera3D.KEEP_WIDTH:limits=Vector2(half,half/ar)
		if vr:limits=Vector2(2.78,2.64)
		mask=0
		var padding=.31 if vr else .136
		var rx=b.x.abs()
		var ry=b.y.abs()
		var rz=b.z.abs()
		for i in OPENINGS.size():
			var box=OPENINGS[i]
			var ext=box[1]
			var centre=b.transposed()*(box[0]-where)
			var depth=-centre.z+rz.dot(ext)+padding
			if depth<.0:continue
			if absf(centre.x)-rx.dot(ext)>depth*limits.x+padding:continue
			if absf(centre.y)-ry.dot(ext)>depth*limits.y+padding:continue
			mask|=1<<i
	if mask!=last:
		last=mask
		room.ocean.visible=mask!=0
		for key in ["Sea_wall","Ship_bell","Deck"]:
			room.ocean.things[key].visible=(mask&SEA)!=0
		room.weather_mask=mask
		for i in room.showers.size():room.showers[i].visible=(room.wet+room.cold>.019) and (mask&(1<<i))!=0
