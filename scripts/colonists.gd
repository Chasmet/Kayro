extends RefCounted

# Persistent homes with a limited pool of moving characters in the visible area.
# The same family stays near each stop when the player returns.
const WILDLIFE = [
	["Renard","Lapin","Chevreuil"],["Chevreuil","Lapin","Renard","Herisson","ecureuil","Sanglier","Blaireau"],
	["Blaireau","Herisson"],["Lapin","Lynx"],["Sanglier","Chevreuil"],["Lynx","Ourson"],
	["Renard","triceraptor"],["Chevreuil","Renard"],["Blaireau","Lapin"],["Lynx","Ourson"]]
const SIZES = {"Renard":.83,"Lapin":.48,"Chevreuil":1.55,"Herisson":.32,"ecureuil":.38,"triceraptor":2.35,"Blaireau":.65,"Sanglier":1.22,"Lynx":.89,"Ourson":1.06}
var actors=[]
var people=[]
var wild=[]
var timer=0.
# Each wanderer owns a different rhythm. Only nearby actors make frequent decisions.
const HUMAN_JOBS = ["survey","repair","watch","survey","rest","repair"]
const ANIMAL_JOBS = ["eat","look","eat","shake","sleep","tail_wag"]
const SHY = {"Chevreuil":4.8,"Lapin":4.1,"ecureuil":3.9,"Renard":3.3,"Herisson":1.8,"Ourson":2.5,"Lynx":2.4,"triceraptor":2.1}
var previous=Vector3(0,0,-9999)

func setup(g,v):
	# A visible greeting party at the entrance. Leave the arrival and quest markers clear.
	for hub in v.sites:
		var reach = .41 if hub.x!=0 else 1.0
		for i in range(4):
			var dx=[-3.1,3.8,-5.2,5.1][i]
			var dz=[5.7,1.8,-4.0,7.8][i]
			people.append(hub+Vector3(dx,0,dz*reach))
		wild.append(hub+Vector3(2.3,0,9.4*reach))
		wild.append(hub+Vector3(-3.3,0,3.5))
		wild.append(hub+Vector3(-5.4,0,7.9*reach))
	for stop in v.stops:
		for sign_x in [-1,1]:
			var p = v.point(sign_x*68,stop)
			people.append(p+Vector3(-2,0,0))
			people.append(p+Vector3(1,0,3))
			wild.append(p+Vector3(3,0,-2))
	for side in [-1,1]:
		for i in range(3,int(v.length/48)-1):
			var z=i*48.+side*5
			var x=v.path_x(z,side)
			var p=v.point(x+side*3.4,z)
			if p.y<-.3 or absf(z-v.span)<9: continue
			if i%2==0 or v.c==1: people.append(p)
			if i%3!=0 or v.c==1: wild.append(v.point(v.path_x(z+6,side)+side*3.8,z+6))
	people = road_safe_homes(v,people)
	wild = road_safe_homes(v,wild)
	var model = preload("res://scripts/pioneer.gd")
	var count=5 if v.eco else 8
	for index in range(count):
		var body=Node3D.new()
		v.root.add_child(body)
		var artist=model.new()
		artist.create(g,body,v.c,index)
		var citizen=spawn(body,index,true)
		citizen.artist=artist
		add_body(citizen,1.65)
	var animals=WILDLIFE[v.c]
	for i in range(maxi(animals.size(),3 if v.eco else 5)):
		var key=animals[i%animals.size()]
		var actor=Node3D.new()
		v.root.add_child(actor)
		var skin=load(g.MODELS[key]).instantiate()
		actor.add_child(skin)
		g.normalize_visual(skin,SIZES[key])
		# Imported animals can contain dozens of surfaces. Keep the high-detail
		# meshes close to the camera and animate these same instances on approach.
		for mesh in skin.find_children("*","MeshInstance3D",true,false):
			mesh.visibility_range_end=35 if v.eco else 50
			mesh.lod_bias=.38 if v.eco else .72
			if SIZES[key]<1.0: mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a=spawn(actor,i,false)
		a.radius=clampf(.42*SIZES[key],.22,.92)
		add_body(a,SIZES[key])
		a.anim=g.find_anim(skin)
		a.key=key
		a.base_y=skin.position.y
		v.movers.append(a)
		if v.c!=1:
			# A field around the colony animals keeps them separate from native fauna.
			var shell=SphereMesh.new()
			shell.radial_segments=14
			shell.rings=7
			var suit=g.mat(Color(.29,.83,.97,.095))
			suit.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			suit.rim_enabled=true
			suit.roughness=.24
			var cover=g.mesh(actor,shell,Vector3.UP*SIZES[key]*.53,suit)
			cover.scale=Vector3(1.05,.60,1.84)*SIZES[key]
			cover.visibility_range_end=35 if v.eco else 50
			cover.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	update(g,v,.016)

# Keep homes clear of the two trails, the central ford and quest junctions.
# Bodies remain solid, but the main routes do not become static barricades.
func road_spacing(v,p):
	return minf(absf(p.x),minf(v.distance_path(p.x,p.z),v.crossroads(p.x,p.z)))

func road_safe_homes(v,points):
	var result=[]
	for p in points:
		if road_spacing(v,p)>=2.8:
			result.append(p)
			continue
		var found=false
		for radius in [3.2,4.8,6.4]:
			for i in range(8):
				var t=p+Vector3(cos(i*TAU/8),0,sin(i*TAU/8))*radius
				if road_spacing(v,t)<2.8 or absf(t.x)>v.bounds_x-4: continue
				t.y=v.height(t.x,t.z)
				if t.y<-.3 or absf(t.y-p.y)>1.1: continue
				result.append(t)
				found=true
				break
			if found: break
	return result

func spawn(body,i,human):
	var a={"node":body,"id":i,"human":human,"anim":null,"artist":null,"home":Vector3.ZERO,"anchor":-1,"phase":i*2.8,"clock":0.0}
	a.radius=.38
	a.rng=RandomNumberGenerator.new()
	a.activity="watch"
	a.stay=0.
	a.decision=0.
	a.step=0
	a.target=Vector3.ZERO
	a.turn=Vector3.ZERO
	a.cooldown=0.
	a.partner=-1
	a.avoid=1 if i%2 else -1
	a.stride=0.
	body.hide()
	actors.append(a)
	return a

func add_body(a,height):
	var body=AnimatableBody3D.new()
	body.sync_to_physics=false
	body.collision_layer=0
	body.collision_mask=4|16
	var shape=CapsuleShape3D.new()
	shape.radius=minf(a.radius*.82,height*.38)
	shape.height=maxf(height*.84,shape.radius*2.)
	var c=CollisionShape3D.new()
	c.shape=shape
	c.position.y=shape.height*.5
	body.add_child(c)
	a.node.add_child(body)
	a.collider=body

func hide_all():
	for a in actors:
		if a.node.visible:
			a.node.hide()
			a.collider.collision_layer=0
			if a.anim: a.anim.active=false
	timer=0

func allocate(points,human,pos):
	var choices=[]
	for i in range(points.size()):
		if absf(points[i].z-pos.z)<79.0 and points[i].distance_squared_to(pos)<6241: choices.append(i)
	choices.sort_custom(func(i,j):return points[i].distance_squared_to(pos)<points[j].distance_squared_to(pos))
	var pool=[]
	for a in actors:
		if a.human!=human: continue
		if a.node.visible and choices.has(a.anchor) and choices.find(a.anchor)<(8 if human else 5):
			choices.erase(a.anchor)
		else:
			if a.anim: a.anim.active=false
			a.node.hide()
			a.collider.collision_layer=0
			pool.append(a)
	for i in range(mini(choices.size(),pool.size())):
		var a=pool[i]
		a.anchor=choices[i]
		a.home=points[choices[i]]
		a.rng.seed=12371+91*a.anchor+7*a.id
		a.node.position=a.home
		a.target=a.home
		a.step=a.anchor%6
		a.activity="watch" if human else "look"
		a.stay=.15+.32*(a.id%4)
		a.decision=0.
		a.cooldown=0.
		a.partner=-1
		a.turn=Vector3.ZERO
		a.node.rotation.y=a.phase
		a.node.show()
		a.collider.collision_layer=8
		if a.anim: a.anim.active=true

func activity(a,mode,duration,destination):
	a.activity=mode
	a.stay=duration
	a.target=destination
	a.turn=Vector3.ZERO
	a.partner=-1

func chat(a,b):
	var duration=a.rng.randf_range(3.2,5.7)
	for person in [a,b]:
		var neighbor=b if person==a else a
		activity(person,"talk",duration,person.node.position)
		person.partner=neighbor.id
		person.turn=neighbor.node.position-person.node.position
		person.cooldown=duration+5.

func think(a,g,pos,distance):
	var p=a.node.position
	var source=pos
	var noise=g.car_mode!="" or g.attack_timer>0
	var radius=SHY.get(a.get("key",""),3.) if not a.human else 1.12
	if noise: radius+=4.2
	elif not a.human:
		if g.sprinting: radius+=1.9
		elif g.crouching: radius*=.54
	var danger=distance<radius
	var closest=64.
	for m in g.mobs:
		if not is_instance_valid(m.body) or m.hp<=0: continue
		var d=p.distance_squared_to(m.body.position)
		if d<closest:
			closest=d
			source=m.body.position
			danger=true
			noise=true
	if danger:
		var away=p-source
		away.y=0
		if away.length_squared()<.01: away=Vector3.RIGHT*a.avoid
		var run=not a.human or noise
		activity(a,"flee" if run else "yield",1.3 if run else .6,p+away.normalized()*(5. if run else 1.2))
		return
	if a.activity=="flee" and a.stay>0: return
	if a.human and distance<3.45 and a.cooldown<=0:
		activity(a,"wave",2.4,p)
		if g.car_mode=="": g.voice.ambient("greet_%d" % (int(a.id)%3))
		a.turn=pos-p
		a.cooldown=11.
		return
	if a.activity=="talk":
		var friend=actors[a.partner]
		if not friend.node.visible or friend.activity!="talk" or friend.partner!=a.id:
			a.stay=0.
	if a.stay>0: return
	if p.distance_squared_to(a.home)>19.:
		activity(a,"return",7.,a.home)
		return
	if a.activity in ["walk","return","yield","flee"]:
		if a.human and a.cooldown<=0:
			for b in actors:
				if b.human and b!=a and b.node.visible and b.cooldown<=0 and b.activity in ["walk","watch","rest","survey"]:
					var space=p.distance_squared_to(b.node.position)
					if space>1. and space<8.4:
						chat(a,b)
						if distance<6.0 and g.car_mode=="": g.voice.ambient("chat")
						return
		var job=HUMAN_JOBS[a.step%6] if a.human else ANIMAL_JOBS[a.step%6]
		if a.activity=="flee": job="watch" if a.human else "look"
		a.step+=1
		activity(a,job,a.rng.randf_range(2.4,5.4) if job!="sleep" else 7.,p)
		return
	var angle=a.rng.randf_range(-PI,PI)
	var dest=a.home+Vector3(sin(angle),0,cos(angle))*a.rng.randf_range(1.7,4.1)
	# Friends come within speaking distance, then turn towards each other.
	if a.human and a.cooldown<=0:
		for b in actors:
			if not b.human or b==a or not b.node.visible or b.cooldown>0: continue
			if b.node.position.distance_squared_to(a.home)<24. and b.activity in ["watch","survey","rest"]:
				dest=b.node.position+(p-b.node.position).normalized()*1.7
				break
	activity(a,"walk",a.rng.randf_range(3.,6.),dest)

func advance(a,g,v,dt):
	var p=a.node.position
	var goal=a.target-p
	goal.y=0.
	if goal.length_squared()<.045:
		if a.activity in ["walk","return","yield"]: a.stay=0.
		return Vector3.ZERO
	var speed=1.08 if a.human else .65+a.radius
	if a.activity=="flee": speed=3.1 if a.human else 3.45+a.radius
	elif a.activity=="yield": speed=1.9
	var stride=goal.limit_length(speed*dt)
	var limit=9.6 if a.activity in ["flee","return"] else 5.5
	for angle in [0.,1.02*a.avoid,-1.02*a.avoid]:
		var step=stride.rotated(Vector3.UP,angle)
		var dest=p+step
		var hero=g.player.position
		var separation=Vector2(dest.x-hero.x,dest.z-hero.z).length_squared()
		var old_distance=Vector2(p.x-hero.x,p.z-hero.z).length_squared()
		if absf(hero.y-p.y)<1.7 and separation<pow(a.radius+(.9 if g.car_mode!="" else .32),2) and separation<old_distance: continue
		if dest.distance_squared_to(a.home)>limit*limit: continue
		var lane=road_spacing(v,dest)
		if lane<1.6+a.radius and lane<road_spacing(v,p): continue
		var blocked=false
		for hub in v.sites:
			if dest.distance_squared_to(hub)<2.9 and dest.distance_squared_to(hub)<p.distance_squared_to(hub):
				blocked=true
				break
		if blocked: continue
		for b in actors:
			if b==a or not b.node.visible: continue
			var gap=b.radius+a.radius+.1
			var delta=dest.distance_squared_to(b.node.position)
			if delta<gap*gap and delta<p.distance_squared_to(b.node.position):
				blocked=true
				break
		if blocked: continue
		dest.y=v.height(dest.x,dest.z)
		if dest.y<-.3 or absf(dest.y-p.y)>.15+step.length()*.68: continue
		# One short chest-height probe against actual village and trail geometry.
		if a.collider.test_move(a.collider.global_transform, dest-p): continue
		var eye=p+Vector3.UP*maxf(.32,a.radius*1.65)
		var query=PhysicsRayQueryParameters3D.create(eye,eye+step+step.normalized()*a.radius,1)
		if not g.world.get_world_3d().direct_space_state.intersect_ray(query).is_empty(): continue
		a.node.position=dest
		return step
	a.stay=0.
	return Vector3.ZERO

func update(g,v,dt):
	var pos=g.player.position
	timer-=dt
	if timer<=0 or pos.distance_squared_to(previous)>100:
		timer=.48
		previous=pos
		allocate(people,true,pos)
		allocate(wild,false,pos)
	for a in actors:
		var body=a.node
		if not body.visible: continue
		var distance=body.position.distance_to(pos)
		if distance>(35. if v.eco else 50.):
			if a.anim: a.anim.active=false
			if not a.human: continue
		a.clock+=dt
		if a.clock<(.17 if distance>33 else (.075 if v.eco else .048)): continue
		var elapsed=minf(a.clock,.2)
		a.clock=0.
		a.decision-=elapsed
		a.stay-=elapsed
		a.cooldown-=elapsed
		if a.decision<=0:
			a.decision=.15+.021*(a.id%4) if distance<15 else .46
			think(a,g,pos,distance)
		var step=advance(a,g,v,elapsed)
		var moving=step.length_squared()>.00001
		var look=step if moving else a.turn
		if a.activity=="wave": look=pos-body.position
		if look.length_squared()>.01:
			body.rotation.y=lerp_angle(body.rotation.y,atan2(look.x,look.z),minf(1,8*elapsed))
		var t=g.elapsed+a.phase
		if g.effects and moving and distance<24.:
			g.effects.travel("wild-%d" % body.get_instance_id(),body.position,"civil" if a.human else "paw",1.18 if a.human else .83,.22 if a.human else clampf(a.radius*.63,.12,.43))
		if a.human:
			a.stride+=Vector2(step.x,step.z).length()*(4.15 if a.activity=="flee" else 5.55)
			if a.artist: a.artist.pose(t,moving,a.activity,a.stride,elapsed)
		elif a.anim:
			a.anim.active=true
			a.anim.speed_scale=lerpf(a.anim.speed_scale,clampf(step.length()/maxf(elapsed,.001)/(3.5 if a.activity=="flee" else 1.3),.65,1.5) if moving else 1.,minf(1.,elapsed*6))
			var clip="run" if a.activity=="flee" else "walk"
			if not moving: clip=a.activity if a.activity in ANIMAL_JOBS else "look"
			if a.anim.current_animation!=clip or not a.anim.is_playing():
				g.play_first_clip(a.anim,[clip,"idle"])
		elif a.key=="ecureuil":
			var skin=body.get_child(0)
			skin.position.y=a.base_y+(.12*absf(sin(t*11)) if moving else 0.)
			skin.rotation.x=.16*sin(t*3.) if a.activity=="eat" else 0.

# A snapshot for the journal. Nothing here changes the behaviour timers.
func field_notes(pos):
	var verbs = {"watch":"monte la garde","walk":"se déplace","eat":"se nourrit","sleep":"dort","flee":"s’enfuit","look":"observe","shake":"se secoue","tail_wag":"remue la queue","talk":"discute","wave":"te salue","repair":"travaille","survey":"inspecte les environs","rest":"se repose","return":"rentre","yield":"s’écarte"}
	var names = {"Herisson":"Hérisson","ecureuil":"Écureuil","triceraptor":"Tricéraptor"}
	var seen=[]
	for a in actors:
		if not a.node.visible: continue
		var distance=pos.distance_to(a.node.position)
		if distance>30: continue
		var label="Habitant" if a.human else names.get(a.key,a.key)
		seen.append([distance,"%s  ·  %s  ·  %d m" % [label,verbs.get(a.activity,"observe"),roundi(distance)]])
	seen.sort_custom(func(a,b):return a[0]<b[0])
	var lines=PackedStringArray()
	for i in range(mini(6,seen.size())): lines.append(seen[i][1])
	return "\n".join(lines)
