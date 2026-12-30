extends RefCounted
## The dress is a truncated bell attached to the hips. The front lace extends
## farther than either side. Work in drawing units, in the moving bodice frame.
## Apply an angular displacement, keeping the skeletal lengths and hand pose.
const S=1.1/822.
var sk:Skeleton3D
var hips=-1
var chest=-1
var rests=[]
var arms=[]
var cache=[]
var pelvis:Transform3D
var upper:Transform3D
var normal=Vector3.ZERO
var witness=Vector3.ZERO
var offending=""
var contacts=0
var residual=.0
var worst=.0
var max_angle=.0
var enabled=true
var checks=0
var recoil=Vector2.ZERO
var kick=Vector2.ZERO
var relax=.0
var wrist_axes=[]
func touch(side:float,speed:float):
	if relax>0.:return
	var j=0 if side>.0 else 1
	kick[j]=maxf(kick[j],clampf(2.13+speed*2.45,1.,6.8))
	relax=.19
func impact(delta:float):
	relax-=delta
	if recoil.length_squared()+kick.length_squared()<.00000031:return
	var k=maxi(1,ceili(delta*92.))
	var h=minf(.089,delta)/float(k)
	for _step in k:
		kick-=h*(recoil*592.+kick*25.)
		recoil+=h*kick
	for j in range(2):
		var amt=clampf(recoil[j],-.084,.176)
		if absf(amt)<.00001:continue
		var e=arms[j][1]
		var w=arms[j][2]
		# Give at the elbow, then let the hand follow the relaxed forearm.
		var base=sk.get_bone_global_pose(e)
		var lever=sk.get_bone_global_pose(w).origin-base.origin
		var dir=sk.get_bone_global_pose(hips).basis*rests[hips].basis.inverse()*Vector3.BACK
		var axis=lever.cross(-dir)
		if axis.length_squared()>.000005:
			axis=(base.basis.inverse()*axis).normalized()
			sk.set_bone_pose_rotation(e,(sk.get_bone_pose_rotation(e)*Quaternion(axis,amt*.61)).normalized())
		sk.set_bone_pose_rotation(w,(sk.get_bone_pose_rotation(w)*Quaternion(wrist_axes[j],-amt*.96)).normalized())

func setup(skeleton):
	sk=skeleton
	hips=sk.find_bone("Hips")
	chest=sk.find_bone("Chest")
	for j in sk.get_bone_count():rests.append(sk.get_bone_global_rest(j))
	for s in [1.,-1.]:
		var suf=".L" if s>0. else ".R"
		var u=sk.find_bone("UpperArm"+suf)
		var e=sk.find_bone("Forearm"+suf)
		var hand=sk.find_bone("Hand"+suf)
		var marks=[]
		for m in [["Sleeve",e,122.,688.,-5.,27.4],["Lace",e,144.,728.5,-14.,29.],["Palm",hand,149.5,739.,-16.,15.35]]:
			var pos=Vector3(s*m[2],946.-m[3],-m[4])*S
			marks.append([m[1],rests[m[1]].affine_inverse()*pos,m[5],m[0]])
		for finger in ["Thumb","Index","Middle","Little"]:
			var i=sk.find_bone(finger+".03"+suf)
			var p=sk.find_bone(finger+".02"+suf)
			var v=(rests[i].origin-rests[p].origin)*.44
			marks.append([i,rests[i].basis.inverse()*v,7.0 if finger=="Thumb" else 6.41,finger])
		arms.append([u,e,hand,marks])
		wrist_axes.append((rests[hand].basis.inverse()*Vector3(.87949,.47591*s,.0)).normalized())
		for idx in [u,e,hand]:
			cache.append([idx,sk.get_bone_pose_rotation(idx)])
func clear_offsets():
	for b in cache:sk.set_bone_pose_rotation(b[0],b[1])
func begin():
	pelvis=rests[hips]*sk.get_bone_global_pose(hips).affine_inverse()
	upper=rests[chest]*sk.get_bone_global_pose(chest).affine_inverse()
func measure(arm):
	var gap=500.
	for m in arm[3]:
		var p=sk.get_bone_global_pose(m[0])*m[1]
		var q=pelvis*p/S
		var y=946.-q.y
		if y<576. or y>856.:continue
		var r:float=m[2]
		var frame=pelvis
		var rx:float
		var rz:float
		var slope:float
		if y>=683.:
			q.z+=2.
			var f=q.z/maxf(.001,Vector2(q.x,q.z).length())
			var t=clampf((y-682.)/172.,0.,1.)
			var yy=y+23.*pow(t,1.62)*(1.-f*f)
			var apron=smoothstep(.52,.704,f)*12.69
			rx=minf(180.,minf(84.9+.762*(yy-699.),112.+.631*(yy-733.)))+apron*.78
			rz=minf(155.,minf(71.7+.829*(yy-699.),99.9+.582*(yy-733.)))+apron
			slope=.714
		else:
			q=upper*p/S
			y=946.-q.y
			if y<576.:continue
			rx=minf(80.,64.+.34*(681.-y))
			rz=minf(65.,52.+.26*(681.-y))+6.2*smoothstep(38.,64.,q.z)
			slope=-.23
			frame=upper
		var d=maxf(.0001,Vector2(q.x/rx,q.z/rz).length())
		var length=maxf(.001,Vector2(q.x,q.z).length())
		var sep=(length-length/d)*(.842 if slope>0 else .97)-r
		if sep<gap:
			gap=sep
			normal=frame.basis.transposed()*Vector3(q.x*rz/rx/length,slope,q.z*rx/rz/length).normalized()
			witness=p
			offending=m[3]
	return gap

func solve(delta=.0):
	for b in cache:b[1]=sk.get_bone_pose_rotation(b[0])
	if not enabled:return
	impact(delta)
	begin()
	for arm in arms:
		var gap=measure(arm)
		checks+=1
		if gap>.62:continue
		contacts+=1
		worst=maxf(worst,-gap)
		var total=.0
		for attempt in 4:
			var i:int=arm[0]
			var pose=sk.get_bone_global_pose(i)
			var lever=(witness-pose.origin)/S
			var axis=lever.cross(normal)
			var deriv=axis.length()
			if deriv<.01:break
			var angle=minf((1.-gap)/maxf(30.,deriv),minf(.132,.39-total))
			if angle<=.0:break
			var rot=Quaternion((pose.basis.inverse()*axis).normalized(),angle)
			sk.set_bone_pose_rotation(i,(sk.get_bone_pose_rotation(i)*rot).normalized())
			total+=angle
			gap=measure(arm)
			if gap>=.38:break
		max_angle=maxf(total,max_angle)
		residual=maxf(residual,-gap)

