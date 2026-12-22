extends RefCounted

# A separate silhouette and navigation landmark for every valley. No collision or
# processing nodes. The same small set of meshes is shared by the entire horizon.
const PALETTE = [
	["503e37","a45233","32404c","6f3324","ffad38","84ddec"],
	["274c38","836048","453b28","548445","ffd474","6be9a6"],
	["c68b52","e0b56d","392c35","bd742e","ffca56","62e0f8"],
	["263455","485076","101937","5b3376","de68ff","35defd"],
	["286065","6f9e96","165362","de6842","58ffd9","ffc183"],
	["a9d8f6","bbddf1","244267","5183ac","7de8ff","ffa954"],
	["4c3235","693732","241e26","ab3921","ff5c17","ffb62f"],
	["645784","7f7f9d","272441","7863ae","bb83ff","7ddcec"],
	["4b4d51","767966","232d34","853636","ff4848","ffd086"],
	["8c7e9c","fff6e2","55496b","d6a53c","ffda76","fffbec"]]
var v
var palette = {}
var meshes = {}
var randgen = RandomNumberGenerator.new()

func build(g, valley):
	v = valley
	randgen.seed = 56159 + v.c*931
	for i in range(6):
		var ink = Color(PALETTE[v.c][i])
		var material
		if i<2:
			# Only colour needs triplanar samples at this distance.
			material = (v.stone if i==0 else v.wall).duplicate()
			material.normal_enabled = false
			material.normal_texture = null
			material.roughness_texture = null
			material.uv1_scale = Vector3.ONE*.033
			material.albedo_color = Color(ink.r*1.6,ink.g*1.6,ink.b*1.6)
		else:
			material = g.mat(ink,i>=4)
			if i>=4: material.emission_energy_multiplier = 1.65
			if i==2: material.metallic = .25
		palette[i] = material
	# Side architecture follows the whole route and stops outside the flight path.
	var count = 8 if v.eco else 13
	for side in [-1,1]:
		for i in range(count):
			var z = v.length*(i+randgen.randf_range(.15,.83))/count
			var x = side*randgen.randf_range(122,177)
			var h = randgen.randf_range(46,114)
			var p = Vector3(x,-8,z)
			match v.c:
				0: derrick(p,h,side)
				1: redwood(p,h)
				2: temple(p+Vector3.RIGHT*side*36,h)
				3: tower(p,h,side)
				4: stack(p,h*.61,side)
				5: glacier(p+Vector3.RIGHT*side*15,h,side)
				6: caldera(p,h,i)
				7: asteroid(p+Vector3.UP*h,randgen.randf_range(15,35))
				8: keep(p,h,side)
				9: needle(p,h)
	# Default view points down the -Z axis. Leave the low sky open for aircraft.
	var middle = Vector3(-7,62,v.length-280)
	match v.c:
		0: shipyard(middle)
		1: tree_village(middle)
		2: solar_gate(middle)
		3: transit(middle)
		4: flotilla(middle)
		5: ice_station(middle)
		6: foundry(middle)
		7: orrery(middle)
		8: citadel(middle)
		9: palace(middle)

# Primitive extents are normalised to a one-metre bounding box.
func put(kind: String, ink: int, p: Vector3, size: Vector3, angle=Vector3.ZERO):
	var key = "far_"+kind+str(ink)
	if not meshes.has(key):
		var m
		match kind:
			"orb":
				m = SphereMesh.new()
				m.radial_segments = 12
				m.rings = 5
			"hoop":
				m = TorusMesh.new()
				m.rings = 40
				m.ring_segments = 6
				m.inner_radius = .456
				m.outer_radius = .5
			"pillar","spire","pyramid","mesa":
				m = CylinderMesh.new()
				m.height = 1
				m.radial_segments = 4 if kind=="pyramid" else (7 if kind=="mesa" else 12)
				m.rings = 1
				if kind=="spire" or kind=="pyramid": m.top_radius = .005
				if kind=="mesa": m.top_radius = .34
			_: m = BoxMesh.new()
		m.material = palette[ink]
		meshes[key] = m
	v.batch(key,meshes[key],p,size,angle)

func box(ink,p,x,y,z,rot=Vector3.ZERO):
	put("box",ink,p,Vector3(x,y,z),rot)

func beam(ink,a: Vector3,b: Vector3,w: float,depth: float=0.0):
	var dir = b-a
	var roll = atan2(dir.y,Vector2(dir.x,dir.z).length())
	put("box",ink,(a+b)*.5,Vector3(dir.length()+.04,w,depth if depth>0 else w),Vector3(0,-atan2(dir.z,dir.x),roll))

func loop(ink,p,d,rot):
	put("hoop",ink,p,Vector3.ONE*d,rot)

func derrick(p,h,s):
	box(1,p+Vector3.UP*h*.34,25,h*.68,32)
	box(2,p+Vector3.UP*h*.68,30,4,36)
	for k in [-1,1]:
		box(3,p+Vector3(0,h*.84,6*k),4,h*.34,4)
	var tip = p+Vector3.UP*h
	box(2,tip,54,4,16)
	beam(3,tip+Vector3(-s*25,2,0),tip+Vector3(4*s,16,0),1.6)
	box(4,tip+Vector3(-s*24,-6,0),1.4,11,1.4)

func shipyard(p):
	# A broken carrier with a separated bow, exposed deck ribs and engine bells.
	var yaw = -.15
	var roll = -.11
	var angles = Vector3(0,yaw,roll)
	var axis = Basis.from_euler(angles)
	box(1,p+axis*Vector3(-13,0,0),75,10,19,angles)
	box(2,p+axis*Vector3(-13,-5,0),67,3,14,angles)
	box(3,p+axis*Vector3(-18,6,0),51,4,12,angles)
	for i in range(8):
		var off = -46+9.0*i
		box(2,p+axis*Vector3(off,0,0),1.5,12,20,angles)
		box(4,p+axis*Vector3(off+4,2,9.7),5,.8,.6,angles)
	for i in [0,1,2]:
		var thruster = p+axis*Vector3(-48+i*8,-1,12)
		put("pillar",2,thruster,Vector3(8,7,8),Vector3(PI*.5,0,0))
		put("pillar",5,thruster+Vector3.BACK*3.65,Vector3(5,.6,5),Vector3(PI*.5,0,0))
	box(1,p+Vector3(44,0,2),25,9,16,Vector3(.1,.17,.22))
	for i in [0,1,2]:
		beam(3,p+Vector3(19,i*2-4,6),p+Vector3(29+i*1.2,i*1.6-4,6),.85)
	var mast = p+Vector3(-23,13,0)
	box(1,mast,13,9,11)
	box(4,mast+Vector3(0,2,5.6),13,1.4,.4)
	box(2,mast+Vector3(0,10,0),1,14,1)

func redwood(p,h):
	put("mesa",2,p+Vector3.UP*h*.5,Vector3(15,h,15))
	var n = 4 if v.eco else 7
	for j in range(n):
		var a = TAU*j/n
		var twig = p+Vector3(16*cos(a),h*(.76+.18*sin(2*a)),16*sin(a))
		beam(2,p+Vector3.UP*h*.57,twig,3.8)
		put("orb",3 if j%2 else 0,twig+Vector3.UP*5,Vector3(33,18,26),Vector3(.16,a,.15))
	put("orb",3,p+Vector3.UP*h,Vector3(40,23,41))

func hut(p):
	put("pillar",1,p+Vector3.UP*3.5,Vector3(12,7,12))
	put("spire",3,p+Vector3.UP*10,Vector3(18,9,18))
	put("pillar",4,p+Vector3.UP*4,Vector3(12.2,1.2,12.2))
	put("pillar",2,p,Vector3(17,1.25,17))

func tree_village(p):
	var z = p.z
	for s in [-1,1]:
		var trunk = Vector3(s*120,-5,z)
		redwood(trunk,106)
		beam(2,Vector3(120*s,31,z),Vector3(s*53,71,z),7)
		put("orb",3,Vector3(67*s,76,z),Vector3(64,20,33))
	# A curved suspension bridge and lanterns, with cabins hanging from the canopy.
	for i in range(-10,11):
		var x = i*9.6
		var y = .002*x*x
		box(1,Vector3(x,52+y,z),9.95,1.3,4,Vector3(0,0,atan(.004*x)))
		box(2,Vector3(x,58+y*.82,z),9.9,.55,.55,Vector3(0,0,atan(.0033*x)))
		box(2,Vector3(x,55+y*.91,z),.46,6-y*.18,.46)
		if i%2==0: box(4,Vector3(x,50+y,z),1.4,2.4,1.4)
	for k in [-4,-1,2,5]:
		hut(Vector3(k*11,52+.002*k*k*121,z))

func temple(p,h):
	var u = p+Vector3.UP*h*.44
	put("pyramid",1,u,Vector3(h*.92,h*.88,h*.92),Vector3(0,.785,0))
	put("pyramid",3,p+Vector3.UP*h*.80,Vector3(h*.18,h*.17,h*.18),Vector3(0,.785,0))
	for j in range(3):
		box(1,p+Vector3.UP*(6+j*4),h*.70-5*j,5,h*.70-5*j)

func solar_gate(p):
	# Inverted temple and detached solar capstone.
	var base = p+Vector3.DOWN*4
	put("pyramid",1,base,Vector3(55,18,55),Vector3(PI,.785,0))
	box(3,p+Vector3.UP*5,40,2,40)
	box(4,p+Vector3.UP*6,39,.63,39)
	put("pyramid",3,p+Vector3.UP*24,Vector3(44,28,44),Vector3(0,.785,0))
	loop(4,p+Vector3(0,18,-24),61,Vector3(PI*.5,0,0))
	for s in [-1,1]:
		for j in range(3):
			var u = p+Vector3(s*(32+j*10),j*5,0)
			box(1,u,4,22,4)
			put("pyramid",4,u+Vector3.UP*13,Vector3(6,5,6),Vector3(0,.785,0))

func tower(p,h,s):
	var size = randgen.randf_range(13,25)
	box(1,p+Vector3.UP*h*.5,size,h,size)
	box(2,p+Vector3.UP*h*.89,size*.8,h*.35,size*.82)
	for j in range(1,9,2 if v.eco else 1):
		box(4 if j%2 else 5,p+Vector3.UP*h*j*.10,size+.8,1,size+.8)
	box(4,p+Vector3(-s*size*.42,h*.68,size*.51),1.4,h*.47,.52)
	box(2,p+Vector3.UP*1.14*h,1,h*.20,1)

func transit(p):
	# Two elevated express lines and suspended skyscrapers.
	for s in [-1,1]:
		tower(Vector3(s*112,-5,p.z),115,s)
		var rot = Vector3(0,.19*s,.07*s)
		var u = p+Vector3(0,s*7+6,0)
		box(2,u,259,3,8,rot)
		box(4 if s==1 else 5,u+Vector3.UP,259,.75,9,rot)
		for j in range(-2,3):
			var carriage = u+Basis.from_euler(rot)*Vector3(10*j+s*21,3.6,0)
			box(1,carriage,9.4,4,5,rot)
			box(5,carriage+Vector3.BACK*2.7,8.5,1.2,.3,rot)
	for j in range(-3,4):
		var h = 16+15*absf(sin(j*2.3))
		var u = p+Vector3(j*17,11+h*.5,-25)
		box(2,u,12,h,12)
		box(4 if j%2 else 5,u+Vector3(4,0,6.1),1.3,h,.4)
		box(1,u+Vector3.UP*h*.5,13,2,13)

func stack(p,h,s):
	put("mesa",0,p+Vector3.UP*h*.5,Vector3(49,h,41))
	put("orb",1,p+Vector3.UP*h,Vector3(38,5,32))
	box(4,p+Vector3(-s*19,h*.5,0),3,h,8)
	hut(p+Vector3.UP*(h+1))
	hut(p+Vector3(s*10,h,-9))

func flotilla(p):
	# Luminous gas floats carry fishing platforms and hanging nets.
	for i in range(3):
		var u = p+Vector3((i-1)*38,11*absf(i-1),-absf(i-1)*18)
		put("orb",1,u+Vector3.UP*8,Vector3(34,21,24))
		for j in [-1,0,1]:
			loop(4,u+Vector3.RIGHT*8*j,22-2*j*j,Vector3(0,0,PI*.5))
		box(2,u-Vector3.UP*8,19,2,10)
		hut(u-Vector3.UP*8)
		for s in [-1,1]:
			beam(2,u+Vector3(8*s,-8,4),u+Vector3(13*s,4,4),.6)
			box(5,u+Vector3(7*s,-10,2),1.3,3,1.3)

func glacier(p,h,s):
	for j in range(3):
		var height = h*(1.0-.17*j)
		var u = p+Vector3(-s*j*11,height*.46,9*(j%2))
		put("mesa",0,u,Vector3(32,height,29),Vector3(.08,j,.14*s))
		put("spire",1,u+Vector3.UP*height*.55,Vector3(20,height*.17,18),Vector3(.08,j,.14*s))

func ice_station(p):
	put("orb",1,p+Vector3.UP*2,Vector3(76,15,34))
	for j in range(-2,3):
		var h = 16+22*absf(cos(j*1.4))
		var u = p+Vector3(j*13,5,0)
		put("orb",3,u,Vector3(18,h,18))
		put("pillar",4,u+Vector3.UP*4,Vector3(18,1,18))
		put("spire",0,u+Vector3.DOWN*8,Vector3(13,15,16),Vector3(PI,j,.1*j))
	for s in [-1,1]:
		var u = p+Vector3(s*48,-2,-6)
		put("spire",0,u+Vector3.UP*16,Vector3(11,54,14),Vector3(0,0,-s*.18))
		loop(4,u+Vector3.UP*18,16,Vector3(.31,.1,s*.14))

func caldera(p,h,i):
	if i%2:
		var u = p+Vector3.UP*h*.41
		put("mesa",0,u,Vector3(56,h,51))
		put("pillar",4,u+Vector3.UP*h*.49,Vector3(39,3,36))
		for j in range(5):
			var a = j*TAU/5
			var dir = Vector3(cos(a),0,sin(a))
			beam(4,u+dir*19+Vector3.UP*h*.5,u+dir*28-Vector3.UP*h*.4,2.5)
	else:
		var u=p+Vector3.UP*h*.5
		put("pillar",1,u,Vector3(19,h,18))
		put("pillar",3,u+Vector3.UP*h*.36,Vector3(22,5,22))
		put("pillar",5,u+Vector3.UP*h*.5,Vector3(18,4,18))

func foundry(p):
	for s in [-1,1]:
		var u = Vector3(117*s,-5,p.z)
		caldera(u,127,0)
		for z in [-9,9]:
			beam(2,u+Vector3(0,107,z),p+Vector3(20*s,6,z),2.4)
	for j in range(5):
		put("pillar",2 if j%2==0 else 4,p+Vector3.UP*(j*4-5),Vector3(43-j*3,4,39-j*3))
	for i in range(12):
		var a = TAU*i/12
		box(1,p+Vector3(20*cos(a),3,18*sin(a)),4,22,4,Vector3(0,-a,.14))
	put("spire",5,p+Vector3.UP*28,Vector3(19,39,19))
	loop(4,p+Vector3.UP*15,60,Vector3(-.2,.14,.12))

func asteroid(p,r):
	put("mesa",0,p,Vector3(r,r*.68,r*.84),Vector3(PI,.1*r,.2))
	put("spire",3,p+Vector3.UP*r*.42,Vector3(.38*r,.53*r,.33*r),Vector3(.28,r,.3))

func orrery(p):
	asteroid(p+Vector3.DOWN*3,31)
	var pivot = p+Vector3.UP*15
	put("orb",5,pivot,Vector3.ONE*12)
	for i in range(4):
		loop(4 if i%2 else 1,pivot,32+i*11,Vector3(.8+i*.27,i*.46,.74*i))
		var pos = pivot+Vector3(cos(i*1.9)*24,sin(i*1.9)*15,0)
		put("orb",3,pos,Vector3.ONE*5)
	for s in [-1,1]:
		asteroid(p+Vector3(48*s,7*s,-12),23)
		loop(4,p+Vector3(48*s,13*s,-12),31,Vector3(-.35,0,.24*s))

func keep(p,h,s):
	box(1,p+Vector3.UP*h*.45,28,h*.93,34)
	box(2,p+Vector3.UP*h*.90,32,8,39)
	for j in [-1,0,1]:
		box(1,p+Vector3(0,h*.95,j*14),29,9,9)
		box(4,p+Vector3(-s*16,h*.90,j*14),1,1,6)
	box(3,p+Vector3(-s*14.1,h*.64,4),1,h*.40,5)
	box(2,p+Vector3.UP*h*1.05,1,h*.16,1)

func citadel(p):
	for s in [-1,1]:
		keep(Vector3(113*s,-5,p.z),107,s)
		box(1,p+Vector3(s*58,0,0),120,16,20)
		box(2,p+Vector3(s*57,-7,0),119,4,23)
		beam(2,p+Vector3(104*s,-18,0),p+Vector3(45*s,-4,0),6)
	for i in range(-2,3):
		var u = p+Vector3(i*19,11,0)
		box(2,u,15,8,17)
		box(4,u+Vector3(0,1,8.7),13,1,.65)
		for s in [-1,1]:
			beam(1,u+Vector3(3*s,0,8),u+Vector3(3*s,4,16),1.55)
	# Rotated radar plate and feed horn.
	box(1,p+Vector3.UP*20,11,19,12)
	put("pillar",3,p+Vector3.UP*33,Vector3(26,3,24),Vector3(.85,.44,0))
	beam(2,p+Vector3.UP*33,p+Vector3(5,42,10),1)
	put("orb",5,p+Vector3(5,42,10),Vector3.ONE*3)

func needle(p,h):
	put("pillar",1,p+Vector3.UP*h*.39,Vector3(21,h*.79,21))
	put("spire",3,p+Vector3.UP*h*.90,Vector3(21,h*.29,21))
	for t in [.36,.74]:
		put("pillar",3,p+Vector3.UP*h*t,Vector3(23,2,23))

func palace(p):
	var base = p-Vector3.UP*5
	put("pyramid",1,base+Vector3.DOWN*1.4,Vector3(88,15,52),Vector3(PI,.785,0))
	box(3,base+Vector3.UP*6,67,2,26)
	for i in range(-3,4):
		var h = 34.0-absf(i)*7
		var u = base+Vector3(i*9,7,0)
		put("pillar",1,u+Vector3.UP*h*.5,Vector3(8,h,8))
		put("pillar",3,u+Vector3.UP*h,Vector3(9,1,9))
		put("spire",3,u+Vector3.UP*(h+6),Vector3(9,14,9))
		box(5,u+Vector3(0,h*.54,4),1.25,h*.66,.5)
	for s in [-1,1]:
		loop(4,p+Vector3(19*s,19,-13),41,Vector3(PI*.5,0,0))
		for i in range(5):
			var u = p+Vector3(s*32,7+i*2,0)
			beam(1,u,u+Vector3(s*(23+i*3),i*4,0),2.5,5)
