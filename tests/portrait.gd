extends SceneTree
func _initialize():
	call_deferred("run_test")
func run_test():
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_physics_process(false)
	for c in range(10):
		g.start_chapter(c)
		g.wave = 3
		g.player.position = Vector3(1,.01,-124.5)
		g.companion.position = Vector3(-1,.35,-124)
		g.update_encounters(.01)
		g.update_camera(1)
		g.realm.tick(g,.016)
		g.realm.course_tick(g,.016)
		for frame in range(6):
			await RenderingServer.frame_post_draw
		var img = root.get_texture().get_image()
		img.save_png("/tmp/shots/%02d.png" % c)
		print("RENDERED ",c)
	quit()
