extends SceneTree

func _initialize():
	call_deferred("test")

func test():
	var scene = load("res://scenes/main.tscn")
	var a = scene.instantiate()
	var b = scene.instantiate()
	for g in [a,b]:
		root.add_child(g)
		g.duel = preload("res://scripts/duel.gd").new()
		g.add_child(g.duel)
		g.duel.lobby(g)
		g.rpg.level=129
	a.duel.connect_game("")
	b.duel.connect_game("127.0.0.1")
	for i in range(500):
		await physics_frame
		if a.active and b.active: break
	assert(a.active and b.active)
	a.player.position.z=1
	b.player.position.z=-1
	await create_timer(.4).timeout
	assert(a.duel.goal.z==-1 and b.duel.goal.z==1)
	b.duel.strike(true)
	await create_timer(.4).timeout
	assert(a.hp==82 and b.duel.enemy_hp==82)
	for i in range(4):
		a.duel.strike(false)
		await create_timer(.35).timeout
	assert(b.hp==0 and b.duel.ended and a.duel.ended)
	a.show_menu()
	b.show_menu()
	assert(a.rpg.level==129 and b.rpg.level==129)
	print("DUEL_OK")
	quit()
