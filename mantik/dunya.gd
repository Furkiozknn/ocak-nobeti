class_name Dunya
extends RefCounted
## Oyun durumu ve kuralları. Girdiden ayrıdır: adim(dt, girdiler) her oyuncu için
## {"hareket": Vector2, "vur": bool, "sec": bool, "kur": bool, "patlat": bool, "yukselt": String} alır.
## Temel kural: kazdığın tüneller gece yaratıkların yoludur.

var harita := Harita.new()
var oyuncular: Array = [] # {p, yon, can, baygin_t, vurus_t, kazi_hucre, kazi_t, secili, hasar_t, rol}
var canta := {"tas": 0, "komur": 0, "demir": 0, "kristal": 0}
var yapilar: Dictionary = {} # Vector2i -> {tur, omur, t}
var yaratiklar: Array = [] # {tur, p, can, kemir_t, kemir_hucre, hasar_t, yavas}
var gun := 1
var gece := false
var saat := 0.0 # evrenin içindeki süre (gündüz ya da gece başından beri)
var t := 0.0 # toplam süre
var ocak_can := Veri.OCAK_CAN
var yukselt := {"kazma": 0, "silah": 0, "zirh": 0}
var kalici: Dictionary = {} # marketten getirilenler: id -> kademe ya da adet (kur'dan önce verilir)
var gece_sure := Veri.GECE
var kor_var := false # son kor daha yanmadı
var ocak_max := Veri.OCAK_CAN
var acik_yapilar: Array = [] # kurulabilen yapılar (Veri.YAPILAR'ın açık olanları)
var onarim := 0 # yapılan onarım sayısı (bedel artar)
var bitti := false
var kazandi := false
var olaylar: Array = []
var acik_alan := PackedFloat32Array() # ocağa açık tünelden uzaklık (sonsuz = ulaşılmaz)
var kemir_alan := PackedFloat32Array() # kemirerek ocağa varma maliyeti
var _alan_kirli := true
var _alan_t := 0.0
var _dalga: Array = [] # [zaman, tür, yuva]
var _gor_t := 0.0
var kolay := false # kolay: daha az yaratık, ocağa daha az hasar
var bagli: Array = [] # her yuva için: ocağa açık tünel var mı
var alan_surum := 0 # yol alanları her yeniden hesaplandığında artar
var sayac := {"kazilan": 0, "oldurulen": 0, "ocak_hasar": 0.0, "bayilma": 0, "yapi": 0, "patlama": 0, "cokme": 0}
const SONSUZ := 1.0e9


func kur(tohum: int, n: int) -> void:
	harita.uret(tohum)
	acik_yapilar = Veri.YAPILAR.filter(func(y: Dictionary) -> bool: return not y.get("kilit", false) or kalici.has(y["id"]))
	if guc("kiler") > 0:
		canta = {"tas": 5, "komur": 3, "demir": 1, "kristal": 0}
	canta["tas"] += 6 * guc("heybe")
	canta["komur"] += 5 * guc("cuval")
	canta["demir"] += 4 * guc("kulce")
	canta["kristal"] += guc("kese")
	ocak_max = Veri.OCAK_CAN + Veri.TUGLA_CAN * guc("tugla")
	gece_sure = Veri.GECE - Veri.HOROZ_SN * guc("horoz")
	kor_var = guc("kor") > 0
	ocak_can = ocak_max
	oyuncular = []
	for i in n:
		oyuncular.append({"p": Vector2(Veri.OCAK.x + 0.5 + (i - (n - 1) * 0.5) * 1.2, Veri.OCAK.y + 0.5), "yon": Vector2.DOWN,
			"can": Veri.CAN, "baygin_t": 0.0, "vurus_t": 0.0, "kazi_hucre": Vector2i(-1, -1), "kazi_t": 0.0, "secili": 0, "hasar_t": 0.0,
			"rol": "kazici" if i == 0 else "bekci", "kaziyor": false})
	_alanlari_hesapla()
	for o: Dictionary in oyuncular:
		harita.gor(o["p"], 4.0)
	harita.gor(Vector2(Veri.OCAK) + Vector2(0.5, 0.5), 5.0)


# ---------------------------------------------------------------- yardımcılar

## Marketten alınan ürünün kademesi (0: yok).
func guc(id: String) -> int:
	return int(kalici.get(id, 0))


static func hucre(p: Vector2) -> Vector2i:
	return Vector2i(int(floor(p.x)), int(floor(p.y)))


static func merkez(c: Vector2i) -> Vector2:
	return Vector2(c.x + 0.5, c.y + 0.5)


func ocak_merkez() -> Vector2:
	return merkez(Veri.OCAK)


func ocakta(p: Vector2) -> bool:
	return p.distance_to(ocak_merkez()) < 1.8


func karsilar(gerek: Dictionary) -> bool:
	for k: String in gerek:
		if int(canta.get(k, 0)) < int(gerek[k]):
			return false
	return true


func _harca(gerek: Dictionary) -> void:
	for k: String in gerek:
		canta[k] = int(canta[k]) - int(gerek[k])


func yukseltme_bedeli(id: String) -> Dictionary:
	for y: Dictionary in Veri.YUKSELTMELER:
		if y["id"] == id:
			var sv: Array = y["seviye"]
			if id == "onar":
				var b: Dictionary = sv[0]
				return {"komur": int(b["komur"]) + 2 * onarim, "tas": int(b["tas"]) + 2 * onarim}
			var lv := int(yukselt[id])
			return sv[lv] if lv < sv.size() else {}
	return {}


func gunduz() -> float:
	return Veri.ILK_GUNDUZ if gun == 1 else Veri.GUNDUZ


func kalan_sure() -> float:
	return (gece_sure if gece else gunduz()) - saat


# ---------------------------------------------------------------- adım

func adim(dt: float, girdiler: Array) -> void:
	olaylar = []
	if bitti:
		return
	t += dt
	saat += dt
	if not gece and saat >= gunduz():
		_gece_basla()
	elif gece and saat >= gece_sure:
		_gun_basla()
		if bitti:
			return
	if gece:
		while not _dalga.is_empty() and float(_dalga[0][0]) <= saat:
			var d: Array = _dalga.pop_front()
			_yaratik_cikar(d[1], d[2])
	for i in oyuncular.size():
		_oyuncu_adim(i, dt, girdiler[i] if i < girdiler.size() else {})
	_alan_t -= dt
	if _alan_kirli and _alan_t <= 0.0:
		_alanlari_hesapla()
	_yapilar_adim(dt)
	_yaratiklar_adim(dt)
	_gor_t -= dt
	if _gor_t <= 0.0:
		_gor_t = 0.2
		for o: Dictionary in oyuncular:
			harita.gor(o["p"], 5.2 if guc("lamba") > 0 else 3.6)
		for c: Vector2i in yapilar:
			if yapilar[c]["tur"] == "fener":
				harita.gor(merkez(c), Veri.FENER_R)
	if ocak_can <= 0.0 and kor_var:
		kor_var = false
		ocak_can = Veri.KOR_CAN
		olaylar.append({"tur": "kor", "p": ocak_merkez()})
	if ocak_can <= 0.0:
		ocak_can = 0.0
		bitti = true
		kazandi = false
		olaylar.append({"tur": "kaybetti"})


func _gece_basla() -> void:
	gece = true
	saat = 0.0
	_dalga = dalga_listesi(gun, oyuncular.size(), harita.yuvalar.size())
	if kolay:
		var az: Array = []
		for k in _dalga.size():
			if k % 3 != 2 or _dalga[k][1] == "dev":
				az.append(_dalga[k])
		_dalga = az
	olaylar.append({"tur": "gece", "gun": gun})


func _gun_basla() -> void:
	gece = false
	saat = 0.0
	# Gün doğunca yaratıklar mağaralara kaçar.
	for y: Dictionary in yaratiklar:
		olaylar.append({"tur": "kacti", "p": y["p"]})
	yaratiklar = []
	_dalga = []
	if gun >= Veri.GECE_SAYISI:
		bitti = true
		kazandi = true
		olaylar.append({"tur": "kazandi"})
		return
	gun += 1
	for o: Dictionary in oyuncular:
		if o["baygin_t"] <= 0.0:
			o["can"] = Veri.CAN
	olaylar.append({"tur": "sabah", "gun": gun})


## Gecenin yaratık listesi: [zaman, tür, yuva sırası]. Tek kişide daha az.
static func dalga_listesi(g: int, kisi: int, yuva: int) -> Array:
	var i := clampi(g - 1, 0, 5)
	var sur: int = [2, 4, 6, 8, 10, 12][i]
	var kem: int = [2, 3, 4, 5, 6, 8][i]
	var yar: int = [0, 0, 1, 2, 3, 4][i]
	var dev := 1 if g >= Veri.GECE_SAYISI else 0
	var kab: int = [0, 0, 0, 1, 2, 2][i]
	if kisi == 1:
		sur = int(ceil(sur * 0.75))
		kem = int(ceil(kem * 0.75))
		yar = int(ceil(yar * 0.75))
	var turler: Array = []
	for k in kem:
		turler.append("kemirgen")
	for k in sur:
		turler.append("surungen")
	# Yarasalar sürüngenlerin arasına karışır.
	for k in yar:
		turler.insert(mini(turler.size(), kem + int((k + 0.5) * sur / yar) + k), "yarasa")
	# Kabarcıklar 4. geceden sonra bir sürüngenin yerini alır.
	for k in kab:
		var s := turler.rfind("surungen")
		if s >= 0:
			turler[s] = "kabarcik"
	var sonuc: Array = []
	var n := turler.size()
	for k in n:
		# Kemirgenler önce çıkar: yol açmaya vakit bulsunlar.
		sonuc.append([2.0 + Veri.DOGUS_SPAWN * float(k) / maxf(1.0, n), turler[k], k % maxi(1, yuva)])
	if dev > 0:
		sonuc.append([12.0, "dev", 0])
		sonuc.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return sonuc


func _yaratik_cikar(tur: String, yuva: int) -> void:
	var m: Vector2i = harita.yuvalar[yuva % harita.yuvalar.size()]
	var bilgi: Dictionary = Veri.YARATIK[tur]
	var p := merkez(m) + Vector2(randf_range(-0.6, 0.6), randf_range(-0.4, 0.4))
	yaratiklar.append({"tur": tur, "p": p, "can": bilgi["can"], "kemir_t": 0.0, "kemir_hucre": Vector2i(-1, -1), "hasar_t": 0.0, "yavas": false, "vurulma_t": 0.0, "acele": gun == 1})
	olaylar.append({"tur": "yaratik", "p": p, "yaratik": tur})


# ---------------------------------------------------------------- oyuncu

func _oyuncu_adim(i: int, dt: float, g: Dictionary) -> void:
	var o: Dictionary = oyuncular[i]
	o["vurus_t"] = maxf(0.0, float(o["vurus_t"]) - dt)
	o["hasar_t"] = maxf(0.0, float(o["hasar_t"]) - dt)
	o["kaziyor"] = false
	if o["baygin_t"] > 0.0:
		o["baygin_t"] = float(o["baygin_t"]) - dt
		if o["baygin_t"] <= 0.0:
			o["p"] = ocak_merkez() + Vector2(0.0, 0.0)
			o["can"] = Veri.CAN
			olaylar.append({"tur": "kalkti", "i": i})
		return
	var h: Vector2 = g.get("hareket", Vector2.ZERO)
	if h.length() > 1.0:
		h = h.normalized()
	if h.length() > 0.1:
		# Bakış yönü dört yönden biri (kazı ve kurma için).
		o["yon"] = Vector2(signf(h.x), 0) if absf(h.x) >= absf(h.y) else Vector2(0, signf(h.y))
	_hareket(o, h, dt)
	# Ortak kamera: iki oyuncu çok uzaklaşamaz.
	if oyuncular.size() == 2:
		var diger: Dictionary = oyuncular[1 - i]
		if diger["baygin_t"] <= 0.0:
			var f: Vector2 = (o["p"] as Vector2) - (diger["p"] as Vector2)
			if f.length() > Veri.UZAK_SINIR:
				var geri: Vector2 = (diger["p"] as Vector2) + f.normalized() * Veri.UZAK_SINIR
				if not _carpar(geri):
					o["p"] = geri
	if h.length() > 0.1:
		_kaz(i, o, dt)
	else:
		o["kazi_t"] = 0.0
	if g.get("vur", false) and o["vurus_t"] <= 0.0:
		_vur(i, o)
	var dogrudan := int(g.get("sec_no", -1)) # yapı çubuğuna dokunuldu
	if dogrudan >= 0 and dogrudan < acik_yapilar.size():
		o["secili"] = dogrudan
		olaylar.append({"tur": "sec", "i": i})
	if g.get("sec", false):
		o["secili"] = (int(o["secili"]) + 1) % acik_yapilar.size()
		olaylar.append({"tur": "sec", "i": i})
	if g.get("kur", false):
		yapi_kur(i, acik_yapilar[o["secili"]]["id"])
	if g.get("patlat", false):
		patlat(i)
	var yk: String = g.get("yukselt", "")
	if yk != "":
		yukselt_al(i, yk)


func _carpar(p: Vector2) -> bool:
	var r := Veri.GOVDE
	for q: Vector2 in [p + Vector2(-r, -r), p + Vector2(r, -r), p + Vector2(-r, r), p + Vector2(r, r)]:
		var c := hucre(q)
		if harita.kati(c.x, c.y):
			return true
	return false


func _hareket(o: Dictionary, h: Vector2, dt: float) -> void:
	var p: Vector2 = o["p"]
	if _carpar(p):
		# Bir şekilde katıya gömüldüyse bulunduğu hücrenin ortasına kay.
		o["p"] = p.move_toward(merkez(hucre(p)), Veri.HIZ * dt)
		return
	var v := h * Veri.HIZ * dt
	# Dar tünelde köşeye takılmasın: dik eksende hücre ortasına hizala.
	if absf(h.y) > absf(h.x) and absf(h.y) > 0.1:
		var hedef_x: float = floor(p.x) + 0.5
		v.x += clampf(hedef_x - p.x, -Veri.HIZ * dt, Veri.HIZ * dt) * 0.6
	elif absf(h.x) > 0.1:
		var hedef_y: float = floor(p.y) + 0.5
		v.y += clampf(hedef_y - p.y, -Veri.HIZ * dt, Veri.HIZ * dt) * 0.6
	var yeni := Vector2(p.x + v.x, p.y)
	if not _carpar(yeni):
		p = yeni
	yeni = Vector2(p.x, p.y + v.y)
	if not _carpar(yeni):
		p = yeni
	o["p"] = p


func _kaz(i: int, o: Dictionary, dt: float) -> void:
	var yon: Vector2 = o["yon"]
	var c := hucre((o["p"] as Vector2) + yon * (Veri.GOVDE + 0.25))
	if c == hucre(o["p"]) or not harita.kazilabilir(c.x, c.y):
		var kaya := c != hucre(o["p"]) and c.y > Veri.YUZEY and harita.al(c.x, c.y) == Veri.KAYA
		var once := float(o.get("kaya_t", 0.0))
		o["kaya_t"] = once + dt if kaya else 0.0
		if once < Veri.KAYA_UYARI and float(o["kaya_t"]) >= Veri.KAYA_UYARI:
			olaylar.append({"tur": "kaya", "i": i, "p": merkez(c)})
		o["kazi_t"] = 0.0
		o["kazi_hucre"] = Vector2i(-1, -1)
		return
	o["kaya_t"] = 0.0
	if c != o["kazi_hucre"]:
		o["kazi_hucre"] = c
		o["kazi_t"] = 0.0
	var k := harita.al(c.x, c.y)
	var carpan := 1.0 + 0.45 * int(yukselt["kazma"])
	if o["rol"] == "bekci" and oyuncular.size() == 2:
		carpan *= 0.6 # bekçi de kazar ama yavaş
	o["kazi_t"] = float(o["kazi_t"]) + dt * carpan
	o["kaziyor"] = true
	if o["kazi_t"] >= float(Veri.KAZI_SURE[k]):
		harita.koy(c.x, c.y, Veri.BOS)
		o["kazi_t"] = 0.0
		sayac["kazilan"] += 1
		var verir: String = Veri.KAZI_VERIR.get(k, "")
		if verir != "":
			canta[verir] = int(canta[verir]) + 1
		_alan_kirli = true
		olaylar.append({"tur": "kazdi", "p": merkez(c), "karo": k, "verir": verir, "i": i})


func _vur(i: int, o: Dictionary) -> void:
	o["vurus_t"] = Veri.VURUS_ARA
	var p: Vector2 = o["p"]
	var yon: Vector2 = o["yon"]
	var guc := 1.0 + Veri.SILAH_ARTIS * int(yukselt["silah"])
	var vurdu := false
	for y: Dictionary in yaratiklar:
		var f: Vector2 = (y["p"] as Vector2) - p
		var d := f.length()
		if d < Veri.VURUS_MENZIL and (d < 0.7 or f.normalized().dot(yon) > 0.3):
			_yarala(y, guc, p)
			vurdu = true
	olaylar.append({"tur": "vurdu" if vurdu else "savurdu", "i": i, "p": p + yon * 0.8})


func _yarala(y: Dictionary, hasar: float, kaynak: Vector2) -> void:
	y["can"] = float(y["can"]) - hasar
	y["vurulma_t"] = 0.15
	var it: Vector2 = ((y["p"] as Vector2) - kaynak).normalized() * 0.25
	if not _yaratik_carpar(y, (y["p"] as Vector2) + it):
		y["p"] = (y["p"] as Vector2) + it


func yapi_kur(i: int, id: String) -> bool:
	var o: Dictionary = oyuncular[i]
	var bilgi: Dictionary = {}
	for b: Dictionary in acik_yapilar:
		if b["id"] == id:
			bilgi = b
	if bilgi.is_empty():
		return false
	if not karsilar(bilgi["gerek"]):
		olaylar.append({"tur": "yetmez", "i": i, "id": id})
		return false
	var kendi := hucre(o["p"])
	var on := hucre((o["p"] as Vector2) + (o["yon"] as Vector2) * 1.0)
	var tikar := id == "dolgu" or id == "duvar" # tüneli tıkayanlar öndeki hücreye konur
	var adaylar := [on] if tikar else [kendi, on]
	for c: Vector2i in adaylar:
		if _kurulabilir(c, id):
			_harca(bilgi["gerek"])
			if tikar:
				harita.koy(c.x, c.y, Veri.DOLGU if id == "dolgu" else Veri.DUVAR)
				yapilar.erase(c)
			else:
				yapilar[c] = {"tur": id, "omur": Veri.KAZIK_OMUR, "t": 0.0}
				if id == "yem":
					yapilar[c]["omur"] = Veri.YEM_OMUR
				elif id == "matkap":
					yapilar[c]["yon"] = Vector2i(o["yon"])
					yapilar[c]["omur"] = matkap_uzun()
					yapilar[c]["t"] = Veri.MATKAP_ARA
			_alan_kirli = true
			sayac["yapi"] += 1
			olaylar.append({"tur": "kurdu", "id": id, "p": merkez(c), "i": i})
			return true
	olaylar.append({"tur": "yer_yok", "i": i, "id": id})
	return false


func _kurulabilir(c: Vector2i, id: String) -> bool:
	if harita.kati(c.x, c.y) or c == Veri.OCAK or c.y < Veri.YUZEY - 1:
		return false
	if id == "dolgu" or id == "duvar":
		if c.y < Veri.YUZEY:
			return false
		# Gövdesi hücreye taşan oyuncu ya da yaratık varsa dolgu konmaz (içine gömülmesin).
		return _hucre_bos(c)
	if id == "kapi" and (c.y < Veri.YUZEY or yaratiklar.any(func(y: Dictionary) -> bool: return hucre(y["p"]) == c)):
		return false
	return not yapilar.has(c)


func yukselt_al(i: int, id: String) -> bool:
	var o: Dictionary = oyuncular[i]
	if not ocakta(o["p"]):
		olaylar.append({"tur": "ocaga_gel", "i": i})
		return false
	if id == "onar" and gece:
		olaylar.append({"tur": "gece_onarilmaz", "i": i})
		return false
	if id == "onar" and ocak_can >= ocak_max:
		return false
	var bedel := yukseltme_bedeli(id)
	if bedel.is_empty() or not karsilar(bedel):
		olaylar.append({"tur": "yetmez", "i": i, "id": id})
		return false
	_harca(bedel)
	if id == "onar":
		ocak_can = minf(ocak_max, ocak_can + 25.0)
		onarim += 1
	else:
		yukselt[id] = int(yukselt[id]) + 1
	olaylar.append({"tur": "yukseldi", "id": id, "i": i})
	return true


# ---------------------------------------------------------------- yapılar ve yaratıklar

## Bir fıçının etki alanındaki yaratık sayısı.
func ficida(c: Vector2i) -> int:
	var n := 0
	for y: Dictionary in yaratiklar:
		if merkez(c).distance_to(y["p"]) < Veri.BARUT_R:
			n += 1
	return n


## Patlat tuşunun ateşleyeceği fıçı: yanında en çok yaratık olan. Yaratık yoksa (-1, -1).
func hedef_fici() -> Vector2i:
	var sec := Vector2i(-1, -1)
	var en := 0
	for c: Vector2i in yapilar:
		if yapilar[c]["tur"] == "barut" and not yapilar[c].has("fitil"):
			var n := ficida(c)
			if n > en:
				en = n
				sec = c
	return sec


func patlat(i: int) -> bool:
	var c := hedef_fici()
	if c.x < 0:
		var var_mi := yapilar.values().any(func(y: Dictionary) -> bool: return y["tur"] == "barut")
		olaylar.append({"tur": "fici_bos" if var_mi else "fici_yok", "i": i})
		return false
	yapilar[c]["fitil"] = Veri.BARUT_FITIL
	olaylar.append({"tur": "fitil", "p": merkez(c), "i": i})
	return true


func _patla(c: Vector2i) -> void:
	yapilar.erase(c)
	sayac["patlama"] += 1
	var m := merkez(c)
	var vurulan := 0
	for y: Dictionary in yaratiklar:
		if m.distance_to(y["p"]) < Veri.BARUT_R:
			_yarala(y, Veri.BARUT_HASAR * (Veri.SIKI_BARUT if guc("sikibarut") > 0 else 1.0), m)
			vurulan += 1
	for i in oyuncular.size():
		var o: Dictionary = oyuncular[i]
		if o["baygin_t"] <= 0.0 and m.distance_to(o["p"]) < Veri.BARUT_R * 0.8:
			o["can"] = int(o["can"]) - 2
			o["hasar_t"] = Veri.OYUNCU_HASAR_ARA
			olaylar.append({"tur": "oyuncu_yara", "i": i, "p": o["p"]})
			if int(o["can"]) <= 0:
				o["baygin_t"] = Veri.CORBA_SURE if guc("corba") > 0 else Veri.BAYGIN_SURE
				sayac["bayilma"] += 1
				olaylar.append({"tur": "bayildi", "i": i, "p": o["p"]})
	# Çökme: boş tünel hücreleri toprakla dolar. Mağaranın içi, yüzey ve kuyunun ağzı çökmez.
	var r := int(ceil(Veri.BARUT_COKME))
	for yy in range(c.y - r, c.y + r + 1):
		for xx in range(c.x - r, c.x + r + 1):
			var h := Vector2i(xx, yy)
			if merkez(h).distance_to(m) > Veri.BARUT_COKME or yy <= Veri.YUZEY or not Harita.icinde(xx, yy) or harita.al(xx, yy) != Veri.BOS:
				continue
			if harita.yuvalar.any(func(yv: Vector2i) -> bool: return absi(h.x - yv.x) <= 3 and absi(h.y - yv.y) <= 2):
				continue
			if yapilar.has(h) or not _hucre_bos(h):
				continue
			harita.koy(xx, yy, Veri.TOPRAK)
			sayac["cokme"] += 1
	_alan_kirli = true
	olaylar.append({"tur": "patladi", "p": m, "vurulan": vurulan})
	# Zincirleme: yakındaki öbür fıçılar da tutuşur.
	for k: Vector2i in yapilar:
		if yapilar[k]["tur"] == "barut" and not yapilar[k].has("fitil") and merkez(k).distance_to(m) < Veri.BARUT_R + 0.5:
			yapilar[k]["fitil"] = 0.15


## Hücreye gövdesi taşan oyuncu ya da sağ kalan yaratık var mı?
func _hucre_bos(c: Vector2i) -> bool:
	var m := merkez(c)
	for o: Dictionary in oyuncular:
		var f: Vector2 = ((o["p"] as Vector2) - m).abs()
		if f.x < 0.5 + Veri.GOVDE and f.y < 0.5 + Veri.GOVDE:
			return false
	for y: Dictionary in yaratiklar:
		var f: Vector2 = ((y["p"] as Vector2) - m).abs()
		var r := float(Veri.YARATIK[y["tur"]]["r"])
		if float(y["can"]) > 0.0 and f.x < 0.5 + r and f.y < 0.5 + r:
			return false
	return true


func matkap_uzun() -> int:
	return Veri.MATKAP_UZUN_2 if guc("matkap") > 1 else Veri.MATKAP_UZUN


## Matkap: yönündeki ilk katı hücreyi kazar. Kayaya, yapıya ya da mağaraya varınca biter (false).
func _matkap_kaz(c: Vector2i, y: Dictionary) -> bool:
	var h := c
	for k in matkap_uzun():
		h += y["yon"] as Vector2i
		if h.y < Veri.YUZEY or yapilar.has(h):
			return false
		if not harita.kati(h.x, h.y):
			continue
		if not harita.kazilabilir(h.x, h.y) or int(y["omur"]) <= 0:
			return false
		var karo := harita.al(h.x, h.y)
		harita.koy(h.x, h.y, Veri.BOS)
		harita.gor(merkez(h), 2.2)
		sayac["kazilan"] += 1
		y["omur"] = int(y["omur"]) - 1
		var verir: String = Veri.KAZI_VERIR.get(karo, "")
		if verir != "":
			canta[verir] = int(canta[verir]) + 1
		_alan_kirli = true
		olaylar.append({"tur": "matkap", "p": merkez(h), "karo": karo, "verir": verir})
		return true
	return false


func _yapilar_adim(dt: float) -> void:
	var silinecek: Array = []
	var biten: Array = []
	for c: Vector2i in yapilar.keys():
		if yapilar.has(c) and yapilar[c].has("fitil"):
			yapilar[c]["fitil"] = float(yapilar[c]["fitil"]) - dt
			if float(yapilar[c]["fitil"]) <= 0.0:
				_patla(c)
	for c: Vector2i in yapilar:
		var y: Dictionary = yapilar[c]
		y["t"] = float(y["t"]) - dt
		if y["tur"] == "kazik" and y["t"] <= 0.0:
			for yr: Dictionary in yaratiklar:
				if hucre(yr["p"]) == c and not Veri.YARATIK[yr["tur"]].get("ucar", false):
					_yarala(yr, Veri.KAZIK_HASAR, merkez(c))
					y["omur"] = int(y["omur"]) - 1
					y["t"] = Veri.KAZIK_ARA
					olaylar.append({"tur": "kazik", "p": merkez(c)})
			if int(y["omur"]) <= 0:
				silinecek.append(c)
		elif y["tur"] == "kule" and y["t"] <= 0.0:
			var en := Veri.KULE_MENZIL * (Veri.BOBIN_MENZIL if guc("bobin") > 0 else 1.0)
			var hedef: Dictionary = {}
			for yr: Dictionary in yaratiklar:
				var d := merkez(c).distance_to(yr["p"])
				if d < en:
					en = d
					hedef = yr
			if not hedef.is_empty():
				_yarala(hedef, 1.0, merkez(c))
				y["t"] = Veri.KULE_ARA
				olaylar.append({"tur": "kule", "p": merkez(c), "hedef": hedef["p"]})
		elif y["tur"] == "matkap" and y["t"] <= 0.0:
			y["t"] = Veri.MATKAP_ARA
			if not _matkap_kaz(c, y):
				biten.append(c)
	for c: Vector2i in biten:
		yapilar.erase(c)
		canta["demir"] = int(canta["demir"]) + 1 # biten matkabın demiri geri gelir
		olaylar.append({"tur": "matkap_bitti", "p": merkez(c)})
	for c: Vector2i in silinecek:
		yapilar.erase(c)
		olaylar.append({"tur": "kazik_kirildi", "p": merkez(c)})


func _kapi_mi(c: Vector2i) -> bool:
	return yapilar.has(c) and yapilar[c]["tur"] == "kapi"


## Yanında durup yenecek yem var mı? Varsa yemden düşer.
func _yem_ye(y: Dictionary, dt: float) -> bool:
	for c: Vector2i in yapilar:
		if yapilar[c]["tur"] == "yem" and merkez(c).distance_to(y["p"]) < Veri.YEM_R:
			yapilar[c]["omur"] = float(yapilar[c]["omur"]) - dt * (3.0 if y["tur"] == "dev" else 1.0)
			if float(yapilar[c]["omur"]) <= 0.0:
				yapilar.erase(c)
				olaylar.append({"tur": "yem_bitti", "p": merkez(c)})
			return true
	return false


func _yaratik_carpar(y: Dictionary, p: Vector2) -> bool:
	var r: float = float(Veri.YARATIK[y["tur"]]["r"]) * 0.8
	for q: Vector2 in [p + Vector2(-r, -r), p + Vector2(r, -r), p + Vector2(-r, r), p + Vector2(r, r)]:
		var c := hucre(q)
		if harita.kati(c.x, c.y) or _kapi_mi(c):
			return true
	return false


func _fenerde(p: Vector2) -> bool:
	for c: Vector2i in yapilar:
		if yapilar[c]["tur"] == "fener" and merkez(c).distance_to(p) < Veri.FENER_R:
			return true
	return false


func _yaratiklar_adim(dt: float) -> void:
	var olen: Array = []
	for y: Dictionary in yaratiklar:
		y["hasar_t"] = maxf(0.0, float(y["hasar_t"]) - dt)
		y["vurulma_t"] = maxf(0.0, float(y["vurulma_t"]) - dt)
		if float(y["can"]) <= 0.0:
			olen.append(y)
			continue
		var bilgi: Dictionary = Veri.YARATIK[y["tur"]]
		var c := hucre(y["p"])
		var alan := kemir_alan if bilgi["kemirir"] else acik_alan
		var simdi := _alan(alan, c)
		# Ocağa vardı mı?
		if (y["p"] as Vector2).distance_to(ocak_merkez()) < 0.7:
			var zarar: float = float(bilgi["hasar"]) * (0.7 if kolay else 1.0) * (Veri.ILK_GECE_HASAR if y.has("acele") and gun == 1 else 1.0) * (1.0 - Veri.ZIRH_AZALT * int(yukselt["zirh"]))
			ocak_can -= zarar
			sayac["ocak_hasar"] += zarar
			olaylar.append({"tur": "ocak_vuruldu", "p": y["p"], "hasar": zarar, "yaratik": y["tur"]})
			y["can"] = 0.0
			olen.append(y)
			continue
		# En yakın oyuncuya değerse yaralar.
		for i in oyuncular.size():
			var o: Dictionary = oyuncular[i]
			if o["baygin_t"] <= 0.0 and (o["p"] as Vector2).distance_to(y["p"]) < 0.6 and o["hasar_t"] <= 0.0:
				o["can"] = int(o["can"]) - 1
				o["hasar_t"] = Veri.OYUNCU_HASAR_ARA
				olaylar.append({"tur": "oyuncu_yara", "i": i, "p": o["p"]})
				if int(o["can"]) <= 0:
					o["baygin_t"] = Veri.CORBA_SURE if guc("corba") > 0 else Veri.BAYGIN_SURE
					sayac["bayilma"] += 1
					olaylar.append({"tur": "bayildi", "i": i, "p": o["p"]})
		if simdi >= SONSUZ:
			continue # yol yok: mağarada bekler
		if _yem_ye(y, dt):
			continue
		# Komşu hücrelerden alanı en düşük olana git.
		var en := simdi
		var sonraki := c
		for k: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := c + k
			var v := _alan(alan, n)
			if v < en - 0.001:
				en = v
				sonraki = n
		var acele := Veri.ILK_GECE_ACELE if y.get("acele", false) else 1.0
		if acele > 1.0 and (y["p"] as Vector2).distance_to(ocak_merkez()) < Veri.ACELE_BITIS:
			y["acele"] = false
		var hiz: float = float(bilgi["hiz"]) * acele
		y["yavas"] = _fenerde(y["p"])
		if y["yavas"]:
			hiz *= float(bilgi.get("fener", Veri.FENER_YAVAS))
		if sonraki == c:
			# Hücre ortasına yürü (ocak hücresi de bu durumda).
			y["p"] = (y["p"] as Vector2).move_toward(merkez(c), hiz * dt)
			continue
		var kapi := _kapi_mi(sonraki)
		if harita.kati(sonraki.x, sonraki.y) or kapi:
			# Kemirir: önce hücre ortasına gel, sonra komşuyu kemir.
			y["p"] = (y["p"] as Vector2).move_toward(merkez(c), hiz * dt)
			if y["kemir_hucre"] != sonraki:
				y["kemir_hucre"] = sonraki
				y["kemir_t"] = 0.0
			y["kemir_t"] = float(y["kemir_t"]) + dt * acele
			var k := harita.al(sonraki.x, sonraki.y)
			var sure: float = (Veri.KAPI_KEMIR if kapi else float(Veri.KEMIR_SURE.get(k, 99.0))) * (0.6 if y["tur"] == "dev" else 1.0)
			if y["kemir_t"] >= sure:
				harita.koy(sonraki.x, sonraki.y, Veri.BOS)
				if kapi:
					yapilar.erase(sonraki)
					olaylar.append({"tur": "kapi_kirildi", "p": merkez(sonraki)})
				y["kemir_t"] = 0.0
				_alan_kirli = true
				olaylar.append({"tur": "kemirdi", "p": merkez(sonraki), "karo": k})
			continue
		var hedef := merkez(sonraki)
		# Köşe kesmesin: önce bulunduğu hücrenin ortasına hizalan.
		var p: Vector2 = y["p"]
		var dikey := sonraki.x == c.x
		if dikey and absf(p.x - merkez(c).x) > 0.08:
			hedef = Vector2(merkez(c).x, p.y)
		elif not dikey and absf(p.y - merkez(c).y) > 0.08:
			hedef = Vector2(p.x, merkez(c).y)
		y["p"] = p.move_toward(hedef, hiz * dt)
	for y: Dictionary in olen:
		if y in yaratiklar:
			yaratiklar.erase(y)
			if float(y["can"]) <= 0.0 and (y["p"] as Vector2).distance_to(ocak_merkez()) >= 0.7:
				sayac["oldurulen"] += 1
				if y["tur"] == "kabarcik":
					_kabarcik_patla(y["p"])
				olaylar.append({"tur": "oldu", "p": y["p"], "yaratik": y["tur"]})


## Kabarcık ölünce asit saçar: yakınındaki yapılar erir (fıçı varsa tutuşur).
func _kabarcik_patla(p: Vector2) -> void:
	var eriyen := 0
	for c: Vector2i in yapilar.keys():
		if merkez(c).distance_to(p) < Veri.KABARCIK_R:
			if yapilar[c]["tur"] == "barut":
				yapilar[c]["fitil"] = 0.15
			else:
				yapilar.erase(c)
				eriyen += 1
	if eriyen > 0:
		_alan_kirli = true
	olaylar.append({"tur": "asit", "p": p, "eriyen": eriyen})


## Nöbet sonunda kazanılan köz: gece başına 1, 15 yaratık başına 1, zaferde 3 fazla.
## Hiç kazmadan ve savunmadan bekleyen nöbet kazanç getirmez.
func _bos_nobet() -> bool:
	return int(sayac["kazilan"]) == 0 and int(sayac["oldurulen"]) == 0


func koz_kazanci() -> int:
	if _bos_nobet():
		return 0
	return (gun if kazandi else gun - 1) + int(sayac["oldurulen"]) / 15 + (3 if kazandi else 0)


## Market seviyesinin puanı: atlatılan gece, yenilen yaratık, zafer.
func nobet_puani() -> int:
	if _bos_nobet():
		return 0
	return Veri.PUAN_GECE * (gun if kazandi else gun - 1) + int(sayac["oldurulen"]) + (Veri.PUAN_ZAFER if kazandi else 0)


func _alan(alan: PackedFloat32Array, c: Vector2i) -> float:
	if not Harita.icinde(c.x, c.y):
		return SONSUZ
	return alan[Harita._i(c.x, c.y)]


# ---------------------------------------------------------------- yol alanları

func _alanlari_hesapla() -> void:
	_alan_kirli = false
	_alan_t = 0.2
	alan_surum += 1
	var n := Veri.EN * Veri.BOY
	var karo := harita.karo
	var alt_sinir := 2 * Veri.EN # 0-1. satırlar gökyüzü, geçilmez
	var komsu := PackedInt32Array([1, -1, Veri.EN, -Veri.EN])
	var o := Harita._i(Veri.OCAK.x, Veri.OCAK.y)
	acik_alan.resize(n)
	acik_alan.fill(SONSUZ)
	kemir_alan.resize(n)
	kemir_alan.fill(SONSUZ)
	# Açık alan: ocaktan açık hücrelerde enine arama. Kenar sütunlar ve dip satır kaya olduğundan
	# geçilebilir hücrenin komşusu ızgaradan taşmaz.
	var kuyruk := PackedInt32Array()
	kuyruk.resize(n)
	kuyruk[0] = o
	var bas := 0
	var son := 1
	acik_alan[o] = 0.0
	var kapilar := {}
	for h: Vector2i in yapilar:
		if yapilar[h]["tur"] == "kapi":
			kapilar[Harita._i(h.x, h.y)] = true
	while bas < son:
		var c := kuyruk[bas]
		bas += 1
		var d := acik_alan[c] + 1.0
		for k: int in komsu:
			var m := c + k
			if m >= alt_sinir and karo[m] == Veri.BOS and acik_alan[m] >= SONSUZ and not kapilar.has(m):
				acik_alan[m] = d
				kuyruk[son] = m
				son += 1
	# Kemirme alanı: kovalı Dijkstra (Dial). Bedel onda bir saniye; katı hücre kemirme süresi kadar pahalı.
	var tablo := PackedInt32Array()
	tablo.resize(Veri.DUVAR + 1)
	tablo[Veri.BOS] = 10
	for k: int in Veri.KEMIR_SURE:
		tablo[k] = 10 + int(round(float(Veri.KEMIR_SURE[k]) * 11.0))
	var kd := PackedInt32Array()
	kd.resize(n)
	kd.fill(1 << 30)
	var kova: Array = []
	for k in 128:
		kova.append([])
	kd[o] = 0
	(kova[0] as Array).append(o)
	var bekleyen := 1
	var simdi := 0
	while bekleyen > 0:
		var liste: Array = kova[simdi & 127]
		while not liste.is_empty():
			var c: int = liste.pop_back()
			bekleyen -= 1
			if kd[c] != simdi:
				continue
			for k: int in komsu:
				var m := c + k
				if m < alt_sinir:
					continue
				var b := tablo[karo[m]]
				if b == 0:
					continue
				if kapilar.has(m):
					b = 10 + int(Veri.KAPI_KEMIR * 11.0)
				var nd := simdi + b
				if nd < kd[m]:
					kd[m] = nd
					(kova[nd & 127] as Array).append(m)
					bekleyen += 1
		simdi += 1
	for i in n:
		if kd[i] < (1 << 30):
			kemir_alan[i] = kd[i] * 0.1
	# Bir mağaraya yeni yol açıldıysa haber ver.
	var eski := bagli
	bagli = []
	for k in harita.yuvalar.size():
		var yv: Vector2i = harita.yuvalar[k]
		var acik: bool = acik_alan[Harita._i(yv.x, yv.y)] < SONSUZ
		bagli.append(acik)
		if acik and k < eski.size() and not eski[k]:
			olaylar.append({"tur": "yol_acildi", "p": merkez(yv), "yuva": k})
