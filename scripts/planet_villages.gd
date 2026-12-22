extends RefCounted

# A separate silhouette and palette for each world. Sizes below describe
# full bounding extents, including for the custom cylinder and dome meshes.
const BASE = ["a85132","9c7048","d6a168","26324d","c3905a","d6e8ed","372c32","534971","506053","f0e5c7"]
const EDGE = ["55423b","406836","845231","18223f","186b78","427787","642d27","342d54","2e3934","c29742"]
const LIGHT = ["ff963f","aff27b","ffcb63","55e5ff","68f6dc","b1faff","ff540e","b29bff","d3ff6e","fff0ac"]
const ACCENT = ["8ed6e7","ffce61","36d3c4","ff3594","ffb760","418eff","ffb026","7ce8ff","ff7942","7cc7ff"]

var kit
var planet
var rng = RandomNumberGenerator.new()
var surfaces = {}

func create(g,k):
	kit = k
	planet = k.valley.c
	rng.seed = 2107+planet*7861
	var skin = g.mat(Color(BASE[planet]))
	var edge = g.mat(Color(EDGE[planet]))
	if planet in [0,2,6,8]:
		skin = k.valley.stone.duplicate()
		skin.albedo_color = Color(BASE[planet]).lightened(.15)
	elif planet in [3,5,7,9]:
		skin.metallic = .21
		skin.roughness = .36
	edge.metallic = .05 if planet in [1,2,4] else .49
	edge.roughness = .42
	surfaces = {"body":skin,"cap":edge,"lamp":g.mat(Color(LIGHT[planet]),true),"line":g.mat(Color(ACCENT[planet]),true)}
	for key in surfaces:
		surfaces[key].emission_energy_multiplier = .92
	# Local geology also determines the colour of the vaults and broken pillars.
	var rock = k.library["crag"].material.duplicate()
	rock.albedo_color = Color(BASE[planet]).lightened(.39)
	k.library["crag"].material = rock
	k.library["band"].material = edge
	k.library["brick"].material = skin
	k.library["spire"].material = surfaces["lamp"]
	settlement(k.valley.site(0))
	grove(k.valley.site(1))
	sanctuary(k.valley.site(4))

func part(kind,paint,p,size,rot=Vector3.ZERO):
	var key = kind+"_"+paint
	if not kit.library.has(key):
		var shape
		match kind:
			"orb","dome":
				shape = SphereMesh.new()
				shape.radial_segments = 15
				shape.rings = 7
				if kind=="dome": shape.is_hemisphere = true
			"tube","peak","pyramid","spire":
				shape = CylinderMesh.new()
				shape.radial_segments = 4 if kind=="pyramid" else (6 if kind=="spire" else 14)
				shape.height = 1.0
				shape.rings = 1
				shape.bottom_radius = .5
				shape.top_radius = .5 if kind=="tube" else .018
			"ring":
				shape = TorusMesh.new()
				shape.rings = 24
				shape.ring_segments = 6
				shape.inner_radius = .444
				shape.outer_radius = .5
			_:
				shape = BoxMesh.new()
		shape.material = surfaces[paint]
		kit.library[key] = shape
	kit.chunk(key,p,size,rot)

func block(p,size,paint="body",solid=false):
	part("block",paint,p,size)
	if solid: kit.solid(p,size)

func beam(a,b,w,paint="cap"):
	var offset = b-a
	if offset.length_squared()<.001: return
	var axis = offset.normalized()
	var basis = Basis.looking_at(axis,Vector3.UP if absf(axis.y)<.98 else Vector3.RIGHT)
	part("block",paint,(a+b)*.5,Vector3(w,w,offset.length()),basis.get_euler())

func rim(p,r,color="lamp",rot=Vector3.ZERO):
	part("ring",color,p,Vector3.ONE*r,rot)

func gate(p,s,w=2.1,h=2.8):
	block(p+Vector3.UP*(h*.5),Vector3(.17,h,w),"cap")
	for z in [-1,1]:
		block(p+Vector3(-.12*s,h*.5,z*w*.42),Vector3(.1,h,.09),"lamp")
	block(p+Vector3(-.2*s,h,0),Vector3(.8,.19,w*1.12),"cap")

func settlement(p):
	for s in [-1,1]:
		match planet:
			0: scrapyard(p,s)
			1: canopy(p,s)
			2: necropolis(p,s)
			3: city(p,s)
			4: wharf(p,s)
			5: glacier(p,s)
			6: foundry(p,s)
			7: archipelago(p,s)
			8: citadel(p,s)
			9: palace(p,s)

# Noxara. Salvage yards cut open a rocket hull beside a pair of gantry cranes.
func scrapyard(p,s):
	var crane = p+Vector3(10*s,0,9*s)
	for z in [-1,1]:
		var leg = crane+Vector3(0,0,z*1.6)
		block(leg+Vector3.UP*6,Vector3(.61,13,.63),"body",true)
		for j in range(5):
			beam(leg+Vector3.UP*j*2.4,leg+Vector3(0,(j+1)*2.4,-3.2*z),.18)
	block(crane+Vector3.UP*12.7,Vector3(7,.71,4))
	beam(crane+Vector3.UP*12.8,crane+Vector3(2*s,16,-14*s),.61)
	beam(crane+Vector3.UP*15.3,crane+Vector3(2*s,16,-14*s),.24)
	beam(crane+Vector3(2*s,16,-14*s),crane+Vector3(2*s,9,-14*s),.09)
	var hull = p+Vector3(12*s,2,-3*s)
	part("tube","body",hull,Vector3(7,13,7),Vector3(PI*.5,0,0))
	kit.solid(hull,Vector3(5.4,6.1,13))
	for j in range(-3,4):
		rim(hull+Vector3(0,0,j*2.1),7.42,"cap",Vector3(PI*.5,0,0))
	for j in [-1,1]:
		var nozzle = hull+Vector3(0,0,6.67*j)
		part("tube","cap",nozzle,Vector3(5.7,.45,5.7),Vector3(PI*.5,0,0))
		rim(nozzle+Vector3(0,0,.24*j),3.7,"line",Vector3(PI*.5,0,0))
	for j in range(4):
		var bin_pos = hull+Vector3(s*5,-1,j*3-4)
		block(bin_pos,Vector3(3.1,3,2.77),"body",true)
		block(bin_pos+Vector3.UP*1.4,Vector3(3.2,.19,2.89),"lamp")
	gate(hull+Vector3(-3.53*s,-2,0),s,3.8,3.25)

# Sylvaris. Different heights, split platforms, suspended huts and rope ladders.
func canopy(p,s):
	for i in range(-1,2):
		var foot = p+Vector3(s*(12.6+1.6*i),0,i*9)
		var floor_y = 5.3+1.2*i+1.4*s
		var h = 21+floor_y
		kit.chunk("trunk",foot+Vector3.UP*(h*.5-.4),Vector3(5.6,h*.5,5.6))
		kit.solid(foot+Vector3.UP*h*.48,Vector3(3,h,3))
		for j in range(5):
			var a = TAU*j/5
			var offset = Vector3(cos(a),0,sin(a))
			beam(foot+Vector3.UP*4,foot+offset*3,.67,"body")
			beam(foot+Vector3.UP*h*.55,foot+offset*4+Vector3.UP*h*.78,.83,"body")
			part("orb","cap",foot+offset*4+Vector3.UP*(h*.76+j*.95),Vector3(9,6.3,9))
		var deck = foot+Vector3.UP*floor_y
		part("tube","body",deck,Vector3(8,.63,8))
		part("tube","body",deck+Vector3.UP*1.92,Vector3(5.4,3.35,5.4))
		part("peak","cap",deck+Vector3.UP*5.4,Vector3(7.6,4.6,7.6))
		rim(deck+Vector3.UP*.38,7.94,"lamp")
		gate(deck+Vector3(-2.7*s,.25,0),s)
		for z in [-1,1]:
			beam(deck+Vector3(-3.6*s,0,z*.45),foot+Vector3(-3.6*s,0,z*.45),.09,"cap")
		for r in range(int(floor_y/.4)):
			block(foot+Vector3(-3.6*s,.4*r,0),Vector3(.16,.095,1.1))
		if i<1:
			beam(deck,deck+Vector3(s*1.6,1.2,9),.67,"body")

# Kharzon. Stepped solar pyramids flanked by carved gate pylons.
func necropolis(p,s):
	var base = p+Vector3(16*s,0,-2*s)
	for i in range(9):
		var w = 17-i*1.54
		block(base+Vector3.UP*(.7+i*1.47),Vector3(w,1.51,w),"body",i<3)
		block(base+Vector3.UP*(1.34+i*1.47),Vector3(w+.21,.16,w+.21),"cap")
	part("pyramid","lamp",base+Vector3.UP*15,Vector3(6,4,6),Vector3(0,PI*.25,0))
	gate(base-Vector3.RIGHT*8.56*s,s,3.5,4.1)
	for z in [-1,1]:
		var foot = p+Vector3(s*9,0,10*z)
		block(foot+Vector3.UP*5,Vector3(2.6,10,2.6),"body",true)
		part("pyramid","cap",foot+Vector3.UP*12,Vector3(3.7,4,3.7),Vector3(0,PI*.25,0))
		for j in range(6):
			block(foot+Vector3(-s*1.33,2+j*1.2,0),Vector3(.12,.25,1.12-.13*j),"line")

# Néopolis. A street canyon with service decks, luminous fins and rooftop aerials.
func city(p,s):
	for i in range(-1,2):
		var base = p+Vector3(s*12,0,i*8.3)
		var h = rng.randf_range(24,56)
		block(base+Vector3.UP*h*.48,Vector3(8,h,7.6),"body",true)
		block(base+Vector3.UP*h,Vector3(5,5,5),"cap")
		block(base+Vector3.UP*(h+6),Vector3(.16,10,.16),"line")
		for y in range(4,int(h)-2,3):
			block(base+Vector3(-s*4.05,y,0),Vector3(.16,1.62,7.36),"cap")
			for j in range(5):
				if rng.randf()>.4:
					block(base+Vector3(-s*4.18,y,-2.86+j*1.4),Vector3(.14,.79,1.04),"lamp" if j%3 else "line")
		for z in [-1,1]:
			block(base+Vector3(-s*4.12,h*.5,z*3.68),Vector3(.25,h,.25),"line")
		block(base+Vector3(-s*4.3,4,0),Vector3(2.6,.59,7.9),"cap")
		gate(base-Vector3.RIGHT*4.05*s,s,3.4,3.13)
		var billboard = base+Vector3(-s*5.2,10,0)
		block(billboard,Vector3(1.34,6,.37),"cap")
		for j in range(4):
			rim(billboard+Vector3(0,-2+j*1.31,.25),.91,"line",Vector3(PI*.5,0,0))

# Abyssia. Open stilt houses and moorings above narrow tidal inlets.
func wharf(p,s):
	var tide = p+Vector3(s*14,.022,0)
	block(tide,Vector3(14,.05,25),"cap")
	for i in range(-1,2):
		var hut = p+Vector3(12*s,0,8*i)
		for a in [-1,1]:
			for b in [-1,1]:
				var foot = hut+Vector3(a*2.7,0,b*2.4)
				block(foot+Vector3.UP*1.1,Vector3(.34,3,.34),"body",true)
		block(hut+Vector3.UP*2.2,Vector3(7,.42,6.6),"body",true)
		block(hut+Vector3.UP*3.86,Vector3(5,3.2,5.9),"body",true)
		for k in [-1,1]:
			part("block","cap",hut+Vector3(0,6.27,k*1.72),Vector3(7.6,.33,4.27),Vector3(k*.44,0,0))
			block(hut+Vector3(-s*2.54,4,k*1.78),Vector3(.13,1.4,1.04),"lamp")
		gate(hut+Vector3(-2.51*s,2.4,0),s,1.6,2.49)
		for j in range(6):
			block(hut+Vector3(-3.64*s,.4*j+.2,2.8-j*.51),Vector3(1.37,.19,.59))
		var mast = hut+Vector3(-s*4.78,2.4,2.72)
		block(mast,Vector3(.14,5.7,.14))
		part("orb","line",mast+Vector3.UP*2.95,Vector3(.53,.71,.53))
		beam(mast+Vector3.UP*2.81,hut+Vector3.UP*5.2,.06)

# Cryon. Polar research domes with airlocks and geothermal transfer pipes.
func glacier(p,s):
	for i in [-1,1]:
		var dome = p+Vector3(s*13,0,i*6.2)
		part("tube","cap",dome+Vector3.UP*.58,Vector3(11,1.85,11))
		part("dome","body",dome+Vector3.UP*1.44,Vector3(10.8,11,10.8))
		kit.solid(dome+Vector3.UP*2,Vector3(8.7,4.7,8.7))
		for y in [1.73,3.9,5.39]:
			rim(dome+Vector3.UP*y,sqrt(maxf(0,29.3-(y-1.44)*(y-1.44)))*2.09,"line" if y>5 else "cap")
		var hatch = dome-Vector3.RIGHT*s*5.3
		block(hatch+Vector3.UP*1.7,Vector3(2.45,3.56,3.34),"body",true)
		gate(hatch-Vector3.RIGHT*1.26*s,s,2.56,3.06)
		for j in range(9):
			part("spire","lamp",dome+Vector3(s*(6+j*.4),2.6,-4+j),Vector3(1.5,rng.randf_range(5,11),1.46),Vector3(.24,0,-s*.2))
	for j in range(3):
		part("tube","cap",p+Vector3(11*s,1.21+j*.8,0),Vector3(.6,6,.6),Vector3(PI*.5,0,0))

# Ignaros. Twin crucibles fed by pipes, arc furnaces and smoking stacks.
func foundry(p,s):
	var kiln = p+Vector3(s*12,0,0)
	part("tube","body",kiln+Vector3.UP*4,Vector3(10,9,10))
	kit.solid(kiln+Vector3.UP*4,Vector3(8.8,9,8.8))
	for j in range(5):
		rim(kiln+Vector3.UP*(j*1.65+.65),10.34,"lamp" if j%2 else "cap")
	part("peak","cap",kiln+Vector3.UP*11,Vector3(10.6,5.4,10.6))
	block(kiln+Vector3(-s*4.95,2.1,0),Vector3(.48,4.22,3.1),"lamp")
	for z in [-1,1]:
		for j in range(2):
			var stack = kiln+Vector3((j-.5)*4,0,z*7.7)
			var h = 16+5*j
			part("tube","body",stack+Vector3.UP*h*.5,Vector3(2.6,h,2.6))
			kit.solid(stack+Vector3.UP*5,Vector3(2.3,11,2.3))
			for y in [3,6,9,12,h-.41]: rim(stack+Vector3.UP*y,3.21,"cap")
			part("spire","lamp",stack+Vector3.UP*(h+.4),Vector3(2,3.1,2),Vector3(.22,0,-.17))
			beam(stack+Vector3.UP*7,kiln+Vector3.UP*5,.74)
		for j in range(5):
			block(kiln+Vector3(-s*(4.7-j*.81),.14,z*(2.5+j*1.87)),Vector3(.58,.24,2.1),"lamp")

# Astralis. A small chain of independent observatories above cut basalt islands.
func archipelago(p,s):
	for j in range(-1,2):
		var platform = p+Vector3((12+2*abs(j))*s,6.6+3*j*s,8.3*j)
		part("spire","body",platform-Vector3.UP*2.1,Vector3(10,4.2,10),Vector3(PI,0,0))
		part("tube","cap",platform,Vector3(9.4,.74,9.4))
		rim(platform,10,"lamp")
		part("dome","body",platform+Vector3.UP*.31,Vector3(6,7,6))
		part("tube","cap",platform+Vector3.UP*3.46,Vector3(1.33,5.4,1.33),Vector3(.72,0,s*.46))
		part("orb","line",platform+Vector3(s*1.05,5.23,1.85),Vector3.ONE*.99)
		for i in range(4):
			var satellite = platform+Vector3(4*s,rng.randf_range(-4,6),rng.randf_range(-3,4))
			kit.chunk("crag",satellite,Vector3(1.8,2.45,1.4),Vector3(i,.24,i))
		var foundation = Vector3(platform.x,p.y,platform.z)
		part("tube","body",foundation+Vector3.UP*.65,Vector3(4,1.3,4))
		kit.solid(foundation+Vector3.UP*.65,Vector3(3.2,1.3,3.2))
		rim(foundation+Vector3.UP*1.37,3.89,"line")

# Oméga. Layered armour, gun ports, antenna arrays and raised observation posts.
func citadel(p,s):
	var wall = p+Vector3(11.4*s,0,0)
	block(wall+Vector3.UP*3.34,Vector3(7,7.3,23),"body",true)
	for y in [1,4.2,6.84]:
		block(wall+Vector3(-3.53*s,y,0),Vector3(.59,.53,23.1),"cap")
	for j in range(-5,6):
		block(wall+Vector3(-3.53*s,5.34,j*2.02),Vector3(.52,.56,1.41),"cap")
		block(wall+Vector3(-3.75*s,7.43,j*2.1),Vector3(1.41,1.19,1.41))
	gate(wall+Vector3(-s*3.83,0,0),s,4.47,4.3)
	for z in [-8.7,8.7]:
		var tower = wall+Vector3(0,0,z)
		block(tower+Vector3.UP*10,Vector3(5,7.3,5))
		block(tower+Vector3.UP*13.4,Vector3(6,1.74,6),"cap")
		block(tower+Vector3.UP*13.51,Vector3(6.1,.37,6.1),"lamp")
		block(tower+Vector3.UP*14.64,Vector3(6.62,.73,6.62))
		block(tower+Vector3.UP*17,Vector3(.13,6,.13),"cap")
		block(tower+Vector3.UP*20,Vector3(.27,.58,.27),"line")

# The Infinite. Marble colonnades carry paired gilded cupolas.
func palace(p,s):
	var hall = p+Vector3(13*s,0,0)
	block(hall+Vector3.UP*5,Vector3(6.8,10.2,23),"body",true)
	for z in range(-10,11,4):
		var col = p+Vector3(8*s,0,z)
		part("tube","body",col+Vector3.UP*5,Vector3(1.28,10,1.28))
		kit.solid(col+Vector3.UP*4,Vector3(1.15,8.5,1.15))
		for y in [.33,1.1,8.77,9.38]:
			part("tube","cap",col+Vector3.UP*y,Vector3(1.91,.37,1.91))
		block(hall+Vector3(-s*3.48,4,z),Vector3(.25,7,1.7),"cap")
		block(hall+Vector3(-s*3.7,4,z),Vector3(.21,6,.94),"line")
	for y in [9.99,10.49]:
		block(hall+Vector3(-s*1.2,y,0),Vector3(10.8,.47,24.3),"cap" if y>10 else "body")
	for z in [-6,6]:
		var dome = hall+Vector3(-s,10.5,z)
		part("dome","cap",dome,Vector3(10,12,10))
		rim(dome+Vector3.UP*.45,10.31,"lamp")
		part("spire","cap",dome+Vector3.UP*17*.38,Vector3(1.45,6,1.45))
		part("orb","lamp",dome+Vector3.UP*9.67,Vector3.ONE*.8)

func grove(p):
	var v = kit.valley
	var side = signf(p.x)
	for i in range(46 if v.eco else 78):
		var x = rng.randf_range(8,47)*side
		var z = p.z + rng.randf_range(-32,32)
		# Leave a clear camera orbit around dialogues, even on the tall antenna field.
		if absf(z-p.z)<5.4 or Vector2(x-p.x,z-p.z).length()<13.5: continue
		if v.distance_path(x,z)<4.4 or v.crossroads(x,z)<4.5: continue
		var base = v.point(x,z)-Vector3.UP*.37
		var h = rng.randf_range(5.4,12.5)
		match planet:
			0:
				# Broken radio masts, cables and scattered antenna dishes.
				block(base+Vector3.UP*h*.5,Vector3(.32,h,.38),"cap")
				beam(base,base+Vector3(1.55,h*.56,0),.24,"body")
				for j in range(3):
					block(base+Vector3.UP*(h-j*.64),Vector3(2.54,.18,.26))
				part("orb","line",base+Vector3.UP*h,Vector3.ONE*.49)
			1:
				h *= 2.45
				kit.chunk("trunk",base+Vector3.UP*h*.46,Vector3(3.2,h*.46,3.2))
				for j in range(4):
					var a = j*1.57+x
					var crown = base+Vector3(3*cos(a),h*(.72+j*.07),3*sin(a))
					beam(base+Vector3.UP*h*.49,crown,.66,"body")
					part("orb","cap",crown,Vector3(7,4.7,7))
					beam(crown,crown-Vector3.UP*h*.4,.116,"cap")
					part("orb","lamp",crown-Vector3.UP*h*.4,Vector3.ONE*.33)
			2:
				h *= .46
				part("tube","cap",base+Vector3.UP*h*.45,Vector3(.58,h,.58))
				for s in [-1,1]:
					var elbow = base+Vector3(.78*s,h*(.42+.1*s),0)
					beam(elbow,elbow-Vector3.RIGHT*.78*s,.38)
					beam(elbow,elbow+Vector3.UP*1.14,.42)
					part("orb","line",elbow+Vector3.UP*1.22,Vector3.ONE*.29)
			3:
				block(base+Vector3.UP*h*.5,Vector3(.71,h,.71),"cap")
				for j in range(3):
					var cap = base+Vector3.UP*(h-j*1.34)
					part("tube","body",cap,Vector3(4-j,.28,4-j))
					rim(cap,4.12-j,"lamp" if j%2 else "line")
			4:
				h *= .74
				kit.chunk("trunk",base+Vector3.UP*h*.5,Vector3(1.14,h*.5,1.14))
				for j in range(7):
					var a = TAU*j/7
					var leaf = base+Vector3(1.39*cos(a),h-.34,1.39*sin(a))
					part("orb","cap",leaf,Vector3(3.39,.38,1.35),Vector3(0,-a,-.27))
			5:
				kit.chunk("trunk",base+Vector3.UP*(h*.46),Vector3(h*.078,h*.46,h*.078))
				kit.chunk("fir",base,Vector3.ONE*h,Vector3(0,x,0))
				if i%4==0: part("spire","line",base+Vector3(1.2,1.5,0),Vector3(1.1,4,1.1),Vector3(0,x,.25))
			6:
				var tall = h*.54
				for j in range(3):
					var vent = base+Vector3(j*.66,tall*.5,0)
					part("tube","body",vent,Vector3(1.14,tall,1.14))
					rim(vent+Vector3.UP*tall*.5,1.14,"lamp")
					tall *= .71
			7:
				var sky = base+Vector3.UP*h
				part("spire","body",sky,Vector3(5,5,5),Vector3(PI,x,0))
				rim(sky+Vector3.UP*2.5,5,"line")
				part("spire","lamp",base+Vector3.UP,Vector3(1,2.44,1))
				h = 2.5
			8:
				part("tube","cap",base+Vector3.UP*h*.5,Vector3(.55,h,.55))
				for j in range(4):
					part("block","body",base+Vector3.UP*(h-j*1.25),Vector3(3.7-j*.29,.16,2),Vector3(.36,x,.21))
				block(base+Vector3.UP*h,Vector3(.44,.55,.44),"line")
			9:
				part("spire","body",base+Vector3.UP*h*.5,Vector3(1.7,h,1.7))
				rim(base+Vector3.UP*h*.79,2.64,"cap",Vector3(.46,x,.41))
				part("orb","lamp",base+Vector3.UP*h,Vector3.ONE*.7)
		var width = 1.25 if planet in [1,6] else .49
		kit.solid(base+Vector3.UP*h*.42,Vector3(width,h*.87,width))

func sanctuary(p):
	for s in [-1,1]:
		var root = p+Vector3(10*s,0,0)
		match planet:
			0:
				# Decommissioned engines become twin pulse shrines.
				for j in [-1,1]:
					block(root+Vector3(0,2,j*2.56),Vector3(3,5,2.45),"body",true)
				part("tube","cap",root+Vector3.UP*6,Vector3(7,5,7),Vector3(0,0,PI*.5))
				for i in range(4):
					rim(root+Vector3(-s*(2.43+i*.23),6,0),7-i*1.24,"line",Vector3(0,0,PI*.5))
			1:
				# Living arches along either side of the processional path.
				for z in [-6,0,6]:
					var tree = root+Vector3(0,0,z)
					kit.chunk("trunk",tree+Vector3.UP*6,Vector3(5.8,6.45,5.8))
					kit.solid(tree+Vector3.UP*6,Vector3(2.6,12.5,2.6))
					part("orb","cap",tree+Vector3.UP*12,Vector3(7.6,5.8,8))
					for j in range(4):
						var cord = tree+Vector3(-s*2.74,11,j-2)
						beam(cord,cord-Vector3.UP*(5+j),.13,"cap")
						part("orb","lamp",cord-Vector3.UP*(5+j),Vector3.ONE*.61)
			2:
				for z in [-5,5]:
					var foot = root+Vector3(0,0,z)
					block(foot+Vector3.UP*6,Vector3(3.5,12,3.5),"body",true)
					part("pyramid","lamp",foot+Vector3.UP*14,Vector3(4.95,4,4.95),Vector3(0,PI*.25,0))
				rim(root+Vector3.UP*8,6.8,"line",Vector3(0,0,PI*.5))
				part("orb","lamp",root+Vector3.UP*8,Vector3.ONE*4)
			3:
				for j in range(-4,5):
					var h = 18-abs(j)*3
					var stripe = root+Vector3(0,h*.5,j*2.12)
					block(stripe,Vector3(3,h,1.71),"cap",true)
					block(stripe-Vector3.RIGHT*s*1.6,Vector3(.22,h-.6,.54),"line" if j%2 else "lamp")
			4:
				for i in range(5):
					var point = root+Vector3(0,0,i*3-6)
					var h = 9-abs(i-2)*2
					part("tube","body",point+Vector3.UP*h*.5,Vector3(1.38,h,1.38))
					kit.solid(point+Vector3.UP*h*.5,Vector3(1.12,h,1.12))
					part("orb","lamp",point+Vector3.UP*h,Vector3.ONE*2.2)
					rim(point+Vector3.UP*(h-1),3.41,"cap")
			5:
				for j in range(-3,4):
					var h = 17-abs(j)*3.3
					var finger = root+Vector3(0,h*.5,j*2.8)
					part("spire","body",finger,Vector3(3,h,3),Vector3(j*.045,0,s*.14))
					part("spire","line",finger-Vector3.RIGHT*s,Vector3(1,h*.68,1))
					kit.solid(finger,Vector3(1.88,h,2))
			6:
				for j in range(7):
					var row = root+Vector3.UP*(.67+j*1.32)
					part("tube","body",row,Vector3(6-j*.4,1.19,6-j*.4))
					rim(row+Vector3.UP*.63,5.9-j*.4,"lamp")
				kit.solid(root+Vector3.UP*4,Vector3(4.79,9,4.79))
				part("spire","lamp",root+Vector3.UP*11,Vector3(3.1,6.2,3.1))
			7:
				var core = root+Vector3.UP*6.4
				for i in range(4):
					rim(core,6.8-i*.8,"cap" if i%2 else "lamp",Vector3(i*.66,i*.34,1.31))
				part("orb","line",core,Vector3.ONE*2.1)
				part("spire","body",root+Vector3.UP*1.8,Vector3(4.7,4,4.7))
				kit.solid(root+Vector3.UP,Vector3(2.8,2,2.8))
			8:
				block(root+Vector3.UP*2,Vector3(6,4.5,11),"body",true)
				block(root+Vector3.UP*5,Vector3(4,2,8),"cap",true)
				block(root+Vector3.UP*5,Vector3(4.14,.48,8.14),"line")
				for z in [-3,3]:
					beam(root+Vector3(0,5,z),root+Vector3(3*s,17,z),.42)
					block(root+Vector3(3*s,17,z),Vector3.ONE*.58,"lamp")
			9:
				for j in [-1,0,1]:
					var foot = root+Vector3(0,0,j*7)
					part("tube","body",foot+Vector3.UP*7,Vector3(2.7,14,2.7))
					kit.solid(foot+Vector3.UP*7,Vector3(2.45,14,2.45))
					part("dome","cap",foot+Vector3.UP*14,Vector3(5.9,8,5.9))
					for y in [.6,3,11.9,13.8]: rim(foot+Vector3.UP*y,3.6,"cap")
					part("orb","lamp",foot+Vector3.UP*18,Vector3.ONE*.74)
