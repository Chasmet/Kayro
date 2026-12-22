extends SceneTree

func _initialize():
	call_deferred("run_test")

func run_test():
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.start_chapter(0)
	await process_frame
	game.set_physics_process(false)
	assert(game.anim != null)
	for clip in ["punch_left","punch_right","kick_left","kick_right","dodge_left","dodge_right","crouch","sprint"]:
		assert(game.anim.has_animation(clip), "Missing clip: "+clip)
		var animation = game.anim.get_animation(clip)
		assert(animation.get_track_count() > 0 and animation.length > 0.0)
		print("KAYRO_CLIP ",clip," length=",animation.length," tracks=",animation.get_track_count())
	var left = game.anim.get_animation("kick_left")
	var right = game.anim.get_animation("kick_right")
	assert(left != right)
	var distinct = false
	for i in range(left.get_track_count()):
		if left.track_get_type(i) != Animation.TYPE_ROTATION_3D:
			continue
		var j = right.find_track(left.track_get_path(i), Animation.TYPE_ROTATION_3D)
		if j < 0 or left.track_get_key_count(i) != right.track_get_key_count(j):
			distinct = true
			break
		for k in range(left.track_get_key_count(i)):
			if left.track_get_key_value(i,k) != right.track_get_key_value(j,k):
				distinct = true
				break
		if distinct: break
	assert(distinct, "Imported left and right kick motions must differ")
	game.facing = Vector3(0,0,-1)
	game.make_mob(game.player.position + Vector3(0,0,-1),true)
	game.make_mob(game.player.position + Vector3(0,0,1.5),true)
	var front_hp = game.mobs[0].hp
	var back_hp = game.mobs[1].hp
	game.execute_attack("punch_left")
	assert(game.last_attack_clip == "punch_left")
	assert(game.mobs[0].hp == front_hp)
	game.advance_attack_hit(game.hit_delay + 0.01)
	assert(game.mobs[0].hp == front_hp-game.rpg.strength(18))
	assert(game.mobs[1].hp == back_hp)
	game.advance_attack_hit(2.0)
	assert(game.mobs[0].hp == front_hp-game.rpg.strength(18))
	game.execute_attack("kick_right")
	assert(game.last_attack_clip == "kick_right")
	game.cancel_attack()
	game.advance_attack_hit(2.0)
	assert(game.mobs[0].hp == front_hp-game.rpg.strength(18))
	game.on_foot_action("punch_left")
	game.on_foot_action("punch_right")
	game.on_foot_action("double_kick")
	assert(game.attack_queue.size() == 2)
	game.cancel_attack()
	game.on_foot_action("double_kick")
	assert(game.attack_queue == ["kick_left","kick_right"])
	game.execute_attack(game.attack_queue.pop_front())
	game.advance_attack_hit(game.hit_delay+0.01)
	game.execute_attack(game.attack_queue.pop_front())
	game.advance_attack_hit(game.hit_delay+0.01)
	assert(game.mobs[0].hp == front_hp-game.rpg.strength(18)-2*game.rpg.strength(26))
	assert(game.mobs[1].hp == back_hp)
	print("KAYRO_COMBAT_ANIMATION_OK")
	game.clear_game()
	await process_frame
	quit(0)
