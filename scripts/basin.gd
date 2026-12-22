extends RefCounted

# The combat approach, three clearings and guardian share one solid basin.
# Nothing is suspended above an empty world. The foot of each ridge is at ground level.
var floor_mesh: MeshInstance3D
# Same centres as the three combat waves and the final guardian.
const CLEARINGS = [-30.,-60.,-94.,-130.]


func build(g,material):
	var noise = FastNoiseLite.new()
	noise.seed=918+g.chapter*100
	noise.frequency=.061
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var columns = 63
	for j in range(84):
		var z = 6-j*3
		var bend = sin(j*.4+g.chapter)*2.1
		var distance_z = 1000.
		for centre in CLEARINGS:
			distance_z = minf(distance_z,absf(z-centre))
		for i in range(columns):
			var x = (i-31)*4
			var n = noise.get_noise_2d(x,z)
			var side = smoothstep(13,62,absf(x+bend))
			var rear = smoothstep(144,218,-z)
			var relief = maxf(side,rear)
			var slope = (10.0+g.chapter%4*3+12*n+5*cos(.13*z+x*.07))*relief
			if g.chapter in [0,2,6]: slope+=floorf(relief*4.0)*2.1
			var p = Vector3(x,maxf(0,slope),z)
			st.set_uv(Vector2(x,z)*.25)
			var track = 1.-smoothstep(1.4,6.6,absf(x-bend*.86+n*1.1))
			# Worn patches are baked into the existing mesh. No extra decals or collisions.
			var radius = 10. if z < -111 else 7.
			var radial = sqrt(x*x+distance_z*distance_z)+n*1.6
			var wear = 1.-smoothstep(radius-3.,radius+1.,radial)
			var scuff = 1.-smoothstep(.0,3.8,absf(radial-radius))
			var path = maxf(track*.72,wear*(.76+.18*n))
			st.set_color(Color(path,relief*.25,1.0,1.0-relief*.15-scuff*.27))
			st.set_smooth_group(0)
			st.add_vertex(p)
			if i>0 and j>0:
				var k=j*columns+i
				for q in [k-columns-1,k,k-columns,k-columns-1,k-1,k]: st.add_index(q)
	st.generate_normals()
	st.generate_tangents()
	floor_mesh=g.mesh(g.world,st.commit(),Vector3.ZERO,material)
	floor_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# A single collider keeps seams out of the landing zones.
	var ground=g.box(g.world,Vector3(0,-1.0,-71.75),Vector3(28,2,155.5),Color.BLACK,true)
	ground.get_child(0).visible=false
	for side in [-1,1]:
		var edge=g.box(g.world,Vector3(side*13.9,4,-72),Vector3(.4,12,156),Color.BLACK,true)
		edge.get_child(0).visible=false
	var end=g.box(g.world,Vector3(0,4,-148),Vector3(28,12,.5),Color.BLACK,true)
	end.get_child(0).visible=false

func dress(v):
	floor_mesh.material_override=v.ground
	floor_mesh.visibility_range_end=450
	var stone=v.outcrop(91)
	var rng=RandomNumberGenerator.new()
	rng.seed=1234+v.c
	for i in range(230 if v.eco else 410):
		var z = rng.randf_range(-175,4)
		var side = 1 if i%2 else -1
		var size = rng.randf_range(.6,4.6)
		var x = side*rng.randf_range(14.5+size,48)
		if i<68:
			x=side*(15.1+size*.7)
			z=3.0-4.58*floorf(i*.5)
			size+=2
		if i<15:
			z=-154
			x=(i-7)*3.2
		var at = Vector3(x,-.55 if absf(x)<24 else .2,z)
		v.batch("basin",stone,at,Vector3(size*1.35,size*(1.4+.85*cos(i)),size*1.45),Vector3(.2,i,.24))
	for i in range(570 if not v.eco else 280):
		var size = rng.randf_range(.07,.46)
		var x = (-1 if i%2 else 1)*rng.randf_range(7.7,13.8)
		var pos=Vector3(x,.0,rng.randf_range(-145,5))
		v.batch("stonesB",stone,pos,Vector3(size*1.5,size,size),Vector3(0,i,0))
		if v.c==1: v.batch("grassB"+str(int(pos.z/36)),v.herb,pos,Vector3.ONE*rng.randf_range(.4,1.2))
