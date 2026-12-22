extends SceneTree
const RPG = preload("res://scripts/rpg.gd")

func _initialize():
	call_deferred("run_test")

func run_test():
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	var file = "user://test_journey_only.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	var old = ConfigFile.new()
	old.set_value("rpg","level",7)
	old.set_value("rpg","gear",{"gantelet":2})
	old.set_value("rpg","credits",32)
	assert(old.save(file)==OK)
	g.rpg = RPG.new()
	g.rpg.profile_path=file
	g.rpg.load_profile()
	assert(g.rpg.level==7 and g.rpg.gear.gantelet==2 and g.rpg.artifacts.is_empty())
	var names = {}
	var kinds = {}
	for chapter in range(10):
		g.economy=chapter%2==1
		g.expedition(chapter)
		g.set_physics_process(false)
		await physics_frame
		await physics_frame
		var j = g.logbook
		assert(j.index==0 and j.seal and g.journal_button.visible)
		g.player.position=Vector3(0,0,-122)
		g.update_encounters(.016)
		assert(g.wave==0)
		j.tick(.2)
		assert(g.player.position.z>5)
		g.open_journal()
		assert(not g.active and j.overlay)
		await process_frame
		j.close_page()
		for i in range(5):
			assert(j.index==i and not j.started)
			var q = j.current()
			assert(not names.has(q.name))
			names[q.name]=true
			kinds[q.kind]=true
			g.player.position=j.hub+Vector3(0,.1,1.8)
			j.tick(.25)
			assert(j.action.visible)
			j.action.pressed.emit()
			assert(j.overlay and not g.active)
			j.begin()
			assert(g.active and j.started)
			var before=g.rpg.credits
			var count=j.COUNTS[q.kind]
			if q.kind=="guard":
				g.mobs[0].hits=10
				j.tick(.2)
				assert(not j.started and g.mobs.is_empty())
				j.begin()
			if q.kind=="signal":
				g.player.position=j.markers[j.signal_order[1]].global_position
				j.interact()
				assert(j.step==0)
			for k in range(count):
				if q.kind in ["guard","hunt"]:
					assert(g.mobs.size()==3-k and g.mobs.front().quest)
					var foe = g.mobs.front()
					g.player.position=foe.body.position+Vector3.BACK*1.4
					g.facing=Vector3.FORWARD
					for blow in range(12):
						if foe.hp<=0: break
						g.execute_attack("kick_right")
						g.advance_attack_hit(2.0)
					assert(foe.hp<=0)
					g.update_encounters(.01)
					j.tick(.1)
				else:
					var item = j.signal_order[k] if q.kind=="signal" else k
					if chapter==0 and i==0: item=[2,0,1][k]
					g.player.position=j.markers[item].global_position
					if q.kind=="escort":
						for f in range(80): j.tick(.08)
					j.interact()
				if k==0:
					var copy = RPG.new()
					copy.profile_path=file
					copy.load_profile()
					var record=copy.journey(chapter)
					assert(record.active and record.step==1 and record.index==i)
					assert(copy.credits==g.rpg.credits and copy.artifacts==g.rpg.artifacts)
					if chapter==0 and i==0:
						g.rpg=copy
						g.expedition(0)
						g.set_physics_process(false)
						await physics_frame
						j=g.logbook
						assert(j.started and j.step==1 and not j.markers[2].visible and j.markers[0].visible)
			assert(j.index==i+1 and not g.active and j.overlay)
			assert(g.rpg.credits>=before+12+i*3 and g.rpg.last_save_ok)
			var balance=g.rpg.credits
			assert(not g.rpg.reward_quest(chapter,i) and balance==g.rpg.credits)
			j.close_page()
			print("QUEST_OK ",chapter," ",q.name)
			await process_frame
		assert(g.rpg.artifacts.has(chapter) and not is_instance_valid(j.seal))
		g.player.position=Vector3(0,.1,3)
		j.refresh_navigation()
		assert(j.navigator.order=="Suis le sentier" and j.target.z==-15)
		g.open_journal()
		await process_frame
		var required = g.CHAPTERS[chapter][4]+"   ·   Niveau "+str((chapter+1)*100)
		var matches = 0
		for label in j.overlay.find_children("*","Label",true,false):
			if label.text.ends_with(required): matches+=1
		assert(matches==1)
		j.close_page()
		g.player.position=Vector3(0,.1,-30)
		g.update_encounters(.01)
		assert(g.wave==1 and g.mobs.size()==4)
		if chapter==0:
			g.valley.caches[2].hide()
			g.realm.pickups[0].hide()
			for mob in g.mobs: mob.hp=0
			g.update_encounters(.01)
			var loaded=RPG.new()
			loaded.profile_path=file
			loaded.load_profile()
			g.rpg=loaded
			g.expedition(chapter)
			g.set_physics_process(false)
			assert(g.wave==1 and not g.arena_gates.has(1) and g.player.position.z==-30)
			assert(g.valley.found==1 and not g.valley.caches[2].visible)
			assert(g.realm.collected==1 and not g.realm.pickups[0].visible)
		g.clear_game()
		await process_frame
	var save = RPG.new()
	save.profile_path=file
	save.load_profile()
	assert(save.artifacts.size()==10 and save.gear.gantelet==2)
	assert(names.size()==50 and kinds.size()==7)
	assert(save.level==g.rpg.level and save.kills==g.rpg.kills)
	print("CHRONICLES_OK")
	quit()
