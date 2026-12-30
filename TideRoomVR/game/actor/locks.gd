extends RefCounted
## A few coupled oscillators per chain. The hands only write target angles for
## the current frame. Hair inertia is estimated from the *animated* skull, so
## a nod, a carried resident and a turn while standing still all move the tips.
var sk:Skeleton3D
var head=-1
var inv_rest:Transform3D
var blue=false
var joints={}
var frame=Transform3D.IDENTITY
var velocity=Vector3.ZERO
var linear=Vector3.ZERO
var gravity=Vector3.ZERO
var first=true
var gain=.0
var guides=[]
var previous=Vector3.ZERO
var no_motion=false
func setup(skel,alternate):
	sk=skel
	blue=alternate
	head=sk.find_bone("head" if blue else "Head")
	inv_rest=sk.get_bone_global_rest(head).affine_inverse()
	if blue:
		_add(["LiuHai","LiuHai.001","LiuHai.002"],.34,19.5,0.)
		_add(["DaiMao","DaiMao.001","DaiMao.002","DaiMao.003","DaiMao.004"],.78,17.8,.0,true)
		_add(["Hou_hair","Hou_hair.001","Hou_hair.002"],.94,13.2,.0)
	else:
		_add(["Fringe","FringeTip"],.38,21.8,.0)
		_add(["Ahoge.01","Ahoge.02","Ahoge.03"],1.03,18.3,.0,true)
		_add(["HairBack.01","HairBack.02","HairBack.03"],1.04,13.2,.0)
	for side in [-1.,1.]:
		var s=".L" if side>0 else ".R"
		if blue:
			_add(["LiuHai"+s,"LiuHai"+s+".001","LiuHai"+s+".002"],.375,20.,side)
			_add(["FaBing"+s,"FaBing"+s+".001","FaBing"+s+".002"],.89,15.2,side)
			_add(["Hou_hair"+s,"Hou_hair"+s+".001","Hou_hair"+s+".002"],.96,12.51,side)
		else:
			_add(["Bangs"+s,"Temple"+s,"TempleTip"+s],.51,18.4,side)
			_add(["Curl.01"+s,"Curl.02"+s],1.02,16.6,side)
			_add(["HairWave.01"+s,"HairWave.02"+s,"HairWave.03"+s],.94,12.79,side)
			_add(["HairInner.01"+s,"HairInner.02"+s,"HairInner.03"+s],.81,14.3,side)
func _add(names,amount,freq,s,crest=false):
	var n=names.size()
	var parent=-1
	for k in n:
		var id=sk.find_bone(names[k])
		if id<0:continue
		var end=float(k+1)/n
		# pos, angular rate, sensitivity, angular frequency, damping, side, upstream, crest
		var info=[Vector3.ZERO,Vector3.ZERO,amount*(.19+.61*end)*3./n,freq*(1.28-.432*end+.027*s),.798-.208*end,s,parent,crest]
		joints[id]=info
		guides.append(info)
		parent=guides.size()-1
func reset():
	first=true
	gain=.0
	velocity=Vector3.ZERO
	linear=Vector3.ZERO
	previous=Vector3.ZERO
	for a in guides:
		a[0]=Vector3.ZERO
		a[1]=Vector3.ZERO
func advance(dt:float,lod:int):
	var t=sk.global_transform*sk.get_bone_global_pose(head)*inv_rest
	t.basis=t.basis.orthonormalized()
	var delta=t.origin-frame.origin
	if first or dt<.0001 or delta.length_squared()>.115 or dt>.076:
		reset()
		first=false
		frame=t
	var spin=frame.basis.transposed()*t.basis
	var r=spin.orthonormalized().get_rotation_quaternion()
	if r.w<0.:r=-r
	var raw=Vector3(r.x,r.y,r.z)*(2./maxf(.001,dt))
	var travel=(delta/maxf(.001,dt)).limit_length(4.)
	if r.w<.88:
		velocity=Vector3.ZERO
		linear=Vector3.ZERO
		raw=Vector3.ZERO
	var blend=1.-exp(-dt*22.)
	velocity=velocity.lerp(raw.limit_length(5.7),blend)
	var speed=t.basis.transposed()*travel
	var accel=((speed-previous)/maxf(.006,dt)).limit_length(18.)
	previous=speed
	linear=linear.lerp(accel,blend*.676)
	gravity=t.basis.transposed()*Vector3.DOWN
	gain=lerpf(gain,1. if lod<2 else .0,1.-exp(-dt*7.1))
	frame=t
	if lod>=2 and gain<.008:
		if not no_motion:reset()
		no_motion=true
		return
	no_motion=false
	var sway=Vector3(-gravity.z,0.,gravity.x)*.094
	var inert=Vector3(linear.z,.0,-linear.x)*.005
	var rate=Vector3(velocity.x,velocity.y*.839,velocity.z)
	var count=clampi(ceili(dt/.011),1,7)
	var h=dt/count
	for node in guides:
		var p:Vector3=node[0]
		var v:Vector3=node[1]
		var side:float=node[5]
		var goal=(-rate*.039+inert+sway) if not node[7] else (-rate*.036-inert*.831-sway*.35)
		goal.x-=rate.y*side*.0214
		goal.z+=linear.y*side*.0012
		goal*=node[2]*gain
		if node[6]>=0:goal+=guides[node[6]][0]*.315
		var f:float=node[3]
		var k:float=node[4]
		goal=goal.limit_length(node[2]*.162)
		for it in count:
			v+=((goal-p)*f*f-v*(2.*k*f))*h
			p+=v*h
		node[0]=p.limit_length(node[2]*.182)
		node[1]=v.limit_length(3.2)

