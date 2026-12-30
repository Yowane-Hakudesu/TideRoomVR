extends RefCounted
## Only hovered objects carry an extra pass. Shared materials, original
## shaders and geometry are never modified, even when the avatar is cloned.
const GLINT=preload("res://interaction/glint.gdshader")
var active={}
var requests={}
var last_id=-1
var focus=.0
var enabled=true
var realtime=.0
func clear():
	for node in active.values():_remove(node)
	active.clear()
	requests.clear()
	focus=.0
func _remove(state):
	for entry in state.meshes:
		if is_instance_valid(entry[0]) and entry[0].material_overlay==state.mat:
			entry[0].material_overlay=entry[1]
func _request(id,owner,meshes,power,warm,person):
	if requests.has(id) and requests[id][0]>=power:return
	requests[id]=[power,warm]
	if not active.has(id):
		var mat=ShaderMaterial.new()
		mat.shader=GLINT
		mat.set_shader_parameter("person",float(person))
		var entries=[]
		for m in meshes:
			if not is_instance_valid(m) or not m is MeshInstance3D:continue
			if m==owner or m.get_parent()!=null:
				entries.append([m,m.material_overlay])
				m.material_overlay=mat
		active[id]={"meshes":entries,"mat":mat,"amount":.0,"warm":.0,"owner":owner}
func _toy(it,power,warm):
	if it==null or not is_instance_valid(it.vis) or not it.rb.visible:return
	var node=it.open_mesh if it.opened and it.open_mesh!=null else it.vis
	_request(node.get_instance_id(),node,[node],power,warm,false)
func _guest(g,power):
	if not is_instance_valid(g) or g.is_queued_for_deletion() or g.hold:return
	var a=g.actor
	if not is_instance_valid(a):return
	var mesh=[]
	for layer in a.layers_3d:
		if layer==a.lids or layer==a.speech_mesh or (layer==a.expression and not a.kind):continue
		mesh.append(layer)
	_request(a.get_instance_id(),a,mesh,power,.18,true)
func tick(ctx,dt):
	if not enabled or not ctx.hands_active:
		if not active.is_empty():clear()
		last_id=ctx.family.selected
		return
	requests.clear()
	realtime+=dt
	if last_id!=ctx.family.selected:
		if last_id>=0:focus=.69
		last_id=ctx.family.selected
	focus=maxf(.0,focus-dt)
	if focus>.0:_guest(ctx.family.current(),.73*smoothstep(.0,.24,focus))
	for h in ctx.hands:
		if not h.vr or not h.active or h.ui_guard or h.intent.fist or ctx.has_hold(h):continue
		var m=h.magnet
		if m.flying!=null:
			_toy(m.flying,.54*(1.-smoothstep(.53,1.,m.clock/m.duration)),1.)
		elif h.aim.get("type")=="item" and ctx.toys.available(h.aim.obj):
			_toy(h.aim.obj,.97,.0)
		elif h.aim.get("type")=="friend":
			var g=h.aim.obj
			if h.intent.age>.108 and h.intent.pin=="" and h.aim.get("id") in ["hand","body"] and is_instance_valid(g):
				_guest(g,.51*smoothstep(.117,.28,h.intent.age))
		elif is_instance_valid(m.target_node()) and m.dwell>.070:
			_toy(m.target,1. if m.armed else .84+.077*sin(realtime*5.34),1. if m.armed else .0)
	var keep=[]
	for key in active:
		var s=active[key]
		var req=requests.get(key,[.0,.0])
		s.amount=lerpf(s.amount,req[0],1.-exp(-dt*(24. if req[0]>.0 else 29.)))
		s.warm=lerpf(s.warm,req[1],1.-exp(-dt*25.))
		if not is_instance_valid(s.owner) or s.amount<.019 and req[0]<=.01:
			_remove(s)
			keep.append(key)
			continue
		s.mat.set_shader_parameter("amount",s.amount)
		s.mat.set_shader_parameter("latch",s.warm)
	for key in keep:active.erase(key)

