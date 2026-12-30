extends "res://interface/painter.gd"
const TITLE=preload("res://art/wordmark.svg")
var app
var veil
var sky_bottom
var intro=0.
var fade=.0
var prev=""
var time=.0
var spinner=.0
var last_size=Vector2.ZERO
var floating_layer
var modern
var reticle=1.
var tutorial=0
func setup(main):
	app=main
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	veil=_gradient(Vector2(1.,.0),[.0,.126,.292,.449,.59,.95,1.],[.94,.884,.728,.343,.032,.0,.0])
	sky_bottom=_gradient(Vector2(0.,1.),[.0,.59,.857,1.],[0.,.0,.098,.523])
	chosen.connect(_title_action)
func _gradient(vec,stops,alpha):
	var gradient=Gradient.new()
	var col=PackedColorArray()
	for a in alpha:col.append(Color(.051,.147,.206,a))
	gradient.colors=col
	gradient.offsets=PackedFloat32Array(stops)
	var texture=GradientTexture2D.new()
	texture.gradient=gradient
	texture.width=512 if vec.x>0 else 8
	texture.height=512 if vec.y>0 else 8
	texture.fill_from=Vector2.ZERO
	texture.fill_to=vec
	return texture
func _title_action(code):
	if code=="play":app.enter()
	elif code=="leave":app.shutdown()
	elif code=="instructions" or code=="prefs":
		app.enter()
		app.desk.show_page("help" if code=="instructions" else "house")
func update(dt):
	time+=dt
	if app.title or not app.ready_now or not app.desk.opened():
		intro+=dt
		queue_redraw()
func _draw():
	zones.clear()
	if not app:return
	if not app.ready_now:
		_loading()
		return
	if app.player.vr or app.taking_photo:return
	if app.title:
		_front()
		return
	if app.desk.opened():return
	var p=app.prefs
	if not p.show_overlay:
		if app.labels.current!="":_toast(app.labels.current)
		return
	var h=app.touch.hands[1]
	var g=app.family.current()
	if not g:return
	thumbs=app.desk.portrait.thumbs
	if p.show_clock:
		box(25,22,231,66,Color("FFF9ECF7"),23,Color("FFFAEA"),1,7)
		dot(60,55,21,Color("FFDA96"))
		stamp(["clock","sun","rain","sun","moon","snow","wave"][app.home.weather],60,55,13,DARK)
		txt(app.family.time_string(),94,34,27,INK,106,0,true)
		txt("第 "+str(app.family.day)+" 天  ·  "+app.home.TIME_NAMES[app.home.weather],96,65,14,MUTED,153)
	var x=size.x-285
	box(x,22,258,66,Color("FFF9ECF7"),23,Color("FFFAEA"),1,7)
	avatar(g,x+38,55,25)
	txt(g.nickname,x+76,32,21,INK,96,0,true)
	txt(g.description(),x+76,60,15,MUTED,112)
	box(x+175,36,67,38,SOFT,13)
	mid("Tab",x+175,36,67,38,18,DARK,true)
	if app.album.round_left>.0:
		_toast("传球    "+str(app.album.score)+" 次     ·     "+str(ceili(app.album.round_left))+" 秒",true)
	elif app.labels.audio_status!="":_toast(app.labels.audio_status,true)
	elif app.labels.current!="":_toast(app.labels.current,true)
	var center=size*.5
	var has=not h.aim.is_empty()
	var r=5.3 if has else 3.5
	ring(center.x,center.y,r+1.4,Color("1D3E4D95"),2.8)
	ring(center.x,center.y,r,Color("FFF2CB") if has else Color("FFFFFFE1"),2.1)
	if has:dot(center.x,center.y,1.6,MILK)
	if not p.tips:return
	var line0=""
	var opts=[]
	if h.item!=null:
		line0=h.item.title
		var use={"book":"翻开 / 合起","wand":"吹泡泡","feed":"喂鱼","watering":"浇水","ball":"投球","shell":"听海"}.get(h.item.key,"分享")
		if h.aim.get("type")=="friend" and is_instance_valid(h.aim.obj):line0+="   →   "+h.aim.obj.nickname;use="递给她"
		opts=[["左键",use],["右键","放下"],["滚轮","远近"]]
	elif is_instance_valid(h.friend):
		line0="抱着 "+h.friend.nickname
		opts=[["左键","摸摸头"],["右键","放下"],["滚轮","远近"]]
	elif has:
		line0=h.aim.text
		match h.aim.type:
			"item":opts=[["左键","拿起"]]
			"friend":opts=[["左键","互动"],["右键","抱起"],["空格","对话"]]
			"site":opts=[["左键","互动"]]
	if opts.size()>0:
		var w=59.+width(line0,20)
		for o in opts:w+=width(o[0],16)+width(o[1],17)+49.
		var start=(size.x-w)*.5
		var y=size.y-95
		box(start,y,w,61,Color("14394DEB"),21,Color("BCE5D951"),1,6)
		txt(line0,start+23,y+20,20,Color("FFF4DB"))
		var left=start+width(line0,20)+50
		for o in opts:
			var ww=pill(o[0],left,y+14,Color("FBE9BD"),DARK,16,9,33)
			txt(o[1],left+ww+9,y+21,17,MILK)
			left+=ww+31+width(o[1],17)
	elif app.total<26. or p.guide and app.total<45.:
		var guidance="WASD   移动      ·      鼠标   环视      ·      空格   对话      ·      按住 V  说话      ·      Tab   手册"
		var w=width(guidance,18)+71.
		box((size.x-w)*.5,size.y-83,w,49,Color("14394DDB"),19)
		mid(guidance,(size.x-w)*.5,size.y-83,w,49,18,PAPER)
func _toast(message,high=false):
	var w=clampf(width(message,20)+65,177,size.x*.57)
	var x=(size.x-w)*.5
	var y=32. if high else size.y-118
	box(x,y,w,52,DARK,20,Color("B7E2D0"),1,6)
	mid(message,x+8,y,w-16,52,20,MILK)
func _loading():
	box(0,0,size.x,size.y,Color("103449"))
	var point=size*.5
	draw_texture_rect(LOGO,Rect2(point-Vector2(68,143),Vector2(136,136)),false)
	mid(app.boot_text,point.x-267,point.y+17,534,50,22,PAPER)
	box(point.x-149,point.y+95,298,5,Color("244C60"),3)
	box(point.x-149,point.y+95,298*app.boot_progress,5,SEA,3)
func _front():
	var w=size.x
	var h=size.y
	var k=minf(w/1440.,h/900.)
	draw_texture_rect(veil,Rect2(Vector2.ZERO,size),false)
	draw_texture_rect(sky_bottom,Rect2(Vector2.ZERO,size),false)
	var x=roundf(w*.065)
	var y=roundf(h*.221)
	var px=roundi(17*k)
	line(x,y+5, x+44*k,y+5,SEA,2)
	txt("T  I  D  E      R  O  O  M",x+61*k,y-5*k,px,Color("C4F0E7"))
	stamp("spark",x+293*k,y+3*k,9*k,SUN)
	draw_texture_rect(TITLE,Rect2(x-8*k,y+42*k,486*k,131*k),false)
	txt("海边的家，有人在等你。",x+5*k,y+202*k,roundi(25*k),Color("F1E5C8"))
	y+=305*k
	var on=hit("play",x,y,313*k,81*k)
	box(x,y+(4 if not on else 2)*k,313*k,81*k,Color("AB693D"),27*k)
	box(x,y,313*k,81*k,Color("FFDF98") if on else SUN,27*k,Color("FFEBBA"),2)
	stamp("home",x+45*k,y+40*k,16*k,DARK)
	mid("回到小屋" if app.registry.has_data else "走进小屋",x+78*k,y,157*k,79*k,roundi(28*k),INK,true)
	stamp("next",x+269*k+(6. if on else 0.),y+40*k,15*k,INK)
	y+=115*k
	for i in range(3):
		var pos=x+k*[0,151,269][i]
		var hover=hit(["instructions","prefs","leave"][i],pos-10,y-10,([133,95,84][i])*k,60*k)
		stamp(["help","settings","exit"][i],pos+13*k,y+19*k,12*k,SUN if hover else SEA)
		txt(["玩法帮助","设置","离开"][i],pos+37*k,y+8*k,roundi(20*k),SUN if hover else MILK)
	var bottom=h-63*k
	var tag="OpenXR" if app.player.vr else "桌面"
	dot(x+4*k,bottom+10*k,5.4*k,SEA)
	txt(tag+"    /    "+("两位角色已就绪" if app.bank.models.size()>1 else "可在手册中导入小蓝")+"    /    离线可玩",x+21*k,bottom,roundi(17*k),Color("D8F0EC"))
	right("潮声小筑      v1.0",w-407*k,bottom,344*k,roundi(16*k),Color("FFF2D8"))
func event(e):
	if not app.title:return false
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:app.enter()
		if e.keycode==KEY_F1:_title_action("instructions")
		if e.keycode==KEY_ESCAPE:app.shutdown()
	if e is InputEventMouseMotion:hover_at(e.position)
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed:pick_at(e.position)
	return true

