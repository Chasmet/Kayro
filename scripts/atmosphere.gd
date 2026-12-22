extends RefCounted

# Zénith, brume, relief éloigné, soleil et lumière réfléchie par le sol.
const PALETTES = [
	["78493c","efaf79","9e5740","ffdfbb","edb8a0"], # Mars
	["215594","d3e6ee","637c91","fff1d2","cedff6"], # Terre
	["010103","161419","625951","fff9ea","e0d1bf"], # Mercure
	["8a5223","efbe6b","a56d3e","ffda81","f4bf7c"], # Vénus
	["57452f","e0aa63","885e40","ffd095","e3bc95"], # Titan
	["010207","101d29","91afc8","eff8ff","b8dffe"], # Europe
	["060508","231812","a56639","fff0bf","ffd596"], # Io
	["000002","07070a","77767c","fffefa","d6d5e0"], # Lune
	["010207","0b1318","747b83","f5f6ff","c5d3e4"], # Ganymède
	["02030c","405978","a39799","ffebd9","bccee9"]  # Pluton
]
# Densité au km, énergie directe, diffuse, couverture nuageuse, hauteur angulaire.
const LEVELS = [
	[2.05,.94,.33,.16,.154], [1.32,.96,.35,.80,.244],
	[.23,1.12,.22,.0,.113], [3.25,.44,.69,.97,.105],
	[2.70,.47,.58,.54,.037], [.36,.90,.30,.0,.100],
	[.61,.91,.28,.0,.162], [.16,1.05,.24,.0,.049],
	[.28,.96,.27,.0,.100], [.75,.79,.34,.0,.074]
]

# Shared with the walkable terrain. No additional image decoding at runtime.
const BASALT = ["red_mud_stones","rock_wall_02","dark_rock","rock_wall_02","coral_gravel","snow_02","dark_rock","moon_02","rock_wall_02","snow_floor"]

func apply(g,env,sky):
	var i: int = g.chapter
	var p = PALETTES[i]
	var limits = LEVELS[i]
	sky.set_shader_parameter("world_index",i)
	sky.set_shader_parameter("bedrock",load("res://assets/nature/"+BASALT[i]+"_diff_1k.jpg"))
	sky.set_shader_parameter("zenith",Color(p[0]))
	sky.set_shader_parameter("haze",Color(p[1]))
	sky.set_shader_parameter("mountain",Color(p[2]))
	sky.set_shader_parameter("sunlight",Color(p[3]))
	sky.set_shader_parameter("clouds",limits[3])
	sky.set_shader_parameter("lightweight",g.economy)
	sky.set_shader_parameter("crags",profile(i,limits[4],g.economy))
	env.sky.radiance_size = Sky.RADIANCE_SIZE_64 if g.economy else Sky.RADIANCE_SIZE_128
	env.fog_enabled = true
	env.fog_density = limits[0]*.001
	env.fog_height_density = .01 if i in [0,1,3,4] else .0
	env.fog_height = -5.0
	env.fog_sky_affect = .015
	env.fog_sun_scatter = .08 if i in [0,1,3,4] else 0
	env.fog_light_color = Color(p[1]).lerp(Color(p[4]),.12)
	env.ambient_light_color = Color(p[4])
	env.ambient_light_energy = limits[2]
	env.tonemap_exposure = .79 if i in [0,1,2,5,7] else .86
	var lights = g.world.find_children("*","DirectionalLight3D",false,false)
	if lights.size()<2: return
	var yaw = [-128,126,-42,139,-153,29,-133,54,-38,164][i]
	var elevation = [22,38,33,56,19,23,29,25,30,14][i]
	lights[0].rotation_degrees = Vector3(-elevation,yaw,0)
	lights[0].light_energy = limits[1]
	lights[0].light_color = Color(p[3])
	lights[1].rotation_degrees = Vector3(-16,yaw+167,0)
	lights[1].light_color = Color(p[4])
	lights[1].light_energy = .12 if i in [0,1,3,4] else .065
	sky.set_shader_parameter("sun_dir",lights[0].transform.basis.z.normalized())

# Three independent profiles in one periodic lookup. The last channel stores
# broad facets, never the derivative of a one-pixel ridge. The shader bends the
# illuminated facets down the slope instead of projecting them vertically.
func profile(c: int, rise: float, eco: bool):
	var noise = FastNoiseLite.new()
	noise.seed = 7951+889*c
	noise.frequency = 1.0
	noise.fractal_octaves = 3
	noise.fractal_gain = .43
	var n = 1024 if eco else 2048
	var image = Image.create(n,1,false,Image.FORMAT_RGBA8)
	var focus = [.0,.056,.124,-.141,.089,-.07,.06,-.12,.022,.085][c]
	for j in range(n):
		var a = TAU*j/n
		var sx = sin(a)
		var sz = cos(a)
		var offset = atan2(sin(a-focus),cos(a-focus))
		var lobe = absf(offset)
		var mass = noise.get_noise_2d(3.1*sx,3.1*sz)
		var broken = noise.get_noise_2d(10.2*sx,10.2*sz)
		var grain = noise.get_noise_2d(44*sx,44*sz)
		var shelf = noise.get_noise_2d(5.5*sx+6.6,5.5*sz-1.6)
		var talus = noise.get_noise_2d(8.7*sx+1.4,8.7*sz+9.4)
		var shape = .45+.32*mass+.105*broken
		var mid = .29+.24*shelf+.08*broken
		var base = .126+.12*talus+.045*shelf
		var tooth = .044
		match c:
			0:
				# The road looks between two flat-topped buttes on Mars.
				var west = 1.0-smoothstep(.058,.142,absf(offset+.193))
				var east = 1.0-smoothstep(.046,.162,absf(offset-.214))
				var valley = 1.0-smoothstep(.23,.41,lobe)
				var plateau = .22+.54*smoothstep(-.21,.34,mass)
				shape = lerpf(plateau,.19+.76*west+.57*east,valley)+.031*broken
				mid = .15+.25*smoothstep(.035,.24,absf(offset+.046))+.17*shelf
				base = .087+.12*talus+.12*smoothstep(.02,.18,lobe)
				tooth = .018
			1:
				# Overlapping asymmetric alpine summits and two lower passes.
				var peak = 1.01-lobe*(3.74 if offset<0 else 4.85)
				var west = .80-3.49*absf(offset+.16)
				var east = .69-2.85*absf(offset-.145)
				var group = maxf(peak,maxf(west,east))
				shape = maxf(shape*.86,group)+.102*broken
				mid = .193+.21*shelf+.26*smoothstep(.02,.175,absf(offset+.075))
				base = .086+.15*talus+.13*smoothstep(.018,.19,lobe)
				tooth = .072
			2:
				shape = maxf(shape,.86-2.1*absf(lobe-.29))+.032*broken
			3,6:
				shape = maxf(shape*.83,.99-1.86*lobe-.31*(1.-smoothstep(.0,.08,lobe)))
				if c==6: mid = .23+.19*broken+.11*sin(13*a)
			4:
				shape = .39+.24*mass+.085*cos(19*a+mass)
				mid = .185+.103*cos(25*a+2.3*shelf)
				base = .075+.063*talus
				tooth = .008
			5:
				shape = .38+.24*shelf+.24*absf(sin(a*12.+.8*mass))
				mid = .235+.12*cos(19*a)+.14*broken
			7:
				# Low broken crater rims leave the airless sky visible.
				shape = .22+.53*smoothstep(.011,.24,lobe)+.12*broken+.09*mass
				mid = .12+.12*shelf
				base = .04+.07*talus
				tooth = .026
			8:
				shape = .55+.24*cos(a*14.+mass)+.16*broken
			9:
				shape = .38+.27*mass+.14*shelf+.24*smoothstep(.08,.38,lobe)
				mid = .18+.14*shelf+.067*cos(a*11.)
				base = .076+.06*talus
				tooth = .032
		var far_h = clampf((shape+tooth*grain)*rise,.003,.316)
		var mid_h = clampf((mid+.43*tooth*grain)*rise,.002,.205)
		var near_h = clampf((base+.24*tooth*grain)*rise,.001,.12)
		var facets = noise.get_noise_2d(12*sx+2.8,12*sz-7.5)
		image.set_pixel(j,0,Color(far_h*3.,mid_h*4.,near_h*7.,.5+.49*facets))
	return ImageTexture.create_from_image(image)
