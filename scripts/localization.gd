extends RefCounted

const SETTINGS = "user://language.cfg"
const CODES = ["fr","en","es","ja","zh_CN","ar","ko"]
const NAMES = ["Français","English","Español","日本語","简体中文","العربية","한국어"]
# French source strings remain stable; all seven columns share identical formatting tokens.
const ROWS = [
["LES FRAGMENTS DE L'INFINI","THE FRAGMENTS OF INFINITY","LOS FRAGMENTOS DEL INFINITO","無限のかけら","无限碎片","شظايا اللانهاية","무한의 조각"],
["CONTINUER  ·  %02d  ·  Niv. %d","CONTINUE  ·  %02d  ·  Lv. %d","CONTINUAR  ·  %02d  ·  Niv. %d","続きから  ·  %02d  ·  Lv. %d","继续  ·  %02d  ·  等级 %d","متابعة  ·  %02d  ·  المستوى %d","계속  ·  %02d  ·  레벨 %d"],
["NOUVELLE PARTIE","NEW GAME","NUEVA PARTIDA","ニューゲーム","新游戏","لعبة جديدة","새 게임"],
["MES PARTIES  ·  10 cases","MY GAMES  ·  10 slots","MIS PARTIDAS  ·  10 espacios","セーブデータ  ·  10枠","我的存档  ·  10个栏位","ألعابي  ·  10 خانات","내 저장 데이터  ·  10칸"],
["MES PARTIES","MY GAMES","MIS PARTIDAS","セーブデータ","我的存档","ألعابي","내 저장 데이터"],
["MULTIJOUEUR  ·  Duel Wi-Fi","MULTIPLAYER  ·  Wi-Fi duel","MULTIJUGADOR  ·  Duelo Wi-Fi","マルチプレイ  ·  Wi-Fi対戦","多人游戏  ·  Wi-Fi对战","متعدد اللاعبين  ·  مبارزة Wi-Fi","멀티플레이  ·  Wi-Fi 대결"],
["CHAPITRES","CHAPTERS","CAPÍTULOS","チャプター","章节","الفصول","챕터"],
["PROFIL  ·  Niveau %d","PROFILE  ·  Level %d","PERFIL  ·  Nivel %d","プロフィール  ·  レベル %d","角色档案  ·  等级 %d","الملف  ·  المستوى %d","프로필  ·  레벨 %d"],
["RÉGLAGES","SETTINGS","AJUSTES","設定","设置","الإعدادات","설정"],
["COMMANDES","CONTROLS","CONTROLES","操作方法","操作说明","التحكم","조작법"],
["LANGUE","LANGUAGE","IDIOMA","言語","语言","اللغة","언어"],
["Version %s  •  Solo et réseau local","Version %s  •  Solo and local network","Versión %s  •  Solo y red local","バージョン %s  •  ソロ・ローカル通信","版本 %s  •  单人和局域网","الإصدار %s  •  فردي وشبكة محلية","버전 %s  •  싱글 및 로컬 네트워크"],
["RETOUR","BACK","VOLVER","戻る","返回","رجوع","뒤로"],
["SYSTÈME SOLAIRE","SOLAR SYSTEM","SISTEMA SOLAR","太陽系","太阳系","النظام الشمسي","태양계"],
["Mars","Mars","Marte","火星","火星","المريخ","화성"],
["Terre","Earth","Tierra","地球","地球","الأرض","지구"],
["Mercure","Mercury","Mercurio","水星","水星","عطارد","수성"],
["Vénus","Venus","Venus","金星","金星","الزهرة","금성"],
["Titan","Titan","Titán","タイタン","土卫六","تيتان","타이탄"],
["Europe","Europa","Europa","エウロパ","木卫二","يوروبا","유로파"],
["Io","Io","Ío","イオ","木卫一","آيو","이오"],
["Lune","Moon","Luna","月","月球","القمر","달"],
["Ganymède","Ganymede","Ganímedes","ガニメデ","木卫三","غانيميد","가니메데"],
["Pluton","Pluto","Plutón","冥王星","冥王星","بلوتو","명왕성"],
["Colosse de fer","Iron Colossus","Coloso de hierro","鉄の巨像","钢铁巨像","العملاق الحديدي","철의 거상"],
["NIVEAU %d","LEVEL %d","NIVEL %d","レベル %d","等级 %d","المستوى %d","레벨 %d"],
["PROFIL","PROFILE","PERFIL","プロフィール","角色档案","الملف","프로필"],
["JOURNAL","JOURNAL","DIARIO","日誌","日志","السجل","일지"],
["SAUVER","SAVE","GUARDAR","セーブ","保存","حفظ","저장"],
["MENU","MENU","MENÚ","メニュー","菜单","القائمة","메뉴"],
["VUE · SUIVI","VIEW · FOLLOW","CÁMARA · SEGUIMIENTO","視点 · 追跡","视角 · 跟随","الكاميرا · متابعة","시점 · 추적"],
["VUE · 1re P.","VIEW · FIRST PERSON","CÁMARA · 1.ª PERSONA","視点 · 一人称","视角 · 第一人称","الكاميرا · منظور أول","시점 · 1인칭"],
["VUE · LARGE","VIEW · WIDE","CÁMARA · AMPLIA","視点 · 広角","视角 · 广角","الكاميرا · واسعة","시점 · 와이드"],
["BOSS %d/%d · Niveau %d","BOSS %d/%d · Level %d","JEFE %d/%d · Nivel %d","ボス %d/%d · Lv. %d","首领 %d/%d · 等级 %d","الزعيم %d/%d · المستوى %d","보스 %d/%d · 레벨 %d"],
["ENNEMIS %d  ·  Niveau %d","ENEMIES %d  ·  Level %d","ENEMIGOS %d  ·  Nivel %d","敵 %d  ·  Lv. %d","敌人 %d  ·  等级 %d","الأعداء %d  ·  المستوى %d","적 %d  ·  레벨 %d"],
["FRAGMENT RÉCUPÉRÉ","FRAGMENT RECOVERED","FRAGMENTO RECUPERADO","かけらを回収","碎片已回收","تم استعادة الشظية","조각 회수 완료"],
["MONDE SUIVANT","NEXT WORLD","SIGUIENTE MUNDO","次の世界","下一个世界","العالم التالي","다음 세계"],
["LE CŒUR DE L'INFINI EST RESTAURÉ","THE HEART OF INFINITY IS RESTORED","EL CORAZÓN DEL INFINITO HA SIDO RESTAURADO","無限の心が復元された","无限之心已恢复","تمت استعادة قلب اللانهاية","무한의 심장이 복원되었습니다"],
["ACCUEIL","HOME","INICIO","ホーム","主页","الرئيسية","홈"],
["Mode léger · sans ombres, décor réduit","Light mode · no shadows, fewer details","Modo ligero · sin sombras, menos detalle","軽量モード · 影なし・簡易背景","轻量模式 · 无阴影、简化场景","وضع خفيف · بلا ظلال وتفاصيل أقل","경량 모드 · 그림자 없음, 간소화"],
["Musique et effets sonores","Music and sound effects","Música y efectos de sonido","音楽と効果音","音乐和音效","الموسيقى والمؤثرات الصوتية","음악 및 효과음"],
["MISE À JOUR AUTOMATIQUE","AUTOMATIC UPDATES","ACTUALIZACIÓN AUTOMÁTICA","自動更新","自动更新","التحديث التلقائي","자동 업데이트"],
["Version installée : %s","Installed version: %s","Versión instalada: %s","インストール済み: %s","已安装版本：%s","الإصدار المثبت: %s","설치된 버전: %s"],
["Vérifier au démarrage","Check at startup","Comprobar al iniciar","起動時に確認","启动时检查","التحقق عند التشغيل","시작 시 확인"],
["RECHERCHER UNE MISE À JOUR","CHECK FOR UPDATE","BUSCAR ACTUALIZACIÓN","更新を確認","检查更新","البحث عن تحديث","업데이트 확인"],
["TÉLÉCHARGER L'APK OFFICIEL","DOWNLOAD OFFICIAL APK","DESCARGAR APK OFICIAL","公式APKをダウンロード","下载官方APK","تنزيل APK الرسمي","공식 APK 다운로드"],
["Saut","Jump","Salto","ジャンプ","跳跃","قفز","점프"],
["Sprint","Sprint","Correr","ダッシュ","冲刺","ركض","달리기"],
["Poing","Punch","Puño","パンチ","拳击","لكمة","펀치"],
["Pied","Kick","Patada","キック","踢击","ركلة","킥"],
["Accroupi","Crouch","Agacharse","しゃがむ","蹲下","انحناء","웅크리기"],
["Coups","Moves","Golpes","技","招式","حركات","기술"],
["Esquive","Dodge","Esquivar","回避","闪避","تفادٍ","회피"],
["Poing G","L Punch","Puño I","左パンチ","左拳","لكمة يسار","왼 펀치"],
["Poing D","R Punch","Puño D","右パンチ","右拳","لكمة يمين","오른 펀치"],
["Pied G","L Kick","Patada I","左キック","左踢","ركلة يسار","왼 킥"],
["Pied D","R Kick","Patada D","右キック","右踢","ركلة يمين","오른 킥"],
["Double pied","Double kick","Doble patada","ダブルキック","双踢","ركلة مزدوجة","더블 킥"],
["Retour","Back","Volver","戻る","返回","رجوع","뒤로"],
["Effacer","Delete","Borrar","削除","删除","حذف","삭제"],
["ANNULER","CANCEL","CANCELAR","キャンセル","取消","إلغاء","취소"],
["EFFACER DÉFINITIVEMENT","DELETE PERMANENTLY","BORRAR DEFINITIVAMENTE","完全に削除","永久删除","حذف نهائي","영구 삭제"],
["Toute sa progression sera perdue.","All progress will be lost.","Se perderá todo el progreso.","すべての進行状況が失われます。","所有进度将丢失。","سيتم فقدان كل التقدم.","모든 진행 상황이 사라집니다."],
["Choisis une case libre.","Choose an empty slot.","Elige un espacio libre.","空き枠を選択してください。","选择空存档栏位。","اختر خانة فارغة.","빈 저장 칸을 선택하세요."],
["HÉBERGER","HOST","ALOJAR","ホスト","创建房间","استضافة","방 만들기"],
["REJOINDRE","JOIN","UNIRSE","参加","加入","انضمام","참가"],
["ADVERSAIRE","OPPONENT","RIVAL","対戦相手","对手","الخصم","상대"],
["ARÈNE  ·  WI-FI","ARENA  ·  WI-FI","ARENA  ·  WI-FI","アリーナ  ·  WI-FI","竞技场  ·  WI-FI","الحلبة  ·  WI-FI","아레나  ·  WI-FI"],
["Sauvegarde indisponible","Save unavailable","Guardado no disponible","セーブできません","存档不可用","الحفظ غير متاح","저장 불가"],
["Mises à jour via Google Play","Updates via Google Play","Actualizaciones en Google Play","Google Playで更新","通过 Google Play 更新","التحديثات عبر Google Play","Google Play에서 업데이트"],
["Niveau 1 gratuit","Level 1 free","Nivel 1 gratis","レベル1は無料","第1关免费","المستوى الأول مجاني","1단계 무료"],
["Les chapitres suivants seront disponibles après déblocage.","Further chapters require the full-game unlock.","Los capítulos siguientes requieren desbloquear el juego completo.","以降の章は製品版の解放が必要です。","后续章节需要解锁完整版。","تتطلب الفصول التالية فتح اللعبة الكاملة.","이후 챕터는 전체 게임 잠금 해제가 필요합니다."],
["Achat encore indisponible dans cette version de test.","Purchases are not available in this test build.","Las compras no están disponibles en esta versión de prueba.","このテスト版では購入できません。","此测试版本暂不支持购买。","الشراء غير متاح في هذه النسخة الاختبارية.","이 테스트 빌드에서는 구매할 수 없습니다."]
]

static var initialized = false

static func normalize(value: String) -> String:
	var code = value.replace("-", "_").split("_")[0].to_lower()
	if code == "zh": return "zh_CN"
	return code if code in CODES else "fr"

static func setup() -> void:
	if not initialized:
		for i in range(CODES.size()):
			var translation = Translation.new()
			translation.locale = CODES[i]
			for row in ROWS:
				translation.add_message(row[0], row[i])
			TranslationServer.add_translation(translation)
		initialized = true
	var cfg = ConfigFile.new()
	var locale = normalize(OS.get_locale())
	if cfg.load(SETTINGS) == OK:
		locale = normalize(str(cfg.get_value("language","code",locale)))
	TranslationServer.set_locale(locale)

static func choose(code: String) -> bool:
	if not code in CODES: return false
	var cfg = ConfigFile.new()
	cfg.set_value("language","code",code)
	if cfg.save(SETTINGS) != OK: return false
	TranslationServer.set_locale(code)
	return true

static func t(source: String) -> String:
	return str(TranslationServer.translate(source))
