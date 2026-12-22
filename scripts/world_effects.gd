extends RefCounted

# A capped set of ground-aligned meshes avoids extra collision bodies and decals
# that require Forward+. Recent marks live in the current adventure's save.
const KINDS = ["boot","civil","paw","tire","scrape"]
const LIMIT = 80
const ECO_LIMIT = 40
const PALETTE = [
	["5c2a15","d7864c"],["514130","ac986c"],["545052","b8b2a1"],
	["63391c","d4a967"],["493523","b49b65"],["6498b2","d9f4fa"],
	["2a2019","a9874b"],["575359","c9c4c0"],["485c69","a7c7db"],["566b86","dae7f1"]]
var g
var root
var pools = {}
var traces = {}
var patches = []
var destroyed = []
var data = {}
var emitters = {}
var props = []
var debris = []
var ripples
var ring_fx = []
var limit = LIMIT
var next_ring = 0
var save_timer = 0.
var saved_revision = 0
var last_grass = Vector3(99999,0,99999)
var plant_materials = []
var material
var hit_timer = 0.
var stamp_count = 0
var dirty = {}

func open(game):
	g=game
	root=Node3D.new()
	root.name="WorldInteractions"
	g.world.add_child(root)
	limit=ECO_LIMIT if g.economy else LIMIT
	var key=str(g.chapter)
	var old=g.rpg.environment.get(key,{})
	data=old if old is Dictionary else {}
	var stored=data.get("traces",{})
	if not stored is Dictionary: stored={}
	var broken=data.get("destroyed",[])
	destroyed=broken if broken is Array else []
	# Constrain storage and validate entries before making GPU instances.
	destroyed=destroyed.filter(func(id):return id is int and id>=0 and id<10).slice(0,10)
	var shades=ShaderMaterial.new()
	shades.shader=preload("res://scripts/world_marks.gdshader")
	material=shades
	for kind in KINDS:
		traces[kind]=[]
		var values=stored.get(kind,[])
		if values is Array:
			for i in range(maxi(0,values.size()-LIMIT),values.size()):
				var t=values[i]
				if t is Transform3D and t.is_finite() and t.origin.length()<5000:
					traces[kind].append(t)
		pools[kind]=create_pool(mark_mesh(kind),LIMIT)
		redraw(kind)
	var old_patches=data.get("patches",[])
	if old_patches is Array:
		for p in old_patches.slice(-8):
			if p is Vector3 and p.is_finite(): patches.append(p)
	data={"traces":traces,"patches":patches,"destroyed":destroyed}
	if g.valley: g.rpg.environment[key]=data
	ripples=create_pool(mark_mesh("ring"),12)
	ripples.multimesh.visible_instance_count=0
	if g.valley:
		for shape in g.valley.shapes.values():
			var m=shape.surface_get_material(0)
			if m is ShaderMaterial and m.shader.resource_path.ends_with("undergrowth.gdshader"):
				if not plant_materials.has(m): plant_materials.append(m)
		sync_grass()
		build_props()

func create_pool(shape,count):
	var inst=MultiMeshInstance3D.new()
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=shape
	mm.instance_count=count
	mm.visible_instance_count=0
	inst.multimesh=mm
	inst.custom_aabb=AABB(Vector3(-600,-120,-260),Vector3(1200,400,2700))
	inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(inst)
	return inst

func disc(st,x,z,rx,rz,a=0.):
	for i in range(10):
		for p in [Vector2.ZERO,Vector2(cos(i*TAU/10)*rx,sin(i*TAU/10)*rz),Vector2(cos((i+1)*TAU/10)*rx,sin((i+1)*TAU/10)*rz)]:
			var q=p.rotated(a)+Vector2(x,z)
			st.add_vertex(Vector3(q.x,0,q.y))

func bar(st,x,z,w,l,angle=0.):
	for p in [Vector2(-w,-l),Vector2(w,-l),Vector2(w,l),Vector2(-w,-l),Vector2(w,l),Vector2(-w,l)]:
		var q=p.rotated(angle)+Vector2(x,z)
		st.add_vertex(Vector3(q.x,0,q.y))

func mark_mesh(kind):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match kind:
		"boot","civil":
			for i in range(4): bar(st,0.,-.31+i*.115,.33-i*.017,.041,(-1 if i%2 else 1)*.09)
			bar(st,0.,.31,.27,.11)
		"paw":
			disc(st,0.,.13,.24,.22)
			for i in range(4): disc(st,(i-1.5)*.19,-.17-.068*sin(i*PI/3),.084,.13)
		"tire":
			for i in range(4):
				bar(st,-.20,(i-1.5)*.23,.20,.083,.32)
				bar(st,.20,(i-1.5)*.23,.20,.083,-.32)
		"scrape":
			for i in range(4): bar(st,-.21+i*.13,0.,.043,.41-i*.065,-.25+i*.12)
		"ring":
			for i in range(32):
				var u=Vector3(cos(i*TAU/32),0,sin(i*TAU/32))
				var v=Vector3(cos((i+1)*TAU/32),0,sin((i+1)*TAU/32))
				for p in [u*.88,u,v,v,u*.88,v*.88]: st.add_vertex(p)
	st.generate_normals()
	st.set_material(material)
	return st.commit()

func paint(kind):
	var snow=g.chapter in [5,8,9]
	var col=Color(PALETTE[g.chapter][0])
	if kind=="scrape": col=Color(PALETTE[g.chapter][1])
	elif kind=="tire": col=Color("302e2e") if not snow else Color("47647c")
	col.a=.70 if kind=="scrape" else (.66 if snow else .62)
	return col

func redraw(kind):
	var mm=pools[kind].multimesh
	var list=traces[kind]
	var count=mini(limit,list.size())
	mm.visible_instance_count=count
	var color=paint(kind)
	for i in range(count):
		mm.set_instance_transform(i,list[list.size()-count+i])
		mm.set_instance_color(i,color)

func stamp(kind,p,n,direction,width,length):
	if not traces.has(kind) or not p.is_finite() or not n.is_finite(): return
	var axis=n.normalized()
	if axis.length_squared()<.9: return
	var forward=direction-axis*direction.dot(axis)
	if forward.length_squared()<.01: forward=Vector3.FORWARD-axis*Vector3.FORWARD.dot(axis)
	if forward.length_squared()<.01: forward=Vector3.RIGHT-axis*Vector3.RIGHT.dot(axis)
	forward=forward.normalized()
	var basis=Basis(forward.cross(axis).normalized()*width,axis, -forward*length)
	var t=Transform3D(basis,p+axis*.018)
	var list=traces[kind]
	list.append(t)
	while list.size()>LIMIT: list.pop_front()
	stamp_count+=1
	dirty[kind]=true

func ground(p):
	var ray=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.48,p-Vector3.UP*.62,1)
	var hit=g.world.get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or hit.normal.y<.69: return {}
	return hit

func mark_ground(kind,p,direction,width,length):
	var hit=ground(p)
	if hit.is_empty(): return false
	stamp(kind,hit.position,hit.normal,direction,width,length)
	return true

func travel(id,p,kind="boot",stride=.82,width=.27):
	if not p.is_finite(): return
	if not emitters.has(id):
		emitters[id]={"previous":p,"left":false}
		return
	var item=emitters[id]
	var d=p-item.previous
	d.y=0
	var distance=d.length()
	if absf(p.y-item.previous.y)>1.3 or distance>stride*4.5:
		item.previous=p
		return
	if distance<stride: return
	var dir=d.normalized()
	var lateral=dir.cross(Vector3.UP)
	if kind=="tire":
		for side in [-1,1]:
			mark_ground(kind,p+lateral*side*width*.43-dir*stride*.5,dir,.25,stride*1.08)
	else:
		item.left=not item.left
		var point=p+lateral*width*(.43 if item.left else -.43)
		mark_ground(kind,point,dir,width, width*1.7)
	item.previous=p
	if id=="hero": disturb(p)

func reset_emitter(id):
	emitters.erase(id)

func impact(p,n,direction):
	if hit_timer>0: return
	hit_timer=.20
	stamp("scrape",p,n,direction,.54,.67)

func disturb(p):
	if g.valley and g.chapter in [0,1,3,4] and p.distance_squared_to(last_grass)>1.5:
		last_grass=p
		patches.append(p)
		while patches.size()>8: patches.pop_front()
		sync_grass()
	if not g.valley or not g.valley.flooded: return
	var v=g.valley
	if g.chapter in [5,6]: return
	if absf(p.y+.69)>.46: return
	if not v.ocean and (absf(p.z-v.span)>61 or absf(p.x)>8): return
	water_ring(Vector3(p.x,-.67,p.z))

func sync_grass():
	var arr=PackedVector4Array()
	for i in range(8):
		var p=patches[i] if i<patches.size() else Vector3(99999,0,99999)
		arr.append(Vector4(p.x,p.y,p.z,1.18))
	for m in plant_materials: m.set_shader_parameter("bent_zones",arr)

func water_ring(p):
	var pair={"pos":p,"age":0.0}
	if ring_fx.size()<12: ring_fx.append(pair)
	else:
		ring_fx[next_ring]=pair
		next_ring=(next_ring+1)%12

func checkpoint_save():
	if stamp_count==saved_revision or not g.slots.current: return
	if g.rpg.save_profile(): saved_revision=stamp_count

func tick(dt):
	save_timer+=dt
	if save_timer>=20.:
		save_timer=0.
		checkpoint_save()
	for kind in dirty: redraw(kind)
	dirty.clear()
	hit_timer=maxf(0,hit_timer-dt)
	for i in range(ring_fx.size()-1,-1,-1):
		ring_fx[i].age+=dt
		if ring_fx[i].age>=1.35: ring_fx.remove_at(i)
	var mm=ripples.multimesh
	mm.visible_instance_count=ring_fx.size()
	for i in range(ring_fx.size()):
		var fx=ring_fx[i]
		var s=.18+fx.age*1.4
		mm.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(s,1,s)),fx.pos))
		mm.set_instance_color(i,Color(.66,.84,.91,.42*(1.-fx.age/1.35)))
	for i in range(debris.size()-1,-1,-1):
		var part=debris[i]
		part.ttl-=dt
		if part.ttl<=0 or not is_instance_valid(part.node):
			if is_instance_valid(part.node): part.node.queue_free()
			debris.remove_at(i)

func build_props():
	# Optional supplies, set aside from the five quest hubs and all mission objects.
	var v=g.valley
	for i in [0,4]:
		var hub=v.site(i)
		for side in [-1,1]:
			var p=v.point(hub.x+side*(6.8 if i in [0,4] else 4.8),hub.z+12.6)
			if p.y<-.3 or destroyed.has(i*2+int(side>0)): continue
			var crate=g.box(root,p+Vector3.UP*.42,Vector3(.88,.84,.88),Color("8f7751"),true)
			crate.get_child(0).material_override=v.wall
			for dx in [-.35,.35]:
				g.box(crate,Vector3(dx,.01,0),Vector3(.09,.86,.92),Color("514838"))
			g.box(crate,Vector3(0,.01,0),Vector3(.93,.09,.93),Color("b19a69"))
			props.append({"id":i*2+int(side>0),"node":crate,"hp":2,"position":p})

func strike_props(p,dir,reach):
	for i in range(props.size()-1,-1,-1):
		var box=props[i]
		if not is_instance_valid(box.node): continue
		var delta=box.node.position-p
		var flat=Vector3(delta.x,0,delta.z)
		if absf(delta.y)>1.8 or flat.length()>reach or (flat.length()>.3 and dir.dot(flat.normalized())<.2): continue
		var q=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.74,box.node.position,1)
		var hit=g.world.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty() and hit.collider!=box.node: continue
		damage_prop(i,dir)

func damage_prop(i,dir):
	var crate=props[i]
	crate.hp-=1
	if crate.hp>0: return
	destroyed.append(crate.id)
	stamp_count+=1
	var p=crate.position
	crate.node.collision_layer=0
	crate.node.queue_free()
	props.remove_at(i)
	for j in range(5 if not g.economy else 3):
		if debris.size()>=24:
			var old=debris.pop_front()
			old.node.queue_free()
		var fragment=RigidBody3D.new()
		fragment.collision_layer=32
		fragment.collision_mask=1
		fragment.mass=.35
		var shape=BoxShape3D.new()
		shape.size=Vector3(.18,.15,.36)
		var collision=CollisionShape3D.new()
		collision.shape=shape
		fragment.add_child(collision)
		root.add_child(fragment)
		fragment.position=p+Vector3(.16*sin(j*2.39),.52+.09*j,.16*cos(j*2.39))
		var mesh=BoxMesh.new()
		mesh.size=shape.size
		g.mesh(fragment,mesh,Vector3.ZERO,g.valley.wall)
		fragment.linear_velocity=dir*1.3+Vector3(sin(j*2.39)*2.,2.+.24*j,cos(j*2.39)*2.)
		fragment.angular_velocity=Vector3(j+1.,2.,1.4)
		debris.append({"node":fragment,"ttl":8.})
	impact(p,Vector3.UP,dir)
