extends SceneTree
const Platform = preload("res://scripts/platform_profile.gd")

func _initialize():
	call_deferred("run_test")

func press(g, index: int):
	var e = InputEventJoypadButton.new()
	e.device = 0
	e.button_index = index
	e.pressed = true
	g._input(e)

func run_test():
	assert(Platform.logical_size(Vector2i(720,1280)) == Platform.PORTRAIT)
	assert(Platform.logical_size(Vector2i(1600,900)) == Platform.LANDSCAPE)
	assert(Platform.logical_size(Vector2i(1280,800)) == Platform.LANDSCAPE)
	assert(Platform.logical_size(Vector2i(720,1280),true) == Platform.LANDSCAPE)
	assert(Platform.stick(Vector2(.1,.1)) == Vector2.ZERO)
	assert(is_equal_approx(Platform.stick(Vector2(1,1)).length(),1.0))
	assert(Platform.action_for(JOY_BUTTON_START) == "menu")
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.television = true
	g.physical_input = true
	g.controller_id = -1
	g.update_display_layout()
	assert(root.content_scale_size == Platform.LANDSCAPE)
	g.show_menu()
	for i in range(4): await process_frame
	g.focus_poll = 0.0
	g._process(.2)
	var selected = root.gui_get_focus_owner()
	assert(selected is Button)
	assert(selected.is_visible_in_tree() and not selected.disabled)
	g.expedition(0)
	assert(not g.active)
	assert(g.menu_focus_scope() != null)
	g.television = false
	g.update_display_layout()
	g.physical_input = false
	g.start_chapter(0)
	await process_frame
	await physics_frame
	assert(g.active and g.controls.visible)
	press(g,JOY_BUTTON_A)
	assert(g.jump_pressed and not g.controls.visible)
	press(g,JOY_BUTTON_X)
	assert(g.attack_queue.has("punch_left"))
	press(g,JOY_BUTTON_Y)
	assert(g.attack_queue.has("kick_left"))
	press(g,JOY_BUTTON_RIGHT_SHOULDER)
	assert(g.sprinting)
	press(g,JOY_BUTTON_LEFT_SHOULDER)
	assert(g.crouching and not g.sprinting)
	press(g,JOY_BUTTON_B)
	assert(g.dodge_pressed)
	press(g,JOY_BUTTON_RIGHT_STICK)
	assert(g.perspective == 1)
	g.controller_connection(0,false)
	assert(g.controller_id == -1 and not g.sprinting)
	var touch = InputEventScreenTouch.new()
	touch.pressed = true
	g._input(touch)
	assert(g.controls.visible and not g.physical_input)
	g.show_menu()
	await process_frame
	assert(not g.active)
	print("KAYRO_MULTIPLATFORM_OK")
	quit()
