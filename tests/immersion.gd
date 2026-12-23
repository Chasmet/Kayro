extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.start_chapter(0)
	g.set_physics_process(false)
	var pos = Vector3(0,.01,60)
	g.box(g.world,Vector3(0,-.5,60),Vector3(24,1,24),Color.WHITE,true)
	g.player.position = pos
	g.facing = Vector3.FORWARD
	g.make_mob(pos+Vector3.FORWARD*1.35)
	var m = g.mobs[0]
	g.scout.body.position = pos+Vector3.RIGHT*6
	for i in range(10):
		await physics_frame
		g.player.velocity.y = -1
		g.player.move_and_slide()
		g.advance_mob(m,.016)
	assert(g.combat.overlaps(g,m,2.4))
	g.facing = Vector3.BACK
	assert(not g.combat.overlaps(g,m,2.4))
	g.facing = Vector3.FORWARD
	m.cooldown = 0.
	g.advance_mob(m,.016)
	assert(m.windup>0)
	var life = g.hp
	g.on_foot_action("crouch_on")
	assert(g.combat.guard>0)
	g.advance_mob(m,.6)
	assert(g.hp==life and g.combat.counter>0 and m.stun>0)
	g.on_foot_action("crouch_off")
	var initial = m.hp
	g.pending_hit = "punch_left"
	g.hit_delay = 0
	g.advance_attack_hit(.016)
	assert(initial-m.hp>g.rpg.strength(18) and g.combat.counter==0)
	g.box(g.world,pos+Vector3(0,1,-.68),Vector3(2,2,.1),Color.WHITE,true)
	await physics_frame
	await physics_frame
	assert(not g.combat.overlaps(g,m,2.4))
	for c in range(10):
		var stats = g.rpg.enemy_stats(c,3,3,false)
		assert(stats.elite and stats.damage>g.rpg.enemy_stats(c,1,0,false).damage)
	g.cancel_attack()
	assert(g.combat.chain==0)
	# Exercise the real world environment and shader with all planetary presets.
	var env = g.world.find_children("*","WorldEnvironment",false,false)[0].environment
	var sky = ShaderMaterial.new()
	sky.shader = preload("res://scripts/sky.gdshader")
	env.sky.sky_material = sky
	for c in range(10):
		g.chapter = c
		var weather = preload("res://scripts/climate.gd").new()
		weather.setup(g)
		weather.tick(g,.1)
		var noon = weather.sun.light_energy
		weather.tick(g,240.)
		assert(weather.sun.light_energy<noon)
		assert((weather.particles==null)==(c in [2,7]))
		if weather.particles:
			weather.particles.queue_free()
			weather.sound.queue_free()
		weather.sun.light_energy = 1.
		weather.sun.rotation = weather.initial_sun
		env.fog_density = .001
	g.clear_game()
	await process_frame
	print("KAYRO_IMMERSION_OK")
	quit()
