extends RefCounted
## Tests the inside edge of the skinned fringe in the unrotated head frame.
## Three thumb-width strips describe the forehead and brow; their curvature
## is tighter near the outer corner of the eye. No edits to the input model.
var rig:Skeleton3D
var head=-1
var scalp=-1
var rest:Transform3D
var bunches=[]
var peak=.0
var touches=0

# Hair sheet coordinates, skin weights of root and middle link; remaining
# influence follows either the scalp or the last link. Distance in metres.
func _lock(name,points,margin):
	var links=[]
	for suffix in ["",".001",".002"]:
		var i=rig.find_bone(name+suffix)
		if i<0:return
		links.append([i,rig.get_bone_global_rest(i).affine_inverse()])
	bunches.append([links,points,margin,margin,null])

func setup(sk):
	rig=sk
	head=sk.find_bone("head")
	scalp=sk.find_bone("hair_root")
	if head<0 or scalp<0:return
	rest=sk.get_bone_global_rest(head)
	_lock("LiuHai",[
		[Vector3(-.006,.566,.130),.0,.0,1.],
		[Vector3(.023,.571,.131),.0,.0,1.],
		[Vector3(-.037,.582,.136),.0,.0,1.],
		[Vector3(.045,.596,.141),.0,.046,.954],
		[Vector3(-.056,.613,.146),.0,.22,.78],
		[Vector3(.061,.621,.152),.0,.34,.66],
		[Vector3(-.079,.663,.146),.02,.39,.0],
		[Vector3(.076,.658,.147),.03,.36,.0]
	],.0055)
	for side in [-1.,1.]:
		var left=side>0
		_lock("LiuHai.L" if left else "LiuHai.R",[
			[Vector3(.154*side,.580,.0888),.65,.35,.0],
			[Vector3(.151*side,.589,.0935),.70,.29,.0],
			[Vector3(.158*side,.599,.096),.61,.37,.0],
			[Vector3(.164*side,.591,.089),.55,.44,.0],
			[Vector3(.172*side,.580,.080),.39,.61,.0],
			[Vector3(.181*side,.594,.075),.57,.42,.0],
			[Vector3(.152*side,.611,.105),.90,.095,.0],
			[Vector3(.143*side,.634,.113),.88,.102,.0],
			[Vector3(.137*side,.658,.120),.75,.05,.0]
		],.0056 if left else .0063)

func clear_offsets():
	for row in bunches:
		if row[4]!=null:
			rig.set_bone_pose_position(row[0][0][0],row[4])
			row[4]=null

func reset():
	clear_offsets()
	for row in bunches:row[3]=row[2]

static func _cover(p:Vector3):
	var x=absf(p.x)
	# The two contours have different slopes across the eye sockets.
	var brow=.133-.86*x*x-42.*x*x*x*x
	var forehead=.1492-.906*x*x-43.5*x*x*x*x
	var z=lerpf(brow,forehead,smoothstep(.594,.679,p.y))
	if x>.115:z=maxf(z,lerpf(.1187,.1302,smoothstep(.573,.65,p.y))-.702*(x-.118)-1.67*pow(x-.118,2.))
	# Thin brow and outer lash geometry stands proud of the face.
	z+=.0038*smoothstep(.635,.66,p.y)*(1.-smoothstep(.087,.115,x))
	z+=.0036*smoothstep(.13,.147,x)*(1.-smoothstep(.157,.17,x))*(1.-smoothstep(.593,.621,p.y))
	return z

func solve(dt):
	if bunches.is_empty():return
	var undo=rest*rig.get_bone_global_pose(head).affine_inverse()
	var dir=(undo.basis*rig.get_bone_global_pose(scalp).basis).inverse().z
	for row in bunches:
		var links=row[0]
		var a=undo*rig.get_bone_global_pose(links[0][0])*links[0][1]
		var b=undo*rig.get_bone_global_pose(links[1][0])*links[1][1]
		var c=undo*rig.get_bone_global_pose(links[2][0])*links[2][1]
		var need:float=row[2]
		for sample in row[1]:
			var p:Vector3=sample[0]
			var w:float=sample[1]+sample[2]+sample[3]
			var tip=(a*p)*sample[1]+(b*p)*sample[2]+(c*p)*sample[3]+p*(1.-w)
			var clearance=(_cover(tip)+.0041-tip.z)/w
			need=maxf(need,clearance)
		if need>row[2]+.0002:touches+=1
		# Enforce clearance immediately. Smooth the release, even on a
		# tracking hiccup or abrupt animation transition.
		need=minf(.032,need)
		var recovery=lerpf(row[3],need,1.-exp(-dt*13.75))
		var lift=maxf(need,recovery)
		row[3]=lift
		peak=maxf(peak,lift)
		var base=links[0][0]
		row[4]=rig.get_bone_pose_position(base)
		rig.set_bone_pose_position(base,row[4]+dir*lift)

