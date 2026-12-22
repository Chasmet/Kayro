extends RefCounted

# Each row contains the ground, walking surface, cliff and settlement materials.
const MATERIALS = [
	["red_mud_stones","rusty_metal_02","red_mud_stones","rusty_metal_02"],
	["forest_ground_04","grassy_cobblestone","rock_wall_02","mossy_brick"],
	["red_sand","sandstone_blocks_05","red_sand","sandstone_blocks_05"],
	["blue_metal_plate","asphalt_02","blue_metal_plate","blue_metal_plate"],
	["coast_sand_03","coral_gravel","coral_gravel","coast_sand_rocks_02"],
	["snow_02","snow_floor","snow_02","snow_floor"],
	["dark_rock","volcanic_rock_tiles","dark_rock","volcanic_rock_tiles"],
	["moon_02","moon_track_02","moon_02","marble_01"],
	["castle_brick_01","slate_floor","rock_wall_02","castle_brick_01"],
	["marble_01","marble_tiles","marble_01","marble_tiles"]
]
const TITLES = ["Le chantier des épaves","Les cimes suspendues","Les dunes des deux soleils","La cité verticale","Les récifs de nacre","Les fjords bleus","Le cratère des forges","Les îles en apesanteur","La citadelle de fer","Le palais du vide"]
const LENGTH = [650,790,760,710,840,780,730,860,810,940]
const WIDTH = [76,72,88,68,82,84,78,74,72,90]
# Positions longitudinales des cinq quartiers et des traversées.
const HUBS = [
	[.944,.78,.53,.27,.078],[.957,.81,.56,.37,.11],
	[.948,.68,.44,.21,.062],[.951,.79,.60,.31,.095],
	[.96,.735,.49,.33,.13],[.954,.76,.39,.245,.09],
	[.95,.685,.46,.32,.115],[.961,.835,.635,.395,.15],
	[.953,.69,.505,.34,.087],[.966,.75,.54,.265,.123]
]
# Centre and half-width of the paths at nine longitudinal control points.
const LINES = [
	[0,-6,9,10,-7,-9,4,0,0],[0,9,-8,8,-5,9,-8,6,0],
	[0,6,12,-7,-13,4,12,4,0],[0,0,0,0,0,0,0,0,0],
	[0,-3,6,11,0,-12,-4,8,0],[0,-5,-11,-10,8,11,-12,-4,0],
	[0,0,-2,-3,0,3,2,0,0],[0,-8,11,0,-10,0,12,-8,0],
	[0,-8,-8,9,9,-8,-8,7,0],[0,0,0,0,0,0,0,0,0]
]
const RADII = [
	[0,12,17,5,21,6,19,9,0],[0,14,18,14,23,17,10,16,0],
	[0,9,13,22,18,12,16,10,0],[0,14,14,0,18,18,0,14,0],
	[0,12,25,14,25,15,23,12,0],[0,12,7,19,17,9,15,8,0],
	[0,5,19,27,29,27,19,5,0],[0,12,8,0,24,0,8,12,0],
	[0,7,16,16,8,15,15,8,0],[0,18,0,20,0,23,0,19,0]
]
static func path(c,z,length,side):
	var u = clampf((z-23.0)/(length-61.0),0,1)*8
	var i = mini(7,int(u))
	var t = smoothstep(.0,1.,u-i)
	if c in [3,8]: t=smoothstep(.22,.78,u-i)
	var a = LINES[c]
	var b = RADII[c]
	var x = lerpf(a[i]+side*b[i],a[i+1]+side*b[i+1],t)
	if c in [1,2,4,7]: x+=sin(z*.072+c)*2.1*sin(u*PI/8)
	return x

static func bed(c,z,length):
	var t = z/length
	match c:
		0: return 3.2+1.6*sin(z*.042)+.6*sin(z*.096)
		1: return 6+4.5*sin(t*TAU*2.7)+1.2*sin(z*.091)
		2: return 7+5*cos(t*TAU*3.5)+1.2*sin(z*.055)
		3: return 2.2+4*smoothstep(.3,.4,t)-4*smoothstep(.62,.69,t)
		4: return 1.15+.68*sin(t*TAU*4)
		5: return 5-3.4*cos(t*TAU*3)+1.7*sin(z*.045)
		6: return 3.5+9.0*smoothstep(.12,.43,t)*(1.0-smoothstep(.52,.81,t))
		7: return 7+5*sin(z*.031)+1.4*sin(z*.086)
		8: return 2+3.1*smoothstep(.12,.18,t)+3.6*smoothstep(.36,.43,t)-5*smoothstep(.62,.76,t)
		_: return 6-4*cos(t*TAU*2)

# Short names are shared by the compass, map and journal on portrait displays.
const PLACES = [
	["Le Chantier","Antennes","La Soute","Épaves","Le Radar"],
	["Canopée","Séquoias","Racines","Ponts brisés","L’Arbre-mère"],
	["Médina","Cactus","Le Puits","Obélisques","Solstice"],
	["Bloc Zéro","Relais","Le Métro","Vieux quai","La Flèche"],
	["Le Port","Palmeraie","Grotte bleue","Récifs","Le Phare"],
	["Le Refuge","Sapinière","Crevasse","Balises","Le Dôme"],
	["Les Forges","Évents","La Mine","Scories","Le Four"],
	["L’Escale","Îlots","Géode","Satellites","L’Orbite"],
	["Remparts","Capteurs","Casemates","Bastion","Donjon"],
	["L’Agora","Prismes","La Voûte","Vestiges","Le Trône"]
]
