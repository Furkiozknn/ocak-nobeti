class_name Bot
extends RefCounted
## Oyuncu botu: aynı girdi sözlüğünü üretir. Rol "kazici" (gündüz maden), "bekci" (savunma) ya da "hepsi" (tek kişi).
## Gündüz değerli cevhere kazarak gider; akşamüstü kuyuya tuzak kurar; gece ocağı korur.

var rol := "hepsi"
var cesaret := 0.8 # mağaraya yakın kazma isteği (0 = hiç yaklaşmaz)
var beceri := 0.9 # dövüşte isabet ve tepki
var muhendis := true # tünel mühürler, tuzak kurar
var kesif := 0.0 # görülmemiş karanlığa merak (0-1)
var harca := "yedek" # "yedek": tuzak için ayırır, "hemen": eline geçeni harcar, "cimri": yalnız gerekeni
var duz := 0.0 # kuyunun altına düz inme isteği (yayıncı gösterisi)
var barutcu := false # akşam yola fıçı koyar, gece yaratık toplanınca patlatır
var tembel := 0.0 # saniye başına oyalanma olasılığı
var _oyalan_t := 0.0
var _karar_t := 0.0 # vuruş kararı aralığı
var _tepki_t := 0.0 # yaratık menzile girdikten sonra tepki gecikmesi
var rng := RandomNumberGenerator.new()
var _yol: Array = [] # Vector2i listesi
var _hedef := Vector2i(-1, -1)
var _plan_t := 0.0
var _kur_sirasi: Array = []
var _bekle_t := 0.0
var _takili_t := 0.0
var _son := Vector2.ZERO
var _sapma := Vector2.ZERO
var _sapma_t := 0.0
var _yakin := PackedByteArray() # mağaraya yakın hücreler


func _init(r: String = "hepsi", c: float = 0.8, b: float = 0.9, t: int = 1) -> void:
	rol = r
	cesaret = c
	beceri = b
	rng.seed = t


func girdi(d: Dunya, i: int, dt: float) -> Dictionary:
	var o: Dictionary = d.oyuncular[i]
	var g := {"hareket": Vector2.ZERO, "vur": false, "sec": false, "kur": false, "patlat": false, "yukselt": ""}
	if o["baygin_t"] > 0.0:
		return g
	if barutcu and d.gece:
		var fc := d.hedef_fici()
		# Kuyudan uzaktayken, en az iki yaratık ya da tek dev yanaşınca ateşle.
		if fc.x >= 0 and (o["p"] as Vector2).distance_to(Dunya.merkez(fc)) > Veri.BARUT_R \
				and (d.ficida(fc) >= 2 or d.yaratiklar.size() <= 2):
			g["patlat"] = true
	var p: Vector2 = o["p"]
	_plan_t -= dt
	if _oyalan_t > 0.0:
		_oyalan_t -= dt
		return g
	if tembel > 0.0 and rng.randf() < tembel * dt:
		_oyalan_t = rng.randf_range(2.0, 5.0)
	# Yükseltme: ocaktayken gücü yetiyorsa.
	if d.ocakta(p):
		var al := _alinacak(d)
		if al != "":
			g["yukselt"] = al
			return g
	# Yakında yaratık varsa dövüş.
	var yakin := _en_yakin_yaratik(d, p)
	if not yakin.is_empty():
		var yp: Vector2 = yakin["p"]
		var uz := p.distance_to(yp)
		var savas_menzil := 3.5 if (rol != "kazici" or d.gece) else 2.0
		if uz < savas_menzil:
			var f := yp - p
			g["hareket"] = f.normalized() if uz > 0.8 else Vector2.ZERO
			if uz < Veri.VURUS_MENZIL * 0.95:
				g["hareket"] = f.normalized() * 0.15
				# Tepki gecikmesi ve isabet: beceri düşükse geç ve ıskalayarak vurur.
				_tepki_t += dt
				_karar_t -= dt
				if _tepki_t > (1.0 - beceri) * 0.9 and _karar_t <= 0.0:
					_karar_t = Veri.VURUS_ARA
					g["vur"] = true
					if rng.randf() > beceri:
						g["hareket"] = -f.normalized() * 0.15 # yanlış yöne savurur
			else:
				_tepki_t = 0.0
			return g
	var akşam: bool = not d.gece and d.kalan_sure() < 22.0
	var nobet: bool = d.gece or akşam
	if rol == "bekci" or (rol == "hepsi" and nobet):
		return _savun(d, i, o, g, dt, akşam)
	if not d.gece and _alinacak(d) != "":
		return _ocaga_git(d, o, g, dt)
	return _maden(d, i, o, g, dt)


## Ocakta alınmaya değer ve gücü yeten yükseltme.
func _alinacak(d: Dunya) -> String:
	for id: String in ["kazma", "silah", "zirh", "onar"]:
		if id == "onar" and (d.gece or d.ocak_can > (95.0 if harca == "hemen" else 70.0)):
			continue
		if harca == "cimri" and (id == "silah" or id == "zirh"):
			continue
		if harca == "cimri" and id == "kazma" and int(d.canta["demir"]) < 10:
			continue
		var b := d.yukseltme_bedeli(id)
		if not b.is_empty() and d.karsilar(b) and _yedek_var(d, b):
			return id
	return ""


func _ocaga_git(d: Dunya, o: Dictionary, g: Dictionary, dt: float) -> Dictionary:
	var c := Dunya.hucre(o["p"])
	if _plan_t <= 0.0 or _hedef != Veri.OCAK or _yol.is_empty():
		_planla(d, c, Harita._i(Veri.OCAK.x, Veri.OCAK.y))
		_plan_t = 1.5
	return _yolu_izle(d, o, g, dt)


func _yedek_var(d: Dunya, bedel: Dictionary) -> bool:
	# Tuzak için biraz taş ve demir sakla.
	if not muhendis or harca == "hemen":
		return true
	for k: String in bedel:
		if k in ["tas", "demir"] and int(d.canta[k]) - int(bedel[k]) < 2 and d.gun >= 2:
			return false
	return true


func _en_yakin_yaratik(d: Dunya, p: Vector2) -> Dictionary:
	var en := INF
	var sec: Dictionary = {}
	for y: Dictionary in d.yaratiklar:
		var u := p.distance_to(y["p"])
		if u < en:
			en = u
			sec = y
	return sec


# ---------------------------------------------------------------- maden

func _maden(d: Dunya, i: int, o: Dictionary, g: Dictionary, dt: float) -> Dictionary:
	var p: Vector2 = o["p"]
	var c := Dunya.hucre(p)
	if _plan_t <= 0.0 or (_yol.is_empty() and _plan_t < 1.2):
		_planla(d, c)
		_plan_t = 1.5
	return _yolu_izle(d, o, g, dt)


func _planla(d: Dunya, c: Vector2i, hedef := -1) -> void:
	# Kovalı Dijkstra: bedel onda bir saniye (yürüme + kazma). Hedef puanı değer / (süre + 3).
	var n := Veri.EN * Veri.BOY
	var karo := d.harita.karo
	var gorulen := d.harita.gorulen
	var carpan := 1.0 + 0.45 * int(d.yukselt["kazma"])
	var tablo := PackedInt32Array()
	tablo.resize(Veri.DUVAR + 1)
	tablo[Veri.BOS] = 2
	for k: int in Veri.KAZI_SURE:
		tablo[k] = 2 + int(round(float(Veri.KAZI_SURE[k]) / carpan * 10.0))
	var deger := PackedFloat32Array()
	deger.resize(Veri.DUVAR + 1)
	deger[Veri.KOMUR] = 1.0 + (1.0 if int(d.canta["komur"]) < 4 else 0.0)
	deger[Veri.DEMIR] = 2.0 + (1.0 if int(d.canta["demir"]) < 4 else 0.0)
	deger[Veri.KRISTAL] = 3.5
	deger[Veri.TAS] = 0.35 if int(d.canta["tas"]) < 8 else 0.05
	if _yakin.is_empty():
		_yakin_kur(d)
	var ceza := int(round(30.0 * (1.0 - cesaret) * 10.0 * 0.2))
	var alt_sinir := 2 * Veri.EN
	var komsu := PackedInt32Array([1, -1, Veri.EN, -Veri.EN])
	var kd := PackedInt32Array()
	kd.resize(n)
	kd.fill(1 << 30)
	var ata := PackedInt32Array()
	ata.resize(n)
	ata.fill(-1)
	var kova: Array = []
	for k in 128:
		kova.append([])
	var bas := Harita._i(c.x, c.y)
	kd[bas] = 0
	(kova[0] as Array).append(bas)
	var bekleyen := 1
	var simdi := 0
	var en_puan := -1.0
	var en_hedef := -1
	var yuzey_alti := (Veri.YUZEY + 2) * Veri.EN
	while bekleyen > 0:
		# Bundan sonra bulunacak en iyi puan bile mevcut en iyiyi geçemezse dur.
		if en_puan > (100.0 if hedef >= 0 else 3.5 + duz * 4.0 + kesif) / (simdi * 0.1 + 3.0):
			break
		var liste: Array = kova[simdi & 127]
		while not liste.is_empty():
			var ci: int = liste.pop_back()
			bekleyen -= 1
			if kd[ci] != simdi:
				continue
			var k := karo[ci]
			var v := deger[k]
			if ci >= yuzey_alti and gorulen[ci] == 0:
				v = 0.0 if k == Veri.KAYA else 0.05 + kesif * 0.6
			if duz > 0.0 and ci % Veri.EN == Veri.OCAK.x and k != Veri.BOS and k != Veri.KAYA:
				v += duz * float(ci / Veri.EN) / Veri.BOY * 4.0
			if hedef >= 0:
				v = 100.0 if ci == hedef else 0.0
			if v > 0.0:
				var puan := v / (simdi * 0.1 + 3.0)
				if puan > en_puan:
					en_puan = puan
					en_hedef = ci
			for kk: int in komsu:
				var mi := ci + kk
				if mi < alt_sinir:
					continue
				var mk := karo[mi]
				var b := tablo[mk]
				if b == 0 or (mk != Veri.BOS and mi < Veri.YUZEY * Veri.EN):
					continue
				if _yakin[mi] == 1:
					b += ceza
				var nd := simdi + mini(b, 120)
				if nd < kd[mi]:
					kd[mi] = nd
					ata[mi] = ci
					(kova[nd & 127] as Array).append(mi)
					bekleyen += 1
		simdi += 1
	_yol = []
	if en_hedef < 0:
		return
	_hedef = Vector2i(en_hedef % Veri.EN, en_hedef / Veri.EN)
	var j := en_hedef
	while j >= 0 and j != bas:
		_yol.push_front(Vector2i(j % Veri.EN, j / Veri.EN))
		j = ata[j]


func _yakin_kur(d: Dunya) -> void:
	_yakin = PackedByteArray()
	_yakin.resize(Veri.EN * Veri.BOY)
	for y in Veri.BOY:
		for x in Veri.EN:
			if _magara_yakin(d, Vector2i(x, y)):
				_yakin[Harita._i(x, y)] = 1


func _deger(d: Dunya, k: int, x: int, y: int) -> float:
	if not d.harita.gordu(x, y) and y > Veri.YUZEY + 2:
		# Görülmemiş derinlik: keşif değeri azıcık.
		return 0.05 * (1.0 if k != Veri.KAYA else 0.0)
	match k:
		Veri.KOMUR:
			return 1.0 + (1.0 if int(d.canta["komur"]) < 4 else 0.0)
		Veri.DEMIR:
			return 2.0 + (1.0 if int(d.canta["demir"]) < 4 else 0.0)
		Veri.KRISTAL:
			return 3.5
		Veri.TAS:
			return 0.35 if int(d.canta["tas"]) < 8 else 0.05
	return 0.0


func _magara_yakin(d: Dunya, c: Vector2i) -> bool:
	for m: Vector2i in d.harita.yuvalar:
		if absi(c.x - m.x) <= 5 and absi(c.y - m.y) <= 4:
			return true
	return false


func _yolu_izle(d: Dunya, o: Dictionary, g: Dictionary, dt: float) -> Dictionary:
	var p: Vector2 = o["p"]
	var c := Dunya.hucre(p)
	while not _yol.is_empty() and _yol[0] == c:
		_yol.pop_front()
	if _yol.is_empty():
		return g
	var n: Vector2i = _yol[0]
	if absi(n.x - c.x) + absi(n.y - c.y) > 1:
		# Yoldan çıktı: yeniden planla.
		_plan_t = 0.0
		return g
	var hedef := Dunya.merkez(n)
	var f := hedef - p
	g["hareket"] = f.normalized()
	# Takılırsa kısa süre rastgele yöne kıpırda.
	if _sapma_t > 0.0:
		_sapma_t -= dt
		g["hareket"] = _sapma
	elif p.distance_to(_son) < 0.2 * dt and not o["kaziyor"]:
		_takili_t += dt
		if _takili_t > 0.7:
			_takili_t = 0.0
			_sapma_t = 0.3
			_sapma = Vector2.from_angle(rng.randf() * TAU)
			_plan_t = 0.0
	else:
		_takili_t = 0.0
	_son = p
	return g


# ---------------------------------------------------------------- savunma

func _savun(d: Dunya, i: int, o: Dictionary, g: Dictionary, dt: float, aksam: bool) -> Dictionary:
	var p: Vector2 = o["p"]
	# Mağaraya açılan tünel varsa ilk hücresini doldurarak mühürle.
	if muhendis and int(d.canta["tas"]) >= 2:
		var muhur := _muhur_yeri(d)
		if muhur != Vector2i(-1, -1):
			# Demir varsa kemirgenin de zor deleceği duvar, yoksa dolgu.
			var duvar := d.gun >= 3 and harca != "cimri" and d.karsilar({"tas": 3, "demir": 2})
			return _git_kur(d, o, g, muhur, "duvar" if duvar else "dolgu", dt)
	# Fıçı: yolun ocağa 7-10 hücre kala geçtiği yere.
	if barutcu and not d.gece and d.karsilar({"komur": 3, "tas": 1}):
		var yer := _fici_yeri(d)
		if yer.x >= 0:
			return _git_kur(d, o, g, yer, "barut", dt)
	# Kuyuya tuzak: kazık, fener, kule sırayla.
	if muhendis and harca != "cimri":
		var plan := [[Vector2i(Veri.OCAK.x, Veri.YUZEY + 1), "kazik"], [Vector2i(Veri.OCAK.x, Veri.YUZEY), "kazik"],
			[Vector2i(Veri.OCAK.x - 1, Veri.OCAK.y), "kule"], [Vector2i(Veri.OCAK.x, Veri.YUZEY + 2), "kazik"],
			[Vector2i(Veri.OCAK.x + 1, Veri.OCAK.y), "kule"], [Vector2i(Veri.OCAK.x + 2, Veri.OCAK.y), "fener"],
			[Vector2i(Veri.OCAK.x - 2, Veri.OCAK.y), "fener"]]
		for pl: Array in plan:
			var c: Vector2i = pl[0]
			var id: String = pl[1]
			var gerek: Dictionary = {}
			for b: Dictionary in d.acik_yapilar:
				if b["id"] == id:
					gerek = b["gerek"]
			if d.yapilar.has(c) or d.harita.kati(c.x, c.y) or not d.karsilar(gerek):
				continue
			if id == "fener" and d.gun < 3:
				continue # fener yarasalar gelince gerekir
			return _git_kur(d, o, g, c, id, dt)
	# Nöbet yeri: kuyunun dibi.
	var nobet := Dunya.merkez(Vector2i(Veri.OCAK.x, Veri.YUZEY))
	if not aksam and not d.gece:
		return _maden(d, i, o, g, dt)
	if p.distance_to(nobet) > 0.4:
		_yol = _duz_yol(d, Dunya.hucre(p), Vector2i(Veri.OCAK.x, Veri.YUZEY))
		if _yol.is_empty():
			return _ocaga_git(d, o, g, dt)
		return _yolu_izle(d, o, g, dt)
	return g


## Kemirgenlerin ocağa yaklaşırken geçeceği açık hücre (fıçı için); uygun yer yoksa ya da iki fıçı varsa (-1, -1).
func _fici_yeri(d: Dunya) -> Vector2i:
	var say := 0
	for c: Vector2i in d.yapilar:
		if d.yapilar[c]["tur"] == "barut":
			say += 1
	if say >= 2:
		return Vector2i(-1, -1)
	for m: Vector2i in d.harita.yuvalar:
		var c := m
		for adim in 200:
			var en := d.kemir_alan[Harita._i(c.x, c.y)]
			var sonraki := c
			for k: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n := c + k
				if Harita.icinde(n.x, n.y) and d.kemir_alan[Harita._i(n.x, n.y)] < en:
					en = d.kemir_alan[Harita._i(n.x, n.y)]
					sonraki = n
			if sonraki == c:
				break
			c = sonraki
			var uz := d.acik_alan[Harita._i(c.x, c.y)]
			if uz >= 5.0 and uz <= 10.0 and not d.yapilar.has(c):
				return c
	return Vector2i(-1, -1)


## Bir mağaradan ocağa açık yol varsa, mağaradan çıkan ilk tünel hücresi.
func _muhur_yeri(d: Dunya) -> Vector2i:
	for m: Vector2i in d.harita.yuvalar:
		var v := d.acik_alan[Harita._i(m.x, m.y)]
		if v >= Dunya.SONSUZ:
			continue
		# Mağaradan alanı izleyerek yukarı çık; mağara dışına çıkılan ilk hücre.
		var c := m
		for adim in 200:
			var en := d.acik_alan[Harita._i(c.x, c.y)]
			var sonraki := c
			for k: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n := c + k
				if Harita.icinde(n.x, n.y) and d.acik_alan[Harita._i(n.x, n.y)] < en:
					en = d.acik_alan[Harita._i(n.x, n.y)]
					sonraki = n
			if sonraki == c:
				break
			c = sonraki
			if not _magara_ici(d, c, m) and c.y >= Veri.YUZEY + 3:
				return c
	return Vector2i(-1, -1)


func _magara_ici(d: Dunya, c: Vector2i, m: Vector2i) -> bool:
	return absi(c.x - m.x) <= 4 and absi(c.y - m.y) <= 3


## Açık hücrelerden enine aramayla yol (kazmadan).
func _duz_yol(d: Dunya, a: Vector2i, b: Vector2i) -> Array:
	var ata := {}
	ata[a] = a
	var kuyruk: Array = [a]
	var bas := 0
	while bas < kuyruk.size():
		var c: Vector2i = kuyruk[bas]
		bas += 1
		if c == b:
			break
		for k: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := c + k
			if not ata.has(n) and not d.harita.kati(n.x, n.y):
				ata[n] = c
				kuyruk.append(n)
	if not ata.has(b):
		return []
	var yol: Array = []
	var j := b
	while j != a:
		yol.push_front(j)
		j = ata[j]
	return yol


func _git_kur(d: Dunya, o: Dictionary, g: Dictionary, c: Vector2i, id: String, dt: float) -> Dictionary:
	var p: Vector2 = o["p"]
	var pc := Dunya.hucre(p)
	# Dolgu önündeki hücreye, diğerleri bulunduğu hücreye kurulur.
	var dur := c
	var tikar := id == "dolgu" or id == "duvar"
	if tikar:
		# Hedefe komşu, ocak tarafındaki açık hücrede dur ve yüzünü dön.
		var en := Dunya.SONSUZ
		for k: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := c + k
			if not d.harita.kati(n.x, n.y) and d.acik_alan[Harita._i(n.x, n.y)] < en:
				en = d.acik_alan[Harita._i(n.x, n.y)]
				dur = n
		if dur == c:
			return g
	if pc != dur:
		_yol = _duz_yol(d, pc, dur)
		if _yol.is_empty():
			return _maden(d, 0, o, g, dt)
		return _yolu_izle(d, o, g, dt)
	var sec := 0
	for k in d.acik_yapilar.size():
		if d.acik_yapilar[k]["id"] == id:
			sec = k
	if int(o["secili"]) != sec:
		g["sec"] = true
		return g
	if tikar:
		var f := Dunya.merkez(c) - p
		if (o["yon"] as Vector2).dot(f.normalized()) < 0.9:
			g["hareket"] = f.normalized() * 0.3
			return g
	g["kur"] = true
	return g
