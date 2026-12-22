extends SceneTree
func _initialize():
	call_deferred("run_test")
func run_test():
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_physics_process(false)
	for c in [0,1,2,5,7,9]:
		g.expedition(c)
		g.realm.course_tick(g,.01)
		g.realm.tick(g,.01)
		g.valley.tick(g,.01)
		for j in range(2):
			if j==1:
				var z = g.valley.length*.56
				g.player.position = g.valley.point(g.valley.path_x(z,1),z)+Vector3.UP*.15
				g.orbit = .45
			g.perspective = (c+j)%3
			g.update_camera(1)
			g.refresh_view()
			for i in range(4): await RenderingServer.frame_post_draw
			var img = root.get_texture().get_image()
			img.save_png("/tmp/shots/%02d-%d.png" % [c,j])
			print("RENDERED ",c,j)
		g.clear_game()
		await process_frame
	quit()
