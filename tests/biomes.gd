extends SceneTree

func _initialize():
	call_deferred("test")

func test():
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	for i in range(10):
		g.economy = i%2==1
		g.expedition(i)
		await physics_frame
		var v = g.valley
		assert(v.roadside.placed>140)
		assert(v.ground.get_shader_parameter("cliff")!=null)
		assert(v.ground.get_shader_parameter("lightweight")==g.economy)
		if v.flock:
			var flock = v.flock
			assert(flock.count==(4 if v.eco else 7))
			var previous = flock.leader
			g.attack_timer = .25
			flock.update(g,v,.12)
			assert(flock.alarm>0.0)
			flock.update(g,v,.16)
			assert(flock.climb>0.0)
			var after = flock.leader
			assert(previous!=after and after.is_finite())
			g.player.position = Vector3(0,0,-50)
			flock.update(g,v,.12)
			assert(not flock.bodies.visible)
		print("KAYRO_BIOME ",i," · ",v.roadside.placed)
		g.clear_game()
		await process_frame
	print("KAYRO_BIOMES_OK")
	quit()
