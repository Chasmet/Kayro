extends SceneTree

func _initialize():
	call_deferred("run_test")

func run_test():
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.start_chapter(0)
	game.set_physics_process(false)
	await physics_frame
	await physics_frame
	assert(game.arena_gates.size() == 3)
	for n in range(1,4):
		var z: float = [-30.0,-60.0,-94.0][n-1]
		var count: int = [4,6,8][n-1]
		var barrier: Node3D = game.arena_gates[n]
		game.player.position = Vector3(0,0.1,z)
		game.update_encounters(0.01)
		assert(game.wave == n and game.mobs.size() == count)
		assert(game.hud.text.contains("ENNEMIS %d" % count))
		# The gate actually blocks the player, not just a visual mesh.
		game.player.position = Vector3(0,0.1,barrier.position.z+1.5)
		await physics_frame
		var hit: KinematicCollision3D = game.player.move_and_collide(Vector3(0,0,-2.5),true)
		assert(hit != null and hit.get_collider() == barrier)
		for i in range(count-1):
			game.mobs[i].hp = 0
		game.update_encounters(0.01)
		assert(game.mobs.size() == 1 and game.arena_gates.has(n))
		game.mobs[0].hp = 0
		game.update_encounters(0.01)
		assert(game.mobs.is_empty() and not game.arena_gates.has(n))
		await process_frame
		await physics_frame
		assert(not is_instance_valid(barrier))
		assert(game.player.move_and_collide(Vector3(0,0,-2.5),true) == null)
		print("KAYRO_ARENA_CLEAR ",n)
	game.player.position = Vector3(0,0.1,-127)
	game.update_encounters(0.01)
	assert(game.wave == 4 and game.mobs.size() == 1 and game.mobs[0].boss)
	assert(game.hud.text.contains("BOSS 180/180") and game.mobs[0].level==100)
	game.mobs[0].hp = 90
	game.update_encounters(0.01)
	assert(game.hud.text.contains("BOSS 90/180"))
	game.mobs[0].hp = 0
	game.update_encounters(0.01)
	assert(game.boss_defeated and game.shards == 1)
	game.start_chapter(1)
	assert(game.arena_gates.size() == 3 and game.wave == 0)
	print("KAYRO_ARENA_PROGRESSION_OK")
	game.clear_game()
	await process_frame
	quit(0)
