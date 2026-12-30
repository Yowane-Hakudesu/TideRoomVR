extends Node
## All portraits are rendered locally from the currently loaded models.
const Actor=preload("res://actor/puppet.gd")
var scene:SubViewport
var shell
var camera
var body
var bank
var room
var thumbs=[]
var current=-1
var last_kind=-1
var active=false
var head=false
var ready_to_draw=false
var turn=.0
var elapsed=.0
var waiting=false
var freeze_preview=false
var head_offset=.0
var preview_kind=""
var play_time=.0
var length=0.
var phase=.0
var spinning=false
func setup(parent_library,environment):
	name="PortraitStudio"
	bank=parent_library
	room=environment
	scene=SubViewport.new()
	scene.size=Vector2i(448,448) if room.level else Vector2i(304,304)
	scene.own_world_3d=true
	scene.transparent_bg=true
	scene.msaa_3d=Viewport.MSAA_2X
	scene.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(scene)
	shell=Node3D.new()
	scene.add_child(shell)
	camera=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	shell.add_child(camera)
	camera.current=true
	camera.near=.032
	camera.far=4.2
func _build(i):
	if body and last_kind==i:return
	if is_instance_valid(body):body.free()
	body=Actor.new()
	shell.add_child(body)
	body.setup(bank,i,1.1,2+i)
	body.prop_get=room.make_prop
	last_kind=i
func _frame(face):
	camera.size=.839 if face else 1.343
	camera.position=Vector3(.0,.744 if face else .647,2.29)
	camera.look_at(Vector3(.0,.697 if face else .547,.0))
func texture():
	return scene.get_texture()
func bake():
	if DisplayServer.get_name()=="headless":ready_to_draw=true;return
	waiting=true
	for k in range(thumbs.size(),bank.models.size()):
		_build(k)
		_frame(true)
		body.rotation.y=-.124 if k else .154
		body.perform("Idle",0.,1.,true)
		body.emote("Delight" if k else "Smile",2.1,.86)
		body.eye_until=4.
		for i in range(9):body.step(.035,Vector3.ZERO,.0,camera.position,.27,false,0)
		scene.render_target_update_mode=SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var snap=texture().get_image()
		if snap and not snap.is_empty():
			snap.resize(222,222,Image.INTERPOLATE_LANCZOS)
			thumbs.append(ImageTexture.create_from_image(snap))
		else:thumbs.append(null)
	ready_to_draw=true
	waiting=false
	last_kind=-1
	scene.render_target_update_mode=SubViewport.UPDATE_DISABLED
func show_actor(g,facial=false):
	if waiting or not ready_to_draw:return
	active=true
	_build(g.species)
	current=g.uid
	head=facial
	spinning=false
	turn=-.08 if facial else -.28
	body.rotation.y=turn
	if body.kind:body.native_faces.reset()
	body.faces.style({},.0)
	body.emote("",.0)
	body.perform("Idle",.072,1.,true)
	_frame(facial)
	scene.render_target_update_mode=SubViewport.UPDATE_ONCE
	preview_kind=""
	play_time=.0
func close():
	active=false
	if not waiting:scene.render_target_update_mode=SubViewport.UPDATE_DISABLED
func change_face(id):
	if not body or not active:return
	body.emote(id,-1.)
	preview_kind="face"
func action(clip):
	if not active:return
	preview_kind=clip
	body.emote("",.0)
	body.perform(clip,.153,1.,true)
	body.player.seek(.0,true)
	play_time=.0
	length=body.player.get_animation(clip).length if body.player.has_animation(clip) else 1.
func tick(dt):
	if not active or not body:return
	elapsed+=dt
	if elapsed<(.038 if room.level==0 else .027):return
	var t=minf(.075,elapsed)
	elapsed=.0
	if spinning:turn+=t*.912
	body.rotation.y=turn
	if not freeze_preview:
		play_time+=t
		if preview_kind not in ["","face"] and play_time>length+.724:
			play_time=.0
			action(preview_kind)
		body.view_distance=1.746 if room.level==0 else -.1
		body.step(t,Vector3.ZERO,turn,camera.position,.143 if head else .046,false,0)
	scene.render_target_update_mode=SubViewport.UPDATE_ONCE

