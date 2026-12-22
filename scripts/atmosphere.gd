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
	[2.05,.94,.33,.16,.205], [1.32,.96,.35,.80,.262],
	[.23,1.12,.22,.0,.147], [3.25,.44,.69,.97,.185],
	[2.70,.47,.58,.54,.128], [.36,.90,.30,.0,.172],
	[.61,.91,.28,.0,.198], [.16,1.05,.24,.0,.142],
	[.28,.96,.27,.0,.172], [.75,.79,.34,.0,.174]
]

func apply(g,env,sky):
	var i: int = g.chapter
	var p = PALETTES[i]
	var limits = LEVELS[i]
	sky.set_shader_parameter("world_index",i)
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

# Horizon au-delà du plan de coupe, en une lecture de texture. Les deux chaînes sont
# échantillonnées sur des cercles pour éviter une couture en tournant la caméra.
func profile(c: int, rise: float, eco: bool):
	var noise = FastNoiseLite.new()
	noise.seed = 7951+889*c
	noise.frequency = 1.0
	noise.fractal_octaves = 5
	noise.fractal_gain = .56
	var n = 1024 if eco else 2048
	var image = Image.create(n,1,false,Image.FORMAT_RGBA8)
	var main = PackedFloat32Array()
	var near_range = PackedFloat32Array()
	var focus = [-.087,.012,.124,-.141,.089,-.07,.06,-.12,.022,.085][c]
	for j in range(n):
		var a = TAU*j/n
		var sx = sin(a)
		var sz = cos(a)
		var lobe = absf(atan2(sin(a-focus),cos(a-focus)))
		var mass = noise.get_noise_2d(6*sx,6*sz)
		var face = noise.get_noise_2d(29*sx,29*sz)
		var shape = .52+mass*.47+face*.17
		var crest = clampf(1.0-lobe*3.35,0,1)
		match c:
			0: # Mesa de grès et remparts stratifiés.
				shape = .39+.49*smoothstep(-.28,.21,mass)+.10*face
				crest = .42+.5*(1.0-smoothstep(.082,.154,lobe))
			1: # Massif central et arêtes alpines.
				shape += .11*(1.0-absf(face))
				crest = 1.02-2.85*lobe+.11*cos(lobe*59)
			2,7: # Lèvre irrégulière d’un cratère érodé.
				crest = .49+.48*exp(-absf(lobe-.116)*16)
			3,6: # Large volcan bouclier, cratère au sommet.
				crest = 1.08-2.1*lobe-.38*(1.-smoothstep(.0,.045,lobe))
			4: # Cordons bas de dunes avec levées parallèles.
				shape = .52+mass*.28+.095*cos(43*a+2*mass)
				crest = .93-1.6*lobe+.08*cos(lobe*53)
			5,8:
				crest = 1.-2.1*lobe-.22*absf(sin(lobe*49.))
			9:
				crest = .89-1.5*lobe+.13*cos(31*lobe)
		main.append(clampf(maxf(shape,crest+.16*face+.08*mass)*rise,.023,.34))
		near_range.append(clampf((.32+.31*noise.get_noise_2d(15*sx,15*sz)+.09*face)*rise,.015,.19))
	for j in range(n):
		var rim = main[(j+1)%n]-main[(j+n-1)%n]
		var slope = near_range[(j+1)%n]-near_range[(j+n-1)%n]
		image.set_pixel(j,0,Color(main[j]*2.7,near_range[j]*3.5,clampf(.5+rim*n*.029,0,1),clampf(.5+slope*n*.045,0,1)))
	return ImageTexture.create_from_image(image)
