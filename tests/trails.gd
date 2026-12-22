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
		for id in range(5):
			var center = g.valley.site(id)
			var start = 0.0 if center.x==0 else g.valley.path_x(center.z,signf(center.x))
			g.player.position = g.valley.point(start,center.z)+Vector3.UP*.2
			g.player.velocity = Vector3.ZERO
			# Cross the full branch, including sites over 45 m from the chosen trail.
			for i in range(ceili(absf(start-center.x)*60.0/8.0)+70):
				if absf(g.player.position.x-center.x)<.12: break
				g.player.velocity = Vector3(signf(center.x-g.player.position.x)*8,g.player.velocity.y-.3667,0)
				g.player.move_and_slide()
			assert(absf(g.player.position.x-center.x)<.12)
			for i in range(10):
				var a = TAU*i/10
				var probe = center+Vector3(4.5*sin(a),0,4.5*cos(a))
				var foot = g.scout.ray(g,probe+Vector3.UP*2,probe-Vector3.UP)
				assert(not foot.is_empty() and absf(foot.position.y-center.y)<.2)
			print("SITE_OK ",c," ",id)
		for side in [-1,1,0]:
			var v = g.valley
			g.player.position = v.point(0,v.length-9)+Vector3.UP*.3
			g.player.velocity=Vector3.ZERO
			for i in range(20000):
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
