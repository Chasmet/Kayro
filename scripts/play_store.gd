extends Node
## Google Play one-time non-consumable ownership. Personal APK has no billing client.
signal changed
const PRODUCT = "kayro_full_unlock"
const PACKAGE = "com.sync30.kayro.play"
const KEY_PATH = "res://play/billing_public_key.pem"
const CACHE_PATH = "user://play_entitlement.cfg"
const PLUGIN = "GodotGooglePlayBilling"
const LOCALE = preload("res://scripts/localization.gd")
var public_build = OS.has_feature("play_store")
var plugin = null
var public_key: CryptoKey
var ready_for_purchase = false
var owned = false
var price = ""
var option_id = ""
var offer_id = ""
var status = "Connexion à Google Play…"
var connecting = false
var pending_ack: Dictionary = {}
var querying = false

func _ready():
	if not public_build: return
	var pem = FileAccess.get_file_as_string(KEY_PATH)
	public_key = CryptoKey.new()
	if pem.is_empty() or public_key.load_from_string(pem,true) != OK:
		public_key = null
		status = "Clé de validation Google Play indisponible."
		return
	_load_cache()
	if not Engine.has_singleton(PLUGIN):
		status = "Paiement Google Play indisponible."
		return
	plugin = Engine.get_singleton(PLUGIN)
	plugin.connected.connect(_on_connected)
	plugin.disconnected.connect(_on_disconnected)
	plugin.connect_error.connect(_on_error)
	plugin.query_product_details_response.connect(_on_products)
	plugin.query_purchases_response.connect(_on_owned)
	plugin.on_purchase_updated.connect(_on_purchase)
	plugin.acknowledge_purchase_response.connect(_on_ack)
	plugin.initPlugin()
	restore()

func _exit_tree():
	if plugin != null:
		plugin.endConnection()

func _notification(what):
	if what == NOTIFICATION_APPLICATION_RESUMED and public_build and plugin != null:
		restore()

func can_access(index: int) -> bool:
	return index <= 0 or not public_build or owned

func can_purchase() -> bool:
	return public_build and plugin != null and public_key != null and ready_for_purchase and not owned

func restore():
	if not public_build or plugin == null: return
	if plugin.isReady():
		_on_connected()
	elif not connecting:
		connecting = true
		status = "Connexion à Google Play…"
		changed.emit()
		plugin.startConnection()

func _on_connected():
	connecting = false
	ready_for_purchase = false
	price = ""
	plugin.queryProductDetails(PackedStringArray([PRODUCT]),"inapp")
	_query_owned()
	changed.emit()

func _query_owned():
	if querying or plugin == null or not plugin.isReady(): return
	querying = true
	plugin.queryPurchases("inapp",false)

func _on_disconnected():
	connecting = false
	querying = false
	pending_ack.clear()
	ready_for_purchase = false
	status = "Connexion interrompue. Réessaie."
	changed.emit()

func _on_error(_code: int,_message: String):
	_on_disconnected()

func _on_products(response: Dictionary):
	ready_for_purchase = false
	price = ""
	if int(response.get("response_code",-1))==0:
		for item in response.get("product_details",[]):
			if not item is Dictionary or item.get("product_id","")!=PRODUCT: continue
			var offers = item.get("one_time_purchase_offer_details_list")
			if not offers is Array: continue
			for offer in offers:
				if not offer is Dictionary or offer.get("rental_details")!=null: continue
				# Use the base purchase option, not a promotional offer or a rental.
				if not str(offer.get("offer_id","")).is_empty() and offer.get("offer_id")!=null: continue
				price = str(offer.get("formatted_price",""))
				option_id = str(offer.get("purchase_option_id",""))
				offer_id = ""
				ready_for_purchase = not price.is_empty() and public_key != null
				break
			if ready_for_purchase: break
	status = "Jeu complet déverrouillé." if owned else ("Achat unique · jeu complet" if ready_for_purchase else "Produit Google Play non disponible.")
	changed.emit()

func purchase():
	if not can_purchase(): return
	var result: Dictionary = plugin.purchase(PRODUCT,option_id,offer_id,false)
	if int(result.get("response_code",-1)) == 7:
		restore()
	elif int(result.get("response_code",-1)) != 0:
		status = "Achat non effectué. Réessaie."
		changed.emit()

# Google Play signs the exact original JSON (RSA with SHA-1).
# The signed package, product and token must agree; pending and canceled are never valid.
static func valid_receipt(receipt: Dictionary,key: CryptoKey) -> bool:
	if key == null: return false
	var raw = str(receipt.get("original_json",""))
	var signature = Marshalls.base64_to_raw(str(receipt.get("signature","")))
	if raw.is_empty() or signature.is_empty() or not Crypto.new().verify(HashingContext.HASH_SHA1,raw.sha1_buffer(),signature,key):
		return false
	var data = JSON.parse_string(raw)
	if not data is Dictionary: return false
	if data.get("packageName","") != PACKAGE or int(data.get("purchaseState",-1)) != 0: return false
	var ids = data.get("productIds",[])
	if data.get("productId","") != PRODUCT and (not ids is Array or PRODUCT not in ids): return false
	var token = str(data.get("purchaseToken",data.get("token","")))
	return not token.is_empty() and token == str(receipt.get("purchase_token",""))

func _accept(receipt: Dictionary):
	if int(receipt.get("purchase_state",-1))!=1 or not valid_receipt(receipt,public_key): return
	if bool(receipt.get("is_acknowledged",false)):
		_mark_owned(receipt)
		return
	var token = str(receipt.get("purchase_token",""))
	if pending_ack.has(token) or plugin == null: return
	pending_ack[token] = receipt.duplicate()
	plugin.acknowledgePurchase(token)
	status = "Validation de l’achat…"
	changed.emit()

func _mark_owned(receipt: Dictionary):
	owned = true
	var cfg = ConfigFile.new()
	cfg.set_value("purchase","receipt",receipt)
	if cfg.save(CACHE_PATH+".tmp") == OK:
		DirAccess.rename_absolute(ProjectSettings.globalize_path(CACHE_PATH+".tmp"),ProjectSettings.globalize_path(CACHE_PATH))
	status = "Jeu complet déverrouillé."
	changed.emit()

func _load_cache():
	var cfg = ConfigFile.new()
	if cfg.load(CACHE_PATH)!=OK: return
	var receipt = cfg.get_value("purchase","receipt",{})
	owned = receipt is Dictionary and valid_receipt(receipt,public_key) and bool(receipt.get("is_acknowledged",false))

func _revoke():
	owned = false
	if FileAccess.file_exists(CACHE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CACHE_PATH))

func _on_owned(response: Dictionary):
	querying = false
	if int(response.get("response_code",-1))!=0:
		# A network error is not proof of revocation.
		status = "Vérification indisponible. Réessaie."
		changed.emit()
		return
	var found = false
	var pending = false
	for receipt in response.get("purchases",[]):
		if not receipt is Dictionary: continue
		var ids = receipt.get("product_ids",[])
		if PRODUCT not in ids: continue
		if int(receipt.get("purchase_state",-1))==2: pending = true
		if int(receipt.get("purchase_state",-1))==1 and valid_receipt(receipt,public_key):
			found = true
			_accept(receipt)
	if not found:
		_revoke()
		status = "Paiement en attente." if pending else "Aucun achat du jeu complet trouvé."
		changed.emit()

func _on_purchase(response: Dictionary):
	var code = int(response.get("response_code",-1))
	if code == 0:
		for receipt in response.get("purchases",[]):
			if not receipt is Dictionary: continue
			if int(receipt.get("purchase_state",-1))==2:
				status = "Paiement en attente."
				changed.emit()
			else: _accept(receipt)
		_query_owned()
	elif code == 7:
		restore()
	else:
		status = "Achat annulé." if code == 1 else "Achat non effectué. Réessaie."
		changed.emit()

func _on_ack(response: Dictionary):
	var token = str(response.get("token",""))
	if not pending_ack.has(token): return
	var receipt: Dictionary = pending_ack[token]
	pending_ack.erase(token)
	if int(response.get("response_code",-1))==0 and valid_receipt(receipt,public_key):
		receipt["is_acknowledged"] = true
		_mark_owned(receipt)
		_query_owned()
	else:
		status = "Validation de l’achat à réessayer."
		changed.emit()
