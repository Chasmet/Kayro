extends Node

signal changed
const API = "https://api.github.com/repos/Chasmet/Kayro/releases/latest"
const DOWNLOAD_PREFIX = "https://github.com/Chasmet/Kayro/releases/download/"
const SETTINGS = "user://update_settings.cfg"
var auto_check: bool = false
var checking: bool = false
var available_version: String = ""
var download_url: String = ""
var status: String = "Recherche facultative. Le jeu fonctionne hors ligne."
var request: HTTPRequest

func _ready():
	var config = ConfigFile.new()
	if config.load(SETTINGS) == OK:
		auto_check = bool(config.get_value("updates","automatic",false))
	request = HTTPRequest.new()
	request.timeout = 12.0
	request.body_size_limit = 1048576
	add_child(request)
	request.request_completed.connect(_completed)

func installed_version() -> String:
	return str(ProjectSettings.get_setting("application/config/version","0.1.2"))

func set_automatic(enabled: bool):
	auto_check = enabled
	var config = ConfigFile.new()
	config.set_value("updates","automatic",enabled)
	if config.save(SETTINGS) != OK:
		status = "Impossible d'enregistrer le réglage."
	changed.emit()

static func parse_version(value: String) -> Array[int]:
	var out: Array[int] = []
	var normalized = value.trim_prefix("v")
	var parts = normalized.split(".")
	if parts.size() != 3:
		return out
	for part in parts:
		if part.is_empty() or not part.is_valid_int() or part.begins_with("-") or part.begins_with("+") or part.length() > 8:
			out.clear()
			return out
		out.append(int(part))
	return out

static func newer(candidate: String, installed: String) -> bool:
	var a = parse_version(candidate)
	var b = parse_version(installed)
	if a.size() != 3 or b.size() != 3:
		return false
	for i in range(3):
		if a[i] != b[i]:
			return a[i] > b[i]
	return false

static func release_asset(data: Dictionary, installed: String) -> Dictionary:
	if bool(data.get("draft",false)) or bool(data.get("prerelease",false)):
		return {}
	var tag = str(data.get("tag_name",""))
	if not newer(tag,installed):
		return {}
	if not data.get("assets",[]) is Array:
		return {}
	for asset in data.get("assets",[]):
		if not asset is Dictionary:
			continue
		var url = str(asset.get("browser_download_url",""))
		if asset.get("name","") == "KAYRO.apk" and url == DOWNLOAD_PREFIX + tag + "/KAYRO.apk" and int(asset.get("size",0)) > 0:
			return {"version":tag.trim_prefix("v"),"url":url}
	return {}

func check():
	if OS.has_feature("play_store"): return
	if checking:
		return
	checking = true
	available_version = ""
	download_url = ""
	status = "Recherche sur GitHub…"
	changed.emit()
	var err = request.request(API,["Accept: application/vnd.github+json","User-Agent: KAYRO-Android"])
	if err != OK:
		_fail("Connexion indisponible. Tu peux continuer à jouer.")

func _fail(reason: String):
	checking = false
	status = reason
	changed.emit()

func _completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray):
	checking = false
	if result != HTTPRequest.RESULT_SUCCESS:
		_fail("GitHub inaccessible. Le jeu reste disponible hors ligne.")
		return
	if code == 404:
		_fail("Aucune version publique distribuée pour le moment.")
		return
	if code != 200:
		_fail("Vérification indisponible (HTTP %d). Réessaie plus tard." % code)
		return
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if not parsed is Dictionary:
		_fail("Réponse de mise à jour invalide.")
		return
	var release = release_asset(parsed,installed_version())
	if release.is_empty():
		var tag = str(parsed.get("tag_name",""))
		if newer(tag,installed_version()):
			status = "Version plus récente, mais APK officiel indisponible."
		else:
			status = "Aucune mise à jour compatible disponible."
	else:
		available_version = release.version
		download_url = release.url
		status = "Version %s disponible." % available_version
	changed.emit()

func open_download():
	if OS.has_feature("play_store"): return
	if download_url.is_empty() or not download_url.begins_with(DOWNLOAD_PREFIX):
		return
	if OS.shell_open(download_url) != OK:
		status = "Impossible d'ouvrir le téléchargement."
	else:
		status = "Téléchargement ouvert. Valide ensuite l'installation Android."
	changed.emit()
