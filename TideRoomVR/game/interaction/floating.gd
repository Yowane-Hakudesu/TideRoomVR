extends Node3D
## Tiny acknowledgements in the room. No full-screen flashes or camera shake.
const SOAP=preload("res://interaction/soap.gdshader")
var pools={}
var flying=[]
var home
var rng=RandomNumberGenerator.new()
var amount=32
var enabled=true
var pops=0
signal burst_near(hand_pos)
func setup(room,tier):
	name="LittleThings"
	home=room
	rng.randomize()
	amount=34 if tier>0 else 18
	var orb=SphereMesh.new()
	orb.radius=1.
	orb.height=2.
	orb.radial_segments=14
	orb.rings=8
	var bubble=ShaderMaterial.new()
	bubble.shader=SOAP
	add_pool("soap",orb,bubble)
	var shape=SphereMesh.new()
	shape.radius=1.
	shape.height=2.
	shape.radial_segments=8
	shape.rings=4
	for id in ["aqua","gold","rose","drop","crumb"]:
		var color={"aqua":"78EBE4","gold":"FFDA76","rose":"FFA6AC","drop":"91DBFA","crumb":"D29954"}[id]
		add_pool(id,shape,home.matte(color))
	var star=home.make_prop("star")
	if star:
		add_pool("star",star.mesh,star.material_override)
		star.free()
	var heart=ArrayMesh.new()
	var ar=[]
	ar.resize(Mesh.ARRAY_MAX)
	var verts=PackedVector3Array()
	for j in range(30):
		verts.append(Vector3.ZERO)
		for k in [j,j+1]:
			var t=TAU*k/30.
			verts.append(Vector3(sin(t)**3,(13.*cos(t)-5.*cos(t*2.)-2.*cos(t*3.)-cos(4.*t))/16.,0))
	ar[Mesh.ARRAY_VERTEX]=verts
	heart.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ar)
	var heart_mat=home.matte("FF8999")
	heart_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	heart_mat.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	heart_mat.billboard_keep_scale=true
	add_pool("heart",heart,heart_mat)
func add_pool(id,mesh,mat):pools[id]=[mesh,mat,[]]
func spawn(id,p,v,size,life,gravity=.0):
	if not enabled or flying.size()>=amount or not id in pools:return
	var pool=pools[id]
	var node
	if pool[2].is_empty():node=home.thing(pool[0],p,pool[1],self)
	else:node=pool[2].pop_back()
	node.visible=true
	node.position=p
	node.scale=Vector3.ONE*size*.12
	node.rotation=Vector3.ZERO
	flying.append({"m":node,"v":v,"s":size,"span":life,"life":life,"gravity":gravity,"k":id})
func joy(g,heart=true):
	var w=g.actor.crown()+Vector3.UP*.045
	for j in range(4):
		var side=1. if j%2==0 else -1.
		var p=w+Vector3(.136*side*g.height,.026+(j%3)*.034,rng.randf_range(-.1,.09))
		spawn("heart" if heart and j==0 else ("gold" if j%2==1 else "aqua"),p,Vector3(side*(.19-.031*j),.33-.053*j,.01),.053 if j==0 else .017,.99+j*.073,-.136)
func glitter(p:Vector3,n=8):
	for i in range(n):
		var a=TAU*float(i)/n
		spawn(["gold","rose","aqua"][i%3],p,Vector3(.33*cos(a),rng.randf_range(.36,.82),.33*sin(a)),.014,rng.randf_range(.52,.96),-1.66)
func stream(p,q,n=9):
	for j in range(n):
		var vel=(q-p)*1.7+Vector3(rng.randf_range(-.17,.16),.965+j*.066,rng.randf_range(-.13,.12))
		spawn("drop",p,vel,.012,.49+j*.013,-4.04)
func crumbs(p,n=10):
	for j in range(n):
		var drift=Vector3(.026*sin(j*2.87),-.182-.011*j,.082*cos(j*2.27))
		spawn("crumb",p+Vector3(-.167,.052,.951*sin(1.7*j)),drift,.015,2.49+j*.153)
func blow(p:Vector3,forward:Vector3):
	for j in range(9):
		var f=forward*rng.randf_range(.106,.392)
		var dir=f+Vector3(rng.randf_range(-.215,.215),rng.randf_range(.133,.357),rng.randf_range(-.215,.215))
		spawn("soap",p+dir*.33,dir,rng.randf_range(.039,.103),rng.randf_range(3.12,6.1),.011)
func pop_near(p:Vector3):
	for f in flying:
		if f.k=="soap" and f.life>.33 and f.span-f.life>.31 and p.distance_squared_to(f.m.position)<(f.s+.071)**2:
			f.life=.13
			pops+=1
			burst_near.emit(p)
			return true
	return false
func tick(dt):
	for i in range(flying.size()-1,-1,-1):
		var f=flying[i]
		f.life-=dt
		var node=f.m
		if f.life<.001 or node.position.y>3.854:
			node.visible=false
			pools[f.k][2].append(node)
			flying.remove_at(i)
			continue
		var age=f.span-f.life
		node.position+=dt*f.v
		f.v.y+=f.gravity*dt
		if f.k=="soap":
			node.position.x+=.076*dt*sin(age*3.1+i)
		var a=smoothstep(.0,.142,age)*smoothstep(.0,.311,f.life)
		var size=maxf(.0001,f.s*a)
		node.scale=Vector3.ONE*size
		if f.k=="drop":node.scale.y=size*1.72

