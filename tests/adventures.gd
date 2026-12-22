extends SceneTree

func _initialize():
	call_deferred("test")

func test():
	if OS.get_environment("KAYRO_ISOLATED_TEST") != "yes" or FileAccess.file_exists("user://kayro.cfg") or FileAccess.file_exists("user://kayro_rpg.cfg"):
		quit(2)
		return
	assert(not FileAccess.file_exists("user://adventures.cfg"))
	var legacy = preload("res://scripts/rpg.gd").new()
	legacy.level = 129
	legacy.credits = 678
	assert(legacy.save_profile())
	var cfg = ConfigFile.new()
	cfg.set_value("progress","unlocked",2)
	assert(cfg.save("user://kayro.cfg")==OK)
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	assert(g.rpg.level==129 and g.unlocked==2 and g.slots.current==1)
	g.slots.show(g,true)
	for i in range(2,11):
		assert(g.slots.start(g,i))
		assert(g.rpg.level==1 and g.unlocked==0 and g.rpg.credits==0)
		g.rpg.credits = 100*i
		assert(g.rpg.save_profile())
	assert(not g.slots.start(g,11))
	g.slots.show(g)
	g.slots.confirm(g,3,"Test")
	assert(g.slots.erase(g,3) and g.slots.current==10)
	assert(g.slots.start(g,3) and g.rpg.credits==0)
	assert(g.slots.start(g,1) and g.rpg.credits==678)
	assert(g.slots.erase(g,1))
	g.slots.boot(g,2)
	assert(not g.slots.exists(1) and g.slots.current==0)
	assert(g.slots.start(g,10) and g.rpg.credits==1000)
	g.expedition(0)
	g.save_now()
	g.show_menu()
	print("SLOTS_OK")
	quit()
