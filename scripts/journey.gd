extends RefCounted

const BOOK = preload("res://scripts/chronicles.gd")
var places: Array
const COUNTS = {"collect":3,"rescue":2,"guard":3,"hunt":3,"signal":3,"explore":2,"escort":2}
const VERBS = {"collect":"Ramasser","rescue":"Briser le verrou","signal":"Accorder","explore":"Examiner","escort":"Valider l’étape"}
const ORDERS = [[1,2,0],[2,0,1],[0,2,1],[2,1,0],[1,0,2]]
const GOLD = Color("ffce79")
const MINT = Color("72f5d6")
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
	g.notify(g.valley.Atlas.TITLES[g.chapter]+"   ·   "+("Journal mis à jour" if index else places[0]),4)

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
	return sign

func restore_site(id):
	var p = g.valley.site(id)
	var lamp = g.realm.ring(g,p+Vector3(0,3,0),.78,MINT)
	lamp.visibility_range_end = 55
	signpost(lamp,"✓  "+story.quests[id].npc,Vector3(0,0,-1.08),MINT)
	if is_instance_valid(seal):
		seal.get_child(2+id).get_child(0).material_override = g.mat(MINT,true)

func rebuild():
	if is_instance_valid(group): group.queue_free()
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
	# The crew appear as coloured transmissions through Kayro's gauntlet.
	var hologram = StandardMaterial3D.new()
	hologram.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hologram.albedo_color = MINT.lerp(g.CHAPTERS[g.chapter][2],.2*index)
	hologram.albedo_color.a = .56
	hologram.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hologram.rim_enabled = true
	for part in actor.find_children("*","MeshInstance3D",true,false):
		part.material_overlay = hologram
		part.visibility_range_end = 43
	npc_anim = g.find_anim(actor)
	g.play_first_clip(npc_anim,["idle"])
	signpost(npc,"◆  "+q.npc,Vector3.UP*2.28,GOLD)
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
		var title = q.item
		if q.kind=="signal": title = "Fréquence "+str(i+1)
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
		"rescue": return "Brise les deux verrous qui emprisonnent "+q.npc+"."
		"hunt": return "Élimine les trois adversaires avec Néox."
		"guard": return "Protège "+q.npc+" des trois assaillants. Au dixième impact, il faudra recommencer."
		"signal": return "Accorde les balises dans cet ordre  •  %d → %d → %d" % [signal_order[0]+1,signal_order[1]+1,signal_order[2]+1]
		"escort": return "Marche avec "+q.npc+" jusqu’aux deux repères. Attends que l’escorte te rejoigne."
		"explore": return "Examine les deux indices à proximité."
		_: return "Récupère les trois objets signalés autour du site."

func begin():
	close_page()
	if started or index>=5 or g.player.position.distance_to(hub)>3.2 or g.car_mode!="": return
	started = true
	g.checkpoint = hub+Vector3(0,.4,2)
	save()
	rebuild()
	g.notify(instruction(),5)

func defeated():
	step = mini(3,step+1)
	# award_kill saves the kill and quest counter together.
	g.rpg.journeys[str(g.chapter)] = {"index":index,"active":true,"step":step,"hits":hits,"mask":collected}

func finish():
	var old_hp = g.rpg.max_hp()
	var old_pet = g.rpg.neox_hp()
	if not g.rpg.reward_quest(g.chapter,index): return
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
		g.notify("Fréquence incorrecte • "+instruction(),4)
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
	else: save()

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
	if index>=5: return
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
					g.notify("Protection rompue • Reparle à "+q.npc,4)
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
	next_ui-=dt
	if next_ui>0: return
	next_ui=.10
	if npc_anim: npc_anim.active = dist<42
	target = hub
	var label = places[index]+" • "+q.npc
	var prompt = false
	var walking = g.car_mode==""
	if not started:
		if hub.x!=0 and absf(p.z-hub.z)>9 and absf(p.x-hub.x)>11:
			target = g.valley.point(g.valley.path_x(hub.z,signf(hub.x)),hub.z)
			label = "Vers "+places[index]+" • bifurcation"
		if index>0:
			var prior=g.valley.site(index-1)
			if absf(prior.x)>20 and absf(p.z-prior.z)<9 and absf(p.x-prior.x)<13:
				target=g.valley.point(g.valley.path_x(prior.z,signf(prior.x)),prior.z)
				label="Rejoins la piste"
		if walking and dist<3.2:
			action.text = "Dialoguer  ·  "+q.npc
			prompt = true
		elif dist<5 and not walking: label = "Descendre du véhicule"
	elif markers.is_empty():
		for m in g.mobs:
			if m.body.position.distance_to(p)<target.distance_to(p) or target==hub: target=m.body.position
		label = "Combat %d/3" % step
		if q.kind=="guard": label+=" · Protection %d %%" % (100-hits*10)
	else:
		near_item = nearest()
		var id = signal_order[step] if q.kind=="signal" else near_item
		if id<0: return
		target = markers[id].global_position
		label = "%s %d/%d" % [q.item,step,markers.size()]
		if q.kind=="signal": label="Fréquence %d · %d/3" % [id+1,step]
		if walking and markers[near_item].global_position.distance_to(p)<=2.35:
			action.text=VERBS[q.kind]
			if q.kind=="signal": action.text+=" · "+str(near_item+1)
			prompt = true
	action.visible = prompt
	if not walking and dist<7: label="Descendre du véhicule"
	var diff = (target-p).rotated(Vector3.UP,-g.orbit)
	var bearing = roundi(atan2(diff.x,-diff.z)*4/PI)
	var arrow = ["↑","↗","→","↘","↓","↙","←","↖"][posmod(bearing,8)]
	guide = "%d/5   %s   %s %d m" % [index+1,label,arrow,roundi(diff.length())]

func paragraph(parent,words,size,color=Color("e3eaf5")):
	var line = g.text_label(words,size)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.modulate = color
	line.add_theme_constant_override("outline_size",0)
	line.add_theme_constant_override("line_spacing",4)
	parent.add_child(line)
	return line

func reward_text(i):
	var text = "+%d XP   ·   +%d crédits   ·   +20 PV" % [g.rpg.quest_xp(g.chapter,i),12+3*i]
	if i==4: text+="\n+1 noyau   ·   "+story.gear+"   ·   "+g.RPG.BONUSES[g.chapter%5]
	return text

func show_page(mode):
	if is_instance_valid(overlay) or not g.active: return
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
	outer.add_child(scroll)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	var col=VBoxContainer.new()
	col.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation",16)
	scroll.add_child(col)
	if mode=="journal":
		paragraph(col,story.title,38,GOLD)
		paragraph(col,story.intro,24)
		var chart = route_map.new()
		chart.custom_minimum_size = Vector2(0,270)
		chart.valley=g.valley
		chart.legend=places
		chart.progress=index
		chart.hero=g.player.position
		chart.vehicle=g.car.position
		col.add_child(chart)
		if index<5: paragraph(col,guide,23,GOLD)
		for i in range(5):
			var entry = story.quests[i]
			col.add_child(HSeparator.new())
			var state = "ACCOMPLIE" if i<index else ("EN COURS" if started else "À REJOINDRE") if i==index else "À VENIR"
			paragraph(col,"%02d   %s   ·   %s" % [i+1,places[i].to_upper(),state],19,MINT if i<index else GOLD if i==index else Color("94a8c0"))
			paragraph(col,entry.name,27)
			if i==index:
				if started:
					paragraph(col,entry.npc+" — "+entry.line,22)
					paragraph(col,instruction()+"   (%d/%d)" % [step,COUNTS[entry.kind]],24,MINT)
				else:
					paragraph(col,"Rejoins "+entry.npc+" à pied et touche Dialoguer.",22)
				paragraph(col,reward_text(i),21,GOLD)
			elif i<index:
				paragraph(col,entry.npc+" — "+entry.done,21)
		if index==5:
			paragraph(col,"Arènes ouvertes   ·   "+g.CHAPTERS[g.chapter][4]+"   ·   Niveau "+str((g.chapter+1)*10),23,MINT)
			if g.rpg.journey(g.chapter).ending: paragraph(col,story.ending,22)
		paragraph(col,"Caches secrètes   ·   %d/3" % g.valley.found,21,GOLD)
	else:
		var number = index-1 if mode=="reward" else index
		var q = story.quests[number]
		paragraph(col,q.name,40,GOLD)
		if mode=="brief" and not index: paragraph(col,story.intro,24)
		col.add_child(HSeparator.new())
		paragraph(col,q.npc.to_upper()+"    /    "+places[number],23,MINT)
		if mode=="reward":
			paragraph(col,q.done,30)
			paragraph(col,"MISSION ACCOMPLIE",22,MINT)
			paragraph(col,reward_text(number),25,GOLD)
			paragraph(col,"Prochaine étape • "+(places[index]+" · "+current().npc if index<5 else "Le sceau est ouvert. Rejoins les arènes."),24)
		else:
			paragraph(col,q.line,28)
			paragraph(col,"KAYRO",22,GOLD)
			paragraph(col,q.reply,26)
			col.add_child(HSeparator.new())
			paragraph(col,instruction(),25,MINT)
			paragraph(col,reward_text(number),22,GOLD)
	if not g.rpg.last_save_ok: paragraph(outer,"Sauvegarde impossible • progression en mémoire",21,GOLD)
	if mode=="brief": outer.add_child(g.button("COMMENCER",begin))
	outer.add_child(g.button("PLUS TARD" if mode=="brief" else "REPRENDRE",close_page))

func close_page():
	if not is_instance_valid(overlay): return
	overlay.queue_free()
	overlay=null
	g.controls.clear_held_input()
	g.controls.set_process_input(true)
	g.active=true
	next_ui=0
