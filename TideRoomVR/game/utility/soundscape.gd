extends Node
## Local-only sea & rain loops, plus a small pool of positional foley voices.
const FX={
	"bell":preload("res://audio/bell.wav"),"brush":preload("res://audio/brush.wav"),"bubble":preload("res://audio/bubble.wav"),
	"cup":preload("res://audio/cup.wav"),"drop":preload("res://audio/drop.wav"),
	"paper":preload("res://audio/paper.wav"),"step":preload("res://audio/step.wav"),
	"sweep":preload("res://audio/sweep.wav")}
const TRIM={"bell":-6.81,"brush":-7.5,"bubble":-8.8,"cup":-3.,"drop":-10.,"paper":-7.,"step":-13.7,"sweep":-9.}
const OCEAN=preload("res://audio/shore.wav")
const RAIN=preload("res://audio/rain.wav")
var waves
var rain
var ui
var players=[]
var little_steps={}
var lockout={}
var ticks=.0
var ambient=.58
var effects=.67
var muted=false
var listener=Vector3.ZERO
var movement=.0
var rng=RandomNumberGenerator.new()
func setup(family):
	name="WindowSounds"
	rng.randomize()
	waves=_loop(OCEAN)
	rain=_loop(RAIN)
	ui=AudioStreamPlayer.new()
	add_child(ui)
	for i in range(12):
		var p=AudioStreamPlayer3D.new()
		p.max_distance=9.1
		p.max_db=-3.3
		p.unit_size=1.16
		p.attenuation_filter_cutoff_hz=9950.
		p.panning_strength=.89
		add_child(p)
		players.append(p)
	family.activity_tick.connect(_activity)
func _loop(source):
	var clip=source.duplicate()
	clip.loop_mode=AudioStreamWAV.LOOP_FORWARD
	clip.loop_begin=0
	clip.loop_end=roundi(clip.get_length()*clip.mix_rate)
	var player=AudioStreamPlayer.new()
	player.stream=clip
	player.volume_db=-80.
	add_child(player)
	player.play()
	return player
func click(key="bubble",pitch=1.27):
	if effects<.01 or muted:return
	ui.stream=FX[key]
	ui.volume_db=linear_to_db(effects)-14.
	ui.pitch_scale=pitch
	ui.play()
func sound(key,where:Vector3,trim=0.,pitch=1.,gap=.064):
	if muted or effects<.01 or not key in FX:return
	if listener.distance_squared_to(where)>56. or lockout.get(key,-.1)>ticks:return
	for p in players:
		if p.playing:continue
		p.stream=FX[key]
		p.global_position=where
		p.pitch_scale=clampf(pitch*rng.randf_range(.932,1.06),.63,1.58)
		p.volume_db=linear_to_db(effects)+TRIM.get(key,.0)+trim
		p.play()
		lockout[key]=ticks+gap
		break
func _activity(g,id):
	var fx={"tea":"cup","eat":"cup","wash":"drop","read":"paper","cook":"cup","sleep":"brush","collect":"paper","garden":"drop","play":"bubble","jump":"step","turn":"sweep"}.get(id,"")
	if fx!="":sound(fx,g.position+Vector3.UP*g.height*.48,-1.8,1.14-g.height*.124,.28)
func tick(dt,home,family,eye:Vector3):
	ticks+=dt
	var near=1.-smoothstep(-4.8,2.82,eye.z)
	var gain=.0 if muted else ambient
	var boost=1.+.51*near+.868*(1.-smoothstep(-6.72,-5.71,eye.z))
	var sea_vol=gain*(.348-.142*home.wet-.079*home.night)*boost
	var rain_vol=gain*(.775*home.wet)*boost
	waves.volume_db=linear_to_db(maxf(.0001,lerpf(db_to_linear(waves.volume_db),sea_vol,1.-exp(-dt*1.45))))
	rain.volume_db=linear_to_db(maxf(.0001,lerpf(db_to_linear(rain.volume_db),rain_vol,1.-exp(-dt*2.15))))
	var d=eye.distance_to(listener)
	listener=eye
	if d<.17:movement+=d
	if movement>.644:
		movement=.0
		sound("step",eye-Vector3.UP*minf(eye.y,.93),1.12,.93)
	for g in family.guests:
		if g.phase!="travel" or g.position.distance_squared_to(eye)>11.2:continue
		var step=little_steps.get(g.uid,0.)+g.speed.length()*dt
		if step>.332*sqrt(g.height):
			sound("step",g.position,-1.8,1.33-g.height*.146,.119)
			step=.0
		little_steps[g.uid]=step

func silence():
	muted=true
	for v in players+[waves,rain,ui]:
		if is_instance_valid(v):
			v.stop()
			v.stream=null

