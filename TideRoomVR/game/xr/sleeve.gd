extends MeshInstance3D
## Two-link elbow estimate with a soft extension limit. This geometry only
## follows the tracked hand. It never moves a controller or a hit proxy.
const KNIT=preload("res://xr/knit.gdshader")
var mat:ShaderMaterial
var side=1.
var shoulder=Vector3.ZERO
var elbow=Vector3.ZERO
var last_wrist=Vector3.ZERO
var last_right=Vector3.RIGHT
var awake=false
var rows=[
	[.0,31.,20.9,"0F304D"],[.014,33.7,22.3,"17435A"],[.025,35.7,24.2,"195268"],
	[.045,36.3,25.7,"205D72"],[.068,37.4,27.6,"27758A"],[.076,37.3,27.8,"174C60"],
	[.084,36.9,27.7,"27687A"],[.103,37.7,28.4,"27768A"],[.112,38.6,28.9,"BDDCCD"],
	[.123,39.,29.4,"D2EBDA"],[.128,39.1,29.7,"235269"],[.143,39.5,30.2,"19475F"],
	[.149,40.,30.4,"CF9653"],[.156,40.45,30.6,"FFCE77"],[.161,40.4,31.1,"274158"],
	[.183,41.2,32.6,"203F5E"],[.22,43.8,35.6,"264A6A"],[.28,47.6,40.3,"295373"],
	[.316,49.,41.3,"2E5472"],[.35,46.8,40.9,"213F5A"],[.377,49.6,42.6,"2E5874"],
	[.412,48.5,43.1,"284968"],[.449,45.2,42.6,"203E5B"],[.487,47.7,44.2,"254969"],
	[.522,50.,47.9,"2A5172"],[.565,50.7,48.5,"1F415E"],[.624,55.8,51.4,"2B526C"],
	[.713,59.9,55.3,"305775"],[.81,62.,59.8,"294965"],[.909,60.,55.1,"274B6A"],
	[.948,53.,49.5,"23445E"],[.982,33.,29.6,"1A3B58"],[1.,.15,.15,"193956"]]
func setup(home,i):
	name="Sleeve"
	side=1. if i else -1.
	mat=ShaderMaterial.new()
	mat.shader=KNIT
	for key in ["ambient","daylight","lamps","bulbs"]:mat.set_shader_parameter(key,home.color_set[0].get_shader_parameter(key))
	home.color_set.append(mat)
	material_override=mat
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var around=16 if home.level==0 else 24
	for j in rows.size():
		var row=rows[j]
		var u=row[0]
		var c=Color.from_string(row[3],Color.WHITE).srgb_to_linear()
		c.a=1. if j in [12,13] else .0
		for k in around+1:
			var t=float(k)/around
			var a=TAU*t
			var bias=.001*sin(7.*a+.497*j)*smoothstep(.013,.382,u)
			var p=Vector3(cos(a)*(row[1]*.001+bias),sin(a)*(row[2]*.001+bias),u)
			var q=Vector3(cos(a),sin(a)*row[1]/row[2],smoothstep(.911,1.,u)*2.)
			st.set_normal(q.normalized())
			st.set_color(c)
			st.set_uv(Vector2(t,u))
			st.add_vertex(p)
			if not k or not j:continue
			var n=j*(around+1)+k
			for idx in [n-around-2,n-1,n,n-around-2,n,n-around-1]:st.add_index(idx)
	mesh=st.commit()
	custom_aabb=AABB(Vector3.ONE*-1.41,Vector3.ONE*2.82)
	visible=false
func rest():
	visible=false
	awake=false
func follow(cam:Transform3D,dt):
	if not is_inside_tree():return
	var right=cam.basis.x
	right.y=.0
	if right.length_squared()>.258:
		right=right.normalized()
		last_right=last_right.lerp(right,1.-exp(-dt*12.)).normalized() if awake else right
	right=last_right
	var back=right.cross(Vector3.UP)
	var wrist=global_transform*Vector3(.00156*side,.0,.089)
	var root=cam.origin+Vector3.DOWN*.204+right*side*.18+back*.103
	var offset=wrist-root
	var reach=offset.length()
	var axis=offset/maxf(reach,.0001)
	if reach<.04:axis=Vector3.DOWN
	var out=(right*side*.897+Vector3.DOWN*1.027+back*.445).slide(axis)
	if out.length()<.076:out=back.slide(axis)
	out=out.normalized()
	var rise=smoothstep(.372,.844,reach)
	var a=.296+.128*rise
	var b=.256+.095*rise
	var extend=maxf(.001,reach)
	var along=clampf((a*a-b*b+extend*extend)/(2.*extend),.32*reach,.64*reach)
	var arc=clampf(sqrt(maxf(.0048,a*a-along*along)),.078,.271)
	# Raise the elbow out of the sightline during an overhead reach. This
	# leaves the tracked wrist and every contact point in the original pose.
	var across=clampf(.198-(wrist-cam.origin).dot(side*right),.0,.327)
	var up=smoothstep(-.586,-.199,wrist.y-cam.origin.y)
	var high=up*smoothstep(.071,.482,reach)
	var flare=(right*side*(.053+across*.127)-Vector3.UP*.052).slide(axis)
	var target=root+axis*along+out*arc+flare*high
	var transition=1.-exp(-dt*23.)
	if not awake or last_wrist.distance_to(wrist)>.26 or shoulder.distance_to(root)>.248:
		shoulder=root
		elbow=target
	else:
		shoulder=shoulder.lerp(root,transition)
		elbow=elbow.lerp(target,transition)
		if elbow.distance_to(wrist)>.48:elbow=elbow.lerp(target,.621)
	awake=true
	visible=true
	last_wrist=wrist
	var inv=global_transform.affine_inverse()
	var end=inv*elbow
	var start=inv*wrist
	var torso=inv*shoulder
	var curve=(end-start).normalized()
	var distance=clampf(end.distance_to(start),.083,.365)
	var radius=clampf(distance*.278,.034,.101)
	var wrist_dir=Vector3.BACK.lerp(curve,high*.437).normalized()
	if curve.dot(wrist_dir)<.03:wrist_dir=(wrist_dir+curve*.399).normalized()
	var x=Vector3.RIGHT.slide(curve)
	if x.length_squared()<.036:x=Vector3.UP.cross(curve)
	x=x.normalized()
	if x.dot(Vector3.RIGHT)<.0:x=-x
	mat.set_shader_parameter("wrist",start)
	mat.set_shader_parameter("bow",start+wrist_dir*radius)
	mat.set_shader_parameter("elbow",end)
	mat.set_shader_parameter("shoulder",torso)
	mat.set_shader_parameter("upper",torso.lerp(end,.575))
	mat.set_shader_parameter("axis_hint",x)
