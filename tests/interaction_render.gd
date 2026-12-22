extends SceneTree

func _initialize():
	call_deferred("capture")

func capture():
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.expedition(1)
	g.set_physics_process(false)
	await physics_frame
	var p=g.player.position
	var fx=g.effects
	# Keep the settlement view fixed while the world marks are drawn.
	g.ui.hide()
	g.camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	g.camera.size=5.5
	g.camera.position=p+Vector3(0,8.,.3)
	g.camera.look_at(p,Vector3.FORWARD)
	g.visual.hide()
	g.companion.hide()
	for i in range(4): await process_frame
	await RenderingServer.frame_post_draw
	var previous=root.get_texture().get_image()
	var stamps=0
	for i in range(6):
		var place=p+Vector3(-.72+(.23 if i%2 else 0.),0.,-2.+i*.65)
		if fx.mark_ground("boot",place,Vector3.BACK,.60,.83): stamps+=1
	for i in range(7):
		for side in [-1,1]:
			var place=p+Vector3(.88+side*.61,0.,-2.1+i*.7)
			if fx.mark_ground("tire",place,Vector3.BACK,.32,.71): stamps+=1
	assert(stamps>=17)
	fx.tick(.05)
	for i in range(4): await process_frame
	await RenderingServer.frame_post_draw
	var after=root.get_texture().get_image()
	assert(after and not after.is_empty() and after.get_size()==previous.get_size())
	var changed=0
	for y in range(int(after.get_height()*.18),int(after.get_height()*.82),2):
		for x in range(int(after.get_width()*.2),int(after.get_width()*.8),2):
			if Vector3(after.get_pixel(x,y).r,after.get_pixel(x,y).g,after.get_pixel(x,y).b).distance_to(Vector3(previous.get_pixel(x,y).r,previous.get_pixel(x,y).g,previous.get_pixel(x,y).b))>.10: changed+=1
	assert(changed>25)
	assert(after.save_png("/tmp/kayro-traces.png")==OK)
	print("KAYRO_MARKS_VISIBLE ",changed)
	g.clear_game()
	await process_frame
	quit()
