extends SceneTree
func _initialize():
	call_deferred("run_test")

func run_test():
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_physics_process(false)
	for c in range(10):
		g.start_chapter(c)
		g.realm.course_tick(g,.01)
		assert(g.controls.actions().has("power"))
		await physics_frame
		for gem in g.realm.pickups:
			g.player.position = gem.position-Vector3.UP
			g.realm.tick(g,.016)
		assert(g.realm.collected == 3)
		g.wave = 3
		g.player.position = Vector3(0,.01,-128)
		g.update_encounters(.01)
		var m = g.mobs[0]
		assert(m.guardian.model.scene_file_path.contains("boss_%02d_" % (c+1)))
		if c in [4,8]:
			assert(m.guardian.materials.size()>0)
		else:
			assert(m.anim != null and m.anim.has_animation("attack_melee"))
		for i in range(12):
			await physics_frame
			g.advance_mob(m,.016)
		assert(m.body.is_on_floor())
		for phase in range(3):
			m.hp = m.max_hp if phase==0 else int(m.max_hp*(3-phase)/3.0)
			m.cooldown = 0
			g.invuln = 0
			g.player.position = m.body.position+Vector3(0,0,1.5)
			var life = g.hp
			g.advance_mob(m,.016)
			assert(m.guardian.phase == phase and m.windup>0 and m.warning.visible)
			g.advance_mob(m,1.0)
			assert(g.hp == life-g.rpg.damage_taken(m.damage) and m.guardian.marks.is_empty())
		g.on_foot_action("power")
		assert(g.realm.recharge>0)
		g.recover()
		assert(g.hp == g.rpg.max_hp() and g.player.position == g.checkpoint)
		m.hp = 0
		g.update_encounters(.016)
		assert(g.boss_defeated and g.shards == 1)
		print("BOSS_OK ",c+1)
	g.clear_game()
	await process_frame
	print("CAMPAIGN_OK")
	quit()
