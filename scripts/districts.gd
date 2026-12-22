extends RefCounted

# A kit of local stone, oxidised alloy and coloured glass for the ten settlements.
# Models are batched by mesh and sector. Only solid walls and trunks need physics.
var library = {}
var valley
var random = RandomNumberGenerator.new()
var palette
var shade

func build(g,v):
	valley = v
	random.seed = 48529 + v.c*421
	palette = g.CHAPTERS[v.c][2].lerp(Color("f5cd91"),.32)
	shade = Color(["365a3e","284c39","7b733c","26524a","255951","34494f","663d2b","3b5653","5a5738","354459"][v.c])
	var metal = g.mat(Color("343b42").lerp(palette,.10))
	metal.metallic = .62
	metal.roughness = .48
	var roof = v.stone.duplicate()
	roof.albedo_color = Color("7a6152").lerp(palette,.26)
	var lintel = v.wall.duplicate()
	lintel.albedo_color = Color("a99d85")
	var materials = {"brick":v.wall,"band":lintel,"roof":roof,"trim":metal,"panel":g.mat(Color("1d222b")),"amber":g.mat(Color("ffc271"),true),"aura":g.mat(palette,true),"wood":g.mat(Color("503c27"))}
	for name in materials:
		var box = BoxMesh.new()
		box.material = materials[name]
		library[name] = box
	var boulder = SphereMesh.new()
	boulder.radial_segments = 10
	boulder.rings = 5
	boulder.material = v.stone
	library["crag"] = boulder
	var shard = CylinderMesh.new()
	shard.top_radius = .015
	shard.radial_segments = 5
	shard.rings = 1
	shard.material = materials["aura"]
	library["spire"] = shard
	var trunk = CylinderMesh.new()
	trunk.top_radius = .11
	trunk.bottom_radius = .39
	trunk.radial_segments = 7
	trunk.rings = 1
	trunk.material = materials["wood"]
	library["trunk"] = trunk
	library["fir"] = evergreen(g)
	village(v.site(0))
	forest(v.site(1))
	cave(v.site(2))
	ruin(v.site(3))
	observatory(v.site(4),g)
	for i in range(3):
		var pos = v.caches[i].position-Vector3.UP*1.35
		var dir = signf(pos.x)
		# Sheltered side pockets for relics. Leave the approach from the trails clear.
		for flank in [-1,1]:
			for j in range(4):
				var at = pos+Vector3((j-2)*1.6*dir,0,flank*(4+j*.27))
				at.y = v.height(at.x,at.z)
				chunk("crag",at,Vector3(3.2,3.8+j,3.1),Vector3(.32,j+.45,.18))
				solid(at,Vector3(1.7,2.6,1.8))
		chunk("band",pos-Vector3.UP*.13,Vector3(2.4,.28,2.4))
		for s in [-1,1]:
			chunk("spire",pos+Vector3(dir,.45,s*1.0),Vector3(.32,.54,.32),Vector3(s*.32,0,-dir*.25))

func chunk(key,p,size,rot=Vector3.ZERO):
	valley.batch("outpost_"+key,library[key],p,size,rot)

func solid(p,size,rot=Vector3.ZERO):
	var body = StaticBody3D.new()
	var shape = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	body.position = p
	body.rotation = rot
	valley.root.add_child(body)

func village(p):
	for s in [-1,1]:
		for i in range(-1,2):
			var base = p+Vector3(s*(10.8+random.randf_range(-.7,.7)),0,i*8.15)
			var h = 3.65+random.randf_range(-.26,.62)
			if (valley.c+i+s)%3==0: h += 2.8
			var center = base+Vector3.UP*(h*.5-.24)
			var size = Vector3(6,h+.48,6.45)
			chunk("brick",center,size)
			solid(center,size)
			for y in [.18,h-.14]:
				chunk("band",base+Vector3.UP*y,Vector3(6.32,.37,6.76))
			for z in [-2.9,2.9]:
				chunk("trim",base+Vector3(-s*3,h*.5,z),Vector3(.25,h,.25))
			# Deep door frames, lit transoms, corrugated sloped eaves and solar fins.
			chunk("panel",base+Vector3(-s*3.04,1.28,0),Vector3(.25,2.56,1.62))
			chunk("aura",base+Vector3(-s*3.18,2.41,0),Vector3(.055,.105,1.35))
			chunk("trim",base+Vector3(-s*3.48,2.78,0),Vector3(1.12,.18,2.32),Vector3(0,0,s*.14))
			for sign_z in [-1,1]:
				for y in [1.73,4.52]:
					if y>h-.5: continue
					var window = base+Vector3(-s*3.08,y,sign_z*1.94)
					chunk("trim",window,Vector3(.22,1.28,1.25))
					chunk("amber",window-Vector3.RIGHT*s*.13,Vector3(.09,.92,.84))
					chunk("panel",window-Vector3.RIGHT*s*.20,Vector3(.07,.97,.095))
				chunk("roof",base+Vector3(0,h+.66,sign_z*1.74),Vector3(7,.40,4.0),Vector3(.36*sign_z,0,0))
				chunk("trim",base+Vector3(0,h+.13,sign_z*3.5),Vector3(7.1,.19,.2))
			chunk("trim",base+Vector3(0,h+1.43,0),Vector3(7.16,.22,.35))
			chunk("band",base+Vector3(1.7*s,h+1,-1.7),Vector3(.86,2.58,.84))
			chunk("amber",base+Vector3(1.7*s,h+2.32,-1.7),Vector3(.82,.13,.8))
		for z in [-4,4]:
			var mast = p+Vector3(s*6.92,0,z)
			chunk("wood",mast+Vector3.UP*2.35,Vector3(.22,4.7,.22))
			chunk("aura",mast+Vector3.UP*4.82,Vector3(.24,.4,.24))
	for z in [-4,4]:
		for i in range(-4,5):
			var x = 1.52*i
			var line = p+Vector3(x,4.04+.016*x*x,z)
			chunk("trim",line,Vector3(1.58,.048,.048),Vector3(0,0,.032*x))
			if i%2==0:
				chunk("amber",line-Vector3.UP*.2,Vector3(.18,.37,.18))

func evergreen(g):
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Serrated skirts with independent, drooping boughs and dark undersides.
	for level in range(8):
		var u = level/8.0
		var r = .26*(1.0-u*.82)
		var count = 8 if valley.eco else 13
		for i in range(count):
			var angle = TAU*i/count+level*1.73
			var axis = Vector3(cos(angle),0,sin(angle))
			var lateral = Vector3(-axis.z,0,axis.x)
			var h = Vector3.UP*(.33+.625*u)
			var tip = h+axis*r*random.randf_range(.8,1.2)-Vector3.UP*random.randf_range(.07,.15)
			var fork = h.lerp(tip,.67)
			var center = h.lerp(tip,.56)+Vector3.UP*.045
			var left = fork-lateral*r*.31
			var right = fork+lateral*r*.31
			var tint = shade.lightened(.14*u+random.randf_range(.0,.08))
			if valley.c==5: tint = tint.lerp(Color("e0edf3"),.17+u*.44)
			for vert in [h,left,center,left,tip,center,center,tip,right,center,right,h]:
				st.set_normal((Vector3.UP+axis*.82+lateral*(.48 if vert==left else -.48)).normalized())
				st.set_color(tint.darkened(.44) if vert==h else tint)
				st.add_vertex(vert)
	var material = g.mat(Color.WHITE)
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(material)
	return st.commit()

func forest(p):
	var side = signf(p.x)
	# Keep the middle of the clearing and a corridor down to both paths open.
	for i in range(56 if valley.eco else 96):
		var x = random.randf_range(8,47)*side
		var z = p.z + random.randf_range(-36,36)
		if absf(z-p.z)<5 or Vector2(x-p.x,z-p.z).length()<8: continue
		if valley.distance_path(x,z)<4.4 or valley.crossroads(x,z)<4.5: continue
		var at = valley.point(x,z)-Vector3.UP*.53
		var h = random.randf_range(7.4,15.2)
		chunk("trunk",at+Vector3.UP*(h*.46),Vector3(h*.078,h*.46,h*.078))
		chunk("fir",at,Vector3.ONE*h,Vector3(0,x,0))
		solid(at+Vector3.UP*(h*.42),Vector3(.47,h*.87,.47))
	for i in range(18):
		var a = TAU*i/18
		var pos = p+Vector3(cos(a)*7,0,sin(a)*7)
		if absf(pos.z-p.z)<2.5: continue
		chunk("crag",pos,Vector3(1.06,1.18,1.26),Vector3(0,a,.13))
		chunk("spire",pos+Vector3.UP*.75,Vector3(.22,.3,.22),Vector3(.2,a,.17))

func cave(p):
	var s = signf(p.x)
	for flank in [-1,1]:
		for j in range(-2,3):
			var cliff = p+Vector3(j*4*s,2.2,flank*9)
			var h = random.randf_range(12,17)
			chunk("crag",cliff,Vector3(8,h,6.4),Vector3(.08,j*.25,.09))
		solid(p+Vector3(0,3.2,flank*8.4),Vector3(19,8.5,4.2))
		for j in range(7):
			var ledge = p+Vector3(s*(j*2-6),.5,5.75*flank)
			chunk("spire",ledge,Vector3(.65,random.randf_range(.62,1.6),.7),Vector3(-.2*flank,j,-.28*s))
			chunk("crag",ledge-Vector3.UP*.6,Vector3(1.5,1.24,2.37))
	for j in range(-2,3):
		chunk("crag",p+Vector3(s*10,3,j*4),Vector3(6,15,7),Vector3(.25,j*.13,0))
		chunk("crag",p+Vector3(s*j*3.7,9,0),Vector3(10,7.3,21),Vector3(0,.06*j,.08))
	solid(p+Vector3(s*10,3,0),Vector3(5,9,17))
	solid(p+Vector3(0,8.2,0),Vector3(19,5.5,18))
	# High ceiling protects the chase camera. The open portal faces the bridge.
	for i in range(13):
		var tip = p+Vector3(s*random.randf_range(-7,7),5.58,random.randf_range(-5,5))
		chunk("spire",tip,Vector3(.35,.68,.38),Vector3(PI,0,.24))
	chunk("aura",p+Vector3(s*6.82,2,0),Vector3(.18,.22,6))

func ruin(p):
	var s = signf(p.x)
	for i in range(13):
		var a = -2.44+i*.407
		var pos = p+Vector3(s*9.5*cos(a),0,9.5*sin(a))
		var h = random.randf_range(2.1,7.8)
		chunk("brick",pos+Vector3.UP*(h*.5-.21),Vector3(1.54,h+.42,1.54),Vector3(0,a,.038))
		solid(pos+Vector3.UP*h*.5,Vector3(1.38,h,1.38))
		for y in [.22,h]:
			chunk("band",pos+Vector3.UP*y,Vector3(2.16,.56,2.16),Vector3(0,a,0))
		for j in range(4):
			chunk("crag",pos+Vector3(random.randf_range(-1,1),0,random.randf_range(-1,1)),Vector3(.88,.7,.71),Vector3(0,j,.24))
	for i in range(5):
		var pos = p+Vector3(s*10.4,1.5,(i-2)*3)
		chunk("brick",pos,Vector3(1.7,4.3,3.3))
		solid(pos,Vector3(1.7,4.3,3.3))

func observatory(p,g):
	for s in [-1,1]:
		for z in [-8,0,8]:
			var foot = p+Vector3(s*8,0,z)
			var h = 8 if z==0 else 5
			chunk("band",foot+Vector3.UP*.7,Vector3(2.5,1.45,2.5))
			chunk("brick",foot+Vector3.UP*h*.5,Vector3(1.65,h,1.65))
			solid(foot+Vector3.UP*h*.5,Vector3(1.7,h,1.7))
			chunk("aura",foot+Vector3.UP*(h-.15),Vector3(1.87,.26,1.87))
			chunk("spire",foot+Vector3.UP*(h+1.23),Vector3(1.6,1.24,1.6))
	var orb = SphereMesh.new()
	orb.radial_segments = 20
	orb.rings = 8
	orb.radius = 1.05
	orb.height = 2.10
	var core = g.mesh(valley.root,orb,p+Vector3.UP*7.9,g.mat(palette,true))
	for i in range(3):
		var torus = TorusMesh.new()
		torus.rings = 34
		torus.ring_segments = 6
		torus.inner_radius = 1.65+i*.62
		torus.outer_radius = torus.inner_radius+.11
		var band = g.mesh(core,torus,Vector3.ZERO,library["trim"].material if i==1 else library["amber"].material)
		band.rotation = Vector3(i*.94,i*1.24,.46)
	var spin = core.create_tween().set_loops()
	spin.tween_property(core,"rotation:y",TAU,21)
	spin.tween_property(core,"rotation:y",0.0,0.0)
