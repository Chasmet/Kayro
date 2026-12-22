extends SceneTree

const Store = preload("res://scripts/play_store.gd")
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
	s.free()
	print("KAYRO_PLAY_BILLING_OK: private APK, trial gate, signed receipt, pending, failure, revocation")
	quit()
