extends SceneTree
const Voice = preload("res://scripts/voice_director.gd")
const Book = preload("res://scripts/chronicles.gd")

func _initialize():
	call_deferred("test")

func test():
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	var v = g.voice
	assert(v.data.languages.size()==7 and v.data.speakers.size()==188)
	var files = 0
	var check_audio = OS.get_environment("KAYRO_VOICE_BANK")=="yes"
	for language in v.LANGUAGES:
		v.set_language(language)
		assert(v.data.languages[language].size()==188)
		for key in v.data.speakers:
			assert(not v.text(key).strip_edges().is_empty())
			if check_audio:
				var path = v.clip_path(key)
				assert(ResourceLoader.exists(path),"Missing voice: "+path)
				var clip = load(path) as AudioStream
				assert(clip and clip.get_length()>.15 and clip.get_length()<90.,"Invalid voice: "+path)
				files+=1
		assert(v.text("preview")!=v.data.languages.fr.preview or language=="fr")
	if check_audio:
		assert(files==1316)
		print("KAYRO_VOICE_AUDIO_OK ",files)
	v.set_language("fr")
	for c in range(10):
		assert(v.text(v.story_key(c,-1,"intro"))==Book.STORIES[c].intro)
		assert(v.text(v.story_key(c,-1,"ending"))==Book.STORIES[c].ending)
		for q in range(5):
			for field in ["line","reply","done"]:
				assert(v.text(v.story_key(c,q,field))==Book.STORIES[c].quests[q][field])
	# Settings persist separately from all campaign data.
	g.show_settings()
	await process_frame
	var options = g.ui.find_child("VoiceLanguage",true,false)
	assert(options and options.item_count==7)
	v.set_language("ja")
	v.set_volume(70)
	var reload = Voice.new()
	reload.load_settings()
	assert(reload.language=="ja" and reload.volume==70)
	reload.free()
	# Exercise the exact gameplay dialogue on the original first quest.
	g.expedition(0)
	g.set_physics_process(false)
	var j = g.logbook
	g.player.position = j.hub+Vector3.RIGHT
	j.show_page("brief")
	assert(not g.active and is_instance_valid(j.overlay))
	assert(v.last_sequence==["c00_intro","c00_q00_line","c00_q00_reply"])
	assert(v.current_key=="c00_intro" and v.current_text==v.data.languages.ja.c00_intro)
	assert(j.overlay.find_child("ReplayDialogue",true,false))
	assert(j.spoken(0,"line",Book.STORIES[0].quests[0].line)==v.data.languages.ja.c00_q00_line)
	j.close_page()
	assert(g.active and not v.busy())
	v.set_language("ar")
	assert(v.text("c00_q00_reply").contains("نيوكس"))
	v.set_language("ko")
	assert(v.play_keys(["c00_q00_line","c00_q00_reply"]))
	assert(v.busy() and v.current_speaker=="Sila")
	assert(not v.ambient("greet_0")) # Cannot interrupt a quest.
	v.stop()
	assert(not v.busy() and v.current_key=="")
	v.ambient_delay = 0.
	assert(v.ambient("greet_0"))
	v.stop()
	assert(not v.ambient("greet_1")) # Global cooldown.
	v.set_enabled(false)
	assert(not v.play_keys(["preview"]))
	v.set_enabled(true)
	v.set_language("zh")
	assert(v.play_keys(["boss_9"],"Varkhan"))
	assert(v.current_speaker=="Varkhan")
	g.clear_game()
	assert(not v.busy())
	await process_frame
	print("KAYRO_VOICE_SMOKE_OK languages=7 chapters=10 missions=50 keys=188")
	quit()
