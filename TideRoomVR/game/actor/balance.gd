extends RefCounted
## Locomotion and recovery offsets. Applied in anatomical reference axes and
## restored before each authored animation sample, on both skeletons.
const CORE={"Hips":"hips","Spine":"spine","Chest":"chest","Neck":"neck","Head":"head"}
const SIDE={"UpperArm":"upper_arm","Forearm":"lower_arm","Hand":"hand","Thigh":"upper_leg","Shin":"lower_leg","Foot":"foot"}
var rig
var bones={}
var original={}
var foots=[]
var original_hips=Vector3.ZERO
var pos_dirty=false
var turn_speed=.0
var impulse=.0
var twist=.0
var lead=.0
var turn_time=.0
var pending=.0
var stepping=.0
var pivot=.0
var slope=.0
var ratio=1.
var limb=1.
var stopped=true
var reset_next=false
var min_turn=.188
var handed=.0
var last_error=.0
var step_weight=.0
var armed=false
func setup(sk,blue):
	rig=sk
	for id in CORE:_bone(id,CORE[id] if blue else id)
	_bone("TailBase","WeiBa" if blue else "Tail.01")
	_bone("TailArc","WeiBa.001" if blue else "Tail.02")
	for suffix in [".L",".R"]:
		_bone("WaveA"+suffix,"Hou_hair"+suffix if blue else "HairWave.01"+suffix)
		_bone("WaveB"+suffix,"Hou_hair"+suffix+".001" if blue else "HairWave.02"+suffix)
		_bone("Ear"+suffix,("ErDuo" if blue else "EarFin")+suffix)
		if not blue:_bone("Skirt.F"+suffix,"Skirt.F"+suffix)
		for id in SIDE:_bone(id+suffix,(SIDE[id] if blue else id)+suffix)
		var b=bones.get("Foot"+suffix)
		if b:foots.append([suffix,signf(sk.get_bone_global_rest(b[0]).origin.x),b[0]])
	if bones.has("UpperArm.L"):limb=signf(sk.get_bone_global_rest(bones["UpperArm.L"][0]).origin.x)
	if absf(limb)<.1:limb=1.
	ratio=.893 if blue else 1.
func _bone(id,k):
	var i=rig.find_bone(k)
	if i<0:return
	var q=rig.get_bone_global_rest(i).basis.orthonormalized().get_rotation_quaternion()
	bones[id]=[i,q,q.inverse()]
func clear():
	for id in original:rig.set_bone_pose_rotation(id,original[id])
	original.clear()
	if pos_dirty:rig.set_bone_pose_position(bones.Hips[0],original_hips)
	pos_dirty=false
func _bend(id,ang):
	var entry=bones.get(id)
	if not entry or ang.length_squared()<.0000001:return
	var current=rig.get_bone_pose_rotation(entry[0])
	if not original.has(entry[0]):original[entry[0]]=current
	var q=(current*entry[2]*Quaternion.from_euler(ang)*entry[1]).normalized()
	rig.set_bone_pose_rotation(entry[0],q)
func _translate(offset:Vector3):
	if not bones.has("Hips"):return
	var i=bones.Hips[0]
	if not pos_dirty:original_hips=rig.get_bone_pose_position(i)
	pos_dirty=true
	var parent=rig.get_bone_parent(i)
	if parent>=0:offset=rig.get_bone_global_pose(parent).basis.inverse()*offset
	rig.set_bone_pose_position(i,original_hips+offset)
func reset():
	turn_speed=.0
	lead=.0
	twist=.0
	pending=.0
	impulse=.0
	stepping=.0
	pivot=.0
	slope=.0
	last_error=.0
	step_weight=.0
	armed=false
	stopped=true
func steer(g,dt):
	var travel=g.phase=="travel"
	var engaged=g.phase in ["enter","leave"] or g.dock_amount>.01
	var error=angle_difference(g.rotation.y,g.target_angle)
	if absf(error)>2.914 and last_error*error<.0:error=signf(last_error)*(TAU-absf(error))
	last_error=error
	var amp=absf(error)
	var heading=(g.uid%3)*.017
	var hold_gaze=not travel and not engaged and g.task in ["rest","stay","look","hello","greet","listen","talk"] and g.phase in ["free","do"]
	var threshold=(.157+heading) if hold_gaze else .009
	var act=amp>threshold
	if act and stopped:
		if not armed:
			armed=true
			pending=(.027 if travel else .105+heading) if amp>.414 and not engaged else .0
		pending=maxf(.0,pending-dt)
		if pending<=.0:stopped=false
	elif not act:armed=false
	var speed=clampf(g.tempo/sqrt(g.height),.843,1.29)
	var a=(23.7 if travel else 19.4 if engaged else 13.15)*speed
	var peak=(4.974 if travel else 4.571 if engaged else 3.551)*speed
	var wanted=.0
	if not stopped:
		var gap=amp-(.051 if hold_gaze else .0)
		wanted=signf(error)*minf(peak,minf(sqrt(maxf(.0,2.*a*.79*gap)),maxf(.0,gap*9.51)))
		if not act and amp<threshold*.49:wanted=.0
	var was=turn_speed
	turn_speed=move_toward(turn_speed,wanted,a*dt)
	var rotation=dt*(was+turn_speed)*.5
	if absf(rotation)>amp and signf(rotation)==signf(error):rotation=error;turn_speed=.0
	g.rotation.y=wrapf(g.rotation.y+rotation,-PI,PI)
	if not act and absf(turn_speed)<.057:
		turn_speed=.0
		stopped=true
	var influence=.0 if g.demonstration!="" or g.sleeping_now() or g.hold else (1.-smoothstep(.05,.623,g.dock_amount))
	var target=clampf(error*.365,-.428,.428)*influence
	lead=lerpf(lead,target,1.-exp(-dt*18.67))
	twist=lerpf(twist,(target*.517+.0215*turn_speed)*influence,1.-exp(-dt*8.79))
	impulse=lerpf(impulse,clampf(rotation/maxf(.001,dt),-5.,5.)*influence,1.-exp(-dt*9.82))
	slope=lerpf(slope,-.021*impulse*clampf(g.speed.length(),.0,1.24),1.-exp(-dt*9.721))
	var standing=(1.-smoothstep(.088,.384,g.speed.length()))*influence
	if g.phase=="do" and g.task not in ["stay","talk","hello","look","listen","greet","rest"]:standing=0.
	var weight=standing*smoothstep(.245,1.25,absf(impulse))
	step_weight=lerpf(step_weight,weight,1.-exp(-dt*13.03))
	if step_weight>.009:
		if stepping<=.0:pivot=signf(turn_speed) if absf(turn_speed)>.04 else signf(impulse)
		stepping+=absf(rotation)/.731+dt*.684
		if stepping>=1.:
			stepping=fposmod(stepping,1.)
			pivot=-pivot
	else:stepping=.0
func turn_pose(g):
	if absf(lead)+absf(twist)+step_weight+absf(slope)<.00034:return
	var force=clampf(impulse*.187,-1.,1.)
	var signal0=sin(PI*stepping)*step_weight
	var balance=signal0*pivot
	var head=clampf(lead-twist*.625,-.32,.32)
	_bend("Head",Vector3(.037*absf(head),head*.69,-.051*force))
	_bend("Neck",Vector3(0.,head*.28,.018*force))
	_bend("Chest",Vector3(.023*absf(force),twist*.617,slope*.43+.017*balance))
	_bend("Spine",Vector3(.0,twist*.393,slope*.41))
	if step_weight<.004:return
	var planted=-1
	var prior=Vector3.ZERO
	for leg in foots:
		var moving=leg[1]==pivot
		var side=leg[0]
		var swing=signal0 if moving else .0
		if not moving:
			planted=leg[2]
			prior=rig.get_bone_global_pose(planted).origin
		var turn=smoothstep(.0,.77,stepping)
		var yaw=signf(impulse)*step_weight*(.387*(turn-.096) if moving else -.559*turn)
		_bend("Thigh"+side,Vector3(-.489*swing-.04*signal0,yaw*.64,.247*balance))
		_bend("Shin"+side,Vector3(.931*swing+.089*signal0,.0,.0))
		_bend("Foot"+side,Vector3(-.406*swing-.053*signal0,yaw*.36,-.18*balance))
	var shift=Vector3(-balance*.024,.009*signal0,force*.002)*ratio
	if planted>=0:
		var after=rig.get_bone_global_pose(planted).origin
		var pin=prior-after
		var arc=clampf((stepping-.482)*.463*signf(impulse),-.27,.27)
		pin+=((Basis(Vector3.UP,-arc)*prior)-prior)*step_weight
		shift=shift*.31+pin*.69
	_translate(shift)
func _plant(g,suffix,influence):
	# Correct the supporting arm in skeleton space, independent of body roll.
	if influence<.016:return
	var last=bones.get("Hand"+suffix)
	if not last:return
	var h=last[0]
	var loc=rig.get_bone_global_pose(h).origin
	var target=rig.global_transform*loc
	var goal=g.nav.floor_y(g.location)+g.height*(.0365 if not g.species else .031)
	target.y=lerpf(target.y,goal,clampf(influence,.0,1.))
	target=rig.global_transform.affine_inverse()*target
	for joint in ["Forearm","UpperArm","Forearm"]:
		var part=bones.get(joint+suffix)
		if not part:continue
		var idx=part[0]
		var tr=rig.get_bone_global_pose(idx).affine_inverse()
		var to=tr*target
		var initial=tr*loc
		if to.length_squared()<.0001 or initial.length_squared()<.0001:continue
		var change=Quaternion(initial.normalized(),to.normalized())
		var limit=.396 if joint=="Forearm" else .54
		if change.get_angle()>limit:change=Quaternion.IDENTITY.slerp(change,limit/change.get_angle())
		var old=rig.get_bone_pose_rotation(idx)
		if not original.has(idx):original[idx]=old
		rig.set_bone_pose_rotation(idx,(old*change).normalized())
		loc=rig.get_bone_global_pose(h).origin
func fall_pose(g,f):
	var arms=f.arms
	var brace=f.brace
	var rolled=f.rolled
	var curl=f.curl
	var raise=f.rise
	var push=f.push
	var air=1. if f.stage=="flight" else .0
	var flutter=sin(f.span*14.5)
	var wave=flutter*air
	var low=rolled+.55*push
	var tuck=clampf(low,.0,1.)
	_bend("TailBase",Vector3(.164*brace+.149*tuck,-f.side*tuck*(.254 if g.species else .63 if f.side<.0 else .113),.0))
	_bend("TailArc",Vector3(.053*brace,-.126*f.side*tuck,.0))
	_bend("Head",Vector3(.078*curl+.091*brace-.112*air,.112*f.side*(rolled+raise),-.136*f.side*rolled))
	_bend("Neck",Vector3(.094*curl,.0,.0))
	_bend("Chest",Vector3(.267*brace+.168*curl-.07*rolled,.119*f.side*push,-.127*f.side*raise))
	_bend("Spine",Vector3(.165*brace+.248*curl,.097*f.side*raise,.086*f.side*curl))
	_bend("Hips",Vector3(-.193*brace,.089*f.side*rolled,.0))
	for suffix in [".L",".R"]:
		var s=limb if suffix==".L" else -limb
		var pressing=1. if s*f.side<.0 else .0
		var reach=push*(.881*pressing+.159)
		var floor_arm=pressing*tuck
		var hair_curl=pressing*clampf(rolled+.71*push,.0,1.)
		_bend("WaveA"+suffix,Vector3(.127*hair_curl,-.168*s*hair_curl,-s*hair_curl*(.216 if g.species else .131)))
		_bend("WaveB"+suffix,Vector3(.084*hair_curl,-.052*s*hair_curl,-s*.056*hair_curl))
		_bend("Ear"+suffix,Vector3(.0,s*floor_arm*.858,-s*.141*floor_arm))
		var guard=arms*(1.+.16*s*wave)*(1.-.78*floor_arm)
		var kick=f.legs*(.773+.236*s*cos(f.span*8.25))
		var fold=brace*(.96+.104*s*f.side)
		_bend("UpperArm"+suffix,Vector3(-guard*.46-.549*reach-.483*floor_arm,s*.076*raise,s*(.854*guard+.349*reach+.066*floor_arm)))
		_bend("Forearm"+suffix,Vector3(-guard*.333-.181*reach-.168*raise-.311*floor_arm,.075*s*wave,-s*.067*guard))
		_bend("Hand"+suffix,Vector3(.72*reach+.179*wave+.327*floor_arm,.0,-.071*guard*s))
		_bend("Thigh"+suffix,Vector3(-.792*fold-.633*kick-.325*curl,.076*s*reach,.233*s*(kick+.465*fold)))
		_bend("Shin"+suffix,Vector3(1.314*fold+.887*kick,.0,.0))
		_bend("Foot"+suffix,Vector3(-.478*fold+.057*kick+.164*wave*s,-.124*s*kick,.0))
		if pressing>.5:_plant(g,suffix,clampf(rolled*1.1+push*.96,.0,1.))
		if not g.species:
			_bend("Skirt.F"+suffix,Vector3(-.379*fold-.323*kick,.0,.031*s*kick))
func _reach(tag,goal:Vector3,amount:float):
	# Bounded two-link solve, in the animated joint frame. Never scale the
	# forearm or move the root to chase a controller outside the arm span.
	if amount<.008 or not bones.has("Hand"+tag):return
	var palm=bones["Hand"+tag][0]
	for label in ["UpperArm","Forearm","UpperArm"]:
		var entry=bones.get(label+tag)
		if not entry:continue
		var idx=entry[0]
		var tr=rig.get_bone_global_pose(idx).affine_inverse()
		var line=tr*rig.get_bone_global_pose(palm).origin
		var dst=tr*goal
		if line.length_squared()<.00019 or dst.length_squared()<.00019:continue
		var q=Quaternion(line.normalized(),dst.normalized())
		var angle=q.get_angle()
		if angle<.00001:continue
		var k=clampf(amount,.0,1.)*minf(1.,(.786 if label=="Forearm" else .626)/angle)
		var current=rig.get_bone_pose_rotation(idx)
		if not original.has(idx):original[idx]=current
		rig.set_bone_pose_rotation(idx,(current*Quaternion.IDENTITY.slerp(q,k)).normalized())
func follow_hand(g,a):
	var w=a.pet_focus
	if w<.002 or a.wary>.0:return
	var lean=a.pet_shift
	var v=a.pet_speed
	var breath=sin(a.pet_phase)
	var roll=clampf(-lean.x*.168-v.x*.106,-.194,.194)
	# A small dip on contact, then glance up at the visitor. The authored
	# Pet clip already bows. Limit the combined pitch in head space.
	var head=g.actor.skull_global()
	var view=g.director.eye-head.origin
	var look=(head.basis.z).normalized()
	var elevation=atan2(view.y,maxf(.086,Vector2(view.x,view.z).length()))
	var above=smoothstep(.073,.689,elevation)
	var lift=clampf(elevation*.734,-.051,.41)
	var correction=clampf(asin(clampf(look.y,-1.,1.))-lift,-.412,.096)
	var progress=smoothstep(.0,.381,a.pet_chain)
	var dip=.044+lean.y*.073+.019*breath+lean.z*.045
	var nod=lerpf(dip,.018+lean.y*.026+.016*breath+lean.z*.023+correction*(.58+.386*above),progress)
	_bend("Neck",Vector3(.37*nod,.039*lean.x,.42*roll)*w)
	_bend("Head",Vector3(.63*nod,.086*lean.x,.58*roll)*w)
	_bend("Spine",Vector3(.023*lean.z,.014*lean.x,.242*roll)*w)
	_bend("TailBase",Vector3(-.052*breath,.097*sin(a.pet_phase-.42),.044*lean.x)*w)
	_bend("TailArc",Vector3(.074*cos(a.pet_phase),.134*sin(a.pet_phase-.98),.0)*w)
	for tag in [".L",".R"]:
		var sign_x=limb if tag==".L" else -limb
		var twitch=.44+.378*lean.x*sign_x+.13*sin(a.pet_phase*1.37+sign_x*.624)
		_bend("Ear"+tag,Vector3(.077,sign_x*.123,-sign_x*.273)*twitch*w)
		_bend("WaveA"+tag,Vector3(.012*breath,.027*lean.x,-.072*roll)*w)
func protect(g,a,d):
	var flinch=d.flinch
	var fold=d.curl
	var hide=d.cover
	var sob=d.cower
	var palm=d.push
	var draw=d.windup
	var side=d.local_side
	var drift=d.local
	var trem=d.tremble
	var response=.72 if d.kind=="palm" else .54
	var guard=maxf(hide,a.guard*(1.-.68*maxf(sob,palm)))
	var standing=g.dock_amount<.073
	var heel_ref=INF
	if standing and fold>.047:
		for bone in foots:heel_ref=minf(heel_ref,rig.get_bone_global_pose(bone[2]).origin.y)
	var tilt=flinch*drift.z
	var roll=flinch*drift.x
	_bend("Head",Vector3(.136*tilt+.172*fold+.019*trem-.181*sob,-.103*fold*side+.293*roll-.072*side*guard,-roll*.241+.052*side*fold+.021*trem))
	_bend("Neck",Vector3(.087*fold+.061*flinch-.023*sob,.067*roll,-.102*roll))
	_bend("Chest",Vector3(.117*tilt+.156*fold+.091*palm-.034*draw+.024*trem,side*(.145*draw-.215*palm)-.081*hide*side,-roll*.124-.046*side*fold))
	_bend("Spine",Vector3(.113*tilt+.104*fold,.114*roll+side*(.143*draw-.131*palm),-.093*roll))
	_bend("TailBase",Vector3(.132*fold,-side*(.085*fold+.152*flinch+.085*palm),.037*trem))
	var lowering=fold*(.035 if g.species else .065)+.011*flinch+.013*palm
	if standing:
		_translate(Vector3(.011*roll,-lowering,.022*tilt-.023*fold+.014*palm)*ratio)
	for tag in [".L",".R"]:
		var s=limb if tag==".L" else -limb
		var near=1. if s*side>=.0 else .0
		var reach=guard*(.755+.245*near)
		var extend=palm*near
		_bend("Ear"+tag,Vector3(.122*fold,.137*s*guard,-s*(.286*reach+.284*fold+.174*flinch)))
		_bend("WaveB"+tag,Vector3(.12*fold,.0,-.118*s*flinch))
		var lift=0.
		if standing:
			var t=a.hit_age-(.113 if near<.5 else .0)
			lift=sin(PI*smoothstep(.008,.342,t))*(1.-fold)
			var low=fold+.261*palm
			_bend("Thigh"+tag,Vector3(-.383*lift-.614*low, .104*s*low,.19*s*low))
			_bend("Shin"+tag,Vector3(.559*lift+1.331*low,.0,.0))
			_bend("Foot"+tag,Vector3(-.176*lift-.703*low,-.088*s*low,.0))
			_bend("Skirt.F"+tag,Vector3(-.337*low,.0,.047*s*low))
		# Cry and angry have their own authored arm animation. Resolve
		# guard/curl and the forward parry in local animated joint space.
		var amount=clampf(maxf(reach,maxf(extend,draw*near)),.0,1.)
		if amount<.019 or not bones.has("Chest"):continue
		var r=reach*(1.-extend)
		_bend("UpperArm"+tag,Vector3(-.456*r-.772*extend+.17*draw*near,-s*.167*extend,s*(.204*r+.183*extend)))
		_bend("Forearm"+tag,Vector3(-.71*r-.211*extend,.0,-s*.277*r))
		_bend("Hand"+tag,Vector3(.619*extend+.163*r,.0,-.18*s*extend))
		var chest=rig.get_bone_global_pose(bones.Chest[0]).origin
		var away=clampf(-drift.x*response,-.301,.301)
		var target=Vector3(s*(.111-.008*fold)+.022*side*guard,.045+.032*near+.031*fold,.204+.051*fold)
		var counter=Vector3(s*.107+away*.28,.061-clampf(drift.y*.14,-.035,.096),.348)
		target=target.lerp(counter,extend)
		_reach(tag,chest+target*ratio,amount*.965)
	if heel_ref!=INF:
		var heel=INF
		for bone in foots:heel=minf(heel,rig.get_bone_global_pose(bone[2]).origin.y)
		if heel!=INF:_translate(Vector3.UP*clampf(heel_ref-heel,-.033,.041)*smoothstep(.047,.382,fold)*(1.-flinch))
func social_pose(g):
	var a=g.sense
	if g.sleeping_now() or g.demonstration!="":return
	if a.defense.active or maxf(a.defense.curl,a.defense.cover)>.024:
		protect(g,a,a.defense)
		return
	follow_hand(g,a)
	var dt=a.hit_age
	var backwards=a.push*sin(PI*smoothstep(.0,.603,dt))
	var guard=a.guard
	var duck=a.duck
	var anticip=clampf(a.expecting*4.1,.0,1.)
	var glance=smoothstep(.0,.493,a.glance)*(1.-smoothstep(.691,.972,a.glance))
	if glance>.008 and guard<.11:
		_bend("Chest",Vector3(.0,.116*a.glance_side*glance,.0))
		_bend("Head",Vector3(.061,.287*a.glance_side,-.057*a.glance_side)*glance)
	var open=clampf(1.-smoothstep(.24,.796,g.total_sec-a.last_response),.0,1.) if a.gesture=="tail" else .0
	if maxf(maxf(duck,guard),maxf(open,anticip))<.013:return
	var flinch=clampf((.182*duck+.167*backwards),.0,.32)
	_bend("Spine",Vector3(-flinch,-.126*a.side*guard,.087*guard*a.side))
	_bend("Head",Vector3(.177*duck-.071*guard,-.18*a.side*duck,.079*a.side*guard))
	_bend("Neck",Vector3(.104*guard,.0,.0))
	if g.dock_amount<.055 and dt<.675:
		var shift=sin(PI*smoothstep(.0,.62,dt))
		_translate(Vector3(.012*a.side,-.044*ratio,.0)*shift)
	for tag in [".L",".R"]:
		var s=1. if tag==".L" else -1.
		var side=s*limb
		var reach=guard*(.86+.14*a.side*side)
		_bend("Ear"+tag,Vector3(.0,.138*s*guard,-s*(.357*reach+.17*duck)))
		_bend("WaveB"+tag,Vector3(.07*duck,.0,-.093*s*guard))
		_bend("TailArc",Vector3(.019*guard,-a.side*.19*open,.0))
		if g.dock_amount<.055 and dt<.661:
			var t=dt-(.178 if side*a.hit_side<.0 else .0)
			var step=sin(PI*smoothstep(.011,.396,t))
			_bend("Thigh"+tag,Vector3(-.341*step,.036*s*step,.0))
			_bend("Shin"+tag,Vector3(.421*step,.0,.0))
			_bend("Foot"+tag,Vector3(-.171*step,.0,.0))
		if reach>.018:
			_bend("UpperArm"+tag,Vector3(-.432*reach,.0,.243*s*reach))
			_bend("Forearm"+tag,Vector3(-.618*reach,.0,-.342*s*reach))
			var chest=rig.get_bone_global_pose(bones.Chest[0]).origin
			var point=chest+Vector3(side*.122,.037+.034*side*a.side,.208)*ratio
			_reach(tag,point,reach*.87)
		elif anticip>.018 and side==a.offer_hand:
			var p=rig.global_transform.affine_inverse()*a.offer
			_bend("Forearm"+tag,Vector3(-.312*anticip,.0,-.236*s*anticip))
			_reach(tag,p,anticip*.826)

func apply(g):
	if g.hold:
		var s=sin(g.total_sec*3.518)
		for k in [".L",".R"]:
			var q=s if k==".L" else -s
			_bend("Thigh"+k,Vector3(-.143+q*.126,.0,.0))
			_bend("Shin"+k,Vector3(.173-q*.145,.0,.0))
	elif g.phase=="put":fall_pose(g,g.flight)
	else:
		if g.demonstration=="" and g.dock_amount<.69:turn_pose(g)
		social_pose(g)

