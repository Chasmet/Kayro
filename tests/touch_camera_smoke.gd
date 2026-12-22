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
	assert(control.handle_press(12,Vector2(350,380)))
	var swipe = InputEventScreenDrag.new()
	swipe.index = 12
	swipe.relative = Vector2(30,18)
	control._input(swipe)
	assert(absf(game.orbit)>.03 and game.move_touch.y<-.9)
	assert(control.handle_release(12))
	game.view_button.pressed.emit()
	assert(game.perspective==1 and not game.visual.visible)
	game.view_button.pressed.emit()
	assert(game.perspective==2 and game.visual.visible)
	game.view_button.pressed.emit()
	assert(game.perspective==0)
	game.orbit = 0
	game.pitch = -.15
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
	assert(control.handle_press(5,control.action_center("attack")))
	assert(game.attack_queue.has("punch_right"))
	assert(control.punch_step == 2)
	control.handle_release(5)
	game.attack_queue.clear()
	assert(control.handle_press(6,control.action_center("kick")))
	assert(game.attack_queue.has("kick_left"))
	control.handle_release(6)
	assert(control.handle_press(7,control.action_center("kick")))
	assert(game.attack_queue.has("kick_right"))
	assert(control.kick_step == 2)
	control.handle_release(7)
	game.attack_queue.clear()
	assert(control.handle_press(8,control.action_center("combos")))
	control.handle_release(8)
	assert(control.handle_press(9,control.action_center("double_kick")))
	assert(game.attack_queue == ["kick_left","kick_right"])
	control.handle_release(9)
	assert(control.handle_press(10,control.action_center("dodge_left")))
	assert(game.dodge_side == -1)
	control.handle_release(10)
	assert(control.handle_press(11,control.action_center("dodge_right")))
	assert(game.dodge_side == 1)
	control.handle_release(11)
	assert(control.handle_press(12,control.action_center("close")))
	control.handle_release(12)
	assert(control.handle_press(13,control.action_center("sprint")))
	assert(game.sprinting)
	control.handle_release(13)
	assert(control.handle_press(14,control.action_center("crouch")))
	assert(game.crouching and not game.sprinting)
	control.handle_release(14)
	if game.anim != null:
		print("KAYRO_AVAILABLE_CLIPS ",game.anim.get_animation_list())
	print("KAYRO_COMBAT_INPUT_OK")
	print("KAYRO_TOUCH_CAMERA_OK")
	game.clear_game()
	await process_frame
	quit(0)
