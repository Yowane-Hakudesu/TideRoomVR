extends RefCounted
## A single normal camera, even when the display uses OpenXR multiview.
## UI layers, wrist rays, VR controllers and speech balloons are omitted.
const HAND_LAYER=1<<18
static func capture(host,source:Camera3D,light:bool,custom=null):
	var view=SubViewport.new()
	view.size=Vector2i(1536,960) if light else Vector2i(2400,1500)
	view.use_xr=false
	view.gui_disable_input=true
	view.transparent_bg=false
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	view.msaa_3d=Viewport.MSAA_2X if light else Viewport.MSAA_4X
	view.world_3d=source.get_world_3d()
	host.add_child(view)
	var cam=Camera3D.new()
	cam.near=source.near
	cam.far=source.far
	cam.fov=63. if source is XRCamera3D else source.fov
	cam.cull_mask=source.cull_mask & ~HAND_LAYER
	view.add_child(cam)
	cam.global_transform=source.global_transform if custom==null else custom
	cam.current=true
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var snap=view.get_texture().get_image()
	view.queue_free()
	return snap
static func store(snap:Image,bridge,index,testing)->String:
	if not snap or snap.is_empty():return ""
	var dir="user://Photos"
	if bridge and bridge.has_method("photoFolder"):
		var external=bridge.photoFolder()
		if external!="":dir=external
	if testing:dir=ProjectSettings.globalize_path("res://../dev/screens")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var path=dir+"/Tide_"+Time.get_datetime_string_from_system().replace(":","-")+"_"+str(index)+".png"
	if FileAccess.file_exists(path):path=path.get_basename()+"_"+str(Time.get_ticks_usec())+".png"
	var ok=snap.save_png(path)==OK
	return path if ok else ""
