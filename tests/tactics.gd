extends SceneTree

const DT = 1.0/60
func _initialize():
	call_deferred("test")

func test():
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.start_chapter(0)
	g.set_physics_process(false)
	var center = Vector3(0,.04,-30)
	g.player.position = center+Vector3.RIGHT*3
	g.make_mob(center+Vector3.LEFT*2,false,0)
	g.make_mob(center+Vector3.LEFT*2+Vector3.BACK*3,false,1)
	var wing = g.mobs[0]
	var lead = g.mobs[1]
	var wall = g.box(g.world,center+Vector3.UP,Vector3(.32,2,1.9),Color.WHITE,true)
	for i in range(12):
		await physics_frame
		g.advance_mob(lead,DT)
		g.advance_mob(wing,DT)
	assert(wing.body.is_on_floor() and lead.body.is_on_floor())
	assert(lead.alerted and not wing.alerted)
	wing.cooldown = 0
	wing.sense_timer = 0
	g.advance_mob(wing,DT)
	assert(wing.state=="recherche" and wing.last_seen==g.player.position)
	assert(wing.windup==0 and not wing.warning.visible)
	# Hide both observers and verify they do not track through cover.
	var last = g.player.position
	var screen = g.box(g.world,center+Vector3.UP+Vector3.RIGHT,Vector3(.3,2,11),Color.WHITE,true)
	g.player.position.z-=1.4
	await physics_frame
	lead.sense_timer=0
	wing.sense_timer=0
	g.advance_mob(lead,DT)
	g.advance_mob(wing,DT)
	assert(not lead.alerted and not wing.alerted)
	assert(lead.last_seen==last and wing.last_seen==last)
	for i in range(130):
		await physics_frame
		g.advance_mob(lead,DT)
		g.advance_mob(wing,DT)
	assert(lead.memory<=0 and wing.memory<=0)
	assert(lead.state=="patrouille" and wing.state=="patrouille")
	screen.queue_free()
	wall.queue_free()
	await process_frame
	await physics_frame
	g.player.position=center
	lead.body.position=center+Vector3.RIGHT
	wing.body.position=center+Vector3.LEFT
	for m in g.mobs:
		m.cooldown=.95
		m.sense_timer=0
	for i in range(10):
		await physics_frame
		for m in g.mobs: g.advance_mob(m,DT)
	lead.cooldown=0
	wing.cooldown=0
	var life=g.hp
	g.advance_mob(lead,DT)
	g.advance_mob(wing,DT)
	assert(lead.windup>0 and lead.warning.visible and lead.focus=="Kayro")
	assert(wing.windup==0 and wing.state=="flanc" and not wing.warning.visible)
	assert(absf(wing.body.velocity.z)>.1)
	g.invuln=.45
	g.advance_mob(lead,.7)
	assert(g.hp==life and lead.recovering>0)
	g.advance_mob(wing,DT)
	assert(wing.windup==0)
	g.advance_mob(lead,.35)
	g.advance_mob(wing,DT)
	assert(wing.windup>0 and wing.focus=="Kayro")
	# A telegraph aimed at Kayro cannot redirect damage to Néox.
	var pet_hp = g.neox_life
	g.scout.body.position = center
	g.player.position = center+Vector3.BACK*4
	g.advance_mob(wing,.65)
	assert(g.neox_life==pet_hp)
	g.clear_game()
	await process_frame
	print("KAYRO_TACTICS_OK")
	quit()
