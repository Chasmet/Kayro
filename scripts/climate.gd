extends RefCounted

const KINDS = ["dust","rain","none","mist","rain","snow","ash","none","ice","snow"]
const COLORS = ["db9662","b9dfff","ffffff","eecd77","ffcc88","ebfaff","ff9846","ffffff","adcefb","fafaff"]
var env: Environment
var sky: ShaderMaterial
var sun: DirectionalLight3D
var fog: float
var ambient: float
var energy: float
var initial_sun: Vector3
var particles: CPUParticles3D
var sound: AudioStreamPlayer
var time := 0.0
var next := 0.0
var sample_time := 0.0
var fast := 0
var slow := 0
var storm := 0.0
var flash := 0.0
var thunder := 0.0
var next_flash := 12.0

func setup(g):
	env = g.world.find_children("*","WorldEnvironment",false,false)[0].environment
	sky = env.sky.sky_material
	sun = g.world.find_children("*","DirectionalLight3D",false,false)[0]
	fog = env.fog_density
	energy = sun.light_energy
	ambient = env.ambient_light_energy
	initial_sun = sun.rotation
	var view: Viewport = g.get_viewport()
	view.msaa_3d = Viewport.MSAA_DISABLED if g.economy else Viewport.MSAA_2X
	view.mesh_lod_threshold = 2.4 if g.economy else 1.25
	view.scaling_3d_scale = .78 if g.economy else 1.0
	var kind: String = KINDS[g.chapter]
	if kind=="none": return
	particles = CPUParticles3D.new()
	particles.emitting = false
	particles.amount = 56 if g.economy else 170
	particles.lifetime = 1.45
	particles.local_coords = false
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents = Vector3(6,2,6)
	particles.direction = Vector3(.3,-1,0)
	particles.spread = 12
	particles.initial_velocity_min = 6 if kind=="rain" else 1.7
	particles.initial_velocity_max = particles.initial_velocity_min*1.35
	var mesh = BoxMesh.new()
	mesh.size = Vector3(.012,.29,.012) if kind=="rain" else Vector3(.042,.034,.04)
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(COLORS[g.chapter])
	mesh.material = mat
	particles.mesh = mesh
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.world.add_child(particles)
	sound = AudioStreamPlayer.new()
	g.world.add_child(sound)
	var clip = AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = 11025
	clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
	clip.loop_end = 22050
	var data = PackedByteArray()
	data.resize(44100)
	var rng = RandomNumberGenerator.new()
	rng.seed = 1403+g.chapter
	var low := 0.0
	for i in range(22050):
		var noise = rng.randf_range(-1,1)
		low = lerpf(low,noise,.085)
		data.encode_s16(i*2,int((low+noise*(.16 if kind=="rain" else .02))*20000*minf(1,mini(i,22049-i)/160.)))
	clip.data = data
	sound.stream = clip
	sound.volume_db = -60
	if DisplayServer.get_name()!="headless": sound.play()

func quality(g,dt):
	if g.economy or DisplayServer.get_name()=="headless": return
	sample_time += dt
	if sample_time<4: return
	sample_time = 0
	var fps = Engine.get_frames_per_second()
	fast = fast+1 if fps>=56 else 0
	slow = slow+1 if fps<30 else 0
	var view: Viewport = g.get_viewport()
	if slow>=2:
		if view.msaa_3d==Viewport.MSAA_4X: view.msaa_3d = Viewport.MSAA_2X
		else:
			view.msaa_3d = Viewport.MSAA_DISABLED
			view.scaling_3d_scale = .87
		slow = 0
	elif fast>=5:
		view.scaling_3d_scale = 1
		view.msaa_3d = Viewport.MSAA_2X if view.msaa_3d==Viewport.MSAA_DISABLED else Viewport.MSAA_4X
		fast = 0

func tick(g,dt: float):
	time += dt
	quality(g,dt)
	if time<next: return
	next = time+.10
	var c: int = g.chapter
	var daylight = smoothstep(-.45,.55,cos(time*TAU/480.))
	storm = smoothstep(-.5,.9,sin(time*.071+c*.47)+.26*sin(time*.171)) if particles else 0.
	if c in [1,3,4] and storm>.73 and time>next_flash:
		flash = time+.16
		thunder = time+.86
		next_flash = time+9.+4.*cos(time)
	if thunder>0 and time>=thunder:
		g.score.play(6,-14,-13)
		thunder = 0
	var light = (.30+.70*daylight)*(1.-storm*.28)+(1.2 if time<flash else 0.)
	sun.light_energy = energy*light
	sun.rotation = initial_sun + Vector3(.35*(1.-daylight),time*TAU/480.,0)
	sky.set_shader_parameter("sun_dir",sun.transform.basis.z.normalized())
	env.ambient_light_energy = ambient*(.67+.33*daylight)
	env.fog_density = fog*(1.+storm*(3.8 if c==0 else 1.65))
	sky.set_shader_parameter("weather",Vector3(time*.008,storm,light))
	if not particles: return
	particles.global_position = g.player.global_position+Vector3(-2,5,0)
	particles.gravity = Vector3(1.+storm*4.,-5.0 if KINDS[c]=="rain" else -2.35,.8*sin(time*.35))
	particles.emitting = storm>.32
	sound.volume_db = lerpf(-52,-20,storm) if g.score.enabled and not g.score.speech_duck else -80
