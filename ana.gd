extends Node2D
## Oyun döngüsü: tuşları oyuncu girdisine çevirir, Dunya'yı adımlar, olayları görünüme ve sese aktarır.
## Durum (Dunya) girdiden ayrıdır: her oyuncu için {"hareket","vur","sec","kur","patlat","yukselt"} sözlüğü verilir.

const KAYIT := "user://ocak_nobeti_kayit.json"
const SAG_SHIFT := 9001
const SAG_CTRL := 9002
const SAG_ALT := 9003

var dunya: Dunya
var sahne: Node2D
var arayuz: Control
var ses: Node
var mod := "menu" # menu, oyun, duraklat, son
var oyuncu_sayisi := 1
var kolay := false
var kayit: Dictionary = {}
var _menu_bot: Bot
var _oto_botlar: Array = []
var _tuslar: Dictionary = {}
var _tek_atim: Array = [{}, {}] # oyuncu başına bu karede basılan sec/kur/yukselt
var _son_t := -1.0
var _kazi_ses_t := 0.0
var _yaratik_ses_t := 0.0
var _args: Dictionary = {}
var _oto := false
var _sure_mantik := 0
var _sure_sahne := 0


var dokun: CanvasLayer # telefon tuşları
var market: CanvasLayer            # menüde ve oyun sonunda közle alışveriş
var ortak: CanvasLayer             # dil, ses seviyesi, paylaşma
var ara: CanvasLayer               # ara sahne bantları ve yazısı
var sahneler


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var k := a.trim_prefix("--").split("=", true, 1)
		_args[k[0]] = k[1] if k.size() > 1 else "1"
	sahne = preload("res://gorunum/sahne.gd").new()
	add_child(sahne)
	var ust := CanvasLayer.new()
	ust.layer = 10
	add_child(ust)
	arayuz = preload("res://gorunum/arayuz.gd").new()
	ust.add_child(arayuz)
	arayuz.istek.connect(_istek)
	arayuz.web = OS.has_feature("web") or OS.has_feature("android")   # çıkış düğmesi yok
	ses = preload("res://gorunum/ses.gd").new()
	add_child(ses)
	dokun = preload("res://gorunum/dokunmatik.gd").new()
	dokun.duzen = _dokun_duzen
	dokun.tiklanir = func(p: Vector2) -> bool: return arayuz._dugmeler.any(func(d: Array) -> bool: return (d[0] as Rect2).has_point(p))
	dokun.durak_yeri = Vector2(0.72, 0.0)
	add_child(dokun)
	ortak = preload("res://gorunum/ortak.gd").new()
	ortak.taban = 1.2
	ortak.adres = "https://furkiozknn.github.io/ocak-nobeti/"
	ortak.kaynak = ["Abstraction · FREE Music Loop Bundle · tallbeard.itch.io · CC0", "Polar_34 · Material Sound Effects · polar-34.itch.io · CC0",
		"The Soundrack · Archery Sound Pack · thesoundrack.itch.io · CC BY 4.0", "Dillon Becker · Super Dialogue Audio Pack · dillonbecker.itch.io · CC BY 4.0",
		"Nox Sound · Essentials Series · nox-sound-design.itch.io · CC0", "Ci · 400 Sounds Pack · ci.itch.io · CC0",
		"rubberduck · 25 CC0 bang, 80 CC0 creature SFX · opengameart.org · CC0", "NoisyRedFox, Anthousai, newagesoup, Bertsz, MickBoere · Freesound · CC0"]
	ortak.menude = func() -> bool:
		ortak.kose.y = 0.0 if mod == "menu" else 1.0 # duraklatmada malzeme sayacını örtmesin
		return mod in ["menu", "duraklat"] and not market.acik
	ortak.ana_menude = func() -> bool: return mod == "menu" and not market.acik
	ortak.paylas = _paylas_metni
	add_child(ortak)
	ara = preload("res://gorunum/ara_sahne.gd").new()
	add_child(ara)
	sahneler = preload("res://gorunum/ara_sahneler.gd").new(self)
	_yukle()
	_market_kur()
	if _args.has("boyut"):
		var b: PackedStringArray = str(_args["boyut"]).split("x")
		get_window().size = Vector2i(int(b[0]), int(b[1]))
	_menuye_don()
	if _args.has("ikon"):
		_ikon_ciz()
	elif _args.has("ekran") or _args.has("olc"):
		_otomatik_baslat()
	elif _args.has("tikla"):
		_tikla_testi()


# ---------------------------------------------------------------- akış

func _menuye_don() -> void:
	mod = "menu"
	arayuz.mod = "menu"
	_menu_dunyasi()


func _menu_dunyasi() -> void:
	dunya = Dunya.new()
	dunya.kur(randi() % 100000, 1)
	_menu_bot = Bot.new("hepsi", 0.8, 0.9, randi())
	sahne.yazilar_acik = false
	sahne.kur(dunya)
	arayuz.dunya = dunya


func oyun_ac(kisi: int, tohum: int = -1) -> void:
	oyuncu_sayisi = kisi
	dunya = Dunya.new()
	dunya.kolay = kolay
	if _args.has("dolu"): # --dolu: marketteki her şey alınmış
		for u: Dictionary in Veri.MARKET:
			dunya.kalici[u["id"]] = u["sinir"]
	elif not _oto and not _args.has("tikla"):
		dunya.kalici = _getirilen()
	dunya.kur(tohum if tohum >= 0 else randi() % 100000, kisi)
	sahne.yazilar_acik = true
	sahne.kur(dunya)
	arayuz.dunya = dunya
	arayuz.oyuncu_sayisi = kisi
	arayuz.mod = "oyun"
	arayuz.perde()
	arayuz.buyuk_yazi("1. Gün")
	mod = "oyun"
	_son_t = -1.0
	_tuslar = {}
	_tek_atim = [{}, {}]


func _istek(eylem: String, veri: Variant) -> void:
	ses.cal("tik")
	match eylem:
		"kisi":
			if int(veri) == 1 and _args.is_empty() and ara.ilk("giris"):
				sahneler.giris(oyun_ac.bind(1))
			else:
				oyun_ac(int(veri))
		"hikaye":
			sahneler.giris(_menuye_don)
		"zorluk":
			kolay = not kolay
			arayuz.kolay = kolay
			_kaydet()
		"ses":
			# Açık, müziksiz, kapalı arasında döner.
			if ses.acik and ses.muzik_acik:
				ses.muzik_acik = false
			elif ses.acik:
				ses.acik = false
			else:
				ses.acik = true
				ses.muzik_acik = true
			arayuz.ses_acik = ses.acik
			arayuz.muzik_acik = ses.muzik_acik
			_kaydet()
		"cikis":
			get_tree().quit()
		"surdur":
			mod = "oyun"
			arayuz.mod = "oyun"
		"tekrar":
			if mod == "duraklat" and not _oto and not dunya.bitti:   # biten nöbet zaten yazıldı
				_kazanci_yaz()
			oyun_ac(oyuncu_sayisi)
		"menu":
			if mod == "duraklat" and not _oto and not dunya.bitti:   # biten nöbet zaten yazıldı
				_kazanci_yaz()
			_menuye_don()
		"market":
			arayuz.visible = false
			market.ac()
		"sec_yapi":
			if mod == "oyun":
				_tek_atim[int(veri[0])]["sec_no"] = int(veri[1])
		"patlat":
			if mod == "oyun":
				_tek_atim[0]["patlat"] = true
		"yukselt":
			if mod == "oyun":
				for i in dunya.oyuncular.size():
					if dunya.ocakta(dunya.oyuncular[i]["p"]):
						_tek_atim[i]["yukselt"] = str(veri)
						break


# ---------------------------------------------------------------- market

func _market_kur() -> void:
	market = preload("res://gorunum/market.gd").new()
	market.urunler = Veri.MARKET
	market.depo = kayit
	market.para_anahtar = "koz"
	market.para_adi = "köz"
	market.esikler = Veri.MARKET_ESIK
	market.puan = func() -> int: return int(kayit["puan"])
	market.basari = _basari
	market.para_yolu = "Atlattığın her gece ve yendiğin yaratıklar köz bırakır."
	market.puan_yolu = "Atlatılan gece 10, yenilen yaratık 1, zafer 30 puan. Seviye yükseldikçe yeni ürün açılır."
	market.kaydet = _kaydet
	market.renk = {"zemin": Color(0.09, 0.08, 0.09), "kart": Color(0.16, 0.135, 0.125), "kenar": Color(0.42, 0.33, 0.24), "yazi": Renk.YAZI,
		"soluk": Color(0.78, 0.73, 0.66), "vurgu": Renk.ISIK, "uyari": Color(1.0, 0.5, 0.42)}
	market.ses = func(ad: String) -> void: ses.cal({"al": "yukseldi", "olmaz": "yetmez", "tus": "tik"}[ad])
	market.simge = arayuz.urun_ciz
	market.kapaninca = func() -> void:
		arayuz.visible = true
		_gorunus()
	arayuz.market = market
	_gorunus()
	add_child(market)


## Efsane ürünün başarısı tamam mı.
func _basari(id: String) -> bool:
	return int(kayit.get("zafer", 0)) >= int(Veri.EFSANE_ZAFER[id])


func _efsaneler() -> Array:
	return Veri.MARKET.filter(func(u: Dictionary) -> bool: return u.get("kd", "") == "e" and _basari(u["id"])).map(func(u: Dictionary) -> String: return u["ad"])


func _gorunus() -> void:
	sahne.baret = market.secili("baret")
	sahne.alev = market.secili("alev")


## Nöbete götürülenler: tek seferlikler çantadan çıkar.
func _getirilen() -> Dictionary:
	var c := {}
	for u: Dictionary in Veri.MARKET:
		var n: int = market.kullan(u["id"]) if u.get("tek", false) else market.adet(u["id"])
		if n > 0:
			c[u["id"]] = n
	_kaydet()
	return c


# ---------------------------------------------------------------- girdi

func _tus_kodu(e: InputEventKey) -> int:
	var k := int(e.physical_keycode if e.physical_keycode != 0 else e.keycode)
	if k == KEY_SHIFT and e.location == KEY_LOCATION_RIGHT:
		return SAG_SHIFT
	if k == KEY_CTRL and e.location == KEY_LOCATION_RIGHT:
		return SAG_CTRL
	if k == KEY_ALT and e.location == KEY_LOCATION_RIGHT:
		return SAG_ALT
	return k


func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey) or market.acik:
		return
	var k := _tus_kodu(e)
	if e.pressed and not e.echo:
		_tuslar[k] = true
		_tus_eylemi(k)
	elif not e.pressed:
		_tuslar.erase(k)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_tuslar = {}
		if mod == "oyun" and not _oto:
			mod = "duraklat"
			arayuz.mod = "duraklat"


## Oyuncu i'nin tuş takımı: [sol, sağ, yukarı, aşağı, vur, seç, kur, patlat].
func _takim(i: int) -> Array:
	var p1 := [[KEY_A], [KEY_D], [KEY_W], [KEY_S], [KEY_SPACE, KEY_F], [KEY_Q], [KEY_E], [KEY_R]]
	var p2 := [[KEY_LEFT], [KEY_RIGHT], [KEY_UP], [KEY_DOWN], [KEY_ENTER, KEY_KP_ENTER], [SAG_SHIFT, KEY_KP_1], [SAG_CTRL, KEY_KP_2], [SAG_ALT, KEY_KP_3]]
	if oyuncu_sayisi == 1:
		var t: Array = []
		for k in 8:
			t.append((p1[k] as Array) + (p2[k] as Array))
		return t
	return p1 if i == 0 else p2


func _tus_eylemi(k: int) -> void:
	match mod:
		"menu":
			if k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
				_istek("kisi", 1)
		"oyun":
			if k == KEY_ESCAPE:
				mod = "duraklat"
				arayuz.mod = "duraklat"
				return
			for i in oyuncu_sayisi:
				var t := _takim(i)
				if k in t[5]:
					_tek_atim[i]["sec"] = true
				if k in t[6]:
					_tek_atim[i]["kur"] = true
				if k in t[7]:
					_tek_atim[i]["patlat"] = true
			var yk := {KEY_1: "kazma", KEY_2: "silah", KEY_3: "zirh", KEY_4: "onar", KEY_KP_7: "kazma", KEY_KP_8: "silah", KEY_KP_9: "zirh", KEY_KP_4: "onar"}
			if yk.has(k):
				_istek("yukselt", yk[k])
		"duraklat":
			if k == KEY_ESCAPE:
				_istek("surdur", null)
		"son":
			if k in [KEY_ENTER, KEY_KP_ENTER] and arayuz._son_t > 0.8:
				_istek("tekrar", null)
			elif k == KEY_ESCAPE:
				_istek("menu", null)


## Oyun sonunda paylaşılacak cümle.
func _paylas_metni() -> String:
	if mod != "son" or _oto:
		return ""
	return "Ocak Nöbeti'nde ocağı %d gece korudum. Sen kaç gece dayanırsın?" % (dunya.gun if dunya.kazandi else dunya.gun - 1)

## Telefonda ekranda görünecek tuşlar.
func _dokun_duzen() -> Array:
	if mod != "oyun" or _oto:
		return []
	return [{"ad": "Vur", "tus": KEY_SPACE}, {"ad": "Kur", "tus": KEY_E}, {"ad": "Seç", "tus": KEY_Q}, {"ad": "Patlat", "tus": KEY_R}]


func _basili(kodlar: Array) -> bool:
	for k: int in kodlar:
		if _tuslar.has(k):
			return true
	return false


func _girdiler() -> Array:
	var sonuc: Array = []
	for i in oyuncu_sayisi:
		var t := _takim(i)
		var h := Vector2(float(_basili(t[1])) - float(_basili(t[0])), float(_basili(t[3])) - float(_basili(t[2])))
		var g := {"hareket": h, "vur": _basili(t[4]), "sec": _tek_atim[i].get("sec", false), "sec_no": _tek_atim[i].get("sec_no", -1), "kur": _tek_atim[i].get("kur", false),
			"patlat": _tek_atim[i].get("patlat", false),
			"yukselt": _tek_atim[i].get("yukselt", "")}
		sonuc.append(g)
	_tek_atim = [{}, {}]
	return sonuc


# ---------------------------------------------------------------- döngü

func _process(dt: float) -> void:
	arayuz.dokunmatik = dokun.aktif
	dt = minf(dt, 0.05)
	if mod == "menu":
		dunya.adim(dt, [_menu_bot.girdi(dunya, 0, dt)])
		for o: Dictionary in dunya.olaylar:
			if o["tur"] in ["kazdi", "oldu", "kule"]:
				sahne.olay(o)
		if dunya.bitti or dunya.t > 400.0:
			_menu_dunyasi()
	elif mod == "oyun":
		var t0 := Time.get_ticks_usec()
		var g: Array
		if _oto:
			g = []
			for i in oyuncu_sayisi:
				g.append(_oto_botlar[i].girdi(dunya, i, dt))
		else:
			g = _girdiler()
		dunya.adim(dt, g)
		_olaylari_isle()
		_sure_mantik += Time.get_ticks_usec() - t0
		_kazi_ses_t -= dt
		for o: Dictionary in dunya.oyuncular:
			if o["kaziyor"] and _kazi_ses_t <= 0.0:
				_kazi_ses_t = 0.17
				ses.cal("kazi", 0.9, -6.0)
		_yaratik_ses_t -= dt
		if _son_t >= 0.0:
			_son_t -= dt
			if _son_t < 0.0:
				if _args.is_empty() and not _oto and (dunya.kazandi or ara.ilk("yenilgi")):
					sahneler.call("zafer" if dunya.kazandi else "yenilgi", _son_ekran)
				else:
					_son_ekran()
	var t1 := Time.get_ticks_usec()
	sahne.guncelle(dt)
	_sure_sahne += Time.get_ticks_usec() - t1
	ses.surekli(dunya, dt, mod == "oyun")
	ses.muzik(mod != "menu" and dunya.gece, dt)


func _son_ekran() -> void:
	arayuz.oyun_sonu()
	mod = "son"


## Tek kişilik nöbette bir kez oynayan ara sahne mi?
func _bir_kez(ad: String) -> bool:
	return oyuncu_sayisi == 1 and _args.is_empty() and not _oto and mod == "oyun" and ara.ilk(ad)


func _olaylari_isle() -> void:
	for o: Dictionary in dunya.olaylar:
		sahne.olay(o)
		match o["tur"]:
			"kazdi":
				var v: String = o["verir"]
				if v == "kristal":
					ses.cal("kristal")
				elif v in ["komur", "demir"]:
					ses.cal("cevher")
				else:
					ses.cal("kirildi", 1.0, -4.0)
			"vurdu":
				ses.cal("vurdu")
			"savurdu":
				ses.cal("savurdu", 1.0, -6.0)
			"kurdu":
				ses.cal("kurdu")
			"yetmez":
				ses.cal("yetmez")
				arayuz.bildir("Malzeme yetmiyor.", Renk.KOTU, 1.5)
			"yer_yok":
				ses.cal("yetmez")
				var id: String = o["id"]
				arayuz.bildir("Dolgu ve duvar önündeki boş tünele konur." if id in ["dolgu", "duvar"] else "Buraya kurulmaz: boş bir tünelde dur.", Renk.KOTU, 2.0)
			"fici_yok":
				ses.cal("yetmez")
				arayuz.bildir("Barut fıçısı yok: gündüz yolun üstüne kur.", Renk.SOLUK, 1.8)
			"fici_bos":
				ses.cal("yetmez")
				arayuz.bildir("Fıçının yanında yaratık yok, bekle.", Renk.SOLUK, 1.5)
			"fitil":
				ses.cal("fitil")
			"patladi":
				ses.cal("patladi")
				if int(o["vurulan"]) >= 3:
					arayuz.bildir("Toplu gömüldüler: %d yaratık!" % int(o["vurulan"]), Renk.ISIK, 2.2)
			"gece_onarilmaz":
				arayuz.bildir("Ocak gece onarılmaz; sabahı bekle.", Renk.KOTU, 1.8)
			"ocaga_gel":
				arayuz.bildir("Yükseltmek için ocağa dön.", Renk.SOLUK, 1.5)
			"kaya":
				ses.cal("yetmez", 1.0, -6.0)
				arayuz.bildir("Bu kaya kırılmaz, çevresinden kaz.", Renk.YAZI, 2.5)
			"yukseldi":
				ses.cal("ors")
				ses.cal("yukseldi", 1.0, -3.0)
				var ad := {"kazma": "Kazma güçlendi!", "silah": "Kürek güçlendi!", "zirh": "Ocak zırhı kalınlaştı!", "onar": "Ocak onarıldı!"}
				arayuz.bildir(ad.get(o["id"], ""), Renk.ISIK, 2.0)
			"sec":
				ses.cal("tik", 1.3, -4.0)
			"gece":
				ses.cal("gece")
				arayuz.buyuk_yazi("%d. Gece" % int(o["gun"]))
				if int(o["gun"]) == Veri.GECE_SAYISI and _bir_kez("son_gece"):
					sahneler.son_gece(func() -> void: _tuslar = {})
			"sabah":
				ses.cal("sabah")
				arayuz.buyuk_yazi("%d. Gün" % int(o["gun"]))
				arayuz.bildir("Yaratıklar mağaralara kaçtı.", Renk.ISIK, 2.5)
			"yaratik":
				if _yaratik_ses_t <= 0.0:
					_yaratik_ses_t = 1.2
					ses.cal("yaratik", 1.0, -6.0)
			"kemirdi":
				ses.cal("kemirdi", 1.0, -8.0)
			"ocak_vuruldu":
				ses.cal("ocak")
				arayuz.bildir("Ocak vuruldu!", Renk.KOTU, 1.8)
			"oyuncu_yara":
				ses.cal("yara")
			"bayildi":
				ses.cal("bayildi")
				var kim := "Bayıldın, ocakta kalkacaksın." if oyuncu_sayisi == 1 else Renk.OYUNCU_AD[int(o["i"])] + " bayıldı, ocakta kalkacak."
				arayuz.bildir(kim, Renk.KOTU, 3.0)
			"kazik":
				ses.cal("kazik", 1.0, -5.0)
			"kule":
				ses.cal("kule", 1.0, -6.0)
			"oldu":
				ses.cal("oldu")
			"matkap":
				ses.cal("cevher" if o["verir"] in ["komur", "demir", "kristal"] else "kirildi", 0.8, -8.0)
			"matkap_bitti":
				ses.cal("tik", 0.7)
				arayuz.bildir("Matkap durdu: 1 demir geri alındı.", Renk.SOLUK, 2.0)
			"kapi_kirildi":
				ses.cal("kapi_kirildi")
				arayuz.bildir("Kapı kemirildi!", Renk.KOTU, 2.0)
			"yem_bitti":
				ses.cal("kemirdi", 0.8, -4.0)
			"asit":
				ses.cal("fitil", 0.7)
				if int(o["eriyen"]) > 0:
					arayuz.bildir("Kabarcık patladı, yapılar eridi!", Renk.KOTU, 2.2)
			"yol_acildi":
				ses.cal("yol")
				arayuz.bildir("Bir mağaraya yol açtın! Gece buradan gelirler.", Renk.GOZ, 4.0)
				if not dunya.gece and _bir_kez("yol"):
					sahneler.yol(func() -> void: _tuslar = {}, o["p"])
			"kor":
				ses.cal("yukseldi", 0.8)
				arayuz.bildir("Son kor tutuştu: ocak yeniden yanıyor!", Renk.ISIK, 4.0)
			"kazandi":
				ses.cal("kazandi")
				_oyun_bitti()
			"kaybetti":
				ses.cal("kaybetti")
				_oyun_bitti()


## Nöbetin közünü ve puanını kayda geçirir. Yarıda bırakılan nöbet de sayılır.
func _kazanci_yaz() -> void:
	var atlatilan := dunya.gun if dunya.kazandi else dunya.gun - 1
	kayit["en_iyi_gece"] = maxi(int(kayit.get("en_iyi_gece", 0)), atlatilan)
	if dunya.kazandi:
		kayit["zafer"] = int(kayit.get("zafer", 0)) + 1
	market.para_ekle(dunya.koz_kazanci())
	kayit["puan"] = int(kayit["puan"]) + dunya.nobet_puani()
	_kaydet()


func _oyun_bitti() -> void:
	_son_t = 1.6
	var eski_efsane := _efsaneler()
	var eski := int(kayit["puan"])
	arayuz.koz_kazanc = dunya.koz_kazanci()
	_kazanci_yaz()
	arayuz.yeni_urun = _efsaneler().filter(func(a: String) -> bool: return a not in eski_efsane) + market.acilanlar(eski, int(kayit["puan"]))


func _kaydet() -> void:
	if _oto:
		return
	kayit["ses"] = ses.acik
	kayit["muzik"] = ses.muzik_acik
	kayit["kolay"] = kolay
	var f := FileAccess.open(KAYIT, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(kayit))
	arayuz.kayit = kayit


func _yukle() -> void:
	if FileAccess.file_exists(KAYIT):
		var f := FileAccess.open(KAYIT, FileAccess.READ)
		if f:
			var v: Variant = JSON.parse_string(f.get_as_text())
			if v is Dictionary:
				kayit = v
				for a: String in ["puan", "en_iyi_gece", "zafer"]:      # bozuk alan oyunu durdurmasın
					if kayit.has(a) and not (kayit[a] is float):
						kayit.erase(a)
	Veri.kayit_tasi(kayit)
	ses.acik = bool(kayit.get("ses", true))
	ses.muzik_acik = bool(kayit.get("muzik", true))
	arayuz.muzik_acik = ses.muzik_acik
	kolay = bool(kayit.get("kolay", false))
	arayuz.ses_acik = ses.acik
	arayuz.kolay = kolay
	arayuz.kayit = kayit


# ---------------------------------------------------------------- otomasyon

func _otomatik_baslat() -> void:
	ses.acik = false
	var m: String = _args.get("mod", "oyun")
	if m == "market": # --sekme=1: özel ürünler. Kayda yazmaz.
		_oto = true
		kayit.merge({"koz": 9, "puan": 150, "gor": 2, "al": {"kapi": 1, "tugla": 1, "heybe": 2, "baret_mavi": 1, "baret_kristal": 1}, "sec": {"baret": "baret_kristal"}, "zafer": 1}, true)
		arayuz.visible = false
		market.ac(int(_args.get("sekme", "0")))
		await _bekle(1.0)
		_ekran_al()
		return
	if m == "menu":
		await _bekle(float(_args.get("bekle", "2.0")))
		_ekran_al()
		return
	_oto = true
	oyun_ac(int(_args.get("kisi", "1")), int(_args.get("tohum", "5")))
	_oto_botlar = []
	for i in oyuncu_sayisi:
		var rol := "hepsi" if oyuncu_sayisi == 1 else ("kazici" if i == 0 else "bekci")
		_oto_botlar.append(Bot.new(rol, 0.8, 0.95, 3 + i))
	var hedef := float(_args.get("sn", "0"))
	var dt := 1.0 / 30.0
	while dunya.t < hedef and not dunya.bitti:
		var g: Array = []
		for i in oyuncu_sayisi:
			g.append(_oto_botlar[i].girdi(dunya, i, dt))
		dunya.adim(dt, g)
	dunya.olaylar = []
	_oto = not _args.has("elle") # --elle: bot buraya kadar oynar, sonrası klavyeyle
	arayuz._gece_yazi_t = 0.0
	arayuz._perde = 0.0
	sahne.ani_kamera()
	if _args.has("temiz"):
		arayuz.visible = false
		sahne.yazilar_acik = false
	if _args.has("ocak_kamera"):
		sahne.ocak_kamera = true
	if _args.has("zoom"):
		sahne.sabit_zoom = float(_args["zoom"])
		sahne.ani_kamera()
	if m == "son":
		if not dunya.bitti:
			dunya.bitti = true
		arayuz.oyun_sonu()
		arayuz._son_t = 5.0
		mod = "son"
	for gz in str(_args.get("gizle", "")).split(",", false):
		match gz:
			"karo":
				sahne._maden.visible = false
			"nesne":
				sahne._nesne.visible = false
			"parlak":
				sahne._parlak.visible = false
			"isik":
				sahne._isik_dugum.visible = false
			"arayuz":
				arayuz.visible = false
	if _args.has("olc"):
		_sure_mantik = 0
		_sure_sahne = 0
		await _olc(float(_args["olc"]))
		return
	await _bekle(float(_args.get("bekle", "1.5")))
	_ekran_al()


## Tanıtım ikonu: karanlık tünelde baret fenerli madenci, arkada turkuaz gözler (512x512).
func _ikon_ciz() -> void:
	ses.acik = false
	sahne.visible = false
	arayuz.visible = false
	var ust := CanvasLayer.new()
	ust.layer = 20
	add_child(ust)
	var n := Node2D.new()
	ust.add_child(n)
	var merkez := get_viewport().get_visible_rect().size * 0.5
	n.draw.connect(func() -> void:
		var o := merkez
		n.draw_rect(Rect2(o - Vector2(256, 256), Vector2(512, 512)), Renk.KARA)
		# Tünel: kehribar ışıkla aydınlanan yatay oyuk.
		for k in 6:
			n.draw_circle(o + Vector2(-60, 40), 260.0 - k * 34.0, Color(Renk.ISIK, 0.05))
		n.draw_rect(Rect2(o + Vector2(-256, -40), Vector2(512, 170)), Renk.TUNEL * Color(0.8, 0.7, 0.6))
		for k in 8:
			var x := -256.0 + k * 64.0
			n.draw_rect(Rect2(o + Vector2(x, -110), Vector2(64, 70)), Renk.TAS * Color(0.5, 0.45, 0.4) if k % 2 == 0 else Renk.TOPRAK * Color(0.5, 0.45, 0.4))
			n.draw_rect(Rect2(o + Vector2(x, 130), Vector2(64, 126)), Renk.TOPRAK * Color(0.45, 0.4, 0.35) if k % 3 else Renk.TAS * Color(0.45, 0.4, 0.35))
		n.draw_rect(Rect2(o + Vector2(-256, -256), Vector2(512, 146)), Renk.KARA)
		# Kristal ve demir damarı.
		n.draw_colored_polygon(PackedVector2Array([o + Vector2(140, 150), o + Vector2(160, 190), o + Vector2(140, 230), o + Vector2(120, 190)]), Renk.KRISTAL)
		n.draw_rect(Rect2(o + Vector2(-200, 160), Vector2(26, 20)), Renk.DEMIR)
		var sahne_s: GDScript = preload("res://gorunum/sahne.gd")
		sahne_s.oyuncu_ciz(n, o + Vector2(-70, 66), 0, 5.2, Vector2.RIGHT, -0.5, false, false, 0.0)
		sahne_s.yaratik_ciz(n, o + Vector2(150, 40), "kemirgen", 3.6, 0.0, false, 0.0)
		sahne_s.yaratik_ciz(n, o + Vector2(190, -170), "surungen", 2.6, 0.0, false, 0.0)
		n.draw_rect(Rect2(o - Vector2(256, 256), Vector2(512, 512)), Renk.MUREKKEP, false, 10.0)
	)
	n.queue_redraw()
	await _bekle(0.6)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var kirp := img.get_region(Rect2i(Vector2i(merkez) - Vector2i(256, 256), Vector2i(512, 512)))
	kirp.save_png(str(_args["ikon"]))
	printerr("IKON ", _args["ikon"])
	get_tree().quit()


func _bekle(sn: float) -> void:
	await get_tree().create_timer(sn).timeout


func _ekran_al() -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(str(_args["ekran"]))
	printerr("EKRAN ", _args["ekran"], " ", img.get_size())
	get_tree().quit()


func _olc(sn: float) -> void:
	# Ekran tazeleme hızı ölçümü kısmasın: ölçerken dikey eşitleme kapalı.
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var kareler: Array = []
	var bas := Time.get_ticks_usec()
	var son := bas
	while (Time.get_ticks_usec() - bas) < sn * 1000000.0:
		await get_tree().process_frame
		var simdi := Time.get_ticks_usec()
		kareler.append((simdi - son) / 1000.0)
		son = simdi
	kareler.sort()
	var ort := 0.0
	for k: float in kareler:
		ort += k
	ort /= kareler.size()
	var yuzde1: float = kareler[int(kareler.size() * 0.99)]
	printerr("SURE mantik=%.2fms sahne=%.2fms (kare başı)" % [_sure_mantik / 1000.0 / kareler.size(), _sure_sahne / 1000.0 / kareler.size()])
	printerr("OLCUM pencere=%s kare=%d ort_fps=%.1f en_kotu_%%1_fps=%.1f yaratik=%d" % [str(get_window().size), kareler.size(), 1000.0 / ort, 1000.0 / yuzde1, dunya.yaratiklar.size()])
	get_tree().quit()


## Gerçek girdi testi: menü düğmeleri, kazma, seçme, kurma, yükseltme, duraklatma, iki kişi tuşları, oyun sonu.
func _tikla_testi() -> void:
	ses.acik = false
	var eski_kayit := FileAccess.file_exists(KAYIT)
	var sonuc: Array = []
	await _bekle(0.4)
	var z0 := kolay
	await _tikla(await _dugme_bul("zorluk", null))
	sonuc.append(["Zorluk düğmesi değiştirdi", kolay != z0])
	await _tikla(await _dugme_bul("zorluk", null))
	var h := await _dugme_bul("kisi", 1)
	sonuc.append(["menüde Tek kişi düğmesi", h.x > 0])
	await _tikla(h)
	sonuc.append(["tıklayınca oyun açıldı", mod == "oyun" and dunya.oyuncular.size() == 1])
	var p0: Vector2 = dunya.oyuncular[0]["p"]
	await _tus(KEY_S, 1.4)
	sonuc.append(["S ile aşağı kazdı", (dunya.oyuncular[0]["p"] as Vector2).y > p0.y + 0.8 and dunya.sayac["kazilan"] > 0])
	var p1: Vector2 = dunya.oyuncular[0]["p"]
	await _tus(KEY_LEFT, 0.8)
	sonuc.append(["tek kişide oklar da çalışır", (dunya.oyuncular[0]["p"] as Vector2).x < p1.x - 0.3])
	await _tus(KEY_Q, 0.05)
	await _tus(KEY_Q, 0.05)
	sonuc.append(["Q yapı seçti (iki basış: kazık)", int(dunya.oyuncular[0]["secili"]) == 2])
	dunya.canta = {"tas": 6, "komur": 4, "demir": 6, "kristal": 0}
	var c0 := dunya.yapilar.size()
	await _tus(KEY_E, 0.05)
	sonuc.append(["E kazık kurdu", dunya.yapilar.size() == c0 + 1])
	# Fıçı: R ile patlar.
	var fc := Vector2i(Veri.OCAK.x, Veri.YUZEY + 3)
	dunya.harita.koy(fc.x, fc.y, Veri.BOS)
	dunya.yapilar[fc] = {"tur": "barut", "omur": 1, "t": 0.0}
	dunya.oyuncular[0]["p"] = dunya.ocak_merkez()
	dunya._yaratik_cikar("dev", 0)
	dunya.yaratiklar[0]["p"] = Dunya.merkez(fc)
	await _tus(KEY_R, 0.05)
	await _bekle(0.8)
	sonuc.append(["R fıçıyı patlattı", dunya.sayac["patlama"] == 1])
	dunya.yaratiklar.clear()
	await _bekle(0.2)
	await _tus(KEY_1, 0.05)
	sonuc.append(["ocakta 1 kazmayı yükseltti", int(dunya.yukselt["kazma"]) == 1])
	await _tikla(await _dugme_bul("yukselt", "silah"))
	sonuc.append(["ocak panelinden tıklayarak yükseltti", int(dunya.yukselt["silah"]) == 1])
	await _tus(KEY_ESCAPE, 0.05)
	sonuc.append(["Esc duraklattı", mod == "duraklat"])
	var t0 := dunya.t
	await _bekle(0.3)
	sonuc.append(["duraklayınca zaman durdu", dunya.t == t0])
	await _tikla(await _dugme_bul("surdur", null))
	sonuc.append(["Devam düğmesi sürdürdü", mod == "oyun"])
	# İki kişi.
	_istek("menu", null)
	await _tikla(await _dugme_bul("kisi", 2))
	sonuc.append(["iki kişilik oyun açıldı", mod == "oyun" and dunya.oyuncular.size() == 2])
	var a0: Vector2 = dunya.oyuncular[0]["p"]
	var b0: Vector2 = dunya.oyuncular[1]["p"]
	await _tus(KEY_DOWN, 1.0)
	sonuc.append(["ok tuşu yalnız bekçiyi yürütür", (dunya.oyuncular[1]["p"] as Vector2).distance_to(b0) > 0.5 and (dunya.oyuncular[0]["p"] as Vector2).distance_to(a0) < 0.1])
	_tus_olay(KEY_SPACE, true)
	await get_tree().process_frame
	await get_tree().process_frame
	sonuc.append(["Boşluk kazıcıya vurdurur", float(dunya.oyuncular[0]["vurus_t"]) > 0.0 and float(dunya.oyuncular[1]["vurus_t"]) == 0.0])
	_tus_olay(KEY_SPACE, false)
	var e := InputEventKey.new()
	e.keycode = KEY_SHIFT
	e.physical_keycode = KEY_SHIFT
	e.location = KEY_LOCATION_RIGHT
	e.pressed = true
	get_viewport().push_input(e, true)
	await get_tree().process_frame
	await get_tree().process_frame
	sonuc.append(["Sağ Shift bekçinin yapısını seçer", int(dunya.oyuncular[1]["secili"]) == 1 and int(dunya.oyuncular[0]["secili"]) == 0])
	var e2 := e.duplicate()
	e2.pressed = false
	get_viewport().push_input(e2, true)
	# Sağ Alt: bekçi fıçıyı patlatır.
	var fk := Vector2i(Veri.OCAK.x, Veri.YUZEY + 12)
	dunya.harita.koy(fk.x, fk.y, Veri.BOS)
	dunya.yapilar[fk] = {"tur": "barut", "omur": 1, "t": 0.0}
	dunya._yaratik_cikar("dev", 0)
	dunya.yaratiklar[0]["p"] = Dunya.merkez(fk)
	var e3 := InputEventKey.new()
	e3.keycode = KEY_ALT
	e3.physical_keycode = KEY_ALT
	e3.location = KEY_LOCATION_RIGHT
	e3.pressed = true
	get_viewport().push_input(e3, true)
	for k in 20:
		if dunya.sayac["patlama"] > 0:
			break
		await _bekle(0.2)
	sonuc.append(["Sağ Alt fıçıyı patlattı", dunya.sayac["patlama"] == 1])
	var e4 := e3.duplicate()
	e4.pressed = false
	get_viewport().push_input(e4, true)
	# Oyun sonu.
	dunya.ocak_can = 0.0
	for k in 40: # yavaş bilgisayarda oyun saati gerçek saatten geri kalır
		if mod == "son":
			break
		await _bekle(0.25)
	sonuc.append(["ocak sönünce oyun sonu paneli", mod == "son" and not dunya.kazandi])
	await _bekle(0.5)
	await _tikla(await _dugme_bul("tekrar", null))
	sonuc.append(["Yeni harita düğmesi yeni oyun açtı", mod == "oyun" and dunya.t < 0.5 and dunya.oyuncular.size() == 2])
	# Oyunu başlatan parmak daha kalkmadan ekran tuşları gelir; geri tuşuyla durunca Devam yine ilk dokunuşta çalışır.
	_istek("menu", null)
	await _dokun(await _dugme_bul("kisi", 1))
	await _tus(KEY_ESCAPE, 0.05)
	var durdu := mod == "duraklat" and dunya.oyuncular.size() == 1
	await _dokun(await _dugme_bul("surdur", null))
	sonuc.append(["geri tuşundan sonra Devam ilk dokunuşta sürdürdü", durdu and mod == "oyun"])
	if not eski_kayit and FileAccess.file_exists(KAYIT):
		DirAccess.remove_absolute(KAYIT)
	var gecen := 0
	for s: Array in sonuc:
		printerr(("GECTI " if s[1] else "KALDI ") + str(s[0]))
		if s[1]:
			gecen += 1
	printerr("TIKLA SONUC %d/%d" % [gecen, sonuc.size()])
	get_tree().quit(0 if gecen == sonuc.size() else 1)


func _dugme_bul(eylem: String, veri: Variant) -> Vector2:
	await get_tree().process_frame
	await get_tree().process_frame
	for d: Array in arayuz._dugmeler:
		if d[1] == eylem and d[2] == veri:
			return (d[0] as Rect2).get_center()
	return Vector2(-1, -1)


func _tikla(p: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = p
	get_viewport().push_input(m, true)
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = p
	e.pressed = true
	get_viewport().push_input(e, true)
	await get_tree().process_frame
	var b := e.duplicate()
	b.pressed = false
	get_viewport().push_input(b, true)
	await get_tree().process_frame
	await get_tree().process_frame


## Motorun kendi yolundan dokunuş: menüde işe yarayan fare taklidi de denenir.
func _dokun(p: Vector2) -> void:
	for bas: bool in [true, false]:
		var e := InputEventScreenTouch.new()
		e.position = get_viewport().get_final_transform() * p
		e.pressed = bas
		Input.parse_input_event(e)
		await _bekle(0.1)


func _tus_olay(k: Key, basili: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = basili
	get_viewport().push_input(e, true)


func _tus(k: Key, sure: float) -> void:
	_tus_olay(k, true)
	await _bekle(sure)
	_tus_olay(k, false)
	await get_tree().process_frame
