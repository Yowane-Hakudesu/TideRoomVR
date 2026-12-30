extends RefCounted
## The VRM is loaded at runtime from the owner's file, separate from the exported project.
const MIO_SCENE="res://art/mio.glb"
const LIGHT_SCENE="res://art/mio_mobile.glb"
const COLOR=preload("res://actor/toon.gdshader")
const LINE=preload("res://actor/ink.gdshader")
const RETARGET=preload("res://actor/retarget.gd")
const BLUE_DIGEST="c14879ff5c42501043896aae03ce971b2c11eee2e76106d47ee98741aa842ff5"
const BLUE_LABEL="蓝色小肥鱼 Deepseek 鲸鱼娘　木子恶魔 / MZEM"
const LOOP=["Idle","Walk","Run","TailWag","EarFlap","Sleep","Talk","Dance","Snack","Drink","Sit","Read","Listen","Play","Whisk","WashHands","WaterPlant","FeedFish","ChooseBook","Postcard","SeaWatch","Cuddle","Bubbles","Cradle"]
var models : Array = []
var materials : Array = []
var crowd=[]
var crowd_size=2
var generated_surfaces=0
var body_far:Mesh
var body_light:Mesh
var body_full:Mesh
var blue_path=""
var load_note=""
var quality = 2

func setup(input_file="",quality_id=2):
	quality=quality_id
	if quality==0:prepare_distance()
	var mio=load(LIGHT_SCENE if quality==0 else MIO_SCENE).instantiate()
	if quality!=0:body_light=_garment("res://art/mio_lite.glb")
	var far_model=load("res://art/mio_far.glb").instantiate()
	body_far=far_model.find_children("*","MeshInstance3D",true,false)[0].mesh
	far_model.free()
	for child in mio.find_children("*","MeshInstance3D",true,false):
		if child.mesh.get_blend_shape_count()!=0:continue
		if quality==0:body_light=child.mesh
		else:body_full=child.mesh
	var anim=mio.find_children("*","AnimationPlayer",true,false)[0]
	for id in LOOP:anim.get_animation(id).loop_mode=Animation.LOOP_LINEAR
	_seated(anim)
	_finish_materials(mio,0)
	models.append(mio)
	var candidates=[input_file,OS.get_environment("TIDEROOM_BLUE"),"user://Blue.vrm","user://Blue.zip"]
	var folder=OS.get_executable_path().get_base_dir()
	candidates.append(folder.path_join("Blue.vrm"))
	candidates.append(folder.path_join("Blue.zip"))
	if OS.has_feature("editor"):candidates.append(ProjectSettings.globalize_path("res://../dev/original/Blue.vrm"))
	for path in candidates:
		if str(path).is_empty() or not FileAccess.file_exists(path):continue
		if try_blue(path):break
	if models.size()==1:
		load_note="小蓝还没入住，可从住客手册导入自己的模型。"

func prepare_distance():
	if not crowd.is_empty():return
	var version=load("res://art/mio_crowd.glb").instantiate()
	var parts={}
	for m in version.find_children("*","MeshInstance3D",true,false):
		var id="Lids" if "Lids" in m.name else "Speech" if "Speech" in m.name else "Face" if m.mesh.get_blend_shape_count() else "Body"
		parts[id]=m.mesh
	for k in ["Body","Face","Lids","Speech"]:crowd.append(parts[k])
	version.free()
func try_blue(path:String)->bool:
	if models.size()>=2:return true
	var content:PackedByteArray
	var f=FileAccess.open(path,FileAccess.READ)
	if f==null or f.get_length()>24000000:return false
	if path.get_extension().to_lower()=="zip":
		content=_from_zip(f.get_buffer(f.get_length()))
	else:
		content=f.get_buffer(f.get_length())
	f.close()
	if content.size()!=18480432:return false
	var h=HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(content)
	if h.finish().hex_encode()!=BLUE_DIGEST:return false
	var doc=GLTFDocument.new()
	var state=GLTFState.new()
	if doc.append_from_buffer(content,"",state)!=OK:return false
	if quality==0:
		# Runtime-only index buffers. The original VRM, its morphable
		# face and original level-zero vertices remain in the owner's file.
		for asset in state.get_meshes():
			var m=asset.mesh
			if m.get_blend_shape_count()>1:continue
			m.generate_lods(57.,25.,[])
			# A thin shell separated from the forehead by millimetres must
			# not use the same simplification budget as the coat and tail.
			if m.get_blend_shape_count()==1 and str(m.get_blend_shape_name(0)).to_lower()=="tiepen":
				m=_keep_forelock(m)
				asset.mesh=m
			for surface in m.get_surface_count():generated_surfaces+=int(m.get_surface_lod_count(surface)>0)
	var blue=doc.generate_scene(state)
	if blue==null:return false
	_finish_materials(blue,1)
	var t=RETARGET.new()
	t.adapt(models[0],blue)
	models.append(blue)
	blue_path=path
	load_note="小蓝已入住  ·  "+BLUE_LABEL
	return true

static func _keep_forelock(mesh:ImporterMesh):
	# Preserve authored arrays, weights, blend shapes, and materials. Keep
	# the two finest generated index buffers on the fringe. Coarser ones
	# remove the supporting edge loops and expose skin through the cap.
	var out=ImporterMesh.new()
	out.resource_name=mesh.resource_name
	out.set_blend_shape_mode(mesh.get_blend_shape_mode())
	for j in mesh.get_blend_shape_count():
		out.add_blend_shape(mesh.get_blend_shape_name(j))
	for s in mesh.get_surface_count():
		var a=mesh.get_surface_arrays(s)
		var shapes=[]
		for j in mesh.get_blend_shape_count():shapes.append(mesh.get_surface_blend_shape_arrays(s,j))
		var mat=mesh.get_surface_material(s)
		var pct=.25 if mat and mat.resource_name=="hair" else .23
		var lods={}
		for k in mesh.get_surface_lod_count(s):
			var ix=mesh.get_surface_lod_indices(s,k)
			if ix.size()+3>=a[Mesh.ARRAY_INDEX].size()*pct:
				lods[mesh.get_surface_lod_size(s,k)]=ix
		out.add_surface(mesh.get_surface_primitive_type(s),a,shapes,lods,mat,mesh.get_surface_name(s),mesh.get_surface_format(s))
	return out

# The provided ZIP uses a legacy filename encoding and an optional Unicode
# extra field which ZIPReader does not use. Read the bounded member in memory,
# without creating any files from archive paths. Its digest is checked above.
static func _from_zip(bytes:PackedByteArray)->PackedByteArray:
	var cursor=0
	for _member in range(32):
		if cursor+30>bytes.size() or bytes.decode_u32(cursor)!=0x04034b50:break
		var flags=bytes.decode_u16(cursor+6)
		if flags & 9:break
		var code=bytes.decode_u16(cursor+8)
		var crc=bytes.decode_u32(cursor+14)
		var compressed=bytes.decode_u32(cursor+18)
		var original=bytes.decode_u32(cursor+22)
		var name_len=bytes.decode_u16(cursor+26)
		var head=cursor+30+name_len+bytes.decode_u16(cursor+28)
		var end=head+compressed
		if end>bytes.size() or head<cursor:break
		var vrm=name_len>=4 and bytes.slice(cursor+26+name_len,cursor+30+name_len).get_string_from_ascii().to_lower()==".vrm"
		if vrm and original==18480432 and crc==1170175185 and compressed<=20000000:
			if code==0 and compressed==original:return bytes.slice(head,end)
			if code!=8:break
			var packed=PackedByteArray([31,139,8,0,0,0,0,0,0,255])
			packed.append_array(bytes.slice(head,end))
			packed.resize(packed.size()+8)
			packed.encode_u32(packed.size()-8,crc)
			packed.encode_u32(packed.size()-4,original)
			return packed.decompress(original,FileAccess.COMPRESSION_GZIP)
		cursor=end
	return PackedByteArray()

func _seated(anim:AnimationPlayer):
	var lib=anim.get_animation_library("")
	if lib.has_animation("MealSeat"):return
	var sit=anim.get_animation("Sit")
	for pair in [["Snack","MealSeat"],["Drink","TeaSeat"],["Talk","ChatSeat"],["Sleep","NapSeat"]]:
		var orig=anim.get_animation(pair[0])
		var combo=orig.duplicate(true)
		for it in range(sit.get_track_count()):
			var path=sit.track_get_path(it)
			var b=str(path.get_subname(0))
			if not (b=="Root" or b=="Hips" or b.begins_with("Skirt") or b.begins_with("Tail") or b.begins_with("Fluke") or b.begins_with("Thigh.") or b.begins_with("Shin.") or b.begins_with("Foot.") or b.begins_with("Toe.")):continue
			var k=combo.find_track(path,sit.track_get_type(it))
			if k>=0:combo.remove_track(k)
			var t=combo.add_track(sit.track_get_type(it))
			combo.track_set_path(t,path)
			for j in range(sit.track_get_key_count(it)):
				combo.track_insert_key(t,sit.track_get_key_time(it,j)*combo.length/sit.length,sit.track_get_key_value(it,j))
		combo.loop_mode=Animation.LOOP_LINEAR
		lib.add_animation(pair[1],combo)

func _finish_materials(model,kind):
	var lines={}
	var mats={}
	for m in model.find_children("*","MeshInstance3D",true,false):
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.extra_cull_margin=0.35
		var face=(m.mesh.get_blend_shape_count()>5)
		for i in range(m.mesh.get_surface_count()):
			var source=m.mesh.surface_get_material(i)
			var key=source.resource_name
			if not mats.has(key):
				var paint=ShaderMaterial.new()
				var standard=preload("res://actor/expression.gdshader") if kind and key=="expression" else COLOR
				var fast=COLOR if face else preload("res://actor/mobile_silk.gdshader")
				if kind:fast=preload("res://actor/mobile_marks.gdshader") if key=="expression" else preload("res://actor/mobile_cotton.gdshader")
				paint.shader=fast if quality==0 else standard
				paint.set_shader_parameter("compact",quality==0)
				if kind:
					paint.set_shader_parameter("textile",true)
					paint.set_shader_parameter("cutout",key=="expression")
					var tex=source.albedo_texture
					if tex and (not tex.has_mipmaps() or (quality==0 and tex.get_width()>1024)):
						var img=tex.get_image()
						if img.is_compressed():img.decompress()
						if quality==0 and img.get_width()>1024:img.resize(1024,1024,Image.INTERPOLATE_LANCZOS)
						img.generate_mipmaps()
						tex=ImageTexture.create_from_image(img)
					paint.set_shader_parameter("tex",tex)
					paint.set_shader_parameter("pigment",source.albedo_color)
				if (kind and key not in ["expression","head"]) or (kind==0 and not face):
					var stroke=ShaderMaterial.new()
					stroke.shader=LINE
					stroke.set_shader_parameter("width",.00235 if kind else 0.0)
					lines[key]=stroke
					if quality>0:paint.next_pass=stroke
				mats[key]=paint
				materials.append([paint,lines.get(key),standard,fast])
			m.set_surface_override_material(i,mats[key])

func set_light(col:Vector3,exterior=Vector3.ONE,rim=Vector3.ZERO):
	for pair in materials:
		pair[0].set_shader_parameter("light_tint",col)
		pair[0].set_shader_parameter("deck_tint",exterior)
		pair[0].set_shader_parameter("back_rim",rim)

static func _garment(path:String)->Mesh:
	var model=load(path).instantiate()
	var garment:Mesh
	for item in model.find_children("*","MeshInstance3D",true,false):
		if item.mesh.get_blend_shape_count()==0:garment=item.mesh;break
	model.free()
	return garment

func set_detail(tier):
	quality=tier
	if tier==0:prepare_distance()
	if tier>0 and body_full==null:body_full=_garment(MIO_SCENE)
	for pair in materials:
		pair[0].shader=pair[3] if quality==0 else pair[2]
		pair[0].set_shader_parameter("compact",quality==0)
		if pair[1]:pair[0].next_pass=pair[1] if tier>0 else null

func create(kind):
	return models[kind if kind<models.size() else 0].duplicate()

func cleanup():
	for m in models:
		if is_instance_valid(m):m.free()
	models.clear()
	crowd.clear()
	materials.clear()

