extends SceneTree
func _initialize():
	call_deferred("start")
func start():
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_physics_process(false)
	for c in range(10):
		g.expedition(c)
		await physics_frame
		await physics_frame
		var j=g.logbook
		for i in range(1,6):
			var origin=g.valley.site(i-1)
			var goal=g.valley.site(i) if i<5 else Vector3(0,0,4)
			g.player.position=origin+Vector3(0,.35,1.1)
			g.player.velocity=Vector3.ZERO
			for n in range(13000):
				var p=g.player.position
				if p.distance_to(goal)<2.6: break
				if n%5==0:
					j.follow_path(goal,"test","test")
				var a=j.navigator.heading
				g.player.velocity=Vector3(8*sin(a),g.player.velocity.y-.366667,-8*cos(a))
				g.player.move_and_slide()
				if n>20 and g.player.get_position_delta().length()<.02: break
			print("COMPASS ",c,"/",i," ",g.player.position.distance_to(goal)<2.6," pos ",g.player.position," goal ",goal)
			assert(g.player.position.distance_to(goal)<2.6)
		g.clear_game()
		await process_frame
	quit()
