extends SceneTree

func _initialize():
	call_deferred("test")

func test():
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.start_chapter(0)
	g.set_physics_process(false)
	var p=Vector3(0,.1,3.8)
	g.player.position=p
	await physics_frame
	var collision=g.player.move_and_collide(Vector3.RIGHT*6.0)
	assert(collision and collision.get_collider()==g.parked_collider)
	assert(g.player.position.x<2.6)
	g.player.position=Vector3(0,.15,-30.)
	g.make_mob(Vector3(1.9,.15,-30.),false,0)
	var enemy=g.mobs[0]
	var wall=g.box(g.world,Vector3(.92,1.,-30.),Vector3(.15,2.,4.),Color.WHITE,true)
	await physics_frame
	g.facing=Vector3.RIGHT
	var hp=enemy.hp
	g.pending_hit="punch_right"
	g.hit_delay=0
	g.advance_attack_hit(.1)
	assert(enemy.hp==hp)
	wall.queue_free()
	await process_frame
	await physics_frame
	g.pending_hit="punch_right"
	g.hit_delay=0
	g.advance_attack_hit(.1)
	assert(enemy.hp<hp)
	var body_hit=g.player.move_and_collide(Vector3.RIGHT*3.)
	assert(body_hit and body_hit.get_collider()==enemy.body)
	# Vehicle and enemy masks are explicit and distinct from terrain probes.
	assert(g.player.collision_mask&4!=0)
	assert(enemy.body.collision_mask&4!=0)
	g.clear_game()
	await process_frame
	g.expedition(0)
	await physics_frame
	var human=g.valley.population.actors[0]
	assert(human.node.visible and human.collider.collision_layer==8)
	g.valley.population.hide_all()
	assert(human.collider.collision_layer==0)
	print("KAYRO_COLLISIONS_OK")
	g.clear_game()
	await process_frame
	quit()
