extends SceneTree

func _initialize():
	call_deferred("run_test")

func run_test():
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.start_chapter(0)
	await physics_frame
	await physics_frame
	assert(game.traversal_points.size() == 2)
	for clip in ["climb_tree","vine_swing"]:
		assert(game.anim.has_animation(clip))
		assert(game.anim.get_animation(clip).get_track_count() > 0)
	game.player.position = Vector3(-4.8,0.04,1.75)
	game.player.velocity = Vector3.ZERO
	for i in range(10):
		await physics_frame
	assert(game.player.is_on_floor())
	assert(not game.try_start_traversal(Vector2(1,0)))
	game.move_touch = Vector2(0,-1)
	await physics_frame
	await physics_frame
	assert(game.last_traversal == "climb_tree")
	assert(not game.traversal.is_empty())
	game.on_foot_action("punch_left")
	assert(game.attack_queue.is_empty())
	game.move_touch = Vector2.ZERO
	for i in range(115):
		await physics_frame
	assert(game.traversal.is_empty())
	assert(game.player.position.y > 2.35 and game.player.position.y < 2.8)
	assert(absf(game.player.position.z+0.85) < 0.35)
	print("KAYRO_TREE_OK ",game.player.position)
	game.traversal_cooldown = 0.0
	game.player.position = Vector3(-2.7,0.04,-5.3)
	game.player.velocity = Vector3.ZERO
	for i in range(10):
		await physics_frame
	assert(game.player.is_on_floor())
	game.move_touch = Vector2(0,-1)
	await physics_frame
	await physics_frame
	assert(game.last_traversal == "vine_swing")
	assert(not game.traversal.is_empty())
	game.move_touch = Vector2.ZERO
	for i in range(35):
		await physics_frame
	assert(game.player.position.y > 1.0)
	for i in range(55):
		await physics_frame
	assert(game.traversal.is_empty())
	assert(game.player.position.z < -9.5)
	assert(game.player.is_on_floor())
	print("KAYRO_VINE_OK ",game.player.position)
	game.start_chapter(1)
	assert(game.traversal_points.is_empty() and game.traversal.is_empty())
	print("KAYRO_TRAVERSAL_OK")
	game.clear_game()
	await process_frame
	quit(0)
