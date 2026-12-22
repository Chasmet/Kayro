extends Node
## Google Play one-time non-consumable ownership. Personal APK has no billing client.
signal changed
const PRODUCT = "kayro_full_unlock"
const PACKAGE = "com.sync30.kayro.play"
const KEY_PATH = "res://play/billing_public_key.pem"
const CACHE_PATH = "user://play_entitlement.cfg"
const PLUGIN = "GodotGooglePlayBilling"
# High-entropy reviewer credential: only SHA-256 stored in the app. No purchase/receipt is fabricated.
const REVIEW_ACCESS_HASH = "2efdc42a340069aef82930a6accdcb82a94b3dfe0507cc4fcc64006cf3be0873"
const LOCALE = preload("res://scripts/localization.gd")
# Add each future, actually implemented expansion here; the product ID must match Play Console.
# Example types: character, chapter, cosmetic. Do not register unreleased content.
const EXTRA_PRODUCTS = {}
var extra_products: Dictionary = EXTRA_PRODUCTS.duplicate(true)
var public_build = OS.has_feature("play_store")
var review_access = false # Session-only; never stored as an entitlement.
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
var owned_receipts: Dictionary = {}
var product_offers: Dictionary = {}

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
	return index <= 0 or not public_build or owned or review_access

func authorize_review(code: String) -> bool:
	if not public_build or code.strip_edges().sha256_text() != REVIEW_ACCESS_HASH: return false
	review_access = true
	return true

func end_review() -> void:
	review_access = false

func registered_products() -> PackedStringArray:
	var ids = PackedStringArray([PRODUCT])
	for id in extra_products:
		if id is String and id != PRODUCT and not id.is_empty():
			ids.append(id)
	return ids

func has_entitlement(product_id: String) -> bool:
	if product_id == PRODUCT: return not public_build or owned
	if not extra_products.has(product_id): return false
	return not public_build or owned_receipts.has(product_id)

# Optional expansions never replace or reduce the ten chapters of the base game.
func can_access_extra(product_id: String) -> bool:
	return extra_products.has(product_id) and has_entitlement(PRODUCT) and has_entitlement(product_id)

func get_product_price(product_id: String) -> String:
	return str(product_offers.get(product_id,{}).get("price",""))

func can_purchase_product(product_id: String) -> bool:
	if not public_build or plugin == null or public_key == null: return false
	if product_id not in registered_products() or has_entitlement(product_id): return false
	if product_id != PRODUCT and not has_entitlement(PRODUCT): return false
	return product_offers.has(product_id)

func can_purchase() -> bool:
	return can_purchase_product(PRODUCT)

func restore():
	if not public_build or plugin == null: return
	if plugin.isReady():
		_on_connected()
	elif not connecting:
		connecting = true
		status = "Connexion à Google Play…"
		changed.emit()
		plugin.startConnection()

func _reset_offers():
	ready_for_purchase = false
	price = ""
	option_id = ""
	offer_id = ""
	product_offers.clear()

func _on_connected():
	connecting = false
	_reset_offers()
	plugin.queryProductDetails(registered_products(),"inapp")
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
	_reset_offers()
	status = "Connexion interrompue. Réessaie."
	changed.emit()

func _on_error(_code: int,_message: String):
	_on_disconnected()

func _on_products(response: Dictionary):
	_reset_offers()
	if int(response.get("response_code",-1))==0:
		for item in response.get("product_details",[]):
			if not item is Dictionary: continue
			var id = str(item.get("product_id",""))
			if id not in registered_products(): continue
			var offers = item.get("one_time_purchase_offer_details_list")
			if not offers is Array: continue
			for offer in offers:
				if not offer is Dictionary or offer.get("rental_details")!=null: continue
				# Use the base purchase option, not a promotional offer or a rental.
				if not str(offer.get("offer_id","")).is_empty() and offer.get("offer_id")!=null: continue
				var formatted = str(offer.get("formatted_price",""))
				if formatted.is_empty() or public_key == null: continue
				product_offers[id] = {"price":formatted,"option_id":str(offer.get("purchase_option_id","")),"offer_id":""}
				break
	price = get_product_price(PRODUCT)
	option_id = str(product_offers.get(PRODUCT,{}).get("option_id",""))
	ready_for_purchase = product_offers.has(PRODUCT)
	status = "Jeu complet déverrouillé." if owned else ("Achat unique · jeu complet" if ready_for_purchase else "Produit Google Play non disponible.")
	changed.emit()

func purchase():
	purchase_product(PRODUCT)

func purchase_product(product_id: String):
	if not can_purchase_product(product_id): return
	var offer: Dictionary = product_offers[product_id]
	var result: Dictionary = plugin.purchase(product_id,offer["option_id"],offer["offer_id"],false)
	if int(result.get("response_code",-1)) == 7:
		restore()
	elif int(result.get("response_code",-1)) != 0:
		status = "Achat non effectué. Réessaie."
		changed.emit()

# Google Play signs the exact original JSON (RSA with SHA-1).
# The signed package, exact product and token must agree; pending and canceled are never valid.
static func valid_receipt(receipt: Dictionary,key: CryptoKey,product_id: String = PRODUCT) -> bool:
	if key == null or product_id.is_empty(): return false
	var raw = str(receipt.get("original_json",""))
	var signature = Marshalls.base64_to_raw(str(receipt.get("signature","")))
	if raw.is_empty() or signature.is_empty() or not Crypto.new().verify(HashingContext.HASH_SHA1,raw.sha1_buffer(),signature,key):
		return false
	var data = JSON.parse_string(raw)
	if not data is Dictionary: return false
	if data.get("packageName","") != PACKAGE or int(data.get("purchaseState",-1)) != 0: return false
	var ids = data.get("productIds",[])
	if data.get("productId","") != product_id and (not ids is Array or product_id not in ids): return false
	var token = str(data.get("purchaseToken",data.get("token","")))
	return not token.is_empty() and token == str(receipt.get("purchase_token",""))

func _receipt_products(receipt: Dictionary) -> PackedStringArray:
	var ids = PackedStringArray()
	if int(receipt.get("purchase_state",-1))!=1: return ids
	for id in registered_products():
		if valid_receipt(receipt,public_key,id): ids.append(id)
	return ids

func _accept(receipt: Dictionary):
	if _receipt_products(receipt).is_empty(): return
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
	if not bool(receipt.get("is_acknowledged",false)): return
	var ids = _receipt_products(receipt)
	if ids.is_empty(): return
	for id in ids:
		owned_receipts[id] = receipt.duplicate()
	_sync_cache()
	status = "Jeu complet déverrouillé." if PRODUCT in ids else "Contenu supplémentaire déverrouillé."
	changed.emit()

func _sync_cache():
	owned = owned_receipts.has(PRODUCT)
	if owned_receipts.is_empty():
		if FileAccess.file_exists(CACHE_PATH):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(CACHE_PATH))
		return
	var cfg = ConfigFile.new()
	cfg.set_value("purchases","receipts",owned_receipts)
	if owned: cfg.set_value("purchase","receipt",owned_receipts[PRODUCT])
	if cfg.save(CACHE_PATH+".tmp") == OK:
		DirAccess.rename_absolute(ProjectSettings.globalize_path(CACHE_PATH+".tmp"),ProjectSettings.globalize_path(CACHE_PATH))

func _load_cache():
	var cfg = ConfigFile.new()
	if cfg.load(CACHE_PATH)!=OK: return
	var legacy = cfg.get_value("purchase","receipt",{})
	var receipts = cfg.get_value("purchases","receipts",{})
	owned_receipts.clear()
	if legacy is Dictionary and valid_receipt(legacy,public_key,PRODUCT) and bool(legacy.get("is_acknowledged",false)) and int(legacy.get("purchase_state",-1))==1:
		owned_receipts[PRODUCT] = legacy
	if receipts is Dictionary:
		for id in registered_products():
			var receipt = receipts.get(id,{})
			if receipt is Dictionary and bool(receipt.get("is_acknowledged",false)) and int(receipt.get("purchase_state",-1))==1 and valid_receipt(receipt,public_key,id):
				owned_receipts[id] = receipt
	owned = owned_receipts.has(PRODUCT)

func _on_owned(response: Dictionary):
	querying = false
	if int(response.get("response_code",-1))!=0:
		# Network errors are not proof of revocation.
		status = "Vérification indisponible. Réessaie."
		changed.emit()
		return
	var found: Dictionary = {}
	var pending = false
	for receipt in response.get("purchases",[]):
		if not receipt is Dictionary: continue
		var ids = _receipt_products(receipt)
		for id in ids: found[id] = true
		if int(receipt.get("purchase_state",-1))==2:
			for id in registered_products():
				if id in receipt.get("product_ids",[]): pending = true
		if not ids.is_empty(): _accept(receipt)
	# Revoke only missing individual rights after a successful authoritative response.
	for id in owned_receipts.keys():
		if not found.has(id): owned_receipts.erase(id)
	_sync_cache()
	status = "Paiement en attente." if pending else ("Jeu complet déverrouillé." if owned else "Aucun achat du jeu complet trouvé.")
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
	if int(response.get("response_code",-1))==0 and not _receipt_products(receipt).is_empty():
		receipt["is_acknowledged"] = true
		_mark_owned(receipt)
		_query_owned()
	else:
		status = "Validation de l’achat à réessayer."
		changed.emit()
