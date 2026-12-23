extends RefCounted
## Ocak Nöbeti'nin ara sahneleri: köy, kuyu, uyuyanlar ve nöbet. Madenin kendi çizimi; kamera `sahne.cekim`, köy evleri `sahne.ek`.
## Giriş ilk tek kişilik nöbette, mağaraya açılan ilk yol, altıncı gece ve ilk yenilgi birer kez; kazanış her zaferde.

const H := Veri.HUCRE
const MAGARA := Color(0.24, 0.42, 0.44) # sahnede mağaranın içine düşen soluk ışık
const EVLER := [[-15.5, 1.0], [-12.6, 0.8], [-9.6, 1.15], [9.4, 0.9], [12.4, 1.1], [15.8, 0.85]] # [ocağa uzaklık (hücre), boy]

var ana


func _init(a) -> void:
	ana = a


static func _y(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


## p: hücre.
func _bak(p: Vector2, yakin: float) -> void:
	var b: Vector2 = ana.sahne.get_viewport_rect().size
	ana.sahne.cekim = Vector3(p.x * H, p.y * H, yakin * minf(b.y / 720.0, b.x / 1280.0 * 1.55))      # dik ekranda kadrajın eni korunur


func _ac(l: Array, bitti: Callable, koru := 0.35) -> void:
	var eski: String = ana.mod
	ana.mod = "sahne"
	ana.arayuz.visible = false
	ana.sahne.yazilar_acik = false
	ana.ara.oyna(l, func() -> void:
		ana.sahne.cekim = null
		ana.sahne.ek = Callable()
		ana.sahne.yol_goster = false
		ana.sahne.ek_isik = []
		ana.sahne.yazilar_acik = eski != "menu"
		ana.arayuz.visible = true
		ana.mod = eski
		bitti.call()
		ana.sahne.ani_kamera(), koru)


## Yüzeydeki köy. isik: pencerelerin ve bacaların canlılığı (0..1).
func _koy(isik: float) -> Callable:
	return func(c, parlak: bool) -> void:
		var o: Vector2 = ana.dunya.ocak_merkez()
		var z: float = ana.sahne.zaman
		for i in EVLER.size():
			var b: float = EVLER[i][1]
			var p := Vector2(o.x + EVLER[i][0], Veri.YUZEY) * H
			var w := 40.0 * b
			var h := 30.0 * b
			if parlak:
				var titre := 0.85 + 0.15 * sin(z * 6.0 + i * 2.0)
				for k in 2:
					c.draw_rect(Rect2(p + Vector2(-w * 0.32 + k * w * 0.4, -h * 0.68), Vector2(9, 10) * b), Color(1.0, 0.72, 0.32, isik * titre))
				for k in 5:
					var t := fmod(z * 0.22 + k / 5.0 + i * 0.13, 1.0)
					c.draw_circle(p + Vector2(w * 0.24 + sin(t * 5.0 + i) * 4.0 + t * 14.0, -h * 1.75 - t * 46.0), 3.0 + t * 8.0, Color(0.72, 0.7, 0.74, 0.3 * isik * (1.0 - t)))
				continue
			c.draw_rect(Rect2(p + Vector2(w * 0.16, -h * 1.75), Vector2(8, 20) * b), Renk.OCAK_TAS.darkened(0.2))
			c.draw_rect(Rect2(p + Vector2(-w * 0.5, -h), Vector2(w, h)), Renk.AHSAP.darkened(0.25 + 0.1 * (i % 2)))
			for k in 4:
				c.draw_rect(Rect2(p + Vector2(-w * 0.5, -h + k * h * 0.25), Vector2(w, 1.5)), Renk.AHSAP_KOYU)
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(-w * 0.62, -h), p + Vector2(0, -h * 1.7), p + Vector2(w * 0.62, -h)]), Renk.AHSAP_KOYU)
			c.draw_line(p + Vector2(-w * 0.62, -h), p + Vector2(0, -h * 1.7), Color("cfd6e6"), 3.0)      # çatıda kar
			c.draw_line(p + Vector2(0, -h * 1.7), p + Vector2(w * 0.62, -h), Color("cfd6e6"), 3.0)
			c.draw_rect(Rect2(p + Vector2(w * 0.26, -h * 0.62), Vector2(8, 18) * b), Renk.AHSAP_KOYU)
			for k in 2:
				c.draw_rect(Rect2(p + Vector2(-w * 0.32 + k * w * 0.4, -h * 0.68), Vector2(9, 10) * b), Color(0.08, 0.08, 0.12))


func _yaratik(tur: String, p: Vector2) -> Dictionary:
	return {"tur": tur, "p": p, "can": 9.0, "kemir_t": 0.0, "kemir_hucre": Vector2i(-1, -1), "hasar_t": 0.0, "yavas": false, "vurulma_t": 0.0, "bak": 1.0}


## Hücre yolunun s uzaklığındaki noktası (s hücre sayısı).
static func _yolda(yol: Array, s: float) -> Vector2:
	s = clampf(s, 0.0, yol.size() - 1.001)
	var i := int(s)
	return Dunya.merkez(yol[i]).lerp(Dunya.merkez(yol[i + 1]), s - i)


func giris(bitti: Callable) -> void:
	var d := Dunya.new()
	d.kur(5, 1)
	var ha := d.harita
	var o: Dictionary = d.oyuncular[0]
	var yuva: Vector2i = ha.yuvalar[0]
	var yol: Array = []
	for x in range(yuva.x, Veri.OCAK.x):
		yol.append(Vector2i(x, yuva.y))
	for y in range(yuva.y, Veri.OCAK.y - 1, -1):
		yol.append(Vector2i(Veri.OCAK.x, y))
	for q: Array in [[18, 7, Veri.KOMUR], [19, 7, Veri.KOMUR], [22, 8, Veri.DEMIR], [18, 10, Veri.DEMIR], [21, 11, Veri.KOMUR], [23, 11, Veri.KRISTAL]]:
		ha.koy(q[0], q[1], q[2])
	ha.gorulen.fill(1)
	ana.dunya = d
	ana.arayuz.dunya = d
	ana.sahne.kur(d)
	var oc := d.ocak_merkez()
	_ac([
		{"sure": 4.2, "yazi": "Bu kış köyde sönmeyen tek ateş, kuyunun başındaki ocak. Altı gece daha yanmalı.", "gir": func() -> void:
				d.saat = Veri.GUNDUZ - 15.0
				o["p"] = oc + Vector2(-2.6, 0)
				o["yon"] = Vector2.RIGHT
				ana.sahne.ek = _koy(0.0),
			"kare": func(k: float, _t: float, _dt: float) -> void:
				d.saat = Veri.GUNDUZ - 15.0 + 11.0 * k
				_bak(oc + Vector2(lerpf(-9.0, 0.0, _y(k)), -0.4), lerpf(1.35, 2.3, _y(k)))},
		{"sure": 3.8, "yazi": "Onu besleyecek kömür de demir de aşağıda, toprağın içinde.", "gir": func() -> void:
				d.saat = 30.0
				o["p"] = Vector2(20.5, 5.5)
				o["yon"] = Vector2.DOWN
				o["kaziyor"] = true,
			"kare": func(k: float, _t: float, _dt: float) -> void:
				o["p"].y = 5.5 + 5.0 * k
				var alt := Vector2i(20, int(o["p"].y + 0.55))
				if ha.al(alt.x, alt.y) != Veri.BOS:
					ha.koy(alt.x, alt.y, Veri.BOS)
					ana.sahne._toz(Dunya.merkez(alt) * H, Renk.TOPRAK, 9)
					ana.ses.cal("kirildi", randf_range(0.9, 1.1), -4.0)
				_bak(o["p"] + Vector2(0.4, 0.8), lerpf(1.9, 2.3, k))},
		{"sure": 3.6, "yazi": "Orada uyuyanlar var. Ateşi sevmezler, kazma sesini hiç.", "gir": func() -> void:
				o["kaziyor"] = false
				o["p"] = Vector2(20.5, 12.5)
				ana.sahne.ek_isik = [[Dunya.merkez(yuva), 5.0, MAGARA]]
				ana.ses.cal("yaratik", 0.7),
			"kare": func(k: float, t: float, _dt: float) -> void:
				if t > 1.5 and d.yaratiklar.is_empty():
					for q: Array in [["surungen", -1.4, 0.8], ["kemirgen", 0.1, 1.0], ["surungen", 1.5, 0.7]]:
						d.yaratiklar.append(_yaratik(q[0], Dunya.merkez(yuva) + Vector2(q[1], q[2])))
					ana.ses.cal("yaratik", 0.9)
				_bak(Dunya.merkez(yuva) + Vector2(lerpf(2.4, 0.3, _y(k)), 0.0), lerpf(1.7, 2.9, _y(k)))},
		{"sure": 4.4, "yazi": "Kazdığın her tünel, gece onların yolu olur. Nöbet sende.", "gir": func() -> void:
				for q: Vector2i in yol:
					ha.koy(q.x, q.y, Veri.BOS)
				d._alanlari_hesapla()
				d.gece = true
				d.saat = 12.0
				o["p"] = oc + Vector2(-2.2, 0)
				o["yon"] = Vector2.RIGHT
				ana.sahne.ek = _koy(0.0)
				d.yaratiklar = []
				for i in 5:
					d.yaratiklar.append(_yaratik("kemirgen" if i == 2 else "surungen", Dunya.merkez(yuva)))
				ana.sahne.ek_isik = []
				ana.ses.cal("gece"),
			"kare": func(k: float, _t: float, _dt: float) -> void:
				var bas := lerpf(4.0, yol.size() - 4.0, _y(k * 0.98))
				for i in d.yaratiklar.size():
					var y: Dictionary = d.yaratiklar[i]
					var onceki: Vector2 = y["p"]
					y["p"] = _yolda(yol, bas - i * 1.5) + Vector2(0, 0.18)
					if absf(y["p"].x - onceki.x) > 0.001:
						y["bak"] = signf(y["p"].x - onceki.x)
				_bak(_yolda(yol, minf(bas + 3.0 * k, yol.size() - 1.5)), lerpf(1.7, 1.45, k))},
	], bitti)


## Kazma ilk kez bir mağaraya açıldı.
func yol(bitti: Callable, p: Vector2) -> void:
	var d: Dunya = ana.dunya
	var gorulen := d.harita.gorulen.duplicate()
	var iz: Array = ana.sahne.yol_izle(d.acik_alan, Dunya.hucre(p))
	var geri := func() -> void:
		d.harita.gorulen = gorulen
		d.yaratiklar = []
		bitti.call()
	d.harita.gor(p, 4.5)
	_ac([
		{"sure": 3.2, "yazi": "Kazman boşluğa değdi. Karanlıkta birileri gözünü açtı.", "gir": func() -> void:
				for q: Array in [["surungen", -1.2, 0.7], ["surungen", 1.3, 0.8], ["kemirgen", 0.1, 1.0]]:
					d.yaratiklar.append(_yaratik(q[0], p + Vector2(q[1], q[2])))
				ana.sahne.ek_isik = [[p, 5.0, MAGARA]]
				ana.ses.cal("yaratik", 0.8),
			"kare": func(k: float, _t: float, _dt: float) -> void: _bak(p, lerpf(1.5, 2.8, _y(k)))},
		{"sure": 3.8, "yazi": "Bu tünel artık iki yönlü. Hava kararmadan kapat ya da üstüne kazık dik.", "gir": func() -> void: ana.sahne.yol_goster = true,
			"kare": func(k: float, _t: float, _dt: float) -> void:
				_bak(_yolda(iz, (iz.size() - 1) * _y(k)) if iz.size() > 1 else p.lerp(d.ocak_merkez(), _y(k)), lerpf(1.8, 1.4, _y(k)))},
	], geri, 0.7)


func son_gece(bitti: Callable) -> void:
	var d: Dunya = ana.dunya
	var gorulen := d.harita.gorulen.duplicate()
	var p := Dunya.merkez(d.harita.yuvalar[0])
	var geri := func() -> void:
		d.harita.gorulen = gorulen
		d.yaratiklar = []
		ana.arayuz.buyuk_yazi("%d. Gece" % d.gun)
		bitti.call()
	d.harita.gor(p, 5.0)
	var dev := _yaratik("dev", p + Vector2(-0.8, 0.9))
	_ac([
		{"sure": 3.6, "yazi": "Altıncı gece. Kuyunun dibinde ağır bir şey uyandı.", "gir": func() -> void:
				d.yaratiklar = [dev]
				ana.sahne.ek_isik = [[p, 5.0, MAGARA]]
				ana.ses.cal("ocak", 0.6),
			"kare": func(k: float, t: float, dt: float) -> void:
				dev["p"].x += dt * 0.45
				if fmod(t, 0.9) < dt:
					ana.sahne._sarsinti = 4.0
				_bak(p + Vector2(0, 0.2), lerpf(1.6, 2.9, _y(k)))},
		{"sure": 3.4, "yazi": "Sabaha bu ateş kalırsa kış biter.",
			"kare": func(k: float, _t: float, _dt: float) -> void: _bak(d.ocak_merkez() + Vector2(0, -0.6), lerpf(1.5, 2.6, _y(k)))},
	], geri, 0.7)


func zafer(bitti: Callable) -> void:
	var d: Dunya = ana.dunya
	var oc := d.ocak_merkez()
	for i in d.oyuncular.size():
		d.oyuncular[i]["p"] = oc + Vector2(-2.4 + i * 4.8, 0)
		d.oyuncular[i]["yon"] = Vector2.RIGHT if i == 0 else Vector2.LEFT
		d.oyuncular[i]["baygin_t"] = 0.0
		d.oyuncular[i]["kaziyor"] = false
	var isik := [0.0]
	var gun := func(sn: float) -> void:      # gecenin son 4 sn'si, sonra sabahın ilk 3 sn'si
		d.gece = sn < 4.0
		d.saat = Veri.GECE - 4.0 + sn if sn < 4.0 else (sn - 4.0) * 0.8
	_ac([
		{"sure": 3.6, "yazi": "Altıncı sabah. Gözler birer birer söndü, ateş sönmedi.", "gir": func() -> void: ana.ses.cal("sabah"),
			"kare": func(k: float, t: float, _dt: float) -> void:
				gun.call(t)
				ana.sahne.ek = _koy(0.0)
				_bak(oc + Vector2(0, -0.5), lerpf(2.7, 1.9, _y(k)))},
		{"sure": 4.2, "yazi": "Közü ev ev taşıdılar. Köyde bacalar yeniden tütüyor.",
			"kare": func(k: float, t: float, _dt: float) -> void:
				gun.call(3.6 + t)
				ana.sahne.ek = _koy(_y(k * 2.0))
				_bak(oc + Vector2(lerpf(0.0, -8.0, _y(k)), -1.0), lerpf(1.9, 1.5, _y(k)))},
	], bitti, 0.5)


func yenilgi(bitti: Callable) -> void:
	var d: Dunya = ana.dunya
	var oc := d.ocak_merkez()
	d.yaratiklar = []
	for i in d.oyuncular.size():
		d.oyuncular[i]["p"] = oc + Vector2(-1.5 + i * 3.0, 0)
		d.oyuncular[i]["yon"] = Vector2.RIGHT if i == 0 else Vector2.LEFT
		d.oyuncular[i]["baygin_t"] = 0.0
		d.oyuncular[i]["kaziyor"] = false
	for i in 6:
		var s := -1.0 if i % 2 else 1.0
		var y := _yaratik("kemirgen" if i % 3 == 0 else "surungen", oc + Vector2(s * (6.5 + i * 0.8), 0.18))
		y["bak"] = -s
		d.yaratiklar.append(y)
	_ac([
		{"sure": 3.6, "yazi": "Ateş söndü. Kuyunun başı gözlerle doldu.", "gir": func() -> void: ana.ses.cal("yaratik", 0.6),
			"kare": func(k: float, _t: float, dt: float) -> void:
				for y: Dictionary in d.yaratiklar:
					if absf(y["p"].x - oc.x) > 2.8 + d.yaratiklar.find(y) * 0.45:
						y["p"].x += y["bak"] * 1.3 * dt
				_bak(oc + Vector2(0, -0.4), lerpf(1.6, 2.2, _y(k)))},
		{"sure": 3.8, "yazi": "Külün altında bir avuç köz kaldı. Yarın gece yeniden yakılır.", "gir": func() -> void: d.yaratiklar = [],
			"kare": func(k: float, _t: float, _dt: float) -> void:
				if randf() < 0.25:
					ana.sahne._toz(oc * H + Vector2(randf_range(-8, 8), 12), Renk.ATES, 1, 40.0, false)
				_bak(oc + Vector2(0, -0.1), lerpf(2.6, 4.2, _y(k)))},
	], bitti, 0.5)
