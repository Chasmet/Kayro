extends Node
# Direct local duel. Only the host resolves hits and transmits health.
const PORT = 27843
var g
var peer
var host = false
var other = 0
var status
var avatar
var model
var animator
var goal = Vector3.ZERO
var enemy_hp = 100
var dodging = false
var delay = 0.0
var silence = 0.0
var cooldown = 0.0
var ended = false
var ready_remote = false

func lobby(game):
	g = game
	var col = g.menu_page("DUEL  ·  1 CONTRE 1")
	col.add_child(g.text_label("Deux appareils sur le même Wi-Fi.\nMême force, aucun gain ou perte en campagne.",23))
	var ips = []
	for ip in IP.get_local_addresses():
		if ip.contains(":") or ip.begins_with("127."): continue
		ips.append(ip)
	col.add_child(g.text_label("Mon IP  ·  "+"  /  ".join(ips),21))
	col.add_child(g.button("HÉBERGER",connect_game.bind("")))
	var ip_field = LineEdit.new()
	ip_field.placeholder_text = "Adresse IPv4 de l’hôte"
	ip_field.custom_minimum_size.y = 82
	ip_field.add_theme_font_size_override("font_size",28)
	col.add_child(ip_field)
	col.add_child(g.button("REJOINDRE",func():
		var ip = ip_field.text.strip_edges()
		if ip.is_valid_ip_address() and not ip.contains(":"): connect_game(ip)
		else: status.text = "Saisis une adresse IPv4 valide."))
	status = g.text_label("L’hôte communique son IP au deuxième joueur.",22)
	col.add_child(status)
	col.add_child(g.button("RETOUR",g.show_menu))

func connect_game(ip):
	if peer: peer.close()
	host = ip==""
	peer = ENetMultiplayerPeer.new()
	var result = peer.create_server(PORT,1) if host else peer.create_client(ip,PORT)
	if result!=OK:
		peer = null
		status.text = "Réseau indisponible · réessaie."
		return
	silence = 0
	status.text = "En attente du deuxième joueur…" if host else "Connexion…"
	peer.peer_connected.connect(begin)
	peer.peer_disconnected.connect(func(id):
		if id==other and not ended: finish("Connexion perdue"))

func shutdown():
	if peer: peer.close()
	peer = null
	queue_free()

func begin(id):
	if other: return
	other = id
	g.clear_game()
	g.campaign = g.rpg
	g.rpg = g.RPG.new()
	g.chapter = 0
	g.world = Node3D.new()
	g.add_child(g.world)
	g.camera = Camera3D.new()
	g.world.add_child(g.camera)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55,35,0)
	g.world.add_child(sun)
	var env = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("101e39")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("b0c6ec")
	g.world.add_child(env)
	g.box(g.world,Vector3(0,-.5,0),Vector3(22,1,22),Color("254061"),true)
	for i in range(-5,6):
		for axis in [0,1]:
			var rail = abs(i)==5
			var line = g.box(g.world,Vector3.ZERO,Vector3(20,.04,.055),Color("ffad48" if rail else "398db3"),false,true)
			line.rotation.y = axis*PI/2
			line.position = Vector3(0,0,i*2).rotated(Vector3.UP,line.rotation.y)
	for i in range(16):
		var pos = Vector3(15,0,0).rotated(Vector3.UP,i*PI/8)
		g.box(g.world,pos,Vector3(.32,8+i%4,.32),Color("338ab0"),false,true)
	g.checkpoint = Vector3(0,.1,4 if host else -4)
	g.orbit = 0 if host else PI
	g.facing = Vector3.FORWARD if host else Vector3.BACK
	g.wave = 0
	g.hp = 100
	g.stamina = g.rpg.max_stamina()
	g.jumps = 0
	g.attack_timer = 0
	g.dodge_timer = 0
	g.invuln = 0
	g.build_player()
	g.visual.rotation.y = PI if host else 0
	avatar = Node3D.new()
	g.world.add_child(avatar)
	goal = -g.checkpoint
	avatar.position = goal
	model = g.attach_model(avatar,g.hero_scene,Color.ORANGE)
	g.normalize_visual(model,1.8)
	animator = g.find_anim(model)
	var tag = Label3D.new()
	tag.text = "ADVERSAIRE"
	tag.modulate = Color("ffbf64")
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position.y = 2.2
	avatar.add_child(tag)
	g.build_hud()
	g.hud.text = "ARÈNE  ·  WI-FI"
	g.notify("Connexion à l’arène…",3)
	silence = 0
	send_state()

func send(data,reliable=false):
	peer.set_target_peer(other)
	peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE if reliable else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED
	peer.put_packet(JSON.stringify(data).to_utf8_buffer())

func send_state():
	var v = g.player.position
	var clip = g.anim.current_animation if g.anim else ""
	send([v.x,v.y,v.z,g.visual.rotation.y,g.dodge_timer>0,clip,g.hp,enemy_hp],ended)

func _process(dt):
	if not peer: return
	if ended:
		if peer.get_connection_status()!=MultiplayerPeer.CONNECTION_DISCONNECTED: peer.poll()
		return
	silence += dt
	cooldown = maxf(0,cooldown-dt)
	if peer.get_connection_status()!=MultiplayerPeer.CONNECTION_DISCONNECTED: peer.poll()
	if ended: return
	if peer.get_connection_status()==MultiplayerPeer.CONNECTION_DISCONNECTED or (silence>12 and (other or not host)):
		peer.close()
		peer = null
		if other: finish("Connexion perdue")
		else: status.text = "Connexion impossible. Vérifie le Wi-Fi et l’IP."
		return
	if not other: return
	delay -= dt
	if delay<=0:
		delay = .05
		send_state()
	for i in range(mini(64,peer.get_available_packet_count())):
		if ended: break
		var sender = peer.get_packet_peer()
		var packet = peer.get_packet()
		if sender!=other or packet.size()>512: continue
		var data = JSON.parse_string(packet.get_string_from_utf8())
		if not data is Array: continue
		if data.size()==1 and host and ready_remote and data[0] is bool and cooldown<=0:
			cooldown = .24
			resolve(false,data[0])
		if data.size()!=8 or not data[4] is bool or not data[5] is String: continue
		var valid = true
		for k in [0,1,2,3,6,7]:
			if not data[k] is float or not is_finite(data[k]): valid = false
		if not valid: continue
		silence = 0
		if not ready_remote:
			ready_remote = true
			g.active = true
			g.notify("Duel · Combattez !",2)
		goal = Vector3(data[0],data[1],data[2]).clamp(Vector3(-10,0,-10),Vector3(10,6,10))
		model.rotation.y = data[3]
		dodging = data[4]
		if data[5]!="": g.play_clip(animator,data[5])
		if not host:
			enemy_hp = clampi(int(data[6]),0,enemy_hp)
			g.hp = clampi(int(data[7]),0,g.hp)
			check_end()

func frame(dt):
	g.player.position = g.player.position.clamp(Vector3(-10,0,-10),Vector3(10,6,10))
	avatar.position = avatar.position.lerp(goal,minf(1,dt*18))
	g.level_badge.text = "DUEL 1V1"
	g.set_rpg_meter("vie","MOI  ·  %d PV" % g.hp,g.hp,100)
	g.set_rpg_meter("xp","RIVAL  ·  %d PV" % enemy_hp,enemy_hp,100)
	g.set_rpg_meter("neox","DISTANCE  ·  %.1f m" % goal.distance_to(g.player.position),goal.distance_to(g.player.position),28)

func strike(punch):
	if host: resolve(true,punch)
	else: send([punch],true)

func resolve(local,punch):
	var diff = goal-g.player.position
	if not local: diff = -diff
	if absf(diff.y)>1.9: return
	diff.y = 0
	var facing = g.facing if local else Vector3.BACK.rotated(Vector3.UP,model.rotation.y)
	if diff.length()>(2.4 if punch else 3.0) or (diff.length()>.5 and facing.dot(diff.normalized())<-.15): return
	var damage = 18 if punch else 26
	if local and not dodging: enemy_hp = maxi(0,enemy_hp-damage)
	if not local and g.dodge_timer<=0: g.hp = maxi(0,g.hp-damage)
	check_end()
	send_state()

func check_end():
	if g.hp<=0 or enemy_hp<=0: finish("VICTOIRE" if g.hp>0 else "DÉFAITE")

func finish(result):
	ended = true
	g.active = false
	g.controls.set_process_input(false)
	g.message.text = result+"  ·  Retour avec MENU"
	g.hud.text = result
	frame(0)
