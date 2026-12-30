extends Node

var combat = preload("res://scripts/duel_mechanics.gd").new()
var climate
var footing

const CHAPTERS = [
	["Mars","Valles Marineris",Color("#ffa261"),Color("#86432c"),"Colosse de fer"],
	["Terre","Les Alpes",Color("#72dda6"),Color("#274d32"),"Thornyx"],
	["Mercure","Caloris",Color("#f5cb91"),Color("#665c58"),"Neonix"],
	["Vénus","Ishtar Terra",Color("#ffb247"),Color("#826131"),"Fenryx"],
	["Titan","Kraken Mare",Color("#ffd276"),Color("#674932"),"Leviathor"],
	["Europe","Conamara",Color("#9dddff"),Color("#5f889b"),"Malakar"],
	["Io","Pélé",Color("#ff7447"),Color("#865325"),"Zarkhos"],
	["Lune","Mer de la Tranquillité",Color("#acdcff"),Color("#555860"),"Vorthex"],
	["Ganymède","Les sillons",Color("#d5def8"),Color("#686e76"),"Ignaroth"],
	["Pluton","Plaine de Spoutnik",Color("#ffdabd"),Color("#a2948e"),"Varkhan"]
]
const HERO_PATH = "res://assets/characters/main/kayro.glb"
const ENEMY_PATH = "res://assets/characters/enemies/krazek.glb"
const COMPANION_PATH = "res://assets/characters/main/neox.glb"
const TouchControls = preload("res://scripts/touch_controls.gd")
const Locale = preload("res://scripts/localization.gd")
const UpdateService = preload("res://scripts/update_service.gd")
const SAVE = "user://kayro.cfg"
const GRAVITY = 22.0
const SPEED = 7.0
const STAND_HEIGHT = 1.8
const CROUCH_HEIGHT = 1.02
const PLAYER_RADIUS = 0.32

var slots = preload("res://scripts/slots.gd").new()
var duel
var campaign
var updates: Node
var update_status: Label
var update_check_button: Button
var update_download_button: Button
var update_menu_notice: Label
var chapter = 0
var unlocked = 0
var world: Node3D
var player: CharacterBody3D
var player_collision: CollisionShape3D
var standing_probe: CapsuleShape3D
var visual: Node3D
var anim: AnimationPlayer
var camera: Camera3D
var camera_volume = SphereShape3D.new()
var camera_sweep = PhysicsShapeQueryParameters3D.new()
var ui: CanvasLayer
var hud: Label
var message: Label
var menu: Control
var controls: Control
var enemy_scene: PackedScene
var hero_scene: PackedScene
var companion_scene: PackedScene
var companion: Node3D
var companion_anim: AnimationPlayer
var companion_floor_offset: float = 0.0
var mobs: Array[Dictionary] = []
var platforms: Array[Vector3] = []
var active = false
var hp = 100
const RPG = preload("res://scripts/rpg.gd")
const EnemyMeter = preload("res://scripts/rpg_enemy_meter.gd")
var rpg = RPG.new()
var stamina: float = 100.0
var neox_life: int = 60
var neox_recovery: float = 0.0
var rpg_bars: Dictionary = {}
var rpg_labels: Dictionary = {}
var rpg_refresh: float = 0.0
var stats_overlay: Control
var resume_after_stats: bool = false
var wave = 0
var shards = 0
var checkpoint = Vector3(0, 0.1, 3)
var arena_gates: Dictionary = {}
var move_touch = Vector2.ZERO
var touch_dirs: Dictionary = {}
var jumps = 0
var attack_timer = 0.0
var dodge_timer = 0.0
var invuln = 0.0
var elapsed = 0.0
var notice_timer = 0.0
var boss_defeated = false
var attack_pressed = false
var attack_queue: Array[String] = []
var dodge_side = 0
var dodge_vector = Vector3.ZERO
var sprinting = false
var crouching = false
var last_attack = ""
var last_attack_clip = ""
var pending_hit = ""
var hit_delay = 0.0
var last_dodge = ""
var jump_pressed = false
var dodge_pressed = false
var facing = Vector3(0, 0, -1)
var traversal_points: Array[Dictionary] = []
var traversal: Dictionary = {}
var traversal_elapsed: float = 0.0
var traversal_origin = Vector3.ZERO
var traversal_cooldown: float = 0.0
var last_traversal = ""
var effects
var parked_collider: StaticBody3D
var car: Node3D
var car_spawn = Vector3(3.2,0.04,3.8)
var car_mode = ""
var car_request = false
var car_timer = 0.0
var car_shape: BoxShape3D
var foot_shape: CapsuleShape3D
var foot_visual_position = Vector3.ZERO
var car_yaw = PI
var last_vehicle_clip = ""

const Realm = preload("res://scripts/realm.gd")
const Guardian = preload("res://scripts/guardian.gd")
var realm
var boss_meter: ProgressBar
var economy = false
var score = preload("res://scripts/score.gd").new()
var play_store = preload("res://scripts/play_store.gd").new()
var store_status: Label
var store_purchase: Button
var store_continue: Button
var desired_chapter = 1
var voice = preload("res://scripts/voice_director.gd").new()
var voice_caption: Label
var voice_settings_status: Label


const MODELS = {
  "Accord": "res://assets/characters/enemies/KAYRO_06_Accord_Faille-anime-compresse.glb",
  "Contre": "res://assets/characters/enemies/KAYRO_07_Contre_Pic-anime-compresse.glb",
  "Porte": "res://assets/characters/enemies/KAYRO_09_Porte_Echasse-anime-compresse.glb",
  "Maree": "res://assets/characters/enemies/KAYRO_10_Maree_Cubique-anime-compresse.glb",
  "EclatVide": "res://assets/characters/enemies/KAYRO_Ennemi_EclatVide-anime-compresse.glb",
  "FaimPlis": "res://assets/characters/enemies/KAYRO_Ennemi_FaimPlis-anime-compresse.glb",
  "NacreCreuse": "res://assets/characters/enemies/KAYRO_Ennemi_NacreCreuse-anime-compresse.glb",
  "Vitrail": "res://assets/characters/enemies/KAYRO_Ennemi_Vitrail-anime-compresse.glb",
  "vorthex": "res://assets/characters/enemies/ennemi_02_vorthex_seigneur_du_neant_anime_compresse.glb",
  "Orion": "res://assets/props/vehicles/KAYRO_01_Coupe_Orion.glb",
  "Jet": "res://assets/props/vehicles/KAYRO_01_Jet_Alcyon.glb",
  "Basalte": "res://assets/props/vehicles/KAYRO_02_4x4_Basalte.glb",
  "Sirocco": "res://assets/props/vehicles/KAYRO_02_Biturbopropulseur_Sirocco.glb",
  "Rivage": "res://assets/props/vehicles/KAYRO_03_Pickup_Rivage.glb",
  "Horizon": "res://assets/props/vehicles/KAYRO_04_Fourgon_Horizon.glb",
  "Atlas": "res://assets/props/vehicles/KAYRO_05_Depanneuse_Atlas.glb",
  "Blaireau": "res://assets/wildlife/ambient/KAYRO_Blaireau-anime-compresse.glb",
  "Chevreuil": "res://assets/wildlife/ambient/KAYRO_Chevreuil-anime-compresse.glb",
  "Herisson": "res://assets/wildlife/ambient/KAYRO_Herisson-anime.glb",
  "Lapin": "res://assets/wildlife/ambient/KAYRO_Lapin-anime.glb",
  "Lynx": "res://assets/wildlife/ambient/KAYRO_Lynx-anime-compresse.glb",
  "Renard": "res://assets/wildlife/ambient/KAYRO_Renard-anime.glb",
  "Sanglier": "res://assets/wildlife/ambient/KAYRO_Sanglier-anime-compresse.glb",
  "Ourson": "res://assets/wildlife/ambient/Ourson-anime.glb",
  "ecureuil": "res://assets/wildlife/ambient/ecureuil_sauvage.glb",
  "triceraptor": "res://assets/wildlife/prehistoric/triceraptor.glb"
}
const PATROLS = [["Contre","Porte"],["FaimPlis","Vitrail"],["Accord","Contre"],["Porte","vorthex"],["NacreCreuse","Maree"],["Vitrail","Porte"],["Contre","Maree"],["EclatVide","Accord"],["Porte","vorthex"],["FaimPlis","EclatVide"]]
var valley
var landscape
var level_badge: Label
var logbook
var journal_button: Button
var scout
var perspective = 0
var orbit = 0.0
var pitch = -.15
var wheels
var view_button
const PlatformProfile = preload("res://scripts/platform_profile.gd")
var television = false
var physical_input = false
var controller_id = -1
var input_punch_left = true
var input_kick_left = true
var last_left_trigger = false
var last_right_trigger = false
var focus_poll = 0.0
var pad_hint: Label

func _notification(what):
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if active: show_menu.call_deferred()
		else: back_from_ui.call_deferred()
	if what==NOTIFICATION_APPLICATION_PAUSED:
		if effects: effects.checkpoint_save()
		if is_instance_valid(voice): voice.stop()

func _ready():
	Locale.setup()
	get_tree().quit_on_go_back = false
	PlatformProfile.register_menu_input()
	television = PlatformProfile.is_tv()
	physical_input = television or (OS.has_feature("android") and not DisplayServer.is_touchscreen_available())
	var connected = Input.get_connected_joypads()
	if not connected.is_empty():
		controller_id = connected[0]
		physical_input = true
	Input.joy_connection_changed.connect(controller_connection)
	if television and OS.has_feature("android"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_LANDSCAPE)
	get_window().size_changed.connect(update_display_layout)
	update_display_layout()
	# Probe a volume, so a pole just beside the viewing ray cannot cover Kayro.
	camera_volume.radius = .52
	camera_sweep.shape = camera_volume
	camera_sweep.collision_mask = 1 | 16
	add_child(score)
	add_child(play_store)
	play_store.changed.connect(refresh_store_ui)
	add_child(voice)
	voice.changed.connect(refresh_voice_ui)
	if not FileAccess.file_exists(voice.SETTINGS) and DisplayServer.get_name() != "headless":
		var language_code = Locale.normalize(TranslationServer.get_locale())
		voice.set_language("zh" if language_code == "zh_CN" else language_code)
	updates = UpdateService.new()
	add_child(updates)
	updates.changed.connect(refresh_update_ui)
	economy = television
	var config = ConfigFile.new()
	if config.load(SAVE) == OK:
		economy = config.get_value("video","economy",television)
		score.enabled = config.get_value("audio","enabled",true)
		unlocked = clampi(int(config.get_value("progress", "unlocked", 0)), 0, 9)
	slots.boot(self,unlocked)
	unlocked = rpg.unlocked
	if ResourceLoader.exists(HERO_PATH):
		hero_scene = load(HERO_PATH) as PackedScene
	if ResourceLoader.exists(COMPANION_PATH):
		companion_scene = load(COMPANION_PATH) as PackedScene
	if ResourceLoader.exists(ENEMY_PATH):
		enemy_scene = load(ENEMY_PATH) as PackedScene
	show_menu()
	if not OS.has_feature("play_store") and updates.auto_check and DisplayServer.get_name() != "headless":
		updates.check()

func clear_game():
	if is_instance_valid(voice): voice.stop()
	voice_caption = null
	voice_settings_status = null
	effects = null
	climate = null
	footing = null
	combat = preload("res://scripts/duel_mechanics.gd").new()
	parked_collider = null
	get_viewport().scaling_3d_scale = 1.0
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	get_viewport().mesh_lod_threshold = 1.0
	active = false
	score.intensity = 0
	realm = null
	logbook = null
	valley = null
	landscape = null
	scout = null
	wheels = null
	orbit = 0
	pitch = -.15
	update_status = null
	update_check_button = null
	update_download_button = null
	update_menu_notice = null
	if is_instance_valid(world):
		remove_child(world)
		world.queue_free()
		world = null
	if is_instance_valid(ui):
		remove_child(ui)
		ui.queue_free()
	mobs.clear()
	arena_gates.clear()
	platforms.clear()
	touch_dirs.clear()
	move_touch = Vector2.ZERO
	attack_pressed = false
	attack_queue.clear()
	pending_hit = ""
	hit_delay = 0.0
	last_attack = ""
	last_attack_clip = ""
	last_dodge = ""
	sprinting = false
	crouching = false
	dodge_side = 0
	dodge_vector = Vector3.ZERO
	jump_pressed = false
	dodge_pressed = false
	anim = null
	player_collision = null
	standing_probe = null
	traversal_points.clear()
	traversal.clear()
	traversal_elapsed = 0.0
	traversal_cooldown = 0.0
	last_traversal = ""
	car = null
	car_mode = ""
	car_request = false
	car_timer = 0.0
	car_shape = null
	foot_shape = null
	last_vehicle_clip = ""
	rpg_bars.clear()
	rpg_labels.clear()
	stats_overlay = null
	pad_hint = null
	last_left_trigger = false
	last_right_trigger = false

func style(color: Color, radius = 20) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_border_width_all(2)
	s.border_color = Color("#47718c")
	return s

func text_label(value: String, size: int) -> Label:
	var l = Label.new()
	l.add_theme_color_override("font_shadow_color",Color(0,0,0,.92))
	l.add_theme_constant_override("shadow_offset_y",2)
	l.add_theme_constant_override("outline_size",5)
	l.add_theme_color_override("font_outline_color",Color(.02,.04,.09,.75))
	l.text = Locale.t(value)
	l.add_theme_font_size_override("font_size", size)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

func button(value: String, callback: Callable) -> Button:
	var b = Button.new()
	b.text = Locale.t(value)
	b.custom_minimum_size = Vector2(0, 78)
	b.add_theme_font_size_override("font_size", 28)
	b.add_theme_stylebox_override("normal", style(Color("#183c54")))
	b.add_theme_stylebox_override("pressed", style(Color("#ad6334")))
	b.add_theme_stylebox_override("hover", style(Color("#285671")))
	PlatformProfile.configure_menu(b)
	b.pressed.connect(callback)
	return b

func new_ui() -> Control:
	ui = CanvasLayer.new()
	add_child(ui)
	var root = Control.new()
	ui.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return root

func menu_page(title):
	clear_game()
	var root = new_ui()
	var bg = ColorRect.new()
	bg.color = Color("091829")
	root.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var col = responsive_menu_column(root,32)
	var heading = text_label(title,36)
	heading.modulate = Color("74edff")
	col.add_child(heading)
	return col

func save_now():
	if not active or not logbook: return
	logbook.save_route()
	if rpg.last_save_ok: notify("Partie %02d sauvegardée · dernier point de contrôle" % slots.current,2)

func show_menu():
	if active and logbook:
		save_now()
		if not rpg.last_save_ok: return
	if duel:
		duel.shutdown()
		duel = null
		if campaign:
			rpg = campaign
			campaign = null
	clear_game()
	var root = new_ui()
	var bg = TextureRect.new()
	bg.name = "HomeBackground"
	bg.texture = preload("res://assets/ui/menu_background.svg")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column = responsive_menu_column(root,36)
	column.add_theme_constant_override("separation",11)
	var emblem = TextureRect.new()
	emblem.texture = preload("res://assets/ui/icon.svg")
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.custom_minimum_size = Vector2(0,84)
	column.add_child(emblem)
	var title = TextureRect.new()
	title.texture = preload("res://assets/ui/logo.svg")
	title.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	title.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	title.custom_minimum_size = Vector2(0,115)
	column.add_child(title)
	column.add_child(text_label("LES FRAGMENTS DE L'INFINI", 28))
	if slots.warning: column.add_child(text_label(slots.warning,20))
	if slots.current:
		column.add_child(button(Locale.t("CONTINUER  ·  %02d  ·  Niv. %d") % [slots.current,rpg.level],func(): expedition(rpg.resume)))
	column.add_child(button("NOUVELLE PARTIE",slots.show.bind(self,true)))
	column.add_child(button("MES PARTIES  ·  10 cases",slots.show.bind(self)))
	column.add_child(button("MULTIJOUEUR  ·  Duel Wi-Fi",func():
		if television and controller_id < 0:
			show_controller_required(show_menu)
			return
		duel = preload("res://scripts/duel.gd").new()
		add_child(duel)
		duel.lobby(self)))
	if slots.current:
		column.add_child(button("CHAPITRES", show_chapters))
		column.add_child(button(Locale.t("PROFIL  ·  Niveau %d") % rpg.level, show_rpg_profile))
	column.add_child(button("RÉGLAGES", show_settings))
	column.add_child(button("LANGUE", show_languages))
	if play_store.public_build: column.add_child(button("BOUTIQUE",func(): show_unlock_preview(1)))
	column.add_child(button("COMMANDES", show_help))
	if television:
		column.add_child(button("QUITTER",func(): get_tree().quit()))
		var television_hint = text_label("Manette nécessaire pour jouer sur TV.",23)
		television_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(television_hint)
	column.add_child(text_label(Locale.t("Version %s  •  Solo et réseau local") % updates.installed_version(), 21))
	update_menu_notice = text_label("", 20)
	update_menu_notice.modulate = Color("#6deaff")
	column.add_child(update_menu_notice)
	refresh_update_ui()

func show_languages():
	var col = menu_page("LANGUE")
	for i in range(Locale.CODES.size()):
		var code = Locale.CODES[i]
		var item = button(Locale.NAMES[i],func():
			if Locale.choose(code):
				voice.set_language("zh" if code == "zh_CN" else code)
				show_menu()
		)
		item.modulate = Color("7cf5ff") if Locale.normalize(TranslationServer.get_locale()) == code else Color.WHITE
		col.add_child(item)
	col.add_child(button("RETOUR",show_menu))

func show_help():
	var col = menu_page("COMMANDES")
	var info = text_label("Flèches : déplacement\nSAUT : double saut\nPOING / PIED : alternance G/D\nESQUIVE : gauche / centre / droite\nACCROUPI : parade juste avant un coup\nVue : bouton VUE · Glisse pour regarder",25)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(info)
	var pad = text_label("Manette : LS / RS · A / ✕ saut · X / □ poing\nY / △ pied · B / ○ esquive · LB / L1 accroupi\nRB / R1 sprint · LT / L2 interaction · RT / R2 pouvoir\nR3 vue · Select journal · Start menu",24)
	pad.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(pad)
	var keyboard = text_label("Clavier / souris : ZQSD / WASD ou flèches · E / G interaction\nEspace saut · F poing · T pied · C accroupi · Maj esquive\nCtrl sprint · R pouvoir · V vue · J journal · Tab profil\nClic droit + mouvement : caméra · Échap : menu",24)
	keyboard.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(keyboard)
	col.add_child(button("RETOUR", show_menu))

func show_chapters():
	clear_game()
	var root = new_ui()
	var bg = ColorRect.new()
	bg.color = Color("#0c1729")
	root.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scroll = ScrollContainer.new()
	scroll.follow_focus = true
	root.add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 32
	scroll.offset_right = -32
	scroll.offset_top = 30
	scroll.offset_bottom = -30
	var col = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 12)
	scroll.add_child(col)
	col.add_child(text_label("SYSTÈME SOLAIRE", 40))
	for i in range(CHAPTERS.size()):
		var b = button("%02d  ·  %s   /   %s" % [i+1, Locale.t(CHAPTERS[i][0]),Locale.t(CHAPTERS[i][4])], expedition.bind(i))
		b.text += "  ·  %d/5" % rpg.journey(i).index
		b.add_theme_font_size_override("font_size",21)
		b.disabled = i > unlocked and not play_store.review_access
		col.add_child(b)
	col.add_child(button("RETOUR", show_menu))

func mat(color: Color, emission = false) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.78
	if emission:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = 1.3
	return m

func mesh(parent: Node3D, shape: Mesh, position: Vector3, material: Material) -> MeshInstance3D:
	var instance = MeshInstance3D.new()
	instance.mesh = shape
	instance.material_override = material
	parent.add_child(instance)
	instance.position = position
	return instance

func box(parent: Node3D, position: Vector3, size: Vector3, color: Color, solid = false, glow = false) -> Node3D:
	var node = StaticBody3D.new() if solid else Node3D.new()
	parent.add_child(node)
	node.position = position
	var shape = BoxMesh.new()
	shape.size = size
	mesh(node, shape, Vector3.ZERO, mat(color, glow))
	if solid:
		var col = CollisionShape3D.new()
		var s = BoxShape3D.new()
		s.size = size
		col.shape = s
		node.add_child(col)
	return node

func expedition(index: int):
	if television and controller_id < 0:
		show_controller_required(expedition.bind(index))
		return
	if not play_store.can_access(index):
		show_unlock_preview(index)
		return
	rpg.resume = index
	start_chapter(index)
	valley = preload("res://scripts/valley.gd").new()
	valley.init(self)
	valley.populate(self)
	climate = preload("res://scripts/climate.gd").new()
	climate.setup(self)
	if rpg.journey(chapter).ending: rpg.repeat(chapter)
	logbook = preload("res://scripts/journey.gd").new()
	logbook.setup(self)
	update_display_layout()
	effects = preload("res://scripts/world_effects.gd").new()
	effects.open(self)
	scout.body.position = player.position+Vector3(1,.4,1)
	scout.plan = 0
	scout.goal = scout.body.position
	update_camera(1)

func show_unlock_preview(index: int = 1):
	desired_chapter = clampi(index,1,9)
	var col = menu_page("BOUTIQUE")
	var info = text_label("Les chapitres suivants seront disponibles après déblocage.",24)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(info)
	store_status = text_label("",22)
	store_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(store_status)
	store_purchase = button("DÉBLOQUER LE JEU COMPLET",play_store.purchase)
	col.add_child(store_purchase)
	col.add_child(button("RESTAURER MON ACHAT",play_store.restore))
	store_continue = button("CONTINUER L’AVENTURE",func(): expedition(mini(desired_chapter,unlocked)))
	col.add_child(store_continue)
	col.add_child(button("RETOUR",show_menu))
	refresh_store_ui()
	play_store.restore()

func refresh_store_ui():
	if is_instance_valid(store_status):
		store_status.text = Locale.t(play_store.status)
	if is_instance_valid(store_purchase):
		store_purchase.text = Locale.t("DÉBLOQUER LE JEU COMPLET") + (" · "+play_store.price if not play_store.price.is_empty() else "")
		store_purchase.disabled = not play_store.can_purchase()
		store_purchase.visible = not play_store.owned
	if is_instance_valid(store_continue):
		store_continue.visible = play_store.owned

func start_chapter(index: int):
	if not play_store.can_access(index):
		show_unlock_preview(index)
		return
	clear_game()
	chapter = clampi(index,0,9)
	realm = Realm.new()
	score.chapter = chapter
	hp = rpg.max_hp()
	stamina = rpg.max_stamina()
	neox_life = rpg.neox_hp()
	neox_recovery = 0.0
	wave = 0
	shards = 0
	jumps = 0
	attack_timer = 0.0
	dodge_timer = 0.0
	invuln = 0.0
	notice_timer = 0.0
	boss_defeated = false
	facing = Vector3(0,0,-1)
	checkpoint = Vector3(0, 1.0, 3)
	world = Node3D.new()
	add_child(world)
	build_world()
	realm.build_course(self,CHAPTERS[chapter][2])
	# Keep distant arena geometry out of the valley render passes.
	for item in world.find_children("*","MeshInstance3D",true,false):
		if is_instance_valid(car) and car.is_ancestor_of(item): continue
		if realm.backdrop.is_ancestor_of(item): continue
		item.visibility_range_end = 63 if economy else 89
	build_player()
	scout = preload("res://scripts/scout.gd").new()
	scout.init(self)
	build_hud()
	active = true
	notify(Realm.GOALS[chapter]+" · Traverse les 3 anneaux", 4.0)

func build_world():
	var accent: Color = CHAPTERS[chapter][2]
	var ground: Color = CHAPTERS[chapter][3]
	var sky = WorldEnvironment.new()
	var environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = ground.darkened(0.35)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = accent.lerp(Color.WHITE, 0.65)
	environment.ambient_light_energy = 0.65
	environment.fog_enabled = true
	environment.fog_light_color = ground.lightened(0.15)
	environment.fog_density = 0.013
	sky.environment = environment
	world.add_child(sky)
	var light = DirectionalLight3D.new()
	world.add_child(light)
	light.rotation_degrees = Vector3(-48,-35,0)
	light.light_color = accent.lerp(Color.WHITE, 0.75)
	light.light_energy = 1.11
	light.shadow_enabled = not economy
	realm.setup(self,environment,light,ground,accent)
	var rng = RandomNumberGenerator.new()
	rng.seed = 72613 + chapter * 1237
	# Navigation anchors preserve the old jumps and powers on continuous ground.
	var zs = [0,-15,-30,-44,-60,-77,-94,-111,-128]
	for i in range(zs.size()):
		var z: float = zs[i]
		var dx = 0 if i%2 == 0 else Realm.ROUTES[chapter][int(i/2)]
		platforms.append(Vector3(dx,0,z))
	landscape = preload("res://scripts/basin.gd").new()
	landscape.build(self,realm.surface)
	if chapter == 0:
		build_low_passage(accent,ground)
		build_traversal_course(accent,ground)
		build_test_car(accent)
	# Each combat arena has an exit gate, not just the third one.
	for n in range(1,4):
		var z: float = [-35.6,-65.6,-99.6][n-1]
		arena_gates[n] = build_arena_gate(n,z,accent)
	camera = Camera3D.new()
	world.add_child(camera)
	camera.fov = 50
	camera.far = 540
	camera.current = true

func build_arena_gate(n: int, z: float, accent: Color) -> Node3D:
	var barrier = box(world,Vector3(0,2.6,z),Vector3(30,5.2,0.45),accent,true)
	var panel = barrier.get_child(0) as MeshInstance3D
	var material = panel.material_override as StandardMaterial3D
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(accent.r,accent.g,accent.b,0.055)
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x in [-10.8,10.8]:
		box(barrier,Vector3(x,0,0),Vector3(0.35,5.2,0.65),accent,true,true)
	box(barrier,Vector3(0,2.4,0),Vector3(21.9,0.14,0.6),accent,false,true)
	var label = Label3D.new()
	barrier.add_child(label)
	label.position = Vector3(0,0.8,0.3)
	label.text = "Secteur %d" % n
	label.visibility_range_end = 12.0
	label.font_size = 48
	label.pixel_size = 0.012
	label.modulate = accent
	return barrier

func build_low_passage(accent: Color, ground: Color):
	# Optional side passage at the entrance; main route remains open.
	var center = Vector3(3.8,0,-1.7)
	box(world,center+Vector3(0,1.48,0),Vector3(2.6,0.40,3.2),ground.lightened(0.25),true)
	for side in [-1,1]:
		box(world,center+Vector3(side*1.22,0.64,0),Vector3(0.24,1.28,3.2),ground.lightened(0.12),true)
		box(world,center+Vector3(side*1.16,1.44,1.64),Vector3(0.16,0.18,0.08),accent,false,true)
	box(world,center+Vector3(0,1.44,1.64),Vector3(1.7,0.08,0.08),accent,false,true)
	var sign_label = Label3D.new()
	world.add_child(sign_label)
	sign_label.position = center+Vector3(0,1.82,1.67)
	sign_label.text = "PASSAGE BAS · ACCROUPI"
	sign_label.font_size = 40
	sign_label.pixel_size = 0.004
	sign_label.modulate = accent.lightened(0.4)

# Two optional traversal routes near the Martian basin.
# Every route is entered by walking forward, without an extra button.
func build_traversal_course(accent: Color, ground: Color):
	var bark = Color("#594236")
	var trunk = CylinderMesh.new()
	trunk.height = 4.7
	trunk.top_radius = 0.25
	trunk.bottom_radius = 0.55
	mesh(world,trunk,Vector3(-6.0,2.35,-0.5),mat(bark))
	var crown = SphereMesh.new()
	crown.radius = 1.45
	crown.height = 2.4
	mesh(world,crown,Vector3(-6.0,5.0,-0.5),mat(Color("#ad7149")))
	# Actual solid branch landing, with open vertical approach in front.
	box(world,Vector3(-4.8,2.35,-0.85),Vector3(2.2,0.4,1.8),bark.lightened(0.18),true)
	for i in range(4):
		box(world,Vector3(-5.65,0.6+float(i)*0.45,0.4),Vector3(0.8,0.13,0.32),bark)
	traversal_points.append({"kind":"climb_tree","entry":Vector3(-4.8,0,1.5),"exit":Vector3(-4.8,2.65,-0.85),"duration":1.55})
	traversal_sign(Vector3(-4.8,0.85,1.5),"ESCALADE · AVANCE",accent)
	# Optional vine crossing of the existing first gap. No extra solid collider
	# intersects the swing path; the second platform is the landing surface.
	var beam = CylinderMesh.new()
	beam.height = 5.2
	beam.top_radius = 0.16
	beam.bottom_radius = 0.24
	mesh(world,beam,Vector3(-5.4,2.6,-5.4),mat(bark))
	box(world,Vector3(-4.0,5.0,-6.9),Vector3(3.0,0.24,0.30),bark)
	var rope = CylinderMesh.new()
	rope.height = 3.0
	rope.top_radius = 0.055
	rope.bottom_radius = 0.055
	var vine = mesh(world,rope,Vector3(-2.7,3.38,-6.9),mat(Color("#85a866")))
	vine.rotation.x = -0.18
	traversal_points.append({"kind":"vine_swing","entry":Vector3(-2.7,0,-5.55),"exit":Vector3(-2.7,0.14,-9.9),"duration":1.15})
	traversal_sign(Vector3(-2.7,0.85,-5.55),"LIANE · AVANCE",accent)

func traversal_sign(p: Vector3, value: String, accent: Color):
	var label = Label3D.new()
	world.add_child(label)
	label.position = p
	label.text = value
	label.font_size = 32
	label.pixel_size = 0.004
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = accent.lightened(0.45)
	var marker = CylinderMesh.new()
	marker.top_radius = 0.45
	marker.bottom_radius = 0.45
	marker.height = 0.035
	mesh(world,marker,Vector3(p.x,0.035,p.z),mat(accent,true))

func try_start_traversal(direction: Vector2) -> bool:
	if traversal_cooldown > 0.0 or crouching or dodge_timer > 0.0 or attack_timer > 0.0:
		return false
	if not player.is_on_floor() or direction.y > -0.55 or jump_pressed:
		return false
	for route in traversal_points:
		var entry: Vector3 = route.entry
		var offset = player.global_position-entry
		if absf(offset.y) > 0.35 or Vector2(offset.x,offset.z).length() > 0.60:
			continue
		var clip: String = route.kind
		if anim == null or not anim.has_animation(clip):
			continue
		traversal = route.duplicate()
		traversal_origin = player.global_position
		traversal_elapsed = 0.0
		last_traversal = clip
		cancel_attack()
		jump_pressed = false
		dodge_pressed = false
		player.velocity = Vector3.ZERO
		facing = Vector3.FORWARD
		visual.rotation.y = PI
		anim.get_animation(clip).loop_mode = Animation.LOOP_NONE
		anim.play(clip,0.1)
		notify("Escalade automatique" if clip == "climb_tree" else "Liane automatique",1.3)
		return true
	return false

func advance_traversal(delta: float):
	traversal_elapsed += delta
	var t = clampf(traversal_elapsed/float(traversal.duration),0.0,1.0)
	var goal: Vector3 = traversal.exit
	var target: Vector3
	if traversal.kind == "climb_tree":
		# Rise in front of the solid branch, then move onto its top.
		var top = Vector3(goal.x,goal.y,traversal_origin.z)
		target = traversal_origin.lerp(top,t/0.65) if t < 0.65 else top.lerp(goal,(t-0.65)/0.35)
	else:
		target = traversal_origin.lerp(goal,t) + Vector3.UP*sin(t*PI)*1.75
	# Swept collision, never teleport through a solid obstacle.
	var collision = player.move_and_collide(target-player.global_position)
	if collision != null or t >= 1.0:
		traversal.clear()
		traversal_cooldown = 0.85
		player.velocity = Vector3.ZERO
		if collision != null:
			notify("Parcours interrompu",0.9)
		play_first_clip(anim,["land","idle"])

func body_at(p: Vector3, radius: float, height: float) -> CharacterBody3D:
	var body = CharacterBody3D.new()
	world.add_child(body)
	body.position = p
	body.floor_snap_length = .24
	body.floor_constant_speed = true
	body.max_slides = 6
	var collision = CollisionShape3D.new()
	var capsule = CapsuleShape3D.new()
	capsule.radius = radius
	capsule.height = height
	collision.shape = capsule
	collision.position.y = height/2.0
	body.add_child(collision)
	return body

func fallback_character(parent: Node3D, color: Color, big = false) -> Node3D:
	var model = Node3D.new()
	parent.add_child(model)
	var torso = CapsuleMesh.new()
	torso.radius = 0.34 if not big else 0.65
	torso.height = 1.2 if not big else 2.0
	mesh(model,torso,Vector3(0,0.82 if not big else 1.3,0),mat(color))
	var head = SphereMesh.new()
	head.radius = 0.26 if not big else 0.48
	head.height = head.radius*2
	mesh(model,head,Vector3(0,1.58 if not big else 2.5,0),mat(color.lightened(0.35)))
	var light = BoxMesh.new()
	light.size = Vector3(0.28,0.13,0.1)
	mesh(model,light,Vector3(0,1.58 if not big else 2.5,head.radius),mat(Color("#5df4ff"),true))
	for sx in [-1,1]:
		var limb = CapsuleMesh.new()
		limb.radius = 0.12 if not big else 0.25
		limb.height = 0.65 if not big else 1.1
		mesh(model,limb,Vector3(sx*(0.43 if not big else 0.85),0.95 if not big else 1.5,0),mat(color.darkened(0.24)))
	return model

func attach_model(body: Node3D, scene: PackedScene, color: Color, big = false) -> Node3D:
	if scene != null and not big:
		var instance = scene.instantiate() as Node3D
		if instance != null:
			body.add_child(instance)
			return instance
	return fallback_character(body,color,big)

func find_anim(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found = find_anim(child)
		if found != null:
			return found
	return null

func play_clip(a: AnimationPlayer, clip: String):
	if a == null:
		return
	if a.current_animation == clip and a.is_playing():
		return
	if a.has_animation(clip):
		if clip in ["idle","walk","run","sprint","crouch_walk"]:
			a.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		a.play(clip,0.15)

func build_player():
	player = body_at(checkpoint,PLAYER_RADIUS,STAND_HEIGHT)
	player_collision = player.get_child(0) as CollisionShape3D
	foot_shape = player_collision.shape as CapsuleShape3D
	standing_probe = CapsuleShape3D.new()
	standing_probe.radius = PLAYER_RADIUS
	standing_probe.height = STAND_HEIGHT
	player.collision_layer = 2
	player.collision_mask = 1 | 4 | 8 | 16 if not duel else 1
	visual = attach_model(player,hero_scene,Color("#397fd5"))
	normalize_visual(visual,1.8)
	foot_visual_position = visual.position
	visual.rotation.y = PI
	update_camera(1.0)
	anim = find_anim(visual)
	prepare_combat_clips()
	if not duel:
		footing = preload("res://scripts/footing.gd").new()
		footing.setup(visual)
		footing.bind_root(anim)
	play_clip(anim,"idle")
	if not duel and companion_scene != null:
		companion = companion_scene.instantiate() as Node3D
		if companion != null:
			world.add_child(companion)
			companion.position = player.position + Vector3(1.0,0,1.3)
			normalize_visual(companion,0.65)
			companion_floor_offset = companion.position.y - player.position.y
			companion_anim = find_anim(companion)

const Patrol = preload("res://scripts/patrol.gd")

func make_mob(p: Vector3,boss = false,slot = 0):
	var b = body_at(p,0.65 if boss else 0.32,2.8 if boss else 1.8)
	b.collision_layer = 4
	b.collision_mask = 1 | 2 | 4 | 8 | 16
	var guardian = Guardian.new() if boss else null
	var resource = enemy_scene
	var enemy_name = str(CHAPTERS[chapter][4]) if boss else "Krazek"
	if not boss and (chapter>0 or wave>1):
		var id = PATROLS[chapter][(maxi(1,wave)-1)%2]
		resource = load(MODELS[id])
		enemy_name = {"Accord":"Accord-Faille","Contre":"Contre-Pic","Porte":"Porte-Échasse","Maree":"Marée Cubique","EclatVide":"Éclat-Vide","FaimPlis":"Faim-Plis","NacreCreuse":"Nacre Creuse","Vitrail":"Vitrail","vorthex":"Vorthex"}.get(id,id)
	var v = guardian.build(self,b) if boss else attach_model(b,resource,Color("#df7040"))
	var height = 1.8
	if not boss:
		# Flat creatures should keep their proportions without filling an entire lane.
		var bounds = model_bounds(v,v)
		var span = maxf(bounds.size.x, bounds.size.z)
		if span>.001 and bounds.size.y>.001:
			var limit = float({"Faim-Plis":1.47,"Nacre Creuse":1.24,"Vorthex":1.39,"Éclat-Vide":1.54,"Contre-Pic":1.60}.get(enemy_name,1.65))
			height = minf(1.8,limit*bounds.size.y/span)
			var factor = height/bounds.size.y
			v.scale = Vector3.ONE*factor
			v.position.y -= bounds.position.y*factor
		else:
			normalize_visual(v,height)
		var hitbox: CapsuleShape3D = b.get_child(0).shape
		var scaled = model_bounds(b,v)
		hitbox.radius = clampf(minf(scaled.size.x,scaled.size.z)*.37,.28,.59)
		hitbox.height = maxf(hitbox.radius*2.0,minf(1.8,height))
		b.get_child(0).position.y = hitbox.height*.5
		var clips = find_anim(v)
		if clips:
			for alias in ["idle","run","attack_melee"]:
				if clips.has_animation(alias): continue
				for alt in (["Idle","rest"] if alias=="idle" else (["Undulate","Glide","Stride","Surge","Hover","Pounce","Skitter","Drift","slither","sidestep","swim","walk"] if alias=="run" else ["Attack","pinch","coil_up","bite"])):
					if clips.has_animation(alt):
						clips.get_animation_library("").add_animation(alias,clips.get_animation(alt).duplicate())
						break
	var stats: Dictionary = rpg.enemy_stats(chapter,wave,slot,boss)
	if stats.elite: enemy_name += " Élite"
	var meter = EnemyMeter.new(enemy_name,stats.level,boss,stats.elite)
	b.add_child(meter)
	meter.position.y = Guardian.HEIGHT[chapter]+.45 if boss else maxf(1.2,height+.2)
	var warning = Label3D.new()
	b.add_child(warning)
	warning.position.y = Guardian.HEIGHT[chapter]+1.0 if boss else meter.position.y+.49
	warning.text = "!"
	warning.font_size = 52
	warning.pixel_size = 0.008
	warning.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	warning.modulate = Color("#ffb75a")
	warning.visible = false
	# Keep each patrol within its stretch of the basin.
	var arena_index = 0
	for i in range(platforms.size()):
		if absf(platforms[i].z-p.z) < absf(platforms[arena_index].z-p.z):
			arena_index = i
	var half_width = 7.5 if arena_index in [0,2,4,6,8] else 4.0
	var half_length = 8.5 if arena_index == 8 else 6.5
	var center_z: float = platforms[arena_index].z
	var margin = 0.9 if boss else 0.6
	mobs.append({"guardian":guardian,"body":b,"visual":v,"anim":find_anim(v),"hp":stats.max_hp,"max_hp":stats.max_hp,
		"level":stats.level,"elite":stats.elite,"damage":stats.damage,"speed":stats.speed,"detect":stats.detect,"slot":stats.slot,
		"name":enemy_name,"meter":meter,"alerted":false,"boss":boss,"cooldown":1.0+slot*.14,
		"memory":0.0,"last_seen":p,"sense_timer":0.0,"was_near":false,"support":false,"focus":"","recovering":0.0,
		"patrol_phase":float(slot)*1.8,"tactic":0.0,"evade_time":0.0,"evade_goal":p,"state":"patrouille",
		"spawn":p,"bounds":Rect2(-half_width+margin,center_z-half_length+margin,2.0*(half_width-margin),2.0*(half_length-margin)),
		"windup":0.0,"strike_direction":Vector3.FORWARD,"warning":warning})

func notify(value: String, seconds = 2.0):
	message.text = value
	notice_timer = seconds

func build_hud():
	var root = new_ui()
	var shade = ColorRect.new()
	root.add_child(shade)
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	shade.offset_bottom=207
	shade.name = "HudShade"
	shade.color=Color(.023,.055,.094,.87)
	var top = VBoxContainer.new()
	top.name = "HudTop"
	root.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 15
	top.offset_right = -15
	top.offset_top = 4
	top.add_theme_constant_override("separation",1)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var line = HBoxContainer.new()
	top.add_child(line)
	level_badge=text_label(Locale.t("NIVEAU %d") % rpg.level,32)
	level_badge.custom_minimum_size.x=227
	level_badge.modulate=Color("ffdc83")
	level_badge.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	line.add_child(level_badge)
	hud=text_label("%02d  ·  %s" % [chapter+1,Locale.t(CHAPTERS[chapter][0])],23)
	hud.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	hud.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	hud.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	hud.clip_text=true
	line.add_child(hud)
	var grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation",15)
	grid.add_theme_constant_override("v_separation",3)
	top.add_child(grid)
	add_rpg_meter(grid,"vie",Color("#e46064"))
	add_rpg_meter(grid,"xp",Color("#57a9ee"))
	add_rpg_meter(grid,"endurance",Color("#e5c365"))
	add_rpg_meter(grid,"neox",Color("#4fbda2"))
	boss_meter = ProgressBar.new()
	boss_meter.max_value = 180
	boss_meter.show_percentage = false
	boss_meter.custom_minimum_size = Vector2(0,8)
	boss_meter.add_theme_stylebox_override("background",style(Color("#141221"),5))
	var fill = style(CHAPTERS[chapter][2],5)
	fill.border_color = Color("#ffefd4")
	boss_meter.add_theme_stylebox_override("fill",fill)
	top.add_child(boss_meter)
	boss_meter.visible = false
	var actions = HBoxContainer.new()
	actions.add_theme_constant_override("separation",12)
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(actions)
	view_button = button("",cycle_view)
	view_button.add_theme_font_size_override("font_size",19)
	view_button.custom_minimum_size = Vector2(158,55)
	view_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(view_button)
	var profile_button = button("PROFIL",show_rpg_profile)
	profile_button.add_theme_font_size_override("font_size",19)
	profile_button.custom_minimum_size = Vector2(130,58)
	profile_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(profile_button)
	journal_button = button("JOURNAL",open_journal)
	journal_button.add_theme_font_size_override("font_size",19)
	journal_button.custom_minimum_size = Vector2(130,58)
	journal_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	journal_button.visible = false
	actions.add_child(journal_button)
	if not duel:
		var save_button = button("SAUVER",save_now)
		save_button.custom_minimum_size = Vector2(108,58)
		save_button.add_theme_font_size_override("font_size",18)
		actions.add_child(save_button)
	else: profile_button.hide()
	var pause = button("MENU",show_menu)
	pause.custom_minimum_size = Vector2(130,58)
	pause.add_theme_font_size_override("font_size",20)
	pause.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(pause)
	message = text_label("",20)
	message.name = "HudMessage"
	message.modulate = Color("#eec16a")
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(message)
	message.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	message.offset_left=12
	message.offset_right=-12
	message.offset_top=318
	message.offset_bottom=376
	message.mouse_filter=Control.MOUSE_FILTER_IGNORE
	voice_caption = text_label("",23)
	voice_caption.name = "VoiceCaption"
	voice_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	voice_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	voice_caption.modulate = Color("fff3d4")
	root.add_child(voice_caption)
	voice_caption.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	voice_caption.offset_left = 22
	voice_caption.offset_right = -22
	voice_caption.offset_top = 382
	voice_caption.offset_bottom = 490
	voice_caption.hide()
	controls = TouchControls.new()
	root.add_child(controls)
	controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	controls.protected_controls.assign([view_button,profile_button,journal_button,pause])
	for item in actions.get_children():
		if not controls.protected_controls.has(item): controls.protected_controls.append(item)
	controls.move_changed.connect(func(value): move_touch = value)
	controls.action_pressed.connect(on_foot_action)
	controls.look.connect(func(delta):
		orbit = wrapf(orbit-delta.x*.005,-PI,PI)
		pitch = clampf(pitch-delta.y*.003,-.91,.54))
	pad_hint = text_label("Manette : A/✕ saut · X/□ poing · Y/△ pied · Start menu",22)
	pad_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pad_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(pad_hint)
	pad_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	pad_hint.offset_top = -62
	pad_hint.offset_bottom = -27
	pad_hint.offset_left = 45
	pad_hint.offset_right = -45
	sync_physical_input()
	update_display_layout()
	refresh_view()
	refresh_rpg_meters()

func refresh_view():
	view_button.text = Locale.t(["VUE · SUIVI","VUE · 1re P.","VUE · LARGE"][perspective])

func cycle_view():
	perspective = (perspective+1)%3
	refresh_view()
	update_camera(1)
	notify(["Caméra de suivi","Première personne","Troisième personne éloignée"][perspective],1.4)

func _physics_process(delta):
	if not active:
		return
	if not duel:
		if combat.freeze>0:
			combat.freeze -= delta
			return
		combat.tick(delta)
		if climate: climate.tick(self,delta)
	elapsed += delta
	tick_rpg(delta)
	if effects: effects.tick(delta)
	if logbook: logbook.tick(delta)
	if valley: valley.tick(self,delta)
	if not duel:
		scout.tick(self,delta)
		if effects and scout.body.is_on_floor(): effects.travel("neox",scout.body.position,"paw",1.3,.16)
		realm.tick(self,delta)
		realm.course_tick(self,delta)
	score.intensity = 0 if mobs.is_empty() else (2 if wave == 4 else 1)
	attack_timer = maxf(0,attack_timer-delta)
	dodge_timer = maxf(0,dodge_timer-delta)
	invuln = maxf(0,invuln-delta)
	notice_timer = maxf(0,notice_timer-delta)
	if notice_timer == 0: message.text = ""
	var direction = move_touch + PlatformProfile.movement(controller_id)
	var camera_axis = PlatformProfile.look(controller_id)
	orbit = wrapf(orbit-camera_axis.x*2.35*delta,-PI,PI)
	pitch = clampf(pitch-camera_axis.y*1.65*delta,-.91,.54)
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_Z) or Input.is_key_pressed(KEY_UP): direction.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): direction.y += 1
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_Q) or Input.is_key_pressed(KEY_LEFT): direction.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): direction.x += 1
	direction = direction.limit_length(1).rotated(-orbit)
	if not duel and update_test_car(delta,direction):
		update_camera(delta)
		update_encounters(delta)
		if hp <= 0:
			recover()
		return
	traversal_cooldown = maxf(0.0,traversal_cooldown-delta)
	if not duel and (not traversal.is_empty() or try_start_traversal(direction)):
		advance_traversal(delta)
		if effects: effects.reset_emitter("hero")
		update_camera(delta)
		update_encounters(delta)
		if hp <= 0:
			recover()
		return
	if player.is_on_floor(): jumps = 0
	else: player.velocity.y -= GRAVITY*delta
	if jump_pressed and jumps < 2:
		score.play(3,-9,-16)
		player.velocity.y = 8.0
		jumps += 1
		if attack_timer <= 0 and dodge_timer <= 0:
			play_clip(anim,"jump")
	jump_pressed = false
	if direction.length() > 0.05:
		facing = Vector3(direction.x,0,direction.y).normalized()
		visual.rotation.y = atan2(facing.x,facing.z)
	if dodge_pressed and dodge_timer <= 0 and stamina >= dodge_cost():
		stamina -= dodge_cost()
		score.play(3,-5,-11)
		dodge_timer = 0.34
		invuln = 0.45
		dodge_vector = Vector3(float(dodge_side),0,0).rotated(Vector3.UP,orbit) if dodge_side != 0 else facing
		last_dodge = "dodge_left" if dodge_side < 0 else ("dodge_right" if dodge_side > 0 else "dodge")
		cancel_attack()
		play_first_clip(anim,[last_dodge,"dodge","roll"])
	dodge_pressed = false
	advance_attack_hit(delta)
	if sprinting and direction.length()<=.05:
		stamina = minf(rpg.max_stamina(),stamina+delta*23.0)
	if sprinting and direction.length()>.05 and stamina>0.0:
		stamina = maxf(0.0,stamina-delta*(11.0 if rpg.level>=25 else 14.0))
		if stamina<=0:
			sprinting = false
			sync_stance_controls()
	var speed = SPEED * (1.55 if sprinting and stamina>0 else (0.46 if crouching else 1.0))
	var motion = dodge_vector*13.0 if dodge_timer > 0 else Vector3(direction.x,0,direction.y)*speed
	if not duel:
		if footing and dodge_timer<=0 and attack_timer<=0: motion = footing.stride(self,motion,delta)
		motion += combat.recoil
		combat.recoil = combat.recoil.move_toward(Vector3.ZERO,delta*25)
	player.velocity.x = motion.x
	player.velocity.z = motion.z
	if attack_pressed and attack_queue.is_empty():
		attack_queue.append("punch_right")
	attack_pressed = false
	if not attack_queue.is_empty() and attack_timer <= 0 and dodge_timer <= 0:
		execute_attack(attack_queue.pop_front())
	if attack_timer == 0 and dodge_timer == 0 and player.is_on_floor() and combat.reaction<=0:
		if crouching:
			play_first_clip(anim,["crouch_walk","crouch"] if direction.length()>0.05 else ["crouch","idle"])
		elif direction.length()>0.05:
			play_first_clip(anim,["sprint","run"] if sprinting else ["run","walk"])
		else:
			play_clip(anim,"idle")
	player.move_and_slide()
	if footing: footing.update(self,delta)
	if effects:
		if player.is_on_floor(): effects.travel("hero",player.position,"boot",1.17 if sprinting else .78,.25)
		else: effects.reset_emitter("hero")
	if duel:
		duel.frame(delta)
		update_camera(delta)
		return
	if player.position.y < -10:
		player.position = checkpoint
		player.velocity = Vector3.ZERO
		hp -= 10
	update_camera(delta)
	update_encounters(delta)
	if hp <= 0:
		recover()

func recover():
	combat = preload("res://scripts/duel_mechanics.gd").new()
	if valley and wave == 0:
		if car_mode!="": leave_test_car(checkpoint,true)
		hp = rpg.max_hp()
		stamina = rpg.max_stamina()
		neox_life = rpg.neox_hp()
		neox_recovery = 0
		invuln = 2
		player.position = checkpoint
		player.velocity = Vector3.ZERO
		cancel_attack()
		return
	if valley and car_mode!="":
		leave_test_car(checkpoint,true)
	if wave == 0 or car_mode != "":
		if valley: expedition(chapter)
		else: start_chapter(chapter)
		return
	hp = rpg.max_hp()
	stamina = rpg.max_stamina()
	neox_life = rpg.neox_hp()
	neox_recovery = 0
	invuln = 2.0
	player.position = checkpoint
	player.velocity = Vector3.ZERO
	cancel_attack()
	for m in mobs:
		m.body.position = m.spawn
		m.body.velocity = Vector3.ZERO
		m.windup = 0.0
		m.cooldown = 1.2
		m.warning.visible = false
		if m.boss: m.guardian.clear()
	update_camera(1)
	notify("Reprise au point de contrôle",2)

func open_journal():
	if logbook and active: logbook.show_page("journal")

func _unhandled_key_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if logbook and is_instance_valid(logbook.overlay):
			if event.physical_keycode in [KEY_ESCAPE,KEY_J]: logbook.close_page()
			return
		if is_instance_valid(stats_overlay):
			if event.physical_keycode in [KEY_ESCAPE,KEY_TAB]: close_rpg_profile()
			return
		if not active: return
		match event.physical_keycode:
			KEY_SPACE: on_foot_action("jump")
			KEY_F: physical_action("punch")
			KEY_T: physical_action("kick")
			KEY_CTRL: physical_action("sprint")
			KEY_V: cycle_view()
			KEY_J: open_journal()
			KEY_G:
				if logbook: logbook.interact()
			KEY_R: on_foot_action("power")
			KEY_C: on_foot_action("crouch_off" if crouching else "crouch_on")
			KEY_SHIFT: on_foot_action("dodge")
			KEY_E: physical_action("interact")
			KEY_ESCAPE: show_menu()
			KEY_TAB: show_rpg_profile()

func update_encounters(delta):
	var z = player.position.z
	if mobs.is_empty():
		if wave == 0 and z < -24 and (not logbook or logbook.index==5):
			spawn_wave(1,-30,4)
		elif wave == 1 and z < -53:
			spawn_wave(2,-60,6)
		elif wave == 2 and z < -86:
			spawn_wave(3,-94,8)
		elif wave == 3 and z < -116 and not boss_defeated:
			wave = 4
			checkpoint = Vector3(0,.1,-121)
			make_mob(Vector3(0,0.1,-130),true)
			notify("BOSS : "+str(CHAPTERS[chapter][4]),4.0)
			if not duel: voice.play_keys(["boss_%d" % chapter],str(CHAPTERS[chapter][4]))
	for i in range(mobs.size()-1,-1,-1):
		var mob = mobs[i]
		var b: CharacterBody3D = mob.body
		if mob.boss and chapter == 9 and realm.collected < 3 and mob.hp <= int(mob.max_hp/3.0):
			mob.hp = int(mob.max_hp/3.0)+1
			if notice_timer <= 0: notify("Bouclier · Traverse les trois anneaux",2)
		if mob.hp <= 0:
			if effects: effects.reset_emitter("mob-%d" % b.get_instance_id())
			# Dead enemies never keep a blocking body while their defeat animates.
			b.collision_layer = 0
			if logbook and mob.get("quest",false): logbook.defeated()
			award_mob(mob)
			mob.meter.visible = false
			if mob.boss:
				boss_defeated = true
				shards = 1
				notify("Fragment récupéré · Niveau %d ! Avance vers le portail." % rpg.level,4.0)
				mob.guardian.defeat(self,mob)
			else:
				preload("res://scripts/fall.gd").release(self,mob)
			mobs.remove_at(i)
			continue
		advance_mob(mob,delta)
	# Open an arena only after its last enemy is defeated.
	if mobs.is_empty() and arena_gates.has(wave):
		var barrier: Node3D = arena_gates[wave]
		arena_gates.erase(wave)
		barrier.queue_free()
		if logbook: logbook.save_route()
		notify("GROUPE %d VAINCU · Niveau %d · PASSAGE OUVERT" % [wave,rpg.level],2.5)
	refresh_combat_hud()

	if boss_defeated and z < -132:
		finish_chapter()

# Telegraph attacks, then resolve one impact only if the player is still in
# front and within reach. A fallen enemy is recovered with HP unchanged.
func advance_mob(mob: Dictionary, delta: float):
	var b: CharacterBody3D = mob.body
	var warning: Label3D = mob.warning
	if mob.boss: mob.guardian.tick(self,mob,delta)
	if mob.boss and chapter == 9 and mob.guardian.phase == 1 and realm.collected < 3:
		for i in range(3):
			if realm.pickups[i].visible:
				realm.pickups[i].position = Vector3((i-1)*4,1,-125-4*(i%2))
	if b.position.y < -12.0:
		if mob.boss: mob.guardian.clear()
		b.position = mob.spawn
		b.velocity = Vector3.ZERO
		mob.windup = 0.0
		mob.cooldown = 1.0
		warning.visible = false
		return
	var offset: Vector3 = player.position-b.position
	var flat = Vector3(offset.x,0,offset.z)
	var distance = flat.length()
	var quest: bool = mob.get("quest",false)
	var defend: bool = quest and mob.get("defend",false)
	var in_zone: bool = not quest or player.position.distance_squared_to(mob.spawn)<=144.0
	# Cap the advantage of an overleveled party and give underleveled players longer tells.
	var pressure = clampf((rpg.level-int(mob.level))*.0014,-.12,.15)
	var skill = maxi(0,int(mob.level)+clampi(rpg.level-int(mob.level),-8,12))
	if not mob.boss:
		if quest: b.floor_snap_length = .48
		Patrol.sense(self,mob,delta,distance,in_zone)
		if not mob.alerted: mob.evade_time = 0.0
		mob.tactic = maxf(0,float(mob.tactic)-delta)
		mob.evade_time = maxf(0.0,float(mob.evade_time)-delta)
	mob.meter.refresh(camera,int(mob.hp),int(mob.max_hp),distance<(22 if mob.boss else 12))
	var reach = mob.guardian.range_for_move() if mob.boss else 1.6
	var pet_offset = Vector3(999,999,999)
	if not mob.boss and is_instance_valid(scout.body) and neox_life>0:
		pet_offset = scout.body.position-b.position
	var pet_flat = Vector3(pet_offset.x,0,pet_offset.z)
	var pet_in_range = absf(pet_offset.y)<1.3 and pet_flat.length()<=reach
	var aligned_height = absf(offset.y) < (2.1 if mob.boss else 1.3)
	var raid: bool = defend and (distance>4.0 or not mob.alerted)
	var ward: Vector3 = mob.get("ward",mob.spawn)
	var ward_delta = ward-b.position
	var ward_flat = Vector3(ward_delta.x,0,ward_delta.z)
	var ward_close = ward_flat.length()<=reach and absf(ward_delta.y)<1.55
	var seek_hero: bool = mob.boss or (mob.alerted and not raid)
	var hero_close: bool = seek_hero and aligned_height and distance<=reach
	var can_bite: bool = seek_hero and pet_in_range and not mob.boss
	if hero_close and not mob.boss: hero_close = scout.visible_between(self,b.position,player.position)
	if can_bite: can_bite = scout.visible_between(self,b.position,scout.body.position)
	if raid and ward_close: ward_close = scout.visible_between(self,b.position,ward)
	mob.cooldown = maxf(0.0,float(mob.cooldown)-delta)
	var ready_to_strike = mob.cooldown<=0.0 and mob.windup<=0.0 and (hero_close or can_bite or (raid and ward_close))
	var focus = "site" if raid else ("Kayro" if hero_close else "Néox")
	var cover = ready_to_strike and not mob.boss and Patrol.occupied(self,mob,focus)
	if not b.is_on_floor():
		b.velocity.y -= GRAVITY*delta
	b.velocity.x = 0.0
	b.velocity.z = 0.0
	if combat.stagger(mob,delta): return
	if float(mob.windup) > 0.0:
		mob.windup = maxf(0.0,float(mob.windup)-delta)
		if mob.windup <= 0.0:
			warning.visible = false
			var strike: Vector3 = mob.strike_direction
			var connected = distance <= reach and (distance < 0.1 or strike.dot(flat.normalized()) > 0.35)
			if mob.boss: connected = mob.guardian.impact(self,mob,connected)
			var ward_strike: bool = mob.get("ward_strike",false)
			# The warning commits the fighter to one target, even on a missed dodge.
			if (aligned_height if mob.boss else (hero_close and mob.focus=="Kayro")) and connected and invuln <= 0.0:
				if scout.visible_between(self,b.position,player.position):
					combat.receive(self,mob,strike)
			elif ward_strike and raid and ward_close:
				if ward_flat.length()<.1 or strike.dot(ward_flat.normalized())>.35:
					mob.hits = int(mob.get("hits",0))+1
					score.play(4,-5,-16)
			elif can_bite and mob.focus=="Néox":
				if pet_flat.length()<.1 or strike.dot(pet_flat.normalized())>.35:
					hurt_neox(int(mob.damage))
			mob.state = "récupération"
			mob.recovering = .23 if skill<100 else .15
			mob.cooldown = ((1.0-.14*mob.guardian.phase) if mob.boss else maxf(.68,1.13-float(mob.level)*.00055))-pressure*.32
	elif ready_to_strike and b.is_on_floor() and not cover:
		mob.focus = focus
		mob.state = "attaque"
		mob.windup = 0.72 if mob.boss else maxf(.34,.50-float(skill)*.00018-pressure*.25)
		mob.ward_strike = raid
		var aim = ward_flat if raid else (pet_flat if can_bite and not hero_close else flat)
		mob.strike_direction = aim.normalized() if aim.length() > 0.1 else Vector3.FORWARD
		var strike: Vector3 = mob.strike_direction
		mob.visual.rotation.y = atan2(strike.x,strike.z)
		warning.visible = true
		if not mob.boss:
			warning.text = "!" if hero_close else ("SITE !" if raid else "NÉOX !")
			warning.modulate = Color("ff8555" if hero_close else "ffd477")
			warning.font_size = 52 if hero_close else 32
		var enemy_anim: AnimationPlayer = mob.anim
		if mob.boss:
			mob.windup = mob.guardian.telegraph(self,mob)
		elif enemy_anim != null and enemy_anim.has_animation("attack_melee"):
			enemy_anim.stop()
			enemy_anim.play("attack_melee",0.08)
	elif b.is_on_floor() and mob.cooldown < 0.65 and (cover or (not mob.boss and not mob.alerted) or (ward_flat.length() if raid else distance) > reach*.85 or mob.evade_time>0):
		var bounds: Rect2 = mob.bounds
		var target = player.position
		if not mob.boss:
			if raid:
				mob.state = "assaut"
				target = ward
			elif not mob.alerted and mob.memory>0:
				mob.state = "recherche"
				target = mob.last_seen
			elif quest and not mob.alerted:
				mob.state = "retour"
				target = mob.spawn
			elif not mob.alerted:
				mob.state = "patrouille"
				mob.patrol_phase += delta*.8
				target = mob.spawn+Vector3(sin(mob.patrol_phase)*1.8,0,cos(mob.patrol_phase)*1.5)
			elif mob.evade_time>0:
				mob.state = "esquive"
				target = mob.evade_goal
			elif skill>=20 and distance<3.3 and not pending_hit.is_empty() and mob.tactic<=0:
				mob.state = "esquive"
				mob.tactic = 1.85-combat.repeats*.17-(.24 if mob.elite else 0)
				mob.evade_time = .34
				mob.evade_goal = b.position+flat.normalized().cross(Vector3.UP)*(1.55 if int(mob.slot)%2==0 else -1.55)
				target = mob.evade_goal
			elif skill>=20 and mob.hp < mob.max_hp*.28 and distance<3.1 and mob.cooldown>.12:
				mob.state = "repli"
				target = b.position-flat.normalized()*2.2
			elif cover or (mob.support and distance>2.25 and distance<5.5):
				mob.state = "flanc"
				target = Patrol.flank(self,mob,flat)
			elif skill>=25 and (int(mob.slot)%3)==2 and distance>2.8 and distance<7.0 and player.velocity.length_squared()>4.0:
				mob.state = "interception"
				target += Vector3(player.velocity.x,0,player.velocity.z).limit_length(6.0)*.24
			elif skill>=10 and distance<5.0 and (int(mob.slot)%3)==1:
				mob.state = "flanc"
				target += flat.normalized().cross(Vector3.UP)*1.1
			else:
				mob.state = "poursuite"
		target.y = b.position.y
		if not quest:
			target.x = clampf(target.x,bounds.position.x,bounds.end.x)
			target.z = clampf(target.z,bounds.position.y,bounds.end.y)
		var movement = target-b.position
		if movement.length() > 0.12:
			var speed: float = mob.speed*(1.0+pressure*.65)
			if mob.evade_time>0: speed*=1.25
			elif not mob.boss and not mob.alerted and not raid: speed*=.82 if quest else .48
			var heading = movement.normalized()
			if not mob.boss:
				heading = scout.enemy_heading(self,mob,heading,delta)
			var step = heading*minf(delta*speed,movement.length())
			if not quest:
				step.x = clampf(b.position.x+step.x,bounds.position.x,bounds.end.x)-b.position.x
				step.z = clampf(b.position.z+step.z,bounds.position.y,bounds.end.y)-b.position.z
			b.velocity.x = step.x/maxf(delta,0.001)
			b.velocity.z = step.z/maxf(delta,0.001)
			if step.length_squared()>.000001:
				var look = flat if mob.state in ["flanc","repli"] else step
				mob.visual.rotation.y = lerp_angle(mob.visual.rotation.y,atan2(look.x,look.z),minf(1,delta*13))
				play_clip(mob.anim,"run")
			else: play_clip(mob.anim,"idle")
		else:
			play_clip(mob.anim,"idle")
	else:
		if mob.cooldown < 0.65:
			play_clip(mob.anim,"idle")
	b.move_and_slide()
	if effects and b.is_on_floor() and player.position.distance_squared_to(b.position)<625.:
		effects.travel("mob-%d" % b.get_instance_id(),b.position,"civil",1.6,.38 if mob.boss else .29)

func refresh_combat_hud():
	if not is_instance_valid(hud): return
	boss_meter.visible = wave == 4 and not boss_defeated and not mobs.is_empty()
	if boss_meter.visible:
		boss_meter.max_value = mobs[0].max_hp
		boss_meter.value = mobs[0].hp
		hud.text = Locale.t("BOSS %d/%d · Niveau %d") % [maxi(int(mobs[0].hp),0),mobs[0].max_hp,mobs[0].level]
	elif not mobs.is_empty():
		var foe = EnemyMeter.layout_group(mobs,camera,player.global_position)
		hud.text = Locale.t("ENNEMIS %d  ·  Niveau %d") % [mobs.size(),foe.level]
		if foe.state in ["flanc","repli","esquive","recherche","assaut","interception"]:
			hud.text += "  ·  "+foe.state.capitalize()
	else:
		hud.text = "%02d  ·  %s" % [chapter+1, Locale.t(CHAPTERS[chapter][0]).to_upper()]
	if rpg_refresh<=0.0:
		refresh_rpg_meters()
		rpg_refresh = .075

func spawn_wave(n: int,z: float,count: int):
	wave = n
	checkpoint = Vector3(0,0.1,z+4)
	for i in range(count):
		var x = (float(i%4)-1.5)*2.1
		make_mob(Vector3(x,0.1,z-2-float(i/4)*1.5),false,i)
	notify("VAGUE %d : %d ennemis" % [n,count],3.0)

func finish_chapter():
	active = false
	voice.stop()
	if logbook: logbook.navigator.hide()
	unlocked = maxi(unlocked,mini(chapter+1,9))
	rpg.unlocked = unlocked
	rpg.resume = unlocked
	if logbook:
		rpg.journeys[str(chapter)] = {"index":5,"ending":true}
		rpg.regions.erase(str(chapter))
		controls.set_process_input(false)
		logbook.action.hide()
	rpg.save_profile()
	var root = ui.get_child(0)
	var panel = PanelContainer.new()
	root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -305
	panel.offset_right = 305
	panel.offset_top = -150
	panel.offset_bottom = 150
	panel.add_theme_stylebox_override("panel",style(Color("#123044")))
	var col = VBoxContainer.new()
	panel.add_child(col)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(text_label("FRAGMENT RÉCUPÉRÉ",32))
	if logbook:
		panel.offset_top = -325
		panel.offset_bottom = 325
		var ending_key = voice.story_key(chapter,-1,"ending")
		var ending = text_label(voice.text(ending_key,logbook.story.ending),23)
		ending.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(ending)
		ending.language = voice.language
		var replay_ending = button("RÉÉCOUTER LA SCÈNE",func(): voice.play_keys([ending_key]))
		replay_ending.add_theme_font_size_override("font_size",22)
		col.add_child(replay_ending)
		voice.play_keys([ending_key])
	col.add_child(text_label(Realm.REWARDS[chapter]+" · %d/3" % realm.collected,23))
	if chapter < 9:
		col.add_child(button("MONDE SUIVANT" if play_store.can_access(chapter+1) else "DÉBLOQUER LE JEU COMPLET",expedition.bind(chapter+1)))
	else:
		col.add_child(text_label("LE CŒUR DE L'INFINI EST RESTAURÉ",22))
	col.add_child(button("ACCUEIL",show_menu))

func show_settings():
	clear_game()
	var root = new_ui()
	var bg = ColorRect.new()
	bg.color = Color("#0c1729")
	root.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scroll = ScrollContainer.new()
	scroll.follow_focus = true
	root.add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 32
	scroll.offset_right = -32
	scroll.offset_top = 48
	scroll.offset_bottom = -48
	var col = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation",24)
	scroll.add_child(col)
	col.add_child(text_label("RÉGLAGES", 44))
	var quality = CheckButton.new()
	quality.text = Locale.t("Mode léger · sans ombres, décor réduit")
	quality.add_theme_font_size_override("font_size",25)
	quality.button_pressed = economy
	quality.toggled.connect(func(on):
		economy = on
		var cfg = ConfigFile.new()
		cfg.load(SAVE)
		cfg.set_value("video","economy",on)
		cfg.save(SAVE))
	col.add_child(quality)
	var music = CheckButton.new()
	music.text = Locale.t("Musique et effets sonores")
	music.add_theme_font_size_override("font_size",26)
	music.button_pressed = score.enabled
	music.toggled.connect(func(on):
		score.enabled = on
		var cfg = ConfigFile.new()
		cfg.load(SAVE)
		cfg.set_value("audio","enabled",on)
		cfg.save(SAVE))
	col.add_child(music)
	build_voice_settings(col)
	col.add_child(button("LANGUE",show_languages))
	if OS.has_feature("play_store"):
		col.add_child(text_label("Mises à jour via Google Play",24))
		col.add_child(button("POLITIQUE DE CONFIDENTIALITÉ",func(): OS.shell_open("https://sync30.onrender.com/kayro/privacy.html")))
		col.add_child(button("ACCÈS ÉVALUATEUR",show_review_access))
		col.add_child(button("RETOUR",show_menu))
		return
	col.add_child(text_label("MISE À JOUR AUTOMATIQUE", 32))
	col.add_child(text_label(Locale.t("Version installée : %s") % updates.installed_version(), 24))
	var automatic = CheckButton.new()
	automatic.text = Locale.t("Vérifier au démarrage")
	automatic.add_theme_font_size_override("font_size",26)
	automatic.custom_minimum_size = Vector2(0,84)
	automatic.button_pressed = updates.auto_check
	automatic.toggled.connect(updates.set_automatic)
	col.add_child(automatic)
	update_check_button = button("RECHERCHER UNE MISE À JOUR", updates.check)
	update_check_button.add_theme_font_size_override("font_size",24)
	col.add_child(update_check_button)
	update_status = text_label("",24)
	update_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	update_status.custom_minimum_size = Vector2(0,130)
	col.add_child(update_status)
	update_download_button = button("TÉLÉCHARGER L'APK OFFICIEL", updates.open_download)
	update_download_button.add_theme_font_size_override("font_size",24)
	col.add_child(update_download_button)
	var help = text_label("Les voix intégrées fonctionnent hors connexion. Internet uniquement pour les mises à jour ou selon le moteur vocal Android choisi. Installation après confirmation Android. La signature doit rester identique pour préserver la progression.",22)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(help)
	col.add_child(button("RETOUR", show_menu))
	refresh_update_ui()

func show_review_access():
	if not OS.has_feature("play_store"):
		show_menu()
		return
	var col = menu_page("ACCÈS ÉVALUATEUR")
	var input = LineEdit.new()
	input.placeholder_text = Locale.t("Code d’évaluation")
	input.secret = true
	input.custom_minimum_size = Vector2(0,78)
	input.add_theme_font_size_override("font_size",24)
	col.add_child(input)
	var info = text_label("Saisissez le code fourni à l’équipe de validation.",22)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(info)
	col.add_child(button("VALIDER",func():
		if play_store.authorize_review(input.text):
			show_chapters()
		else:
			input.clear()
			info.text = Locale.t("Code invalide.")
	))
	if play_store.review_access:
		col.add_child(button("TERMINER L’ÉVALUATION",func():
			play_store.end_review()
			show_menu()
		))
	col.add_child(button("RETOUR",show_settings))

func build_voice_settings(col):
	col.add_child(HSeparator.new())
	col.add_child(text_label("VOIX ET DIALOGUES",32))
	var toggle = CheckButton.new()
	toggle.name = "VoiceEnabled"
	toggle.text = Locale.t("Activer les dialogues parlés")
	toggle.add_theme_font_size_override("font_size",24)
	toggle.button_pressed = voice.enabled
	toggle.toggled.connect(voice.set_enabled)
	col.add_child(toggle)
	var lang_title = text_label("Langue des voix et sous-titres",24)
	col.add_child(lang_title)
	var languages = OptionButton.new()
	languages.name = "VoiceLanguage"
	languages.custom_minimum_size = Vector2(0,75)
	languages.add_theme_font_size_override("font_size",27)
	languages.get_popup().add_theme_font_size_override("font_size",26)
	for i in range(voice.LANGUAGES.size()):
		languages.add_item(voice.NAMES[i],i)
	languages.select(voice.LANGUAGES.find(voice.language))
	languages.item_selected.connect(func(i): voice.set_language(voice.LANGUAGES[i]))
	col.add_child(languages)
	var ambient = CheckButton.new()
	ambient.text = Locale.t("Voix des habitants pendant l'exploration")
	ambient.add_theme_font_size_override("font_size",22)
	ambient.button_pressed = voice.ambient_enabled
	ambient.toggled.connect(voice.set_ambient)
	col.add_child(ambient)
	var native = CheckButton.new()
	native.text = Locale.t("Préférer les voix Android si installées")
	native.add_theme_font_size_override("font_size",22)
	native.button_pressed = voice.prefer_native
	native.toggled.connect(voice.set_native)
	col.add_child(native)
	var volume_label = text_label(Locale.t("Volume des voix : %d %%") % voice.volume,23)
	col.add_child(volume_label)
	var slider = HSlider.new()
	slider.name = "VoiceVolume"
	slider.custom_minimum_size.y = 42
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 5
	slider.value = voice.volume
	slider.value_changed.connect(func(value):
		volume_label.text = Locale.t("Volume des voix : %d %%") % int(value)
		voice.set_volume(value))
	col.add_child(slider)
	var preview = HBoxContainer.new()
	col.add_child(preview)
	var play = button("TESTER LA VOIX",func(): voice.play_keys(["preview"]))
	play.add_theme_font_size_override("font_size",23)
	play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview.add_child(play)
	var stop = button("ARRÊTER",voice.stop)
	stop.add_theme_font_size_override("font_size",23)
	stop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview.add_child(stop)
	voice_settings_status = text_label(voice.status,22)
	voice_settings_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	voice_settings_status.custom_minimum_size.y = 72
	col.add_child(voice_settings_status)
	col.add_child(HSeparator.new())

func refresh_voice_ui():
	score.speech_duck = voice.busy()
	if is_instance_valid(voice_caption):
		voice_caption.language = voice.language
		voice_caption.text = voice.current_speaker+" : "+voice.current_text
		voice_caption.visible = voice.current_key!="" and not voice.current_text.is_empty()
	if is_instance_valid(voice_settings_status):
		voice_settings_status.text = voice.status if voice.current_text.is_empty() else voice.current_text
		voice_settings_status.language = voice.language

func refresh_update_ui():
	if is_instance_valid(update_status):
		update_status.text = updates.status
	if is_instance_valid(update_check_button):
		update_check_button.disabled = updates.checking
	if is_instance_valid(update_download_button):
		update_download_button.disabled = updates.download_url.is_empty()
	if is_instance_valid(update_menu_notice):
		update_menu_notice.text = "" if updates.available_version.is_empty() else "Mise à jour " + updates.available_version + " disponible dans Réglages"

func update_camera(delta: float):
	var eye = player.global_position+Vector3.UP*(.88 if crouching else 1.58)
	var dir = Basis(Vector3.UP,orbit)*Vector3(0,sin(pitch),-cos(pitch))
	var driving = car_mode!=""
	visual.visible = perspective!=1 and not driving
	if is_instance_valid(car): car.visible = not (perspective==1 and driving)
	if perspective==1:
		camera.fov = 79
		camera.global_position = eye
		camera.look_at(eye+dir)
		return
	var wide = perspective==2
	camera.fov = 63 if wide else 56
	var focus = eye+dir*1.25-Vector3.UP*.15
	var target = eye-dir*(8.9 if wide else 4.65)+Vector3.UP*(2.5 if wide else .48)
	if wave==4 and not mobs.is_empty() and absf(orbit)<.08:
		var boss_pos = mobs[0].body.global_position
		focus = player.global_position.lerp(boss_pos,.36)+Vector3.UP*.38
		target = focus+Vector3(0,5.9,10.2+absf(player.position.x-boss_pos.x)*1.5)
		if wide: target += Vector3(0,2,2)
	var desired = camera.global_position.lerp(target,minf(1,delta*11))
	var space = player.get_world_3d().direct_space_state
	if valley and player.position.z>5:
		camera_sweep.transform = Transform3D(Basis.IDENTITY,eye)
		camera_sweep.motion = desired-eye
		var distance = camera_sweep.motion.length()
		if distance>.03:
			var safe = space.cast_motion(camera_sweep)
			if not safe.is_empty() and safe[0]<1.0:
				desired = eye.lerp(desired,maxf(.0,safe[0]-.05/distance))
	# Keep the central ray as a fallback for initial overlaps and the narrow arenas.
	var query = PhysicsRayQueryParameters3D.create(eye,desired,1 | 16)
	var hit = space.intersect_ray(query)
	if not hit.is_empty(): desired = hit.position+hit.normal*.23
	camera.global_position = desired
	if desired.distance_squared_to(focus)>.001: camera.look_at(focus)

func model_bounds(root: Node3D, node: Node) -> AABB:
	var bounds = AABB()
	if node is MeshInstance3D and node.mesh != null:
		var relative = root.global_transform.affine_inverse() * node.global_transform
		bounds = relative * node.get_aabb()
	for child in node.get_children():
		var other = model_bounds(root,child)
		if other.size.length_squared() > 0.000001:
			bounds = other if bounds.size.length_squared() < 0.000001 else bounds.merge(other)
	return bounds

func normalize_visual(node: Node3D, height: float):
	var bounds = model_bounds(node,node)
	if bounds.size.y < 0.001:
		return
	var factor = height / bounds.size.y
	node.scale = Vector3.ONE * factor
	node.position.y -= bounds.position.y * factor

func sync_stance_controls():
	if is_instance_valid(controls):
		controls.set_stance(sprinting,crouching)

func can_stand() -> bool:
	if not is_instance_valid(player) or standing_probe == null:
		return false
	var query = PhysicsShapeQueryParameters3D.new()
	query.shape = standing_probe
	# Lift probe slightly to avoid detecting resting floor contact.
	query.transform = Transform3D(Basis.IDENTITY,player.global_position+Vector3.UP*(STAND_HEIGHT/2.0+0.04))
	query.collision_mask = player.collision_mask
	query.exclude = [player.get_rid()]
	query.collide_with_areas = false
	return player.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

func set_crouching(value: bool) -> bool:
	if not is_instance_valid(player_collision):
		return false
	if not value and crouching and not can_stand():
		sync_stance_controls()
		if is_instance_valid(message):
			notify("Plafond bas : reste accroupi",1.3)
		return false
	if value != crouching:
		crouching = value
		var height = CROUCH_HEIGHT if value else STAND_HEIGHT
		var capsule = player_collision.shape as CapsuleShape3D
		capsule.height = height
		player_collision.position.y = height/2.0
		if value:
			sprinting = false
			cancel_attack()
	sync_stance_controls()
	return true

func on_foot_action(action: String):
	if not active or is_instance_valid(stats_overlay): return
	if duel and action in ["power","context"]: return
	if action == "context":
		car_request = true
		return
	if car_mode != "":
		return
	if not traversal.is_empty():
		sync_stance_controls()
		return
	match action:
		"power": realm.activate(self)
		"jump":
			if not crouching or set_crouching(false):
				jump_pressed = true
		"sprint_on":
			if stamina>8.0 and (not crouching or set_crouching(false)):
				sprinting = true
			sync_stance_controls()
		"sprint_off":
			sprinting = false
			sync_stance_controls()
		"crouch_on":
			if set_crouching(true) and not duel: combat.block(self)
		"crouch_off": set_crouching(false)
		"dodge_left","dodge","dodge_right":
			if crouching and not set_crouching(false):
				return
			dodge_side = -1 if action == "dodge_left" else (1 if action == "dodge_right" else 0)
			dodge_pressed = true
		"punch_left","punch_right","kick_left","kick_right","double_kick":
			if crouching and not set_crouching(false):
				return
			var required = 2 if action == "double_kick" else 1
			if attack_queue.size() + required <= 3:
				if action == "double_kick":
					attack_queue.append("kick_left")
					attack_queue.append("kick_right")
				else:
					attack_queue.append(action)
				attack_pressed = true

func play_first_clip(a: AnimationPlayer, candidates: Array) -> String:
	if a == null: return ""
	for clip in candidates:
		if a.has_animation(clip):
			play_clip(a,clip)
			return clip
	return ""

# The imported GLB calls its non-left kick "kick". Keep the original and
# expose a separate named clip to the combat controller (visual side audit pending).
func prepare_combat_clips():
	if anim == null or anim.has_animation("kick_right") or not anim.has_animation("kick"):
		return
	if anim.has_animation_library(""):
		var library = anim.get_animation_library("")
		library.add_animation("kick_right", anim.get_animation("kick").duplicate(true) as Animation)

func execute_attack(action: String):
	if anim: anim.speed_scale = 1.0
	# A stationary strike locks to the closest foe in the forward half-plane.
	if move_touch.length_squared()<.01:
		var nearest = 3.2
		var aim = facing
		for foe in mobs:
			var line = foe.body.position-player.position
			line.y = 0
			if line.length()>.1 and line.length()<nearest and line.dot(facing)>=0:
				nearest = line.length()
				aim = line.normalized()
		facing = aim
		visual.rotation.y = atan2(aim.x,aim.z)
	score.play(3,-7,-13)
	if not duel: combat.attack(action)
	last_attack = action
	last_attack_clip = ""
	var candidates = [action]
	if action == "kick_right": candidates.append("kick")
	candidates.append("attack_melee")
	if anim != null:
		for clip in candidates:
			if anim.has_animation(clip):
				last_attack_clip = clip
				anim.get_animation(clip).loop_mode = Animation.LOOP_NONE
				anim.stop()
				anim.play(clip, 0.08)
				break
	attack_timer = 0.43 if action.begins_with("punch") else 0.58
	if not last_attack_clip.is_empty():
		attack_timer = maxf(0.25, anim.get_animation(last_attack_clip).length)
	pending_hit = action
	hit_delay = attack_timer * 0.38

func advance_attack_hit(delta: float):
	if pending_hit.is_empty():
		return
	hit_delay -= delta
	if hit_delay > 0.0:
		return
	var action = pending_hit
	pending_hit = ""
	if duel:
		duel.strike(action.begins_with("punch"))
		return
	var damage = rpg.strength(18 if action.begins_with("punch") else 26)
	var reach = 2.4 if action.begins_with("punch") else 3.0
	var landed = false
	for mob in mobs:
		if mob.hp>0 and combat.overlaps(self,mob,reach):
			combat.connect_hit(self,mob,damage + (valley.found*2 if valley else 0) + (4 if realm.collected == 3 else 0),not action.begins_with("punch"),not landed)
			landed = true
			score.play(4,3 if action.begins_with("punch") else -2)
			if mob.anim and mob.windup <= 0 and mob.anim.has_animation("hit"):
				mob.anim.play("hit",.05)
	if landed: combat.counter = 0
	if effects:
		effects.strike_props(player.position,facing,reach)
		var origin = player.position+Vector3.UP*.95
		var q = PhysicsRayQueryParameters3D.create(origin,origin+facing*reach,1)
		var hit = player.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty() and absf(hit.normal.y)<.65: effects.impact(hit.position,hit.normal,Vector3.UP)

func cancel_attack():
	combat.chain = 0
	combat.chain_time = 0
	pending_hit = ""
	hit_delay = 0.0
	attack_timer = 0.0
	attack_queue.clear()
	attack_pressed = false

# Chapter-specific vehicle with a shared arcade collision shape.
func build_test_car(accent: Color):
	car = Node3D.new()
	world.add_child(car)
	car.position = car_spawn
	car_yaw = PI
	car.rotation.y = car_yaw
	var id = ["Orion","Basalte","Rivage","Horizon","Basalte","Basalte","Atlas","Orion","Atlas","Horizon"][chapter]
	var model = load(MODELS[id]).instantiate()
	car.add_child(model)
	model.rotation.y = PI*.5
	var bounds = model_bounds(car,car)
	var factor = 3.08/maxf(bounds.size.x,bounds.size.z)
	model.scale *= factor
	model.position -= Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)*factor
	wheels = find_anim(model)
	if wheels and wheels.has_animation("Roues"):
		wheels.get_animation("Roues").loop_mode = Animation.LOOP_LINEAR
		wheels.play("Roues")
		wheels.speed_scale = 0
	car_shape = BoxShape3D.new()
	car_shape.size = Vector3(1.55,1.35,3.04)
	parked_collider = StaticBody3D.new()
	parked_collider.collision_layer = 16
	parked_collider.collision_mask = 0
	var collider = CollisionShape3D.new()
	collider.shape = car_shape
	collider.position.y = car_shape.size.y*.5
	collider.position.z = 0.
	parked_collider.add_child(collider)
	car.add_child(parked_collider)

func near_test_car() -> bool:
	return is_instance_valid(car) and player.is_on_floor() and player.position.distance_to(car.position) < 1.95 and traversal.is_empty()

func car_clear_at(shape: Shape3D, p: Vector3, yaw: float, height: float) -> bool:
	var query = PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis(Vector3.UP,yaw),p+Vector3.UP*(height/2.0+0.05))
	query.collision_mask = player.collision_mask
	query.exclude = [player.get_rid()]
	if is_instance_valid(parked_collider): query.exclude = [player.get_rid(),parked_collider.get_rid()]
	return player.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

func car_exit_spot() -> Dictionary:
	var space = player.get_world_3d().direct_space_state
	for offset in [0.0,.85,-.85]:
		for side in [1,-1]:
			var p = player.position + Basis(Vector3.UP,car_yaw)*Vector3(side*1.52,0,offset)
			var ray = PhysicsRayQueryParameters3D.create(p+Vector3.UP*.75,p-Vector3.UP*1.18,1,[player.get_rid()])
			var hit = space.intersect_ray(ray)
			if hit.is_empty() or hit.normal.y<.72: continue
			var point: Vector3 = hit.position+Vector3.UP*.095
			ray.from = player.position+Vector3.UP*.82
			ray.to = point+Vector3.UP*.82
			if space.intersect_ray(ray).is_empty() and car_clear_at(standing_probe,point,0.0,STAND_HEIGHT):
				return {"position":point}
	return {}

func vehicle_clip(clip: String, loop: bool) -> float:
	if anim == null or not anim.has_animation(clip):
		return 0.0
	var a = anim.get_animation(clip)
	if a.get_track_count() == 0:
		return 0.0
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	anim.play(clip,0.12)
	last_vehicle_clip = clip
	return maxf(a.length,0.05)

func begin_test_car() -> bool:
	if not near_test_car() or crouching or dodge_timer > 0.0 or attack_timer > 0.0:
		return false
	if anim == null or not anim.has_animation("board") or not anim.has_animation("drive") or not anim.has_animation("exit_vehicle"):
		return false
	if not car_clear_at(car_shape,car.position,car_yaw,car_shape.size.y):
		notify("Place insuffisante pour conduire",1.3)
		return false
	cancel_attack()
	jump_pressed = false
	dodge_pressed = false
	sprinting = false
	sync_stance_controls()
	if is_instance_valid(parked_collider): parked_collider.collision_layer=0
	if effects: effects.reset_emitter("hero")
	player.position = car.position
	player.velocity = Vector3.ZERO
	player_collision.shape = car_shape
	player_collision.position.y = car_shape.size.y/2.0
	player_collision.rotation.y = car_yaw
	visual.rotation.y = car_yaw
	visual.position = foot_visual_position+Vector3.UP*0.42
	car_mode = "boarding"
	car_timer = vehicle_clip("board",false)
	notify("Monte dans le véhicule",1.2)
	return true

func leave_test_car(point: Vector3, reset_car: bool = false):
	car_mode = ""
	if is_instance_valid(parked_collider): parked_collider.collision_layer=16
	if effects: effects.reset_emitter("car")
	if wheels: wheels.speed_scale = 0
	car_timer = 0.0
	player_collision.shape = foot_shape
	player_collision.position.y = STAND_HEIGHT/2.0
	player_collision.rotation.y = 0.0
	visual.position = foot_visual_position
	player.position = point
	player.velocity = Vector3.ZERO
	if reset_car:
		car.position = car_spawn
		car_yaw = PI
		car.rotation.y = car_yaw
	play_clip(anim,"idle")

func update_test_car(delta: float, direction: Vector2) -> bool:
	if not is_instance_valid(car):
		car_request = false
		return false
	var request = car_request
	car_request = false
	if car_mode == "" and request:
		if begin_test_car():
			request = false
	if car_mode == "":
		controls.set_context("Conduire" if near_test_car() else "",false)
		return false
	car_timer = maxf(0.0,car_timer-delta)
	if car_mode == "boarding" and car_timer <= 0:
		car_mode = "driving"
		vehicle_clip("drive",true)
	if car_mode == "driving" and request:
		if player.is_on_floor() and not car_exit_spot().is_empty():
			car_mode = "exiting"
			car_timer = vehicle_clip("exit_vehicle",false)
		else:
			notify("Arrêt impossible ici",1.2)
	if car_mode == "exiting" and car_timer <= 0.0:
		var exit = car_exit_spot()
		if not exit.is_empty():
			leave_test_car(exit.position)
			controls.set_context("",false)
			return false
		car_mode = "driving"
		vehicle_clip("drive",true)
		notify("Sortie obstruée",1.2)
	controls.set_context("Descendre" if car_mode == "driving" else "",true)
	var travel = Vector3.ZERO
	if car_mode == "driving" and direction.length() > 0.05:
		var new_yaw = atan2(direction.x,direction.y)
		if car_clear_at(car_shape,player.position,new_yaw,car_shape.size.y):
			car_yaw = new_yaw
			player_collision.rotation.y = car_yaw
			travel = Vector3(direction.x,0,direction.y)*10.0
		else:
			travel = Vector3.ZERO
	player.velocity.x = move_toward(player.velocity.x,travel.x,delta*25.0)
	player.velocity.z = move_toward(player.velocity.z,travel.z,delta*25.0)
	if car_mode != "driving":
		player.velocity.x = 0
		player.velocity.z = 0
	if not player.is_on_floor():
		player.velocity.y -= GRAVITY*delta
	var before = player.position
	var incoming = travel.length()
	player.move_and_slide()
	if effects and player.is_on_floor():
		if car_mode=="driving": effects.travel("car",player.position,"tire",.9,car_shape.size.x)
		if incoming>5.0 and player.position.distance_to(before)<delta*3.0:
			for i in range(player.get_slide_collision_count()):
				var contact=player.get_slide_collision(i)
				if absf(contact.get_normal().y)<.65:
					effects.impact(contact.get_position(),contact.get_normal(),Vector3.UP)
					effects.strike_props(player.position,Vector3(travel.x,0,travel.z).normalized(),2.3)
					break
	visual.rotation.y = car_yaw
	if wheels:
		var speed = Vector2(player.get_real_velocity().x,player.get_real_velocity().z).length()
		wheels.speed_scale = minf(2.2,speed*.19)
	car.position = player.position
	car.rotation.y = car_yaw
	if player.position.y < -10:
		leave_test_car(checkpoint,true)
		hp -= 10
		controls.set_context("",false)
	return true

func add_rpg_meter(grid: GridContainer, key: String, color: Color):
	var col = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation",1)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_child(col)
	var label = text_label("",18)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.add_theme_constant_override("outline_size",2)
	col.add_child(label)
	var bar = ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0,9)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background",style(Color("#1a2939"),5))
	bar.add_theme_stylebox_override("fill",style(color,5))
	col.add_child(bar)
	rpg_labels[key] = label
	rpg_bars[key] = bar

func set_rpg_meter(key: String, title: String, value: float, maximum: float):
	if not rpg_bars.has(key): return
	rpg_labels[key].text = title
	rpg_bars[key].max_value = maximum
	rpg_bars[key].value = clampf(value,0,maximum)

func refresh_rpg_meters():
	level_badge.text = Locale.t("NIVEAU %d") % rpg.level
	set_rpg_meter("vie","KAYRO  ·  Vie %d/%d" % [maxi(hp,0),rpg.max_hp()],hp,rpg.max_hp())
	set_rpg_meter("xp","Niveau maximum" if rpg.level>=1000 else "Expérience  %d/100" % rpg.xp,100 if rpg.level>=1000 else rpg.xp,100)
	set_rpg_meter("endurance","ENDURANCE %d/%d" % [roundi(stamina),rpg.max_stamina()],stamina,rpg.max_stamina())
	set_rpg_meter("neox","NÉOX  ·  %s" % ["REPLI" if neox_recovery>0 else "%d/%d PV" % [neox_life,rpg.neox_hp()]],neox_life,rpg.neox_hp())

func dodge_cost() -> float:
	return 11.0 if rpg.level>=25 else 18.0

func tick_rpg(delta: float):
	rpg_refresh = maxf(0.0,rpg_refresh-delta)
	if not sprinting or car_mode!="":
		stamina = minf(rpg.max_stamina(),stamina+delta*23.0)
	if neox_recovery>0:
		neox_recovery = maxf(0.0,neox_recovery-delta)
		if neox_recovery<=0:
			neox_life = rpg.neox_hp()
	if rpg_refresh<=0:
		refresh_rpg_meters()
		rpg_refresh = .075

func hurt_neox(amount: int):
	if neox_recovery>0: return
	neox_life = maxi(0,neox_life-amount)
	if neox_life==0:
		neox_recovery = 8.0
		notify("Néox se replie · récupération 8 s",2.0)

func award_mob(mob: Dictionary):
	var before = rpg.level
	var old_max = rpg.max_hp()
	var old_neox = rpg.neox_hp()
	var reward: Dictionary = rpg.award_kill(mob.level,mob.elite,mob.boss)
	hp = mini(rpg.max_hp(),hp+rpg.max_hp()-old_max+(5 if rpg.level>=50 else 0))
	if neox_recovery<=0: neox_life = mini(rpg.neox_hp(),neox_life+rpg.neox_hp()-old_neox)
	notify("Niveau %d (+%d) · +%d crédits%s" % [rpg.level,rpg.level-before,reward.credits," · Noyau rare" if reward.core else ""],2.0)
	if not rpg.last_save_ok: notify("Sauvegarde RPG indisponible · réessai prochain gain",3.0)
	refresh_rpg_meters()

func award_discovery(key: String):
	var prev = rpg.level
	var old_max = rpg.max_hp()
	var old_pet = rpg.neox_hp()
	if rpg.discover("%d/%s" % [chapter,key]) and rpg.level>prev:
		hp = mini(rpg.max_hp(),hp+rpg.max_hp()-old_max)
		if neox_recovery<=0: neox_life = mini(rpg.neox_hp(),neox_life+rpg.neox_hp()-old_pet)
	refresh_rpg_meters()

func show_rpg_profile():
	if duel: return
	if is_instance_valid(stats_overlay): return
	if not is_instance_valid(ui): return
	resume_after_stats = active
	active = false
	if resume_after_stats:
		move_touch = Vector2.ZERO
		sprinting = false
		sync_stance_controls()
		cancel_attack()
		controls.clear_held_input()
		controls.set_process_input(false)
	var root = ui.get_child(0)
	stats_overlay = Control.new()
	stats_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(stats_overlay)
	stats_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	build_rpg_profile_content()

func build_rpg_profile_content():
	for ch in stats_overlay.get_children():
		stats_overlay.remove_child(ch)
		ch.queue_free()
	var shade = ColorRect.new()
	shade.color = Color(.035,.075,.13,.98)
	stats_overlay.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scroll = ScrollContainer.new()
	scroll.follow_focus = true
	stats_overlay.add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 28
	scroll.offset_right = -28
	scroll.offset_top = 24
	scroll.offset_bottom = -24
	var col = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation",13)
	scroll.add_child(col)
	col.add_child(text_label("PROFIL · Niveau %d" % rpg.level,36))
	col.add_child(text_label("XP %d/%d   ·   Victoires %d" % [rpg.xp,rpg.xp_goal(),rpg.kills],22))
	col.add_child(text_label("PV %d   ·   END %d   ·   NÉOX %d PV" % [rpg.max_hp(),rpg.max_stamina(),rpg.neox_hp()],21))
	col.add_child(text_label("Force %d/%d · Défense %d %%" % [rpg.strength(18),rpg.strength(26),100-rpg.damage_taken(100)],21))
	var talents = text_label(rpg.talent_summary(),20)
	talents.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(talents)
	col.add_child(text_label("INVENTAIRE  ·  %d crédits  ·  %d noyaux rares" % [rpg.credits,rpg.cores],22))
	for i in RPG.GEARS.size():
		var key: String = RPG.GEARS[i]
		var tier: int = rpg.gear[key]
		var cost = rpg.cost(key)
		var description = "%s · %d/10" % [RPG.LABELS[i],tier]
		var row = HBoxContainer.new()
		col.add_child(row)
		var lbl = text_label(description,21)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lbl)
		var purchase = button("MAX" if tier==10 else "+1 · %d%s" % [cost," + noyau" if tier>=3 else ""],buy_rpg_upgrade.bind(key))
		purchase.custom_minimum_size = Vector2(176,63)
		purchase.add_theme_font_size_override("font_size",19)
		purchase.disabled = tier>=10 or rpg.credits<cost or (tier>=3 and rpg.cores<1)
		row.add_child(purchase)
	col.add_child(text_label("Niveaux 1 à 1 000 · 100 niveaux par monde",20))
	for id in rpg.artifacts:
		var gear_title = preload("res://scripts/chronicles.gd").STORIES[id].gear
		col.add_child(text_label("%s  ·  %s" % [gear_title,RPG.BONUSES[id%5]],20))
	if not rpg.last_save_ok: col.add_child(text_label("Sauvegarde indisponible",20))
	col.add_child(button("RETOUR",close_rpg_profile))

func buy_rpg_upgrade(key: String):
	var old_hp = rpg.max_hp()
	var old_pet = rpg.neox_hp()
	var old_endurance = rpg.max_stamina()
	if rpg.upgrade(key):
		hp += rpg.max_hp()-old_hp
		stamina += rpg.max_stamina()-old_endurance
		if neox_recovery<=0: neox_life += rpg.neox_hp()-old_pet
		build_rpg_profile_content()
		refresh_rpg_meters()

func close_rpg_profile():
	if not is_instance_valid(stats_overlay): return
	stats_overlay.queue_free()
	stats_overlay = null
	if resume_after_stats:
		active = true
		controls.clear_held_input()
		controls.set_process_input(true)

# One logical layout per orientation, with expansion for tablet, foldable and Chromebook ratios.
func update_display_layout():
	var window = get_window()
	var desired = PlatformProfile.logical_size(window.size,television)
	if window.content_scale_size != desired:
		window.content_scale_size = desired
	if not is_instance_valid(ui) or ui.get_child_count() == 0: return
	var root = ui.get_child(0)
	var shade = root.get_node_or_null("HudShade")
	var top = root.get_node_or_null("HudTop")
	var msg = root.get_node_or_null("HudMessage")
	var caption = root.get_node_or_null("VoiceCaption")
	if is_instance_valid(shade) and is_instance_valid(top):
		var inset = 64 if television else 15
		shade.offset_left = inset
		shade.offset_right = -inset
		shade.offset_top = 40 if television else 0
		shade.offset_bottom = 245 if television else 207
		top.offset_left = inset + 8
		top.offset_right = -inset - 8
		top.offset_top = 44 if television else 4
		var nav = root.get_node_or_null("Navigation")
		if is_instance_valid(nav):
			nav.offset_left = inset
			nav.offset_right = -inset
			nav.offset_top = 250 if television else 212
			nav.offset_bottom = 353 if television else 315
		if is_instance_valid(msg):
			msg.offset_top = 358 if television else 318
			msg.offset_bottom = 410 if television else 376
		if is_instance_valid(caption):
			caption.offset_top = 415 if television else 382
			caption.offset_bottom = 475 if television else 490

func responsive_menu_column(root: Control, margin: int) -> VBoxContainer:
	if television: margin = maxi(margin,64)
	var scroll = ScrollContainer.new()
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = margin
	scroll.offset_right = -margin
	scroll.offset_top = margin
	scroll.offset_bottom = -margin
	var centered = CenterContainer.new()
	centered.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	centered.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(centered)
	var col = VBoxContainer.new()
	centered.add_child(col)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation",12)
	var resize_col = func(): col.custom_minimum_size.x = clampf(scroll.size.x-24,250,900)
	scroll.resized.connect(resize_col)
	resize_col.call_deferred()
	return col

func show_controller_required(retry: Callable):
	var col = menu_page("Manette nécessaire pour jouer sur TV.")
	var info = text_label("Connecte une manette Bluetooth, puis réessaie.",28)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(info)
	col.add_child(button("RÉESSAYER",retry))
	col.add_child(button("RETOUR",show_menu))
	col.add_child(button("QUITTER",func(): get_tree().quit()))

func controller_connection(device: int, connected: bool):
	if connected:
		if controller_id < 0: controller_id = device
		physical_input = true
	else:
		if device != controller_id: return
		controller_id = -1
		var others = Input.get_connected_joypads()
		if not others.is_empty(): controller_id = others[0]
		last_left_trigger = false
		last_right_trigger = false
		if active:
			sprinting = false
			attack_queue.clear()
			jump_pressed = false
			dodge_pressed = false
			move_touch = Vector2.ZERO
			sync_stance_controls()
		if television and controller_id < 0 and is_instance_valid(world):
			if logbook and is_instance_valid(logbook.overlay): logbook.close_page()
			if is_instance_valid(stats_overlay): close_rpg_profile()
			show_menu.call_deferred()
		if controller_id < 0 and not television:
			physical_input = OS.has_feature("android") and not DisplayServer.is_touchscreen_available()
	sync_physical_input()

func sync_physical_input():
	if is_instance_valid(controls):
		if controls.visible == physical_input:
			controls.clear_held_input()
			controls.visible = not physical_input
		if not physical_input: sync_stance_controls()
	if is_instance_valid(pad_hint):
		pad_hint.visible = physical_input and controller_id >= 0

func menu_focus_scope() -> Node:
	if logbook and is_instance_valid(logbook.overlay): return logbook.overlay
	if is_instance_valid(stats_overlay): return stats_overlay
	if not active and is_instance_valid(ui) and ui.get_child_count() > 0: return ui.get_child(0)
	return null

func _process(delta):
	if not physical_input: return
	focus_poll -= delta
	if focus_poll > 0: return
	focus_poll = .15
	var scope = menu_focus_scope()
	var owner = get_viewport().gui_get_focus_owner()
	if scope == null:
		if is_instance_valid(owner): owner.release_focus()
		return
	if is_instance_valid(owner) and scope.is_ancestor_of(owner) and owner.is_visible_in_tree() and not owner.is_queued_for_deletion() and not (owner is BaseButton and owner.disabled):
		return
	PlatformProfile.configure_menu(scope)
	var first = PlatformProfile.first_focusable(scope)
	if first != null: first.grab_focus()

func physical_action(action: String):
	if not active: return
	match action:
		"punch":
			on_foot_action("punch_left" if input_punch_left else "punch_right")
			input_punch_left = not input_punch_left
		"kick":
			on_foot_action("kick_left" if input_kick_left else "kick_right")
			input_kick_left = not input_kick_left
		"crouch": on_foot_action("crouch_off" if crouching else "crouch_on")
		"sprint": on_foot_action("sprint_off" if sprinting else "sprint_on")
		"interact":
			if logbook and is_instance_valid(logbook.action) and logbook.action.visible and car_mode.is_empty():
				logbook.interact()
			else: on_foot_action("context")
		"view": cycle_view()
		"journal": open_journal()
		"menu": show_menu()
		_: on_foot_action(action)

func _input(event):
	if event is InputEventScreenTouch:
		if not television and physical_input:
			physical_input = false
			sync_physical_input()
		return
	if event is InputEventJoypadMotion or event is InputEventJoypadButton:
		if event is InputEventJoypadMotion and absf(event.axis_value) < .25 and event.axis not in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]: return
		if controller_id != -1 and event.device != controller_id: return
		controller_id = event.device
		physical_input = true
		sync_physical_input()
		if not active:
			if event is InputEventJoypadMotion:
				if event.axis == JOY_AXIS_TRIGGER_LEFT: last_left_trigger = event.axis_value > .55
				if event.axis == JOY_AXIS_TRIGGER_RIGHT: last_right_trigger = event.axis_value > .55
			if event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_B,JOY_BUTTON_BACK,JOY_BUTTON_START]:
				back_from_ui()
				get_viewport().set_input_as_handled()
			return
		if event is InputEventJoypadButton:
			if event.pressed:
				var action = PlatformProfile.action_for(event.button_index)
				if not action.is_empty(): physical_action(action)
			get_viewport().set_input_as_handled()
		elif event is InputEventJoypadMotion:
			if event.axis == JOY_AXIS_TRIGGER_LEFT:
				var held = event.axis_value > .55
				if held and not last_left_trigger: physical_action("interact")
				last_left_trigger = held
			elif event.axis == JOY_AXIS_TRIGGER_RIGHT:
				var held = event.axis_value > .55
				if held and not last_right_trigger: physical_action("power")
				last_right_trigger = held
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_ENTER,KEY_ESCAPE,KEY_TAB] or active:
			physical_input = true
			sync_physical_input()
		if active:
			var focused = get_viewport().gui_get_focus_owner()
			if is_instance_valid(focused): focused.release_focus()
		elif physical_input and event.keycode == KEY_ESCAPE:
			back_from_ui()
			get_viewport().set_input_as_handled()
	if active and event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		physical_input = true
		sync_physical_input()
		orbit = wrapf(orbit-event.relative.x*.005,-PI,PI)
		pitch = clampf(pitch-event.relative.y*.003,-.91,.54)
		get_viewport().set_input_as_handled()

func back_from_ui():
	if logbook and is_instance_valid(logbook.overlay):
		logbook.close_page()
	elif is_instance_valid(stats_overlay):
		close_rpg_profile()
	elif not active:
		if is_instance_valid(ui) and ui.get_child_count() > 0 and ui.get_child(0).has_node("HomeBackground"):
			get_tree().quit()
		else: show_menu()
