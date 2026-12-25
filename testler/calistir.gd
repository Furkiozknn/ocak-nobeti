extends SceneTree
## Mantık testleri: godot --headless --path . -s res://testler/calistir.gd

var gecen := 0
var kalan := 0


func dogru(k: bool, ad: String) -> void:
	if k:
		gecen += 1
	else:
		kalan += 1
		print("KALDI: ", ad)


func _init() -> void:
	var t0 := Time.get_ticks_msec()
	seed(1) # yaratıkların çıkış yeri rastgele; tohumsuz bot testi bazen kaybediyordu
	_harita()
	_kazi_hareket()
	_ilk_dakika()
	_alanlar()
	_yeni_kurallar()
	_surum02()
	_barut()
	_yaratiklar()
	_yapilar()
	_yeni_yapilar()
	_market()
	_dongu()
	if OS.get_environment("HIZLI") != "1": # HIZLI=1: bot oyunları atlanır
		_botlar()
	print("SONUÇ: %d doğrulama geçti, %d kaldı (%d ms)" % [gecen, kalan, Time.get_ticks_msec() - t0])
	quit(1 if kalan > 0 else 0)


func _yeni(n: int = 1, tohum: int = 5) -> Dunya:
	var d := Dunya.new()
	d.kur(tohum, n)
	return d


func _sur(d: Dunya, sn: float, g: Array) -> Array:
	var olay: Array = []
	for k in int(sn * 30.0):
		d.adim(1.0 / 30.0, g)
		for o: Dictionary in d.olaylar:
			olay.append(o["tur"])
	return olay


## İlk gece yaratık ocağa ilk yarıda yaklaşır, yarım vurur; kırılmayan kaya bir kez haber verilir.
func _ilk_dakika() -> void:
	var gorus: Array = []
	for s in 6:
		var d := _yeni(1, 100 + s)
		d.saat = d.gunduz()
		var yaklasti := 99.0
		while d.gun == 1 and yaklasti > 98.0:
			d.adim(1.0 / 30.0, [{}])
			if d.yaratiklar.any(func(y: Dictionary) -> bool: return (y["p"] as Vector2).distance_to(d.ocak_merkez()) < 6.0):
				yaklasti = d.saat
		gorus.append(yaklasti)
	gorus.sort()
	dogru(gorus[-1] < 45.0 and gorus[2] < 30.0, "ilk gece yaratık beklenmeden gelir " + str(gorus))
	var g := _yeni()
	g.gece = true
	g._yaratik_cikar("surungen", 0)
	dogru(g.yaratiklar[0]["acele"], "ilk gece acele eder")
	g.yaratiklar[0]["p"] = g.ocak_merkez()
	_sur(g, 0.05, [{}])
	dogru(absf(g.ocak_can - (Veri.OCAK_CAN - 12.0 * Veri.ILK_GECE_HASAR)) < 0.01, "ilk gece ocağa yarım hasar")
	g.gun = 2
	g._yaratik_cikar("surungen", 0)
	dogru(not g.yaratiklar[0]["acele"], "ikinci geceden sonra olağan hız")
	var k := _yeni()
	k.harita.koy(20, 8, Veri.BOS)
	k.harita.koy(20, 9, Veri.KAYA)
	k.oyuncular[0]["p"] = Vector2(20.5, 8.5)
	var olay := _sur(k, 1.5, [{"hareket": Vector2(0, 1)}])
	dogru(olay.count("kaya") == 1, "kırılmayan kaya bir kez söylenir")


## Hücreyi boşaltıp düz tünel açar (test kurulumu).
func _tunel(d: Dunya, a: Vector2i, b: Vector2i) -> void:
	var c := a
	while true:
		d.harita.koy(c.x, c.y, Veri.BOS)
		if c == b:
			break
		if c.x != b.x:
			c.x += signi(b.x - c.x)
		else:
			c.y += signi(b.y - c.y)
	d._alanlari_hesapla()


func _harita() -> void:
	for tohum in [1, 5, 9, 33]:
		var d := _yeni(1, tohum)
		var h := d.harita
		dogru(h.yuvalar.size() == 3, "3 yuva (%d)" % tohum)
		for m: Vector2i in h.yuvalar:
			dogru(h.al(m.x, m.y) == Veri.BOS, "yuva boş")
			dogru(d.kemir_alan[Harita._i(m.x, m.y)] < Dunya.SONSUZ, "yuvadan kemirerek ocağa varılır (%d)" % tohum)
			dogru(d.acik_alan[Harita._i(m.x, m.y)] >= Dunya.SONSUZ, "başta yuvadan açık yol yok (%d)" % tohum)
		dogru(h.al(0, 10) == Veri.KAYA and h.al(Veri.EN - 1, 10) == Veri.KAYA, "yan kenar kaya")
		dogru(h.al(Veri.OCAK.x, Veri.YUZEY) == Veri.BOS, "kuyu açık")
		var say := {}
		for k in h.karo:
			say[k] = int(say.get(k, 0)) + 1
		dogru(int(say.get(Veri.KOMUR, 0)) > 30 and int(say.get(Veri.DEMIR, 0)) > 30 and int(say.get(Veri.KRISTAL, 0)) > 5, "cevher yeterli %s" % str(say))


func _kazi_hareket() -> void:
	var d := _yeni()
	var o: Dictionary = d.oyuncular[0]
	o["p"] = Dunya.merkez(Vector2i(Veri.OCAK.x, Veri.YUZEY + 2))
	d.harita.koy(Veri.OCAK.x, Veri.YUZEY + 3, Veri.KOMUR)
	var olay := _sur(d, 1.5, [{"hareket": Vector2.DOWN}])
	dogru("kazdi" in olay and int(d.canta["komur"]) >= 1, "aşağı kazınca kömür geldi")
	dogru((o["p"] as Vector2).y > Veri.YUZEY + 2.6, "kazılan hücreye ilerledi")
	# Kaya kazılmaz.
	var d2 := _yeni()
	var o2: Dictionary = d2.oyuncular[0]
	o2["p"] = Dunya.merkez(Vector2i(1, 10))
	d2.harita.koy(1, 10, Veri.BOS)
	var x0: float = o2["p"].x
	_sur(d2, 1.0, [{"hareket": Vector2.LEFT}])
	dogru(absf((o2["p"] as Vector2).x - x0) < 0.2 and d2.harita.al(0, 10) == Veri.KAYA, "kaya kazılmaz, duvar geçilmez")
	# Gökyüzüne çıkılmaz.
	var d3 := _yeni()
	_sur(d3, 1.0, [{"hareket": Vector2.UP}])
	dogru((d3.oyuncular[0]["p"] as Vector2).y >= 2.3, "gökyüzüne çıkılmaz")
	# Kazma yükseltmesi hızlandırır.
	var d4 := _yeni()
	d4.canta["demir"] = 5
	d4.oyuncular[0]["p"] = d4.ocak_merkez()
	d4.adim(0.01, [{"yukselt": "kazma"}])
	dogru(int(d4.yukselt["kazma"]) == 1 and int(d4.canta["demir"]) == 3, "kazma yükseltildi")
	var d5 := _yeni()
	d5.canta["demir"] = 5
	d5.oyuncular[0]["p"] = Dunya.merkez(Vector2i(Veri.OCAK.x, Veri.YUZEY + 2))
	d5.adim(0.01, [{"yukselt": "kazma"}])
	dogru(int(d5.yukselt["kazma"]) == 0, "ocaktan uzakta yükseltme yok")


func _alanlar() -> void:
	var d := _yeni()
	var m: Vector2i = d.harita.yuvalar[0]
	_tunel(d, Vector2i(Veri.OCAK.x, Veri.YUZEY + 2), Vector2i(m.x, Veri.YUZEY + 2))
	_tunel(d, Vector2i(m.x, Veri.YUZEY + 2), m)
	dogru(d.acik_alan[Harita._i(m.x, m.y)] < Dunya.SONSUZ, "tünel mağaraya açılınca yol oluştu")
	# Dolgu yolu keser.
	var c := Vector2i(m.x, Veri.YUZEY + 5)
	d.harita.koy(c.x, c.y, Veri.DOLGU)
	d._alanlari_hesapla()
	dogru(d.acik_alan[Harita._i(m.x, m.y)] >= Dunya.SONSUZ, "dolgu yolu kesti")
	dogru(d.kemir_alan[Harita._i(m.x, m.y)] < d.kemir_alan[Harita._i(m.x, m.y)] + 1.0, "kemirme alanı sonlu")


func _yeni_kurallar() -> void:
	# Mağaraya tünel açılınca "yol_acildi" olayı.
	var d := _yeni()
	var m: Vector2i = d.harita.yuvalar[0]
	_tunel(d, Vector2i(Veri.OCAK.x, Veri.YUZEY + 2), Vector2i(m.x, Veri.YUZEY + 2))
	_tunel(d, Vector2i(m.x, Veri.YUZEY + 2), Vector2i(m.x, m.y - 4))
	d.oyuncular[0]["p"] = Dunya.merkez(Vector2i(m.x, m.y - 4))
	d.oyuncular[0]["yon"] = Vector2.DOWN
	d.harita.koy(m.x, m.y - 3, Veri.TOPRAK)
	d.harita.koy(m.x, m.y - 2, Veri.BOS)
	d._alanlari_hesapla()
	dogru(not d.bagli[0], "kazmadan önce mağara bağlı değil")
	var olay := _sur(d, 1.5, [{"hareket": Vector2.DOWN}])
	dogru("yol_acildi" in olay and d.bagli[0], "son duvar kazılınca yol_acildi olayı")
	# Kolay: daha az yaratık ve ocağa daha az hasar.
	var dn := _yeni()
	var dk := _yeni()
	dk.kolay = true
	dn.gun = 4
	dk.gun = 4
	dn._gece_basla()
	dk._gece_basla()
	dogru(dk._dalga.size() < dn._dalga.size(), "kolay modda gece daha az yaratık (%d < %d)" % [dk._dalga.size(), dn._dalga.size()])
	# Gövdesi taşan oyuncunun hücresine dolgu konmaz, oyuncu gömülmez.
	var d2 := _yeni()
	var c := Vector2i(Veri.OCAK.x, Veri.YUZEY + 1)
	d2.oyuncular[0]["p"] = Dunya.merkez(c) + Vector2(0, 0.45)
	dogru(not d2._kurulabilir(Vector2i(c.x, c.y + 1), "dolgu"), "gövdenin taştığı hücreye dolgu konmaz")
	# Gömülen oyuncu dışarı kayar.
	d2.harita.koy(c.x, c.y + 1, Veri.DOLGU)
	var p0: Vector2 = d2.oyuncular[0]["p"]
	_sur(d2, 0.5, [{"hareket": Vector2.UP}])
	dogru(not d2._carpar(d2.oyuncular[0]["p"]) and (d2.oyuncular[0]["p"] as Vector2) != p0, "gömülen oyuncu hücre ortasına kaydı")
	# Onarım her seferinde pahalanır, gece yapılmaz.
	var d3 := _yeni()
	d3.oyuncular[0]["p"] = d3.ocak_merkez()
	d3.canta = {"tas": 30, "komur": 30, "demir": 0, "kristal": 0}
	d3.ocak_can = 40.0
	var b1 := d3.yukseltme_bedeli("onar")
	dogru(d3.yukselt_al(0, "onar") and absf(d3.ocak_can - 65.0) < 0.01, "onarım +25")
	var b2 := d3.yukseltme_bedeli("onar")
	dogru(int(b2["komur"]) > int(b1["komur"]), "ikinci onarım daha pahalı")
	d3.gece = true
	dogru(not d3.yukselt_al(0, "onar"), "gece onarılmaz")
	# Yol alanı sürümü artar (görünüm önbelleği için).
	var s0 := d2.alan_surum
	d2._alanlari_hesapla()
	dogru(d2.alan_surum == s0 + 1, "alan sürümü arttı")


func _yaratiklar() -> void:
	# Bağlı mağaradan sürüngen ocağa gelir ve hasar verir.
	var d := _yeni()
	var m: Vector2i = d.harita.yuvalar[0]
	_tunel(d, Vector2i(Veri.OCAK.x, Veri.YUZEY + 2), Vector2i(m.x, Veri.YUZEY + 2))
	_tunel(d, Vector2i(m.x, Veri.YUZEY + 2), m)
	d.oyuncular[0]["p"] = Vector2(3.5, 2.5)
	d.gece = true
	d._yaratik_cikar("surungen", 0)
	var olay := _sur(d, 40.0, [{}])
	dogru("ocak_vuruldu" in olay and d.ocak_can < Veri.OCAK_CAN, "sürüngen tünelden ocağa geldi")
	# Bağlı değilse sürüngen bekler.
	var d2 := _yeni()
	d2.gece = true
	d2._yaratik_cikar("surungen", 0)
	var p0: Vector2 = d2.yaratiklar[0]["p"]
	_sur(d2, 10.0, [{}])
	dogru(d2.yaratiklar.size() == 1 and (d2.yaratiklar[0]["p"] as Vector2).distance_to(p0) < 1.5, "yolu yoksa sürüngen mağarada bekler")
	# Kemirgen kemirerek tünel açar.
	var d3 := _yeni()
	d3.gece = true
	d3._yaratik_cikar("kemirgen", 0)
	olay = _sur(d3, 15.0, [{}])
	dogru("kemirdi" in olay, "kemirgen kemirdi")
	# Oyuncu vurunca ölür.
	var d4 := _yeni()
	d4.gece = true
	d4._yaratik_cikar("surungen", 0)
	var y: Dictionary = d4.yaratiklar[0]
	d4.oyuncular[0]["p"] = (y["p"] as Vector2) + Vector2(-0.9, 0)
	d4.oyuncular[0]["yon"] = Vector2.RIGHT
	olay = []
	for k in 60:
		d4.adim(1.0 / 30.0, [{"vur": true, "hareket": ((d4.yaratiklar[0]["p"] if not d4.yaratiklar.is_empty() else d4.oyuncular[0]["p"]) - d4.oyuncular[0]["p"]) * 0.4}])
		for o: Dictionary in d4.olaylar:
			olay.append(o["tur"])
	dogru("oldu" in olay and d4.yaratiklar.is_empty(), "vurulan sürüngen öldü")
	# Oyuncuya değen yaratık yaralar, can bitince bayılır, ocakta kalkar.
	var d5 := _yeni()
	d5.gece = true
	d5._yaratik_cikar("surungen", 0)
	d5.oyuncular[0]["p"] = d5.yaratiklar[0]["p"]
	olay = _sur(d5, 6.0, [{}])
	dogru("bayildi" in olay, "yaratık oyuncuyu bayılttı")
	olay = _sur(d5, 6.0, [{}])
	dogru("kalkti" in olay and d5.ocakta(d5.oyuncular[0]["p"]), "bayılan ocakta kalktı")


func _yapilar() -> void:
	var d := _yeni()
	var o: Dictionary = d.oyuncular[0]
	o["p"] = Dunya.merkez(Vector2i(Veri.OCAK.x, Veri.YUZEY + 1))
	o["yon"] = Vector2.DOWN
	d.canta = {"tas": 10, "komur": 10, "demir": 10, "kristal": 0}
	dogru(d.yapi_kur(0, "kazik"), "kazık kuruldu")
	dogru(d.yapilar.has(Vector2i(Veri.OCAK.x, Veri.YUZEY + 1)), "kazık bulunduğu hücrede")
	dogru(int(d.canta["tas"]) == 8 and int(d.canta["demir"]) == 9, "kazık bedeli düştü")
	dogru(d.yapi_kur(0, "dolgu") and d.harita.al(Veri.OCAK.x, Veri.YUZEY + 2) == Veri.DOLGU, "dolgu öndeki hücreye")
	d.canta = {"tas": 0, "komur": 0, "demir": 0, "kristal": 0}
	dogru(not d.yapi_kur(0, "fener"), "malzeme yoksa kurulmaz")
	# Kazık yaratığı yaralar.
	var d2 := _yeni()
	var c := Vector2i(Veri.OCAK.x, Veri.YUZEY + 1)
	d2.yapilar[c] = {"tur": "kazik", "omur": Veri.KAZIK_OMUR, "t": 0.0}
	d2.gece = true
	d2._yaratik_cikar("kemirgen", 0)
	d2.yaratiklar[0]["p"] = Dunya.merkez(c)
	var can0: float = d2.yaratiklar[0]["can"]
	d2.oyuncular[0]["p"] = Vector2(3.5, 2.5)
	var olay := _sur(d2, 0.6, [{}])
	dogru("kazik" in olay and (d2.yaratiklar.is_empty() or float(d2.yaratiklar[0]["can"]) < can0), "kazık yaraladı")
	# Kule ateş eder.
	var d3 := _yeni()
	d3.yapilar[Vector2i(Veri.OCAK.x - 1, Veri.OCAK.y)] = {"tur": "kule", "omur": 1, "t": 0.0}
	d3.gece = true
	d3._yaratik_cikar("surungen", 0)
	d3.yaratiklar[0]["p"] = Dunya.merkez(Vector2i(Veri.OCAK.x, Veri.YUZEY + 1))
	d3.oyuncular[0]["p"] = Vector2(3.5, 2.5)
	olay = _sur(d3, 0.5, [{}])
	dogru("kule" in olay, "kule ateş etti")
	# Fener yavaşlatır.
	var d4 := _yeni()
	d4.yapilar[Vector2i(5, 10)] = {"tur": "fener", "omur": 1, "t": 0.0}
	dogru(d4._fenerde(Vector2(5.5, 11.5)) and not d4._fenerde(Vector2(15.5, 11.5)), "fener alanı")


func _surum02() -> void:
	# Yarasa: 3. geceden itibaren gelir.
	var say := func(liste: Array, tur: String) -> int:
		return liste.filter(func(x: Array) -> bool: return x[1] == tur).size()
	dogru(say.call(Dunya.dalga_listesi(2, 2, 3), "yarasa") == 0 and say.call(Dunya.dalga_listesi(3, 2, 3), "yarasa") == 1, "yarasa 3. gece gelir")
	# Yarasa kazığın üstünden uçar.
	var d := _yeni()
	var c := Vector2i(Veri.OCAK.x, Veri.YUZEY + 1)
	d.yapilar[c] = {"tur": "kazik", "omur": Veri.KAZIK_OMUR, "t": 0.0}
	d.gece = true
	d._yaratik_cikar("yarasa", 0)
	d.yaratiklar[0]["p"] = Dunya.merkez(c)
	d.oyuncular[0]["p"] = Vector2(3.5, 2.5)
	var olay := _sur(d, 0.2, [{}])
	dogru(not ("kazik" in olay) and float(d.yaratiklar[0]["can"]) == 2.0, "yarasa kazıktan yara almaz")
	# Fener yarasayı sürüngenden çok yavaşlatır.
	var yol := func(tur: String, fener: bool) -> float:
		var e := _yeni()
		if fener:
			e.yapilar[Vector2i(Veri.OCAK.x + 2, Veri.OCAK.y)] = {"tur": "fener", "omur": 1, "t": 0.0}
		e.gece = true
		e._yaratik_cikar(tur, 0)
		var p0 := Dunya.merkez(Vector2i(Veri.OCAK.x, Veri.YUZEY + 1))
		e.yaratiklar[0]["p"] = p0
		e.oyuncular[0]["p"] = Vector2(3.5, 2.5)
		_sur(e, 0.1, [{}])
		return (e.yaratiklar[0]["p"] as Vector2).distance_to(p0)
	var oran_y: float = yol.call("yarasa", true) / maxf(0.001, yol.call("yarasa", false))
	var oran_s: float = yol.call("surungen", true) / maxf(0.001, yol.call("surungen", false))
	dogru(oran_y < 0.4 and oran_s > 0.4, "fener yarasayı çok yavaşlatır (%.2f / %.2f)" % [oran_y, oran_s])
	# Duvar öndeki hücreye konur, kemirmesi dolgudan çok uzun.
	var d2 := _yeni()
	d2.oyuncular[0]["p"] = Dunya.merkez(Vector2i(Veri.OCAK.x, Veri.YUZEY + 1))
	d2.oyuncular[0]["yon"] = Vector2.DOWN
	d2.canta = {"tas": 3, "komur": 0, "demir": 1, "kristal": 0}
	dogru(d2.yapi_kur(0, "duvar") and d2.harita.al(Veri.OCAK.x, Veri.YUZEY + 2) == Veri.DUVAR, "duvar öndeki hücreye")
	dogru(float(Veri.KEMIR_SURE[Veri.DUVAR]) > 4.0 * float(Veri.KEMIR_SURE[Veri.DOLGU]), "duvar dolgudan çok daha zor kemirilir")
	# Ocak zırhı hasarı azaltır.
	var d3 := _yeni()
	d3.oyuncular[0]["p"] = d3.ocak_merkez()
	d3.canta = {"tas": 4, "komur": 2, "demir": 0, "kristal": 0}
	dogru(d3.yukselt_al(0, "zirh") and int(d3.yukselt["zirh"]) == 1, "ocak zırhı alındı")
	d3.oyuncular[0]["p"] = Vector2(3.5, 2.5)
	d3.gece = true
	d3.gun = 2 # ilk gece hasar yarımdır
	d3._yaratik_cikar("surungen", 0)
	d3.yaratiklar[0]["p"] = d3.ocak_merkez()
	_sur(d3, 0.05, [{}])
	dogru(absf(d3.ocak_can - (Veri.OCAK_CAN - 12.0 * (1.0 - Veri.ZIRH_AZALT))) < 0.01, "zırh hasarı azalttı (%.1f)" % d3.ocak_can)


func _barut() -> void:
	# Uzun bir tünelde fıçı: yaratık yanındayken patlar, tünel çöker, açık yol kapanır.
	var d := _yeni()
	var x := Veri.OCAK.x
	_tunel(d, Vector2i(x, Veri.YUZEY), Vector2i(x, Veri.YUZEY + 14))
	d._alanlari_hesapla()
	var c := Vector2i(x, Veri.YUZEY + 7)
	var o: Dictionary = d.oyuncular[0]
	o["p"] = Dunya.merkez(c)
	d.canta = {"tas": 1, "komur": 3, "demir": 0, "kristal": 0}
	dogru(d.yapi_kur(0, "barut") and d.yapilar[c]["tur"] == "barut" and int(d.canta["komur"]) == 0, "barut fıçısı kuruldu")
	o["p"] = d.ocak_merkez()
	d.gece = true
	dogru(not d.patlat(0), "yanında yaratık yokken patlamaz")
	var alt := Vector2i(x, Veri.YUZEY + 13)
	dogru(d._alan(d.acik_alan, alt) < Dunya.SONSUZ, "patlamadan önce açık yol var")
	for k in 3:
		d._yaratik_cikar("surungen", 0)
		d.yaratiklar[k]["p"] = Dunya.merkez(Vector2i(x, Veri.YUZEY + 6 + k))
	d._yaratik_cikar("dev", 0)
	d.yaratiklar[3]["p"] = Dunya.merkez(Vector2i(3, 40))
	dogru(d.hedef_fici() == c and d.ficida(c) == 3, "hedef fıçı ve yaratık sayısı")
	_sur(d, 0.04, [{"patlat": true}])
	dogru(d.yapilar.has(c), "fitil yanarken fıçı durur")
	var olay := _sur(d, 0.8, [{}])
	dogru("patladi" in olay and not d.yapilar.has(c), "fıçı patladı")
	dogru(d.yaratiklar.size() == 1 and d.sayac["oldurulen"] == 3, "yakındakiler öldü, uzaktaki dev sağ (%d)" % d.yaratiklar.size())
	dogru(d.harita.al(c.x, c.y) == Veri.TOPRAK and d._alan(d.acik_alan, alt) >= Dunya.SONSUZ, "tünel çöktü, açık yol kapandı")
	dogru(int(o["can"]) == Veri.CAN, "uzaktaki oyuncu yaralanmaz")
	# Zincirleme ve yakındaki oyuncu.
	var d2 := _yeni()
	_tunel(d2, Vector2i(x, Veri.YUZEY), Vector2i(x, Veri.YUZEY + 14))
	for y: int in [6, 8, 13]:
		d2.yapilar[Vector2i(x, Veri.YUZEY + y)] = {"tur": "barut", "omur": 1, "t": 0.0}
	d2.oyuncular[0]["p"] = Dunya.merkez(Vector2i(x, Veri.YUZEY + 5))
	d2.gece = true
	d2._yaratik_cikar("kemirgen", 0)
	d2.yaratiklar[0]["p"] = Dunya.merkez(Vector2i(x, Veri.YUZEY + 9))
	d2.patlat(0)
	_sur(d2, 1.0, [{}])
	dogru(d2.sayac["patlama"] == 2 and d2.yapilar.size() == 1, "yakın fıçı zincirleme patlar, uzaktaki kalır (%d)" % d2.sayac["patlama"])
	dogru(int(d2.oyuncular[0]["can"]) < Veri.CAN, "yakındaki oyuncu yaralanır")
	dogru(not d2._carpar(d2.oyuncular[0]["p"]), "oyuncu göçüğe gömülmez")
	# Mağaranın içi çökmez.
	var d3 := _yeni()
	var yv: Vector2i = d3.harita.yuvalar[0]
	d3.yapilar[yv] = {"tur": "barut", "omur": 1, "t": 0.0, "fitil": 0.01}
	_sur(d3, 0.1, [{}])
	dogru(d3.sayac["patlama"] == 1 and d3.harita.al(yv.x, yv.y) == Veri.BOS, "mağara çökmez")


func _dongu() -> void:
	var d := _yeni()
	d.oyuncular[0]["p"] = Vector2(3.5, 2.5)
	var olay := _sur(d, Veri.ILK_GUNDUZ + 1.0, [{}])
	dogru("gece" in olay and d.gece, "gündüz bitince gece")
	dogru(Veri.ILK_GUNDUZ < 60.0, "ilk gece ilk dakikada gelir")
	olay = _sur(d, Veri.GECE + 1.0, [{}])
	dogru("sabah" in olay and not d.gece and d.gun == 2, "gece bitince sabah, 2. gün")
	dogru(is_equal_approx(d.gunduz(), Veri.GUNDUZ), "2. gün tam uzunlukta")
	dogru(d.yaratiklar.is_empty(), "sabah yaratıklar kaçtı")
	var l1 := Dunya.dalga_listesi(1, 2, 3)
	var l6 := Dunya.dalga_listesi(6, 2, 3)
	dogru(l6.size() > l1.size() and l6.any(func(x: Array) -> bool: return x[1] == "dev"), "son gece daha kalabalık ve dev var")
	dogru(Dunya.dalga_listesi(3, 1, 3).size() < Dunya.dalga_listesi(3, 2, 3).size(), "tek kişide daha az yaratık")
	var d2 := _yeni()
	d2.gun = Veri.GECE_SAYISI
	d2.gece = true
	d2.saat = Veri.GECE - 0.05
	d2.oyuncular[0]["p"] = Vector2(3.5, 2.5)
	olay = _sur(d2, 0.2, [{}])
	dogru(d2.bitti and d2.kazandi, "son geceyi atlatınca kazanılır")
	var d3 := _yeni()
	d3.ocak_can = 1.0
	d3.gece = true
	d3._yaratik_cikar("surungen", 0)
	d3.yaratiklar[0]["p"] = d3.ocak_merkez() + Vector2(0, 0.3)
	d3.oyuncular[0]["p"] = Vector2(3.5, 2.5)
	_sur(d3, 0.5, [{}])
	dogru(d3.bitti and not d3.kazandi, "ocak yıkılınca kaybedilir")


func _yeni_yapilar() -> void:
	var d := _yeni()
	dogru(d.acik_yapilar.size() == 6 and not d.yapi_kur(0, "kapi"), "kilitli yapı kurulmaz")
	var e := Dunya.new()
	for id: String in ["kapi", "yem", "matkap", "kiler", "tugla", "lamba"]:
		e.kalici[id] = 1
	e.kur(5, 1)
	dogru(e.acik_yapilar.size() == 9 and e.ocak_can == 125.0 and int(e.canta["tas"]) == 5, "marketten alınanlar nöbete taşınır")
	_sur(e, 0.1, [{"sec_no": 7}])
	dogru(int(e.oyuncular[0]["secili"]) == 7, "çubuğa dokununca yapı seçilir")
	# Kapı: sürüngen geçemez, kemirgen kemirir, oyuncu geçer.
	var m: Vector2i = e.harita.yuvalar[0]
	var y := Veri.YUZEY + 9
	_tunel(e, Vector2i(Veri.OCAK.x, Veri.YUZEY), Vector2i(Veri.OCAK.x, y))
	_tunel(e, Vector2i(Veri.OCAK.x, y), Vector2i(m.x, y))
	_tunel(e, Vector2i(m.x, y), m)
	e.canta = {"tas": 20, "komur": 20, "demir": 20, "kristal": 0}
	var kc := Vector2i(Veri.OCAK.x - 3, y)
	e.oyuncular[0]["p"] = Dunya.merkez(kc)
	dogru(e.yapi_kur(0, "kapi") and e.yapilar[kc]["tur"] == "kapi", "kapı kuruldu")
	e._alanlari_hesapla()
	dogru(e.acik_alan[Harita._i(kc.x - 1, y)] >= Dunya.SONSUZ, "kapı açık yolu keser")
	var x0: float = e.oyuncular[0]["p"].x
	_sur(e, 0.6, [{"hareket": Vector2.LEFT}])
	dogru(e.oyuncular[0]["p"].x < x0 - 1.2, "oyuncu kapıdan geçer")
	e.oyuncular[0]["p"] = Vector2(3.5, 2.5)
	e.gece = true
	e._yaratik_cikar("surungen", 0)
	e.yaratiklar[0]["p"] = Dunya.merkez(kc + Vector2i(-2, 0))
	_sur(e, 5.0, [{}])
	dogru(e.yaratiklar.size() == 1 and e.yaratiklar[0]["p"].x < kc.x, "sürüngen kapıda kalır")
	e.yaratiklar.clear()
	e._yaratik_cikar("kemirgen", 0)
	e.yaratiklar[0]["p"] = Dunya.merkez(kc + Vector2i(-1, 0))
	var olay := _sur(e, 12.0, [{}])
	dogru("kapi_kirildi" in olay and not e.yapilar.has(kc), "kemirgen kapıyı kemirir")
	# Yem: yaratık durur, yem biter, yoluna devam eder.
	e.yaratiklar.clear()
	e._yaratik_cikar("surungen", 0)
	e.yaratiklar[0]["p"] = Dunya.merkez(kc)
	e.yapilar[kc + Vector2i(1, 0)] = {"tur": "yem", "omur": 3.0, "t": 0.0}
	e.saat = 0.0
	_sur(e, 2.5, [{}])
	dogru(e.yaratiklar[0]["p"].x < kc.x + 2.0, "yaratık yemde durur")
	olay = _sur(e, 3.0, [{}])
	dogru("yem_bitti" in olay and (e.yaratiklar.is_empty() or e.yaratiklar[0]["p"].x > kc.x + 2.0), "yem bitince yürür")
	# Matkap: baktığı yöne kazar, cevheri toplar.
	var f := Dunya.new()
	f.kalici = {"matkap": 1}
	f.kur(5, 1)
	f.canta = {"tas": 0, "komur": 2, "demir": 3, "kristal": 0}
	var mc := Vector2i(Veri.OCAK.x, Veri.YUZEY + 2)
	for k in 12:
		f.harita.koy(mc.x + 1 + k, mc.y, Veri.KOMUR)
	f.oyuncular[0]["p"] = Dunya.merkez(mc)
	f.oyuncular[0]["yon"] = Vector2.RIGHT
	dogru(f.yapi_kur(0, "matkap"), "matkap kuruldu")
	olay = _sur(f, 20.0, [{}])
	dogru(int(f.canta["komur"]) == Veri.MATKAP_UZUN and "matkap_bitti" in olay and f.yapilar.is_empty(), "matkap kazdı ve durdu (%s)" % str(f.canta))
	# Kabarcık: ölünce yakındaki yapıyı eritir.
	var g := _yeni()
	g.gece = true
	var gc := Vector2i(Veri.OCAK.x, Veri.YUZEY + 2)
	g.yapilar[gc] = {"tur": "kazik", "omur": 9, "t": 9.0}
	g._yaratik_cikar("kabarcik", 0)
	g.yaratiklar[0]["p"] = Dunya.merkez(gc)
	g.yaratiklar[0]["can"] = 0.0
	g.oyuncular[0]["p"] = Vector2(3.5, 2.5)
	olay = _sur(g, 0.1, [{}])
	dogru("asit" in olay and g.yapilar.is_empty(), "kabarcık yapıyı eritti")
	var say := func(l: Array, t: String) -> int: return l.filter(func(q: Array) -> bool: return q[1] == t).size()
	dogru(say.call(Dunya.dalga_listesi(3, 1, 3), "kabarcik") == 0 and say.call(Dunya.dalga_listesi(4, 1, 3), "kabarcik") == 1, "kabarcık 4. gece gelir")
	g.gun = 3
	g.sayac["kazilan"] = 0
	g.sayac["oldurulen"] = 0
	dogru(g.koz_kazanci() == 0 and g.nobet_puani() == 0, "boş beklenen nöbet kazanç getirmez")
	g.sayac["kazilan"] = 4
	dogru(g.koz_kazanci() == 2, "yarıda bırakılan nöbetin közü")
	g.gun = 6
	g.kazandi = true
	g.sayac["oldurulen"] = 31
	dogru(g.koz_kazanci() == 11 and g.nobet_puani() == 60 + 31 + 30, "köz ve seviye puanı kazancı")


func _market() -> void:
	var m = load("res://gorunum/market.gd").new()
	var puan := [0]
	var yazildi := [0]
	m.urunler = Veri.MARKET
	m.esikler = Veri.MARKET_ESIK
	m.para_anahtar = "koz"
	m.puan = func() -> int: return puan[0]
	m.kaydet = func() -> void: yazildi[0] += 1
	var kimlik := {}
	for u: Dictionary in Veri.MARKET:
		kimlik[u["id"]] = true
		if u["fiyat"] is Array:
			dogru(u["fiyat"].size() == u["sinir"] and u["sev"].size() == u["sinir"], "kademeler tam: " + str(u["id"]))
	dogru(kimlik.size() == Veri.MARKET.size(), "ürün kimlikleri tek")
	m.depo = {"koz": 5.0} # kayıttan gelen sayı ondalıklıdır
	dogru(m.al("heybe") and m.al("heybe") and m.para() == 3 and yazildi[0] == 2 and m.engel(m.urun("heybe")) == "sinir" and not m.al("heybe"), "elde en çok iki heybe")
	dogru(m.engel(m.urun("kapi")) == "para" and not m.al("kapi") and m.para() == 3, "köz yetmezse alınmaz")
	m.para_ekle(100)
	dogru(m.engel(m.urun("matkap")) == "sev" and not m.al("matkap") and m.para() == 103, "seviye kilidi köz olsa da durdurur")
	puan[0] = Veri.MARKET_ESIK[1]
	dogru(m.sev() == 3 and m.al("matkap") and m.engel(m.urun("matkap")) == "sev" and m.para() == 96, "seviye gelince açılır, 2. kademe kilitli kalır")
	dogru(m.al("baret_mavi") and m.secili("baret") == "baret_mavi" and m.al("alev_yesil") and m.secili("alev") == "alev_yesil", "görünüş alınınca takılır")
	# Efsane ürün parayla değil başarıyla açılır.
	var zafer := [0]
	m.basari = func(id: String) -> bool: return zafer[0] >= Veri.EFSANE_ZAFER[id]
	var once: int = m.para()
	dogru(m.engel(m.urun("baret_kristal")) == "kosul" and not m.al("baret_kristal"), "efsane ürün parayla alınmaz")
	zafer[0] = 1
	dogru(m.al("baret_kristal") and m.para() == once and m.secili("baret") == "baret_kristal" and not m.al("alev_yildiz"), "zaferle parasız gelir, ötekisi üç zafer ister")
	dogru(Veri.MARKET.all(func(u: Dictionary) -> bool: return m.KD.has(u.get("kd", "")) and (u.get("kd", "") == "e") == u.has("kosul") and u.has("kd") == u.get("ozel", false) and (u.get("kd", "") == "e") == Veri.EFSANE_ZAFER.has(u["id"])), "kademeler geçerli")
	m.tak("baret_kristal")
	dogru(m.secili("baret") == "" and m.kullan("heybe") == 2 and m.adet("heybe") == 0 and m.adet("matkap") == 1, "çıkarma ve tek seferlik harcama")
	m.free()
	# Eski kayıt: köz ve alınan planlar durur, puan geçmişten hesaplanır.
	var k: Dictionary = JSON.parse_string('{"en_iyi_gece":6,"koz":2,"zafer":1,"oda":["kapi","tugla"],"ses":true}')
	Veri.kayit_tasi(k)
	dogru(int(k["koz"]) == 2 and k["al"] == {"kapi": 1, "tugla": 1} and int(k["puan"]) == 120 and not k.has("oda") and k["ses"], "eski oda kaydı markete taşınır (%s)" % str(k))
	k["puan"] = 500
	Veri.kayit_tasi(k)
	dogru(int(k["puan"]) == 500, "taşıma bir kez olur")
	var k2 := {"en_iyi_gece": 4, "zafer": 1}
	Veri.kayit_tasi(k2)
	var k3 := {}
	Veri.kayit_tasi(k3)
	dogru(k2["koz"] == 7 and k2["puan"] == 70 and k3["koz"] == 0 and k3["puan"] == 0, "közden önceki ve boş kayıt")
	# Etkiler.
	var sade := _yeni()
	var d := Dunya.new()
	d.kalici = {"heybe": 2, "cuval": 1, "kulce": 1, "kese": 2, "kiler": 1, "tugla": 2, "horoz": 1, "kor": 1, "corba": 1, "sikibarut": 1, "bobin": 1, "matkap": 2}
	d.kur(5, 2)
	dogru(d.canta == {"tas": 17, "komur": 8, "demir": 5, "kristal": 2} and d.ocak_max == 150.0 and d.ocak_can == 150.0, "getirilen malzeme (%s)" % str(d.canta))
	dogru(sade.canta["tas"] == 0 and sade.ocak_max == Veri.OCAK_CAN and sade.gece_sure == Veri.GECE and not sade.kor_var, "market boşsa oyun aynı")
	d.gece = true
	d.saat = 0.0
	dogru(is_equal_approx(d.kalan_sure(), Veri.GECE - 5.0) and d.matkap_uzun() == 14 and sade.matkap_uzun() == 9, "horoz geceyi kısaltır, matkap uzar")
	d.ocak_can = -3.0
	var olay := _sur(d, 0.05, [{}, {}])
	dogru("kor" in olay and d.ocak_can == Veri.KOR_CAN and not d.bitti, "son kor ocağı bir kez kurtarır")
	d.ocak_can = -3.0
	_sur(d, 0.05, [{}, {}])
	dogru(d.bitti and not d.kazandi, "ikinci sönüşte oyun biter")
	# Fıçı 7 yerine 10,5; kule 4,5 yerine 5,6 hücre; bayılma 5 yerine 3 saniye.
	for w: Dictionary in [{}, {"sikibarut": 1, "bobin": 1, "corba": 1}]:
		var b := Dunya.new()
		b.kalici = w
		b.kur(5, 1)
		b.gece = true
		b._yaratik_cikar("dev", 0)
		var c := Vector2i(Veri.OCAK.x, Veri.YUZEY + 2)
		b.yaratiklar[0]["p"] = Dunya.merkez(c)
		b.oyuncular[0]["p"] = Dunya.merkez(c)
		b.oyuncular[0]["can"] = 1
		b._patla(c)
		dogru(is_equal_approx(b.yaratiklar[0]["can"], 40.0 - (7.0 if w.is_empty() else 10.5)) and b.oyuncular[0]["baygin_t"] == (5.0 if w.is_empty() else 3.0), "sıkı barut ve çorba")
		b.yaratiklar[0]["p"] = Dunya.merkez(c) + Vector2(5.0, 0)
		b.yapilar = {c: {"tur": "kule", "omur": 1, "t": 0.0}}
		b.olaylar = []
		b._yapilar_adim(0.01)
		dogru((b.olaylar.size() == 1) == not w.is_empty(), "bobin menzili")


func _botlar() -> void:
	var sim: GDScript = load("res://testler/sim.gd")
	var r1: Dictionary = sim.oyna(5, 1, 0.8, 0.9, 1)
	dogru(r1["kazandi"], "tek kişilik bot 6 geceyi atlattı (%s)" % str(r1))
	var r2: Dictionary = sim.oyna(7, 2, 0.8, 0.9, 2)
	dogru(r2["kazandi"], "iki kişilik botlar 6 geceyi atlattı (%s)" % str(r2))
