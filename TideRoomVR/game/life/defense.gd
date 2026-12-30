extends RefCounted
## A resident's protective responses. Input, anticipation, body pose and
## optional model selection have independent clocks. Nothing here gates
## the next incoming hit. No forces or motion are applied to the viewer.
const OPTIONS=["guard","curl","cry","angry","counter","retreat"]
const LABELS=["挡一下","蜷身护头","抹眼泪","生气跺脚","挥手挡回","退后躲开"]
const SPAN={"guard":1.62,"curl":2.67,"cry":3.38,"angry":2.04,"counter":1.75,"retreat":2.28}
const EMOTION={"guard":"Hurt","curl":"Sad","cry":"Cry","angry":"Angry","counter":"Angry","retreat":"Hurt"}
var serial=0
var pending=false
var active=false
var kind=""
var choice=""
var from_api=false
var incoming=Vector3.FORWARD
var where=Vector3.ZERO
var local=Vector3.FORWARD
var last_hand=-1
var local_side=1.
var force=.0
var elapsed=.0
var playing=false
var span=.0
var curl=.0
var cover=.0
var flinch=.0
var windup=.0
var push=.0
var cower=.0
var tremble=.0
var burst=false
var sent=false
var delay=.14
func tendency(g,n:int):
	if n==1:return "guard"
	if g.species:
		if n==2:return "curl"
		if n in [3,4]:return "cry"
		return ["retreat","cry","curl","guard"][posmod(n-5,4)]
	if n==2:return "angry"
	if n==3:return "counter"
	return ["retreat","counter","angry","curl","counter","cry"][posmod(n-4,6)]
func start(g,at,direction,power,hand,type,n):
	serial+=1
	pending=true
	active=true
	kind=type
	incoming=direction.normalized()
	where=at
	local=g.basis.inverse()*incoming
	last_hand=hand
	local_side=signf(g.sense.hit_side)
	force=power
	choice=tendency(g,n)
	from_api=false
	elapsed=.0
	playing=false
	sent=false
	burst=false
	delay=.117 if kind=="palm" else .146
	span=SPAN[choice]
func apply_choice(g,index,id):
	if not active or from_api or serial!=index or id not in OPTIONS or g.hold or g.sleeping_now() or g.sense.hit_age>4.25 or g.sense.wary<=.0:return false
	if g.phase in ["enter","leave"] or g.demonstration!="":return false
	from_api=true
	if id==choice:return true
	choice=id
	playing=false
	elapsed=.0
	delay=.0
	span=SPAN[id]
	# A later reply may change the response, never repeat a counter.
	burst=false
	return true
func _play(g):
	playing=true
	var emote=EMOTION[choice]
	g.respond(choice,span,emote,.927 if choice in ["cry","counter","angry"] else .743)
	if g.phase=="free":g.timer=maxf(g.timer,span+.339)
	if choice=="retreat" and g.dock_amount<.038:
		var direction=Vector2(incoming.x,incoming.z)
		if direction.length()<.19:direction=Vector2(g.position.x-g.director.eye.x,g.position.z-g.director.eye.z)
		g.sense.retreat+=direction.normalized()*.231*sqrt(g.height)
	if not g.species:
		match choice:
			"cry":g.actor.faces.accent({"Tears":.783,"Quiver":.701,"BrowSad":.43},2.761)
			"curl","retreat":g.actor.faces.accent({"Wet":.44,"Quiver":.312,"BrowSad":.354},1.885)
			"counter","angry":g.actor.faces.accent({"Puff":.48,"BrowFrown":.457},1.276)
func update(g,dt):
	if not active and maxf(cover,maxf(curl,flinch))<.0005:return
	if g.hold or g.sleeping_now() or g.demonstration!="":
		active=false
		pending=false
	var grounded=g.phase not in ["put","enter","leave"]
	if active and grounded:
		elapsed+=dt
		if elapsed>=delay and not playing:_play(g)
		if elapsed>=span+delay:active=false
	var t=maxf(.0,elapsed-delay)
	var pose=(1.-smoothstep(span*.69,span,t)) if active and grounded else .0
	var rise=smoothstep(.0,.245,t)*pose
	var kneel=rise*(.938 if choice=="curl" else .213 if choice=="cry" else .332 if choice=="retreat" else .0)
	var v=1.-exp(-dt*12.87)
	curl=lerpf(curl,kneel,v)
	cower=lerpf(cower,rise if choice=="cry" else .0,v)
	cover=lerpf(cover,rise if choice in ["guard","retreat","curl"] else .0,v)
	var rebound=g.sense.hit_age
	flinch=sin(PI*pow(smoothstep(.0,.416,rebound),.66))*(.641+.359*force) if grounded and active else .0
	tremble=(sin(24.8*t)*.58+sin(16.97*t)*.42)*maxf(curl,cower)
	var counter=pose if choice=="counter" else .0
	windup=lerpf(windup,(smoothstep(.0,.178,t)-smoothstep(.172,.32,t))*counter,1.-exp(-dt*31.))
	push=lerpf(push,(smoothstep(.174,.32,t)-smoothstep(.352,.768,t))*counter,1.-exp(-dt*38.))
	if counter>.0 and not sent and t>=.279:
		sent=true
		burst=true
	if active:
		g.sense.guard=maxf(g.sense.guard,pose*(.48 if choice=="counter" else .56 if choice=="guard" else .163))
		g.gaze=maxf(g.gaze,.69)

