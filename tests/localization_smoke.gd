extends SceneTree

const Locale = preload("res://scripts/localization.gd")
const Story = preload("res://scripts/chronicles.gd")

func _initialize():
	Locale.setup()
	assert(Locale.CODES.size() == 7)
	var keys = {}
	for row in Locale.ROWS:
		assert(not keys.has(row[0]))
		keys[row[0]] = true
	var count=0
	for i in range(Story.STORIES.size()):
		assert(keys.has(Story.STORIES[i].title))
		for q in Story.STORIES[i].quests:
			assert(keys.has(q.name) and keys.has(q.item))
			count+=1
		for task in Story.TASKS[i]:
			assert(keys.has(task))
	assert(count==50)
	for i in range(Locale.CODES.size()):
		var code = Locale.CODES[i]
		assert(Locale.choose(code))
		assert(Locale.normalize(TranslationServer.get_locale()) == code)
		for row in Locale.ROWS:
			assert(row.size() == 7)
			assert(Locale.t(row[0]) == row[i])
		assert((Locale.t("NIVEAU %d") % 12).contains("12"))
		assert((Locale.t("CONTINUER  ·  %02d  ·  Niv. %d") % [1,12]).contains("12"))
	assert(Locale.normalize("zh_Hans_CN") == "zh_CN")
	assert(Locale.normalize("ko_KR") == "ko")
	assert(Locale.normalize("ar_SA") == "ar")
	assert(Locale.normalize("de_DE") == "fr")
	assert(not Locale.choose("de"))
	assert(Locale.choose("ja"))
	Locale.setup()
	assert(Locale.normalize(TranslationServer.get_locale()) == "ja")
	print("KAYRO_LOCALIZATION_OK: seven languages, formats, selection and persistence")
	quit()
