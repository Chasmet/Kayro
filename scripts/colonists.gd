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
			var p=v.point(x+side*2.,z)
			if p.y<-.3 or absf(z-v.span)<9: continue
			if i%2==0 or v.c==1: people.append(p)
			if i%3!=0 or v.c==1: wild.append(v.point(x-side*1.35,z+6))
	var model = preload("res://scripts/pioneer.gd")
	var count=5 if v.eco else 8
	for index in range(count):
		var body=Node3D.new()
		v.root.add_child(body)
		var artist=model.new()
		artist.create(g,body,v.c,index)
		var citizen=spawn(body,index,true)
		citizen.artist=artist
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

func spawn(body,i,human):
	var a={"node":body,"id":i,"human":human,"anim":null,"artist":null,"home":Vector3.ZERO,"anchor":-1,"phase":i*2.8,"clock":0.0}
	body.hide()
	actors.append(a)
	return a

func hide_all():
	for a in actors:
		if a.node.visible:
			a.node.hide()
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
		if a.node.visible and choices.has(a.anchor) and choices.find(a.anchor)<10:
			choices.erase(a.anchor)
		else:
			if a.anim: a.anim.active=false
			a.node.hide()
			pool.append(a)
	for i in range(mini(choices.size(),pool.size())):
		var a=pool[i]
		a.anchor=choices[i]
		a.home=points[choices[i]]
		a.node.position=a.home
		a.node.rotation.y=a.phase
		a.node.show()
		if a.anim: a.anim.active=true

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
		if distance>50 and a.anim: a.anim.active=false
		a.clock+=dt
		if a.clock<(.17 if distance>33 else .055): continue
		var elapsed=minf(a.clock,.2)
		a.clock=0.
		var t=g.elapsed+a.phase
		var axis=body.position-pos
		axis.y=0
		var flee=not a.human and distance<3.1
		var rest=sin(t*.72)>.39
		var greet=a.human and distance<3.2
		var target=a.home+Vector3(1.5*sin(t*.58),0,2.4*cos(t*.46))
		if flee: target=body.position+axis.normalized()*1.8
		elif rest or greet: target=body.position
		var delta=target-body.position
		delta.y=0
		var moving=delta.length()>.12
		if moving:
			var step=delta.limit_length(elapsed*(3.25 if flee else 1.08))
			var test=body.position+step
			var y=v.height(test.x,test.z)
			if test.distance_to(a.home)<5.4 and y>-.3 and absf(y-body.position.y)<.8:
				body.position=Vector3(test.x,y,test.z)
				body.rotation.y=lerp_angle(body.rotation.y,atan2(step.x,step.z),minf(1,6*elapsed))
			else: moving=false
		elif greet and axis.length()>.2:
			body.rotation.y=lerp_angle(body.rotation.y,atan2(-axis.x,-axis.z),minf(1,6*elapsed))
		if a.human:
			if a.artist: a.artist.pose(t,moving)
		elif distance<=50:
			if a.anim:
				a.anim.active=true
				g.play_first_clip(a.anim,["run","walk"] if flee else (["walk","trot","idle"] if moving else ["eat","look","idle"]))
			elif a.key=="ecureuil":
				body.get_child(0).position.y=a.base_y+(.12*absf(sin(t*11)) if moving else 0)
