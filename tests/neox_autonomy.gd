extends SceneTree

const DT = 1.0/60.0

func _initialize():
	call_deferred("test")

func test():
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.start_chapter(0)
	g.set_physics_process(false)
	var center = Vector3(0,0,85)
	g.box(g.world,center+Vector3.DOWN*.5,Vector3(90,1,65),Color.WHITE,true)
	g.player.position = center+Vector3.UP*.1
	g.scout.body.position = center+Vector3(1,.1,1)
	var pet = g.scout
	pet.previous_hero = g.player.position
	pet.rng.seed = 7894
	var activities = {}
	var clips = {}
	var visited = {}
	var farthest = 0.
	for i in range(60*32):
		await physics_frame
		g.player.velocity = Vector3.DOWN*2.
		g.player.move_and_slide()
		pet.tick(g,DT)
		activities[pet.activity] = 1
		clips[g.companion_anim.current_animation] = 1
		var point = pet.body.position
		visited[Vector2i(roundi(point.x/2.),roundi((point.z-center.z)/2.))] = 1
		farthest = maxf(farthest,pet.flat(point-g.player.position).length())
		assert(pet.state!="retour" and pet.rescues==0)
	assert(farthest>5.5 and farthest<pet.RECALL_RADIUS)
	assert(visited.size()>=4 and activities.size()>=3)
	assert(clips.has("walk") and (clips.has("look") or clips.has("eat") or clips.has("sleep")))
	print("NEOX_FREE ",farthest," ",activities.keys()," ",clips.keys())
	# A wall cannot become the destination; the same planner is used for
	# autonomous exploration and interaction with relics.
	var wall = g.box(g.world,center+Vector3(3,1,0),Vector3(.4,2,7),Color.WHITE,true)
	await physics_frame
	assert(pet.walking_goal(g,center,center+Vector3.RIGHT*6.).is_empty())
	assert(not pet.walking_goal(g,center,center+Vector3.BACK*6.).is_empty())
	wall.queue_free()
	await physics_frame
	# During a continuous walk Néox may choose destinations ahead of Kayro,
	# rather than repeatedly anchoring to a fixed offset behind him.
	g.player.position = center+Vector3.UP*.1
	pet.body.position = center+Vector3(1,.1,1)
	pet.body.velocity = Vector3.ZERO
	pet.previous_hero = g.player.position
	pet.hero_motion = Vector3.ZERO
	pet.returning = false
	pet.idle_time = 0.
	pet.roam_time = 0.
	pet.plan = 0.
	pet.state = "halte"
	pet.rng.seed = 83
	var led = false
	var walked = false
	for i in range(60*5):
		await physics_frame
		g.player.velocity = Vector3(5.,-2.,0)
		g.player.move_and_slide()
		pet.tick(g,DT)
		if pet.state=="exploration":
			walked = true
			if pet.goal.x>g.player.position.x+2.: led = true
		assert(pet.rescues==0)
	assert(walked and led and pet.flat(pet.body.position-g.player.position).length()<20.)
	print("NEOX_FORWARD_OK")
	# A player walking away triggers a normal catch-up, not a teleport.
	pet.body.position = center+Vector3(-11,0,0)
	g.player.position = center+Vector3.RIGHT*6.
	pet.previous_hero = g.player.position
	pet.plan = 0.
	pet.tick(g,DT)
	assert(pet.state=="retour")
	var joined = false
	for i in range(60*6):
		await physics_frame
		pet.tick(g,DT)
		if pet.flat(pet.body.position-g.player.position).length()<pet.REJOIN_RADIUS:
			joined = true
			break
	assert(joined and pet.rescues==0)
	# Vehicle and recovery always override independent exploration.
	g.car_mode = "test"
	pet.plan = 0.
	pet.tick(g,DT)
	assert(pet.state=="retour")
	g.car_mode = ""
	g.neox_recovery = 5.
	pet.plan = 0.
	pet.tick(g,DT)
	assert(pet.state=="retour")
	g.neox_recovery = 0.
	# Nearby enemies preempt leisure and existing damage/animation code works.
	pet.body.position = center+Vector3(7,0,2)
	g.make_mob(center+Vector3(8,0,2),false,0)
	var foe = g.mobs.back()
	var life = foe.hp
	pet.cooldown = 0.
	pet.plan = 0.
	await physics_frame
	pet.tick(g,DT)
	assert(foe.hp<life and pet.state=="défense")
	g.clear_game()
	await process_frame
	print("KAYRO_NEOX_AUTONOMY_OK")
	quit()
