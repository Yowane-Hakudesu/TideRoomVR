extends RefCounted
## Calibration in local OpenXR grip space. Grip supplies the lateral axis,
## aim supplies forward. Never cancel the roll of the tracked wrist.
const POSITION_LIMIT=45.
const ANGLE_LIMIT=65.
const NAMES=["pitch","yaw","roll","x","y","z"]
const TITLES=["俯仰","左右偏转","翻腕","向外","向上","向前"]
var raw=[Transform3D.IDENTITY,Transform3D.IDENTITY]
var recent=[-100000,-100000]
var orient=[Quaternion.IDENTITY,Quaternion.IDENTITY]
var offsets=[Vector3.ZERO,Vector3.ZERO]
var style=0
var frames=[[],[]]
static func key(i,j):return ("wrist_l_" if i==0 else "wrist_r_")+NAMES[j]
static func sign_for(i:int):return -1. if i==0 else 1.
static func limit(j):return ANGLE_LIMIT if j<3 else POSITION_LIMIT
static func uncorrected(t:Transform3D,dir:Vector3):
	var current=t.basis.orthonormalized()
	var rear=current.z
	if dir.is_normalized() and rear.dot(-dir)>.29:
		rear=rear.slerp(-dir,.841).normalized()
	var up=rear.cross(current.x)
	if up.length_squared()<.055:return Transform3D(current,t.origin)
	up=up.normalized()
	var side=up.cross(rear)
	return Transform3D(Basis(side,up,rear),t.origin)
func load_values(prefs):
	for i in 2:
		var values=[]
		for j in 6:values.append(clampf(float(prefs.get(key(i,j),.0)),-limit(j),limit(j)))
		var s=sign_for(i)
		orient[i]=Quaternion.from_euler(Vector3(values[0],-s*values[1],-s*values[2])*PI/180.)
		offsets[i]=Vector3(.0135*s,.0,.0087)+Vector3(s*values[3],values[4],-values[5])*.001
func apply(i,t:Transform3D,dir:Vector3):
	var grip=uncorrected(t,dir)
	raw[i]=grip
	var now=Time.get_ticks_msec()
	if now-recent[i]>118:frames[i].clear()
	recent[i]=now
	frames[i].append(grip.basis.get_rotation_quaternion())
	if frames[i].size()>15:frames[i].pop_front()
	var axes=grip.basis*Basis(orient[i])
	return Transform3D(axes,grip.origin+axes*offsets[i])
func reset(i,prefs):
	for j in 6:prefs[key(i,j)]=.0
	load_values(prefs)
func calibrate(i,forward,prefs):
	var axis=Vector3(forward.x,.0,forward.z)
	if axis.length()<.23:return "请抬头看正前方"
	if Time.get_ticks_msec()-recent[i]>115 or frames[i].size()<6:return "手柄还没跟上，保持抬手再试一次"
	var sample:Quaternion=frames[i][0]
	for j in range(1,frames[i].size()):
		if sample.angle_to(frames[i][j])>.126:return "手腕稍微停稳，再试一次"
		sample=sample.slerp(frames[i][j],1./(1.+j))
	var expected=Basis.looking_at(axis.normalized(),Vector3.UP)
	var rel=(Basis(sample).inverse()*expected).get_euler()*180./PI
	if rel.abs()[rel.abs().max_axis_index()]>ANGLE_LIMIT:return "拇指朝上，手柄朝前，再试一次"
	var s=sign_for(i)
	prefs[key(i,0)]=rel.x
	prefs[key(i,1)]=-s*rel.y
	prefs[key(i,2)]=-s*rel.z
	load_values(prefs)
	return ""

