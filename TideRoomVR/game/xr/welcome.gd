extends Node3D
## Very first rendered frame is already stereoscopic and contains an XRCamera3D.
## Keep the 3D house culled until its actors, shaders and touch targets are ready.
const UI=preload("res://interface/painter.gd")
const LAYER=1<<19
var camera
var previous=0
var line=Label3D.new()
var bar=MeshInstance3D.new()
func _bar(node,x,width,color,depth):
	add_child(node)
	node.mesh=QuadMesh.new()
	node.mesh.size=Vector2(width,.009)
	node.position=Vector3(x,-.185,depth)
	node.layers=LAYER
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=color
	node.material_override=mat
func setup(head):
	camera=head
	previous=camera.cull_mask
	camera.add_child(self)
	camera.cull_mask=LAYER
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("103449")
	camera.environment=env
	position=Vector3(0,-.046,-1.74)
	var icon=Sprite3D.new()
	icon.texture=UI.LOGO
	icon.pixel_size=.285/icon.texture.get_width()
	icon.layers=LAYER
	icon.position.y=.117
	icon.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(icon)
	line.layers=LAYER
	line.position.y=-.098
	line.font=UI.FONT
	line.font_size=58
	line.pixel_size=.001
	line.modulate=UI.PAPER
	line.outline_size=0
	line.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(line)
	_bar(MeshInstance3D.new(),.0,.628,Color("245267"),0.)
	_bar(bar,.0,.628,Color("85DFD8"),.003)
func progress(message,fraction):
	line.text=message
	bar.scale.x=maxf(.01,fraction)
	bar.position.x=(bar.scale.x-1.)*.314
func done():
	visible=false
	camera.environment=null
	camera.cull_mask=previous
	queue_free()
