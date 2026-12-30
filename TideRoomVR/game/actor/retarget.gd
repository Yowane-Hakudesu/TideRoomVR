extends RefCounted
## Runtime retarget. Map the angular delta in character space, not in the two
## armatures' different local axes. Neither mesh nor original file is rewritten.
const CORE={
	"Root":"root","Hips":"hips","Spine":"spine","Chest":"chest","Neck":"neck","Head":"head",
	"HairBack.01":"Hou_hair","HairBack.02":"Hou_hair.001","HairBack.03":"Hou_hair.002",
	"Fringe":"LiuHai","FringeTip":"LiuHai.001","Ahoge.01":"DaiMao","Ahoge.02":"DaiMao.002","Ahoge.03":"DaiMao.004",
	"Tail.01":"WeiBa","Tail.02":"WeiBa.001","Tail.03":"WeiBa.002","Tail.04":"WeiBa.003",
	"Fluke.Dorsal":"WeiBa.L","Fluke.Outer":"WeiBa.R","Skirt.F":"Z_QunZi","Skirt.B":"Z_HouQunZi"
}
const SIDE={
	"Clavicle":"shoulder","UpperArm":"upper_arm","Forearm":"lower_arm","Hand":"hand",
	"Thigh":"upper_leg","Shin":"lower_leg","Foot":"foot","Toe":"toes",
	"EarFin":"ErDuo","EarFinTip":"ErDuo.^001","Bangs":"LiuHai","Temple":"LiuHai.^001",
	"HairWave.01":"Hou_hair","HairWave.02":"Hou_hair.^001","HairWave.03":"Hou_hair.^002",
	"Curl.01":"FaBing","Curl.02":"FaBing.^001","Skirt.":"QunZi","Skirt.F":"Q_QunZi","Skirt.B":"H_QunZi",
	"Index.01":"index_proximal","Index.02":"index_intermediate","Middle.01":"middle_proximal","Middle.02":"middle_intermediate",
	"Ring.01":"ring_proximal","Ring.02":"ring_intermediate","Little.01":"little_proximal","Little.02":"little_intermediate",
	"Thumb.01":"thumb_proximal","Thumb.02":"thumb_intermediate",
	"Index.03":"index_distal","Middle.03":"middle_distal","Ring.03":"ring_distal","Little.03":"little_distal","Thumb.03":"thumb_distal"
}
const FACE={
	"Smile":{"ih":.117,"aa":.094},"Happy":{"happy":.792,"blink":.208},"Delight":{"ih":.118,"aa":.215},
	"Laugh":{"happy":.96,"blink":.04,"aa":.08},"Joy":{"happy":.674,"blink":.326},"Content":{"happy":.29,"blink":.71},
	"Sad":{"sad":.64},"Hurt":{"sad":.79},"Cry":{"sad":.91,"aa":.18},"Sob":{"sad":.81,"blink":.42},
	"Angry":{"angry":.73},"Pout":{"angry":.32,"ou":.21},"Surprise":{"oh":.5},"Shocked":{"aa":.49},
	"Shy":{"ih":.13,"lookDown":.27},"Wink_L":{"blinkLeft":1.0},"Wink_R":{"blinkRight":1.0},
	"Sleep":{"blink":1.0},"Sleepy":{"blink":.52},"Doubt":{"lookup":.23,"ou":.12},"Determined":{"angry":.19},
	"Starry":{"lookup":.09,"oh":.16},"Love":{"happy":.542,"blink":.458},"Awkward":{"sad":.2,"lookRight":.13},
	"Blink":{"blink":1.0},"Blink_L":{"blinkLeft":1.0},"Blink_R":{"blinkRight":1.0},"Look_L":{"lookleft":.65},
	"Look_R":{"lookRight":.65},"LookUp":{"lookup":.46},"LookDown":{"lookDown":.46},"AA":{"aa":.74},
	"EE":{"ee":.69},"IH":{"ih":.73},"OH":{"oh":.66},"OU":{"ou":.65},"Tears":{"sad":.23},
	"BrowUp":{"lookup":.11},"BrowSad":{"sad":.23},"BrowFrown":{"angry":.3},"Blush":{"ih":.06},
	"Munch":{"aa":.32},"Sip":{"ou":.39},"Listen":{"lookup":.11},"Yawn":{"aa":.55,"blink":.88},
	"Smug":{"ih":.18,"lookRight":.14,"blink":.28},"Fear":{"sad":.49,"oh":.32},"Dislike":{"lookRight":.37,"blink":.32,"angry":.14},
	"Tongue":{"aa":.2,"ih":.14},"Fury":{"angry":.88,"aa":.3},"Resolve":{"angry":.36,"ih":.05},
	"Giggle":{"happy":.71,"blink":.29,"aa":.04},"Wonder":{"lookup":.22,"ih":.16},"WinkPlay":{"blinkLeft":1.,"ih":.22},
	"Wet":{"sad":.72},"SmileLids":{"happy":.66,"blink":.34},"Teeth":{"ee":.28,"ih":.16},"Sigh":{"sad":.3,"oh":.17},"Drowsy":{"blink":.42,"aa":.43,"lookDown":.25}
}
var origin:Skeleton3D
var target:Skeleton3D
var anim:AnimationPlayer
var root_path:String
var face_path:String
var names:Dictionary={}
var bias:Dictionary={}
var convert:Dictionary={}
var flex_axis:Dictionary={}
func _global(skel,i):
	if i<0:return Quaternion.IDENTITY
	return skel.get_bone_global_rest(i).basis.get_rotation_quaternion()
func _vec(skel,a,b):
	var p=skel.get_bone_global_rest(skel.find_bone(a)).origin
	var q=skel.get_bone_global_rest(skel.find_bone(b)).origin
	return (q-p).normalized()
func _prepare():
	names=CORE.duplicate()
	for side in ["L","R"]:
		var s="."+side
		for a in SIDE:
			var name=a+s if not a.begins_with("Skirt") else a+side
			var b=SIDE[a]
			names[name]=b.replace("^",side+".") if "^" in b else b+s
		for pair in [["UpperArm","Forearm"],["Forearm","Hand"],["Thigh","Shin"],["Shin","Foot"]]:
			var n=pair[0]+s
			var c=pair[1]+s
			bias[n]=Quaternion(_vec(target,names[n],names[c]),_vec(origin,n,c))
		bias["Hand"+s]=bias["Forearm"+s]
		for f in ["Index","Middle","Ring","Little","Thumb"]:
			for i in ["01","02","03"]:bias[f+"."+i+s]=bias["Hand"+s]
	for n in names:
		var i=origin.find_bone(n)
		var j=target.find_bone(names[n])
		if mini(i,j)<0:continue
		var p=origin.get_bone_parent(i)
		var q=target.get_bone_parent(j)
		var cp=bias.get(origin.get_bone_name(p) if p>=0 else "",Quaternion.IDENTITY)
		var ci=bias.get(n,Quaternion.IDENTITY)
		var left=_global(target,q).inverse()*cp.inverse()*_global(origin,p)
		var right=_global(origin,i).inverse()*ci*_global(target,j)
		convert[n]=[i,j,left,right,_global(origin,p),_global(target,q)]
		if n.get_slice(".",0) in ["Index","Middle","Ring","Little"]:
			# The supplied VRM has almost straight fingers at rest. Keep abduction
			# and closing range; remove only its excess extension along the MCP axis.
			var suffix=n.right(2)
			var axis=_vec(origin,"Little.01"+suffix,"Index.01"+suffix)
			if suffix==".R":axis=-axis
			flex_axis[n]=(_global(target,q).inverse()*cp.inverse()*axis).normalized()
func _limit_extension(q:Quaternion,rest:Quaternion,axis:Vector3):
	var delta=q*rest.inverse()
	if delta.w<.0:delta=-delta
	var a=2.*atan2(Vector3(delta.x,delta.y,delta.z).dot(axis),delta.w)
	if a<=.0:return q
	return Quaternion(axis,-a*.948)*q

func adapt(mio,blue):
	origin=mio.find_children("*","Skeleton3D",true,false)[0]
	target=blue.find_children("*","Skeleton3D",true,false)[0]
	anim=AnimationPlayer.new()
	anim.name="TideMotion"
	blue.add_child(anim)
	root_path=str(blue.get_path_to(target))+":"
	var src=mio.find_children("*","AnimationPlayer",true,false)[0]
	for ob in blue.find_children("*","MeshInstance3D",true,false):
		if ob.mesh.get_blend_shape_count()>=16:
			face_path=str(blue.get_path_to(ob))+":"
	_prepare()
	for side in [".L",".R"]:
		var limb=target.find_bone("upper_arm"+side)
		var base=target.get_bone_rest(limb).origin
		var parent=_global(target,target.get_bone_parent(limb))
		target.set_bone_pose_position(limb,base+parent.inverse()*Vector3(0,.003,.029))
	var lib=AnimationLibrary.new()
	for n in src.get_animation_list():
		var a=src.get_animation(n)
		lib.add_animation(n,_adapt_clip(a,n))
	anim.add_animation_library("",lib)

func _adapt_clip(src:Animation,title:String):
	var out=Animation.new()
	out.length=src.length
	out.loop_mode=src.loop_mode
	out.step=1./24
	var morph={}
	var set_rot={}
	for i in range(src.get_track_count()):
		var mode=src.track_get_type(i)
		var path=src.track_get_path(i)
		var n=str(path.get_subname(0))
		if mode==Animation.TYPE_BLEND_SHAPE:
			if not n in FACE: continue
			for k in FACE[n]:
				if not k in morph:morph[k]=[]
				morph[k].append([i,FACE[n].get(k,.2)])
		elif n in convert and mode in [Animation.TYPE_POSITION_3D,Animation.TYPE_ROTATION_3D]:
			var t=out.add_track(mode)
			out.track_set_path(t,NodePath(root_path+names[n]))
			var x=convert[n]
			if mode==Animation.TYPE_ROTATION_3D:
				set_rot[n]=true
				var rest=target.get_bone_rest(x[1]).basis.get_rotation_quaternion()
				var factor=1.
				if n.begins_with("Tail") or n.begins_with("Fluke"):factor=.64
				if n.begins_with("EarFin"):factor=.78
				if n.begins_with("Skirt"):factor=.75
				if n=="Head":factor=.89
				if n.begins_with("Thigh") and title in ["Walk","Run"]:factor=1.13
				for k in range(src.track_get_key_count(i)):
					var v=x[2]*src.track_get_key_value(i,k)*x[3]
					if n in flex_axis:v=_limit_extension(v,rest,flex_axis[n])
					if factor!=1.:v=rest.slerp(v,factor)
					out.rotation_track_insert_key(t,src.track_get_key_time(i,k),v.normalized())
			else:
				var from=origin.get_bone_rest(x[0]).origin
				var to=target.get_bone_rest(x[1]).origin
				for k in range(src.track_get_key_count(i)):
					var shift=x[4]*(src.track_get_key_value(i,k)-from)
					shift*=Vector3(.91,.7,.78) if n!="Root" or title in ["Read","Sit"] else Vector3(.97,.89,.95)
					out.position_track_insert_key(t,src.track_get_key_time(i,k),to+x[5].inverse()*shift)
	for n in ["UpperArm.L","UpperArm.R","Forearm.L","Forearm.R","Thigh.L","Thigh.R","Shin.L","Shin.R"]:
		if n in set_rot:continue
		var x=convert[n]
		var t=out.add_track(Animation.TYPE_ROTATION_3D)
		out.track_set_path(t,NodePath(root_path+names[n]))
		out.rotation_track_insert_key(t,0.,x[2]*origin.get_bone_rest(x[0]).basis.get_rotation_quaternion()*x[3])
	for name in morph:
		var mt=out.add_track(Animation.TYPE_BLEND_SHAPE)
		out.track_set_path(mt,NodePath(face_path+name))
		var steps=roundi(src.length*24)
		for k in range(steps+1):
			var time=k/24.
			var weight=0.
			for pair in morph[name]:
				weight+=src.blend_shape_track_interpolate(pair[0],time)*pair[1]
			out.blend_shape_track_insert_key(mt,time,clampf(weight,0.,1.))
	return out

