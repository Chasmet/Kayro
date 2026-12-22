extends SceneTree

func _initialize():
	call_deferred("run_test")

func run_test():
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.expedition(1)
	g.set_physics_process(false)
	await physics_frame
	var v=g.valley
	var population=v.population
	var human=population.actors[0]
	var deer=v.movers[0]
	var initial=g.logbook.index
	var jobs={}
	var behaviors={}
	for i in range(600):
		g.elapsed+=.1
		population.update(g,v,.1)
		for a in population.actors:
			if not a.node.visible: continue
			assert(a.node.position.distance_to(a.home)<10.0)
			if a.human: jobs[a.activity]=true
			else: behaviors[a.activity]=true
	assert(jobs.has("walk") and jobs.has("repair") and jobs.has("survey"))
	assert(behaviors.has("eat") and behaviors.has("sleep") and behaviors.has("walk"))
	assert(human.node.visible and deer.node.visible)
	human.cooldown=0.
	human.decision=0.
	g.player.position=human.node.position+Vector3.RIGHT*2.
	population.update(g,v,.1)
	assert(human.activity=="wave")
	assert(population.field_notes(g.player.position).contains("te salue"))
	var p=v.site(0)+Vector3(3.,0.,6.)
	deer.node.position=p
	deer.home=p
	deer.decision=0.
	g.player.position=p+Vector3.BACK*2.
	population.update(g,v,.1)
	assert(deer.activity=="flee" and deer.anim.current_animation=="run")
	assert(deer.node.position.distance_to(g.player.position)>2.)
	var guard=StaticBody3D.new()
	g.world.add_child(guard)
	var obstacle=CollisionShape3D.new()
	var shape=BoxShape3D.new()
	shape.size=Vector3(4.,3.,.15)
	obstacle.shape=shape
	guard.add_child(obstacle)
	guard.position=p+Vector3(0.,1.,-.45)
	await physics_frame
	deer.node.position=p
	deer.target=p+Vector3.FORWARD*2.
	for i in range(4): population.advance(deer,g,v,.1)
	assert(deer.node.position.z>guard.position.z)
	g.player.position=human.node.position+Vector3.BACK*4.
	g.attack_timer=.3
	human.decision=0.
	population.update(g,v,.1)
	assert(human.activity=="flee" and g.logbook.index==initial)
	population.hide_all()
	assert(not deer.anim.active)
	print("KAYRO_LIFE_OK ",jobs.keys()," ",behaviors.keys())
	g.clear_game()
	await process_frame
	quit()
