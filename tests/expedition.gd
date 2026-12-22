extends SceneTree
func _initialize():
	call_deferred("run_test")
func run_test():
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	for i in range(10):
		g.economy = i%2==1
		g.expedition(i)
		for f in range(20): await physics_frame
		assert(g.player.is_on_floor())
		assert(g.companion.global_position.distance_to(g.scout.body.global_position)<1.0)
		assert(g.companion.global_position.distance_to(g.player.global_position)<5.0)
		assert(g.wheels and g.valley.caches.size()==3 and g.valley.movers.size()>0)
		g.cycle_view()
		assert(not g.visual.visible)
		g.cycle_view()
		assert(g.visual.visible and g.camera.position.distance_to(g.player.position)>7)
		g.cycle_view()
		var terrain = g.valley
		for side in [-1,1]:
			for z in range(12,int(terrain.length)-10,3):
				var p = terrain.point(terrain.path_x(z,side),z)
				var hit = g.scout.ray(g,p+Vector3.UP*2,p-Vector3.UP*2)
				assert(not hit.is_empty() and hit.normal.y>.65)
		g.player.position = terrain.caches[0].position-Vector3.UP
		terrain.tick(g,.016)
		assert(terrain.found==1)
		g.player.position = Vector3(0,.15,-30)
		g.scout.body.position = Vector3(1,.15,-30)
		g.scout.plan = 0
		g.wave = 1
		g.make_mob(Vector3(1,.1,-31))
		g.scout.tick(g,.016)
		assert(g.scout.strikes>0)
		print("EXPEDITION_OK ",i)
		g.clear_game()
		await process_frame
	quit()
