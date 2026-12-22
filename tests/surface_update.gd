extends SceneTree

const RPG = preload("res://scripts/rpg.gd")
const TEST_SAVE = "user://surface-test.cfg"

func _initialize():
	call_deferred("run_test")

func read_save():
	var profile = RPG.new()
	profile.profile_path=TEST_SAVE
	profile.load_profile()
	return profile

func run_test():
	# Build an old save in an isolated file, including the former end of Pluton.
	var old = ConfigFile.new()
	var inventory={"gantelet":4,"armure":3,"reserve":1,"neox":2}
	var archive={"journeys":{"9":{"index":5,"ending":true},"0":{"index":2,"active":true,"step":1}},
		"regions":{"9":{"rings":7,"caches":5,"cleared":3}}}
	var data={"version":2,"level":120,"xp":324,"credits":73,"kills":102,"cores":8,
		"gear":inventory,"claimed":["chronicle/9/4","anneau-2"],"artifacts":[0,3,9],
		"journeys":archive.journeys,"regions":archive.regions}
	for k in data: old.set_value("rpg",k,data[k])
	assert(old.save(TEST_SAVE)==OK)
	var migrated=read_save()
	assert(migrated.level==123 and migrated.xp==24)
	assert(migrated.archive==archive and migrated.regions.is_empty() and migrated.journeys.is_empty())
	for key in ["credits","cores","kills","gear","artifacts","claimed"]:
		assert(migrated.get(key)==data[key])
	assert(migrated.legacy_rank==120)
	assert(migrated.max_hp()>=340+3*12 and migrated.neox_hp()>=180+2*12)
	assert(migrated.max_stamina()>=200+12)
	assert(migrated.save_profile())
	var disk=ConfigFile.new()
	assert(disk.load(TEST_SAVE)==OK and disk.get_value("rpg","version")==4)
	# Also cover an existing 0.1.21 profile with a converted archive.
	disk.set_value("rpg","version",3)
	disk.erase_section_key("rpg","legacy_rank")
	assert(disk.save(TEST_SAVE)==OK)
	var interim=read_save()
	assert(interim.legacy_rank==123 and interim.max_hp()>=migrated.max_hp())
	assert(interim.save_profile())
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.rpg=read_save()
	assert(g.rpg.level==123 and g.rpg.xp==24 and g.rpg.archive==archive)
	g.expedition(9)
	for i in range(5): await physics_frame
	var j=g.logbook
	assert(g.level_badge.text=="NIVEAU 123")
	assert(j.index==0 and not j.started and j.seal and j.npc.is_visible_in_tree())
	assert(j.navigator.is_visible_in_tree() and j.navigator.metres==17 and j.navigator.beam.visible)
	assert(j.current().npc in j.navigator.order and j.target==g.valley.site(0))
	var humans=0
	var animals=0
	for actor in g.valley.population.actors:
		if not actor.node.is_visible_in_tree(): continue
		assert(not actor.node.find_children("*","MeshInstance3D",true,false).is_empty())
		if actor.human: humans+=1
		else: animals+=1
	assert(humans>0 and animals>0)
	var probes=0
	for z in range(3,-145,-3):
		var query=PhysicsRayQueryParameters3D.create(Vector3(0,1,z),Vector3(0,-1,z),1)
		var hit=g.world.get_world_3d().direct_space_state.intersect_ray(query)
		assert(not hit.is_empty() and absf(hit.position.y)<.01 and hit.normal.y>.99)
		probes+=1
	assert(probes==50)
	g.player.position=j.hub+Vector3(0,.1,1.8)
	j.begin()
	var resume=read_save()
	assert(resume.journey(9).active and resume.journey(9).index==0)
	assert(resume.archive==archive and resume.level==123 and resume.xp==24)
	for key in ["credits","cores","kills","gear","artifacts","claimed"]:
		assert(resume.get(key)==data[key])
	g.clear_game()
	await process_frame
	print("KAYRO_SURFACE_OK 123 + 24 XP, ",humans," habitants, ",animals," animaux, ",probes," rayons")
	quit()
