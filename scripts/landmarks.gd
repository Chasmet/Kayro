extends RefCounted

# Small surface installations indicate the edges of the off-world roads.
func build(g,v):
	var accent = g.CHAPTERS[v.c][2]
	var beam = BoxMesh.new()
	beam.material = g.mat(accent,true)
	var post = BoxMesh.new()
	post.material = v.wall
	var crystal = CylinderMesh.new()
	crystal.top_radius = .02
	crystal.bottom_radius = .85
	crystal.radial_segments = 5
	crystal.material = v.stone
	var count = 19 if v.eco else 31
	for i in range(count):
		var z = 36.0 + (v.length-83.0)*(i+.5)/count
		for side in [-1,1]:
			var x = v.path_x(z,side)+side*4.85
			if absf(x)<4 or v.distance_path(x,z)<4 or v.crossroads(x,z)<8: continue
			var p = v.point(x,z)
			var h = 2.2+1.3*sin(i*1.52)
			match v.c:
				0,3,8:
					v.batch("posts",post,p+Vector3.UP*2,Vector3(.32,5,.36))
					v.batch("lines",beam,p+Vector3(-side*.65,4.35,0),Vector3(1.7,.14,.24))
					if v.c==3:
						v.batch("lines",beam,p+Vector3(0,1.9,.2),Vector3(.11,3.8,.1))
				2,5,6,7:
					for k in range(3):
						v.batch("needle",crystal,p+Vector3(k*side,h*.32,k*.8),Vector3(.9,h*.75+.6*k,.95),Vector3(.07,k*.35,-side*.12*k))
				1,4,9:
					v.batch("posts",post,p+Vector3.UP*.5,Vector3(.7,1.6,.7))
					v.batch("lines",beam,p+Vector3.UP*1.35,Vector3(.43,.43,.43),Vector3(.78,0,.78))
