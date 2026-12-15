extends RefCounted

const ROUTES = [
	[0,0,0,0],[-2,3,-3,2],[3,3,-2,-3],[-3,0,3,-3],[1,-3,2,-1],
	[-3,-2,2,3],[2,-2,-3,3],[0,3,0,-3],[-2,2,-2,2],[3,-3,3,0]]
const GOALS = ["Stabilise le gantelet","Purifie les racines","Accorde les bornes","Pirate les relais","Ouvre les vannes","Rallume les ancrages","Refroidis les réacteurs","Rétablis les portails","Libère les captifs","Unifie les échos"]
const REWARDS = ["Gantelet stabilisé","Grappin","Onde de résonance","Charge ionique","Bulle de pression","Ancrage thermique","Surcharge","Pas dimensionnel","Bouclier de phase","Cœur restauré"]
var surface = ShaderMaterial.new()
var pickups = []
var portal
var motes
var collected = 0

func setup(g,env,light,base,tint):
	var c = g.chapter
	var noise = FastNoiseLite.new()
	noise.seed = 477+c
	noise.frequency = 0.023 if c != 5 else 0.043
	noise.fractal_octaves = 5
	noise.noise_type = FastNoiseLite.TYPE_CELLULAR if c in [2,5,6] else FastNoiseLite.TYPE_SIMPLEX
	var tex = NoiseTexture2D.new()
	tex.width = 512
	tex.height = 512
	tex.seamless = true
	tex.generate_mipmaps = true
	tex.noise = noise
	surface.shader = preload("res://scripts/terrain.gdshader")
	surface.set_shader_parameter("grain",tex)
	surface.set_shader_parameter("stone",base.lightened(.12))
	surface.set_shader_parameter("vein",tint)
	surface.set_shader_parameter("metal",1.0 if c in [0,3,4,8] else .15)
	surface.set_shader_parameter("frost",.85 if c in [4,5,7,9] else .1)
	surface.set_shader_parameter("lava",1.4 if c == 6 else .0)
	var sky = Sky.new()
	var gradient = ProceduralSkyMaterial.new()
	gradient.sky_top_color = base.darkened(.68)
	gradient.sky_horizon_color = tint.lerp(base,.48)
	gradient.ground_horizon_color = gradient.sky_horizon_color
	gradient.ground_bottom_color = base.darkened(.82)
	sky.sky_material = gradient
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.16
	env.fog_density = .029 if c == 4 else .012
	light.directional_shadow_max_distance = 32
	var rim = DirectionalLight3D.new()
	g.world.add_child(rim)
	rim.rotation_degrees = Vector3(-19,145,0)
	rim.light_color = tint
	rim.light_energy = .83
	motes = CPUParticles3D.new()
	motes.amount = 98
	motes.lifetime = 5
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(8,6,14)
	motes.gravity = Vector3(.13,-.52 if c in [1,2,5] else .38,0)
	motes.scale_amount_min = .012
	motes.scale_amount_max = .047
	var dust = QuadMesh.new()
	dust.material = g.mat(tint,true)
	dust.material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	motes.mesh = dust
	g.world.add_child(motes)
	portal = ring(g,Vector3(0,2.1,-134),2.3,tint)
	portal.visible = false
	for i in range(3):
		var pos = Vector3(ROUTES[c][i+1],1.1,[-44,-77,-111][i])
		var gem = ring(g,pos,.78,tint)
		var core = PrismMesh.new()
		core.size = Vector3(.55,1.1,.55)
		g.mesh(gem,core,Vector3.ZERO,g.mat(tint,true))
		pickups.append(gem)

func ring(g,p,r,tint):
	var torus = TorusMesh.new()
	torus.inner_radius = r*.93
	torus.outer_radius = r
	torus.rings = 36
	torus.ring_segments = 8
	var node = g.mesh(g.world,torus,p,g.mat(tint,true))
	node.rotation.x = PI/2
	return node

func tick(g,delta):
	motes.position = g.player.position + Vector3(0,3,-7)
	for gem in pickups:
		if not gem.visible: continue
		gem.rotate_y(delta*1.6)
		gem.position.y = 1.1+.18*sin(g.elapsed*2.7)
		if gem.position.distance_to(g.player.position+Vector3.UP) < 1.85:
			gem.visible = false
			collected += 1
			g.hp = mini(100,g.hp+18)
			g.score.play(5,5+collected*3)
			g.notify(GOALS[g.chapter]+"  %d/3 · +18 PV" % collected,2)
	portal.visible = g.boss_defeated
	if portal.visible: portal.rotate_object_local(Vector3.UP,delta)

func landmark(g,p,h,tint,rng):
	var c = g.chapter
	var shape
	match c:
		1:
			shape = CylinderMesh.new()
			shape.top_radius = .2
			shape.bottom_radius = .93
			shape.height = h
			shape.radial_segments = 9
			for i in range(3):
				var leaves = SphereMesh.new()
				leaves.radial_segments = 10
				leaves.rings = 5
				var crown = g.mesh(g.world,leaves,p+Vector3(cos(i*2.1),h-.6*i,sin(i*2.1)),g.mat(tint.darkened(.48+.08*i)))
				crown.scale = Vector3(4,1.8,3)
		2,5,6:
			shape = CylinderMesh.new()
			shape.radial_segments = [6,5,8][[2,5,6].find(c)]
			shape.height = h
			shape.top_radius = .04 if c == 5 else 1.35
			shape.bottom_radius = 1.8
		4,7,9:
			var hoop = ring(g,p+Vector3.UP*h*.53,h*.42,tint)
			hoop.rotation.z = .48 if c == 7 else 0.0
			hoop.rotation.y = rng.randf_range(-.7,.7)
			shape = Octagon.new_mesh(h*.5)
		_:
			shape = BoxMesh.new()
			shape.size = Vector3(2.4,h,2.4)
			var neon = g.box(g.world,p+Vector3(0,h*.56,1.23),Vector3(.22,h*.74,.08),tint,false,true)
			if c == 3: neon.scale = Vector3(8,.04,1)
	var body = g.mesh(g.world,shape,p+Vector3.UP*h*.5,surface)
	body.visibility_range_end = 63
	if c in [5,7,9]: body.rotation.z = rng.randf_range(-.46,.46)

class Octagon:
	static func new_mesh(h):
		var stone = CylinderMesh.new()
		stone.radial_segments = 8
		stone.height = h
		stone.top_radius = .7
		stone.bottom_radius = .08
		return stone
