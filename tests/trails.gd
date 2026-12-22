extends SceneTree
func _initialize():
	call_deferred("run_test")
func run_test():
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_physics_process(false)
	for c in range(10):
		g.economy=false
		g.expedition(c)
		await physics_frame
		await physics_frame
		for side in [-1,1,0]:
			var v = g.valley
			g.player.position = v.point(0,v.length-9)+Vector3.UP*.3
			g.player.velocity=Vector3.ZERO
			for i in range(2400):
				var p = g.player.position
				if p.z<5: break
				var dx = (v.path_x(p.z-1.6,side) if side else 0.0)-p.x
				var step = Vector3(dx,0,-1.6).normalized()*9.0
				step.y = g.player.velocity.y-.3667
				g.player.velocity = step
				g.player.move_and_slide()
				if not side: assert(g.player.position.y>=-1.08)
			assert(g.player.position.z<5 and g.player.position.y > -.1)
			print("TRAIL ",c," ",side," ",g.player.position)
		g.clear_game()
		await process_frame
	quit()
