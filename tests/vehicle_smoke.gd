extends SceneTree

func _initialize():
	call_deferred("run_test")

func run_test():
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.start_chapter(0)
	for i in range(10):
		await physics_frame
	assert(is_instance_valid(game.car))
	for clip in ["board","drive","exit_vehicle"]:
		assert(game.anim.has_animation(clip))
		assert(game.anim.get_animation(clip).get_track_count() > 0)
		print("KAYRO_CAR_CLIP ",clip," ",game.anim.get_animation(clip).length)
	assert(game.controls.context_label == "")
	game.player.position = Vector3(1.65,0.04,3.8)
	game.player.velocity = Vector3.ZERO
	for i in range(10):
		await physics_frame
	assert(game.player.is_on_floor())
	assert(game.controls.context_label == "Conduire")
	var controls = game.controls
	assert(controls.handle_press(10,controls.action_center("context")))
	controls.handle_release(10)
	for i in range(2):
		await physics_frame
	assert(game.car_mode == "boarding" or game.car_mode == "driving")
	assert(game.player_collision.shape == game.car_shape)
	for i in range(240):
		await physics_frame
	assert(game.car_mode == "driving")
	assert(game.last_vehicle_clip == "drive")
	assert(controls.actions() == ["context"])
	game.on_foot_action("punch_left")
	game.on_foot_action("jump")
	assert(game.attack_queue.is_empty() and not game.jump_pressed)
	var initial: Vector3 = game.player.position
	var center: Vector2 = controls.stick_center()
	assert(controls.handle_press(20,center))
	controls.update_stick(center+Vector2(0,-82))
	for i in range(18):
		await physics_frame
	controls.handle_release(20)
	for i in range(25):
		await physics_frame
	assert(game.player.position.z < initial.z-0.8)
	assert(game.car.position.distance_to(game.player.position) < 0.05)
	assert(game.player.is_on_floor())
	assert(controls.handle_press(21,controls.action_center("context")))
	controls.handle_release(21)
	for i in range(240):
		await physics_frame
	assert(game.car_mode == "")
	assert(game.last_vehicle_clip == "exit_vehicle")
	assert(game.player_collision.shape == game.foot_shape)
	assert(game.player.position.distance_to(game.car.position) > 1.0)
	assert(controls.actions().has("attack"))
	assert(game.player.is_on_floor())
	game.start_chapter(1)
	assert(not is_instance_valid(game.car) and game.car_mode == "")
	print("KAYRO_VEHICLE_OK")
	game.clear_game()
	await process_frame
	quit(0)
