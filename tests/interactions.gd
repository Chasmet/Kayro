extends SceneTree

func _initialize():
	call_deferred("test")

func test():
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.rpg.profile_path="user://interactions-test.cfg"
	g.expedition(1)
	g.set_physics_process(false)
	await physics_frame
	var fx=g.effects
	var pos=g.player.position
	assert(fx.props.size()>=2)
	var baseline=fx.traces.boot.size()
	fx.travel("hero",pos)
	for i in range(1,7):
		fx.travel("hero",pos-Vector3.BACK*float(i)*.83)
	assert(fx.traces.boot.size()>baseline)
	assert(fx.patches.size()>0)
	fx.reset_emitter("hero")
	var before=fx.traces.boot.size()
	fx.travel("hero",pos)
	fx.travel("hero",pos+Vector3.BACK*30.)
	assert(fx.traces.boot.size()==before)
	for i in range(100):
		fx.stamp("paw",pos,Vector3.UP,Vector3.FORWARD,.16,.24)
	assert(fx.traces.paw.size()==fx.LIMIT)
	fx.tick(.05)
	assert(fx.pools.paw.multimesh.visible_instance_count==fx.limit)
	var crate=fx.props[0]
	var crate_id=crate.id
	var src = crate.node.position-Vector3.RIGHT*1.35-Vector3.UP*.42
	fx.strike_props(src,Vector3.RIGHT,2.4)
	assert(not fx.destroyed.has(crate_id))
	fx.strike_props(src,Vector3.RIGHT,2.4)
	assert(fx.destroyed.has(crate_id) and fx.debris.size()>0)
	assert(crate.node.collision_layer==0)
	assert(g.rpg.save_profile())
	var p=g.RPG.new()
	p.profile_path=g.rpg.profile_path
	p.load_profile()
	assert(p.environment["1"].destroyed.has(crate_id))
	assert(p.environment["1"].traces.paw.size()==fx.LIMIT)
	var old_boot=fx.traces.boot.duplicate()
	g.clear_game()
	await process_frame
	g.rpg=p
	g.expedition(1)
	await physics_frame
	assert(g.effects.destroyed.has(crate_id))
	assert(g.effects.traces.boot.size()==old_boot.size())
	# ConfigFile decimal precision differs between Godot 4.3 and 4.8.
	# Verify sub-millimetre positions and orientation rather than bitwise float equality.
	for i in range(old_boot.size()):
		var actual: Transform3D = g.effects.traces.boot[i]
		var expected: Transform3D = old_boot[i]
		assert(actual.origin.distance_to(expected.origin)<.001)
		for axis in range(3): assert(actual.basis[axis].distance_to(expected.basis[axis])<.0001)
	for item in g.effects.props: assert(item.id!=crate_id)
	var again=g.effects
	again.water_ring(Vector3(0,-.67,g.valley.span))
	again.tick(.2)
	assert(again.ripples.multimesh.visible_instance_count==1)
	again.tick(1.4)
	assert(again.ripples.multimesh.visible_instance_count==0)
	assert(g.slots.current==0)
	assert(g.slots.start(g,2))
	assert(g.rpg.environment.is_empty())
	assert(g.slots.start(g,3))
	assert(g.rpg.environment.is_empty())
	print("KAYRO_INTERACTIONS_OK")
	g.clear_game()
	await process_frame
	quit()
