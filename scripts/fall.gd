extends RefCounted

# Spawn physical bones only for a nearby defeated biped. No corpse blocks a path.
static func release(g,m):
	var body: CharacterBody3D = m.body
	body.collision_mask = 0
	m.warning.hide()
	var rigs = m.visual.find_children("*","Skeleton3D",true,false)
	if g.economy or rigs.is_empty() or body.position.distance_squared_to(g.player.position)>196 or g.get_tree().get_nodes_in_group("falling").size()>=3:
		body.queue_free()
		return
	var rig: Skeleton3D = rigs[0]
	var links := []
	var pelvis := -1
	for i in range(rig.get_bone_count()):
		var bone = rig.get_bone_name(i).to_lower().replace("_","").replace(".","")
		if bone.ends_with("hips") or bone.ends_with("pelvis"): pelvis = i
		for part in ["hips","pelvis","spine","chest","head","arm","forearm","upleg","leg","thigh","calf","upperarm","lowerarm"]:
			if bone.ends_with(part) or bone.ends_with(part+"l") or bone.ends_with(part+"r"):
				links.append(i)
				break
	if pelvis<0 or links.size()<5 or links.size()>20:
		var fade = body.create_tween()
		fade.tween_property(m.visual,"rotation:x",-1.32,.29).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fade.tween_interval(.36)
		fade.tween_callback(body.queue_free)
		return
	body.add_to_group("falling")
	if m.anim: m.anim.pause()
	var sim = PhysicalBoneSimulator3D.new()
	rig.add_child(sim)
	var scale_factor = maxf(.001,rig.global_basis.get_scale().abs().y)
	for index in links:
		var bone = PhysicalBone3D.new()
		bone.collision_layer = 0
		bone.collision_mask = 1 | 16
		bone.mass = 4 if index==pelvis else 1
		bone.joint_type = PhysicalBone3D.JOINT_TYPE_NONE if index==pelvis else PhysicalBone3D.JOINT_TYPE_CONE
		var shape = CollisionShape3D.new()
		var sphere = SphereShape3D.new()
		sphere.radius = (.16 if index==pelvis else .095)/scale_factor
		shape.shape = sphere
		bone.add_child(shape)
		sim.add_child(bone)
		bone.bone_name = rig.get_bone_name(index)
		var children = rig.get_bone_children(index)
		if not children.is_empty():
			var offset = rig.get_bone_rest(children[0]).origin*.44
			bone.body_offset = Transform3D(Basis.IDENTITY,offset)
	sim.physical_bones_start_simulation()
	for bone in sim.get_children():
		bone.apply_central_impulse((g.facing*1.65+Vector3.UP*.43)*bone.mass)
	var timer = body.create_tween()
	timer.tween_interval(1.45)
	timer.tween_callback(body.queue_free)
