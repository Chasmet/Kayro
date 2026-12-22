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
	surface.set_shader_parameter("stone",base.darkened(.22))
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
	env.tonemap_exposure = .93
	env.fog_density = .029 if c == 4 else .012
	light.directional_shadow_max_distance = 32
	var rim = DirectionalLight3D.new()
	g.world.add_child(rim)
	rim.rotation_degrees = Vector3(-19,145,0)
	rim.light_color = tint
	rim.light_energy = .51
	motes = CPUParticles3D.new()
	motes.amount = 24 if g.economy else 98
	motes.lifetime = 5
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(8,6,14)
	motes.gravity = Vector3(.13,-.52 if c in [1,2,5] else .38,0)
	motes.scale_amount_min = .38
	motes.scale_amount_max = 1.0
	var dust = SphereMesh.new()
	dust.radius = .017
	dust.height = .034
	dust.rings = 2
	dust.radial_segments = 5
	dust.material = g.mat(tint,true)
	motes.mesh = dust
	g.world.add_child(motes)
	portal = ring(g,Vector3(0,2.1,-134),2.3,tint)
	portal.visible = false
	skyline(g,base,tint)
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
			g.hp = mini(g.rpg.max_hp(),g.hp+18)
			if g.logbook: g.logbook.save_route()
			g.award_discovery("anneau-%d" % collected)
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

const POWERS = ["Impulsion","Grappin","Résonance","Ionisation","Bulle","Ancrage","Surcharge","Faille","Bouclier","Cœur"]
const HINTS = ["Vise l’ennemi le plus proche","Grappin au bord du vide","Dissipe la tempête","Désactive les lasers","Bulle contre la pression","Ancre tes pas sur la glace","Surcharge contre les flammes","Traverse le vide avec Faille","Bloque les salves","Réunis les trois échos"]
var recharge = 0.0
var protected_time = 0.0
var hazards = []
var next_hint = 0
var shield
var backdrop

func build_course(g,tint):
	var c = g.chapter
	if c in [1,7]:
		for i in [0,2,4,6]:
			var end = g.platforms[i+1]+Vector3(0,0,3.8)
			var start = g.platforms[i]+Vector3(0,0,-4.7)
			g.traversal_sign(start+Vector3.UP*.9,POWERS[c].to_upper(),tint)
			var anchor = ring(g,end+Vector3.UP*3.8,1.15,tint)
			anchor.rotation.y = .3
	elif c > 0:
		for i in range(3):
			var center = g.platforms[3+i*2]+Vector3(0,.1,2.7)
			var bar = g.box(g.world,center,Vector3(4.4,.13,.43),Color("#fe6746"),false,true)
			hazards.append({"bar":bar,"center":center,"index":i})
	shield = ring(g,Vector3.ZERO,1.25,tint)
	shield.rotation.x = 0
	shield.visible = false

func course_tick(g,dt):
	var c = g.chapter
	backdrop.visible = g.player.position.z < -74
	var old = ceili(recharge)
	recharge = maxf(0,recharge-dt)
	protected_time = maxf(0,protected_time-dt)
	if old != ceili(recharge) or g.controls.power_text == "":
		g.controls.power_text = POWERS[c] if recharge == 0 else "%d s" % ceili(recharge)
		g.controls.queue_redraw()
	shield.visible = protected_time>0
	shield.position = g.player.position+Vector3.UP*(.9+.68*sin(g.elapsed*6))
	if next_hint<3 and g.player.position.z < [-6,-36,-69][next_hint] and g.notice_timer<=0:
		g.notify(HINTS[c],2.6)
		next_hint += 1
	for hazard in hazards:
		var bar = hazard.bar
		var clock = g.elapsed*(1.4+.12*c)+hazard.index
		var pulse = sin(clock)
		bar.position = hazard.center
		bar.rotation.y = 0
		match c:
			2: bar.position.z += 2.2*pulse
			3: bar.position.y += .8+.76*pulse
			4: bar.scale.x = 1.65 if pulse>0 else .2
			5: bar.position.x += 2.8*pulse
			6: bar.rotation.y = clock
			8: bar.position.z += 3.2-6.4*fposmod(clock*.35,1)
			9:
				bar.rotation.y = -clock
				bar.position.x += 1.4*pulse
		bar.visible = protected_time<=0
		if not bar.visible or g.invuln>0: continue
		var d = bar.to_local(g.player.position)
		var height = 1.02 if g.crouching else 1.8
		if absf(d.x)<2.37 and absf(d.z)<.43 and d.y<.09 and d.y > -height:
			g.hp -= 8
			g.invuln = 1.1
			g.score.play(4,-4)
			g.notify(HINTS[c],1.6)

func activate(g):
	if recharge>0 or g.crouching or g.dodge_timer>0: return
	var c = g.chapter
	if c in [1,7] and g.player.is_on_floor():
		for i in [0,2,4,6]:
			var dist = g.platforms[i].z-g.player.position.z
			if dist < 2.7 or dist>6.65 or g.arena_gates.has(int(i/2)): continue
			g.traversal_origin = g.player.position
			g.traversal_elapsed = 0
			g.traversal = {"kind":"vine_swing","exit":g.platforms[i+1]+Vector3(0,.08,3.8),"duration":.93 if c==1 else .48}
			g.cancel_attack()
			g.play_clip(g.anim,"vine_swing" if c==1 else "jump")
			g.score.play(5,7)
			recharge = 2.0
			return
	var targets = []
	for m in g.mobs:
		if m.body.position.distance_to(g.player.position) <= (11 if c in [0,1] else 6):
			targets.append(m)
	targets.sort_custom(func(a,b): return a.body.position.distance_squared_to(g.player.position)<b.body.position.distance_squared_to(g.player.position))
	if targets.is_empty() and c in [0,1,7]:
		g.notify(HINTS[c],1.2)
		return
	recharge = [3,4,5,5,7,5,7,4,7,6][c]
	protected_time = [0,0,3,3,4,4,2,0,4,3][c]
	if c in [4,5,8]: g.invuln = protected_time
	g.score.play(5,c)
	g.play_first_clip(g.anim,["attack_energy","defend"])
	var shock = ring(g,g.player.position+Vector3.UP*.66,.65,g.CHAPTERS[c][2])
	shock.rotation.x = 0
	var tween = shock.create_tween()
	tween.tween_property(shock,"scale",Vector3.ONE*8,.42)
	tween.tween_callback(shock.queue_free)
	for m in targets:
		if c == 0:
			var start = g.player.position+Vector3.UP
			var end = m.body.position+Vector3.UP
			var bolt = g.box(g.world,(start+end)/2,Vector3(.09,.09,maxf(.1,start.distance_to(end))),g.CHAPTERS[c][2],false,true)
			if start.distance_to(end)>.01: bolt.look_at(end)
			var fade = bolt.create_tween()
			fade.tween_interval(.18)
			fade.tween_callback(bolt.queue_free)
		if c == 1 and not m.boss:
			m.body.move_and_collide((g.player.position-m.body.position).limit_length(2.5))
		if c in [2,3,9] and not m.boss:
			m.windup = 0
			m.warning.visible = false
			m.cooldown = 2.6
		m.hp -= [32,18,24,16,0,10,46,26,0,35][c]
		if c in [0,1]: break

func skyline(g,base,tint):
	var curtain = Node3D.new()
	g.world.add_child(curtain)
	backdrop = curtain
	var rng = RandomNumberGenerator.new()
	rng.seed = 799+g.chapter*113
	var c = g.chapter
	# Lower strata behind the far edge. Avoid empty horizons at the end of the route.
	for row in range(1 if g.economy else 2):
		for i in range(-6,7):
			var x = 4.5*i+rng.randf_range(-1,1)
			var z = -144-row*12+rng.randf_range(-3,3)
			var y = rng.randf_range(2,9)+row*8+absf(x)*.32
			var mat = g.mat(base.darkened(.42) if row==0 else base.lerp(tint,.21))
			var shape
			if c in [0,3,8]:
				shape = BoxMesh.new()
				shape.size = Vector3(4.1,y+14,4)
				for k in range(1 if g.economy else 3):
					g.box(curtain,Vector3(x-1+k,y-4,z+2.03),Vector3(.1,6,.1),tint.darkened(.56),false,true)
			else:
				shape = CylinderMesh.new()
				shape.height = y+14
				shape.radial_segments = 7
				shape.top_radius = .12 if c in [2,5,7,9] else 1.85
				shape.bottom_radius = 4.3
			var spire = g.mesh(curtain,shape,Vector3(x,(y-14)*.5,z),mat)
			spire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if c in [5,7,9]: spire.rotation.z = rng.randf_range(-.42,.42)
			if c == 1:
				var leaf = SphereMesh.new()
				leaf.radial_segments = 9
				leaf.rings = 4
				g.mesh(curtain,leaf,Vector3(x,y,z),g.mat(tint.darkened(.68))).scale = Vector3(9,5,8)
	var halo = ring(g,Vector3(0,3.8,-139),[5.4,6,6.6,5.8,7.2,6,6,7,5.8,7.4][c],tint.darkened(.34))
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var arch = ring(g,halo.position+Vector3.BACK*.25,halo.mesh.outer_radius*1.09,tint)
	arch.material_override = surface
	var inset = ring(g,Vector3(0,.026,-128),6.6,tint.darkened(.45))
	inset.rotation.x = 0
	inset.mesh.inner_radius = 6.53
	inset.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
