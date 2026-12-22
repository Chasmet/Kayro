extends SceneTree

func _initialize():
	call_deferred("run_test")

func run_test():
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.start_chapter(0)
	g.set_physics_process(false)
	var spawn = Vector3(0,.05,60)
	g.box(g.world,Vector3(0,-.5,60),Vector3(36,1,36),Color.WHITE,true)
	g.player.position = spawn+Vector3.RIGHT*8
	g.make_mob(spawn,false,2)
	var m = g.mobs[0]
	m.quest = true
	m.cooldown = 0.0
	for i in range(50):
		await physics_frame
		g.advance_mob(m,1.0/60)
	assert(m.alerted and m.body.position.x>1 and m.body.position.z>59)
	g.player.position = spawn+Vector3.RIGHT*15
	for i in range(90):
		await physics_frame
		g.advance_mob(m,1.0/60)
	assert(not m.alerted and m.body.position.distance_to(spawn)<.25)
	g.player.position = spawn+Vector3.RIGHT*1.35
	var wall = g.box(g.world,Vector3(.74,1,60),Vector3(.22,2,4),Color.WHITE,true)
	for i in range(22):
		await physics_frame
		g.advance_mob(m,1.0/60)
	assert(not m.alerted and not m.warning.visible and m.windup==0)
	wall.queue_free()
	g.player.position = spawn+Vector3.RIGHT*11
	m.ward = spawn+Vector3.FORWARD*3.4
	m.defend = true
	m.hits = 0
	for i in range(100):
		await physics_frame
		g.advance_mob(m,1.0/60)
	assert(m.hits==1 and m.body.position.distance_to(m.ward)<1.8)
	m.cooldown = 0.0
	g.advance_mob(m,.016)
	assert(m.windup>0 and m.ward_strike)
	g.player.position = m.body.position + Vector3.RIGHT*3
	g.advance_mob(m,.8)
	assert(m.hits==1)
	m.defend = false
	m.cooldown = 0
	m.level=32
	g.rpg.level=34
	g.player.velocity=Vector3.BACK*5
	g.advance_mob(m,.016)
	assert(m.state=="interception")
	g.scout.body.position = m.body.position+Vector3.RIGHT
	m.windup=.42
	m.strike_direction=Vector3.RIGHT
	g.scout.plan = 0
	g.scout.tick(g,.016)
	assert(g.scout.state=="esquive")
	m.windup=0
	g.scout.plan=0
	g.scout.tick(g,.016)
	assert(g.scout.strikes==1)
	m.hp=0
	var states = {}
	for i in range(320):
		await physics_frame
		g.scout.tick(g,1.0/60)
		states[g.scout.state] = 1
	assert(states.has("exploration") and states.has("halte"))
	g.clear_game()
	await process_frame
	print("KAYRO_QUEST_AI_OK")
	quit()
