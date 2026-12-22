extends SceneTree

func _initialize():
	call_deferred("run_test")

func run_test():
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.start_chapter(0)
	game.set_physics_process(false)
	game.make_mob(Vector3(0,0.04,-30),true)
	var mob: Dictionary = game.mobs[0]
	var body: CharacterBody3D = mob.body
	for i in range(10):
		await physics_frame
		game.advance_mob(mob,1.0/60.0)
	assert(body.is_on_floor())
	game.player.position = body.position+Vector3(0,0,1.6)
	mob.cooldown = 0.0
	body.velocity.x = 3.1
	var life = game.hp
	game.advance_mob(mob,1.0/60.0)
	assert(mob.windup > 0 and mob.warning.visible and game.hp == life)
	assert(absf(body.velocity.x) < 0.01 and absf(body.velocity.z) < 0.01)
	# Leaving the attack cone during windup prevents damage.
	game.player.position = body.position+Vector3(0,0,-1.6)
	game.advance_mob(mob,0.8)
	assert(mob.windup == 0.0 and not mob.warning.visible and game.hp == life)
	mob.cooldown = 0.0
	game.advance_mob(mob,1.0/60.0)
	assert(mob.windup > 0)
	game.advance_mob(mob,0.8)
	assert(game.hp == life-game.rpg.damage_taken(mob.damage))
	game.advance_mob(mob,0.01)
	assert(game.hp == life-game.rpg.damage_taken(mob.damage))
	# A dodge during the impact window also works.
	mob.cooldown = 0.0
	game.advance_mob(mob,1.0/60.0)
	assert(mob.windup > 0)
	game.invuln = 0.45
	game.advance_mob(mob,0.8)
	assert(game.hp == life-game.rpg.damage_taken(mob.damage))
	# A fall must not award a boss fragment.
	mob.hp = 91
	body.position.y = -13
	game.update_encounters(1.0/60.0)
	assert(game.mobs.size() == 1 and not game.boss_defeated and game.shards == 0)
	assert(body.position.distance_to(mob.spawn) < 0.01 and mob.hp == 91)
	# Pursuit is bounded to the arena even if Kayro goes past its edge.
	game.player.position = Vector3(0,0,-50)
	mob.cooldown = 0.0
	for i in range(220):
		await physics_frame
		game.advance_mob(mob,1.0/60.0)
	assert(body.position.z >= mob.bounds.position.y-0.1 and body.position.y > -0.5)
	print("KAYRO_ENEMY_AI_OK")
	game.clear_game()
	await process_frame
	quit(0)
