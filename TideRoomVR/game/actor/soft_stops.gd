extends RefCounted
## Ellipsoidal collision guides in the animated Head frame. Each swept tip is
## projected out of the guide by rotation, leaving bone lengths unchanged.
const S=1.1/822.
var sk:Skeleton3D
var head=-1
var inv_rest:Transform3D
var guides=[]
var contacts=0
var worst=.0
var remaining=.0
static func sheet(x,y,d):return Vector3(x,946.-y,-d)*S

func setup(skeleton,blue=false):
	sk=skeleton
	head=sk.find_bone("head" if blue else "Head")
	inv_rest=sk.get_bone_global_rest(head).affine_inverse()
	if blue:
		_blue()
		return
	var crown=sheet(0.,410.,36.)
	var cap=Vector3(226.,211.,215.)*S
	var mask=sheet(0.,442.,4.)
	var eye=Vector3(158.,170.,162.)*S
	bind("Ahoge.01",sheet(-9.,156.,-86.),crown,cap*1.10)
	bind("Ahoge.02",sheet(-76.,141.,-127.),crown,cap*1.102)
	bind("Ahoge.03",sheet(-126.,205.,-164.),crown,cap*1.075)
	bind("FringeTip",sheet(-2.,492.,-172.),mask,eye*1.062)
	for s in [-1,1]:
		var suffix=".L" if s>0 else ".R"
		bind("Lace.Crest"+suffix,sheet(67.*s,179.,-30.),crown,cap*1.049)
		bind("Lace.Flank"+suffix,sheet(213.*s,254.,23.),crown,cap*1.04)
		bind("Ribbon"+suffix,sheet(232.*s,410.,-72.),crown,cap*1.117)
		bind("Ribbon.Tail"+suffix,sheet(219.*s,448.,-101.),crown,cap*1.089)
		bind("Bangs"+suffix,sheet(122.*s,461.,-132.),mask,eye*1.07)
		bind("TempleTip"+suffix,sheet(119.*s,537.,-114.),mask,eye*1.046)

func _blue():
	# VRM local measurements, in metres. The tips are offset from each
	# joint, so a guide constrains the actual sheet instead of its pivot.
	var center=Vector3(.0,.613,-.029)
	var mask=Vector3(.222,.228,.178)
	var top=Vector3(.0,.619,-.067)
	var shell=Vector3(.286,.262,.257)
	bind("LiuHai",Vector3(.0,.632,.163),center,mask*1.066)
	bind("LiuHai.001",Vector3(.019,.593,.151),center,mask*1.078)
	bind("LiuHai.002",Vector3(-.013,.562,.137),center,mask*1.054)
	for k in range(5):
		var i=sk.find_bone("DaiMao.00"+str(k+1))
		if i<0:continue
		var id="DaiMao" if not k else "DaiMao.00"+str(k)
		bind(id,sk.get_bone_global_rest(i).origin,top,shell*1.098)
	for s in [1.,-1.]:
		var tag=".L" if s>.0 else ".R"
		bind("LiuHai"+tag,Vector3(.202*s,.606,.079),center,mask*1.126)
		bind("LiuHai"+tag+".001",Vector3(.177*s,.558,.099),center,mask*1.103)
		bind("LiuHai"+tag+".002",Vector3(.164*s,.511,.104),center,mask*1.092)
		bind("FaBing"+tag,Vector3(.219*s,.503,.029),center,mask*1.143)
		bind("FaBing"+tag+".001",Vector3(.183*s,.444,.074),center,mask*1.104)
		bind("ErDuo"+tag+".001",Vector3(.327*s,.561,-.087),top,shell*1.087)

func bind(name:String,p:Vector3,o:Vector3,r:Vector3):
	var i=sk.find_bone(name)
	if i<0:return
	# The rest pose must remain exactly neutral without a spring impulse.
	var width=minf(1.,((p-o)/r).length()*.985)
	var mark=sk.get_bone_global_rest(i).affine_inverse()*p
	guides.append([i,mark,o,r*width])

func solve():
	var frame=sk.get_bone_global_pose(head)*inv_rest
	var inv=frame.affine_inverse()
	for guide in guides:
		var i:int=guide[0]
		var ctr:Vector3=guide[2]
		var r:Vector3=guide[3]
		var a:Vector3=guide[1]
		var pose=inv*sk.get_bone_global_pose(i)
		var tip=pose*a
		var disp=(tip-ctr)/r
		var d2=disp.length_squared()
		if d2>=.999999:continue
		contacts+=1
		worst=maxf(worst,1.-sqrt(d2))
		var forward=tip-pose.origin
		var direction=forward
		# Move along the surface gradient projected to the joint's tangent
		# plane. This is bounded at grazing contacts as well as at rest.
		for j in 4:
			var slope=(disp/r).slide(direction.normalized())
			var len2=slope.length_squared()
			if len2<.0005:break
			var shift=clampf((1.00006-d2)*.5/len2,.0,.25)
			direction=(direction+slope*shift).normalized()*forward.length()
			disp=(pose.origin+direction-ctr)/r
			d2=disp.length_squared()
			if d2>=.999999:break
		var q=Quaternion(forward.normalized(),direction.normalized())
		if q.get_angle()>.43:q=Quaternion.IDENTITY.slerp(q,.43/q.get_angle())
		var cut=pose.basis.get_rotation_quaternion()
		sk.set_bone_pose_rotation(i,(sk.get_bone_pose_rotation(i)*cut.inverse()*q*cut).normalized())
		remaining=maxf(remaining,1.-((pose.origin+q*forward-ctr)/r).length())

