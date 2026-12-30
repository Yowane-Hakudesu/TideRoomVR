extends RefCounted
## Optional 3D beads roll along the cheeks of the original VRM. They
## follow the unrolled head joint and do not change the source asset.
const TEAR_MAT=preload("res://actor/droplets.gdshader")
var part:MultiMeshInstance3D
var alpha=.0
var clock=.0
func _make(actor):
	var mesh=SphereMesh.new()
	mesh.radius=1.
	mesh.height=2.
	mesh.radial_segments=14
	mesh.rings=8
	var mat=ShaderMaterial.new()
	mat.shader=TEAR_MAT
	mesh.material=mat
	part=MultiMeshInstance3D.new()
	part.name="Dew"
	var inst=MultiMesh.new()
	inst.transform_format=MultiMesh.TRANSFORM_3D
	inst.mesh=mesh
	inst.instance_count=4
	part.multimesh=inst
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	actor.add_child(part)
func update(body,dt):
	var target=body.face_weight if body.emoting in ["Cry","Sob","Tears"] and not body.sleeping else .0
	if body.view_distance>3.9*sqrt(body.ratio):target=.0
	if target<=.01 and alpha<.003:
		if part:part.visible=false
		clock=.0
		return
	if part==null:_make(body)
	alpha=lerpf(alpha,target,1.-exp(-dt*(7.56 if target>alpha else 10.6)))
	clock+=dt
	part.visible=true
	var skull=body.skull_global()
	skull.origin-=skull.basis*body.shell_offset
	part.global_transform=skull
	for j in 2:
		var s=-1. if j==0 else 1.
		var phase=maxf(.0,clock-(.0 if j==0 else .344))
		var u=fposmod(phase*.74,1.)
		var t=smoothstep(.301,.893,u)
		var form=smoothstep(.0,.278,phase)*alpha
		var size=maxf(.003,form*smoothstep(.0,.318,u)*(1.-smoothstep(.809,.993,u)))
		var bead=Vector3(s*(.112-.005*t),.063-.047*t,.119+.013*sin(PI*pow(t,.659))+.005*t)
		var scale=Vector3(.011+.001*absf(sin(u*PI)),.006+.009*sin(u*PI),.007)*size
		part.multimesh.set_instance_transform(j*2,Transform3D(Basis(Vector3.UP,s*.36).scaled_local(scale),bead))
		var rim=Vector3(s*.107,.064,.118)
		var volume=maxf(.003,form*(1.-.32*sin(u*PI)))
		part.multimesh.set_instance_transform(j*2+1,Transform3D(Basis.from_euler(Vector3(.38,s*.36,-s*.021)).scaled_local(Vector3(.021,.0056,.0045)*volume),rim))
