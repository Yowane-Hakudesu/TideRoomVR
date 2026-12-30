extends RefCounted
## Controller grip space. +Y is the back of the resting hand, -Z the fingertips.
## Entries describe curl, forearm roll, lateral reach, forward reach and elevation.
## Handle coordinates use the actual authored local pivot of the rigid body.
const POSES={
	"wand":[.775,1.42,.045,.029,.0,Vector3(.0,-.077,.0)],
	"mug":[.875,1.491,.0375,.026,.009,Vector3(.077,.006,.0)],
	"watering":[.829,1.523,.039,.024,.002,Vector3(.177,.021,.0)],
	"book":[.284,1.032,.044,.068,-.011,Vector3(.094,.003,.042)],
	"shell":[.29,1.19,.079,.059,.0,Vector3.ZERO],
	"biscuit":[.361,1.345,.046,.051,-.008,Vector3(.053,.008,.021)],
	"star":[.194,1.18,.197,.073,-.02,Vector3.ZERO],
	"whale":[.195,1.156,.201,.097,-.027,Vector3.ZERO],
	"feed":[.498,1.477,.094,.026,.0,Vector3.ZERO],
	"ball":[.261,1.334,.131,.046,-.019,Vector3.ZERO],
	"ship":[.301,1.396,.129,.086,.0,Vector3.ZERO],
	"friend":[.177,1.213,.0,.0,.0,Vector3.ZERO]}
static func rotation(h):
	var key=h.item.key
	var right=h.i==1
	var b=Basis(Vector3.UP,h.t.basis.get_euler().y)
	if (not right and key in ["watering","mug"]) or key=="ship":b*=Basis(Vector3.UP,PI)
	if key in ["book","biscuit","star"]:b*=Basis(Vector3.RIGHT,.586 if key!="biscuit" else 1.045)
	return h.t.basis.inverse()*b
static func contact(h):
	var key=h.item.key
	var p=POSES.get(key,POSES.shell)
	var s=1. if h.i else -1.
	var point=Vector3(-s*p[2],p[4],-p[3])
	var local=p[5]
	if key=="book":
		local=Vector3((.158 if h.item.opened else .081)*s,.0,.037)
	elif key=="biscuit":local.x*=s
	elif key not in ["wand","mug","watering"]:local=h.item.ctr
	return h.t*(point+h.rotate*(h.item.ctr-local))
