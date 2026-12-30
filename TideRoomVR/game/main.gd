extends Node3D
## 潮声小筑 / Tide Room. All content lives locally; only explicit opt-in uses HTTP.
const Bank=preload("res://actor/actor_library.gd")
const Floor=preload("res://house/floor_map.gd")
const Room=preload("res://house/home.gd")
const Group=preload("res://life/household.gd")
const Player=preload("res://xr/player.gd")
const Audio=preload("res://utility/soundscape.gd")
const Spark=preload("res://interaction/floating.gd")
const Toys=preload("res://interaction/objects.gd")
const Contact=preload("res://interaction/touch.gd")
const Album=preload("res://life/album.gd")
const Dialogue=preload("res://dialog/dialogue.gd")
const Voice=preload("res://dialog/voice.gd")
const Reader=preload("res://dialog/reader.gd")
const Desk=preload("res://interface/desk.gd")
const Hud=preload("res://interface/hud.gd")
const Floating=preload("res://interface/labels.gd")
const Photo=preload("res://utility/photo.gd")
const Storage=preload("res://utility/save_book.gd")
var bank=Bank.new()
var registry=Storage.new()
var home=Room.new()
var family=Group.new()
var player=Player.new()
var foley=Audio.new()
var fx=Spark.new()
var toys=Toys.new()
var touch=Contact.new()
var chat=Dialogue.new()
var album=Album.new()
var voice=Voice.new()
var reader=Reader.new()
var desk=Desk.new()
var hud=Hud.new()
var labels=Floating.new()
var prefs
var nav
var params=[]
var testing=false
var simulate=false
var ready_now=false
var boot_text="正在打开小屋"
var boot_progress=.05
var title=false
var saved={}
var xr
var layer=CanvasLayer.new()
var leaving=false
var taking_photo=false
var total=0.
var startup=0.
var stats=0.
var next_wave=6.4
var prompt_left=0.
var image_count=0
var init_seconds=0.
var picker
var auto_announce=""
var pending_model=false
var pause_saved=false
var android_bridge=null
var welcome

func _ready():
	var started=Time.get_ticks_msec()
	print("TIDE_START 1.4.0 ", OS.get_name(), " ", RenderingServer.get_current_rendering_method())
	params=Array(OS.get_cmdline_user_args())
	testing="--test" in params
	simulate="--simulate-vr" in params
	registry.enabled=not testing
	if "--test-save" in params:
		registry.sandbox("selftest")
		registry.enabled=true
	saved=registry.read()
	prefs=registry.prefs
	if "--lite" in params:prefs.level=0
	if "--high" in params:prefs.level=2
	if not simulate:xr=Player.boot(get_viewport(),prefs.level)
	add_child(player)
	player.create_view(xr,simulate)
	if xr:
		welcome=preload("res://xr/welcome.gd").new()
		welcome.setup(player.camera)
		get_viewport().use_xr=true
	get_tree().auto_accept_quit=false
	get_tree().quit_on_go_back=false
	add_child(layer)
	layer.add_child(hud)
	hud.setup(self)
	if xr:layer.visible=false
	var actors=[home,family,foley,fx,toys,touch,chat,album,voice,reader,labels,desk]
	for n in actors:add_child(n)
	await _progress("布置窗边的小屋",.13)
	nav=Floor.new()
	home.setup(nav,bank,prefs.level)
	await _progress("整理裙摆和耳鳍",.41)
	var private_model=""
	if Engine.has_singleton("TideSpeech"):
		android_bridge=Engine.get_singleton("TideSpeech")
		private_model=android_bridge.privateBlue()
	bank.setup(private_model,prefs.level)
	await _progress("叫醒小伙伴",.74)
	family.setup(nav,bank,home.make_prop,prefs.level)
	foley.setup(family)
	fx.setup(home,prefs.level)
	toys.setup(home,family,foley,fx)
	touch.setup(home,family,toys,foley,fx)
	chat.setup(family,home,fx)
	album.setup(family,home,fx,foley)
	voice.setup()
	reader.setup(self)
	player.setup(home,family,touch,xr,simulate)
	labels.setup(home,family,player,prefs)
	desk.setup(self)
	touch.notice.connect(notify)
	touch.event.connect(album.mark)
	touch.page.connect(desk.show_page)
	touch.terrace.connect(player.toggle_deck)
	album.announce.connect(notify)
	chat.notice.connect(notify)
	chat.event.connect(album.mark)
	player.action.connect(_action)
	player.tracking.connect(_xr_focus)
	player.notice.connect(notify)
	voice.message.connect(notify)
	voice.result.connect(_dictated)
	sync_preferences()
	await _progress("点亮海边的灯",.94)
	title=not player.vr and not "--skip" in params
	if title:_open_door()
	else:_begin_home()
	home.tick(.04,family)
	await desk.portrait.bake()
	if is_instance_valid(welcome):welcome.done()
	ready_now=true
	hud.queue_redraw()
	if player.vr:layer.visible=false
	init_seconds=(Time.get_ticks_msec()-started)*.001
	print("TIDE_READY time=",init_seconds," vor=",player.vr," avatars=",bank.models.size()," counts=",family.guests.size()," detail=",prefs.level," audio=",AudioServer.get_mix_rate())
	if not title:_on_arrive()
	if testing and "--test-xr-cycle" in params:_test_xr_cycle()
	elif testing and "--test-house" in params:_test_house()
	if testing and DisplayServer.get_name()=="headless":hud.visible=false
# Isolated hardware-free renderer regression. Only runs on an explicit test launch.
func _test_xr_cycle():
	var phases={}
	for i in 401:
		await get_tree().process_frame
		if leaving:return
		for h in touch.hands:
			if h.active:phases["hand"+str(h.i)]=true
			if is_instance_valid(h.friend):phases["lift"]=true
			var keys=player.cache[h.i]
			var hand=player.hand_mesh[h.i]
			if keys.get("trigger_touch",false):phases["trigger_touch"]=true
			if keys.get("primary_touch",false):phases["stick_touch"]=true
			if keys.get("ax_touch",false):phases["button_touch"]=true
			if keys.get("by_touch",false):phases["B_touch"]=true
			if keys.get("trigger",false):phases["trigger"]=true
			if keys.get("squeeze",.0)>.5:phases["squeeze"]=true
			if not h.aim.is_empty() and h.aim.type=="friend":phases["reach"]=true
			if is_instance_valid(h.friend) and h.friend.supported:phases["both"]=true
			if h.i and i in [44,74,93,103,107,112,125,138,144,154]:
				var z=family.guests[1]
				print("TIDE_MOTION ",i," ",h.t.origin.snapped(Vector3.ONE*.01)," ",h.aim.get("type","none")," ",z.position.snapped(Vector3.ONE*.01)," ",z.phase," ",z.flight.outcome," ",snappedf(hand.curve[0],.01)," ",snappedf(hand.curve[2],.01))
		if desk.opened():phases[desk.page]=true
		if player.hop:phases["arc"]=true
		if not player.focus_present:phases["pause"]=true
		if player.jumps>0:phases["warp"]=true
		if absf(player.yaw)>.257:phases["turn"]=true
	print("TIDE_XR_BENCH ",phases.keys()," focus=",player.focus_present)
	shutdown()
func _test_house():
	# Work on the isolated test save only. Use the same resources as the player.
	if title:enter()
	var faults=[]
	family.set_count(2)
	if family.guests[0].actor.kind!=0:family.adjust(0,-1.,0)
	for i in 2:
		var g=family.guests[i]
		var a=g.actor
		if not a.kind and (a.index.size()<65 or a.lids==null or a.speech_mesh==null):faults.append("face")
		for j in 2:
			var side=".R" if j else ".L"
			var act="HighFive" if j else "Wave"
			a.perform(act,.0,1.,true)
			a._restore()
			a.player.seek(1.18,true)
			a.player.advance(.0)
			a.step(.0001,Vector3.ZERO,0.,player.eye(),.0,false,0)
			var t=a.sk.find_bone(("thumb_distal" if a.kind else "Thumb.03")+side)
			var m=a.sk.find_bone(("middle_proximal" if a.kind else "Middle.01")+side)
			if t<0 or m<0 or (a.sk.get_bone_global_pose(t).origin.x-a.sk.get_bone_global_pose(m).origin.x)*(1. if j else -1.)<.001:faults.append(act)
		g.interrupt()
		g.timer=12.
		g.actor.emote("Smile" if i else "Delight",3.,.91)
	for k in 8:await get_tree().process_frame
	desk.show_page("map")
	for k in 5:await get_tree().process_frame
	desk.handle("place:7")
	if not Floor.outside(Floor.flat(player.eye())):faults.append("deck")
	home.ocean.ring_bell()
	for k in 10:await get_tree().process_frame
	for v in [1,3,4]:
		home.set_weather(v,14.,true)
		for k in 6:await get_tree().process_frame
	player.toggle_deck()
	if Floor.outside(Floor.flat(player.eye())):faults.append("home")
	print("TIDE_HOUSE ",bank.models.size()," hands=",family.guests.size()*2," channels=",family.guests[0].actor.index.size()," faults=",faults)
	shutdown()

func _progress(s,r):
	print("TIDE_STAGE ",r," @ ",Time.get_ticks_msec()," ms")
	boot_text=s
	boot_progress=r
	if is_instance_valid(welcome):welcome.progress(s,r)
	hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
func _open_door():
	if not testing:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	player.camera.fov=53.5
	player.origin.position=Vector3(-.683,0.,2.44)
	player.camera.position.y=1.061
	player.camera.look_at(Vector3(-.836,.702,-.773))
	family.eye=player.eye()
	family.clock_hour=15.42
	family.set_count(2,true)
	family.guests[0].position=Vector3(-.486,.011,.261)
	family.guests[1].position=Vector3(.435,.011,.09)
	for g in family.guests:
		g.location=Floor.flat(g.position)
		g.rotation.y=Floor.yaw(Floor.flat(player.eye()-g.position))*.766
		g.target_angle=g.rotation.y
		g.prev_draw_position=g.position
		g.timer=60.
		g.response_time=0.
		g.actor.perform("Idle",.0)
		g.actor.emote("Smile",2.,.9)
		for i in range(12):g.update(.033,family.eye,0)
	family.guests[0].respond("wave",2.69,"Delight",.986)
	family.guests[1].respond("look",2.5,"Smile",.996)
	home.set_weather(1,family.clock_hour,true)
	home.lights=true
func _begin_home():
	if not family.guests.is_empty():
		for g in family.guests:
			g.visible=false
			g.queue_free()
		family.guests.clear()
		family.booked.clear()
	if not player.vr:
		player.camera.fov=67.
		player.origin.position=Floor.space(Player.START)
		player.camera.position=Vector3.UP*player.height
		player.camera.rotation=Vector3.ZERO
		player.pitch=Player.FIRST_PITCH
		player.yaw=.0
		player._align()
	family.eye=player.eye()
	if not saved.is_empty():
		family.restore_data(saved.life,android_bridge!=null and bank.models.size()>1)
		album.restore(saved.album)
	else:family.set_count(2 if prefs.level==0 else 4,true)
	home.lights=prefs.lamps
	home.set_weather(prefs.weather,family.clock_hour,true)
	for i in 4:family.tick(.022,family.eye)
	home.tick(.03,family)
func _on_arrive():
	if not player.vr and not testing:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	if registry.error!="":notify(registry.error)
	elif bank.models.size()<2:notify("本机未找到小蓝，可在小屋设置中导入。",5.5)
	elif player.vr and prefs.guide:notify("竖起手柄稍停，下划呼出菜单  ·  右 B 也可开关",5.42)
	elif player.vr:notify("欢迎回家  ·  按 B 打开菜单",3.8)
	elif OS.get_cmdline_args().has("on") and not player.vr:notify("未连上 OpenXR，目前为桌面模式",6.)
func enter():
	if not title:return
	title=false
	foley.click("drop",1.1)
	_begin_home()
	_on_arrive()
	hud.queue_redraw()
func _title_tick(dt):
	startup+=dt
	next_wave-=dt
	if next_wave<0.:
		next_wave=7.74
		var i=int(startup/7.74)%2
		var g=family.guests[i]
		g.respond("wave" if i==1 else "smile",2.54,"Delight" if i==1 else "Wink_L",1.)
	for g in family.guests:
		g.timer=36.
		g.gaze=.72
		g.update(dt,player.eye(),0)
func sync_preferences():
	if not player.setup_done:return
	player.snap_angle=prefs.step
	player.speed=prefs.speed
	player.height=prefs.height
	player.smooth_move=prefs.move
	player.turn_smooth=prefs.smooth
	player.seated_boost=prefs.boost
	player.look_sensitivity=prefs.sensitivity
	player.mount.load_values(prefs)
	touch.touch_enabled=prefs.touch
	touch.attacks=prefs.attacks
	touch.gravity=prefs.gravity
	touch.rim.enabled=prefs.outline
	player.sleeves=prefs.sleeves
	player.swipe_enabled=prefs.swipe
	touch.haptic_level=prefs.vibration
	fx.enabled=prefs.particles
	foley.ambient=prefs.ambient
	foley.effects=prefs.effects
	foley.muted=prefs.muted
	family.quality=prefs.level
	family.allow_chatter=prefs.auto_chat
	family.touch_voice=prefs.touch_voice
	bank.set_detail(prefs.level)
	get_viewport().msaa_3d=[Viewport.MSAA_2X if player.vr else Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][prefs.level]
	if not player.vr:get_viewport().scaling_3d_scale=[.806,.947,1.][prefs.level]
func notify(s,seconds=2.5):
	if desk.opened():desk.pop(s,seconds)
	else:labels.notify(s,seconds)
func _action(id,down):
	if id=="cancel_voice":
		voice.cancel()
		reader.cancel()
		return
	if id=="voice":
		if down:reader.cancel()
		var person=family.current() if desk.opened() else touch.best_actor(player.active_hand)
		voice.toggle(down,person.uid)
		return
	if not down:return
	match id:
		"menu":
			if desk.opened():
				if desk.confirm!="":desk.confirm="";desk.refresh()
				else:desk.close()
			else:desk.show_page("menu")
		"residents","map","diary","house","moods","help","album":desk.show_page(id)
		"chat":
			if not desk.opened():touch.focus(touch.best_actor(player.active_hand))
			desk.show_page("chat")
		"next":
			if desk.opened():desk.select_guest(family.selected+1)
			else:
				family.selected=posmod(family.selected+1,family.guests.size())
				notify("正在关注 "+family.current().nickname)
		"weather":
			home.set_weather(home.weather+1,family.clock_hour)
			notify("窗外    ·    "+home.TIME_NAMES[home.weather])
		"lights":
			home.lights=not home.lights
			foley.click("drop")
			notify("暖灯已点亮" if home.lights else "暖灯已熄灭")
		"save":save_now(true)
		"call":chat.send("过来")
		"overlay":prefs.show_overlay=not prefs.show_overlay
		"photo":photo()
		"fullscreen":
			if not player.vr and not testing:
				var win=get_window()
				win.mode=Window.MODE_WINDOWED if win.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		_:
			if id.begins_with("select"):
				var i=int(id.substr(6))
				if i<family.guests.size():
					family.selected=i
					notify("正在关注 "+family.current().nickname)
func _dictated(s,who):
	if who<0 or who>=family.guests.size():return
	var g=family.guests[who]
	family.selected=who
	if prefs.voice_send:chat.send(s,g);notify(g.nickname+"  ·  听到「"+s.left(25)+"」",3.)
	else:
		desk.show_page("chat")
		desk.fill(s)
func perform_demo(g,clip):
	if g.hold:return
	if not g.actor.player.has_animation(clip):return
	g.interrupt()
	g.chain.clear()
	g.demonstration=clip
	g.demo_timer=0.
	g.pause_auto=g.actor.player.get_animation(clip).length+2.6
	while g.phase!="free":
		await get_tree().process_frame
		if not is_instance_valid(g) or g.demonstration!=clip or g.hold or leaving:return
	player.go_near(g)
	g.target_angle=Floor.yaw(Floor.flat(player.eye()-g.position))
	g.timer=g.actor.player.get_animation(clip).length+.38
	g.demo_timer=g.timer-.31
	g.gaze=.21
	g.pause_auto=g.timer
	g.actor.perform(clip,.135,1.,true)
	notify(g.nickname+"    ·    动作演示",1.75)
func challenge():
	var g=family.current()
	var h=touch.hands[1]
	if g.hold:touch.release_all()
	if g.position.distance_to(player.eye())>2.76 or g.dock_amount>.0:player.go_near(g)
	album.start_game(g)
	for item in toys.items:
		if item.key=="ball" and item.hand<0:
			toys.restore(item)
			h.aim={"type":"item","obj":item,"at":item.rb.position,"dist":1.,"id":"ball"}
			touch.begin(h)
			break

func _process(delta):
	if leaving:return
	var dt=clampf(delta,.00001,.075)
	hud.update(dt)
	if not ready_now:return
	if title:
		_title_tick(dt)
	else:
		player.tick(dt)
		if not player.focus_present and not testing:
			if reader.speaker!=null:reader.cancel()
			return
		total+=dt
		if not taking_photo:
			family.tick(dt,player.eye())
			toys.tick(dt)
			fx.tick(dt)
			chat.tick(dt)
			album.tick(dt)
			voice.tick(dt)
			reader.tick(dt)
			if pending_model and android_bridge:
				var result_path=android_bridge.importResult()
				if result_path!="":
					pending_model=false
					if result_path=="unavailable":notify("头显未提供文件选择器，可用随附的 USB 工具导入")
					elif result_path=="wrong":notify("请选择压缩包中原始的蓝色小肥鱼 VRM 文件")
					elif result_path!="cancel":_take_model(result_path)
		labels.audio_status=voice.note
		labels.timer_text="传球 "+str(album.score)+" 次    ·    "+str(ceili(album.round_left))+" 秒" if album.round_left>.0 else ""
		desk.tick(dt)
		labels.tick(dt)
		registry.elapsed+=dt
		if registry.elapsed>31. and registry.enabled:save_now(false)
		if total>48.:prefs.guide=false
	home.sight.walk(home,player.camera,player.vr,dt)
	home.tick(dt,family)
	foley.tick(dt,home,family,player.eye())
func _input(e):
	if not ready_now or leaving:return
	var used=false
	if title:used=hud.event(e)
	elif desk.opened():used=desk.event(e)
	else:used=player.event(e)
	if used:get_viewport().set_input_as_handled()
func save_now(show):
	if title or not ready_now:return false
	prefs.height=player.height
	var success=registry.write(family,home,album)
	if show:notify("已保存小屋和纪念册" if success else ("测试模式，不写入正式存档" if not registry.enabled else registry.error))
	return success
var latest_photo=""
func photo(custom=null):
	if taking_photo or DisplayServer.get_name()=="headless":return
	taking_photo=true
	desk.shade_gone()
	labels.hide=true
	labels.visible=false
	hud.queue_redraw()
	var snap=await Photo.capture(self,player.camera,prefs.level==0,custom)
	image_count+=1
	taking_photo=false
	labels.hide=false
	foley.click("paper",1.273)
	latest_photo=Photo.store(snap,android_bridge,image_count,testing)
	notify("照片已放入本机 Photos 文件夹" if latest_photo!="" else "当前画面无法保存")
	if testing:print("Photo ",latest_photo," ",snap.get_size() if snap else "")
func import_blue():
	if bank.models.size()>1:return
	if android_bridge:
		var current_path=android_bridge.privateBlue()
		if current_path!="":_take_model(current_path)
		else:
			pending_model=true
			android_bridge.pickBlue()
		return
	if DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE):
		DisplayServer.file_dialog_show("导入自己的小蓝模型","","",false,DisplayServer.FILE_DIALOG_MODE_OPEN_FILE,PackedStringArray(["*.vrm,*.zip;VRM / ZIP 文件"]),_file_result)
	else:
		if not picker:
			picker=FileDialog.new()
			picker.file_mode=FileDialog.FILE_MODE_OPEN_FILE
			picker.access=FileDialog.ACCESS_FILESYSTEM
			picker.filters=PackedStringArray(["*.vrm,*.zip;VRM / ZIP"])
			picker.file_selected.connect(_take_model)
			add_child(picker)
		picker.popup_centered_ratio(.721)
func _file_result(status,files,_idx):
	if status and files.size()>0:_take_model(files[0])
func _take_model(path):
	if not bank.try_blue(path):
		notify("请选择原始小蓝 VRM 或包含它的压缩包",4.)
		return
	if not testing and not android_bridge:
		var to="user://Blue."+path.get_extension().to_lower()
		if ProjectSettings.globalize_path(path).simplify_path()!=ProjectSettings.globalize_path(to).simplify_path():
			var f=FileAccess.open(to,FileAccess.WRITE)
			if f:
				f.store_buffer(FileAccess.get_file_as_bytes(path))
				f.close()
	for g in family.guests:
		if g.uid%2==1:family.adjust(g.uid,g.height,1)
	if family.guests.size()==1:family.adjust(0,-1.,1)
	await desk.portrait.bake()
	if desk.opened():desk._show_page()
	notify("已导入小蓝  ·  木子恶魔 / MZEM",3.52)
func _xr_focus(present):
	if present:
		pause_saved=false
		return
	if not ready_now or leaving or title or not registry.enabled:return
	if reader:reader.cancel()
	# The standalone runtime may replace our activity before Android's pause
	# reaches the render thread. Save on loss of XR focus while it is still live.
	if not pause_saved:
		pause_saved=save_now(false)
		if OS.get_name()=="Android":print("TIDE_SUSPEND saved=",pause_saved)
func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		shutdown()
	elif what==NOTIFICATION_WM_GO_BACK_REQUEST and ready_now:
		_action("menu",true)
	elif ready_now and not leaving and not testing:
		if what==NOTIFICATION_APPLICATION_PAUSED or (what==NOTIFICATION_APPLICATION_FOCUS_OUT and not player.vr):
			reader.cancel()
			player.on_pause()
			if not pause_saved:pause_saved=save_now(false)
			if not title and not player.vr and not desk.opened():desk.show_page("menu")
		elif what==NOTIFICATION_APPLICATION_RESUMED or what==NOTIFICATION_APPLICATION_FOCUS_IN:
			player.focus_present=true
			pause_saved=false
func shutdown():
	if leaving:return
	save_now(false)
	leaving=true
	if voice:voice.shutdown()
	if reader:reader.shutdown()
	if chat and chat.link:chat.link.cancel()
	foley.silence()
	if not testing:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	await get_tree().create_timer(.214).timeout
	bank.cleanup()
	get_tree().quit()
func _exit_tree():
	if bank:bank.cleanup()

