extends SceneTree
const RPG = preload("res://scripts/rpg.gd")

func _initialize():
	call_deferred("run_test")

func run_test():
	var p = RPG.new()
	p.profile_path = "user://rpg_unit.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(p.profile_path))
	p.load_profile(0)
	assert(p.level==1 and p.max_hp()==100 and p.xp==0)
	assert(p.enemy_stats(0,1,0,false).level==1)
	for c in range(10):
		var b = p.enemy_stats(c,4,0,true)
		assert(b.level==(c+1)*100)
		assert(b.max_hp==180+c*30)
		for w in range(1,4):
			for i in range(8):
				var mob = p.enemy_stats(c,w,i,false)
				assert(mob.level>c*100 and mob.level<b.level)
	p.award_kill(0,false,false)
	assert(p.level==2 and p.kills==1 and p.max_hp()>100 and p.xp>0)
	var level = p.level
	p.award_kill(10,true,true)
	assert(p.level>=level+1 and p.cores==1 and p.last_save_ok)
	assert(p.discover("test/0") and not p.discover("test/0"))
	assert(p.upgrade("gantelet") and p.gear.gantelet==1)
	var saved = RPG.new()
	saved.profile_path = p.profile_path
	saved.load_profile(0)
	assert(saved.level==p.level and saved.xp==p.xp and saved.gear==p.gear and saved.cores==p.cores)
	var legacy = RPG.new()
	legacy.profile_path = "user://rpg_legacy_nonexistent.cfg"
	legacy.load_profile(4)
	assert(legacy.level==401)
	p.level=999
	p.award_kill(1000,true,true)
	p.grant_xp(300)
	assert(p.level==1000 and p.xp==0)
	print("KAYRO_RPG_MODEL_OK")
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.rpg = RPG.new()
	g.rpg.profile_path = "user://rpg_game_test.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.rpg.profile_path))
	g.start_chapter(0)
	g.set_physics_process(false)
	await physics_frame
	g.player.position = Vector3(0,.1,-30)
	g.update_encounters(.01)
	assert(g.wave==1 and g.mobs.size()==4 and g.mobs[0].level==1)
	assert(g.rpg_bars.size()==4 and g.rpg_bars.vie.value==100)
	await process_frame
	assert(g.rpg_bars.vie.get_global_rect().size.x>100)
	assert(g.rpg_bars.neox.get_global_rect().end.y<g.view_button.get_global_rect().position.y)
	assert(g.rpg_bars.neox.get_global_rect().end.x<=g.get_viewport().get_visible_rect().size.x)
	assert(not g.controls.handle_press(93,g.view_button.get_global_rect().get_center()))
	var m = g.mobs[0]
	assert(m.meter.title.text.contains("Niveau 1"))
	m.hp=0
	g.update_encounters(.01)
	assert(g.mobs.size()==3 and g.rpg.level==2 and g.hp==102)
	assert(g.rpg_bars.vie.max_value==102 and g.level_badge.text=="NIVEAU 2")
	g.update_encounters(.01)
	assert(g.rpg.level==2)
	g.hurt_neox(999)
	assert(g.neox_life==0 and g.neox_recovery>0)
	g.tick_rpg(8.1)
	assert(g.neox_life==g.rpg.neox_hp())
	g.stamina=0
	g.tick_rpg(2.0)
	assert(g.stamina>0 and g.stamina<g.rpg.max_stamina())
	g.show_rpg_profile()
	assert(is_instance_valid(g.stats_overlay) and not g.active)
	g.close_rpg_profile()
	assert(g.active)
	# Patrols, real damage to the companion, and persistence across chapters.
	var a = g.mobs[0]
	g.player.position = Vector3(0,.1,-15)
	a.alerted = false
	a.cooldown = 0.0
	for i in range(10):
		await physics_frame
		g.advance_mob(a,.016)
	assert(a.state=="patrouille")
	g.player.position = a.body.position+Vector3(0,0,1.0)
	a.cooldown=0.0
	g.advance_mob(a,.016)
	assert(a.state=="attaque" and a.warning.visible)
	g.start_chapter(9)
	g.set_physics_process(false)
	g.wave=3
	g.player.position=Vector3(0,0,-128)
	g.update_encounters(.01)
	assert(g.mobs[0].level==1000 and g.mobs[0].max_hp==450)
	assert(g.boss_meter.max_value==450 and g.hud.text.contains("Niveau 1000"))
	var before=g.rpg.level
	g.mobs[0].hp=0
	g.update_encounters(.01)
	assert(g.rpg.level==before and not g.boss_defeated)
	g.realm.collected=3
	g.mobs[0].hp=0
	g.update_encounters(.01)
	assert(g.rpg.level>before and g.boss_defeated)
	g.clear_game()
	await process_frame
	print("KAYRO_RPG_GAME_OK")
	quit(0)
