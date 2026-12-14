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
	game.set_physics_process(false)
	var capsule = game.player_collision.shape as CapsuleShape3D
	assert(is_equal_approx(capsule.height,1.8))
	game.player.position = Vector3(0,0.04,3)
	game.player.velocity = Vector3.ZERO
	await physics_frame
	await physics_frame
	game.on_foot_action("crouch_on")
	assert(game.crouching and game.controls.crouch_on)
	assert(is_equal_approx(capsule.height,1.02))
	assert(is_equal_approx(game.player_collision.position.y,capsule.height/2.0))
	game.player.position = Vector3(3.8,0.04,0.55)
	await physics_frame
	for i in range(40):
		game.player.velocity = Vector3(0,-0.5,-4)
		game.player.move_and_slide()
		await physics_frame
	assert(game.player.position.z < -1.0, "Crouched player must enter the passage")
	assert(not game.can_stand(), "Roof must block standing")
	game.on_foot_action("crouch_off")
	assert(game.crouching and game.controls.crouch_on)
	game.on_foot_action("sprint_on")
	assert(not game.sprinting and not game.controls.sprint_on)
	game.on_foot_action("jump")
	assert(not game.jump_pressed)
	game.on_foot_action("dodge_left")
	assert(not game.dodge_pressed)
	game.on_foot_action("punch_left")
	assert(game.attack_queue.is_empty())
	game.player.position = Vector3(0,0.04,3)
	await physics_frame
	await physics_frame
	assert(game.can_stand(), "Open floor must allow standing")
	game.on_foot_action("sprint_on")
	assert(game.sprinting and not game.crouching)
	assert(game.controls.sprint_on and not game.controls.crouch_on)
	assert(is_equal_approx(capsule.height,1.8))
	assert(is_equal_approx(game.player_collision.position.y,0.9))
	print("KAYRO_CROUCH_PASSAGE_OK")
	game.clear_game()
	await process_frame
	quit(0)
