extends SceneTree
func _initialize():
	call_deferred("run_test")
func run_test():
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	for c in [1,7]:
		g.start_chapter(c)
		g.player.position = Vector3(0,.5,-4.7)
		for f in range(32): await physics_frame
		assert(g.player.is_on_floor())
		g.on_foot_action("power")
		assert(not g.traversal.is_empty())
		for f in range(75): await physics_frame
		assert(g.player.position.distance_to(g.platforms[1]+Vector3(0,0,3.8)) < .2)
		assert(g.player.is_on_floor())
		print("CROSS_OK ",c)
	g.start_chapter(9)
	g.set_physics_process(false)
	g.wave=3
	g.player.position = Vector3(0,0,-122)
	g.update_encounters(.016)
	var m = g.mobs[0]
	m.hp=0
	g.update_encounters(.016)
	assert(m.hp==int(m.max_hp/3.0)+1 and not g.boss_defeated)
	for gem in g.realm.pickups:
		assert(gem.position.z < -120)
		g.player.position = gem.position-Vector3.UP
		g.realm.tick(g,.016)
	assert(g.realm.collected==3)
	m.hp=0
	g.update_encounters(.016)
	assert(g.boss_defeated)
	print("VARKHAN_SHIELD_OK")
	g.clear_game()
	await process_frame
	quit()
