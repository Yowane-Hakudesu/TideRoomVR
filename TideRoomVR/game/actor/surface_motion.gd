extends RefCounted
## Local, damped, pose-relative secondary motion. Each hand supplies a target
## offset, not an impulse every frame. The two hands can drive different
## chains on the same rig. No deformation or metadata is written to the VRM.
const HAIR=["fringe","temple","crown","curl","strand","back","crest","lace"]
var head_id=-1
var head_inverse:Transform3D
var root_head:Transform3D
var rig:Skeleton3D
var blue=false
var drive=[{},{}]
var layout={}
var active={}
var original={}
var last_peak=.0
var peak_name=""
var max_angular=.0
var local_contacts=0
func chain(key,names,gains,limit=.22,freq=18.):
	var links=[]
	for j in names.size():
		var id=rig.find_bone(names[j])
		if id>=0:links.append([id,gains[j],limit,freq])
	if not links.is_empty():layout[key]=links
func setup(s:Skeleton3D,alternate):
	rig=s
	blue=alternate
	head_id=rig.find_bone("head" if blue else "Head")
	head_inverse=rig.get_bone_global_rest(head_id).affine_inverse()
	if blue:
		chain("crest",["DaiMao","DaiMao.001","DaiMao.002","DaiMao.003","DaiMao.004"],[.19,.22,.29,.41,.42],.231,19.)
		chain("fringe",["LiuHai","LiuHai.001","LiuHai.002"],[.148,.214,.254],.12,20.)
		chain("back",["Hou_hair","Hou_hair.001","Hou_hair.002"],[.209,.396,.578],.224,13.676)
		chain("tail",["WeiBa","WeiBa.001","WeiBa.002","WeiBa.003"],[.17,.28,.364,.286],.215,14.)
		chain("apron",["Z_QunZi","Z_QunZi.001","Z_QunZi.002"],[.24,.267,.398],.158,19.)
	else:
		chain("crest",["Ahoge.01","Ahoge.02","Ahoge.03"],[.29,.454,.536],.312,20.)
		chain("fringe",["Fringe","FringeTip"],[.267,.412],.156,20.)
		chain("back",["HairBack.01","HairBack.02","HairBack.03"],[.201,.431,.574],.226,13.41)
		chain("tail",["Tail.01","Tail.02","Tail.03","Tail.04"],[.183,.28,.371,.337],.217,13.)
		chain("apron",["Skirt.F","Skirt.FL","Skirt.FR"],[.434,.27,.27],.161,17.)
		chain("bow",["Bow.Neck"],[.611],.22,23.)
		chain("fluke",["Tail.03","Tail.04","Fluke.Dorsal","Fluke.Outer"],[.144,.259,.624,.526],.324,14.)
	for side in [".L",".R"]:
		if blue:
			chain("fin"+side,["ErDuo"+side,"ErDuo"+side+".001","ErDuo"+side+".002"],[.162,.398,.481],.292,17.)
			chain("ribbon"+side,["ErDuo"+side,"ErDuo"+side+".001"],[.266,.39],.224,19.)
			chain("curl"+side,["FaBing"+side,"FaBing"+side+".001","FaBing"+side+".002"],[.214,.335,.514],.26,16.1)
			chain("temple"+side,["LiuHai"+side,"LiuHai"+side+".001","LiuHai"+side+".002"],[.187,.221,.342],.157,18.7)
			chain("strand"+side,["Hou_hair"+side,"Hou_hair"+side+".001","Hou_hair"+side+".002"],[.237,.433,.58],.281,13.953)
			chain("fluke"+side,["WeiBa.003","WeiBa"+side,"WeiBa"+side+".001","WeiBa"+side+".002"],[.235,.379,.494,.43],.253,15.)
			chain("skirt"+side,["QunZi"+side,"QunZi"+side+".001","Q_QunZi"+side,"H_QunZi"+side],[.339,.393,.244,.194],.163,17.)
		else:
			chain("fin"+side,["EarFin"+side,"EarFinTip"+side],[.384,.714],.356,16.)
			chain("ribbon"+side,["Ribbon"+side,"Ribbon.Tail"+side],[.471,.678],.35,21.)
			chain("curl"+side,["Curl.01"+side,"Curl.02"+side],[.378,.684],.32,15.)
			chain("temple"+side,["Bangs"+side,"Temple"+side,"TempleTip"+side],[.149,.23,.396],.176,19.)
			chain("strand"+side,["HairWave.01"+side,"HairWave.02"+side,"HairWave.03"+side,"HairInner.02"+side],[.202,.418,.566,.254],.274,14.152)
			chain("lace"+side,["Lace.Crest"+side,"Lace.Flank"+side],[.286,.466],.145,24.)
			chain("skirt"+side,["Skirt"+side,"Skirt.F"+side.right(1),"Skirt.B"+side.right(1)],[.491,.346,.312],.18,17.)
		if blue:layout["lace"+side]=layout["temple"+side]
		var arm=("upper_arm" if blue else "UpperArm")+side
		var elbow=("lower_arm" if blue else "Forearm")+side
		var wrist=("hand" if blue else "Hand")+side
		chain("palm"+side,[arm,elbow,wrist],[.212,.412,.377],.229,19.)
		chain("cuff"+side,[arm,elbow],[.192,.344],.215,19.)
		chain("sleeve"+side,[arm,elbow],[.219,.166],.19,21.)
		chain("crown"+side,["Hou_hair"+side,"LiuHai"+side] if blue else ["HairWave.01"+side,"Bangs"+side,"Lace.Crest"+side],[.124,.097,.157],.106,16.)
func clear_offsets():
	for i in original:rig.set_bone_pose_rotation(i,original[i])
	original.clear()
func reset():
	clear_offsets()
	active.clear()
	for d in drive:d.clear()
func apply_input(i,part,s,at,offset:Vector3,velocity:Vector3,depth:float,normal:Vector3,pin=false):
	var d=drive[i]
	d.clear()
	var key=part+(".L" if s>=.0 else ".R")
	var row=layout.get(key,layout.get(part,[]))
	if row.is_empty():return
	var inv=rig.global_transform.affine_inverse()
	var where=inv*at
	var is_hair=part in HAIR
	var delta=offset.limit_length(.143 if pin else .078)*(.915 if pin else .512)
	var contact=inv.basis*(velocity.limit_length(1.06)*.055-normal*minf(.03,depth*.48))
	if part in ["fin","ribbon"] or is_hair:
		# 'offset' is local to the skull whereas the velocity is world
		# space. Mixing these made a tilted head bend the wrong way.
		root_head=rig.get_bone_global_pose(head_id)*head_inverse
		delta=root_head.basis*delta
	delta+=contact
	if part in ["apron","skirt"]:
		delta.y=clampf(delta.y,-.012,.019)
		delta.z=maxf(-.017,delta.z)
	if is_hair:
		var inv_head=root_head.basis.orthonormalized().transposed()
		var local=inv_head*delta
		if part in ["fringe","temple"]:
			# Inward pressure turns into a lateral parting at the brow.
			var pressure=clampf(-local.z,.0,.066)
			var sign_side=clampf(s*3.,-1.,1.)
			local.x+=sign_side*pressure*.427
			local.y+=pressure*.225
			local.z=maxf(-.0035,local.z)
		elif part in ["crown","lace"]:
			local.y=maxf(-.021,local.y)
		delta=root_head.basis*local
		_desire(d,row,where,delta,1.,true)
		var suffix=".L" if s>=.0 else ".R"
		# A brushing finger spans adjoining locks. Interpolate across
		# part boundaries rather than abruptly transferring all motion.
		var falloff=smoothstep(.0,.844,absf(s))
		match part:
			"fringe":
				_desire(d,layout["temple"+suffix],where,delta,.08+.617*falloff,true)
			"temple","curl":
				_desire(d,layout["fringe"],where,delta,.47*(1.-falloff),true)
				_desire(d,layout[("curl" if part=="temple" else "temple")+suffix],where,delta,.353,true)
				_desire(d,layout["strand"+suffix],where,delta,.201,true)
			"crown","lace":
				_desire(d,layout["fringe"],where,delta,.547*(1.-falloff*.584),true)
				_desire(d,layout["crest"],where,delta,.492*(1.-falloff),true)
				_desire(d,layout["temple"+suffix],where,delta,.571,true)
				_desire(d,layout["strand"+suffix],where,delta,.419,true)
				_desire(d,layout["back"],where,delta,.399,true)
			"strand":_desire(d,layout["back"],where,delta,.35,true)
			"back":
				_desire(d,layout["strand"+suffix],where,delta,.271+.325*falloff,true)
				_desire(d,layout["strand"+(".R" if s>=.0 else ".L")],where,delta,.29*(1.-falloff),true)
	else:_desire(d,row,where,delta,1.,false)
	local_contacts+=1
func _desire(d,row,where:Vector3,delta:Vector3,scale:float,hair:bool):
	if scale<=.002:return
	for index in row.size():
		var link=row[index]
		var j=link[0]
		var b=rig.get_bone_global_pose(j)
		var r=where-b.origin
		var axis=r.cross(delta)/maxf(.0064,r.length_squared())
		var add=(axis*(link[1]*scale)).limit_length(link[2])
		if add.length_squared()<.0000007:continue
		d[j]=(d.get(j,Vector3.ZERO)+add).limit_length(link[2])
		var f:float=link[3]
		if hair:
			var age=float(index)/maxf(1.,row.size()-1.)
			f*=1.238-.445*age
		if not active.has(j):active[j]=[Vector3.ZERO,Vector3.ZERO,link[2],f,hair,Vector3.ZERO]
		else:
			active[j][2]=maxf(active[j][2],link[2])
			active[j][3]=lerpf(active[j][3],f,.29)
func solve(dt:float):
	if active.is_empty():return
	var slices=clampi(ceili(dt/.0093),1,9)
	var h=minf(dt,.075)/slices
	var done=[]
	for i in active:
		var data=active[i]
		var pos:Vector3=data[0]
		var speed:Vector3=data[1]
		var bound=data[2]
		var f=data[3]
		var goal=Vector3.ZERO
		for d in drive:
			if d.has(i):goal+=d[i]
		goal=goal.limit_length(bound)
		var follow=goal.length_squared()>.000001
		var damping=.783 if follow else .526
		if data[4]:
			damping=.768 if follow else .573
			# Preserve the direction at release, while rejecting single
			# frame finger/controller changes and bone contact jitter.
			data[5]=data[5].lerp(goal,1.-exp(-dt*(47. if follow else 64.)))
			goal=data[5]
		for k in slices:
			speed+=((goal-pos)*f*f-speed*(2.*damping*f))*h
			speed=speed.limit_length(4.13)
			pos=(pos+speed*h).limit_length(bound)
		data[0]=pos
		data[1]=speed
		if not follow and goal.length_squared()<.00000003 and pos.length_squared()<.00000032 and speed.length_squared()<.000079:
			done.append(i)
			continue
		original[i]=rig.get_bone_pose_rotation(i)
		var q=rig.get_bone_global_pose(i).basis.orthonormalized().get_rotation_quaternion()
		var correction=Quaternion.IDENTITY if pos.length()<.000001 else Quaternion(pos.normalized(),pos.length())
		rig.set_bone_pose_rotation(i,(original[i]*q.inverse()*correction*q).normalized())
		if pos.length()>last_peak:
			last_peak=pos.length()
			peak_name=rig.get_bone_name(i)
		max_angular=maxf(max_angular,speed.length())
	for i in done:active.erase(i)
	for d in drive:d.clear()

