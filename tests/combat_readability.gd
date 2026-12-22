extends SceneTree

func _initialize():
	call_deferred("test")

func test():
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.start_chapter(9)
	g.set_physics_process(false)
	g.player.position=Vector3(0,.1,-24.5)
	g.update_camera(1)
	g.spawn_wave(1,-30,4)
	for m in g.mobs:
		var dimensions = g.model_bounds(m.visual,m.visual).size*m.visual.scale
		print("PATROL ",m.name," ",dimensions)
		assert(maxf(dimensions.x,dimensions.z)<1.51)
		m.body.position=Vector3(0,.1,-30)
		m.meter.refresh(g.camera,20,40,true)
	g.mobs.back().body.position.z+=.2
	g.refresh_combat_hud()
	var count=0
	for m in g.mobs:
		if m.meter.visible: count+=1
	assert(count==1 and g.mobs.back().meter.visible)
	assert(g.hud.text.contains("Niveau "+str(g.mobs.back().level)))
	for i in range(4):
		var m=g.mobs[i]
		m.body.position.x=(i-1.5)*2.1
		m.meter.refresh(g.camera,20,40,true)
	g.refresh_combat_hud()
	count=0
	for m in g.mobs:
		if m.meter.visible: count+=1
	assert(count>=2)
	print("KAYRO_LABELS_OK ",count)
	g.clear_game()
	await process_frame
	quit()
