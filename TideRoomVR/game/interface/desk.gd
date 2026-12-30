extends Node3D
const BookPanel=preload("res://interface/panel.gd")
const Studio=preload("res://interface/portrait.gd")
const Keyboard=preload("res://dialog/keys.gd")
const ShaderSheet=preload("res://interface/sheet.gdshader")
const SIZE=Vector2(1320,836)
var panel=BookPanel.new()
var slide=preload("res://interface/slide.gd").new()
var extension=false
var sound_role=0
var service_form=preload("res://interface/service_editor.gd").new()
var portrait=Studio.new()
var keys=Keyboard.new()
var app
var p
var page=""
var mood_tab=0
var original_id=0
var original_weight=1.
var original_faves=[]
var mix_base=0
var mix_ids=[0,0,0,0,0,0]
func mixed_values():
	var values={}
	for i in panel.MIX.size():
		var opt=panel.MIX[i]
		if mix_ids[i]:values[opt[0]]=opt[2][mix_ids[i]][0]
	return values

func mix_preview():
	if portrait.body and is_instance_valid(portrait.body):
		portrait.body.faces.style(mixed_values(),-1.)
var mood_id=0
var mood_group=0
var stamp_id=0
var diary_page=0
var settings_tab=0
var cal_hand=1
var countdown=.0
var monitor_wait=.0
var monitor_state=[]
var finger_ready=[.0,.0]
var finger_clock=[.0,.0]
var finger_region=["",""]
var finger_drag=["",""]
var finger_open=[false,false]
var finger_last=[.0,.0]
var finger_armed=[false,false]
var finger_wait=[0.,0.]
var help_tab=0
var quick_group=0
var scroll=0
var note=""
var note_left=.0
var messages=[]
var keyboard=false
var confirm=""
var rays=[Vector2(-1,-1),Vector2(-1,-1)]
var viewport
var world
var canvas
var shade
var field=LineEdit.new()
var draft=""
var frame=.0
var update_clock=.0
var cursors=[]
var patch=Vector4.ZERO
var last_cursor=Vector2(-45,-45)
var mic_down=-1
var show_once=false
var hot=false
var base_scale=1.
var last_size=Vector2.ZERO
var shown=0
var ui_busy=false
var active=true
signal command(key)
func setup(main):
	name="Notebook"
	app=main
	p=app.prefs
	add_child(portrait)
	portrait.setup(app.bank,app.home)
	panel.setup(self)
	help_tab=0 if app.player.vr else 1
	if app.player.vr:
		viewport=SubViewport.new()
		viewport.size=Vector2i(SIZE)
		viewport.disable_3d=true
		viewport.transparent_bg=true
		viewport.gui_disable_input=true
		viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
		add_child(viewport)
		viewport.add_child(panel)
		world=MeshInstance3D.new()
		add_child(world)
		world.mesh=QuadMesh.new()
		world.layers=1<<18
		world.mesh.size=Vector2(1.761,1.761*SIZE.y/SIZE.x)
		var mat=ShaderMaterial.new()
		mat.shader=ShaderSheet
		mat.set_shader_parameter("screen_tex",viewport.get_texture())
		mat.set_shader_parameter("picture_tex",portrait.texture())
		mat.render_priority=87
		world.material_override=mat
		world.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.visible=false
		for i in 2:
			var point=MeshInstance3D.new()
			var brush=ShaderMaterial.new()
			brush.shader=preload("res://interface/dot.gdshader")
			brush.set_shader_parameter("ink",Color("0E786F") if not i else Color("DE8052"))
			brush.render_priority=89+i
			point.mesh=QuadMesh.new()
			point.layers=1<<18
			point.mesh.size=Vector2.ONE*(27.*1.761/SIZE.x)
			point.material_override=brush
			point.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			point.visible=false
			world.add_child(point)
			cursors.append(point)
	else:
		canvas=CanvasLayer.new()
		canvas.layer=12
		add_child(canvas)
		shade=ColorRect.new()
		canvas.add_child(shade)
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		shade.color=Color(.029,.115,.198,.422)
		shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
		canvas.add_child(panel)
		canvas.visible=false
		get_viewport().size_changed.connect(_resize)
		_resize()
	panel.add_child(field)
	field.max_length=186
	field.placeholder_text="输入中文，回车发送"
	field.add_theme_font_override("font",BookPanel.FONT)
	field.add_theme_font_size_override("font_size",21)
	field.add_theme_color_override("font_color",BookPanel.INK)
	field.add_theme_color_override("caret_color",BookPanel.TEAL)
	field.add_theme_color_override("font_placeholder_color",BookPanel.MUTED)
	field.add_theme_color_override("selection_color",BookPanel.TEAL)
	for state in ["normal","focus","read_only"]:field.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	field.caret_blink=true
	field.size=Vector2(543,50)
	field.virtual_keyboard_enabled=false
	field.text_changed.connect(_typed)
	field.text_submitted.connect(_enter)
	field.visible=false
	panel.chosen.connect(handle)
	app.chat.changed.connect(refresh)
	app.album.changed.connect(refresh)
	app.family.roster_changed.connect(refresh)
	app.player.view=self
func _resize():
	if app.player.vr:return
	var available=get_viewport().get_visible_rect().size
	base_scale=minf((available.x-50.)/SIZE.x,(available.y-33.)/SIZE.y)
	panel.position=((available-SIZE*base_scale)*.5).round()
	panel.scale=Vector2.ONE*base_scale
	slide.desktop_at=panel.position
	last_size=available
func pop(text,seconds=2.42):
	note=text
	note_left=seconds
	refresh()
func refresh():
	if not opened():return
	panel.queue_redraw()
	if viewport:
		var box=Vector4.ZERO
		if portrait.active and confirm=="":
			match page:
				"journal":box=Vector4(285.,157.,266.,266.)
				"residents":box=Vector4(743.,158.,254.,254.)
				"moods":box=Vector4(291.,171.,365.,365.)
		if box!=patch:
			patch=box
			world.material_override.set_shader_parameter("picture",patch/Vector4(SIZE.x,SIZE.y,SIZE.x,SIZE.y))
		viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
func opened()->bool:return page!=""
func busy():return confirm!="" or app.voice and app.voice.recording
func place_panel():
	if world==null:return
	var camera=app.player.camera
	var facing=app.player.heading()
	var pitch=clampf(asin(clampf(-camera.global_basis.z.y,-.99,.99)),-.334,.061)
	var b=Basis(Vector3.UP,atan2(-facing.x,-facing.y))*Basis(Vector3.RIGHT,pitch-.061)
	var scale_book=.425 if p.get("near_book",true) else 1.
	world.global_transform=Transform3D(b.scaled(Vector3.ONE*scale_book),camera.global_position-b.z*1.381*p.vr_panel*scale_book)
	slide.base=world.global_transform
	finger_armed=[false,false]
	finger_region=["",""]
	finger_clock=[.0,.0]
func clear_finger(i):
	finger_open[i]=false
	finger_drag[i]=""
	finger_armed[i]=false
	finger_region[i]=""
	finger_clock[i]=.0
	finger_last[i]=.0
func ray_begin():rays=[Vector2(-1,-1),Vector2(-1,-1)]
func ray(i,o,d):
	if not slide.ready():return -.1
	var local=world.to_local(o)
	var direction=world.global_basis.inverse()*d
	if direction.z>-.0001:return -.1
	var length_m=-local.z/direction.z
	if length_m<.021 or length_m>3.77:return -.1
	var pt=local+direction*length_m
	var xy=Vector2(pt.x,-pt.y)
	var uv=xy/world.mesh.size+Vector2(.5,.5)
	if not Rect2(Vector2.ZERO,Vector2.ONE).has_point(uv):return -.1
	if page=="menu" and confirm=="" and (uv.x<.366 or uv.x>(.884 if extension else .625)):return -.1
	rays[i]=uv*SIZE
	return length_m
func fingertip(i,at,enabled,dt):
	finger_wait[i]=maxf(.0,finger_wait[i]-dt)
	if not slide.ready() or not enabled or not opened() or dt>.102:
		clear_finger(i)
		return false
	var p=world.to_local(at)
	var uv=Vector2(p.x,-p.y)/world.mesh.size+Vector2(.5,.5)
	p.z*=world.global_basis.z.length()
	var old=finger_last[i]
	finger_last[i]=p.z
	if p.z>.038 and p.z<.194 and Rect2(Vector2(-.036,-.036),Vector2(1.072,1.072)).has_point(uv):
		finger_armed[i]=true
		finger_open[i]=true
		finger_drag[i]=""
	if absf(old-p.z)>.136:
		finger_open[i]=false
		finger_armed[i]=false
		finger_drag[i]=""
	if p.z<-.076 or p.z>.086 or not Rect2(Vector2.ZERO,Vector2.ONE).has_point(uv):
		if p.z<-.076 or p.z>.194 or not Rect2(Vector2.ZERO,Vector2.ONE).has_point(uv):clear_finger(i)
		return false
	rays[i]=uv*SIZE
	app.player.active_hand=i
	var near_zone=panel.hover_at(rays[i])
	if near_zone!=finger_region[i]:
		finger_region[i]=near_zone
		finger_clock[i]=.0
	else:finger_clock[i]+=dt
	if finger_drag[i]!="" and (near_zone!=finger_drag[i] or p.z<-.032):
		clear_finger(i)
		return false
	if near_zone.begins_with("slider:") and finger_open[i] and p.z<=.027 and p.z>-.031 and finger_clock[i]>.06 and finger_drag[1-i]!=near_zone:
		finger_drag[i]=near_zone
		last_cursor=rays[i]
		handle(near_zone)
		finger_armed[i]=false
		return false
	if finger_armed[i] and p.z<=.011 and old>.011 and finger_wait[i]<=.0:
		finger_armed[i]=false
		finger_wait[i]=.25
		if near_zone.begins_with("slider:"):return false
		finger_open[i]=false
		if near_zone=="" or near_zone=="none":return false
		hit_ray(i)
		return true
	return false
func ray_end():
	for j in 2:
		var c=cursors[j]
		if finger_ready[j]>.0:
			var phase=1.-finger_ready[j]/.232
			c.scale=Vector3.ONE*(1.+.63*sin(phase*PI))
		else:c.scale=Vector3.ONE
		c.visible=rays[j].x>=.0 and opened()
		if c.visible:
			var uv=(rays[j]/SIZE-Vector2(.5,.5))*world.mesh.size
			c.position=Vector3(uv.x,-uv.y,.002)
	var i=app.player.active_hand
	var at=rays[i]
	if at.x<0.:at=rays[1-i]
	if at.distance_to(last_cursor)>1.36:
		last_cursor=at
		var last=panel.hovered
		panel.hover_at(at)
		if panel.hovered!=last:refresh()
func hit_ray(i):
	if slide.ready() and rays[i].x>=0 and not (slide.phase_extra>.059 and rays[i].x>819.):
		clear_finger(i)
		last_cursor=rays[i]
		if panel.pick_at(rays[i]):
			finger_ready[i]=.232
			finger_wait[i]=.245
func _show_page():
	var g=app.family.current()
	if page in ["journal","residents","moods"]:
		portrait.show_actor(g,page=="moods" and mood_tab in [0,3])
		if page=="moods":
			if mood_tab==0:portrait.change_face(panel.FACES[mood_id][0])
			if mood_tab==1:portrait.action(panel.MOVES[mood_id][0])
			if mood_tab==3 and g.species!=0:
				original_preview()
			elif mood_tab==3:
				portrait.change_face(panel.FACES[mix_base][0])
				mix_preview()
	else:portrait.close()
	if page=="chat":
		app.chat.unseen.erase(g.uid)
		if not g.sleeping_now():g.gaze=3.54
		app.family.focus_lock=true
	else:app.family.focus_lock=false
	_field_state()
	refresh()
func original_preview():
	var a=portrait.body
	if not a or not a.kind:return
	var native=a.native_faces
	native.reset()
	native.activate(native.SHAPES[original_id],original_weight,-1.)
	portrait.preview_kind="face"
func show_page(which:String):
	if page=="calls" and which!="calls" and app.reader.preview:app.reader.cancel()
	if which=="calls":sound_role=app.family.current().actor.kind
	if page=="service" and which!="service":service_form.clear()
	if which=="service" and page!="service":service_form.open(app.chat.link)
	if which.is_empty():close();return
	if app.title:app.enter()
	if page=="":
		app.labels.visible=false
		if app.player.vr:app.touch.secure_menu()
		else:app.touch.release_all()
		app.player.motion=Vector2.ZERO
		app.player.hop=false
		if app.player.vr:
			app.player.hand_mesh[1].hide_path()
			world.visible=true
			viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
			for c in cursors:c.visible=false
			place_panel()
		else:
			if not app.testing:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
			canvas.visible=true
			_resize()
		if not show_once:
			show_once=true
			shown+=1
	if page!=which:
		extension=false
		slide.begin(which,page,p.menu_motion)
		slide.apply(self,.00001)
		for j in 2:clear_finger(j)
	page=which
	confirm=""
	note_left=.0
	scroll=0
	if page=="moods":mood_id=0;mood_group=0
	keyboard=false
	diary_page=0
	_show_page()
func close():
	if not opened():return
	slide.begin("",page,p.menu_motion)
	if app.reader.preview:app.reader.cancel()
	service_form.clear()
	countdown=.0
	finger_armed=[false,false]
	if mic_down>=0:app.player.cancel_voice()
	app.family.focus_lock=false
	confirm=""
	page=""
	panel.hover_at(Vector2(-40,-40))
	field.release_focus()
	field.visible=false
	portrait.close()
	if app.player.vr:
		for c in cursors:c.visible=false
		viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	elif canvas and app.player.focus_present and not app.title and not app.testing:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	app.sync_preferences()
	slide.apply(self,.00001)
func _hidden():
	extension=false
	if world:world.visible=false
	elif canvas:canvas.visible=false
func shade_gone():
	if opened():return
	slide.remaining=.0
	slide.phase_extra=.0
	_hidden()
func _field_state():
	var allowed=page=="chat" and not keyboard and not app.player.vr
	field.visible=allowed
	if not allowed:field.release_focus()
	if allowed:
		field.position=Vector2(408,744)
		field.text=draft
		field.caret_column=draft.length()
		field.call_deferred("grab_focus")
func focused():return field and field.has_focus()
func _typed(s):draft=s
func _enter(s):
	draft=s
	_send()
func _send():
	draft=(draft+keys.finish()).strip_edges().left(186)
	if draft=="":return
	app.chat.send(draft)
	draft=""
	scroll=0
	field.text=""
	if field.visible:field.call_deferred("grab_focus")
	refresh()
func fill(s):
	draft=s.left(186)
	keys.clear()
	field.text=draft
	field.caret_column=draft.length()
	refresh()
func select_guest(i):
	var fam=app.family
	fam.selected=posmod(i,fam.guests.size())
	app.chat.unseen.erase(fam.selected)
	scroll=0
	_show_page()
func _press_key(key,arg):
	match key:
		"compose","togglekeys":
			if key=="compose" and not app.player.vr and not keyboard:field.grab_focus();return
			var want=not keyboard if key=="togglekeys" else true
			if not want:draft+=keys.finish()
			keyboard=want
			_field_state()
		"letter":
			if "abcdefghijklmnopqrstuvwxyz".contains(arg):draft+=keys.input(arg)
			else:draft+=keys.finish()+arg
		"pick":draft+=keys.choose(int(arg))
		"keypage":keys.turn(int(arg))
		"space":draft+=(" " if keys.letters=="" else keys.choose())
		"english":draft+=keys.finish();keys.latin=not keys.latin
		"erase":
			if not keys.backspace():draft=draft.left(-1)
		"wipe":draft="";keys.clear()
		"send":_send()
	draft=draft.left(186)
func event(e):
	if not opened():return false
	if page=="service" and service_form.type_event(e):refresh();return true
	if app.player.vr and not app.player.simulated:
		if e is InputEventKey and e.keycode==KEY_ESCAPE and e.pressed:close()
		return true
	if e is InputEventMouseMotion:
		last_cursor=(e.position-panel.position)/base_scale
		panel.hover_at(last_cursor)
		return not field.visible or not field.get_global_rect().has_point(e.position)
	if e is InputEventMouseButton:
		if not e.pressed and e.button_index==MOUSE_BUTTON_LEFT and mic_down>=0:
			if app.player.is_listening:app.player.voice(false)
			mic_down=-1
		if e.pressed and e.button_index==MOUSE_BUTTON_RIGHT:
			if confirm!="":confirm="";refresh()
			else:close()
			return true
		if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			if page=="chat":handle("older" if e.button_index==MOUSE_BUTTON_WHEEL_UP else "newer")
			if page=="diary":handle("diaryold" if e.button_index==MOUSE_BUTTON_WHEEL_UP else "diarynew")
			return true
		if field.visible and field.get_global_rect().has_point(e.position):return false
		if e.button_index==MOUSE_BUTTON_LEFT and e.pressed:
			last_cursor=(e.position-panel.position)/base_scale
			if not panel.pick_at(last_cursor) and not Rect2(Vector2.ZERO,SIZE).has_point(last_cursor):close()
		return true
	if e is InputEventKey:
		if e.pressed and not e.echo and e.keycode in [KEY_ESCAPE,KEY_TAB]:
			if confirm!="":confirm="";refresh()
			elif keyboard:keyboard=false;draft+=keys.finish();_field_state();refresh()
			else:close()
			return true
		if not e.pressed and app.player.is_listening and e.keycode==KEY_V:app.player.voice(false);return true
		if focused():return false
		if e.pressed:
			if page=="chat" and keyboard:
				if e.keycode==KEY_BACKSPACE:handle("erase")
				elif e.keycode==KEY_ENTER:handle("send")
				elif e.keycode==KEY_SPACE:handle("space")
				elif e.unicode>31:handle("letter:"+String.chr(e.unicode).to_lower())
				return true
			if e.keycode==KEY_LEFT:handle("prev")
			if e.keycode==KEY_RIGHT:handle("next")
			if e.keycode==KEY_V and not e.echo:app.player.voice(true)
			if e.keycode==KEY_F1:show_page("help")
		return true
	return false

func handle(code):
	if not opened():return
	var parts=code.split(":")
	var key=parts[0]
	var arg=parts[1] if parts.size()>1 else ""
	var n=int(arg) if arg.is_valid_int() else 0
	var fam=app.family
	var g=fam.current()
	if key not in ["none","compose","letter","mic","erase","pick","slider","listen"]:app.foley.click("bubble",1.22)
	if confirm!="" and key not in ["dismiss","confirm"]:return
	match key:
		"page":show_page(arg)
		"expand":
			if page!="menu":return
			var show=not extension or slide.slide_extra
			if show:extension=true
			slide.more(show)
			slide.apply(self,.0001)
		"dismiss":confirm=""
		"close":close()
		"quit":confirm="quit"
		"confirm":
			match confirm:
				"quit":app.shutdown()
				"link":app.chat.link.enabled=true;pop("本次游玩已启用可选对话")
				"probe":
					if not app.chat.link.probe():pop("未能发起测试，请检查配置或等待当前请求完成")
				"auto":app.chat.link.autonomous=true;pop("本次游玩允许模型选择日常和防御动作")
			confirm=""
		"save":app.save_now(true)
		"tidy":app.toys.replace();pop("散落的物件已经回到原处")
		"photo":close();app.photo()
		"challenge":
			if app.album.round_left>.0:app.album.stop_game()
			else:close();app.challenge()
		"scope":
			app.chat.audience.mode=clampi(n,0,3)
			app.chat.audience.last_ids.clear()
			if n==2 and app.chat.audience.selected.is_empty():app.chat.audience.selected.append(g.uid)
		"listener":
			var a=app.chat.audience
			if n<0 or n>=fam.guests.size():return
			if a.mode in [0,1]:
				a.last_ids.clear()
				select_guest(n)
			else:
				if a.mode==3:a.selected=range(fam.guests.size());a.mode=2
				if n in a.selected:a.selected.erase(n)
				else:a.selected.append(n)
		"select":select_guest(n)
		"next","prev":select_guest(fam.selected+(1 if key=="next" else -1))
		"count","fill":
			var count=n if key=="fill" else fam.guests.size()+n
			fam.set_count(count)
			_show_page()
			pop("现在有 "+str(fam.guests.size())+" 位住客")
		"height":fam.adjust(g.uid,g.height+.05*n)
		"size":fam.adjust(g.uid,[.62,.99,1.35][n])
		"form":
			if n>=app.bank.models.size():app.import_blue()
			else:
				fam.adjust(g.uid,-1.,n)
				_show_page()
		"import":
			if app.bank.models.size()<2:app.import_blue()
			else:pop("小蓝已就绪，模型作者为木子恶魔")
		"call","find","summon","free":
			close()
			if key=="call":app.chat.send(g.nickname+"，过来一下",g)
			elif key=="find":app.player.go_near(g)
			elif key=="summon":app.chat.send("大家过来",g)
			elif key=="free":app.chat.send("大家自由活动",g)
		"native":
			original_id=clampi(n,0,16)
			original_preview()
		"favorite":
			if original_id in original_faves:original_faves.erase(original_id)
			else:original_faves.append(original_id)
		"native_power":
			original_weight=[.333,.667,1.][clampi(n,0,2)]
			original_preview()
		"native_clear":
			g.actor.native_faces.reset()
			g.actor.emote("",.0)
			portrait.body.native_faces.reset()
			pop("当前住客的原生表情和头饰已复位")
		"native_play":
			if not g.species:return
			var layer=g.actor.native_faces
			var id=layer.SHAPES[original_id]
			if id=="TiePen":layer.activate(id,.0 if layer.on else 1.)
			else:layer.activate(id,original_weight,2.48)
			close()
		"mixnext","mixback":
			mix_ids[n]=posmod(mix_ids[n]+(1 if key=="mixnext" else -1),panel.MIX[n][2].size())
			mix_preview()
		"mixreset":
			mix_ids.fill(0)
			mix_preview()
		"mixapply":
			close()
			app.chat.show_face(g,panel.FACES[mix_base][0])
			g.actor.faces.style(mixed_values(),5.89)
		"moodtab":
			if mood_tab==0:mix_base=mood_id
			mood_tab=n;mood_id=mix_base if n==0 else 0;mood_group=int(mood_id/15.) if n==0 else 0
			_show_page()
		"mood":
			mood_id=n
			if mood_tab==0:portrait.change_face(panel.FACES[mood_id][0])
			elif mood_tab==1:portrait.action(panel.MOVES[mood_id][0])
		"rotate":portrait.turn+=n*.645;portrait.spinning=false
		"spin":portrait.spinning=not portrait.spinning
		"flipm":mood_group=posmod(mood_group+n,ceili(panel.MOVES.size()/16.) if mood_tab==1 else ceili(panel.FACES.size()/15.) if mood_tab==0 else ceili(panel.HABITS.size()/12.))
		"apply":
			close()
			if mood_tab==0:app.chat.show_face(g,panel.FACES[mood_id][0])
			elif mood_tab==1:app.perform_demo(g,panel.MOVES[mood_id][0])
			else:app.chat.send(panel.HABITS[mood_id],g)
		"quickflip":quick_group=(quick_group+1)%3
		"quick","prompt":
			app.chat.send(app.chat.QUICK[n] if key=="quick" else arg,g)
			scroll=0
			if field.visible:field.call_deferred("grab_focus")
		"older","newer":scroll=clampi(scroll+(1 if key=="older" else -1),0,maxi(0,g.talk_log.size()-1))
		"compose","togglekeys","pick","keypage","space","english","letter","erase","wipe","send":_press_key(key,arg)
		"mic":
			if not app.player.is_listening:
				mic_down=app.player.active_hand if app.player.vr else 1
				app.player.voice(true)
		"place":close();app.player.visit(n)
		"visitguest":select_guest(n);close();app.player.go_near(fam.current())
		"stamp":stamp_id=n
		"diarynew","diaryold":diary_page=clampi(diary_page+(1 if key=="diaryold" else -1),0,maxi(0,ceili(fam.history.size()/8.)-1))
		"option":settings_tab=n;countdown=.0
		"wrist":cal_hand=n;countdown=.0
		"wristreset":
			countdown=.0
			app.player.mount.reset(cal_hand,p)
			pop("已恢复这只手的默认位置")
		"wplus","wminus":
			countdown=.0
			var m=app.player.mount
			var label=m.key(cal_hand,n)
			p[label]=clampf(p[label]+(2. if key=="wplus" else -2.),-m.limit(n),m.limit(n))
			m.load_values(p)
		"align":
			if not app.player.vr:pop("请连接头显后在 VR 中对齐双手")
			else:countdown=3.
		"help":help_tab=n
		"weather":app.home.set_weather(n,fam.clock_hour)
		"time":fam.reset_day([6.33,7.79,14.,17.74,18.45,23.62][n])
		"rate":fam.timescale=[.0,.25,1.,3.,8.][n]
		"lamp":app.home.lights=not app.home.lights
		"detail":
			p.level=n
			app.sync_preferences()
			pop("画质已更新。重新进入后会一并调整网格和纹理。")
		"decr","incr","slider":
			if key=="slider":p[arg]=clampf((last_cursor.x-685)/342.,0.,1.)
			else:p[arg]=clampf(snappedf(p[arg]+(.1 if key=="incr" else -.1),.1),0.,1.)
			app.sync_preferences()
		"sound_role":
			sound_role=clampi(n,0,1)
			if app.reader.preview:app.reader.cancel()
		"listen":
			if not app.reader.bank.rows[sound_role].has(n):pop("这一段还没有录音，保留表情和气泡")
			elif not app.reader.listen(sound_role,n):pop("请开启角色叫声和音量，并松开讲话键")
		"sound_refresh":
			app.reader.reload_calls()
			pop("已读取 "+str(app.reader.bank.loaded)+" 段角色叫声")
		"api":
			if page=="service":service_form.key(arg,int(parts[2]) if parts.size()>2 else 0)
		"applyapi":
			if service_form.apply():
				settings_tab=3
				show_page("house")
				pop("本次配置已应用。可先测试连接，再开启联网对话。")
		"abortapi":
			app.chat.link.cancel()
			pop("请求已取消")
		"clearapi":
			app.chat.link.clear_session()
			pop("本次配置已清空。原有电脑配置仍然保留。")
		"reloadapi":
			if app.chat.link.sending:pop("正在等待回复，请稍后再试")
			elif app.chat.link.reload_profile():pop("配置已读取，可以测试或开启联网对话")
			else:pop(app.chat.link.profile_error)
		"probeapi":
			if app.chat.link.sending:pop("正在等待回复，请稍后再试")
			elif not app.chat.link.ready_for_chat:pop("点「填写服务」输入地址和模型名，或重新读取电脑配置")
			else:confirm="probe"
		"pref":
			if arg in ["link","auto"]:
				if not app.chat.link.ready_for_chat:pop("点「填写服务」输入地址和模型名，或重新读取电脑配置")
				elif arg=="link":
					if app.chat.link.enabled:
						app.chat.link.enabled=false
						app.chat.link.autonomous=false
						app.chat.link.cancel()
					else:confirm="link"
				elif not app.chat.link.enabled:pop("请先启用联网对话")
				elif app.chat.link.autonomous:app.chat.link.disable_auto()
				else:confirm="auto"
			elif p.has(arg):
				p[arg]=not p[arg]
				if arg=="near_book":call_deferred("place_panel")
				app.sync_preferences()
		"choose":
			var i=int(parts[2])
			match arg:
				"touch_voice":p.touch_voice=i
				"speed":p.speed=[.95,1.39,2.03][i]
				"step":
					p.smooth=i==3
					if not p.smooth:p.step=[15.,30.,45.][i]
				"height":p.height=[1.02,1.27,1.61][i]
				"vr_panel":p.vr_panel=[1.192,1.,.839][i]
				"boost":p.boost=[-.22,.0,.27,.47][i]
			app.sync_preferences()
			if arg in ["boost","vr_panel"] and app.player.vr:call_deferred("place_panel")
	refresh()
func sensors():
	var v=app.player
	var i=cal_hand
	var live=v.joy_seen[i]
	var buttons=v.cache[i] if live else {}
	var finger=buttons.get("trigger_touch",false)
	var a=clampf(buttons.get("press",1. if buttons.get("trigger",false) else .0),.0,1.)
	var g=clampf(buttons.get("squeeze",1. if buttons.get("grip",false) else .0),.0,1.)
	var pad=""
	if buttons.get("primary_touch",false):pad="摇杆"
	elif buttons.get("ax_touch",false):pad="A 键" if i else "X 键"
	elif buttons.get("by_touch",false):pad="B 键" if i else "Y 键"
	elif buttons.get("a",false):pad="按下 A" if i else "按下 X"
	elif buttons.get("b",false):pad="按下 B" if i else "按下 Y"
	elif live and v.joystick[i].length()>.116:pad="推动摇杆"
	return [live,finger,roundi(a*100.),roundi(g*100.),pad,i,maxi(0,ceili(countdown))]
func tick(dt):
	slide.apply(self,dt)
	if not opened():return
	for index in 2:finger_ready[index]=maxf(.0,finger_ready[index]-dt)
	if settings_tab==4 and page in ["house","settings"] and app.player.vr:
		monitor_wait-=dt
		if monitor_wait<=.0:
			monitor_wait=.081
			var state=sensors()
			if state!=monitor_state:
				monitor_state=state
				refresh()
	if countdown>.0:
		if page not in ["house","settings"]:countdown=.0
		else:
			countdown-=dt
			if countdown<=.0:
				var v=app.player
				var result=v.mount.calibrate(cal_hand,-v.camera.global_basis.z,app.prefs)
				pop(result if result!="" else ("右手已对齐" if cal_hand==1 else "左手已对齐"))
				refresh()
	portrait.tick(dt)
	if mic_down>=0 and app.player.vr and not app.player.cache[mic_down].get("trigger",false):
		if app.player.is_listening:app.player.voice(false)
		mic_down=-1
	note_left-=dt
	update_clock+=dt
	if update_clock>.222:
		update_clock=.0
		panel.now+=.222
		if page=="chat":app.chat.unseen.erase(app.family.selected)
		refresh()

