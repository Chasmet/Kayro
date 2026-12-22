extends SceneTree

const Store = preload("res://scripts/play_store.gd")
func signed_receipt(crypto: Crypto, private_key: CryptoKey, product_id: String, token: String) -> Dictionary:
	var raw = JSON.stringify({"packageName":Store.PACKAGE,"productId":product_id,"purchaseToken":token,"purchaseState":0})
	return {"original_json":raw,"signature":Marshalls.raw_to_base64(crypto.sign(HashingContext.HASH_SHA1,raw.sha1_buffer(),private_key)),"purchase_token":token,"purchase_state":1,"is_acknowledged":true,"product_ids":[product_id]}

func _initialize():
	var s = Store.new()
	s.public_build = false
	assert(s.can_access(9))
	assert(not s.can_purchase())
	s.public_build = true
	assert(s.can_access(0) and not s.can_access(1) and not s.can_access(9))
	var crypto = Crypto.new()
	var private_key = crypto.generate_rsa(2048)
	var public_key = CryptoKey.new()
	assert(public_key.load_from_string(private_key.save_to_string(true),true)==OK)
	var payload = {"packageName":Store.PACKAGE,"productId":Store.PRODUCT,"purchaseToken":"test-token","purchaseState":0}
	var raw = JSON.stringify(payload)
	var signature = crypto.sign(HashingContext.HASH_SHA1,raw.sha1_buffer(),private_key)
	var receipt = {"original_json":raw,"signature":Marshalls.raw_to_base64(signature),"purchase_token":"test-token","purchase_state":1,"is_acknowledged":true}
	assert(Store.valid_receipt(receipt,public_key))
	var corrupt = receipt.duplicate()
	corrupt.purchase_token="wrong"
	assert(not Store.valid_receipt(corrupt,public_key))
	corrupt=receipt.duplicate()
	corrupt.original_json=raw.replace(Store.PACKAGE,"com.sync30.wrong")
	assert(not Store.valid_receipt(corrupt,public_key))
	payload.purchaseState=4
	var pending_raw = JSON.stringify(payload)
	corrupt=receipt.duplicate()
	corrupt.original_json=pending_raw
	corrupt.signature=Marshalls.raw_to_base64(crypto.sign(HashingContext.HASH_SHA1,pending_raw.sha1_buffer(),private_key))
	assert(not Store.valid_receipt(corrupt,public_key))
	s.public_key=public_key
	s._on_owned({"response_code":0,"purchases":[receipt.merged({"product_ids":[Store.PRODUCT]})]})
	assert(s.owned and s.can_access(9))
	s._on_owned({"response_code":12})
	assert(s.owned)
	s._on_owned({"response_code":0,"purchases":[]})
	assert(not s.owned and not s.can_access(1))
	var character = "kayro_character_test"
	var chapter = "kayro_chapter_test"
	s.extra_products = {character:{"type":"character"},chapter:{"type":"chapter"}}
	var c = signed_receipt(crypto,private_key,character,"character-token")
	var h = signed_receipt(crypto,private_key,chapter,"chapter-token")
	assert(Store.valid_receipt(c,public_key,character))
	assert(not Store.valid_receipt(c,public_key,chapter))
	assert(not Store.valid_receipt(c,public_key,Store.PRODUCT))
	assert(not s.can_access_extra(character))
	s._on_owned({"response_code":0,"purchases":[c]})
	assert(s.has_entitlement(character) and not s.can_access_extra(character) and not s.owned)
	var base = signed_receipt(crypto,private_key,Store.PRODUCT,"test-token")
	s._on_owned({"response_code":0,"purchases":[base,c,h]})
	assert(s.can_access(9) and s.can_access_extra(character) and s.can_access_extra(chapter))
	var restored = Store.new()
	restored.public_build = true
	restored.extra_products = s.extra_products.duplicate()
	restored.public_key = public_key
	restored._load_cache()
	assert(restored.can_access_extra(character) and restored.can_access_extra(chapter))
	restored.free()
	s._on_owned({"response_code":12})
	assert(s.can_access_extra(character) and s.can_access_extra(chapter))
	s._on_owned({"response_code":0,"purchases":[base,h]})
	assert(s.can_access(9) and not s.can_access_extra(character) and s.can_access_extra(chapter))
	s._on_owned({"response_code":0,"purchases":[h]})
	assert(not s.can_access(9) and s.has_entitlement(chapter) and not s.can_access_extra(chapter))
	s._on_owned({"response_code":0,"purchases":[base,h]})
	assert(s.can_access_extra(chapter) and not s.can_access_extra(character))
	s._on_owned({"response_code":0,"purchases":[]})
	assert(not s.owned and not s.has_entitlement(chapter))
	s.public_build = false
	assert(s.can_access_extra(character) and s.can_access_extra(chapter))
	assert(not s.can_access_extra("unknown") and not s.can_purchase_product(character))
	s.free()
	print("KAYRO_PLAY_BILLING_OK: private APK, trial gate, signed receipt, pending, failure, revocation, independent DLC, cross-product protection, cache")
	quit()
