extends SceneTree
# Drive the actual movement code. Combat is isolated in campaign.gd.
func _initialize():
	call_deferred("run_test")
func run_test():
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	for c in range(10):
		g.start_chapter(c)
		var visited = 0
		var leaps = 0
		var last_z = 4.0
		for frame in range(2200):
			await physics_frame
			for mob in g.mobs: mob.hp = 0
			if not g.active: break
			var pos = g.player.position
			assert(pos.y > -3.0 and pos.z < last_z+.8, "Fall in world %d at %s" % [c+1,pos])
			last_z = pos.z
			var center = g.platforms[visited]
			if visited<8 and pos.z < center.z-7.5:
				visited += 1
				center = g.platforms[visited]
			var dx = center.x-pos.x
			if visited%2 == 0 and pos.z >= center.z+5.0: dx = 0
			if visited%2 == 0 and visited<8 and pos.z < center.z+5.0: dx = g.platforms[visited+1].x-pos.x
			g.move_touch = Vector2(clampf(dx,-.72,.72),-1).normalized()
			if visited < 8 and center.z-pos.z>(6.2 if visited%2 == 1 and c != 0 else 5.45) and g.player.is_on_floor():
				g.jump_pressed = true
				leaps += 1
			if g.boss_defeated and visited==8: break
		assert(g.boss_defeated and visited == 8 and leaps == 8,"Route failed %d jumps=%d" % [c,leaps])
		print("ROUTE_OK ",c+1)
	g.clear_game()
	await process_frame
	quit()
