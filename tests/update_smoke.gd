extends SceneTree
const Updater = preload("res://scripts/update_service.gd")

func _initialize():
	call_deferred("run_test")

func run_test():
	assert(Updater.newer("v0.1.10","0.1.2"))
	assert(not Updater.newer("v0.1.2","0.1.2"))
	assert(not Updater.newer("v0.0.9","0.1.2"))
	assert(not Updater.newer("v0.2.0-beta","0.1.2"))
	var release = {"tag_name":"v0.1.3","draft":false,"prerelease":false,"assets":[{"name":"KAYRO.apk","size":1000,"browser_download_url":"https://github.com/Chasmet/Kayro/releases/download/v0.1.3/KAYRO.apk"}]}
	assert(Updater.release_asset(release,"0.1.2").get("version") == "0.1.3")
	release.assets[0].browser_download_url = "https://example.com/KAYRO.apk"
	assert(Updater.release_asset(release,"0.1.2").is_empty())
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.show_settings()
	await process_frame
	assert(is_instance_valid(game.update_status))
	assert(game.update_download_button.disabled)
	game.show_menu()
	await process_frame
	print("KAYRO_UPDATE_SMOKE_OK")
	quit(0)
