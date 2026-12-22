extends RefCounted

# A small flock circles feeding grounds, skims the road and climbs away from danger.
# Bodies and left/right wings are each drawn as a single MultiMesh.
var bodies
var left
var right
var start = Vector3.ZERO
var grounds = []
var count = 0
var t = 0.
var alarm = 0.
var climb = 0.
var leader = Transform3D.IDENTITY
var step = 0.
var perch = -2

func instances(v,shape):
	var node = MultiMeshInstance3D.new()
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = shape
	mm.instance_count = count
	node.multimesh = mm
	node.visibility_range_end = 73 if v.eco else 109
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v.root.add_child(node)
	return node

func wing(g,side,feather):
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var root = Vector3(0,0,-.12)
	var bend = Vector3(side*.31,.076,-.18)
	for j in range(7):
		var offset = j*.053
		var point = Vector3(side*(.76-.041*j),-.073,offset-.18)
		var face = [root,bend,point]
		if j==6: face.append_array([root,point,Vector3(0,0,.19)])
		for p in face:
			st.set_normal(Vector3.UP)
			st.set_color(feather if p!=point else feather.lightened(.46))
			st.add_vertex(p)
		bend = point
	var m = g.mat(Color.WHITE)
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(m)
	return st.commit()

func create(g,v):
	grounds = [v.site(0),v.site(1),v.site(4)]
	if v.flooded: grounds.append(v.point(0,v.span))
	count = 4 if v.eco else 7
	var tone = Color("253c54" if v.c==1 else ("884125" if v.c==3 else "195957"))
	var body = SphereMesh.new()
	body.radial_segments = 8
	body.rings = 4
	body.material = g.mat(tone.lightened(.22))
	bodies = instances(v,body)
	left = instances(v,wing(g,-1,tone))
	right = instances(v,wing(g,1,tone))
	update(g,v,.08)

func update(g,v,dt):
	step += dt
	if step < (.064 if v.eco else .032): return
	t += step
	alarm = maxf(0,alarm-step)
	climb = move_toward(climb,1. if alarm>1.8 else 0.,step*(1.15 if alarm>1.8 else .55))
	step = 0.
	var here = g.player.position
	var best = 8700.
	var closest = -1
	for i in range(grounds.size()):
		var d = grounds[i].distance_squared_to(here)
		if d<best:
			best = d
			closest = i
	if closest!=perch or t<=.051:
		perch = closest
		for node in [bodies,left,right]: node.visible = perch>=0
		if perch>=0: start = grounds[perch]
	if perch<0: return
	if best<360 and (g.car_mode!="" or g.attack_timer>0.0): alarm = 3.2
	for i in range(count):
		var phase = t*.43-i*.113
		var spread = float(i%3)-1.
		var path = Vector3(12.*sin(phase)+spread*2.35,0,15.*cos(phase)+spread*1.6)
		var altitude = 10.1 + 1.65*sin(phase*2+.24*i) + i*.28
		# Dip over open ground only. Keep the flock above roofs and tree crowns.
		var descent = (1.-smoothstep(1.,4.7,absf(path.x)))*smoothstep(9.,13.,path.z)
		var height = altitude - descent*6.1
		var panic = smoothstep(0.,2.8,alarm)
		height += climb*4.6
		var p = start + path + Vector3.UP*height
		var heading = Vector3(12*cos(phase),.9*cos(phase*2),-15*sin(phase)).normalized()
		var basis = Basis.looking_at(heading,Vector3.UP).rotated(heading,.25+.1*sin(phase))
		var flapping = .5+.5*sin(t*1.3+i*.72)
		var wing_angle = .14+sin(t*12.5+i*1.5)*(.08+.68*maxf(panic,flapping))
		bodies.multimesh.set_instance_transform(i,Transform3D(basis*Basis.from_scale(Vector3(.17,.14,.56)),p))
		var pose = Transform3D(basis*Basis(Vector3.BACK,-wing_angle),p)
		if i==0: leader = pose
		left.multimesh.set_instance_transform(i,pose)
		right.multimesh.set_instance_transform(i,Transform3D(basis*Basis(Vector3.BACK,wing_angle),p))
