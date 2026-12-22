extends RefCounted

const RPG = preload("res://scripts/rpg.gd")
const INDEX = "user://adventures.cfg"
var current = 0
var warning = ""

func path(id):
	return "user://adventure_%02d.cfg" % id

func exists(id):
	return FileAccess.file_exists(path(id))

func select(id):
	var cfg = ConfigFile.new()
	cfg.set_value("slots","current",id)
	if cfg.save(INDEX+".tmp") != OK or DirAccess.rename_absolute(ProjectSettings.globalize_path(INDEX+".tmp"),ProjectSettings.globalize_path(INDEX)) != OK:
		warning = "Écriture impossible. Vérifie l’espace disponible."
		return false
	current = id
	return true

func read_slot(id):
	var cfg = ConfigFile.new()
	if cfg.load(path(id)) != OK or not cfg.has_section_key("rpg","level"): return null
	var p = RPG.new()
	p.profile_path = path(id)
	p.load_profile()
	return p

func boot(g,previous):
	var cfg = ConfigFile.new()
	if not FileAccess.file_exists(INDEX):
		# Keep both original files intact. The index prevents resurrection after deletion.
		if not exists(1) and (FileAccess.file_exists(RPG.PROFILE) or previous>0):
			if FileAccess.file_exists(RPG.PROFILE) and (cfg.load(RPG.PROFILE)!=OK or not cfg.has_section_key("rpg","level")):
				warning = "Ancienne partie illisible. Original conservé."
				return
			var p = RPG.new()
			p.load_profile(previous)
			p.unlocked = previous
			p.resume = previous
			p.profile_path = path(1)
			if not p.save_profile():
				warning = "Import impossible. Original conservé."
				return
		if not select(1 if exists(1) else 0): return
	elif cfg.load(INDEX)==OK:
		current = clampi(int(cfg.get_value("slots","current",0)),0,10)
	if current:
		var p = read_slot(current)
		if p:
			g.rpg = p
			g.unlocked = p.unlocked
		else:
			current = 0
			warning = "Partie illisible. Choisis un autre emplacement."

func start(g,id):
	if id<1 or id>10: return false
	var p
	if exists(id):
		p = read_slot(id)
		if not p:
			warning = "Partie illisible. Aucun écrasement."
			return false
	else:
		p = RPG.new()
		p.profile_path = path(id)
		if not p.save_profile():
			warning = "Impossible de créer la partie."
			return false
	if not select(id): return false
	g.rpg = p
	g.unlocked = p.unlocked
	return true

func erase(g,id):
	if id<1 or id>10 or not exists(id): return false
	if current==id:
		if not select(0): return false
		g.rpg = RPG.new()
		g.unlocked = 0
	if DirAccess.remove_absolute(ProjectSettings.globalize_path(path(id))) != OK:
		warning = "Suppression impossible."
		return false
	return true

func show(g,fresh=false):
	var col = g.menu_page("NOUVELLE PARTIE" if fresh else "MES PARTIES")
	var free = 0
	for i in range(1,11):
		if not exists(i): free+=1
	var hint = "Choisis une case libre." if free else "10/10 · Libère une case pour recommencer."
	col.add_child(g.text_label(warning if warning else hint,21))
	warning = ""
	for i in range(1,11):
		var row = HBoxContainer.new()
		col.add_child(row)
		var used = exists(i)
		var p = read_slot(i) if used else null
		var title = "＋  Nouvelle partie"
		if used: title = "Illisible" if not p else "Niv. %d   ·   %s" % [p.level,g.CHAPTERS[p.resume][0]]
		var play = g.button("%02d   %s" % [i,title],open_slot.bind(g,i))
		play.add_theme_font_size_override("font_size",24)
		play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		play.disabled = used and (fresh or not p)
		if i==current: play.modulate = Color("7cf5ff")
		row.add_child(play)
		if used:
			var remove = g.button("Effacer",confirm.bind(g,i,title))
			remove.custom_minimum_size.x = 150
			remove.add_theme_font_size_override("font_size",22)
			remove.modulate = Color("ffa98a")
			row.add_child(remove)
	col.add_child(g.button("RETOUR",g.show_menu))

func open_slot(g,id):
	if start(g,id): g.expedition(g.rpg.resume)
	else: show(g)

func confirm(g,id,title):
	var col = g.menu_page("EFFACER LA PARTIE %02d ?" % id)
	col.add_child(g.text_label(title,28))
	col.add_child(g.text_label("Toute sa progression sera perdue.",23))
	col.add_child(g.button("ANNULER",show.bind(g)))
	col.add_child(g.button("EFFACER DÉFINITIVEMENT",func():
		erase(g,id)
		show(g)))
