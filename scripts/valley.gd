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
var leviathan
var eco = false
var wind_timer = 0.0
var step_distance = 0.0
var bounds_x = 56
const CLIMATES = ["89965a","678848","d4b37b","6d866f","72a897","96adaf","a77a57","778583","686a63","8d749f"]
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
	mat.uv1_scale = Vector3.ONE*.28
	return mat

func init(g):
	c = g.chapter
	length = [450,534,496,480,538,564,510,570,526,600][c]
	eco = g.economy
	rng.seed = 7381+c*345
	height_noise.seed = 311+c
	height_noise.frequency = .038
	height_noise.fractal_octaves = 4
	var side = 1 if c%2==0 else -1
	for marker in [Vector2(0,.92),Vector2(side*33,.733),Vector2(-side*35,.49),Vector2(side*34,.28),Vector2(0,.073)]:
		var z = marker.y*length
		sites.append(Vector3(marker.x,bed(z),z))
	root = Node3D.new()
	g.world.add_child(root)
	var dirt = "coast_sand_rocks_02" if c in [2,4,5] else "rocky_terrain_02"
	ground = ShaderMaterial.new()
	ground.shader = preload("res://scripts/valley.gdshader")
	for a in [["dirt",dirt,"diff"],["stone","rocks_ground_01","diff"],["relief",dirt,"nor_gl"],["rock_relief","rocks_ground_01","nor_gl"],["rough",dirt,"rough"]]:
		ground.set_shader_parameter(a[0],texture(a[1],a[2]))
	ground.set_shader_parameter("tint",Color(CLIMATES[c]).lightened(.2))
	ground.set_shader_parameter("snow",.62 if c==5 else 0.0)
	stone = mineral("rock_wall_02")
	wall = mineral("mossy_brick")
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
	g.camera.far = 370
	build_land(g)
	decorate(g)
	for i in range(3):
		var x = (1 if (i+c)%2 else -1)*(32+i*3)
		var z = length*(.26+.23*i)
		var location = point(x,z)
		var hoop = g.realm.ring(g,location+Vector3.UP*1.35,1.05,g.CHAPTERS[c][2])
		var gem = PrismMesh.new()
		gem.size = Vector3(.66,1.6,.66)
		g.mesh(hoop,gem,Vector3.ZERO,g.mat(Color("ffd992"),true))
		caches.append(hoop)
	preload("res://scripts/districts.gd").new().build(g,self)
	flush()
	g.checkpoint = point(0,length-9)+Vector3.UP*.4
	g.car_spawn = point(3.2,length-11)+Vector3.UP*.15
	g.car_spawn.y = maxf(g.car_spawn.y,.18)
	g.player.position = g.checkpoint
	g.player.floor_snap_length = .45
	if not is_instance_valid(g.car): g.build_test_car(g.CHAPTERS[c][2])
	g.car.position = g.car_spawn
	g.update_camera(1)
	g.notify(ZONES[c]+" · 3 caches à découvrir",5)

func site(id: int) -> Vector3:
	return sites[id]

func bed(z: float) -> float:
	return sin(z/length*TAU*1.6+c)*2.1+2.9+1.35*sin(z*.043)

# Connect hidden relic alcoves and settlements to the two continuous trails.
func crossroads(x: float,z: float) -> float:
	var d = 100.0
	for hub in sites:
		if absf(z-hub.z)>23: continue
		var reach = 14.0 if hub.x==0 else absf(hub.x)+1
		var dx = maxf(0,absf(x)-reach) if hub.x==0 else absf(x-clampf(x,minf(0,hub.x),maxf(0,hub.x)))
		d = minf(d,absf(z-hub.z)+dx)
	for i in range(3):
		var mid = length*(.26+.23*i)
		if absf(z-mid)>16: continue
		var off = (1 if (i+c)%2 else -1)*x
		if off>6 and off<42: d = minf(d,absf(z-mid))
	return d

func split(z: float):
	return smoothstep(.08,.38,z/length)*(1.0-smoothstep(.61,.91,z/length))

func path_x(z,side):
	return split(z)*(side*(17+3.3*sin(z*.049+c)) + 2.3*sin(z*.08+c))

func distance_path(x,z):
	return minf(absf(x-path_x(z,-1)),absf(x-path_x(z,1)))

func height(x: float,z: float):
	var t = z/length
	var hill = smoothstep(7,29,z)*(1.0-smoothstep(length-28,length-15,z))
	var away = smoothstep(3,20,distance_path(x,z))*smoothstep(2,7,absf(x))*smoothstep(4,17,crossroads(x,z))
	var lake = (1.0-smoothstep(2,8,absf(x)))*smoothstep(.31,.43,t)*(1.0-smoothstep(.55,.67,t))
	var base = bed(z)
	var y = hill*(base+height_noise.get_noise_2d(x,z)*away*6.7+away*3)
	y += 13*smoothstep(42,56,absf(x))+9*smoothstep(length-5,length+9,z)
	# The ford leaves feet in shallow water. A graded stone approach reaches the bridge.
	var slope = lerpf(y,-1.04,lake)
	var span = length*.49
	var deck = sin(.49*TAU*1.6+c)*2.1+2.9+1.35*sin(span*.043)
	var approach = (1.0-smoothstep(2.0,6.0,absf(x)))*(1.0-smoothstep(3.0,22.0,absf(z-span)))
	slope = lerpf(slope,deck,approach)
	# Grade both bridge approaches to the same level, without curbs.
	if absf(z-length*.49)<11 and absf(x)<21:
		var mid = length*.49
		var level = deck
		var land = smoothstep(5,9,absf(x))*(1.0-smoothstep(11,21,absf(x)))
		slope = lerpf(slope,level,land*(1.0-smoothstep(2,11,absf(z-mid))))
	for hub in sites:
		var dz = absf(z-hub.z)
		if dz>25: continue
		var dx = absf(x-hub.x)
		if hub.x==0:
			slope = lerpf(slope,hub.y,(1.0-smoothstep(12,21,dz))*(1.0-smoothstep(15,26,dx)))
		elif dx<24:
			slope = lerpf(slope,hub.y,(1.0-smoothstep(11,21,dz))*(1.0-smoothstep(10,22,dx)))
	return slope

func point(x,z):
	return Vector3(x,height(x,z),z)

func build_land(g):
	# A shared height grid prevents seams and repeated noise evaluation at cell edges.
	const STRIDE = 57
	var vertices = PackedVector3Array()
	var colors = PackedColorArray()
	for z in range(6,int(length)+11,2):
		for x in range(-56,57,2):
			var p = point(x,z)
			vertices.append(p)
			var path_d = minf(distance_path(x,z),crossroads(x,z))
			var cavity = (1.0-smoothstep(6,13,absf(x-sites[2].x)))*(1.0-smoothstep(4,9,absf(z-sites[2].z)))
			colors.append(Color(1.0-smoothstep(2.1,4.7,path_d),cavity,smoothstep(-.4,.8,p.y)))
	var rows = int(vertices.size()/STRIDE)
	for start in range(0,rows-1,24):
		var st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for row in range(start,mini(start+25,rows)):
			for col in range(STRIDE):
				var i = row*STRIDE+col
				var across = vertices[i+int(col<56)]-vertices[i-int(col>0)]
				var along = vertices[i+int(row<rows-1)*STRIDE]-vertices[i-int(row>0)*STRIDE]
				var v = vertices[i]
				st.set_normal(along.cross(across).normalized())
				st.set_uv(Vector2(v.x,v.z)*.25)
				st.set_color(colors[i])
				st.add_vertex(v)
				if row>start and col>0:
					var k = i-start*STRIDE
					for j in [k-STRIDE-1,k-STRIDE,k,k-STRIDE-1,k,k-1]: st.add_index(j)
		st.generate_tangents()
		var mesh = g.mesh(root,st.commit(),Vector3.ZERO,ground)
		mesh.visibility_range_end = 145 if eco else 220
		mesh.create_trimesh_collision()
	var water = PlaneMesh.new()
	water.size = Vector2(17,length*.32)
	var surface = ShaderMaterial.new()
	surface.shader = preload("res://scripts/river.gdshader")
	surface.set_shader_parameter("bump",texture("coast_sand_rocks_02","nor_gl"))
	surface.set_shader_parameter("tint",Color("1e6669").lerp(g.CHAPTERS[c][2],.16))
	var pool = g.mesh(root,water,Vector3(0,-.69,length*.49),surface)
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# A raised stone shortcut links the two trails across the basin.
	var mid = length*.49
	var top = (height(-10,mid)+height(10,mid))*.5
	for i in range(-5,6):
		var y = top
		var block = g.box(root,Vector3(i*2,y-.52,mid),Vector3(2.01,1,4),Color.WHITE,true)
		block.get_child(0).material_override = wall
		if i%2==0:
			g.box(root,Vector3(i*2,y-5,mid),Vector3(1.5,9,3.8),Color.WHITE,true).get_child(0).material_override = wall
	# Keep the approaches to the old jump course intact.
	for x in [-1,1]:
		var edge = g.box(root,Vector3(x*31.8,4,6),Vector3(48.5,14,.4),Color.WHITE,true)
		edge.get_child(0).material_override = stone

func batch(key,shape,pos,scale,angles=Vector3.ZERO):
	if key!="ridge" and not key.begins_with("grass"):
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
		elif key!="ridge":
			inst.visibility_range_end = 70 if eco else 104
		if key.begins_with("grass") or key.begins_with("stones") or key=="ridge": inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	var rock = SphereMesh.new()
	rock.radial_segments = 8
	rock.rings = 4
	rock.material = stone
	var trunk = CylinderMesh.new()
	trunk.radial_segments = 7
	trunk.material = g.mat(Color("49362a"))
	trunk.top_radius = .14
	trunk.bottom_radius = .39
	var leaves = cluster(g,true)
	var grass = cluster(g,false)
	var brick = BoxMesh.new()
	brick.material = wall
	var saved_seed = rng.state
	var ridge = peak()
	rng.state = saved_seed
	for i in range(96):
		var a = TAU*i/96
		var radius = rng.randf_range(103,178)
		var pos = Vector3(signf(sin(a))*maxf(94,absf(sin(a))*radius),-14,cos(a)*(radius+length*.48)+length*.5)
		if pos.z< -45 or pos.z>length+48: pos.x = sin(a)*radius
		var h = rng.randf_range(25,94)
		batch("ridge",ridge,pos,Vector3(66,h*1.52,57),Vector3(.1,a,rng.randf_range(-.38,.38)))
	for i in range(620 if eco else 1190):
		var x = rng.randf_range(-53,53)
		var z = rng.randf_range(11,length-13)
		var d = distance_path(x,z)
		if d<6 or absf(z-length*.49)<4 or absf(x)<7 or crossroads(x,z)<6: continue
		var reserved = false
		for hub in sites:
			if absf(z-hub.z)<15 and absf(x-hub.x)<17: reserved = true
		if reserved: continue
		if absf(x)>28 and absf(x)<43 and absf(fposmod(z/length-.26+.115,.23)-.115)<.024: continue
		var p = point(x,z)
		var h = rng.randf_range(1.2,5.9)
		var tree = i%3==0 and (c not in [2,5,6,8] or i%12==0)
		if tree:
			h += 2.8
			batch("bark",trunk,p+Vector3.UP*(h*.5-.55),Vector3(1,h*.5,1))
			for j in range(5):
				var angle = 2.4*j
				var offset = Vector3(cos(angle),0,sin(angle))
				var base = p+Vector3.UP*(h-.55-j*.59)
				batch("branches",trunk,base+offset*.67,Vector3(.42,.96,.42),Vector3(0,-angle,-1.25))
				batch("leaves",leaves,base+offset*1.3+Vector3.UP*.45,Vector3(2.1,1.7,2.1))
		else:
			h *= smoothstep(4,17,d)+.25
			batch("rock",rock,p-Vector3.UP*.35,Vector3(h*1.4,h*1.15,h*1.6),Vector3(.21,x,.36))
		if tree or h>1.55:
			var body = StaticBody3D.new()
			root.add_child(body)
			var shape = CollisionShape3D.new()
			shape.shape = CylinderShape3D.new()
			shape.shape.radius = .32 if tree else h*.6
			shape.shape.height = h if tree else h*.6
			body.add_child(shape)
			body.position = p+Vector3.UP*(shape.shape.height*.5-.42)
	for i in range(1350 if eco else 3900):
		var z = rng.randf_range(11,length-6)
		var x = path_x(z,1 if i%2 else -1)+rng.randf_range(-12,12)
		var size = rng.randf_range(.17,.74)
		if minf(distance_path(x,z),crossroads(x,z))<2.6: continue
		var p = point(x,z)
		if i%4==0: batch("stones",rock,p,Vector3(size,size*.57,size*1.5))
		else: batch("grass"+str(int(z/36)),grass,p-Vector3.UP*.06,Vector3.ONE*size)
	for t in [.14,.39,.64,.85]:
		var z = t*length
		for side in [-1,1]:
			if (t==.85 or t==.14) and side==1: continue
			var x = 0 if (t==.14 or t==.85) else path_x(z,side)
			var p = point(x,z)
			for s in [-1,1]:
				var column = g.box(root,p+Vector3(s*4,2,0),Vector3(1.36,8,1.87),Color.WHITE,true)
				column.get_child(0).visibility_range_end = 125 if eco else 176
				column.get_child(0).material_override = wall
				for y in [0,5.7]:
					batch("masonry",brick,p+Vector3(s*4,y,0),Vector3(1.92,.64,2.25))
			for i in range(15):
				var a = PI*(i+.5)/15
				batch("masonry",brick,p+Vector3(4*cos(a),5.9+4*sin(a),0),Vector3(1.38,.87,1.7),Vector3(0,0,a))
			var rune = g.realm.ring(g,p+Vector3.UP*8.15,.66,g.CHAPTERS[c][2])
			rune.rotate_y(.12)

func populate(g):
	var fauna = [
		["Renard","Lapin"],["Chevreuil","Herisson","ecureuil"],["triceraptor"],
		["Blaireau"],["Sanglier","Chevreuil"],["Lynx","Ourson"],["triceraptor"],
		["Lapin","Renard"],["Blaireau","Lynx"],["Ourson","Chevreuil"]][c]
	for i in range(fauna.size()):
		var key = fauna[i]
		var side = -1 if i%2 else 1
		var z = length*(.80-i*.21)
		var x = path_x(z,side)+side*2.4
		var actor = Node3D.new()
		root.add_child(actor)
		actor.position = point(x,z)
		var model = load(g.MODELS[key]).instantiate()
		actor.add_child(model)
		var h = {"Renard":.66,"Lapin":.38,"Chevreuil":1.55,"Herisson":.29,"ecureuil":.32,"triceraptor":3.45,"Blaireau":.54,"Sanglier":1.12,"Lynx":.89,"Ourson":.93}[key]
		g.normalize_visual(model,h)
		movers.append({"node":actor,"base_y":model.position.y,"anim":g.find_anim(model),"home":actor.position,"phase":i*2.8,"panic":0.0,"key":key})
	if c==4:
		leviathan = Node3D.new()
		root.add_child(leviathan)
		var swimmer = load("res://assets/characters/bosses/variants/boss_05_leviathor_variante_25d_anime.glb").instantiate()
		leviathan.add_child(swimmer)
		g.normalize_visual(swimmer,2.4)
		var clips = g.find_anim(swimmer)
		clips.get_animation("swim").loop_mode = Animation.LOOP_LINEAR
		clips.play("swim")
	if c in [0,2,3,5,8,9]:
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
	if pos.z < -17:
		root.visible = false
		g.camera.far = 150
		return
	root.visible = true
	g.camera.far = 370
	if pos.z>6:
		wind_timer -= dt
		if wind_timer<=0:
			wind_timer = 1.15
			g.score.play(6,2*sin(g.elapsed),-23)
			var shore = Vector2(pos.x,pos.z-length*.49).length()
			if shore<32: g.score.play(7,1,-17-shore*.7)
		if g.car_mode=="" and g.player.is_on_floor():
			step_distance += Vector2(g.player.velocity.x,g.player.velocity.z).length()*dt
			if step_distance>1.55:
				step_distance = 0
				g.score.play(8,-3+2*sin(12*g.elapsed),-28 if g.crouching else -20)
	if leviathan:
		var t = g.elapsed*.45
		leviathan.position = Vector3(3.85+1.7*sin(t),-1.62+.44*sin(3*t),length*.39+4*cos(t))
		leviathan.rotation.y = atan2(1.7*cos(t),-4*sin(t))
	if plane:
		var theta = g.elapsed*.26
		plane.position = Vector3(80*sin(theta),28+6*cos(theta*2),length*.52+92*cos(theta))
		plane.rotation = Vector3(.06,theta+PI/2,-.25)
	for a in movers:
		var animal = a.node
		var d = pos.distance_to(animal.position)
		animal.visible = d<78
		if a.anim: a.anim.active = d<78
		if d>78: continue
		var time = g.elapsed+a.phase
		var dir = animal.position-pos
		dir.y = 0
		var flee = d<4.2
		var rest = sin(time*.61)>.36
		var next = a.home+Vector3(1.7*sin(time*.45),0,3*cos(time*.33))
		if flee: next = animal.position+dir.normalized()*2.2
		elif rest: next = animal.position
		var delta = next-animal.position
		delta.y = 0
		if a.key=="ecureuil":
			var hop = absf(sin(time*(15.0 if flee else 8.0))) if delta.length()>.05 else 0.0
			animal.get_child(0).position.y = a.base_y+.12*hop
			animal.rotation.x = -.24*hop
		if delta.length()>.05:
			var step = delta.limit_length(dt*(4.1 if flee else 1.3))
			var test = animal.position+step
			if test.distance_to(a.home)<9 and height(test.x,test.z)>-.3:
				animal.position = point(test.x,test.z)
				animal.rotation.y = lerp_angle(animal.rotation.y,atan2(step.x,step.z),minf(1,5*dt))
		g.play_first_clip(a.anim,["run","trot","walk"] if flee else (["eat","look","idle"] if rest else ["walk","trot","idle"]))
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
		g.notify("Point de contrôle · Rejoins les arches",2)
	if pos.z<6 and stage<2 and (not g.logbook or g.logbook.index==5):
		stage = 2
		g.checkpoint = Vector3(0,.35,3)
		g.notify(g.Realm.GOALS[c]+" · Traverse les anneaux",3)

# Radial mountain ridges with a broken snowline, shared between instances.
func peak():
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(10):
		var h = row/9.0
		for i in range(18):
			var a = TAU*i/18
			var r = (.55-h*.48)*rng.randf_range(.73,1.19)
			var pos = Vector3(cos(a)*r+.09*h,h*.64-.11+rng.randf_range(-.047,.047),sin(a)*r)
			st.set_color(Color("747772").lerp(Color("e0e6ea"),smoothstep(.64,.99,h+rng.randf_range(-.12,.1))))
			st.add_vertex(pos)
			if row>0:
				var k = row*18+i
				var j = row*18+(i+1)%18
				for v in [k-18,j-18,k,k,j-18,j]: st.add_index(v)
	for i in range(1,17):
		for v in [162,162+i,163+i]: st.add_index(v)
	st.generate_normals()
	var mat = stone.duplicate()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	return st.commit()
