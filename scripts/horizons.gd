extends RefCounted

# A continuous landscape beyond the walkable terrain. No collision, reflection
# probes, extra textures or per-frame updates. The arena also has a basin floor.
const COLORS = [
	["af5531","d07a4c","efad72"], # Mars, grès ferrugineux
	["496439","777775","e7edf4"], # Terre, étages alpin et nival
	["74665d","897d71","c6b7a3"], # Mercure, escarpements et bassins
	["764132","ae6c40","e3a65b"], # Vénus, basaltes sous la brume
	["745133","987241","c9a76e"], # Titan, dunes et berges
	["456984","90b8ce","eff8ff"], # Europe, failles dans la banquise
	["5f3427","bf7133","e4c15c"], # Io, dépôts soufrés
	["5d5a5a","8c8987","c7c5c2"], # Lune, remparts de cratères
	["48494d","878e96","c6d5e0"], # Ganymède, terrains striés
	["a2745c","c3afab","f7f3ed"]  # Pluton, montagnes de glace
]
const ALTITUDE = [118.,176.,78.,96.,55.,62.,125.,79.,84.,138.]
var c = 0
var width = 120.0
var length = 1500.0
var elevation = 120.0
var noise = FastNoiseLite.new()
var paint = []
var rock: StandardMaterial3D
var trees = []
var eco = false

func build(g,v):
	c = v.c
	width = float(v.bounds_x)
	length = float(v.length)
	eco = v.eco
	elevation = ALTITUDE[c]
	noise.seed = 187+83*c
	noise.frequency = .014
	noise.fractal_octaves = 4 if not eco else 3
	noise.fractal_gain = .52
	for color in COLORS[c]: paint.append(Color(color))
	rock = StandardMaterial3D.new()
	rock.albedo_texture = v.stone.albedo_texture
	rock.albedo_color = Color(1.54,1.54,1.54)
	rock.vertex_color_use_as_albedo = true
	rock.vertex_color_is_srgb = true
	rock.roughness = .95
	rock.texture_repeat = true
	var step = 14 if eco else 9
	var half = ceili((width+250.)/step)
	var inner = floori((width-7.)/step)
	var count = ceili((length+303.)/step)
	# Chunking allows the renderer to reject terrain beyond the far plane.
	var bands = 24 if eco else 36
	for start in range(0,count,bands):
		var rows = mini(bands,count-start)
		var left = -half
		if start*step-211<40:
			strip(g,start,rows,step,left,half)
		else:
			strip(g,start,rows,step,left,-inner)
			strip(g,start,rows,step,inner,half)
	if not trees.is_empty(): treeline(g)

func strip(g,start,rows,step,left,right):
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stride = right-left+1
	for row in range(rows+1):
		var z = float((start+row)*step-211)
		for col in range(stride):
			var x = float((left+col)*step)
			var n = noise.get_noise_2d(x,z)
			var detail = noise.get_noise_2d(x*3.1,z*3.1)
			var y = height(x,z,n,detail)
			var p = Vector3(x,y,z)
			st.set_color(tint(x,y,z,n,detail))
			st.set_uv(Vector2(x+.36*y,z+.65*y)*.053)
			st.add_vertex(p)
			if c==1 and y>13 and y<62 and n<.21 and col>0 and row>0:
				trees.append(p)
			if col>0 and row>0:
				var k = row*stride+col
				for idx in [k-stride-1,k-stride,k,k-stride-1,k,k-1]: st.add_index(idx)
	st.generate_normals()
	var node = g.mesh(g.world,st.commit(),Vector3.ZERO,rock)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func height(x: float,z: float,n: float,f: float) -> float:
	var arena = 1.0-smoothstep(-29.,10.,z)
	var rim = lerpf(width,58.,arena)
	var floor_y = lerpf(-31.,-7.8,arena)
	var along = absf(x)-rim
	# Behind the final arena the floor rises into the valley headwall.
	var end = maxf((-z-168.)*3.8,(z-length-10.)*1.95)
	var dist = maxf(along,end)
	if dist<=0.0:
		return floor_y+arena*minf(4.0,absf(x)*.20)+(n+f*.42)*2.
	var t = clampf((dist+12*n)/194.,0.,1.)
	var shoulder = .69+.44*noise.get_noise_2d(z*.63,x*.4)+.26*n
	var h = .0
	match c:
		0:
			# Narrow talus, two nearly vertical strata and fluted flat-topped buttes.
			var level = t+.085*n+.036*f
			h = .14*t+.31*smoothstep(.15,.23,level)+.54*smoothstep(.44,.55,level)
			h = h*(.75+.29*smoothstep(-.2,.25,n))+.06*f
		1,9:
			# Worn glacial gullies and sharp frost-split crests.
			var spur = 1.-absf(noise.get_noise_2d(x*1.53+31.,z*.83)*1.44)
			h = smoothstep(.0,.94,t)*(.35+.45*spur+.47*shoulder+.15*f)
			if c==9: h = lerpf(h,roundf(h*7.)/7.,.39)
		2,7:
			var basin = length_of_rim(x,z,107. if c==2 else 81.)
			h = .14+.23*t+.38*exp(-absf(basin-.71)*6.)+.17*n+.10*f
			if c==2: h += .32*smoothstep(.30,.39,t+n*.1)
		3:
			h = .74*smoothstep(.04,.77,t)+.25*n+.1*f
			h -= .22*exp(-absf(t-.8)*12.)
		4:
			var dunes = sin(dist*.13+z*.09+4.*n)
			h = .27+.34*t+.12*dunes+.17*n+.05*f
		5,8:
			var fault = absf(sin(.087*x+.048*z+n*2.4))
			var ridge = smoothstep(.41,.89,fault)
			h = .29+.29*t+.30*ridge+.19*n+.14*f
			if c==8: h = .6*h+.28*smoothstep(.54,.62,t)
		6:
			var cone = 1.-clampf(length_of_rim(x,z,145.),0.,1.)
			h = .21+.98*cone-.37*smoothstep(.72,.89,cone)+.21*n+.11*f
	var relief = elevation*h*(.42+.76*shoulder)
	var y = lerpf(floor_y,relief,smoothstep(.0,36.,dist))
	# Drop the far side of the ridge instead of ending in a vertical curtain.
	return lerpf(y,-37.,smoothstep(185.,249.,dist)) if end<along else y

func length_of_rim(x,z,radius):
	var q = fposmod(z+radius,2.*radius)-radius
	return Vector2((absf(x)-width-104.)*.82,q).length()/radius

func tint(x,y,z,n,f):
	var h = y/elevation
	var rock_color = paint[0].lerp(paint[1],smoothstep(.03,.44,h+.28*f))
	var highlight = smoothstep(.48,.91,h+n*.20+f*.18)
	match c:
		0:
			highlight = .28+.17*sin(y*.94+.8*n)+.19*sin(y*.32+f)
		1:
			highlight = smoothstep(.47,.67,h+.22*f+.11*n)
		2,7:
			highlight = smoothstep(.31,.89,h+.3*f)
		5,8:
			highlight = smoothstep(.10,.62,h+.17*cos(x*.17+z*.08))
		6:
			highlight = smoothstep(.06,.32,f+.3*n)
		9:
			highlight = smoothstep(.18,.47,h-.19*n)
	var color: Color = rock_color.lerp(paint[2],highlight)
	return color.darkened(clampf(.09-.25*n-.14*f,.0,.32))

func treeline(g):
	# A carpet of low-poly fir silhouettes in the distant Alpine foothills.
	var pine = CylinderMesh.new()
	pine.top_radius = .008
	pine.bottom_radius = .52
	pine.height = 1.0
	pine.radial_segments = 5
	pine.rings = 0
	pine.material = g.mat(Color("203e2a"))
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = pine
	var density = 1 if eco else 3
	mm.instance_count = trees.size()*density
	var rng = RandomNumberGenerator.new()
	rng.seed = 4267
	for i in range(mm.instance_count):
		var pos: Vector3 = trees[int(i/density)]
		var h = rng.randf_range(6.5,15.)
		pos += Vector3(rng.randf_range(-4,4),h*.26,rng.randf_range(-4,4))
		mm.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(h*.36,h,h*.36)),pos))
	var forest = MultiMeshInstance3D.new()
	forest.multimesh = mm
	forest.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.world.add_child(forest)
