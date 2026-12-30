extends RefCounted
## Proxies in authored skeleton coordinates. A shared shape cache belongs to
## each puppet and is refreshed only for guests within touching distance.
var time=-1.
var inv=Transform3D.IDENTITY
var root=Transform3D.IDENTITY
var skull=Transform3D.IDENTITY
var inv_skull=Transform3D.IDENTITY
var radius=Vector3.ONE
var ratio=1.
var scale_head=1.
var blue=false
var limbs=[]
var capsules=[]
var epoch=-1
var layout=[]
func _link(a,part,zone,left,right,r,extension=0.):
	var i=a.sk.find_bone(left)
	var j=a.sk.find_bone(right)
	if i<0 or j<0:return
	layout.append([part,zone,i,j,r,extension])
func build(a):
	blue=a.kind!=0
	var hair="Hou_hair" if blue else "HairBack"
	for s in [".L",".R"]:
		var hand="hand" if blue else "Hand"
		var lower="lower_arm" if blue else "Forearm"
		_link(a,"palm","hand",hand+s,("middle_intermediate" if blue else "Middle.02")+s,.041,.42)
		_link(a,"cuff","body",hand+s,lower+s,.052)
		_link(a,"sleeve","body",lower+s,("upper_arm" if blue else "UpperArm")+s,.056)
		if blue:
			_link(a,"fin","ear","ErDuo"+s+".001","ErDuo"+s+".003",.048,.16)
			_link(a,"ribbon","ear","ErDuo"+s,"ErDuo"+s+".001",.052)
			_link(a,"curl","hair","FaBing"+s+".001","FaBing"+s+".003",.044,.06)
			_link(a,"strand","hair",hair+s+".001",hair+s+".003",.079,.045)
			_link(a,"fluke","tail","WeiBa"+s,"WeiBa"+s+".003",.063,.069)
		else:
			_link(a,"fin","ear","EarFin"+s,"EarFinTip"+s,.057,.71)
			_link(a,"ribbon","ear","Ribbon"+s,"Ribbon.Tail"+s,.049,.26)
			_link(a,"curl","hair","Curl.01"+s,"Curl.02"+s,.052,1.08)
			_link(a,"strand","hair","HairWave.02"+s,"HairWave.03"+s,.089,.92)
			_link(a,"strand","hair","HairInner.02"+s,"HairInner.03"+s,.096,.91)
	if blue:
		_link(a,"tail","tail","WeiBa.001","WeiBa.003",.073,.67)
		_link(a,"crest","hair","DaiMao.001","DaiMao.003",.023)
		_link(a,"crest","hair","DaiMao.003","DaiMao.005",.025,.14)
		_link(a,"back","hair","Hou_hair.001","Hou_hair.003",.122,.037)
	else:
		_link(a,"fluke","tail","Tail.04","Fluke.Dorsal",.109,.94)
		_link(a,"tail","tail","Tail.02","Tail.04",.075,.1)
		_link(a,"crest","hair","Ahoge.01","Ahoge.02",.021)
		_link(a,"crest","hair","Ahoge.02","Ahoge.03",.023,.65)
		_link(a,"back","hair","HairBack.02","HairBack.03",.117,.91)
func prepare(a):
	if time==a.phase and root==a.sk.global_transform:return
	if layout.is_empty():build(a)
	root=a.sk.global_transform
	inv=root.affine_inverse()
	skull=a.skull_global()
	inv_skull=skull.affine_inverse()
	radius=a.shell_radius
	time=a.phase
	ratio=maxf(.1,a.ratio)
	capsules.clear()
	for l in layout:
		var start=a.sk.get_bone_global_pose(l[2]).origin
		var end=a.sk.get_bone_global_pose(l[3]).origin
		capsules.append([l[0],l[1],start,end+(end-start)*l[5],l[4]])
func surface(point:Vector3,pad=.016):
	var p=inv*point
	var q=inv_skull*point
	var d=q/radius
	var tol=pad/ratio
	var shell=d.length()
	var gap=(shell-1.)*radius.y
	var side=clampf(p.x/.225,-1.,1.)
	var s=clampf(q.x/.221,-1.,1.)
	var near_head=gap<=tol+.006
	var hit={}
	if near_head:
		var n=(skull.basis*(d/radius)).normalized()
		var id="hair"
		var part="temple"
		if d.y>.536:
			id="head"
			part="lace" if absf(d.z-.296)<.121 else "crown"
		elif d.z>.469 and d.y<-.033 and absf(d.x)<.779:
			id="cheek"
			part="face"
		elif d.z>.492:
			part="fringe"
		elif d.z<-.37:part="back"
		hit={"id":id,"surface":part,"side":s,"normal":n,"depth":maxf(.0,(tol-gap)*ratio),"ref":skull}
		if d.y>.571 and gap<-.017 or d.z>.38 and absf(d.x)<.589 and d.y>.0:return hit
	for c in capsules:
		if absf(c[2].x-p.x)>absf(c[2].x-c[3].x)+c[4]+tol:continue
		if absf(c[2].y-p.y)>absf(c[2].y-c[3].y)+c[4]+tol:continue
		var v=p-Geometry3D.get_closest_point_to_segment(p,c[2],c[3])
		var r=c[4]+tol
		if v.length_squared()>r*r:continue
		if near_head and c[0] in ["strand","back","sleeve","cuff"] and gap<-.029:continue
		var hd=c[1]=="ear" or c[1]=="hair"
		return {"id":c[1],"surface":c[0],"side":s if hd else side,"normal":(root.basis*v).normalized(),"depth":(r-v.length())*ratio,"ref":skull if hd else root}
	if near_head:return hit
	# Torso, skirt and apron. The head and animated hands have priority.
	var y=.22 if blue else .253
	var extent=Vector3(.217,.218,.187) if blue else Vector3(.243,.259,.196)
	var t=(p-Vector3(.0,y,-.002))/extent
	var body=t.length()
	if body<1.+tol/extent.x:
		var part="side" if absf(t.x)>.5 else "torso"
		if t.y<.15:part="apron" if t.z>.44 and absf(t.x)<.571 else "skirt"
		elif t.z>.2 and absf(t.x)<.31:part="bow"
		return {"id":"body","surface":part,"side":side,"normal":(root.basis*(t/extent)).normalized(),"depth":maxf(.0,(1.-body)*extent.x*ratio+pad),"ref":root}
	return {}
func at_waist(point:Vector3):
	# If the wrist has reached the sleeve and the fingers just graze a
	# front curl, support the body. The exposed tips remain pinchable.
	var p=inv*point
	return p.y>.181 and p.y<(.389 if blue else .445) and absf(p.z-.011)<.103 and absf(p.x)>.068 and absf(p.x)<.214
func support(point:Vector3):
	# A grip may start near the waist or upper arms, never the crown,
	# pigtails, face or train. A seated guest's chest follows the pose.
	var at=inv*point
	var high=.523 if blue else .603
	if at.y<.127 or at.y>high:return false
	var horizontal=Vector2(at.x/.318,(at.z-.008)/.239)
	if horizontal.length()>1.:return false
	if at.y>high-.113 and absf(at.x)<.105:return false
	return true

