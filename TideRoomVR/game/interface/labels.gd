extends Node3D
## View-dependent billboards. Keep chat away from the face, cull through walls.
const FONT=preload("res://font/NotoSC.ttf")
const Ink=preload("res://interface/ink.gd")
const PANEL=preload("res://interface/bubble.gdshader")
var tags=[]
var room
var family
var visitor
var touch
var elapsed=.0
var names=false
var message
var tip
var current=""
var left=.0
var follow_clock=.0
var hide=false
var ready_now=false
var prefs
var speaking=false
var audio_status=""
var timer_text=""
func setup(house,people,player,p):
	room=house
	family=people
	visitor=player
	touch=visitor.touch
	prefs=p
	for j in range(10):tags.append(_make())
	if visitor.vr:
		message=_make()
		tip=_make()
	ready_now=true
func _make():
	var root=Node3D.new()
	root.visible=false
	add_child(root)
	var mesh=QuadMesh.new()
	var mat=ShaderMaterial.new()
	mat.shader=PANEL
	var box=room.thing(mesh,Vector3.ZERO,mat,root)
	var label=Ink.new()
	root.add_child(label)
	mat.set_shader_parameter("ink_tex",label.get_texture())
	return {"root":root,"mat":mat,"label":label,"plate":box,"content":"","mode":-1,"focus":false,"size":Vector2.ZERO,"g":-1,"shift":.0,"pos":Vector3.ZERO,"open":.0}
func _fit(text:String,n):
	var dest=[]
	var queue=""
	var count=.0
	for c in text:
		var w=.53 if c.unicode_at(0)<255 else 1.
		if count+w>n and c in "。？！、，；：…）》”":
			queue+=c;count+=w
			continue
		if count+w>n or c=="\n":
			dest.append(queue);count=.0;queue=""
			if dest.size()>=3:
				dest[-1]=dest[-1].left(-1)+"…";return dest
		if c!="\n":queue+=c;count+=w
	if queue!="":dest.append(queue)
	return dest
func set_text(item,text,mode=0,selected=false):
	if item.content==text and item.mode==mode and item.focus==selected:return
	if item.content==text and item.mode==mode:
		item.focus=selected
		item.mat.set_shader_parameter("focus",selected)
		return
	var label=item.label
	var name_only=mode==1
	item.content=text
	item.mode=mode
	item.focus=selected
	var size=34 if name_only else 38
	var lines=_fit(text,17 if mode==0 else 21)
	var height=(52*lines.size()+28 if not name_only else 64)
	var tail=19 if mode==0 else 0
	var width=106.
	for line in lines:width=maxf(width,FONT.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x+size*1.53)
	var dims=Vector2(ceilf(width),height+tail)
	item.size=dims
	item.plate.mesh.size=dims
	item.mat.set_shader_parameter("dimensions",dims)
	item.mat.set_shader_parameter("name_only",name_only)
	item.mat.set_shader_parameter("notice",mode==2)
	item.mat.set_shader_parameter("focus",selected)
	label.ink(lines,size,52,dims,tail)
func _place(item,p,ratio,eye,dt,quick=false):
	var root=item.root
	if root.visible and not quick and p.distance_squared_to(root.position)<.14:
		root.position=root.position.lerp(p,1.-exp(-dt*15.7))
	else:root.position=p
	var d=root.position-eye
	if absf(d.normalized().y)>.991 or d.length()<.163:root.visible=false;return
	root.visible=true
	root.look_at(eye,Vector3.UP,true)
	root.scale=Vector3.ONE*ratio
func _guest_label(g,tag,dt,focus,occupied):
	var cam=visitor.camera
	var eye=visitor.eye()
	var scale=g.height
	var say=g.voice_left>.0 and g.speech!="" and prefs.talk
	var expose=not g.sleeping_now() or say
	var interested=focus==g.uid if focus>=0 else false
	var distance=eye.distance_to(g.position)
	if not expose or (not say and not prefs.names and (not interested or not visitor.vr)) or distance>4.938 or cam.is_position_behind(g.actor.face_center()):
		tag.root.visible=false
		return
	var crown=g.actor.crown()
	var target=crown.lerp(g.position+Vector3.UP*g.height,.66)
	if g.sleeping_now():target=g.actor.face_center()+Vector3.UP*.22
	if not room.nav.visible_ray(eye,target,.12):
		tag.root.visible=false;return
	var text=g.speech.strip_edges() if say else g.nickname
	set_text(tag,text,0 if say else 1,interested)
	var ratio=clampf(distance*.000619,.00052,.00216) if say else clampf(distance*.000511,.00046,.00179)
	if visitor.vr:ratio*=1.22
	target.y+=.063+tag.size.y*ratio*.52
	# Offset overlapping bubbles using the camera's local horizontal and vertical axes.
	var rel=cam.to_local(target)
	var z=maxf(.26,-rel.z)
	var half=tag.size*ratio*.5/z
	var pos=Vector2(rel.x,rel.y)/z
	var bounds=Rect2(pos-half,half*2.)
	var want=.0
	for r in occupied:
		if bounds.intersects(r):
			var add=r.end.y-bounds.position.y+.019
			want+=add*z
			bounds.position.y+=add
	occupied.append(bounds)
	tag.shift=lerpf(tag.shift,want,1.-exp(-dt*13.))
	target+=cam.global_basis.y*tag.shift
	_place(tag,target,ratio,eye,dt,not tag.root.visible)
func notify(text,sec=2.5):
	current=text
	left=sec
func tick(dt):
	left-=dt
	if left<=0.:current=""
	if not ready_now:return
	var visible_hints=not hide and prefs.show_overlay and not visitor.opened()
	visible=visible_hints
	if not visible_hints:return
	var h=touch.hands[visitor.active_hand]
	var interest=-1
	if h.aim.get("type")=="friend" and is_instance_valid(h.aim.obj):interest=h.aim.obj.uid
	var occupied=[]
	for i in range(tags.size()):
		if i>=family.guests.size():tags[i].root.visible=false
		else:_guest_label(family.guests[i],tags[i],dt,interest,occupied)
	if not visitor.vr:return
	var cam=visitor.camera
	var eye=visitor.eye()
	var status=audio_status if audio_status!="" else (current if current!="" else timer_text)
	if status!="":
		set_text(message,status,2)
		# Keep the status line clear of speech and name tags in view.
		var span=message.size*.00060/1.46
		var center=.231
		for box in occupied:
			if box.position.x<span.x and box.end.x>-span.x and box.position.y<center+span.y+.014 and box.end.y>center-span.y-.014:
				center=minf(.428,box.end.y+span.y+.022)
		var pos=eye+cam.global_basis*Vector3(.0,center*1.46,-1.46)
		_place(message,pos,.00120,eye,dt,false)
	else:message.root.visible=false
	if hide or not prefs.tips or visitor.hop or h.aim.is_empty() or (h.aim.get("dist",.0)<.273 and h.aim.get("id")!="offer"):
		tip.root.visible=false
	else:
		var text=h.aim.get("text","")
		if h.item!=null and h.aim.get("type")=="friend":
			text="松手递给 "+h.aim.obj.nickname+" · "+h.item.title
		if text=="" or h.aim.get("type")=="friend" and h.aim.obj.voice_left>.0:
			tip.root.visible=false;return
		set_text(tip,text,2)
		var pos=h.aim.at.lerp(eye,.125)+cam.global_basis.y*.105
		if h.aim.get("id")=="offer":
			pos=h.aim.at-cam.global_basis.y*(.092+h.item.r*.69)
			if pos.distance_to(eye)<.61:pos=eye+(pos-eye).normalized()*.61
		var ratio=clampf(pos.distance_to(eye)*.00071,.00050,.00216)
		_place(tip,pos,ratio,eye,dt)

