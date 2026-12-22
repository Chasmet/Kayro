extends SceneTree

func _initialize():
	call_deferred("run_test")

func run_test():
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.expedition(0)
	g.set_physics_process(false)
	await physics_frame
	await physics_frame
	# At Oren, the old diagonal antenna crossed the distant view.
	g.player.position=g.valley.site(1)+Vector3(0,.3,2.1)
	g.perspective=2
	g.update_camera(1)
	var free = g.camera.position.distance_to(g.player.position)
	print("WIDE_AT_OREN ",free)
	assert(free>8)
	# A narrow post can hide the character although no central ray hits it.
	var pole=g.box(g.world,g.player.position+Vector3(.32,2.3,5),Vector3(.25,7,.25),Color.GRAY,true)
	await physics_frame
	await physics_frame
	g.update_camera(1)
	var close = g.camera.position.distance_to(g.player.position)
	print("POLE_DISTANCE ",close)
	assert(close<5.7 and close>1.5)
	pole.free()
	await physics_frame
	g.update_camera(1)
	assert(absf(free-g.camera.position.distance_to(g.player.position))<.1)
	g.perspective=1
	g.update_camera(1)
	assert(not g.visual.visible and g.camera.position.distance_to(g.player.position)<1.9)
	print("KAYRO_CAMERA_CLEARANCE_OK")
	g.clear_game()
	await process_frame
	quit()
