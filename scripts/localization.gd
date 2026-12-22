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
["Achat encore indisponible dans cette version de test.","Purchases are not available in this test build.","Las compras no están disponibles en esta versión de prueba.","このテスト版では購入できません。","此测试版本暂不支持购买。","الشراء غير متاح في هذه النسخة الاختبارية.","이 테스트 빌드에서는 구매할 수 없습니다."],
["BOUTIQUE","STORE","TIENDA","ショップ","商店","المتجر","상점"],
["DÉBLOQUER LE JEU COMPLET","UNLOCK FULL GAME","DESBLOQUEAR JUEGO COMPLETO","製品版を解放","解锁完整版","فتح اللعبة الكاملة","전체 게임 잠금 해제"],
["RESTAURER MON ACHAT","RESTORE PURCHASE","RESTAURAR COMPRA","購入を復元","恢复购买","استعادة الشراء","구매 복원"],
["CONTINUER L’AVENTURE","CONTINUE ADVENTURE","CONTINUAR AVENTURA","冒険を続ける","继续冒险","متابعة المغامرة","모험 계속"],
["Jeu complet déverrouillé.","Full game unlocked.","Juego completo desbloqueado.","製品版を解放しました。","完整版已解锁。","تم فتح اللعبة الكاملة.","전체 게임 잠금 해제 완료."],
["Achat unique · jeu complet","One-time purchase · full game","Compra única · juego completo","買い切り · 製品版","一次购买 · 完整版","شراء مرة واحدة · اللعبة الكاملة","1회 구매 · 전체 게임"],
["Produit Google Play non disponible.","Google Play product unavailable.","Producto de Google Play no disponible.","Google Playの商品は利用できません。","Google Play 商品不可用。","منتج Google Play غير متاح.","Google Play 상품을 사용할 수 없습니다."],
["Clé de validation Google Play indisponible.","Google Play verification key unavailable.","Clave de verificación de Google Play no disponible.","Google Playの検証キーがありません。","Google Play 验证密钥不可用。","مفتاح التحقق من Google Play غير متاح.","Google Play 검증 키를 사용할 수 없습니다."],
["Paiement Google Play indisponible.","Google Play billing unavailable.","Pago de Google Play no disponible.","Google Playの決済は利用できません。","Google Play 付款不可用。","الدفع عبر Google Play غير متاح.","Google Play 결제를 사용할 수 없습니다."],
["Connexion à Google Play…","Connecting to Google Play…","Conectando con Google Play…","Google Playに接続中…","正在连接 Google Play…","جارٍ الاتصال بـ Google Play…","Google Play에 연결 중…"],
["Connexion interrompue. Réessaie.","Connection lost. Try again.","Conexión interrumpida. Inténtalo otra vez.","接続が切れました。もう一度お試しください。","连接中断，请重试。","انقطع الاتصال. حاول مجددًا.","연결이 끊겼습니다. 다시 시도하세요."],
["Achat non effectué. Réessaie.","Purchase incomplete. Try again.","Compra no realizada. Inténtalo otra vez.","購入できませんでした。もう一度お試しください。","购买未成功，请重试。","لم تتم عملية الشراء. حاول مجددًا.","구매가 완료되지 않았습니다. 다시 시도하세요."],
["Validation de l’achat…","Verifying purchase…","Verificando compra…","購入を確認中…","正在验证购买…","جارٍ التحقق من الشراء…","구매 확인 중…"],
["Vérification indisponible. Réessaie.","Verification unavailable. Try again.","Verificación no disponible. Inténtalo otra vez.","確認できませんでした。再試行してください。","暂时无法验证，请重试。","التحقق غير متاح. حاول مجددًا.","확인할 수 없습니다. 다시 시도하세요."],
["Paiement en attente.","Payment pending.","Pago pendiente.","お支払い保留中。","付款待处理。","الدفع قيد الانتظار.","결제 대기 중."],
["Aucun achat du jeu complet trouvé.","No full game purchase found.","No se encontró una compra del juego completo.","製品版の購入が見つかりません。","未找到完整版购买记录。","لم يتم العثور على شراء اللعبة الكاملة.","전체 게임 구매 내역을 찾을 수 없습니다."],
["Achat annulé.","Purchase canceled.","Compra cancelada.","購入をキャンセルしました。","购买已取消。","تم إلغاء الشراء.","구매가 취소되었습니다."],
["Validation de l’achat à réessayer.","Retry purchase verification.","Vuelve a verificar la compra.","購入の確認を再試行してください。","请重试购买验证。","أعد محاولة التحقق من الشراء.","구매 확인을 다시 시도하세요."],
["VOIX ET DIALOGUES","VOICE AND DIALOGUE","VOCES Y DIÁLOGOS","音声と会話","语音和对话","الأصوات والحوارات","음성 및 대화"],
["Activer les dialogues parlés","Enable spoken dialogue","Activar diálogos hablados","音声会話を有効にする","启用语音对话","تفعيل الحوارات الصوتية","음성 대화 켜기"],
["Langue des voix et sous-titres","Voice and subtitle language","Idioma de voces y subtítulos","音声・字幕の言語","语音和字幕语言","لغة الصوت والترجمة","음성 및 자막 언어"],
["Voix des habitants pendant l'exploration","Villager voices while exploring","Voces de habitantes durante la exploración","探索中の住民の声","探索时的居民语音","أصوات السكان أثناء الاستكشاف","탐험 중 주민 음성"],
["Préférer les voix Android si installées","Prefer installed Android voices","Preferir voces de Android instaladas","Android音声を優先","优先使用已安装的 Android 语音","تفضيل أصوات Android المثبتة","설치된 Android 음성 우선"],
["Volume des voix : %d %%","Voice volume: %d %%","Volumen de voces: %d %%","音声音量：%d %%","语音音量：%d %%","مستوى الصوت: %d %%","음성 볼륨: %d %%"],
["TESTER LA VOIX","TEST VOICE","PROBAR VOZ","音声を試す","测试语音","اختبار الصوت","음성 테스트"],
["ARRÊTER","STOP","DETENER","停止","停止","إيقاف","정지"],
["RÉÉCOUTER LA SCÈNE","REPLAY SCENE","REPETIR ESCENA","シーンを再生","重播场景","إعادة المشهد","장면 다시 듣기"],
["Le courrier de minuit","Midnight Mail","El correo de medianoche","真夜中の郵便","午夜邮件","بريد منتصف الليل","한밤의 우편"],
["La forêt qui écoute","The Listening Forest","El bosque que escucha","耳を澄ます森","倾听的森林","الغابة التي تصغي","귀 기울이는 숲"],
["La dette des horloges","The Clocks' Debt","La deuda de los relojes","時計の負債","时钟的债务","دين الساعات","시계의 빚"],
["L’adresse interdite","The Forbidden Address","La dirección prohibida","禁じられた宛先","禁忌地址","العنوان المحظور","금지된 주소"],
["L’océan dans la cabine","The Ocean in the Cabin","El océano en la cabina","船室の海","舱室中的海洋","المحيط في المقصورة","선실 속 바다"],
["La femme qui comptait les hivers","The Woman Who Counted Winters","La mujer que contaba inviernos","冬を数えた女","数着寒冬的女人","المرأة التي تعدّ الشتاءات","겨울을 세던 여인"],
["Une étoile à repriser","A Star to Mend","Una estrella que remendar","繕うべき星","待修补的星星","نجمة تحتاج إلى رتق","꿰매야 할 별"],
["Le port des îles absentes","The Harbor of Missing Islands","El puerto de las islas ausentes","消えた島々の港","消失群岛的港口","ميناء الجزر الغائبة","사라진 섬들의 항구"],
["Les prisonniers de Ganymède","The Prisoners of Ganymede","Los prisioneros de Ganímedes","ガニメデの囚人","木卫三的囚徒","سجناء غانيميد","가니메데의 죄수들"],
["La minute d’après","The Next Minute","El minuto siguiente","次の一分","下一分钟","الدقيقة التالية","다음 1분"],
["Une lettre pour personne","A Letter to No One","Una carta para nadie","誰にも宛てない手紙","寄给无人的信","رسالة بلا مرسل إليه","아무에게도 보내지 않은 편지"],
["Les mâts de cuivre","The Copper Masts","Los mástiles de cobre","銅のマスト","铜桅杆","الصواري النحاسية","구리 돛대"],
["À travers la tôle","Through the Metal","Tras la chapa","金属板の向こう","穿过金属板","عبر الصفيح","철판 너머"],
["Défense d’émettre","Forbidden Broadcast","Prohibido emitir","送信禁止","禁止发报","البث محظور","송신 금지"],
["Un coup pour oui","One Knock for Yes","Un golpe para el sí","一度叩けば「はい」","敲一下表示同意","طرقة واحدة تعني نعم","한 번 두드리면 예"],
["Les pieds au plafond","Feet on the Ceiling","Los pies en el techo","天井に足","脚踩天花板","الأقدام على السقف","천장에 발을"],
["Les mangeurs de voix","The Voice Eaters","Los devoradores de voces","声を食らう者","吞声者","آكلو الأصوات","목소리를 먹는 자들"],
["Miel de mémoire","Memory Honey","Miel de memoria","記憶の蜜","记忆之蜜","عسل الذكريات","기억의 꿀"],
["La classe à ciel ouvert","The Open-Air Classroom","La clase al aire libre","青空教室","露天教室","الفصل تحت السماء","야외 교실"],
["La greffe de minuit","The Midnight Graft","El injerto de medianoche","真夜中の接ぎ木","午夜嫁接","تطعيم منتصف الليل","한밤의 접목"],
["Le marché sans midi","The Market Without Noon","El mercado sin mediodía","正午のない市場","没有正午的市场","سوق بلا ظهيرة","정오가 없는 시장"],
["Dents de soleil","Sun Teeth","Dientes de sol","太陽の歯","太阳之齿","أسنان الشمس","태양의 이빨"],
["L’accord du puits","The Well's Accord","El acuerdo del pozo","井戸の調べ","井中的和音","نغمة البئر","우물의 화음"],
["Le prix d’une seconde","The Price of a Second","El precio de un segundo","一秒の代償","一秒的代价","ثمن الثانية","1초의 대가"],
["La porte du copiste","The Scribe's Door","La puerta del escriba","写字生の扉","抄写员之门","باب الناسخ","필경사의 문"],
["Station fantôme","Ghost Station","Estación fantasma","幽霊ステーション","幽灵空间站","محطة الأشباح","유령 정거장"],
["Sous les passerelles","Beneath the Walkways","Bajo las pasarelas","歩道橋の下","天桥之下","تحت الممرات","통로 아래"],
["Trois places libres","Three Free Seats","Tres plazas libres","三つの空席","三个空位","ثلاثة مقاعد شاغرة","빈자리 세 개"],
["Radio de fortune","Makeshift Radio","Radio improvisada","即席無線","临时电台","راديو مؤقت","임시 무전기"],
["La berceuse inachevée","The Unfinished Lullaby","La nana inconclusa","未完の子守唄","未完的摇篮曲","التهويدة الناقصة","미완의 자장가"],
["Les amarres noyées","The Sunken Moorings","Las amarras hundidas","沈んだ係留索","沉没的缆绳","المراسي الغارقة","가라앉은 계류줄"],
["La pompe des marées","The Tide Pump","La bomba de mareas","潮汐ポンプ","潮汐泵","مضخة المد والجزر","조수 펌프"],
["Le bruit de la coque","The Sound of the Hull","El ruido del casco","船体の音","船壳的声音","صوت الهيكل","선체의 소리"],
["L’écluse renversée","The Overturned Lock","La esclusa invertida","逆さの水門","倒置的船闸","البوابة المائية المقلوبة","뒤집힌 수문"],
["La dernière bulle","The Last Bubble","La última burbuja","最後の泡","最后一个气泡","الفقاعة الأخيرة","마지막 거품"],
["Le livre de givre","The Book of Frost","El libro de escarcha","霜の書","霜之书","كتاب الصقيع","서리의 책"],
["La piste qui craque","The Cracking Trail","El sendero que cruje","ひび割れる道","裂响的小径","الدرب المتشقق","갈라지는 길"],
["La vitre témoin","The Witness Pane","El cristal testigo","証人のガラス","见证之窗","الزجاج الشاهد","증인의 유리창"],
["La réserve blanche","The White Reserve","La reserva blanca","白い備蓄","白色储备","المخزون الأبيض","하얀 비축고"],
["L’autre côté du verre","The Other Side of Glass","El otro lado del cristal","ガラスの向こう側","玻璃的另一边","الجانب الآخر من الزجاج","유리 너머"],
["La flamme bleue","The Blue Flame","La llama azul","青い炎","蓝色火焰","اللهب الأزرق","푸른 불꽃"],
["Les voleurs de braise","The Ember Thieves","Los ladrones de brasas","残り火泥棒","余烬窃贼","لصوص الجمر","불씨 도둑들"],
["Sous la croûte","Beneath the Crust","Bajo la corteza","地殻の下","地壳之下","تحت القشرة","지각 아래"],
["Sable de comète","Comet Sand","Arena de cometa","彗星の砂","彗星之沙","رمال المذنب","혜성의 모래"],
["La trempe du vide","The Void's Tempering","El temple del vacío","虚空の焼き入れ","虚空淬炼","تقسية الفراغ","공허의 담금질"],
["Quai sans retour","The Pier of No Return","Muelle sin retorno","戻れない桟橋","无归码头","رصيف بلا عودة","돌아올 수 없는 부두"],
["Les ombres des îles","The Islands' Shadows","Las sombras de las islas","島々の影","群岛之影","ظلال الجزر","섬들의 그림자"],
["Le tunnel des vertiges","The Vertigo Tunnel","El túnel del vértigo","めまいのトンネル","眩晕隧道","نفق الدوار","현기증의 터널"],
["Un tir à travers le temps","A Shot Through Time","Un disparo a través del tiempo","時を貫く一撃","穿越时间的一击","طلقة عبر الزمن","시간을 꿰뚫는 한 발"],
["L’œil du passage","The Eye of the Passage","El ojo del paso","通路の目","通道之眼","عين الممر","통로의 눈"],
["Une voix dans la citerne","A Voice in the Tank","Una voz en la cisterna","貯水槽の声","水箱中的声音","صوت في الخزان","저수조 속 목소리"],
["La relève","The Relief","El relevo","交代","换岗","المناوبة","교대"],
["Le matricule zéro","Prisoner Number Zero","El prisionero número cero","囚人番号ゼロ","零号囚犯","السجين رقم صفر","죄수 번호 0"],
["Le treuil des mutins","The Mutineers' Winch","El torno de los amotinados","反乱者のウインチ","叛变者的绞盘","رافعة المتمردين","반란자들의 윈치"],
["Permission de décoller","Clearance for Takeoff","Permiso de despegue","離陸許可","起飞许可","إذن الإقلاع","이륙 허가"],
["Le village des souvenirs","The Village of Memories","El pueblo de los recuerdos","記憶の村","回忆之村","قرية الذكريات","기억의 마을"],
["Les bêtes de l’oubli","The Beasts of Oblivion","Las bestias del olvido","忘却の獣","遗忘之兽","وحوش النسيان","망각의 짐승들"],
["Le serment du père","The Father's Oath","El juramento del padre","父の誓い","父亲的誓言","قسم الأب","아버지의 맹세"],
["Le quatrième coup","The Fourth Knock","El cuarto golpe","四度目のノック","第四次敲击","الطرقة الرابعة","네 번째 노크"],
["Jusqu’au dernier nom","Until the Last Name","Hasta el último nombre","最後の名前まで","直到最后一个名字","حتى الاسم الأخير","마지막 이름까지"],
["ACCOMPLIE","COMPLETED","COMPLETADA","完了","已完成","مكتملة","완료"],
["EN COURS","IN PROGRESS","EN CURSO","進行中","进行中","قيد التقدم","진행 중"],
["À REJOINDRE","REACH OBJECTIVE","LLEGAR AL OBJETIVO","目的地へ","前往目标","الوصول إلى الهدف","목표 도달"],
["À VENIR","UPCOMING","PRÓXIMAMENTE","未開始","待开始","قادمة","예정"],
["MISSION ACCOMPLIE","MISSION COMPLETE","MISIÓN CUMPLIDA","ミッション完了","任务完成","اكتملت المهمة","임무 완료"],
["RÉÉCOUTER","REPLAY","REPETIR","再生","重播","إعادة الاستماع","다시 듣기"],
["COUPER LA VOIX","MUTE VOICE","SILENCIAR VOZ","音声停止","关闭语音","كتم الصوت","음성 끄기"],
["COMMENCER","START","COMENZAR","開始","开始","ابدأ","시작"],
["FERMER","CLOSE","CERRAR","閉じる","关闭","إغلاق","닫기"],
["REPRENDRE","RESUME","REANUDAR","再開","继续","استئناف","재개"],
["Récompense déjà obtenue","Reward already claimed","Recompensa ya obtenida","報酬受領済み","奖励已领取","تم الحصول على المكافأة مسبقًا","보상 수령 완료"]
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
	var locale = "fr" if DisplayServer.get_name() == "headless" else normalize(OS.get_locale())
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
