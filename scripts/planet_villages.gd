extends RefCounted

# Settlements are indexed in campaign order. A kit shares surfaces and sector
# batches between the landing settlement, the farms and the trail shelters.
const CLADDING = ["cda47e","d1b288","cbc5b7","e9cb8b","9b7357","ccd6e3","806655","cdc9ba","919ba9","bbc7cc"]
const STRIPE = ["ab4627","64442a","916338","c78b32","a9652d","487794","9c3520","716452","a3683d","53697e"]
const FRAMES = ["544a42","41302a","5d5e59","785b37","4c443c","455059","302e2d","615e5d","404855","39444e"]
const VILLAGES = [
	["ledge","farm","module","derrick","dome","house"],
	["grove","house","farm","house","grove","house"],
	["panels","panels","dome","dome","farm","panels"],
	["derrick","farm","house","house","module","dome"],
	["crane","module","farm","crane","dome","house"],
	["ice","dome","module","farm","ice","dome"],
	["sulfur","house","module","derrick","sulfur","farm"],
	["dome","farm","dome","panels","dome","panels"],
	["farm","module","ice","derrick","module","house"],
	["ice","ice","farm","ice","house","dome"]
]
var kit
var v
var c
var garden = false
var paints = {}
var rng = RandomNumberGenerator.new()

func create(g,k):
	kit = k
	v = kit.valley
	c = v.c
	garden = c==1
	rng.seed = 19080+c*419
	var siding = v.wall.duplicate()
	siding.albedo_color = Color(CLADDING[c]).lightened(.20)
	siding.uv1_scale = Vector3.ONE*.19
	siding.roughness = .78
	var foundation = v.stone.duplicate()
	foundation.albedo_color = Color("9b948b")
	foundation.uv1_scale = Vector3.ONE*.39
	# Keep the tiny architectural details on simple materials to limit texture fetches.
	var dark = g.mat(Color(FRAMES[c]))
	if not v.eco:
		dark.albedo_texture = v.wall.albedo_texture
		dark.uv1_triplanar = true
		dark.uv1_world_triplanar = true
		dark.uv1_scale = Vector3(.65,.38,.65)
		dark.albedo_color = dark.albedo_color.lightened(.19)
	dark.metallic = .10 if garden else .43
	dark.roughness = .53
	var panes = g.mat(Color("213b4b"))
	panes.metallic = .32
	panes.roughness = .19
	var sunlit = g.mat(Color("d89855"),true)
	sunlit.emission_energy_multiplier = .48
	var roof = v.mineral("slate_floor" if garden else "blue_metal_plate")
	roof.albedo_color = Color("b39382" if garden else "bdc1c3")
	roof.uv1_scale = Vector3.ONE*.24
	roof.normal_enabled = not v.eco
	roof.normal_scale = .57
	var glazing = g.mat(Color("8eb9bf"))
	glazing.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glazing.albedo_color = Color(.48,.71,.75,.19)
	glazing.roughness = .23
	glazing.metallic = .18
	glazing.cull_mode = BaseMaterial3D.CULL_BACK
	var grass = v.mineral("forest_ground_04")
	grass.albedo_color = Color("97c05e")
	grass.normal_enabled = false
	paints = {"skin":siding,"base":foundation,"slate":roof,"trim":dark,"rust":g.mat(Color(STRIPE[c])),"lit":sunlit,"window":panes,"clear":glazing,"leaf":g.mat(Color("568039")),"lawn":grass}
	kit.library["brick"].material = foundation
	kit.library["band"].material = siding
	village(v.site(0))
	nursery(v.site(1))
	refuge(v.site(4))
	# Paired outposts share the level plots used by the settlers and path planner.
	for leg in range(4):
		var middle = (v.site(leg).z+v.site(leg+1).z)*.5
		for side in [-1,1]:
			relay(middle,side,leg)

func part(kind,paint,p,size,rot=Vector3.ZERO):
	var key = kind+"_"+paint
	if not kit.library.has(key):
		var shape
		match kind:
			"dome":
				shape = SphereMesh.new()
				shape.radius = .5
				shape.height = .5
				shape.is_hemisphere = true
				shape.radial_segments = 20
				shape.rings = 7
			"drum":
				shape = CylinderMesh.new()
				shape.height = 1.0
				shape.rings = 1
				shape.radial_segments = 20
			"gable": shape = PrismMesh.new()
			_: shape = BoxMesh.new()
		shape.material = paints[paint]
		kit.library[key] = shape
	kit.chunk(key,p,size,rot)

func box(p,size,paint="skin",rot=Vector3.ZERO):
	part("block",paint,p,size,rot)

func beam(a,b,w,paint="trim"):
	var offset = b-a
	if offset.length_squared()<.001: return
	var axis = offset.normalized()
	var basis = Basis.looking_at(axis,Vector3.UP if absf(axis.y)<.98 else Vector3.RIGHT)
	box((a+b)*.5,Vector3(w,w,offset.length()),paint,basis.get_euler())

func village(p):
	for s in [-1,1]:
		for i in range(-1,2):
			var index = i+1+(3 if s>0 else 0)
			var pos = p+Vector3(s*(10.55+.48*absf(i)),0,8.6*i)
			plot(pos,s,VILLAGES[c][index])
		if garden:
			for z in [-4.3,4.3]:
				var tree = p+Vector3(7.5*s,0,z)
				pine(tree,5.6)
				kit.solid(tree+Vector3.UP*1.9,Vector3(.32,3.8,.32))
		else:
			var rack = p+Vector3(7.3*s,0,s*4.4)
			for j in range(2):
				box(rack+Vector3(0,.39+j*.68,0),Vector3(.94,.63,.94),"rust")
				box(rack+Vector3(0,.63+j*.68,0),Vector3(1,.08,1),"trim")
			kit.solid(rack+Vector3.UP*.66,Vector3(.92,1.32,.92))

func nursery(p):
	var side = signf(p.x)
	for s in [-1,1]:
		# Leave the approach and the distant camera clear behind the quest giver.
		var origin = p+Vector3(-side*5.7,0,s*9.7)
		if garden:
			field(origin,3.35)
			for i in [-1,0,1]:
				var foot = p+Vector3(i*4.4,0,s*10.4)
				pine(foot,5.9+i)
				kit.solid(foot+Vector3.UP*2,Vector3(.38,4,.38))
		else:
			building(origin,side,"farm",true)
	# A seed-storage building sits opposite the approach, behind the clearing.
	building(p+Vector3(side*9.1,0,0),side,"house" if garden else "module",false)

func refuge(p):
	for s in [-1,1]:
		var foot = p+Vector3(10.65*s,0,0)
		building(foot,s,"house" if garden else ("module" if s>0 else "dome"),true)
		for z in [-8.2,8.2]:
			var pad = foot+Vector3(0,0,z)
			if garden:
				pine(pad,6.85)
				kit.solid(pad+Vector3.UP*2.7,Vector3(.41,5.4,.41))
			else:
				solar(pad,s)

func relay(z,side,leg):
	# A gap of at least six metres either side of the centre is kept clear for
	# travellers. Both ways into the settlement run across the open street.
	for end in [-1,1]:
		var origin = v.point(68*side,z+10.55*end)
		var occupied = false
		for cache in v.caches:
			if absf(cache.position.x-origin.x)<11 and absf(cache.position.z-origin.z)<11:
				occupied = true
		if occupied: continue
		var idx = (c+leg+int(side>0))%3
		var style = ["module","dome","house"][idx] if end<0 else ["farm","module","dome"][idx]
		if garden: style = "house" if end<0 or leg%2==0 else "field"
		if style=="field":
			field(origin,3.2)
			for i in [-1,1]: pine(origin+Vector3(i*2.7,0,2.1),4.4)
		else:
			building(origin,side,style,false)

func building(center,s,kind,detailed):
	var low = center.y
	var high = low
	for a in [-1,0,1]:
		for b in [-1,0,1]:
			var h = v.height(center.x+a*3.4,center.z+b*3.4)
			low = minf(low,h)
			high = maxf(high,h)
	var p = Vector3(center.x,high+.19,center.z)
	var footing = high-low+.83
	var size = Vector3(7.05,footing,7.23)
	var floor_point = p-Vector3.UP*(footing*.5)
	box(floor_point,size,"base")
	kit.solid(floor_point,size)
	if kind=="farm":
		greenhouse(p,s,detailed)
	elif kind=="dome":
		habitat(p,s,detailed)
	elif kind=="house":
		chalet(p,s,detailed)
	else:
		lab(p,s,detailed)
	# A short stepped ramp bridges the foundation and uneven terrain.
	var rise = p.y-v.height(p.x-4.1*s,p.z)
	var count = clampi(ceili(rise/.21),1,5)
	for j in range(count):
		var h = .07+maxf(.05,rise)*(count-j)/count
		var step = p+Vector3(-s*(3.52+.22*j),h*.5-rise-.06,0)
		box(step,Vector3(.46,h,2.25),"trim")

func window(p,normal,width,h,lit):
	var size = Vector3(width,h,.14)
	var rot = Vector3(0,atan2(normal.x,normal.z),0)
	box(p,size,"trim",rot)
	box(p+normal*.092,size-Vector3(.18,.18,.07),"lit" if lit else "window",rot)
	box(p+normal*.145,Vector3(.064,h-.05,.055),"trim",rot)
	box(p+Vector3.UP*(h*.5+.07),Vector3(width+.18,.13,.39),"trim",rot)

func entrance(p,s,airlock):
	var w = 1.76 if airlock else 1.3
	box(p+Vector3.UP*1.21,Vector3(.26,2.45,w+.21),"trim")
	box(p+Vector3(-s*.16,1.16,0),Vector3(.135,2.32,w),"rust")
	box(p+Vector3(-s*.27,1.64,0),Vector3(.09,.47,w*.57),"window")
	box(p+Vector3(-s*.29,1.05,w*.35),Vector3(.09,.16,.29),"trim")
	box(p+Vector3(-s*.34,2.57,0),Vector3(.98,.13,w+.55),"trim")
	box(p+Vector3(-s*.43,2.47,0),Vector3(.19,.12,.48),"lit")
	if airlock:
		box(p+Vector3(-s*.24,1.15,0),Vector3(.035,2.29,.041),"trim")
		box(p+Vector3(-s*.14,1.32,-w*.68),Vector3(.24,.43,.22),"window")

func chalet(p,s,detail):
	var two_floors = detail and (s<0 or garden)
	var h = 5.85 if two_floors else 3.42
	var shell = Vector3(6.32,h,6.65)
	box(p+Vector3.UP*h*.5,shell)
	kit.solid(p+Vector3.UP*h*.5,shell)
	for x in [-1,1]:
		for z in [-1,1]:
			box(p+Vector3(x*3.1,h*.5,z*3.27),Vector3(.34,h,.36),"trim")
	# The roof slopes down over both sides of the timber gable.
	part("gable","skin",p+Vector3.UP*(h+1.12),Vector3(6.36,2.24,6.66))
	for dir in [-1,1]:
		var rot = Vector3(0,0,-dir*.602)
		box(p+Vector3(dir*1.86,h+.99,0),Vector3(4.65,.24,7.63),"slate",rot)
		box(p+Vector3(dir*3.76,h-.33,0),Vector3(.16,.27,7.72),"trim")
		for face in [-1,1]:
			box(p+Vector3(dir*1.86,h+.97,face*3.79),Vector3(4.69,.34,.15),"trim",rot)
			for k in range(2 if two_floors else 1):
				var y = 1.59+k*2.83
				window(p+Vector3(dir*3.18,y,face*2.06),Vector3.RIGHT*dir,1.33,1.27,dir<0 and face>0)
				window(p+Vector3(dir*1.54,y,face*3.34),Vector3.BACK*face,1.58,1.32,face==1 and k==0)
	if two_floors:
		box(p+Vector3.UP*2.95,Vector3(6.5,.18,6.83),"trim")
		box(p+Vector3(0,3.04,3.61),Vector3(5.58,.2,.9),"rust")
		box(p+Vector3(0,3.91,4),Vector3(5.62,.14,.12),"trim")
		for i in range(-5,6):
			box(p+Vector3(i*.54,3.48,4),Vector3(.1,.86,.12),"trim")
	box(p+Vector3.UP*(h+2.3),Vector3(.29,.26,7.74),"trim")
	window(p+Vector3(0,h+.76,3.34),Vector3.BACK,1,.9,false)
	var chimney = p+Vector3(s*1.8,h+1.44,-1.62)
	box(chimney,Vector3(.79,3.59,.78),"base")
	box(chimney+Vector3.UP*1.81,Vector3(1,.21,1),"trim")
	entrance(p-Vector3.RIGHT*3.2*s,s,not garden)
	if not garden:
		box(p+Vector3(-2.2*s,.74,3.53),Vector3(1.34,1.33,.68),"trim")
		for j in range(5): box(p+Vector3(-2.2*s,.34+j*.19,3.91),Vector3(1.15,.064,.13),"rust")

func lab(p,s,detail):
	var h = 4.12 if c in [0,2,6,8] else 3.44
	var size = Vector3(6.62,h,6.73)
	box(p+Vector3.UP*h*.5,size)
	kit.solid(p+Vector3.UP*h*.5,size)
	for y in [.29,h-.36]:
		box(p+Vector3.UP*y,Vector3(6.72,.34,6.81),"rust")
	box(p+Vector3.UP*(h+.16),Vector3(6.92,.34,7.11),"slate")
	for z in [-1,1]:
		window(p+Vector3(-3.33*s,1.76,z*2.05),Vector3.LEFT*s,1.4,1.24,z>0)
		window(p+Vector3(0,1.73,z*3.38),Vector3.BACK*z,4.59,1.36,z>0)
		for x in [-1,1]:
			box(p+Vector3(3.21*x,h*.5,3.31*z),Vector3(.39,h,.35),"trim")
			box(p+Vector3(2.63*x,h*.5,3.46*z),Vector3(.135,h,.12),"trim")
	entrance(p+Vector3(-s*3.37,0,0),s,true)
	if detail:
		for i in [-1,1]:
			var tank = p+Vector3(2.04*s,h+1.14,1.64*i)
			part("drum","trim",tank,Vector3(1.53,1.68,1.53))
			part("drum","rust",tank+Vector3.UP*.49,Vector3(1.59,.2,1.59))
			part("dome","skin",tank+Vector3.UP*.84,Vector3(1.5,.83,1.5))
		for j in range(5):
			box(p+Vector3(-.86*s,h+.76,j*1.1-2.2),Vector3(3.28,.13,1.02),"window",Vector3(0,0,s*.23))
		for j in [-1,1]:
			box(p+Vector3(s*.61,h+.71,j*1.95),Vector3(.14,.91,.14),"trim")
		if c==0 or c==6:
			for i in range(5):
				box(p+Vector3(i*.58-1.16,.52,3.52),Vector3(.48,.51,.22),"trim")

func habitat(p,s,detail):
	# A cylindrical inhabited ring below a shallow segmented pressure shell.
	var height = [2.26,2.8,2.36,2.61,2.2,2.31,2.1,2.84,2.24,2.92][c]
	part("drum","skin",p+Vector3.UP*height*.5,Vector3(6.88,height,6.88))
	for y in [.36,height]:
		part("drum","rust",p+Vector3.UP*y,Vector3(7,.25,7))
	part("dome","skin",p+Vector3.UP*height,Vector3(6.84,5.04,6.84))
	var hull = CylinderShape3D.new()
	hull.radius = 3.42
	hull.height = height+1.34
	kit.collider(p+Vector3.UP*hull.height*.5,hull)
	for j in range(10):
		var a = TAU*j/10
		var axis = Vector3(cos(a),0,sin(a))
		if absf(axis.z)>.17:
			box(p+axis*3.38+Vector3.UP*(height-.83),Vector3(1.54,.72,.125),"window" if j%3 else "lit",Vector3(0,-a+PI*.5,0))
		if detail:
			var prev = p+axis*3.46+Vector3.UP*height
			for i in range(1,6):
				var b = PI*.1*i
				var next = p+axis*3.46*cos(b)+Vector3.UP*(height+2.54*sin(b))
				beam(prev,next,.092)
				prev = next
	part("drum","trim",p+Vector3.UP*(height+2.52),Vector3(1.62,.31,1.62))
	part("drum","window",p+Vector3.UP*(height+2.71),Vector3(1.21,.17,1.21))
	box(p-Vector3.RIGHT*2.78*s+Vector3.UP*1.38,Vector3(1.81,2.78,2.71),"slate")
	entrance(p-Vector3.RIGHT*3.7*s,s,true)

func greenhouse(p,s,detail):
	# The glazing is a half-dome with visible radial ribs and planted terraces.
	part("drum","trim",p+Vector3.UP*.13,Vector3(7.23,.29,7.23))
	part("drum","lawn",p+Vector3.UP*.29,Vector3(6.88,.17,6.88))
	part("dome","clear",p+Vector3.UP*.37,Vector3(7.1,8.6,7.1))
	var cover = CylinderShape3D.new()
	cover.radius = 3.48
	cover.height = 3.42
	kit.collider(p+Vector3.UP*cover.height*.5,cover)
	for j in range(10):
		var angle = TAU*j/10
		var axis = Vector3(cos(angle),0,sin(angle))
		var last = p+Vector3.UP*.36+axis*3.58
		for i in range(1,7):
			var a = PI*i/12
			var next = p+Vector3.UP*(.36+4.34*sin(a))+axis*3.58*cos(a)
			beam(last,next,.092)
			last = next
	part("drum","trim",p+Vector3.UP*4.68,Vector3(1.09,.22,1.09))
	field(p+Vector3.UP*.4,2.8)
	for j in [-1,1]:
		pine(p+Vector3(1.31*s,.37,j*.8),2.88 if j<0 else 3.18)
	if detail:
		box(p+Vector3(-s*3.22,1.42,0),Vector3(.99,2.82,2.63),"skin")
		entrance(p-Vector3.RIGHT*3.72*s,s,true)

func field(p,r):
	if garden:
		box(p+Vector3.UP*.024,Vector3(r*2,.104,r*1.6),"lawn")
	for j in [-1,0,1]:
		var start = p+Vector3(0,.14,j*r*.58)
		var width = (1.3 if j!=0 else 1.5)*r
		box(start,Vector3(width,.29,.85),"trim")
		var n = 5 if v.eco else 9
		for i in range(n):
			var x = width*((i+.5)/n-.5)
			var seed = start+Vector3(x,.13,0)
			part("dome","leaf",seed,Vector3(width/n*1.13,rng.randf_range(.62,1.15),.77))

func pine(p,h):
	kit.chunk("trunk",p+Vector3.UP*h*.46,Vector3(.08*h,.46*h,.08*h))
	kit.chunk("fir",p,Vector3.ONE*h,Vector3(0,p.x,0))

func solar(p,s):
	kit.solid(p+Vector3.UP*1.78,Vector3(4.67,.2,5.81),Vector3(0,0,s*.32))
	for j in [-1,1]:
		box(p+Vector3(0,.28,j*1.82),Vector3(4.48,1.8,.56),"base")
		beam(p+Vector3(s*1.5,.8,j*1.82),p+Vector3(s*1.5,2.24,j*1.82),.19)
		beam(p+Vector3(-s*1.5,.8,j*1.82),p+Vector3(s*1.5,2.24,j*1.82),.19)
		kit.solid(p+Vector3(0,.47,j*1.82),Vector3(4.5,1.44,.55))
	for j in range(-2,3):
		var panel = p+Vector3(0,1.78,j*1.17)
		box(panel,Vector3(4.67,.14,1.14),"trim",Vector3(0,0,s*.32))
		box(panel+Vector3.UP*.099,Vector3(4.55,.09,1.05),"window",Vector3(0,0,s*.32))

# Local industry and terrain occupy different plots in each landing zone.
func plot(p,s,kind):
	match kind:
		"grove":
			for i in range(7):
				var t=p+Vector3(s*(i%3-1)*1.95,0,(i/3-1)*2.34)
				pine(t,6.1+2.7*sin(i*3.9))
				kit.solid(t+Vector3.UP*2,Vector3(.32,4,.32))
			field(p-Vector3.RIGHT*s*2.7,1.04)
		"ledge","ice","sulfur":
			for i in range(7):
				var foot=p+Vector3(s*(i%3-1)*1.78,0,(i/3-1)*1.82)
				var h=5.1+3.46*cos(i*4.76+c)
				if kind=="ice":
					kit.chunk("spire",foot+Vector3.UP*h*.41,Vector3(2.16,h,2.52),Vector3(-.14,i,.25*s))
				else:
					for k in range(4):
						var r=3.7-k*.34
						var mass=Vector3(r,h*.52,r)
						kit.chunk("crag",foot+Vector3.UP*h*k*.145,mass,Vector3(.06,i*2,.03*k))
				kit.solid(foot+Vector3.UP*h*.24,Vector3(1.8,h*.51,1.81))
			if kind=="sulfur":
				for i in range(3):
					box(p+Vector3(-s*3.08,.12,i-1),Vector3(.34,.26,.81),"lit")
		"panels":
			solar(p,s)
		"crane","derrick":
			for i in [-1,1]:
				var foot=p+Vector3(0,0,1.2*i)
				beam(foot,foot+Vector3.UP*7,.39,"rust")
				kit.solid(foot+Vector3.UP*3.5,Vector3(.47,7,.47))
				for k in range(3):
					beam(foot+Vector3.UP*(k*2),foot+Vector3(0,2+k*2,-2.4*i),.145)
			var peak=p+Vector3.UP*7
			box(peak,Vector3(2.7,.32,3.8),"trim")
			box(peak+Vector3.UP*.65,Vector3(1.9,1.22,2.92),"rust")
			box(peak+Vector3.UP*.81,Vector3(2.03,.42,3.04),"window")
			var boom=peak+Vector3(-s*5.7,1.42,0) if kind=="crane" else peak+Vector3(.6,5.51,0)
			beam(peak+Vector3.UP,boom,.39,"rust")
			beam(peak-Vector3.UP*2,boom,.17)
			beam(boom,boom-Vector3.UP*3.3,.05)
			box(boom-Vector3.UP*3.45,Vector3(.48,.4,.48),"lit")
		_:
			building(p,s,kind,true)
