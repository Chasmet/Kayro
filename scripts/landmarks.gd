extends RefCounted

# A single stone mesh is shared by scree, stream banks and rock shelters.
# Its chipped strata are displaced in model space so repeated pieces can be
# rotated freely without interrupting the world-space texture projection.
static func stone_mesh(mat,eco=false):
	var unit = SphereMesh.new()
	unit.radius = .5
	unit.height = 1.0
	unit.radial_segments = 8 if eco else 13
	unit.rings = 4 if eco else 7
	var data = unit.get_mesh_arrays()
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	var shape = FastNoiseLite.new()
	shape.seed = 3184
	shape.frequency = 2.26
	shape.fractal_octaves = 3
	for i in range(points.size()):
		var p = points[i]
		var seam = shape.get_noise_3dv(p)
		var d = p.normalized()
		var v = p*(.97+.39*seam)
		v.x += .13*p.y-.05*sin(11*p.z)
		v.z += .14*p.y+.05*sin(12*p.x)
		v.y = clampf(v.y+sin(v.y*19.0)*.021,-.45,.42)
		var delta = Vector3()
		for j in range(3):
			var axis = Vector3.ZERO
			axis[j] = .055
			delta[j] = shape.get_noise_3dv(p+axis)-shape.get_noise_3dv(p-axis)
		normals[i] = (d-(delta-d*d.dot(delta))*1.16).normalized()
		points[i] = v
	data[Mesh.ARRAY_VERTEX] = points
	data[Mesh.ARRAY_NORMAL] = normals
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	mesh.surface_set_material(0,mat)
	return mesh

func build(_g,v):
	var rock = stone_mesh(v.stone,true)
	var rng = RandomNumberGenerator.new()
	rng.seed = 11239+v.c*978
	# Clusters follow the local geology. Avoid the road and transverse paths.
	var count = int(v.length/(19 if v.eco else 10))
	for i in range(count):
		var z = rng.randf_range(24,v.length-28)
		var s = -1 if i%2 else 1
		var x = v.path_x(z,s)+s*rng.randf_range(5.8,12.4)
		if absf(x)<5 or v.distance_path(x,z)<5 or v.crossroads(x,z)<12: continue
		for j in range(4 if v.eco else 9):
			var px = x+rng.randf_range(-1.8,1.8)
			var pz = z+rng.randf_range(-2.51,2.51)
			if absf(px)<3.5 or v.distance_path(px,pz)<3.5: continue
			var foot = v.point(px,pz)
			if foot.y<-.45: continue
			var r = rng.randf_range(.27,1.46)
			var depth = r*rng.randf_range(.26,.64)
			var rot = Vector3(rng.randf_range(-.24,.24),rng.randf_range(0,TAU),rng.randf_range(-.2,.2))
			v.batch("stones_scree",rock,foot-Vector3.UP*.075,Vector3(r*1.6,depth,r),rot)
