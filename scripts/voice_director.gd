extends Node
## One dialogue channel for the entire game: no overlapping dialogue, no web API,
## no per-save voice settings. Native speech is optional; the shipped bank is offline.
signal changed
const SETTINGS = "user://voice_settings.cfg"
const CATALOG = "res://assets/voice_text/catalog.json"
const LANGUAGES = ["fr","en","es","ja","zh","ar","ko"]
const NAMES = ["Français","English","Español","日本語","简体中文","العربية","한국어"]
const FEMALE = ["Sila","Amba","Lume","Esra","Tali","Mika","Nima","Maïa","Yane","Ola","Avi","Ume"]
var language = "fr"
var enabled = true
var ambient_enabled = true
var prefer_native = true
var volume = 85
var data: Dictionary = {}
var current_key = ""
var current_text = ""
var current_speaker = ""
var current_name_override = ""
var queue: Array[String] = []
var status = ""
var source = ""
var audio: AudioStreamPlayer
var speech_id = 0
var native_active = false
var native_started = false
var native_wait = 0.
var native_limit = 0.
var ambient_delay = 0.
var last_sequence: Array[String] = []

func _ready():
	var loaded = JSON.parse_string(FileAccess.get_file_as_string(CATALOG))
	if loaded is Dictionary: data = loaded
	load_settings()
	audio = AudioStreamPlayer.new()
	audio.name = "DialogueAudio"
	add_child(audio)
	audio.finished.connect(_next)
	audio.volume_db = linear_to_db(maxf(.001,volume/100.))
	if DisplayServer.get_name()!="headless" and DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_ENDED,_native_finished)
		DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_CANCELED,_native_cancelled)
	status = "Voix Android si disponibles, sinon doublage intégré." if prefer_native else "Doublage intégré · hors connexion"

func load_settings():
	var cfg = ConfigFile.new()
	if cfg.load(SETTINGS)!=OK: return
	var code = str(cfg.get_value("speech","language","fr"))
	language = code if LANGUAGES.has(code) else "fr"
	enabled = bool(cfg.get_value("speech","enabled",true))
	ambient_enabled = bool(cfg.get_value("speech","ambient",true))
	prefer_native = bool(cfg.get_value("speech","native",true))
	volume = clampi(int(cfg.get_value("speech","volume",85)),0,100)

func save_settings():
	var cfg = ConfigFile.new()
	cfg.set_value("speech","language",language)
	cfg.set_value("speech","enabled",enabled)
	cfg.set_value("speech","ambient",ambient_enabled)
	cfg.set_value("speech","native",prefer_native)
	cfg.set_value("speech","volume",volume)
	if cfg.save(SETTINGS)!=OK: status = "Impossible d'enregistrer les réglages vocaux."
	changed.emit()

func set_language(code: String):
	if not LANGUAGES.has(code): return
	stop()
	language = code
	save_settings()

func set_enabled(value: bool):
	enabled = value
	if not value: stop()
	save_settings()

func set_ambient(value: bool):
	ambient_enabled = value
	save_settings()

func set_native(value: bool):
	stop()
	prefer_native = value
	status = "Voix Android si disponibles, sinon doublage intégré." if value else "Doublage intégré · hors connexion"
	save_settings()

func set_volume(value: float):
	volume = clampi(roundi(value),0,100)
	if is_instance_valid(audio): audio.volume_db = linear_to_db(maxf(.001,volume/100.))
	if volume==0: stop()
	save_settings()

static func story_key(chapter: int,quest: int,field: String) -> String:
	return "c%02d_%s" % [chapter,field] if quest<0 else "c%02d_q%02d_%s" % [chapter,quest,field]

func text(key: String,fallback: String="") -> String:
	var langs: Dictionary = data.get("languages",{})
	var local: Dictionary = langs.get(language,{})
	return str(local.get(key,langs.get("fr",{}).get(key,fallback)))

func speaker(key: String) -> String:
	return str(data.get("speakers",{}).get(key,"Narrateur"))

func clip_path(key: String,code: String="") -> String:
	return "res://assets/voice_audio/%s/%s.ogg" % [language if code=="" else code,key]

func busy() -> bool:
	return current_key!="" or not queue.is_empty()

func play_keys(keys: Array,override_name: String="") -> bool:
	stop()
	if not enabled or volume==0 or keys.is_empty(): return false
	current_name_override = override_name
	for k in keys:
		if not text(str(k)).is_empty(): queue.append(str(k))
	last_sequence = queue.duplicate()
	_next()
	return busy()

func ambient(key: String,override_name: String="") -> bool:
	if not ambient_enabled or not enabled or volume==0 or busy() or ambient_delay>0.: return false
	if play_keys([key],override_name):
		ambient_delay = 11.
		return true
	return false

func stop():
	queue.clear()
	if is_instance_valid(audio):
		audio.stop()
		audio.stream = null
	var was_native = native_active
	native_active = false
	native_started = false
	speech_id += 1
	if was_native and DisplayServer.get_name()!="headless": DisplayServer.tts_stop()
	current_key = ""
	current_text = ""
	current_speaker = ""
	current_name_override = ""
	source = ""
	changed.emit()

func _next():
	native_active = false
	if is_instance_valid(audio):
		audio.stop()
		audio.stream = null
	if queue.is_empty():
		current_key = ""
		current_text = ""
		current_speaker = ""
		current_name_override = ""
		source = ""
		changed.emit()
		return
	current_key = queue.pop_front()
	current_text = text(current_key)
	current_speaker = current_name_override if current_name_override!="" else speaker(current_key)
	speech_id += 1
	# Headless tests exercise the real queue and text without invoking OS audio.
	if DisplayServer.get_name()=="headless":
		source = "test"
		changed.emit()
		_headless_complete.call_deferred(speech_id)
		return
	if prefer_native and _try_native():
		changed.emit()
		return
	_play_embedded()

func _headless_complete(id: int):
	if id==speech_id and current_key!="": _next()

func _try_native() -> bool:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH): return false
	var candidates = DisplayServer.tts_get_voices_for_language(language)
	var available: Array[String] = []
	for id in candidates:
		var low = id.to_lower()
		# Never deliberately request the engine's explicitly cloud-only voices.
		if not "network" in low and not "online" in low: available.append(id)
	if available.is_empty(): return false
	var role = speaker(current_key)
	var voice_id = available[posmod(role.hash(),available.size())]
	var pitch = 1.14 if FEMALE.has(role) else (.80 if role=="Gardien" else (.94 if role=="Kayro" else 1.0))
	if role=="Iria": pitch=1.28
	native_active = true
	native_started = false
	native_wait = 2.
	native_limit = maxf(10.,current_text.length()/6.+8.)
	source = "android"
	status = "Voix du système"
	DisplayServer.tts_speak(current_text,voice_id,volume,pitch,.94,speech_id,true)
	return true

func _native_finished(id):
	if native_active and id==speech_id:
		native_active = false
		_continue.call_deferred(id)

func _continue(id):
	if id==speech_id and current_key!="": _next()

func _native_cancelled(id):
	if native_active and id==speech_id:
		native_active = false
		_fallback.call_deferred(id)

func _fallback(id):
	if speech_id!=id or current_key=="": return
	native_active = false
	if DisplayServer.get_name()!="headless": DisplayServer.tts_stop()
	_play_embedded()

func _play_embedded():
	var path = clip_path(current_key)
	if ResourceLoader.exists(path):
		var stream = load(path) as AudioStream
		if stream and stream.get_length()>0:
			audio.stream = stream
			audio.volume_db = linear_to_db(maxf(.001,volume/100.))
			audio.play()
			source = "embedded"
			status = "Doublage intégré · hors connexion"
			changed.emit()
			return
	status = "Voix indisponible · sous-titres conservés"
	changed.emit()
	_continue.call_deferred(speech_id)

func _process(delta):
	ambient_delay = maxf(0.,ambient_delay-delta)
	if not native_active: return
	native_wait -= delta
	native_limit -= delta
	if DisplayServer.tts_is_speaking(): native_started = true
	if (not native_started and native_wait<=0.) or native_limit<=0.:
		_fallback(speech_id)
	elif native_started and not DisplayServer.tts_is_speaking() and native_wait<=0.:
		_native_finished(speech_id)
