extends RefCounted

# Heures locales fixes. Le ciel et les ombres restent stables pendant les combats.
# Zénith, horizon, couleur de la planète, lumière directe, lumière diffuse.
const PALETTES = [
	["1d3558","f9a267","d96d48","ffcf9f","c5d2e9"], # Noxara, poussière au couchant
	["125577","ceffe2","93c5b7","fff2c2","c2eadf"], # Sylvaris, soleil à travers les feuillages
	["13609a","ffdb97","e88a41","fff1c8","ecddd2"], # Kharzon, soleils jumeaux
	["080827","812d85","f881db","a5d6ff","c5b4ff"], # Néopolis, crépuscule électrique
	["0056a6","99ffef","87cfee","fff7e2","c1edf9"], # Abyssia, midi de nacre
	["050e34","5692bb","baf4ff","bfe3ff","c7e0ff"], # Cryon, nuit polaire
	["170d21","ed4923","ff9d41","ff9c6a","ffc6b3"], # Ignaros, éclipse de cendres
	["09082e","513a83","cbabff","f1dfff","c3c0ff"], # Astralis, poussière d'étoiles
	["132133","a17569","de4450","ffdbba","bdcbdf"], # Oméga, ciel d'orage
	["030410","241e39","ffda81","fff1cc","e0dfff"]  # L’Infini, couronne solaire
]
# Densité au km, intensité de la source directe, éclairage diffus, étoiles, couverture.
const LEVELS = [
	[2.60,.91,.39,.18,.61], [2.35,.96,.40,.00,.60],
	[2.45,1.02,.37,.00,.23], [2.00,.67,.44,.84,.30],
	[1.82,.94,.40,.00,.66], [2.05,.68,.44,.85,.23],
	[3.00,.84,.43,.12,.87], [1.50,.79,.43,1.0,.22],
	[2.50,.81,.39,.26,.92], [1.12,.88,.42,1.0,.00]
]
# Centre du disque vu à l'arrivée, rayon apparent et inclinaison des anneaux.
const DISCS = [
	Vector4(.114,.112,.103,-.24), Vector4(-.116,.122,.058,.0),
	Vector4(.13,.135,.062,.0), Vector4(-.126,.165,.135,.41),
	Vector4(.118,.160,.164,.0), Vector4(-.161,.105,.047,.0),
	Vector4(.036,.120,.086,.0), Vector4(-.062,.116,.111,.31),
	Vector4(.135,.157,.111,.0), Vector4(.0,.120,.061,.0)
]

func apply(g,env,sky):
	var i: int = g.chapter
	var p = PALETTES[i]
	var limits = LEVELS[i]
	sky.set_shader_parameter("world_index",i)
	sky.set_shader_parameter("zenith",Color(p[0]))
	sky.set_shader_parameter("haze",Color(p[1]))
	sky.set_shader_parameter("planet",Color(p[2]))
	sky.set_shader_parameter("body_params",DISCS[i])
	sky.set_shader_parameter("stars",limits[3])
	sky.set_shader_parameter("clouds",limits[4])
	sky.set_shader_parameter("lightweight",g.economy)
	env.sky.radiance_size = Sky.RADIANCE_SIZE_64 if g.economy else Sky.RADIANCE_SIZE_128
	env.fog_enabled = true
	env.fog_density = limits[0]*.001
	env.fog_height_density = .013 if i in [1,4,5,6] else .0
	env.fog_height = -4.0
	env.fog_sky_affect = .06
	env.fog_sun_scatter = .05
	env.fog_light_color = Color(p[1]).lerp(Color(p[4]),.22)
	env.ambient_light_color = Color(p[4])
	env.ambient_light_energy = limits[2]
	env.tonemap_exposure = .83 if i in [3,5,7,9] else .78
	var lights = g.world.find_children("*","DirectionalLight3D",false,false)
	if lights.size()<2: return
	var yaw = [-48,52,-29,67,-63,31,-44,58,-33,17][i]
	var elevation = [28,44,58,35,54,30,26,38,33,45][i]
	lights[0].rotation_degrees = Vector3(-elevation,yaw,0)
	lights[0].light_energy = limits[1]*(.87 if i in [0,2,4,5,9] else 1.)
	lights[0].light_color = Color(p[3])
	lights[1].rotation_degrees = Vector3(-16,yaw+167,0)
	lights[1].light_color = Color(p[2])
	lights[1].light_energy = .30 if i in [3,6,7,8,9] else .15
