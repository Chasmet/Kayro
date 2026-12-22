extends RefCounted

# Small landscape features use their own seed so the terrain and quest routes stay stable.
const HUES = [
	["5a5234","b7bd68","f8ad5b"], ["204331","89b535","f6cf58"],
	["655953","d8c29b","ffe3ae"], ["724129","d79b45","f8e595"],
	["404c37","8d9955","e48252"], ["42718e","b6e5f7","f0fbff"],
	["584137","d26c28","ffd64b"], ["534e55","a199a8","d0d5df"],
	["4f6176","95b3cc","ffe4c5"], ["555579","97c8de","ffede6"]]
var rng = RandomNumberGenerator.new()
var palette
var st
var organic
var placed = 0

func vertex(p,n,col,u,h):
	st.set_uv(Vector2(u,h))
	st.set_normal(n)
	st.set_color(col)
	st.add_vertex(p)

func leaf(origin,axis,side,h,w,bend,tip):
	var root = palette[0]
	var edge = origin + axis*bend + Vector3.UP*h
	var knee = origin.lerp(edge,.52) + Vector3.UP*bend*.25
	for sign_x in [-1,1]:
		var n = (Vector3.UP*.85-axis*.34+side*sign_x*.29).normalized()
		var mid = knee + side*w*sign_x
		vertex(origin,n,root,.5,0.)
		vertex(mid,n,tip.lerp(root,.32),.5+.5*sign_x,.52)
		vertex(edge,n,tip,.5,1.)

func crystal(origin,axis,h,w):
	var top = origin + Vector3.UP*h + axis*h*.28
	var crown = top - Vector3.UP*w*1.35
	for j in range(5):
		var first = Vector3.RIGHT.rotated(Vector3.UP,j*TAU/5.)
		var second = first.rotated(Vector3.UP,TAU/5.)
		var a = origin + first*w
		var b = origin + second*w
		var c = crown + first*w*.87
		var d = crown + second*w*.87
		var normal = (first+second).normalized()
		var tint = palette[1].lerp(palette[2],rng.randf_range(.0,.42))
		vertex(a,normal,palette[0],0.,0.)
		vertex(b,normal,palette[0],1.,0.)
		vertex(c,normal,tint,0.,.78)
		vertex(c,normal,tint,0.,.78)
		vertex(b,normal,palette[0],1.,0.)
		vertex(d,normal,tint,1.,.78)
		normal = (normal + Vector3.UP*.85).normalized()
		vertex(c,normal,tint,0.,.78)
		vertex(d,normal,tint,1.,.78)
		vertex(top,normal,palette[2],.5,1.)

func specimen(v,variant):
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range((9 if v.eco else 15) if organic else (3 if v.eco else 5)):
		var direction = Vector3.RIGHT.rotated(Vector3.UP,j*2.39996)
		var side = direction.cross(Vector3.UP)
		var h = rng.randf_range(.28,.92)
		var origin = direction*rng.randf_range(0,.27)
		if organic:
			var width = [.082,.026,.13][variant]
			var tip = palette[1].lerp(palette[2],rng.randf_range(.02,.3))
			leaf(origin,direction,side,h,width,rng.randf_range(.26,.64),tip)
			if variant==1 and j%4==0:
				# Narrow stems with a whorl of coloured petals above the foliage.
				var flower = origin + Vector3.UP*(.83+h*.42)
				leaf(origin,direction,side,flower.y,.021,0.,palette[1])
				for k in range(5):
					var ray = direction.rotated(Vector3.UP,k*TAU/5.)
					leaf(flower,ray,ray.cross(Vector3.UP),.065,.044,.116,palette[2])
		else: crystal(origin,direction,h,.046+.086*h)
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://scripts/undergrowth.gdshader")
	mat.set_shader_parameter("fibres",v.ground.get_shader_parameter("dirt"))
	mat.set_shader_parameter("wind",.076 if organic else 0.)
	st.set_material(mat)
	return st.commit()

func plant(v,shapes,x,z,size,variant):
	var p = v.point(x,z)
	if p.y<-.42: return
	var tilt = rng.randf_range(-.17,.17)
	var scale = Vector3(size,size*rng.randf_range(.72,1.22),size)
	v.batch("grass_edge_%d_%d" % [variant,int(z/42)],shapes[variant],p-Vector3.UP*size*.10,scale,Vector3(tilt,rng.randf_range(0,TAU),tilt*.5))
	placed+=1

func build(v):
	rng.seed = 91939+v.c*419
	palette = [Color(HUES[v.c][0]),Color(HUES[v.c][1]),Color(HUES[v.c][2])]
	organic = v.c in [0,1,3,4]
	var specimens = [specimen(v,0),specimen(v,1),specimen(v,2)]
	for i in range(int(v.length/(8.0 if v.eco else 4.2))):
		var side = 1 if i%2 else -1
		var z = rng.randf_range(20,v.length-22)
		var x = v.path_x(z,side)+side*rng.randf_range(3.1,5.4)
		if v.crossroads(x,z)<4 or absf(z-v.span)<5: continue
		var variant = i%3
		var scale = rng.randf_range(.25,.68) if organic else rng.randf_range(.19,.62)
		for j in range(3 if v.eco else 6):
			var px = x+rng.randf_range(-1.04,1.04)
			var pz = z+rng.randf_range(-1.46,1.46)
			if v.distance_path(px,pz)<2.65: continue
			plant(v,specimens,px,pz,scale*rng.randf_range(.53,1.1),variant)
	# Plant in clumps along the verges of the landing site and the refuge.
	for hub in [v.site(0),v.site(4)]:
		for side in [-1,1]:
			for j in range(11):
				var z = hub.z + j*2.61-12.
				var x = side*rng.randf_range(4.55,6.45)
				for k in range(3 if v.eco else 7):
					plant(v,specimens,x+rng.randf_range(-.65,.65),z+rng.randf_range(-.86,.86),rng.randf_range(.21,.69),j%3)
