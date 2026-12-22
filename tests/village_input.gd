extends SceneTree
var g
func _initialize():
	call_deferred("start")
func tap(control):
	var pt=control.get_global_rect().get_center()
	print("TAP ",control.text," ",pt)
	for press in [true,false]:
		var e=InputEventMouseButton.new()
		e.pressed=press
		e.position=pt
		e.global_position=pt
		e.button_index=MOUSE_BUTTON_LEFT
		root.push_input(e,true)
		if press:
			for held in range(10): await physics_frame
		await process_frame
func find_button(node,name):
	if node is Button and node.text==name: return node
	for child in node.get_children():
		var b=find_button(child,name)
		if b: return b
	return null
func go(to):
	for tick in range(1200):
		var d=to-g.player.position
		d.y=0
		if d.length()<1.25: break
		g.move_touch=Vector2(d.x,d.z).normalized()
		await physics_frame
	g.move_touch=Vector2.ZERO
	for i in range(10): await physics_frame
	print("WALK ",g.player.position," to ",to)
	assert(g.player.position.distance_to(to)<1.8)
func start():
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.rpg=g.RPG.new()
	g.rpg.profile_path="user://village_ui_test.cfg"
	await process_frame
	g.expedition(0)
	for i in range(18): await physics_frame
	var j=g.logbook
	await tap(g.journal_button)
	assert(j.overlay)
	await tap(find_button(j.overlay,"REPRENDRE"))
	await go(j.hub)
	await tap(j.action)
	assert(j.overlay)
	await tap(find_button(j.overlay,"COMMENCER"))
	assert(j.started)
	for i in [2,0,1]:
		await go(j.markers[i].global_position)
		await tap(j.action)
	assert(j.index==1 and j.overlay)
	await tap(find_button(j.overlay,"REPRENDRE"))
	g.show_menu()
	await process_frame
	g.expedition(0)
	assert(g.logbook.index==1 and g.rpg.credits==12)
	print("KAYRO_UI_WALK_OK")
	g.clear_game()
	await process_frame
	quit()
