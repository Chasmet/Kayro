extends RefCounted

const Locale = preload("res://scripts/localization.gd")

const BOOK = preload("res://scripts/chronicles.gd")
var places: Array
const COUNTS = {"collect":3,"rescue":2,"guard":3,"hunt":3,"signal":3,"explore":2,"escort":2}
const VERBS = {"collect":"Ramasser","rescue":"Briser le verrou","signal":"Accorder","explore":"Examiner","escort":"Valider l’étape"}
const ORDERS = [[1,2,0],[2,0,1],[0,2,1],[2,1,0],[1,0,2]]
const GOLD = Color("ffce79")
const MINT = Color("72f5d6")
var navigator = preload("res://scripts/navigation.gd").new()
var earned = false
var greets = false
var voiced_greeting = false
var g
var story: Dictionary
var index = 0
var step = 0
var collected = 0
var hits = 0
var started = false
var guide = ""
var action: Button
var overlay
var hub: Vector3
var npc
var npc_anim
var markers = []
var signs = []
var signal_order
var group
var seal
var cell
var time = 0.0
var near_item = -1
var target: Vector3
var next_ui = 0.0
var route_map = preload("res://scripts/route_map.gd")

func setup(game):
	g = game
	places = g.valley.Atlas.PLACES[g.chapter]
	story = BOOK.STORIES[g.chapter]
	var record = g.rpg.journey(g.chapter)
	index = record.index
	started = record.active
	step = record.step
	collected = record.mask
	hits = record.hits
	g.journal_button.show()
	navigator.mount(g)
	action = g.button("",interact)
	action.add_theme_font_size_override("font_size",23)
	action.hide()
	action.custom_minimum_size = Vector2(0,66)
	g.ui.get_child(0).add_child(action)
	action.set_anchors_preset(Control.PRESET_CENTER)
	action.offset_left = -212
	action.offset_right = 212
	action.offset_top = 12
	action.offset_bottom = 80
	g.controls.protected_controls.append(action)
	if index<5:
		seal = g.box(g.world,Vector3(0,3.8,4.0),Vector3(15,8,.22),Color("192739"),true)
		for j in range(5):
			g.box(seal,Vector3((j-2)*2.65,0,.16),Vector3(.085,7,.13),GOLD,false,true)
		signpost(seal,"SCEAU DE L’AURORE",Vector3(0,-1,.29),GOLD)
	for i in range(index): restore_site(i)
	if (started or index>0) and not record.ending:
		var place = g.valley.site(index if started else index-1)
		g.checkpoint = place+Vector3(0,.35,2.1)
		g.player.position = g.checkpoint
		g.car.position = place+Vector3(3.2,.14,0)
		g.car_spawn = g.car.position
	rebuild()
	restore_route()
	refresh_navigation()
	if index<5 and not started:
		g.notify(current().npc+" t’attend. Approche-toi à pied pour lui parler.",4)
	elif index<5: g.notify("Mission reprise   ·   "+Locale.t(current().name),3)

# Track relic IDs rather than their collection order. A lost fight restarts its wave.
func save_route():
	var masks = [0,0]
	for k in range(3):
		if not g.valley.caches[k].visible: masks[0] |= 1<<k
		if not g.realm.pickups[k].visible: masks[1] |= 1<<k
	g.rpg.regions[str(g.chapter)] = {"caches":masks[0],"rings":masks[1],"cleared":3-g.arena_gates.size()}
	if not g.rpg.save_profile(): g.notify("Sauvegarde du parcours indisponible",3)

func restore_route():
	var route = g.rpg.regions.get(str(g.chapter),{})
	if not route is Dictionary: return
	for k in range(3):
		if int(route.get("caches",0)) & (1<<k):
			g.valley.caches[k].hide()
			g.valley.found+=1
		if int(route.get("rings",0)) & (1<<k):
			g.realm.pickups[k].hide()
			g.realm.collected+=1
	var cleared = clampi(int(route.get("cleared",0)),0,3)
	if index<5 or cleared==0: return
	for number in range(1,cleared+1):
		g.arena_gates[number].queue_free()
		g.arena_gates.erase(number)
	g.wave=cleared
	g.checkpoint=Vector3(0,.3,[-30,-60,-94][cleared-1])
	g.player.position=g.checkpoint
	g.valley.stage=2

func current():
	return story.quests[index]

func save():
	g.rpg.journeys[str(g.chapter)] = {"index":index,"active":started,"step":step,"hits":hits,"mask":collected}
	if not g.rpg.save_profile(): g.notify("Écriture impossible • progression en mémoire",4)

func signpost(parent,words,offset,color):
	var sign = Label3D.new()
	parent.add_child(sign)
	sign.position = offset
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.font_size = 42
	sign.outline_size = 11
	sign.pixel_size = .008
	sign.modulate = color
	sign.text = words
	sign.visibility_range_end = 24
	signs.append(sign)
	return sign

func restore_site(id):
	var p = g.valley.site(id)
	var lamp = g.realm.ring(g,p+Vector3(0,3,0),.78,MINT)
	lamp.visibility_range_end = 55
	signpost(lamp,"✓  "+story.quests[id].npc,Vector3(0,0,-1.08),MINT)
	if is_instance_valid(seal):
		seal.get_child(2+id).get_child(0).material_override = g.mat(MINT,true)

func rebuild():
	if is_instance_valid(group):
		group.hide()
		group.queue_free()
	greets = false
	voiced_greeting = false
	markers.clear()
	action.hide()
	near_item = -1
	if index==5:
		if is_instance_valid(seal): seal.queue_free()
		guide = "Sceau ouvert · Direction les arènes"
		return
	hub = g.valley.site(index)
	var q = current()
	signal_order = ORDERS[(g.chapter+index)%5]
	step = clampi(step,0,COUNTS[q.kind])
	group = Node3D.new()
	g.world.add_child(group)
	group.position = hub
	npc = Node3D.new()
	group.add_child(npc)
	var actor = g.hero_scene.instantiate()
	npc.add_child(actor)
	g.normalize_visual(actor,1.67+index*.034)
	# Keep the crew opaque and lit, including the original face and suit details.
	var dyes = ["45d8b8","f1bb59","a891e7","79b7ee","f78b59","dee8f4"]
	var dye = Color(dyes[q.npc.hash()%dyes.size()])
	var suit = Shader.new()
	suit.code = """
shader_type spatial;
uniform sampler2D uniform_map : source_color, filter_linear_mipmap;
uniform vec3 uniform_color : source_color;
void fragment() {
	vec3 original = texture(uniform_map,UV).rgb;
	float mask = smoothstep(.024,.20,original.r-max(original.g,original.b));
	vec3 dyed = uniform_color*(.08+original.r*1.23);
	ALBEDO = mix(original,dyed,mask);
	ROUGHNESS = .64;
}
"""
	for part in actor.find_children("*","MeshInstance3D",true,false):
		part.visibility_range_end = 63
		for surface in range(part.mesh.get_surface_count()):
			var mat = part.get_active_material(surface)
			if mat is StandardMaterial3D and mat.albedo_texture:
				var cloth = ShaderMaterial.new()
				cloth.shader = suit
				cloth.set_shader_parameter("uniform_map",mat.albedo_texture)
				cloth.set_shader_parameter("uniform_color",dye)
				part.set_surface_override_material(surface,cloth)
	npc_anim = g.find_anim(actor)
	g.play_first_clip(npc_anim,["kneel","idle"] if q.kind=="rescue" else ["idle"])
	var tag = signpost(npc,q.npc.to_upper(),Vector3.UP*2.15,GOLD)
	tag.font_size = 51
	tag.visibility_range_end = 36
	if q.kind=="rescue":
		cell = Node3D.new()
		group.add_child(cell)
		for k in range(9):
			var a = TAU*k/9
			g.box(cell,Vector3(cos(a),1,sin(a)),Vector3(.04,2,.04),Color("ff836d"),false,true)
	if not started: return
	if q.kind in ["hunt","guard"]:
		for i in range(step,3):
			var a = TAU*i/3+g.chapter*.34
			g.make_mob(hub+Vector3(4.5*cos(a),.18,4.5*sin(a)),false,i)
			var m = g.mobs.back()
			m.merge({"quest":true,"defend":q.kind=="guard","hits":0,"ward":hub})
			m.cooldown += 1.0
			m.bounds = Rect2(hub.x-10,hub.z-10,20,20)
		return
	for i in range(COUNTS[q.kind]):
		var a = TAU*i/COUNTS[q.kind]+index*.58+g.chapter*.28
		var point = Node3D.new()
		group.add_child(point)
		point.position = Vector3(4.25*cos(a),0,4.25*sin(a))
		# Fieldwork extends along the cleared approaches, beyond the briefing site.
		if q.kind in ["explore","collect","escort"]:
			var distance = [5.0,12.0,18.0][i]
			if hub.x!=0:
				point.position = Vector3(-signf(hub.x)*distance,0,0)
			else:
				point.position = Vector3((-1 if i%2 else 1)*3.1,0,-distance if i<2 else 10.0)
			var pos = point.global_position
			point.position.y = g.valley.height(pos.x,pos.z)-hub.y
		var core: Mesh
		match q.kind:
			"signal","escort","rescue":
				core=TorusMesh.new()
				core.inner_radius=.31
				core.outer_radius=.39
				core.rings=18
				core.ring_segments=6
			"collect":
				core=BoxMesh.new()
				core.size=Vector3(.45,.32,.12)
			_:
				core=PrismMesh.new()
				core.size=Vector3(.34,.72,.34)
		var visual = g.mesh(point,core,Vector3.UP*.94,g.mat(GOLD,true))
		visual.visibility_range_end=50
		if q.kind in ["signal","rescue"]:
			visual.rotation.x=PI*.5
			g.box(point,Vector3.UP*.5,Vector3(.22,1,.22),Color("23435d"))
			g.box(point,Vector3.UP*.98,Vector3(.16,.16,.16),MINT,false,true)
		if q.kind=="escort": g.box(point,Vector3.UP*.44,Vector3(.08,.86,.08),MINT,false,true)
		var title = Locale.t(q.item)
		if q.kind=="signal": title = "Balise "+str(i+1)
		if q.kind=="escort": title += " "+str(i+1)
		signpost(point,title,Vector3.UP*1.72,GOLD)
		markers.append(point)
		if q.kind=="signal": point.visible = signal_order.find(i)>=step
		elif q.kind=="escort": point.visible = i>=step
		else: point.visible = (collected & (1<<i))==0
	if q.kind=="escort" and step>0: npc.position = markers[step-1].position

func instruction():
	var q = current()
	match q.kind:
		"rescue": return Locale.t("Brise les deux verrous qui emprisonnent %s.") % q.npc
		"hunt": return Locale.t("Élimine les trois adversaires avec Néox.")
		"guard": return Locale.t("Protège %s des trois assaillants. Au dixième impact, il faudra recommencer.") % q.npc
		"signal": return Locale.t("Accorde les balises dans cet ordre  •  %d → %d → %d") % [signal_order[0]+1,signal_order[1]+1,signal_order[2]+1]
		"escort": return Locale.t("Marche avec %s jusqu’aux deux repères. Attends que l’escorte te rejoigne.") % q.npc
		"explore": return Locale.t("Examine les deux indices à proximité.")
		_: return Locale.t("Récupère les trois objets signalés autour du site.")

func begin():
	close_page()
	if started or index>=5 or g.player.position.distance_to(hub)>3.2 or g.car_mode!="": return
	started = true
	g.checkpoint = hub+Vector3(0,.4,2)
	save()
	rebuild()
	refresh_navigation()
	g.notify(instruction(),5)

func defeated():
	step = mini(3,step+1)
	# award_kill saves the kill and quest counter together.
	g.rpg.journeys[str(g.chapter)] = {"index":index,"active":true,"step":step,"hits":hits,"mask":collected}

func finish():
	var old_hp = g.rpg.max_hp()
	var old_pet = g.rpg.neox_hp()
	earned = g.rpg.reward_quest(g.chapter,index)
	if not earned and g.rpg.journey(g.chapter).index!=index+1: return
	if earned:
		g.hp = mini(g.rpg.max_hp(),g.hp+20+g.rpg.max_hp()-old_hp)
		g.stamina = g.rpg.max_stamina()
		if g.neox_recovery<=0: g.neox_life += g.rpg.neox_hp()-old_pet
	g.checkpoint = hub+Vector3(0,.35,2)
	g.refresh_rpg_meters()
	restore_site(index)
	index+=1
	collected=0
	started=false
	step=0
	hits=0
	g.score.play(5,12)
	rebuild()
	refresh_navigation()
	show_page("reward")

func interact():
	if not g.active or index>=5 or g.car_mode!="": return
	if not started:
		if g.player.position.distance_to(hub)<3.2: show_page("brief")
		return
	var q = current()
	if markers.is_empty() or step>=markers.size(): return
	var id = nearest()
	if id<0 or g.player.position.distance_to(markers[id].global_position)>2.35: return
	if q.kind=="signal" and id!=signal_order[step]:
		g.notify("Balise incorrecte • "+instruction(),4)
		g.score.play(4,-5)
		return
	if q.kind=="escort" and npc.global_position.distance_to(markers[id].global_position)>2.55:
		g.notify("Attends "+q.npc+" près du repère",2)
		return
	markers[id].hide()
	collected |= 1<<id
	step+=1
	g.score.play(5,step*2)
	action.hide()
	if step==COUNTS[q.kind]: finish()
	else:
		save()
		refresh_navigation()
		if q.kind=="escort": g.voice.ambient("escort",q.npc)

func nearest():
	var id = -1
	var d = INF
	for i in range(markers.size()):
		if not markers[i].visible: continue
		if current().kind=="escort" and i!=step: continue
		var dist = markers[i].global_position.distance_to(g.player.position)
		if dist<d:
			id = i
			d = dist
	return id

func tick(dt):
	next_ui -= dt
	if index>=5:
		if next_ui<=0: refresh_navigation()
		return
	var p = g.player.position
	if p.z<5.4 and g.wave==0:
		g.player.position = Vector3(0,.35,10)
		g.player.velocity = Vector3.ZERO
		g.notify("Sceau fermé • Termine les cinq missions",3)
	time+=dt
	var q = current()
	if started and q.kind=="guard":
		for m in g.mobs:
			if m.get("hits",0)>0:
				hits+=m.hits
				m.hits=0
				if hits>=10:
					for foe in g.mobs: foe.body.queue_free()
					g.mobs.clear()
					step=0
					hits=0
					started=false
					save()
					rebuild()
					refresh_navigation()
					g.notify("Protection rompue • Reparle à "+q.npc,4)
					g.voice.ambient("danger",q.npc)
					return
				save()
	if started and step>=COUNTS[q.kind]:
		finish()
		return
	var dist = p.distance_to(hub)
	if dist<42:
		var face = p-npc.global_position
		face.y=0
		if face.length()>.02: npc.rotation.y = atan2(face.x,face.z)
		if not started and not voiced_greeting and dist<5.5 and g.car_mode=="":
			if g.voice.ambient("greet_0",q.npc): voiced_greeting = true
		if not started and not greets and dist<19.0 and q.kind!="rescue":
			g.play_first_clip(npc_anim,["wave","look"])
			greets=true
		elif npc_anim and not npc_anim.is_playing():
			g.play_first_clip(npc_anim,["defend","idle"] if q.kind=="guard" and started else ["idle"])
		if started and q.kind=="escort":
			var walk = face.length()>1.1 and dist<22.0
			if walk:
				var follow = markers[step].position-npc.position
				follow.y=0
				if follow.length()>.1:
					var advance = minf(dt*3.1,follow.length())
					var forward = follow.normalized()
					if face.dot(forward)>1.0:
						npc.position+=forward*advance
						npc.position.y=g.valley.height(npc.global_position.x,npc.global_position.z)-hub.y
						npc.rotation.y=atan2(forward.x,forward.z)
					else: walk=false
				else: walk=false
			g.play_first_clip(npc_anim,["walk","run"] if walk else ["idle"])
		for point in markers:
			point.get_child(0).rotation.y+=dt*1.6
			point.get_child(0).position.y = .94+.09*sin(time*3)
	if next_ui<=0: refresh_navigation()

func nearest_foe():
	var dist = INF
	var choice = null
	for m in g.mobs:
		if m.hp<=0 or not is_instance_valid(m.body): continue
		var candidate = m.body.position.distance_squared_to(g.player.position)
		if candidate<dist:
			choice=m
			dist=candidate
	return choice

func aim(destination,caption,order,hostile=false,ready_here=false):
	target = destination
	navigator.aim(g,target,caption,order,hostile,ready_here)
	guide = "%s   ·   %d m" % [order,navigator.metres]

# The journal marks the destination. On long journeys the compass steers
# through the mouth of a cave and along a cleared trail before the last turn.
func follow_path(destination,caption,order):
	var p=g.player.position
	var v=g.valley
	var dz=destination.z-p.z
	if absf(dz)<2.1 or (absf(dz)<23 and absf(p.x-destination.x)<5.4):
		aim(destination,caption,order)
		return
	var route=1 if absf(p.x-v.path_x(p.z,1))<absf(p.x-v.path_x(p.z,-1)) else -1
	if v.distance_path(p.x,p.z)>4.8:
		for site in v.sites:
			if site.x==0 or absf(p.z-site.z)>7.8 or p.x*site.x<0: continue
			var x=v.path_x(site.z,route)
			aim(destination,caption,order)
			var turn=Vector3(x-p.x,0,site.z-p.z).rotated(Vector3.UP,-g.orbit)
			navigator.heading=atan2(turn.x,-turn.z)
			return
	var next_z=p.z+signf(dz)*minf(6.7,absf(dz))
	var trail=v.path_x(next_z,route)
	if absf(next_z-destination.z)<.01 and absf(trail-p.x)<3 and absf(dz)<3.1:
		aim(destination,caption,order)
		return
	aim(destination,caption,order)
	# Keep the marker and distance on the actual character, aim the arrow
	# separately so a winding descent never points into the nearby cliff.
	var delta=Vector3(trail-p.x,0,next_z-p.z).rotated(Vector3.UP,-g.orbit)
	navigator.heading=atan2(delta.x,-delta.z)

func navigate_arena():
	var p = g.player.position
	var name = ("le " if g.chapter==0 else "")+g.CHAPTERS[g.chapter][4]
	if g.boss_defeated:
		aim(Vector3(0,0,-134),"Fragment obtenu","Traverse le portail")
		return
	var foe = nearest_foe()
	if foe!=null:
		if foe.boss and g.chapter==9 and g.realm.collected<3 and foe.guardian.phase>=1:
			for ring in g.realm.pickups:
				if ring.visible and ring.position.z< -116:
					aim(Vector3(ring.position.x,0,ring.position.z),"Bouclier de Varkhan","Traverse les anneaux  %d/3" % g.realm.collected)
					return
		if foe.boss:
			aim(foe.body.position,"Gardien  /  Niveau %d" % foe.level,"Affronte "+name,true)
		else:
			aim(foe.body.position,"Arène %d sur 3" % g.wave,"Élimine les adversaires  ·  %d" % g.mobs.size(),true)
		return
	if p.z>6:
		follow_path(Vector3(0,0,4),"Cinq missions accomplies","Franchis la porte des arènes" if g.car_mode=="" else "Rejoins la porte et descends")
		return
	var next = mini(8,g.wave*2+2)
	var across = g.platforms[next-1]
	if p.z>across.z+2.7:
		aim(across,"Vers "+name if next==8 else "Vers l’arène %d" % (g.wave+1),"Suis le sentier")
	elif g.wave>=1 and g.wave<=3 and g.realm.pickups[g.wave-1].visible and p.z>=across.z-1:
		aim(across,"Anneau %d sur 3" % g.wave,"Traverse l’anneau lumineux")
	else:
		aim(g.platforms[next],"Dernière arène" if next==8 else "Arène %d sur 3" % (g.wave+1),"Rejoins "+name if next==8 else "Avance jusqu’au combat")

func refresh_navigation():
	next_ui = .065
	# Cap the angular size in every camera. A name near the lens used to
	# hide both the quest giver and the hands of the player.
	for i in range(signs.size()-1,-1,-1):
		var sign=signs[i]
		if not is_instance_valid(sign):
			signs.remove_at(i)
			continue
		var distance=g.camera.global_position.distance_to(sign.global_position)
		sign.visible=distance>1.45
		sign.pixel_size=clampf(distance*.00050,.00075,.008)

	if index>=5:
		action.hide()
		navigate_arena()
		return
	var p = g.player.position
	var q = current()
	var dist = p.distance_to(hub)
	if npc_anim: npc_anim.active = dist<58
	var title = "%d/5   ·   %s" % [index+1,Locale.t(q.name)]
	var walking = g.car_mode==""
	if not started:
		var order = "Parle à "+q.npc+"  ·  "+places[index]
		if not walking and dist<7.0: order = "Descends pour parler à "+q.npc
		action.visible = walking and dist<3.2
		if action.visible:
			action.text = Locale.t("Dialoguer")+"  ·  "+q.npc
			order = "Touche « Dialoguer »"
		if dist>20: follow_path(hub,title,order)
		else: aim(hub,title,order,false,action.visible)
		return
	var order = Locale.t(BOOK.TASKS[g.chapter][index])
	if markers.is_empty():
		action.hide()
		var foe = nearest_foe()
		order += "  %d/3" % step
		if q.kind=="guard": title += "  ·  Intégrité %d %%" % (100-hits*10)
		aim(foe.body.position if foe else hub,title,order,true)
		return
	near_item = nearest()
	var id = signal_order[step] if q.kind=="signal" else near_item
	if id<0 or id>=markers.size(): return
	var goal = markers[id].global_position
	var close = goal.distance_to(p)<=2.35
	if q.kind=="signal":
		order = "Active la balise %d  ·  %d/3" % [id+1,step]
	else: order += "  %d/%d" % [step,markers.size()]
	action.visible = walking and close
	if not walking and dist<24: order = Locale.t("Descends du véhicule")
	elif action.visible:
		if q.kind=="escort" and npc.global_position.distance_to(goal)>2.55:
			action.hide()
			order = Locale.t("Attends %s au repère") % q.npc
		else:
			action.text = Locale.t(VERBS[q.kind])+"  ·  "+Locale.t(q.item)
			if q.kind=="signal": action.text = Locale.t("Activer la balise %d") % (id+1)
	aim(goal,title,order,false,action.visible)

func paragraph(parent,words,size,color=Color("e3eaf5")):
	var line = g.text_label(words,size)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	line.language = g.voice.language
	line.text_direction = Control.TEXT_DIRECTION_AUTO
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.modulate = color
	line.add_theme_constant_override("outline_size",0)
	line.add_theme_constant_override("line_spacing",4)
	parent.add_child(line)
	return line

func reward_text(i,just_finished=false):
	if (just_finished and not earned) or (not just_finished and g.rpg.claimed.has("sols/%d/%d" % [g.chapter,i])):
		return "Récompense déjà obtenue"
	var text = "+%d XP   ·   +%d crédits   ·   +20 PV" % [g.rpg.quest_xp(g.chapter,i),12+3*i]
	if i==4: text+="\n+1 noyau   ·   "+story.gear+"   ·   "+g.RPG.BONUSES[g.chapter%5]
	return text

func voice_key(number: int,field: String) -> String:
	return g.voice.story_key(g.chapter,number,field)

func spoken(number: int,field: String,fallback: String) -> String:
	return g.voice.text(voice_key(number,field),fallback)

func page_voice_keys(mode: String) -> Array:
	if mode=="brief":
		var keys = []
		if index==0: keys.append(voice_key(-1,"intro"))
		keys.append(voice_key(index,"line"))
		keys.append(voice_key(index,"reply"))
		return keys
	if mode=="reward" and index>0:
		return [voice_key(index-1,"done")]
	if mode=="journal":
		if index>=5 and g.rpg.journey(g.chapter).ending:
			return [voice_key(-1,"ending")]
		if index<5 and started:
			return [voice_key(index,"line"),voice_key(index,"reply")]
		return [voice_key(-1,"intro")]
	return []

func show_page(mode):
	if is_instance_valid(overlay) or not g.active: return
	g.voice.stop()
	g.active=false
	g.move_touch=Vector2.ZERO
	g.sprinting=false
	g.cancel_attack()
	g.sync_stance_controls()
	g.controls.clear_held_input()
	g.controls.set_process_input(false)
	overlay = ColorRect.new()
	overlay.color=Color(.018,.04,.078,.96)
	g.ui.get_child(0).add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var outer = VBoxContainer.new()
	overlay.add_child(outer)
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer.offset_left=34
	outer.offset_right=-34
	outer.offset_top=54
	outer.offset_bottom=-52
	outer.add_theme_constant_override("separation",19)
	paragraph(outer,"AURORE    /    %02d    ·    %s    /    %d SUR 5" % [g.chapter+1,g.CHAPTERS[g.chapter][0].to_upper(),index],21,MINT)
	var scroll = ScrollContainer.new()
	scroll.follow_focus = true
	outer.add_child(scroll)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	var col=VBoxContainer.new()
	col.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation",16)
	scroll.add_child(col)
	if mode=="journal":
		paragraph(col,story.title,38,GOLD)
		paragraph(col,spoken(-1,"intro",story.intro),24)
		var chart = route_map.new()
		chart.custom_minimum_size = Vector2(0,270)
		chart.valley=g.valley
		chart.legend=places
		chart.progress=index
		chart.hero=g.player.position
		chart.vehicle=g.car.position
		chart.destination=target
		col.add_child(chart)
		paragraph(col,guide,23,GOLD)
		var local_life = g.valley.population.field_notes(g.player.position)
		if not local_life.is_empty():
			col.add_child(HSeparator.new())
			paragraph(col,"AUTOUR DE TOI   ·   30 m",20,MINT)
			paragraph(col,local_life,21)
			paragraph(col,"Accroupis-toi pour approcher les animaux sans les effrayer.",20,GOLD)
		for i in range(5):
			var entry = story.quests[i]
			col.add_child(HSeparator.new())
			var state = "ACCOMPLIE" if i<index else ("EN COURS" if started else "À REJOINDRE") if i==index else "À VENIR"
			paragraph(col,"%02d   %s   ·   %s" % [i+1,places[i].to_upper(),Locale.t(state)],19,MINT if i<index else GOLD if i==index else Color("94a8c0"))
			paragraph(col,entry.name,27)
			if i==index:
				if started:
					paragraph(col,entry.npc+" — "+spoken(i,"line",entry.line),22)
					paragraph(col,instruction()+"   (%d/%d)" % [step,COUNTS[entry.kind]],24,MINT)
				else:
					paragraph(col,"Rejoins "+entry.npc+" à pied et touche Dialoguer.",22)
				paragraph(col,reward_text(i),21,GOLD)
			elif i<index:
				paragraph(col,entry.npc+" — "+spoken(i,"done",entry.done),21)
		if index==5:
			paragraph(col,"Arènes ouvertes   ·   "+g.CHAPTERS[g.chapter][4]+"   ·   Niveau "+str(g.rpg.enemy_stats(g.chapter,4,0,true).level),23,MINT)
			if g.rpg.journey(g.chapter).ending: paragraph(col,spoken(-1,"ending",story.ending),22)
		paragraph(col,"Caches secrètes   ·   %d/3" % g.valley.found,21,GOLD)
	else:
		var number = index-1 if mode=="reward" else index
		var q = story.quests[number]
		paragraph(col,q.name,40,GOLD)
		if mode=="brief" and not index: paragraph(col,spoken(-1,"intro",story.intro),24)
		col.add_child(HSeparator.new())
		paragraph(col,q.npc.to_upper()+"    /    "+places[number],23,MINT)
		if mode=="reward":
			paragraph(col,spoken(number,"done",q.done),30)
			paragraph(col,"MISSION ACCOMPLIE",22,MINT)
			paragraph(col,reward_text(number,true),25,GOLD)
			paragraph(col,"Prochaine étape • "+(places[index]+" · "+current().npc if index<5 else "Le sceau est ouvert. Rejoins les arènes."),24)
		else:
			paragraph(col,spoken(number,"line",q.line),28)
			paragraph(col,"KAYRO",22,GOLD)
			paragraph(col,spoken(number,"reply",q.reply),26)
			col.add_child(HSeparator.new())
			paragraph(col,instruction(),25,MINT)
			paragraph(col,reward_text(number),22,GOLD)
	if not g.rpg.last_save_ok: paragraph(outer,"Sauvegarde impossible • progression en mémoire",21,GOLD)
	var buttons = HBoxContainer.new()
	outer.add_child(buttons)
	var replay = g.button("RÉÉCOUTER",func(): g.voice.play_keys(page_voice_keys(mode)))
	replay.name = "ReplayDialogue"
	replay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	replay.add_theme_font_size_override("font_size",23)
	buttons.add_child(replay)
	var cut = g.button("COUPER LA VOIX",g.voice.stop)
	cut.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cut.add_theme_font_size_override("font_size",23)
	buttons.add_child(cut)
	if mode!="journal": g.voice.play_keys(page_voice_keys(mode))
	if mode=="brief": outer.add_child(g.button("COMMENCER",begin))
	outer.add_child(g.button("FERMER" if mode=="brief" else "REPRENDRE",close_page))

func close_page():
	if not is_instance_valid(overlay): return
	g.voice.stop()
	overlay.queue_free()
	overlay=null
	g.controls.clear_held_input()
	g.controls.set_process_input(true)
	g.active=true
	next_ui=0
