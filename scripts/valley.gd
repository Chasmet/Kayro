extends RefCounted

var c = 0
var length: float = 450.0
var sites: Array[Vector3] = []
var rng = RandomNumberGenerator.new()
var ground
var stone
var wall
var caches = []
var found = 0
var stage = 0
var root
var height_noise = FastNoiseLite.new()
var batches = {}
var shapes = {}
var movers = []
var plane
var herb
var population
var roadside
var flock
var stops=[]
var leviathan
var eco = false
var wind_timer = 0.0
var step_distance = 0.0
const Atlas = preload("res://scripts/atlas.gd")
var bounds_x = 56
var span = 0.0
var flooded = false
var ocean = false
const CLIMATES = ["da6336","719643","958f87","e39a42","b78954","a7d6ef","dfaa1d","939195","848397","dcc6b1"]
const ZONES = ["Vallon des épaves","Bois des lucioles","Col des stèles","Corniche orbitale","Rives du sanctuaire","Passe du givre","Caldeira rouge","Crêtes suspendues","Avant-poste","Vallée des échos"]

func texture(id,kind):
	return load("res://assets/nature/"+id+"_"+kind+"_1k.jpg")

func mineral(id):
	var mat = StandardMaterial3D.new()
	mat.albedo_texture = texture(id,"diff")
	mat.normal_enabled = true
	mat.normal_texture = texture(id,"nor_gl")
	mat.roughness_texture = texture(id,"rough")
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3.ONE*.31
	return mat

func init(g):
	c = g.chapter
	length = Atlas.LENGTH[c]
	bounds_x = Atlas.WIDTH[c]
	span = length*Atlas.HUBS[c][2]
	flooded = c in [1,4,5,6]
	ocean = c in [4,6]
	g.pitch = -.035
	eco = g.economy
	rng.seed = 7381+c*345
	height_noise.seed = 311+c
	height_noise.frequency = .038
	height_noise.fractal_octaves = 4
	var side = 1 if c%2==0 else -1
	for id in range(5):
		var z = Atlas.HUBS[c][id]*length
		var x = [0,side*54,-side*60,side*56,0][id]
		sites.append(Vector3(x,bed(z),z))
	for n in range(4): stops.append(.5*(sites[n].z+sites[n+1].z))
	root = Node3D.new()
	g.world.add_child(root)
	var mats = Atlas.MATERIALS[c]
	var dirt = mats[0]
	var street = mats[1]
	ground = ShaderMaterial.new()
	ground.shader = preload("res://scripts/valley.gdshader")
	for a in [["dirt",dirt,"diff"],["stone",street,"diff"],["relief",dirt,"nor_gl"],["rock_relief",street,"nor_gl"],["rough",dirt,"rough"],["road_rough",street,"rough"]]:
		ground.set_shader_parameter(a[0],texture(a[1],a[2]))
	ground.set_shader_parameter("tint",Color(CLIMATES[c]).lightened(.64))
	ground.set_shader_parameter("planet",c)
	ground.set_shader_parameter("accent",g.CHAPTERS[c][2])
	g.realm.surface.set_shader_parameter("paving",texture(street,"diff"))
	g.realm.surface.set_shader_parameter("detailed",true)
	ground.set_shader_parameter("snow",.62 if c==5 else 0.0)
	stone = mineral(mats[2])
	ground.set_shader_parameter("cliff",stone.albedo_texture)
	ground.set_shader_parameter("lightweight",eco)
	wall = mineral(mats[3])
	var env = g.world.find_children("*","WorldEnvironment",false,false)[0].environment
	var sky = ShaderMaterial.new()
	sky.shader = preload("res://scripts/sky.gdshader")
	sky.set_shader_parameter("zenith",Color("264970").lerp(g.CHAPTERS[c][3],.53))
	sky.set_shader_parameter("haze",Color("c4d6db").lerp(g.CHAPTERS[c][2],.14))
	sky.set_shader_parameter("cloud_map",g.realm.surface.get_shader_parameter("grain"))
	env.sky.sky_material = sky
	env.ambient_light_sky_contribution = 0.0
	env.ambient_light_energy = .31
	env.tonemap_exposure = .79
	env.fog_density = .0042
	env.fog_height = -2.0
	env.fog_height_density = .085
	env.fog_sun_scatter = .13
	var suns = g.world.find_children("*","DirectionalLight3D",false,false)
	suns[0].light_energy = .83
	suns[0].rotation_degrees = Vector3(-39-6*cos(c),-46+15*sin(c),0)
	suns[0].light_color = Color("fff0d6").lerp(g.CHAPTERS[c][2],.12)
	suns[0].shadow_normal_bias = 1.15
	suns[0].directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	suns[0].directional_shadow_max_distance = 36
	suns[1].light_energy = .18
	g.get_viewport().scaling_3d_scale = .65 if eco else .89
	env.fog_light_color = Color("c2d5dd").lerp(g.CHAPTERS[c][2],.16)
	g.camera.far = 540
	preload("res://scripts/atmosphere.gd").new().apply(g,env,sky)
	build_land(g)
	decorate(g)
	roadside = preload("res://scripts/trail_detail.gd").new()
	roadside.build(self)
	for i in range(3):
		var x = (1 if (i+c)%2 else -1)*(69+i*3)
		var z = length*(.26+.23*i)
		var location = point(x,z)
		var hoop = g.realm.ring(g,location+Vector3.UP*1.35,1.05,g.CHAPTERS[c][2])
		var gem = PrismMesh.new()
		gem.size = Vector3(.66,1.6,.66)
		g.mesh(hoop,gem,Vector3.ZERO,g.mat(Color("ffd992"),true))
		caches.append(hoop)
	preload("res://scripts/districts.gd").new().build(g,self)
	g.landscape.dress(self)
	flush()
	g.checkpoint = point(0,sites[0].z+17)+Vector3.UP*.4
	g.car_spawn = point(3.2,sites[0].z+15)+Vector3.UP*.15
	g.car_spawn.y = maxf(g.car_spawn.y,.18)
	g.player.position = g.checkpoint
	g.player.floor_snap_length = .45
	if not is_instance_valid(g.car): g.build_test_car(g.CHAPTERS[c][2])
	g.car.position = g.car_spawn
	g.update_camera(1)
	g.notify(Atlas.TITLES[c]+" · 3 caches à découvrir",5)

func site(id: int) -> Vector3:
	return sites[id]

func bed(z: float) -> float:
	return Atlas.bed(c,z,length)

# Connect hidden relic alcoves and settlements to the two continuous trails.
func crossroads(x: float,z: float) -> float:
	var d = 100.0
	for hub in sites:
		if absf(z-hub.z)>23: continue
		var reach = 14.0 if hub.x==0 else absf(hub.x)+1
		var dx = maxf(0,absf(x)-reach) if hub.x==0 else absf(x-clampf(x,minf(-32,hub.x),maxf(32,hub.x)))
		d = minf(d,absf(z-hub.z)+dx)
	for i in range(3):
		var mid = length*(.26+.23*i)
		if absf(z-mid)>16: continue
		var off = (1 if (i+c)%2 else -1)*x
		if off>=0 and off<79: d = minf(d,absf(z-mid))
	for stop in stops:
		if absf(z-stop)<18 and absf(x)<=76: d=minf(d,absf(z-stop))
	return d

func path_x(z,side):
	var x = Atlas.path(c,z,length,side)
	var village = sites[0].z
	var shrine = sites[4].z
	var taper = smoothstep(13,54,minf(absf(z-village),absf(z-shrine)))
	var near_hub = minf(absf(z-sites[1].z),minf(absf(z-span),absf(z-sites[3].z)))
	var margin = 29.0+17.0*smoothstep(16,54,near_hub)
	return clampf(x,-margin,margin)*taper

func distance_path(x,z):
	return minf(absf(x-path_x(z,-1)),absf(x-path_x(z,1)))

func height(x: float,z: float):
	return elevation(x,z,distance_path(x,z),crossroads(x,z),bed(minf(z,sites[0].z)))

func elevation(x: float,z: float,path_dist: float,junction: float,base: float):
	var hill = smoothstep(7,38,z)
	var away = smoothstep(3,20,path_dist)*smoothstep(2,7,absf(x))*smoothstep(4,17,junction)
	var noise = height_noise.get_noise_2d(x,z)
	var relief = 3+noise*6.7
	match c:
		0: relief = maxf(0,noise*16+3.8)+2.4*floorf(maxf(0,noise*3))
		1: relief = 5+noise*13
		2: relief = 1+absf(noise)*9+2.6*sin(sqrt(x*x+fposmod(z,90.)*fposmod(z,90.))*.19)
		3: relief = 3.2+absf(noise)*10.0+sin(x*.15+z*.073)*2.1
		4: relief = -4+noise*5
		5: relief = 1.5+absf(noise)*8+absf(sin(.15*x-.08*z))*2.2
		6: relief = -base-3+noise*9
		7:
			var r = Vector2(fposmod(x+30.,60.)-30.,fposmod(z+35.,70.)-35.).length()
			relief = (smoothstep(7,18,r)-smoothstep(18,23,r))*4.4-1.6+noise*2.7
		8: relief = 1.2+absf(sin(x*.35+.07*z+noise))*4+noise*7
		9: relief = .5+noise*3+9*smoothstep(.15,.55,noise)
	var y = hill*(base+away*relief)
	if not ocean:
		y += (35.0+noise*19+9*sin(z*.031))*smoothstep(79,bounds_x,absf(x))
	y += 10*smoothstep(length-5,length+9,z)
	var slope = y
	if flooded:
		var deck = bed(span)
		var d = absf(z-span)
		if c in [1,4,5]:
			var lake = (1.0-smoothstep(2,8,absf(x)))*(1.0-smoothstep(32,68,d))
			slope = lerpf(y,-1.04,lake)
		slope = lerpf(slope,deck,1.0-smoothstep(4,26,d))
	for hub in sites:
		var dz = absf(z-hub.z)
		if dz>26: continue
		var dx = absf(x-hub.x)
		if hub.x==0:
			slope = lerpf(slope,hub.y,(1.0-smoothstep(15,26,dz))*(1.0-smoothstep(17,29,dx)))
		elif dx<24:
			slope = lerpf(slope,hub.y,(1.0-smoothstep(14,25,dz))*(1.0-smoothstep(16,24,dx)))
	if absf(x)>47:
		for stop in stops:
			if absf(z-stop)<30:
				slope=lerpf(slope,bed(stop),(1.-smoothstep(15.,30.,absf(z-stop)))*(1.-smoothstep(8.,20.,absf(absf(x)-68.))))
	return slope

func point(x,z):
	return Vector3(x,height(x,z),z)

func build_land(g):
	# A shared height grid prevents seams and repeated noise evaluation at cell edges.
	# Fine mesh on walkable paths, coarser rock faces at the edge.
	var xs = range(-80,82,2)
	for x in range(84,bounds_x,6):
		xs.push_front(-x)
		xs.append(x)
	xs.push_front(-bounds_x)
	xs.append(bounds_x)
	var stride = xs.size()
	var vertices = PackedVector3Array()
	var colors = PackedColorArray()
	for z in range(6,int(length)+11,2):
		# Both paths and the plateau depend only on the row. The car starts level.
		var left = path_x(z,-1)
		var right = path_x(z,1)
		var base = bed(minf(z,sites[0].z))
		for x in xs:
			var distance = minf(absf(x-left),absf(x-right))
			var junction = crossroads(x,z)
			var p = Vector3(x,elevation(x,z,distance,junction,base),z)
			vertices.append(p)
			var path_d = minf(minf(distance,junction),absf(x) if c in [1,7] else 200.)
			var cavity = (1.0-smoothstep(6,13,absf(x-sites[2].x)))*(1.0-smoothstep(4,9,absf(z-sites[2].z)))
			colors.append(Color(1.0-smoothstep(2.1,4.7,path_d),cavity,smoothstep(-.4,.8,p.y)))
	var rows = int(vertices.size()/stride)
	for start in range(0,rows-1,24):
		var st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for row in range(start,mini(start+25,rows)):
			for col in range(stride):
				var i = row*stride+col
				var across = vertices[i+int(col<stride-1)]-vertices[i-int(col>0)]
				var along = vertices[i+int(row<rows-1)*stride]-vertices[i-int(row>0)*stride]
				var v = vertices[i]
				st.set_normal(along.cross(across).normalized())
				st.set_uv(Vector2(v.x,v.z)*.25)
				# Bake shallow concavities into vertex alpha without a screen-space pass.
				var shade = colors[i]
				if col>=3 and row>=3 and col+3<stride and row+3<rows:
					var rims = vertices[i-3].y + vertices[i+3].y + vertices[i-stride*3].y + vertices[i+stride*3].y
					shade.a = 1.0-clampf((rims-4*v.y)*.048,.0,.36)
				st.set_color(shade)
				st.add_vertex(v)
				if row>start and col>0:
					var k = i-start*stride
					for j in [k-stride-1,k-stride,k,k-stride-1,k,k-1]: st.add_index(j)
		st.generate_tangents()
		var mesh = g.mesh(root,st.commit(),Vector3.ZERO,ground)
		mesh.visibility_range_end = 250 if eco else 390
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.create_trimesh_collision()
	if flooded:
		var water = PlaneMesh.new()
		water.size = Vector2(330,length+12) if ocean else Vector2(16,123)
		var surface = ShaderMaterial.new()
		surface.shader = preload("res://scripts/river.gdshader")
		surface.set_shader_parameter("bump",texture("coast_sand_rocks_02","nor_gl"))
		surface.set_shader_parameter("tint",Color(["162632","18443f","986638","262d50","3d4132","84c1da","9d2414","372a70","734744","1c183d"][c]))
		surface.set_shader_parameter("zone",c)
		var pool = g.mesh(root,water,Vector3(0,-.69 if c in [1,4,5] else (-7 if c in [7,9] else -1.6),length*.5 if ocean else span),surface)
		pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if c==5: ice_shelves()
		for i in range(-5,6):
			var block = g.box(root,Vector3(i*2,bed(span)-.55,span),Vector3(2.01,1.14,4),Color.WHITE,true)
			block.get_child(0).material_override = wall
	# Natural bank with a wide opening into the basin.
	for x in [-1,1]:
		var edge = g.box(root,Vector3(x*(bounds_x+12)*.5,4,6),Vector3(bounds_x-12,14,.4),Color.WHITE,true)
		edge.get_child(0).visible = false

# Broken floes project over the straight edges of the collision grid.
# These shelves stay below path level and use the same material as the ice cliffs.
func ice_shelves():
	var chunks = preload("res://scripts/landmarks.gd").stone_mesh(stone,true)
	var rolls = RandomNumberGenerator.new()
	rolls.seed = 30665
	for bank in [-1,1]:
		for side in [-1,1]:
			for i in range(27 if eco else 46):
				var z = rolls.randf_range(23.8,39.6)
				var edge = 2.25 + .28*sin(z*1.3+side*2.2+bank)
				var x = rolls.randf_range(edge-.58,edge+.59)
				if i%6==0:
					z = rolls.randf_range(23.7,25.9) if i%12==0 else rolls.randf_range(36.,38.3)
					x = rolls.randf_range(.04,2.1)
				var radius = rolls.randf_range(.3,1.52)
				var at = Vector3(x*side,-.77,span+z*bank)
				var rot = Vector3(rolls.randf_range(-.21,.21),rolls.randf_range(0,TAU),rolls.randf_range(-.14,.14))
				batch("stones_ice",chunks,at,Vector3(radius,.27+radius*.23,radius*.73),rot)

func batch(key,shape,pos,scale,angles=Vector3.ZERO):
	if not key.begins_with("far_") and not key.begins_with("grass"):
		key += "_"+str(int(pos.z/36))
	if not batches.has(key):
		batches[key] = []
		shapes[key] = shape
	batches[key].append(Transform3D(Basis.from_euler(angles)*Basis.from_scale(scale),pos))

func flush():
	for key in batches:
		var inst = MultiMeshInstance3D.new()
		var mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = shapes[key]
		mm.instance_count = batches[key].size()
		for i in range(mm.instance_count): mm.set_instance_transform(i,batches[key][i])
		inst.multimesh = mm
		if key.begins_with("grass") or key.begins_with("stones"):
			inst.visibility_range_end = 42 if eco else 61
		elif key.begins_with("masonry") or key.begins_with("outpost"):
			inst.visibility_range_end = 125 if eco else 176
		elif not key.begins_with("far_"):
			inst.visibility_range_end = 70 if eco else 104
		if key.begins_with("grass") or key.begins_with("stones") or key.begins_with("far_"): inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(inst)
	batches.clear()

func cluster(g,leaves):
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(55 if leaves else 11):
		var a = rng.randf_range(0,TAU)
		var axis = Vector3(cos(a),0,sin(a))
		var p = axis*rng.randf_range(0,.72)
		var side = axis.cross(Vector3.UP)*(.16 if leaves else .045)
		var top = p+axis*rng.randf_range(.18,.56)+Vector3.UP*rng.randf_range(.43,1.05)
		if leaves:
			p.y = rng.randf_range(-.45,.45)
			top.y = p.y-rng.randf_range(.08,.52)
		var mid = p.lerp(top,.56)+Vector3.UP*.12
		for v in [p,mid+side,top,p,top,mid-side]:
			st.set_normal((Vector3.UP+axis*.4).normalized())
			st.set_color(Color("304625").lerp(Color("87964b"),rng.randf_range(.16,.88)).darkened(.35 if v==p else 0))
			st.add_vertex(v)
	var mat = g.mat(Color.WHITE)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	st.set_material(mat)
	return st.commit()

func decorate(g):
	var rock = outcrop(5)
	var slag = outcrop(47)
	var trunk = CylinderMesh.new()
	trunk.radial_segments = 7
	trunk.material = mineral("forest_ground_04") if c==1 else g.mat(Color("49362a"))
	trunk.material.albedo_color = Color("78523a")
	trunk.material.uv1_scale = Vector3(.82,.18,.82)
	trunk.top_radius = .14
	trunk.bottom_radius = .39
	var leaves = cluster(g,true)
	var grass = cluster(g,false)
	herb = grass
	preload("res://scripts/horizons.gd").new().build(g,self)
	for i in range(int(length*(1.60 if eco else 3.35))):
		var x = rng.randf_range(-bounds_x+3,bounds_x-3)
		var z = rng.randf_range(11,length-13)
		var d = distance_path(x,z)
		if d<6 or absf(z-span)<5 or absf(x)<7 or crossroads(x,z)<6: continue
		var reserved = false
		for hub in sites:
			if absf(z-hub.z)<15 and absf(x-hub.x)<17: reserved = true
		for stop in stops:
			if absf(z-stop)<17 and absf(absf(x)-68)<11: reserved=true
		if reserved: continue
		if absf(x)>60 and absf(x)<84 and absf(fposmod(z/length-.26+.115,.23)-.115)<.024: continue
		var p = point(x,z)
		if p.y<-.6: continue
		var h = rng.randf_range(1.2,5.9)
		var tree = c==1 and i%5!=0
		if tree:
			h += 4.8
			batch("bark",trunk,p+Vector3.UP*(h*.5-.55),Vector3(1,h*.5,1))
			for j in range(6):
				var angle = 2.4*j
				var offset = Vector3(cos(angle),0,sin(angle))
				var base = p+Vector3.UP*(h-.55-j*.59)
				batch("branches",trunk,base+offset*.67,Vector3(.42,.96,.42),Vector3(0,-angle,-1.25))
				batch("leaves",leaves,base+offset*1.3+Vector3.UP*.45,Vector3(2.1,1.7,2.1))
		else:
			h *= (smoothstep(4,18,d)+.15)*(.68 if c in [7,9,5] else 1.)
			batch("rock" if i%2 else "slab",rock if i%2 else slag,p-Vector3.UP*.25,Vector3(h*1.8,h*rng.randf_range(.85,1.95),h*1.6),Vector3(.19,x,.17))
		if tree or (h>1.55 and absf(x)<78):
			var body = StaticBody3D.new()
			root.add_child(body)
			var shape = CollisionShape3D.new()
			shape.shape = CylinderShape3D.new()
			shape.shape.radius = .38 if tree else h*.66
			shape.shape.height = h*.80 if tree else h*.66
			body.add_child(shape)
			body.position = p+Vector3.UP*(shape.shape.height*.5-.42)
	for i in range(int(length*(3.25 if eco else 7.8))):
		var z = rng.randf_range(11,length-6)
		var x = path_x(z,1 if i%2 else -1)+rng.randf_range(-8,8)
		var size = rng.randf_range(.07,.53)
		if minf(distance_path(x,z),crossroads(x,z))<1.6: continue
		var p = point(x,z)
		if p.y<-.6: continue
		if i%6==0 or c!=1: batch("stones",rock,p,Vector3(size,size*.57,size*1.5))
		else: batch("grass"+str(int(z/36)),grass,p-Vector3.UP*.06,Vector3.ONE*size)
	# Smaller deposits line each trail and continue right through the settlements.
	for i in range(130 if eco else 245):
		var z = rng.randf_range(sites[0].z-22,sites[0].z+26)
		var x = (1 if i%2 else -1)*rng.randf_range(1.7,8)
		var p = point(x,z)
		var size = rng.randf_range(.07,.44)
		if c==1 and i%5: batch("grassD",grass,p-Vector3.UP*.06,Vector3.ONE*size*2)
		else: batch("stones",rock,p,Vector3(size*1.6,size,size),Vector3(.23,i,.1))
	for sign_x in [-1,1]:
		for i in range(23):
			var s = rng.randf_range(2.6,7.5)
			batch("bank",rock,Vector3(sign_x*(15+i*4),-.65,5),Vector3(s*1.4,s*1.8,s),Vector3(.1,i,.37))
	preload("res://scripts/landmarks.gd").new().build(g,self)

func outcrop(seed_value):
	var raw = SphereMesh.new()
	raw.radial_segments = 9
	raw.rings = 5
	var arrays = raw.get_mesh_arrays()
	var verts = arrays[Mesh.ARRAY_VERTEX]
	for i in range(verts.size()):
		var p = verts[i]*2.0
		var m = maxf(.2,maxf(absf(p.x),maxf(absf(p.y),absf(p.z))))
		var scale = .8+.10*sin(seed_value+p.x*4.+p.y*6.)+.09*cos(7*p.z-5*p.y)
		var shape = p.lerp(p/m,.56)*scale
		shape.x+=.21*shape.y
		shape.y*=.77+.18*shape.z
		verts[i]=shape*.56
	arrays[Mesh.ARRAY_VERTEX]=verts
	var out=ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	out.surface_set_material(0,stone)
	return out

func populate(g):
	population = preload("res://scripts/colonists.gd").new()
	population.setup(g,self)
	if c in [1,3,4]:
		flock = preload("res://scripts/sky_flock.gd").new()
		flock.create(g,self)
	if c==4:
		leviathan = Node3D.new()
		root.add_child(leviathan)
		var swimmer = load("res://assets/characters/bosses/variants/boss_05_leviathor_variante_25d_anime.glb").instantiate()
		leviathan.add_child(swimmer)
		g.normalize_visual(swimmer,2.4)
		var clips = g.find_anim(swimmer)
		clips.get_animation("swim").loop_mode = Animation.LOOP_LINEAR
		clips.play("swim")
	if c in [0,1,3,4]:
		plane = Node3D.new()
		root.add_child(plane)
		var jet = load(g.MODELS["Jet" if c in [0,3,9] else "Sirocco"]).instantiate()
		plane.add_child(jet)
		g.normalize_visual(jet,3.8)
		var engine = g.find_anim(jet)
		if engine and engine.has_animation("Moteurs"):
			engine.get_animation("Moteurs").loop_mode = Animation.LOOP_LINEAR
			engine.play("Moteurs")

func tick(g,dt):
	var pos = g.player.position
	if flock: flock.update(g,self,dt)
	if pos.z < -17:
		population.hide_all()
		root.visible = true
		g.camera.far = 540
		return
	root.visible = true
	g.camera.far = 540
	if pos.z>6:
		wind_timer -= dt
		if wind_timer<=0:
			wind_timer = 1.15
			g.score.play(6,[0,4,-3,6,1,7,-9,9,-7,-5][c]+2*sin(g.elapsed),-24)
			if not g.score.intensity:
				# Use different textures along exposed ridges, the vents and the wharf.
				if c in [1,4,5]: g.score.play(7,3*sin(g.elapsed)+c,-28)
				elif c in [6,8]: g.score.play(4,-14,-30)
				elif c in [7,9]: g.score.play(0,c+8,-31)
			var shore = Vector2(pos.x,pos.z-span).length()
			if c in [1,4,5] and shore<32: g.score.play(7,1,-17-shore*.7)
		if g.car_mode=="" and g.player.is_on_floor():
			step_distance += Vector2(g.player.velocity.x,g.player.velocity.z).length()*dt
			if step_distance>1.55:
				step_distance = 0
				g.score.play(8,[1,-6,-8,5,-4,7,-2,-9,0,9][c]+2*sin(12*g.elapsed),-28 if g.crouching else -20)
	if leviathan:
		var t = g.elapsed*.45
		leviathan.position = Vector3(3.85+1.7*sin(t),-1.62+.44*sin(3*t),span-31+4*cos(t))
		leviathan.rotation.y = atan2(1.7*cos(t),-4*sin(t))
	if plane:
		var theta = g.elapsed*.26
		plane.position = Vector3(80*sin(theta),28+6*cos(theta*2),length*.52+92*cos(theta))
		plane.rotation = Vector3(.06,theta+PI/2,-.25)
	population.update(g,self,dt)
	for hoop in caches:
		if not hoop.visible: continue
		hoop.rotate_y(dt)
		if hoop.position.distance_to(pos+Vector3.UP)<2.8:
			hoop.visible = false
			found += 1
			g.hp = mini(g.rpg.max_hp(),g.hp+25)
			if g.logbook: g.logbook.save_route()
			g.award_discovery("relique-%d" % found)
			g.score.play(5,12)
			g.notify("Relique %d/3 · +2 dégâts permanents ce niveau" % found,3)
	if pos.z<length*.48 and stage==0 and g.player.is_on_floor():
		stage = 1
		g.checkpoint = pos+Vector3.UP*.3
		g.notify("Point de contrôle enregistré",2)
	if pos.z<6 and stage<2 and (not g.logbook or g.logbook.index==5):
		stage = 2
		g.checkpoint = Vector3(0,.35,3)
		g.notify(g.Realm.GOALS[c]+" · Traverse les anneaux",3)
