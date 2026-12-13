extends SceneTree
func _initialize():
	call_deferred("run_test")
func run_test():
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.start_chapter(0)
	await process_frame
	await physics_frame
	var control = game.controls
	var center = control.stick_center()
	assert(control.handle_press(1,center))
	control.update_stick(center+Vector2(0,-82))
	assert(game.move_touch.y < -0.9)
	var start = game.player.position
	for i in range(12):
		await physics_frame
	assert(game.player.position.z < start.z-0.3)
	assert(control.handle_press(2,control.action_center("jump")))
	assert(game.jump_pressed)
	assert(game.move_touch.y < -0.9)
	await physics_frame
	await physics_frame
	assert(game.player.velocity.y > 0)
	assert(control.handle_release(1))
	assert(game.move_touch == Vector2.ZERO)
	assert(control.handle_release(2))
	assert(control.handle_press(3,control.action_center("attack")))
	assert(game.attack_pressed)
	assert(control.handle_release(3))
	assert(control.handle_press(4,control.action_center("dodge")))
	assert(game.dodge_pressed)
	assert(control.handle_release(4))
	assert(game.camera.global_position.distance_to(game.player.global_position) < 7)
	print("KAYRO_TOUCH_CAMERA_OK")
	game.clear_game()
	await process_frame
	quit(0)
