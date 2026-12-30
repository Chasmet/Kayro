extends SceneTree
# Real framebuffer capture when run with the OpenGL desktop renderer and Xvfb.
func _initialize():
	call_deferred("capture")

func save_frame(filename: String):
	for i in range(10): await process_frame
	await RenderingServer.frame_post_draw
	var shot = root.get_texture().get_image()
	assert(shot and not shot.is_empty())
	assert(shot.get_width()>=1280 and shot.get_height()>=720)
	assert(absf(float(shot.get_width())/shot.get_height()-16.0/9.0)<0.02)
	assert(shot.save_png(filename)==OK)
	print("KAYRO_TV_RENDER ",filename," ",shot.get_size())

func capture():
	root.size = Vector2i(1280,720)
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.television = true
	game.physical_input = true
	game.controller_id = 0 # Simulated controller for a faithful TV layout.
	game.economy = true
	game.update_display_layout()
	game.show_menu()
	for i in range(10): await process_frame
	game.focus_poll = 0.0
	game._process(.2)
	assert(root.gui_get_focus_owner()!=null)
	await save_frame("/tmp/kayro-tv-menu.png")
	game.expedition(0)
	assert(game.active)
	for i in range(15): await physics_frame
	game.set_physics_process(false)
	await save_frame("/tmp/kayro-tv-gameplay.png")
	game.clear_game()
	await process_frame
	quit(0)
