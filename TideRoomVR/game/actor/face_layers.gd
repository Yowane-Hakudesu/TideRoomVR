extends RefCounted
## One set of animation tracks for the original actions, three deformation
## channels for the game. Mouth phonemes never change the lids or brows.
const LIP=preload("res://dialog/call_bank.gd").MOUTHS
const CLOSED=["Happy","Laugh","Joy","Content","Sleep","SmileLids","Sob","Yawn"]
const WINK=["Wink_L","Wink_R","WinkPlay","Blink_L","Blink_R"]
const EXTRA=["Glint","Tears","Wet","Blush","BrowUp","BrowSad","BrowFrown","Look_L","Look_R","LookUp","LookDown","Puff","Blink","Blink_L","Blink_R","SmileLids","SmileLip","Quiver","Purse"]
var exact=false
var last={}
var prior={}
var transition=.0
var follow=Vector2.ZERO
var jitter=Vector2.ZERO
var dart=Vector2.ZERO
var dart_wait=.42
var speaking=0.
var tongue=PackedFloat32Array([0.,0.,0.,0.,0.,0.])
var double_blink=false
var overlays={}
var overlay_time=.0
var overlay_amt=.0
var styling={}
var style_left=.0
var style_mix=.0
func style(values:Dictionary,duration:float):
	if not values.is_empty():styling=values.duplicate()
	style_left=duration
	if duration==.0:
		styling={}
		style_mix=.0

func _custom(w:Dictionary,eyes:Dictionary,mouth:Dictionary,dt):
	if styling.is_empty():return
	if style_left>.0:style_left=maxf(.0,style_left-dt)
	style_mix=move_toward(style_mix,1. if style_left!=.0 else 0.,dt*7.)
	if style_mix<=0.:
		styling={}
		return
	var t=smoothstep(.0,1.,style_mix)
	for tag in styling:
		var val=styling[tag]
		if tag=="Lids" or tag=="Speech":
			var channel=eyes if tag=="Lids" else mouth
			for k in channel:channel[k]*=1.-t
			if val!="Neutral":channel[val]=channel.get(val,.0)+t
		elif tag=="Eyes":
			for k in ["Starry","Love","Glint"]:
				if k in w:w[k]*=1.-t
			select(w,val,t)
		elif tag=="Tears":
			for k in ["Tears","Wet"]:
				if k in w:w[k]*=1.-t
			if val!="Dry":select(w,val,t)
			if val=="Dry":
				for k in ["Cry","Sob","Hurt"]:
					if k in w:
						select(w,"BrowSad",w[k]*t)
						w[k]*=1.-t
		elif tag=="Gaze":
			for k in ["Look_L","Look_R","LookUp","LookDown"]:
				if k in w:w[k]*=1.-t
			select(w,val,t)
	limit(w,["Cry","Hurt","Sob","Wet","Tears"])
	limit(w,["Glint","Love","Starry"])
	limit(w,["BrowSad","BrowUp","BrowFrown"])
func tint(color:Vector4)->Vector4:
	if not "Cheek" in styling:return color
	var tint_pair={"Calm":Vector2(.035,.0),"Warm":Vector2(.762,.18),"Blush":Vector2(1.,1.)}.get(styling.Cheek,Vector2(.18,.0))
	color.x=lerpf(color.x,tint_pair.x,style_mix)
	color.y=lerpf(color.y,tint_pair.y,style_mix)
	return color

func reset():
	exact=false
	style({},.0)
	prior.clear()
	last={}
	transition=0.
	dart_wait=.42
	jitter=Vector2.ZERO
	dart=Vector2.ZERO
	follow=Vector2.ZERO
	speaking=0.
	tongue.fill(0.)
	overlays={}
	overlay_time=.0
	overlay_amt=.0

func start_blend():
	if exact:return
	if not last.is_empty():
		prior=last.duplicate()
		transition=1.

func accent(values:Dictionary,seconds=1.2):
	overlays=values.duplicate()
	overlay_time=seconds
	overlay_amt=.0

static func apply(mesh:MeshInstance3D,k:int,v:float):
	if absf(mesh.get_blend_shape_value(k)-v)>.00001:mesh.set_blend_shape_value(k,v)

static func unitize(d:Dictionary,include:Callable):
	var total=.0
	for k in d:
		if include.call(k):total+=d[k]
	if total>1.00001:
		for k in d:
			if include.call(k):d[k]/=total

static func limit(d:Dictionary,keys:Array,cap=1.):
	var total=.0
	for k in keys:total+=d.get(k,.0)
	if total>cap:
		for k in keys:
			if k in d:d[k]*=cap/total

static func select(d:Dictionary,k:String,weight:float):
	if weight>.0001:d[k]=maxf(d.get(k,.0),clampf(weight,0.,1.))

func _look(a,w:Dictionary,dt):
	if exact or a.sleeping or styling.has("Gaze"):return
	# The shift precedes the final head orientation and has a shorter response
	# time. Occasional small saccades keep the direct gaze from looking frozen.
	dart_wait-=dt
	if dart_wait<=0.:
		dart_wait=a.seeded.randf_range(.62,2.31)
		if a.seeded.randf()<.43:dart=Vector2.ZERO
		else:dart=Vector2(a.seeded.randf_range(-.184,.184),a.seeded.randf_range(-.112,.112))
	jitter=jitter.lerp(dart,1.-exp(-dt*29.))
	var x=follow.x+jitter.x
	var y=follow.y+jitter.y+.043*sin(a.phase*2.14)
	if w.has("Dislike") or w.has("Shy") or w.has("Doubt"):x*=.16;y*=.24
	if a.now in ["Drink","Snack","Read","Whisk","Munch","WaterPlant","TeaSeat","MealSeat","ChooseBook"]:
		x*=.51;y=lerpf(y,.29,.76)
	select(w,"Look_L" if x>0 else "Look_R",minf(absf(x),.63))
	select(w,"LookDown" if y>0 else "LookUp",minf(absf(y),.50))

func _shutter(a,dt,weights):
	var amount=weights.get("Blink",0.)
	if exact:return amount
	a.eye_until-=dt
	if a.eye_until<-.192:
		if not double_blink and a.seeded.randf()<.139:
			double_blink=true
			a.eye_until=a.seeded.randf_range(.076,.152)
		else:
			double_blink=false
			a.eye_until=a.seeded.randf_range(2.25,5.66)
	if a.eye_until<0. and not a.sleeping:
		var t=-a.eye_until
		var blink=smoothstep(0.,.067,t)*(1.-smoothstep(.085,.192,t))
		amount=maxf(amount,blink)
	return amount

func _speech(a,dt,talking,pose:Dictionary):
	var on=a.voiced>=.0 and not a.sleeping and not exact
	var manual=not on and not exact and talking and not a.sleeping and a.now not in ["Talk","ChatSeat"]
	speaking=move_toward(speaking,1. if on or manual else .0,dt*(15. if on else 8.5))
	if speaking<.0001:return
	var amplitude=clampf(a.voiced,.0,1.) if on else (.15+.38*absf(sin(a.phase*11.51))+.083*cos(a.phase*15.53))
	var phonemes=a.viseme if on and a.viseme.size()==6 else PackedFloat32Array([.46,.17,.13,.24,.0,.0])
	var force=1.-exp(-dt*32.)
	if exact:force=1.
	for i in 6:
		var target=phonemes[i]*amplitude*(.99 if i in [1,4] else .856)
		if i==5:target=maxf(phonemes[5]*.74,.0)
		tongue[i]=lerpf(tongue[i],target,force)
	var close=clampf(.91-maxf(0.,amplitude-.5)*.11,.75,.93)*speaking
	if manual:close*=.75
	for k in pose:pose[k]*=1.-close
	for i in 6:
		var k=LIP[i]
		pose[k]=pose.get(k,.0)+tongue[i]*close
	select(pose,"SmileLip",maxf(.0,(.19-amplitude)*.53)*speaking)

func update(a,dt:float,talking:bool):
	a._remember()
	if a.face_left>0.:
		a.face_left-=dt
		if a.face_left<=0.:a.face_goal=0.
	var speed=7.1 if a.open_eyes else 10.8
	if a.face_goal<a.face_weight:speed*=.754
	a.face_weight=move_toward(a.face_weight,a.face_goal,dt*speed)
	var f=a.face_weight
	var t=smoothstep(.0,1.,f)
	var w={}
	for k in a.index:
		var val=lerpf(a.base_morph[a.index[k]],a.forced.get(k,.0),t)
		if val>.0001:w[k]=clampf(val,.0,1.)
	if transition>.0 and not exact:
		transition=maxf(0.,transition-dt*6.62)
		var m=smoothstep(0.,1.,transition)
		for k in w:w[k]*=1.-m
		for k in prior:w[k]=w.get(k,.0)+prior[k]*m
		if transition<=.0:prior.clear()
	if a.sleeping and a.relax>.715:w={"Sleep":1.}
	last=w.duplicate()
	if not overlays.is_empty():
		overlay_time-=dt
		overlay_amt=move_toward(overlay_amt,1. if overlay_time>0. else .0,dt*6.8)
		for k in overlays:
			if k in a.index:select(w,k,overlays[k]*overlay_amt)
		if overlay_amt<.00001 and overlay_time<=.0:overlays={}
	# Normalize mutually exclusive whole-face poses. Leave independent gaze,
	# blush and lip channels available. Full closures have no visible sliver.
	unitize(w,func(k):return not k in EXTRA and not k in LIP)
	limit(w,["Wet","Tears","Cry","Hurt","Sob"])
	limit(w,["BrowFrown","BrowSad","BrowUp"])
	limit(w,["Pout","Puff","Munch"])
	var closure=.0
	for key in CLOSED+WINK:closure+=w.get(key,.0)
	var shut=_shutter(a,dt,w)
	if not exact and closure>.80:
		var boost=lerpf(closure,1.,smoothstep(.77,.931,closure))/closure
		for key in CLOSED+WINK:
			if key in w:w[key]=minf(w[key]*boost,1.)
	if closure>.5:shut*=1.-smoothstep(.5,.901,closure)
	if "Blink" in w:w.erase("Blink")
	a.blink=shut
	var eye_pose=w.duplicate()
	var speech_pose=w.duplicate()
	_custom(w,eye_pose,speech_pose,dt)
	if shut>.0001:
		for k in eye_pose:eye_pose[k]*=1.-shut
		eye_pose["Blink"]=shut
	unitize(eye_pose,func(k):return k not in ["Look_L","Look_R","LookDown","LookUp","Wet","Tears","Glint","Blush","BrowUp","BrowSad","BrowFrown","Puff","SmileLip","Quiver","Purse"] and k not in LIP)
	_speech(a,dt,talking,speech_pose)
	unitize(speech_pose,func(k):return k not in ["Look_L","Look_R","LookDown","LookUp","Wet","Tears","Glint","Blush","BrowUp","BrowSad","BrowFrown","Blink_L","Blink_R","SmileLids","Puff"])
	# Preserve volume at the shared cheek edge when a viseme replaces the
	# mouth or a blink replaces the eyelid portion of a full expression.
	var bulk=w.get("Puff",.0)
	const CHEEKS=preload("res://actor/mio_colors.gd").BULK
	for k in CHEEKS:bulk+=CHEEKS[k]*w.get(k,.0)
	for group in [w,eye_pose,speech_pose]:group["Puff"]=clampf(bulk,.0,1.)
	_look(a,w,dt)
	limit(w,["Look_L","Look_R"])
	limit(w,["LookDown","LookUp"])
	for n in a.index:
		var i=a.index[n]
		apply(a.expression,i,clampf(w.get(n,.0),0.,1.))
		apply(a.lids,i,clampf(eye_pose.get(n,.0),0.,1.))
		apply(a.speech_mesh,i,clampf(speech_pose.get(n,.0),0.,1.))
	a._color_face()

