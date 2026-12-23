extends RefCounted

const FILES = ["colosse_de_fer","thornyx","neonix","fenryx","leviathor","malakar","zarkhos","vorthex","ignaroth","varkhan"]
const HEIGHT = [3.8,3.0,3.6,2.7,2.2,3.9,3.7,3.8,4.0,4.2]
const MOVES = [
	["poing","onde","croix"], ["griffes","racines","onde"], ["rayon","croix","éclair"],
	["charge","griffes","charge"], ["charge","pression","vague"], ["gel","onde","croix"],
	["onde","lave","rayon"], ["faille","croix","onde"], ["souffle","charge","lave"],
	["lame","faille","croix"]]
var phase = 0
var move = ""
var marks = []
var duration = 0.0
var materials = []
var model
var pivot
var turn = 0
var origin
var target
var c
var charge_goal = Vector3.ZERO
var charge_remaining = 0.0


func build(g,body):
	c = g.chapter
	pivot = Node3D.new()
	body.add_child(pivot)
	var path = "res://assets/characters/bosses/boss_%02d_%s.glb" % [c+1,FILES[c]]
	model = load(path).instantiate()
	pivot.add_child(model)
	var bounds = g.model_bounds(pivot,pivot)
	var factor = minf(HEIGHT[c]/bounds.size.y,7.2/bounds.size.z)
	model.scale *= factor
	model.position -= Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)*factor
	if c == 4: model.position.z -= 2.15
	origin = model.position
	for part in model.find_children("*","MeshInstance3D",true,false):
		for n in range(part.mesh.get_surface_count()):
			var mat = part.get_active_material(n)
			if c in [4,8]:
				var skin = ShaderMaterial.new()
				skin.shader = preload("res://scripts/beast.gdshader")
				skin.set_shader_parameter("aquatic",c == 4)
				if c == 8: skin.set_shader_parameter("skin_map",mat.albedo_texture)
				part.set_surface_override_material(n,skin)
				materials.append(skin)
			elif mat is StandardMaterial3D:
				var lit = mat.duplicate()
				lit.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
				lit.roughness = .56
				lit.metallic = .16
				part.set_surface_override_material(n,lit)
	return pivot

func tick(g,m,dt):
	if charge_remaining > 0.0:
		var step: Vector3 = (charge_goal-m.body.position)*minf(1.0,dt/charge_remaining)
		var collision = m.body.move_and_collide(step)
		charge_remaining = maxf(0.0,charge_remaining-dt)
		if collision:
			charge_remaining = 0.0
	if m.windup<=0: phase = 0 if float(m.hp)/m.max_hp > 2.0/3 else (1 if float(m.hp)/m.max_hp > 1.0/3 else 2)
	var surge = clampf(1.0-m.windup/maxf(.01,duration),0,1) if m.windup>0 else 0.0
	if c in [4,8]:
		model.position = origin+Vector3(0,.27+.21*sin(g.elapsed*2.7),surge*surge*.66)
		model.rotation.x = .064*sin(g.elapsed*2.5)-.16*surge
		for mat in materials: mat.set_shader_parameter("surge",surge)
	for mark in marks:
		mark.material_override.emission_energy_multiplier = .55+surge*2.1

func range_for_move():
	var next = MOVES[c][phase]
	if next in ["poing","griffes","lame"]: return 2.4
	if next in ["pression","onde","vague"]: return 4.1
	return 7.8

func telegraph(g,m):
	move = MOVES[c][phase]
	duration = [.72,.88,.68][phase]
	turn += 1
	target = m.body.position
	var clip = "attack_energy"
	match move:
		"poing","lame","griffes":
			clip = "claw" if move == "griffes" else ("punch_left" if turn%2 else "punch_right")
		"pression","onde","vague":
			disc(g,m.body,target,4.1)
		"racines","gel","éclair","faille","lave":
			target = g.player.position
			target.y = m.body.position.y
			disc(g,m.body,target,2.05)
			if move in ["lave","faille","racines"]:
				for side in [-1,1]: disc(g,m.body,target+Vector3(side*4,0,0),1.45)
		_:
			if move == "charge": clip = "charge"
			var dir = m.strike_direction
			lane(g,m.body,dir,1.9 if move == "souffle" else 1.15)
			if move == "croix":
				for i in [1,2,3]: lane(g,m.body,dir.rotated(Vector3.UP,i*PI/2),1.15)
	# Alternate a clearly marked pair of crossing lanes with the standard pattern.
	if phase==2 and turn%2==0 and move!="croix":
		var side = m.strike_direction.cross(Vector3.UP)
		lane(g,m.body,side,.78)
		lane(g,m.body,-side,.78)
		duration += .21
	m.warning.text = move.to_upper()
	g.score.play(1,phase*4,-9)
	if m.anim:
		if not m.anim.has_animation(clip): clip = "attack_melee"
		m.anim.stop()
		m.anim.play(clip,.07,m.anim.get_animation(clip).length/(duration*1.38))
	return duration

func mark_shape(g,body,shape,pos):
	var mat = g.mat(Color("#ff593b"),true)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color.a = .42
	var marker = g.mesh(body,shape,pos,mat)
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marks.append(marker)
	return marker

func disc(g,body,pos,r):
	var shape = CylinderMesh.new()
	shape.top_radius = r
	shape.bottom_radius = r
	shape.height = .04
	mark_shape(g,body,shape,pos-body.position+Vector3.UP*.06)

func lane(g,body,dir,width):
	var shape = BoxMesh.new()
	shape.size = Vector3(width*2,.04,8)
	var marker = mark_shape(g,body,shape,dir*4+Vector3.UP*.06)
	marker.rotation.y = atan2(dir.x,dir.z)

func clear():
	charge_remaining = 0.0
	for marker in marks: marker.queue_free()
	marks.clear()

func impact(g,m,melee):
	var hit = melee if marks.is_empty() else false
	for marker in marks:
		var v = marker.to_local(g.player.global_position)
		if marker.mesh is CylinderMesh:
			hit = hit or (Vector2(v.x,v.z).length() <= marker.mesh.top_radius and absf(v.y) < .96)
		else:
			hit = hit or (absf(v.x) <= marker.mesh.size.x*.5 and absf(v.z) <= 4.0 and absf(v.y)<1.45)
	clear()
	g.score.play(4,-6,-6)
	if move == "charge":
		var dest = m.body.position + m.strike_direction*4.6
		dest.x = clampf(dest.x,m.bounds.position.x,m.bounds.end.x)
		dest.z = clampf(dest.z,m.bounds.position.y,m.bounds.end.y)
		charge_goal = dest
		charge_remaining = .21
	return hit

func defeat(g,m):
	clear()
	if m.anim and m.anim.has_animation("defeat"): m.anim.play("defeat",.1)
	var tween = m.body.create_tween()
	tween.tween_interval(.65)
	tween.tween_property(pivot,"scale",Vector3.ONE*.01,.57)
	tween.tween_callback(m.body.queue_free)
	g.score.play(5,12,-7)
