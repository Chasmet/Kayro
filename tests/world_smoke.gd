extends SceneTree

func _initialize():
	call_deferred("run_test")

func run_test():
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	for i in range(10):
		game.start_chapter(i)
		for frame in range(5):
			await physics_frame
		if not game.active or game.platforms.size() != 9 or game.arena_gates.size() != 3 or not is_instance_valid(game.player):
			push_error("Chapter failed to initialize: %d" % (i+1))
			quit(1)
			return
		game.spawn_wave(1,-30,4)
		await physics_frame
		if game.mobs.size() != 4:
			push_error("Wave failed: %d" % (i+1))
			quit(1)
			return
		print("KAYRO_SMOKE_OK chapter=%d" % (i+1))
	game.clear_game()
	await process_frame
	quit(0)
