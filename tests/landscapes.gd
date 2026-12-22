extends SceneTree

func _initialize():
	call_deferred("capture")

func capture():
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	for i in [0,1,5,6]:
		g.economy = i==5
		g.expedition(i)
		for frame in range(10): await process_frame
		if i in [5,6]:
			var v = g.valley
			var x = 0. if i==5 else 18.
			g.camera.global_position = v.point(x,v.span)+Vector3(0,6.,-3.)
			g.camera.look_at(v.point(x,v.span)+Vector3(0,-1.,-21.))
			g.set_physics_process(false)
			g.ui.hide()
			for frame in range(3): await process_frame
		await RenderingServer.frame_post_draw
		var shot = root.get_texture().get_image()
		assert(shot and not shot.is_empty())
		assert(shot.save_png("/tmp/kayro-%02d.png" % i)==OK)
		print("KAYRO_VIEW ",i)
		g.set_physics_process(true)
		g.clear_game()
		await process_frame
	quit()
