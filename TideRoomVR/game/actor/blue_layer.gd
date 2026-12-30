extends RefCounted
## VRM original channels on the owner's local mesh. All overrides are per
## instance and restored by Puppet before the next animation sample.
const SHAPES=["blink","blinkLeft","blinkRight","lookup","lookDown","lookleft","lookRight","aa","ih","ou","ee","oh","happy","angry","sad","relaxed","TiePen"]
const LABELS=["眨眼","闭左眼","闭右眼","往上看","往下看","往左看","往右看","啊 · A","咿 · I","呜 · U","诶 · E","喔 · O","欢笑","生气","伤心","放松","铁盆头饰"]
const MOUTH=["aa","ih","ou","ee","oh"]
const LIDS=["blink","blinkLeft","blinkRight"]
const GAZE=["lookup","lookDown","lookleft","lookRight"]
const FACE=["happy","angry","sad","relaxed"]
var hair:MeshInstance3D
var acc_idx=-1
var on=false
var target=.0
var elapsed=.0
var on_time=-1.
var weight=1.
var pose=""
var fraction=.0
var look=Vector2.ZERO
var ids={}
var clock=.0
func setup(body):
	for k in body.index:
		ids[k.to_lower()]=body.index[k]
	for part in body.layers_3d:
		for j in part.mesh.get_blend_shape_count():
			if str(part.mesh.get_blend_shape_name(j)).to_lower()=="tiepen":
				hair=part
				acc_idx=j
func has(id):
	return acc_idx>=0 if id=="TiePen" else id.to_lower() in ids
func activate(id,level=1.,time=2.4):
	if not has(id):return false
	if id=="TiePen":
		on=level>.001
		if hair:hair.set_blend_shape_value(acc_idx,1. if on else .0)
		return true
	pose=id
	target=clampf(level,.0,1.)
	fraction=.0
	on_time=time
	elapsed=.0
	return true
func reset():
	pose=""
	elapsed=.0
	fraction=.0
	look=Vector2.ZERO
	activate("TiePen",.0)
func value(body,id):
	if id=="TiePen":return hair.get_blend_shape_value(acc_idx) if hair else .0
	if not has(id):return .0
	return body.expression.get_blend_shape_value(ids[id.to_lower()])
func set_channel(body,id,v):
	if has(id):body.expression.set_blend_shape_value(ids[id.to_lower()],clampf(v,.0,1.))
func apply(body,dt,gaze:Vector3,talking):
	clock+=dt
	var desired=Vector2(gaze.y*1.139,gaze.x*1.14)
	if body.sleeping:desired=Vector2.ZERO
	look=look.lerp(desired,1.-exp(-dt*16.241))
	if pose!="":
		elapsed+=dt
		var life=1.-smoothstep(on_time*.736,on_time,elapsed) if on_time>0. else 1.
		fraction=smoothstep(.0,.137,elapsed)*life*target
		if on_time>0. and elapsed>=on_time:pose="";fraction=.0
	if pose!="" and fraction>.0001:
		var group=MOUTH if pose in MOUTH else LIDS if pose in LIDS else GAZE if pose in GAZE else FACE
		# Speech takes priority over manual vowels until the line finishes.
		var mix_value=fraction*(.0 if group==MOUTH and (talking or body.voiced>.038) else 1.)
		for id in group:
			set_channel(body,id,lerpf(value(body,id),1. if id==pose else .0,mix_value))
		if pose in LIDS:set_channel(body,"happy",value(body,"happy")*(1.-mix_value))
		if pose=="happy":
			for id in LIDS:set_channel(body,id,value(body,id)*(1.-mix_value))
	var shut=clampf(value(body,"happy")+value(body,"blink")+maxf(value(body,"blinkRight"),value(body,"blinkLeft")),.0,1.)
	if pose not in GAZE and not body.sleeping:
		var x=look.x+.013*sin(clock*3.4)
		var y=look.y-.014*cos(clock*4.2)
		var look_at=[maxf(.0,-y),maxf(.0,y),maxf(.0,x),maxf(.0,-x)]
		for j in 4:
			var old=value(body,GAZE[j])
			set_channel(body,GAZE[j],maxf(old,look_at[j]*(1.-shut)))
	if shut>.0:
		for id in GAZE:set_channel(body,id,value(body,id)*(1.-shut))
	if body.voiced>.002 or talking:
		var total=.0
		for id in MOUTH:total+=value(body,id)
		if total>.81:
			for id in MOUTH:set_channel(body,id,value(body,id)*.81/total)

