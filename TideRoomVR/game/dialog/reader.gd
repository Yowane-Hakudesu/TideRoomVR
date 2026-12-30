extends Node3D
## NPC audio output only. Controller push-to-talk input lives in voice.gd.
const Bank=preload("res://dialog/call_bank.gd")
const FILENAME="reactions.bank"
var app
var player=AudioStreamPlayer3D.new()
var bank=Bank.new()
var enabled=false
var speaker
var playing_body
var data=[]
var source_text=""
var gap=.0
var timeline=.0
var preview=false
var enabled_tests=false
var recent={}
var total=0
var skipped=0
var last_position=.0
func setup(scene):
	name="WhaleCalls"
	app=scene
	add_child(player)
	player.unit_size=2.28
	player.max_distance=14.
	player.max_db=-1.7
	player.panning_strength=.83
	player.attenuation_filter_cutoff_hz=13500.
	enabled_tests="--test-read" in app.params or "--neo-lab" in app.params
	enabled=not app.testing or enabled_tests
	reload_calls()
	if enabled:
		app.family.spoke.connect(say)
		app.touch.event.connect(_incident)
func reload_calls():
	cancel()
	bank.clear()
	bank.read("res://audio/"+FILENAME)
	if not app.testing or "--neo-lab" in app.params:
		bank.read("user://"+FILENAME)
		if app.android_bridge and app.android_bridge.has_method("profileFolder"):
			var dir=app.android_bridge.profileFolder()
			if not dir.is_empty():bank.read(dir.path_join(FILENAME))
		elif OS.has_feature("windows"):
			bank.read(OS.get_executable_path().get_base_dir().path_join(FILENAME))
	elif enabled_tests:bank.read(ProjectSettings.globalize_path("res://../dev/upgrade13/sound/qa.bank"))
	if app.testing:print("CALLBANK rows=",bank.loaded," roles=",bank.rows[0].size(),"/",bank.rows[1].size()," rejected=",bank.rejected)
func permitted():
	return enabled and app.prefs.narrate and not app.prefs.muted and app.prefs.effects>.005 and not app.title and not app.leaving and not app.voice.recording and not app.voice.processing and app.player.focus_present
func say(g,line):
	if not permitted() or not is_instance_valid(g) or g.sleeping_now() or line.is_empty() or preview:return
	var personal=g.call_reason=="answer" or app.chat.audience.pending
	if not personal:
		var distance=g.actor.face_center().distance_to(app.player.eye())
		if gap>.0 or speaker!=null or distance>(4.48 if g==app.family.current() else 3.48) or recent.get(g.uid,-20.)>timeline:
			skipped+=1
			return
	elif is_instance_valid(speaker) and speaker==g and source_text==line and last_position<.5:return
	var choice=bank.choose(g.actor.kind,Bank.intent(g,line))
	if choice.is_empty():
		if speaker==g:cancel()
		skipped+=1
		return
	cancel()
	speaker=g
	playing_body=g.actor
	source_text=line
	var pitch=1.
	recent[g.uid]=timeline+3.83
	gap=1.26+choice[0].get_length()
	_start(choice,pitch)
func _incident(g,id):
	# A deliberately landed hit may prompt one short gasp. Brushes and
	# passive collisions do not enter this path, nor can a grasp trigger it.
	if id!="strike" or not is_instance_valid(g) or not permitted() or preview:return
	if app.prefs.touch_voice==0 or g.sleeping_now() or not is_instance_valid(g.actor):return
	if speaker==g and g.call_reason in ["guard","dizzy","sway","bump","fall"]:return
	if speaker==g:cancel()
	if speaker!=null or recent.get(g.uid,-20.)>timeline or g.actor.face_center().distance_to(app.player.eye())>3.3:return
	var choices=bank.rows[g.actor.kind].get(6,[])
	if choices.is_empty():return
	recent[g.uid]=timeline+(3.7 if app.prefs.touch_voice==2 else 7.9)
	gap=1.25
	speaker=g
	playing_body=g.actor
	source_text=g.speech
	_start(choices[-1],1.)
func listen(who,id):
	if not permitted():return false
	var choice=bank.entry(who,id)
	if not choice:return false
	cancel()
	preview=true
	_start(choice,1.)
	return true
func _position():
	if preview:return app.player.eye()-app.player.camera.global_basis.z*1.11
	return playing_body.face_center()
func _start(clip,rate):
	data=clip
	player.global_position=_position()
	player.pitch_scale=rate
	player.volume_db=linear_to_db(app.prefs.effects)-1.9
	player.stream=data[0]
	if not preview:
		playing_body.voiced=.0
		speaker.call_span=data[0].get_length()/rate+.075
		if source_text!="":speaker.voice_left=maxf(speaker.voice_left,speaker.call_span+.223)
	total+=1
	last_position=.0
	player.play()
func tick(dt):
	if not enabled:return
	timeline+=dt
	gap=maxf(.0,gap-dt)
	if data.is_empty():return
	if not permitted() or not player.playing:
		cancel()
		return
	if not preview and (not is_instance_valid(speaker) or speaker.is_queued_for_deletion() or speaker.sleeping_now() or not is_instance_valid(playing_body) or playing_body!=speaker.actor or speaker.speech!=source_text):
		cancel()
		return
	player.global_position=_position()
	player.volume_db=linear_to_db(app.prefs.effects)-1.9
	var at=maxf(.0,player.get_playback_position()+(AudioServer.get_time_since_last_mix()-.015)*player.pitch_scale)
	last_position=maxf(at,last_position)
	if preview:return
	var keys=Bank.mouth(data,last_position)
	playing_body.viseme=keys[1]
	playing_body.voiced=lerpf(maxf(.0,playing_body.voiced),keys[0],1.-exp(-dt*43.))
func cancel():
	if is_instance_valid(playing_body):
		playing_body.voiced=-1.
		playing_body.viseme.clear()
	if is_instance_valid(speaker):speaker.call_span=.0
	playing_body=null
	speaker=null
	data=[]
	source_text=""
	preview=false
	if is_instance_valid(player):
		player.stop()
		player.stream=null
func shutdown():
	cancel()
	enabled=false
	bank.clear()
func _exit_tree():shutdown()
