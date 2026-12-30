extends RefCounted
## Secondary motion is driven by the acceleration of the attachment point and
## hand impulses. Angles are integrated in shared character space, with limits.
var pos:Array[Vector3]=[]
var vel:Array[Vector3]=[]
var map=[]
var sk:Skeleton3D
var previous_speed=Vector3.ZERO
var last_yaw=0.
var awake=false
var accent=0.0
var touch=0.0
var brush=Vector3.ZERO
var zone=""
var pet_time=0.
var turn=Vector3.ZERO
var look=Vector3.ZERO
var activity=0.0
var blue=false
const FREQ=[18.,15.4,12.3,10.1,13.5,13.9,15.,12.7,11.,16.,20.5,21.25,17.3,17.7,19.51,14.62]
const DAMP=[.74,.67,.5,.55,.59,.60,.54,.57,.55,.71,.59,.56,.49,.50,.604,.57]
const BOUNDS=[.16,.18,.245,.17,.215,.215,.255,.235,.21,.136,.128,.128,.183,.183,.126,.168]
const DRIVE=[.31,.46,.84,.85,.91,.91,1.32,.97,.94,.29,.61,.69,.89,.94,.44,.66]
var local_motion=preload("res://actor/surface_motion.gd").new()
var locks=preload("res://actor/locks.gd").new()
var clearance=preload("res://actor/fringe_clearance.gd").new()
var garment=preload("res://actor/arm_clearance.gd").new()
var stops=preload("res://actor/soft_stops.gd").new()

func setup(skeleton:Skeleton3D,alternate:bool):
	sk=skeleton
	blue=alternate
	locks.setup(sk,blue)
	local_motion.setup(sk,blue)
	stops.setup(sk,blue)
	if blue:clearance.setup(sk)
	for i in range(10 if blue else FREQ.size()):
		pos.append(Vector3.ZERO)
		vel.append(Vector3.ZERO)
	_bind("Spine","spine",0,.58)
	_bind("Chest","chest",0,.42)
	_bind("Head","head",1,1.)
	for j in range(3):
		var sub="" if j==0 else ".00"+str(j)
		_bind("HairBack.0"+str(j+1),"Hou_hair"+sub,3,[.21,.52,.64][j])
		_bind("Ahoge.0"+str(j+1),["DaiMao","DaiMao.002","DaiMao.004"][j],2,.71)
		_bind("Tail.0"+str(j+1),"WeiBa"+sub,7,[.31,.48,.51][j])
	_bind("Tail.04","WeiBa.003",8,.39)
	_bind("Fluke.Dorsal","WeiBa.L",8,.59,1)
	_bind("Fluke.Outer","WeiBa.R",8,.57,-1)
	_bind("Fringe","LiuHai",2,.104 if blue else .17)
	if blue:
		_bind("","LiuHai.001",2,.073)
		_bind("","LiuHai.002",2,.086)
		for j in [1,3]:_bind("","DaiMao.00"+str(j),2,.178)
	if not blue:
		_bind("Bow.Neck","",14,.87)
		_bind("Bow.Sash","",15,.89)
		garment.setup(sk)
	_bind("Skirt.F","Z_QunZi",9,.83)
	_bind("Skirt.B","Z_HouQunZi",9,.98)
	for side in [1,-1]:
		var s=".L" if side>0 else ".R"
		var index=4 if side>0 else 5
		_bind("EarFin"+s,"ErDuo"+s,6,.89,side)
		_bind("EarFinTip"+s,"ErDuo"+s+".002",6,.7,side)
		if not blue:
			var dt=0 if side==1 else 1
			_bind("Lace.Crest"+s,"",10+dt,.68,side)
			_bind("Lace.Flank"+s,"",10+dt,.98,side)
			_bind("Ribbon"+s,"",12+dt,.71,side)
			_bind("Ribbon.Tail"+s,"",12+dt,1.07,side)
			_bind("Bangs"+s,"",index,.126)
			if side==1:_bind("FringeTip","",2,.117)
		if blue:
			_bind("","LiuHai"+s+".001",index,.047)
			_bind("","ErDuo"+s+".001",6,.215,side)
			_bind("","FaBing"+s+".001",index,.143)
		_bind("Temple"+s,"LiuHai"+s,index,.104 if blue else .22)
		_bind("TempleTip"+s,"LiuHai"+s+".002",index,.116 if blue else .25)
		_bind("Curl.01"+s,"FaBing"+s,index,.45)
		_bind("Curl.02"+s,"FaBing"+s+".002",index,.43)
		for j in range(3):
			var sub="" if j==0 else ".00"+str(j)
			_bind("HairWave.0"+str(j+1)+s,"Hou_hair"+s+sub,index,[.28,.53,.51][j])
			if not blue:_bind("HairInner.0"+str(j+1)+s,"",3,.29)
		_bind("Skirt"+s,"QunZi"+s,9,.93)
		_bind("Skirt.F"+s.right(1),"Q_QunZi"+s,9,.67)
		_bind("Skirt.B"+s.right(1),"H_QunZi"+s,9,.81)

func _bind(mio,vrm,channel,amount,side=0):
	var i=sk.find_bone(vrm if blue else mio)
	if i<0:return
	var basis=sk.get_bone_global_rest(i).basis.get_rotation_quaternion()
	map.append([i,channel,amount,side,basis,basis.inverse(),sk.get_bone_pose_rotation(i),locks.joints.get(i)])

func clear_offsets():
	if blue:clearance.clear_offsets()
	if not blue:garment.clear_offsets()
	local_motion.clear_offsets()
	for b in map:sk.set_bone_pose_rotation(b[0],b[6])

func bump(k:int,push:Vector3):
	vel[k]=(vel[k]+push).limit_length(6.1)

func contact(area:String,hand_vel:Vector3,side:float,amplitude:float):
	zone=area
	touch=maxf(touch,clampf(amplitude,.08,1.))
	brush=brush.lerp(hand_vel.limit_length(2.3),.72)
	pet_time=.34
	var tilt=Vector3(-hand_vel.z,.24*hand_vel.x,hand_vel.x).limit_length(1.8)
	var sign_x=signf(side)
	var which=4 if sign_x>=0 else 5
	var impulse=amplitude*1.8
	if area in ["hair","head","ear","cheek"]:
		bump(1,(Vector3(.26,0,-.15*side)-tilt*.26)*impulse)
		bump(2,(tilt*.66+Vector3(.32,0,side*.32))*impulse)
		bump(which,(tilt+Vector3(.32,0,.34*side))*impulse)
		bump(3,tilt*.65*impulse)
		bump(6,Vector3(.09,.17,-.69)*impulse)
		if not blue:
			var slot=0 if sign_x>=.0 else 1
			bump(10+slot,(tilt*.61+Vector3(-.31,.0,.276))*impulse)
			bump(11-slot,(tilt*.22+Vector3(-.14,.0,-.064))*impulse)
			bump(12+slot,(tilt*.74+Vector3(.24,-.16,.43))*impulse*(1.74 if area=="ear" else .68))
	if area=="hand" and not blue:garment.touch(side,hand_vel.length())
	if area=="tail":
		bump(7,(Vector3(.71,.8*side,.1)+tilt*.5)*impulse)
		bump(8,Vector3(-.42,.42*side,.69)*impulse)
	else:
		bump(0,(Vector3(.16,0,-.14*side)-tilt*.21)*impulse)
		bump(9,tilt*.39*impulse)
		if not blue:
			bump(14,(.53*tilt+Vector3(.16,.0,-.16))*impulse)
			bump(15,tilt*.6*impulse)

func impulse(direction:Vector3):
	var u=direction.limit_length(3.6)
	bump(0,Vector3(u.z*.78,-u.x*.15,-u.x*.74))
	bump(1,Vector3(u.z*.83,0.,-u.x*.83))
	bump(2,Vector3(u.z*.95,0.,-u.x))
	bump(6,Vector3(.19,.16,u.y))
	bump(7,Vector3(-u.y*.83,-u.x,-u.z*.56))
	if not blue:
		bump(10,Vector3(u.z*.32,.0,u.x*.52))
		bump(11,Vector3(u.z*.29,.0,-u.x*.48))
		bump(12,Vector3(u.z*.68,.0,u.y*.49))
		bump(13,Vector3(u.z*.73,.0,-u.y*.43))
		bump(14,Vector3(u.z*.34,.0,-u.x*.41))
		bump(15,Vector3(u.z*.59,.0,-u.x*.48))

func reset_motion():
	locks.reset()
	if blue:clearance.reset()
	local_motion.reset()
	look=Vector3.ZERO
	brush=Vector3.ZERO
	touch=.0
	zone=""
	awake=false
	for j in range(pos.size()):
		pos[j]=Vector3.ZERO
		vel[j]=Vector3.ZERO

func solve(dt:float,speed:Vector3,yaw:float,look_goal:Vector3,phase:float,held:bool,tier:int):
	dt=minf(.072,dt)
	if not awake:
		previous_speed=speed
		last_yaw=yaw
		awake=true
	var kick=(speed-previous_speed).limit_length(2.6)
	var yaw_delta=clampf(angle_difference(last_yaw,yaw),-.26,.26)
	previous_speed=speed
	last_yaw=yaw
	var delta=Vector3(kick.z-.17*kick.y,-2.5*yaw_delta,-kick.x).limit_length(2.55)
	pet_time-=dt
	touch=move_toward(touch,0.,dt*2.2)
	brush*=exp(-dt*9.)
	look=look.lerp(look_goal,1.-exp(-dt*6.7))
	var it=clampi(ceili(dt/.011111),1,7)
	var h=dt/it
	var mag=.95 if held else .7
	var eff=0.
	for i in range(pos.size()):
		var v=vel[i]
		var p=pos[i]
		var a=FREQ[i]
		var acc=delta
		if i in [3,4,5,9]:
			acc=Vector3(-delta.x,delta.y,-delta.z)
		if i in [7,8]:
			acc=Vector3(.83*kick.y,-.55*kick.x-3.*yaw_delta,.36*kick.z)
		v-=acc*DRIVE[i]*mag
		var target=Vector3.ZERO
		match i:
			0:target=Vector3(.022 if held else 0.,0.,0.)
			1:target=Vector3(touch*.081+(.031 if held else 0.),0.,-touch*brush.x*.036)
			2:target.z=.034*sin(phase*1.89)+touch*brush.x*.088
			4,5:
				target.z=.017*sin(phase*2.07+float(i)*1.66)
				if zone in ["hair","head"]:target.z+=brush.x*.084
				target.x=-brush.z*.079
			6:target.z=.019*sin(phase*2.32)-touch*.078
			7:target=Vector3(.092 if blue else .014,.056*sin(phase*1.46),.019*cos(phase*1.7))
			8:target=Vector3(.038*sin(phase*2.28),.031*sin(phase*1.63),.038*sin(phase*1.81))
			10,11:
				target.x=.018*sin(phase*3.31+i*1.69)
				if zone in ["head","hair"]:
					target.x-=brush.z*.067
					target.z=brush.x*.057
			12,13:
				target.z=.014*sin(phase*3.61+i*1.42)-.50*pos[6].z
				target.x=.74*pos[6].x
				if zone=="ear":target.z-=touch*.029
			14:target=Vector3(.012*sin(phase*1.68),.0,.017*cos(phase*2.3))
			15:target=Vector3(.013*sin(phase*1.87),.42*pos[9].y,-.45*pos[9].z)
		for step in range(it):
			v+=((target-p)*(a*a)-v*(2.*DAMP[i]*a))*h
			p+=v*h
		pos[i]=p.limit_length(BOUNDS[i])
		vel[i]=v.limit_length(6.4)
		eff+=v.length()
	activity=eff
	for b in map:
		var i:int=b[0]
		var k:int=b[1]
		b[6]=sk.get_bone_pose_rotation(i)
		if tier>=2 and k>1 and k!=7:continue
		var angles=pos[k]*float(b[2])
		if k==1:angles+=look
		if b[7]!=null:angles+=b[7][0]
		if b[3]!=0:
			angles.z*=float(b[3])
			angles.y*=float(b[3])
		var q=Quaternion.from_euler(angles)
		sk.set_bone_pose_rotation(i,(b[6]*b[5]*q*b[4]).normalized())
		if k==1:locks.advance(dt,tier)
	local_motion.solve(dt)
	if tier<2:stops.solve()
	if blue:clearance.solve(dt)
	if not blue:garment.solve(dt)

