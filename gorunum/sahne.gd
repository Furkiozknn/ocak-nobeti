extends Node2D
## Dünya çizimi: yandan kesit. Görülmemiş yer simsiyah; görülen yer ışık kaynaklarına göre aydınlanır.
## Akşamüstü ve gece, yaratıkların ocağa gideceği yol turkuaz (açık tünel) ve kızıl (kemirilecek) çizilir.

const Kayit = preload("res://gorunum/kayit.gd")      # tek çizimde toplama
const H := Veri.HUCRE
const GOK := 7 # haritanın üstünde çizilen gökyüzü satırı

var _k: Kayit
var dunya: Dunya
var kamera: Camera2D
var sabit_zoom := 0.0
var ocak_kamera := false # görsel çekimi: kamera ocağa sabit
var yazilar_acik := true
var cekim = null # ara sahne kamerası: Vector3(x, y, yakınlık) piksel; null: oyunun kendi kamerası
var ek := Callable() # ara sahnede eklenen çizim: (Kayit, parlak mı)
var yol_goster := false # ara sahnede açık yolu gündüz de çizer
var ek_isik: Array = [] # ara sahne ışıkları: [hücre, yarıçap, renk]
var yazi_olcek := 1.0 # küçük pencerede dünya yazıları büyür
var zaman := 0.0
var _parca: Array = [] # {p, v, omur, ilk, renk, boy, yer}
var _yazilar: Array = [] # {p, metin, renk, omur}
var _cizgiler: Array = [] # {a, b, omur, renk}
var _halkalar: Array = [] # {p, omur, ilk, renk, r}
var _sarsinti := 0.0
var _font: Font
# Katmanlar: gökyüzü (bu düğüm) < maden (tek dörtgen, gölgelendirici) < nesneler < ışık (çarpma) < parlayanlar
var _maden: MeshInstance2D
var _nesne: Node2D
var _isik_dugum: MeshInstance2D
var _parlak: Node2D
var _isima: Node2D
var _eski_karo := PackedByteArray()
var _eski_gor := PackedByteArray()
var _kontrol_t := 0.0
var _dolu_v := PackedByteArray()      # rg: dolu, görüldü
var _tur_v := PackedByteArray()       # rgb: tür, komşu türü, rastgele
var _isik_v := PackedByteArray()      # sabit ışıkların rengi
var _dokular: Array = []              # [resim, doku]: dolu, tür, ışık
var _isik_imza: Array = []
var _goruntu := Rect2()
var _kristaller := PackedVector2Array()
static var _ocak_agi := {}
static var baret := "" # marketten takılan görünüşler
static var alev := ""
var _bakis: Array = [Vector2.RIGHT, Vector2.LEFT]
var _yol_surum := -1
var _yol_onbellek: Array = [] # [hücre listesi, açık mı]


func _ready() -> void:
	_font = ThemeDB.fallback_font
	kamera = Camera2D.new()
	add_child(kamera)
	kamera.make_current()
	_maden = _dortgen("maden", 2)
	_nesne = Node2D.new()
	add_child(_nesne)
	_nesne.draw.connect(_nesne_ciz)
	_isik_dugum = _dortgen("isik", 0)
	_isima = Node2D.new()                 # toplamalı ışıma: alev, fener, göz, kıvılcım
	_isima.material = CanvasItemMaterial.new()
	(_isima.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add_child(_isima)
	_isima.draw.connect(_isima_ciz)
	_parlak = Node2D.new()
	add_child(_parlak)
	_parlak.draw.connect(_parlak_ciz)
	var n := Veri.EN * Veri.BOY
	for v: PackedByteArray in [_dolu_v, _tur_v, _isik_v]:
		v.resize(n * 4)
		v.fill(255)
		var img := Image.create_from_data(Veri.EN, Veri.BOY, false, Image.FORMAT_RGBA8, v)
		_dokular.append([img, ImageTexture.create_from_image(img)])
	_dolu_v.resize(n * 4)
	_tur_v.resize(n * 4)
	_isik_v.resize(n * 4)
	_isik_v.fill(255)
	for m: ShaderMaterial in [_maden.material, _isik_dugum.material]:
		m.set_shader_parameter("dolu", _dokular[0][1])
	_maden.material.set_shader_parameter("tur", _dokular[1][1])
	_maden.material.set_shader_parameter("doku", preload("res://doku/maden.png"))
	_maden.material.set_shader_parameter("cevher", preload("res://doku/cevher.png"))
	_isik_dugum.material.set_shader_parameter("sabit", _dokular[2][1])


## Haritayı örten tek dörtgen (ust: ilk satır).
func _dortgen(golge: String, ust: int) -> MeshInstance2D:
	var k := Kayit.new()
	k.draw_rect(Rect2(0, ust * H, Veri.EN * H, (Veri.BOY - ust) * H), Color.WHITE)
	var m := MeshInstance2D.new()
	m.mesh = k.ag()
	m.material = ShaderMaterial.new()
	m.material.shader = load("res://gorunum/%s.gdshader" % golge)
	add_child(m)
	return m


func _doku_yenile(i: int, v: PackedByteArray) -> void:
	_dokular[i][0].set_data(Veri.EN, Veri.BOY, false, Image.FORMAT_RGBA8, v)
	_dokular[i][1].update(_dokular[i][0])


func kur(d: Dunya) -> void:
	dunya = d
	_parca = []
	_yazilar = []
	_cizgiler = []
	_halkalar = []
	_eski_karo = PackedByteArray()
	_eski_gor = PackedByteArray()
	_yol_surum = -1
	ani_kamera()


func ani_kamera() -> void:
	if dunya == null:
		return
	var h := _kamera_hedef()
	kamera.position = h[0]
	kamera.zoom = Vector2.ONE * float(h[1])


func _kamera_hedef() -> Array:
	var ekran := get_viewport_rect().size
	var noktalar: Array = []
	for o: Dictionary in dunya.oyuncular:
		noktalar.append((o["p"] as Vector2) * H)
	if noktalar.is_empty() or ocak_kamera:
		noktalar = [dunya.ocak_merkez() * H + Vector2(0, 5.0 * H)]
	var kutu := Rect2(noktalar[0], Vector2.ZERO)
	for p: Vector2 in noktalar:
		kutu = kutu.expand(p)
	var z := ekran.y / 720.0 * 1.3
	if sabit_zoom > 0.0:
		z = sabit_zoom * ekran.y / 720.0
	elif noktalar.size() > 1:
		var gerek := kutu.size + Vector2(10.0, 7.0) * H
		z = minf(z, minf(ekran.x / gerek.x, ekran.y / gerek.y))
	z = maxf(z, ekran.x / (Veri.EN * H))
	var m := kutu.get_center()
	var yari := ekran / z * 0.5
	var sol := yari.x
	var sag := Veri.EN * H - yari.x
	m.x = clampf(m.x, sol, sag) if sol < sag else Veri.EN * H * 0.5
	var ust := -GOK * H + yari.y
	var alt := Veri.BOY * H - yari.y
	m.y = clampf(m.y, ust, alt) if ust < alt else (alt + ust) * 0.5
	return [m, z]


func guncelle(dt: float) -> void:
	zaman += dt
	if dunya == null:
		return
	var h := _kamera_hedef()
	var k := 1.0 - exp(-5.0 * dt)
	kamera.position = kamera.position.lerp(h[0], k)
	kamera.zoom = kamera.zoom.lerp(Vector2.ONE * float(h[1]), 1.0 - exp(-3.0 * dt))
	if cekim != null:
		kamera.position = Vector2(cekim.x, cekim.y)
		kamera.zoom = Vector2(cekim.z, cekim.z)
	_sarsinti = maxf(0.0, _sarsinti - dt * 14.0)
	kamera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _sarsinti
	for p: Dictionary in _parca:
		p["omur"] -= dt
		p["v"] = (p["v"] as Vector2) + Vector2(0, 520.0 if p["yer"] else 0.0) * dt
		p["v"] = (p["v"] as Vector2) * (1.0 - 2.0 * dt)
		p["p"] = (p["p"] as Vector2) + (p["v"] as Vector2) * dt
	_parca = _parca.filter(func(p: Dictionary) -> bool: return p["omur"] > 0.0)
	for y: Dictionary in _yazilar:
		y["omur"] -= dt
		y["p"] = (y["p"] as Vector2) + Vector2(0, -26.0 * dt)
	_yazilar = _yazilar.filter(func(y: Dictionary) -> bool: return y["omur"] > 0.0)
	for c: Dictionary in _cizgiler:
		c["omur"] -= dt
	_cizgiler = _cizgiler.filter(func(c: Dictionary) -> bool: return c["omur"] > 0.0)
	for c: Dictionary in _halkalar:
		c["omur"] -= dt
	_halkalar = _halkalar.filter(func(c: Dictionary) -> bool: return c["omur"] > 0.0)
	yazi_olcek = 1.4 if get_window().size.y < 460 else 1.0
	_kontrol_t -= dt
	if _kontrol_t <= 0.0:
		_kontrol_t = 0.12
		_maden_yenile()
		_isik_guncelle()
	_lamba_ver()
	queue_redraw()
	_nesne.queue_redraw()
	_parlak.queue_redraw()
	_isima.queue_redraw()


## Değişen hücreleri veri dokularına yazar. Satır satır karşılaştırılır: çoğu kare hiçbir şey değişmez.
func _maden_yenile() -> void:
	var h := dunya.harita
	if h.karo == _eski_karo and h.gorulen == _eski_gor:
		return
	var en := Veri.EN
	var hepsi := _eski_karo.size() != h.karo.size()
	for y in Veri.BOY:
		var a := y * en
		if not hepsi and h.karo.slice(a, a + en) == _eski_karo.slice(a, a + en) and h.gorulen.slice(a, a + en) == _eski_gor.slice(a, a + en):
			continue
		for x in en:
			var i := a + x
			if hepsi or h.karo[i] != _eski_karo[i]:
				_dolu_v[i * 4] = 0 if h.karo[i] == Veri.BOS else 255
				for k: Vector2i in [Vector2i(x, y), Vector2i(x - 1, y), Vector2i(x + 1, y), Vector2i(x, y - 1), Vector2i(x, y + 1)]:
					if Harita.icinde(k.x, k.y):
						_tur_yaz(k.x, k.y)
			_dolu_v[i * 4 + 1] = 255 if h.gorulen[i] == 1 or y <= 3 else 0
	_kristaller = PackedVector2Array()
	var i2 := h.karo.find(Veri.KRISTAL)
	while i2 >= 0:
		if h.gorulen[i2] == 1:
			_kristaller.append(Vector2(i2 % en + 0.5, i2 / en + 0.55) * H)
		i2 = h.karo.find(Veri.KRISTAL, i2 + 1)
	_eski_karo = h.karo.duplicate()
	_eski_gor = h.gorulen.duplicate()
	_isik_imza = []
	_doku_yenile(0, _dolu_v)
	_doku_yenile(1, _tur_v)


func _tur_yaz(x: int, y: int) -> void:
	var h := dunya.harita
	var i := (y * Veri.EN + x) * 4
	var k := h.al(x, y)
	_tur_v[i] = k
	_tur_v[i + 1] = k
	_tur_v[i + 2] = ((x * 73856093) ^ (y * 19349663)) >> 3 & 0xff
	if k == Veri.BOS or k >= Veri.DOLGU:
		_tur_v[i + 1] = Veri.TOPRAK
		for u: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
			var q := h.al(x + u.x, y + u.y)
			if q != Veri.BOS and q < Veri.DOLGU:
				_tur_v[i + 1] = q if q == Veri.TOPRAK or q == Veri.KAYA else Veri.TAS
				break


## Sabit ışıklar (gün ışığı, ocak, fener, kule): yalnız biri değişince hesaplanır. Baret fenerleri gölgelendiricide.
func _isik_guncelle() -> void:
	var gun := gun_isigi()
	var imza := [int(gun * 50.0), int(dunya.ocak_can / 5.0), dunya.yapilar.keys(), dunya.harita.karo.size(), ek_isik.duplicate()]
	if imza == _isik_imza:
		return
	_isik_imza = imza
	var h := dunya.harita
	var en := Veri.EN
	var hafiza := Color(0.15, 0.15, 0.185)
	var l := PackedColorArray()
	l.resize(en * Veri.BOY)
	for y in Veri.BOY:
		var g := maxf(0.0, 1.0 - (y - 2.6) * 0.45) * gun * 0.62
		l_satir(l, y, hafiza + Color(g, g * 0.94, g * 0.82))
	for i in h.karo.size():
		if h.karo[i] == Veri.KRISTAL:
			l[i] = Color(0.42, 0.3, 0.5)
	for isik: Array in _isiklar_al():
		var m: Vector2 = isik[0]
		var r: float = isik[1]
		var renk: Color = isik[2]
		for y in range(maxi(3, int(m.y - r)), mini(Veri.BOY, int(m.y + r) + 1)):
			for x in range(maxi(0, int(m.x - r)), mini(en, int(m.x + r) + 1)):
				var u := 1.0 - Vector2(x + 0.5, y + 0.5).distance_to(m) / r
				if u > 0.0:
					l[y * en + x] += renk * u
	for i in l.size():
		var c := l[i]
		_isik_v[i * 4] = mini(255, int(c.r * 255.0))
		_isik_v[i * 4 + 1] = mini(255, int(c.g * 255.0))
		_isik_v[i * 4 + 2] = mini(255, int(c.b * 255.0))
	_doku_yenile(2, _isik_v)


func l_satir(l: PackedColorArray, y: int, c: Color) -> void:
	for x in Veri.EN:
		l[y * Veri.EN + x] = c


## Baret fenerlerinin yeri, yönü ve gücü.
func _lamba_ver() -> void:
	var yer := PackedVector2Array([Vector2(-99, -99), Vector2(-99, -99)])
	var yon := PackedVector2Array([Vector2.RIGHT, Vector2.RIGHT])
	var guc := PackedFloat32Array([0.0, 0.0])
	for i in mini(2, dunya.oyuncular.size()):
		var o: Dictionary = dunya.oyuncular[i]
		yer[i] = (o["p"] as Vector2) + Vector2(0, -0.3)
		var hedef: Vector2 = o["yon"]
		_bakis[i] = (_bakis[i] as Vector2).lerp(hedef, 0.18).normalized() if (_bakis[i] as Vector2).dot(hedef) > -0.9 else hedef
		yon[i] = _bakis[i]
		guc[i] = 0.35 if o["baygin_t"] > 0.0 else (1.15 if dunya.guc("lamba") > 0 else 1.0) * (1.0 + 0.03 * sin(zaman * 11.0 + i))
	for m: ShaderMaterial in [_maden.material, _isik_dugum.material]:
		m.set_shader_parameter("lamba", yer)
		m.set_shader_parameter("gun", gun_isigi())
	_isik_dugum.material.set_shader_parameter("yon", yon)
	_isik_dugum.material.set_shader_parameter("guc", guc)


# ---------------------------------------------------------------- olaylar

func _toz(p: Vector2, renk: Color, n: int, hiz: float = 120.0, yer := true) -> void:
	if _parca.size() > 260:
		return
	for k in n:
		var o := randf_range(0.35, 0.8)
		_parca.append({"p": p, "v": Vector2.from_angle(randf() * TAU) * randf_range(hiz * 0.3, hiz) + Vector2(0, -60.0 if yer else 0.0),
			"omur": o, "ilk": o, "renk": renk, "boy": randf_range(2.0, 4.5), "yer": yer})


func _yazi_ekle(p: Vector2, metin: String, renk: Color) -> void:
	if not yazilar_acik:
		return
	_yazilar.append({"p": p, "metin": metin, "renk": renk, "omur": 1.1})


func olay(o: Dictionary) -> void:
	var p: Vector2 = (o.get("p", Vector2.ZERO) as Vector2) * H
	match o["tur"]:
		"kazdi":
			_toz(p, _karo_renk(int(o["karo"])), 9)
			var v: String = o["verir"]
			if v != "" and v != "tas":
				_yazi_ekle(p + Vector2(0, -10), "+1 " + Renk.CANTA_AD[v], Renk.CANTA[v])
				_halkalar.append({"p": p, "omur": 0.35, "ilk": 0.35, "renk": Renk.CANTA[v], "r": 20.0})
			_sarsinti = maxf(_sarsinti, 1.5)
		"vurdu":
			_toz(p, Renk.ISIK_SICAK, 8, 200.0, false)
			_sarsinti = maxf(_sarsinti, 2.5)
		"savurdu":
			_toz(p, Renk.SOLUK, 3, 80.0, false)
		"kurdu":
			_toz(p, Renk.TOZ, 14, 150.0)
			_halkalar.append({"p": p, "omur": 0.4, "ilk": 0.4, "renk": Renk.ISIK, "r": 26.0})
		"matkap":
			_toz(p, _karo_renk(int(o["karo"])), 9)
			var mv: String = o["verir"]
			if mv != "" and mv != "tas":
				_yazi_ekle(p + Vector2(0, -10), "+1 " + Renk.CANTA_AD[mv], Renk.CANTA[mv])
		"matkap_bitti", "yem_bitti":
			_toz(p, Renk.SOLUK, 10, 120.0)
		"kapi_kirildi":
			_toz(p, Renk.AHSAP, 18, 200.0)
			_sarsinti = maxf(_sarsinti, 3.0)
		"asit":
			_toz(p, Renk.ASIT, 26, 240.0, false)
			_halkalar.append({"p": p, "omur": 0.45, "ilk": 0.45, "renk": Renk.ASIT, "r": Veri.KABARCIK_R * H})
			if int(o["eriyen"]) > 0:
				_yazi_ekle(p + Vector2(0, -20), "%d yapı eridi" % int(o["eriyen"]), Renk.ASIT)
		"kemirdi":
			_toz(p, Renk.KOTU.darkened(0.3), 10)
		"ocak_vuruldu":
			_toz(dunya.ocak_merkez() * H, Renk.ATES, 22, 260.0, false)
			_sarsinti = 9.0
			_yazi_ekle(dunya.ocak_merkez() * H + Vector2(0, -40), "-%d" % int(o["hasar"]), Renk.KOTU)
		"oyuncu_yara":
			_toz(p, Renk.KOTU, 8, 160.0, false)
			_sarsinti = maxf(_sarsinti, 4.0)
		"bayildi":
			_yazi_ekle(p + Vector2(0, -24), "Bayıldı!", Renk.KOTU)
		"kalkti":
			_halkalar.append({"p": dunya.ocak_merkez() * H, "omur": 0.5, "ilk": 0.5, "renk": Renk.IYI, "r": 30.0})
		"kazik":
			_toz(p, Renk.KAZIK, 5, 120.0, false)
		"kazik_kirildi":
			_toz(p, Renk.KAZIK, 12, 160.0)
		"kule":
			_cizgiler.append({"a": p + Vector2(0, -12), "b": (o["hedef"] as Vector2) * H, "omur": 0.12, "renk": Renk.KIVILCIM})
		"patladi":
			_toz(p, Renk.ATES, 40, 420.0, false)
			_toz(p, Renk.TOZ, 34, 260.0)
			_halkalar.append({"p": p, "omur": 0.5, "ilk": 0.5, "renk": Renk.ATES_UC, "r": Veri.BARUT_R * H})
			_sarsinti = 13.0
			if int(o["vurulan"]) > 0:
				_yazi_ekle(p + Vector2(0, -20), "%d yaratık!" % int(o["vurulan"]), Renk.ATES_UC)
		"fitil":
			_toz(p, Renk.ATES_UC, 10, 160.0, false)
		"oldu":
			_toz(p, Renk.GOZ, 14, 200.0, false)
			_toz(p, Renk.YARATIK_KENAR, 10, 140.0)
		"yol_acildi":
			_halkalar.append({"p": p, "omur": 1.2, "ilk": 1.2, "renk": Renk.GOZ, "r": 90.0})
			_sarsinti = maxf(_sarsinti, 3.0)
		"yetmez", "yer_yok":
			pass
		"yukseldi":
			_halkalar.append({"p": dunya.ocak_merkez() * H, "omur": 0.6, "ilk": 0.6, "renk": Renk.ISIK, "r": 50.0})
			_toz(dunya.ocak_merkez() * H, Renk.ATES_UC, 16, 200.0, false)


func _karo_renk(k: int) -> Color:
	match k:
		Veri.TOPRAK:
			return Renk.TOPRAK
		Veri.KOMUR:
			return Renk.KOMUR_PARLAK
		Veri.DEMIR:
			return Renk.DEMIR
		Veri.KRISTAL:
			return Renk.KRISTAL
		Veri.DOLGU:
			return Renk.DOLGU
		Veri.DUVAR:
			return Renk.DUVAR
	return Renk.TAS


# ---------------------------------------------------------------- ışık

## Gündüz/gece oranı: 1 gündüz, 0 gece; akşam ve sabah geçişli.
func gun_isigi() -> float:
	if dunya == null:
		return 1.0
	if dunya.gece:
		return clampf(1.0 - dunya.saat / 4.0, 0.0, 1.0) * 0.3 + clampf((dunya.saat - (dunya.gece_sure - 5.0)) / 5.0, 0.0, 1.0) * 0.5
	return clampf(dunya.kalan_sure() / 20.0, 0.0, 1.0) * 0.7 + 0.3 * clampf(dunya.saat / 3.0, 0.0, 1.0)


## [merkez (hücre), yarıçap, renk]
func _isiklar_al() -> Array:
	var l: Array = ek_isik.duplicate()
	for c: Vector2i in dunya.yapilar:
		var m := Dunya.merkez(c)
		match dunya.yapilar[c]["tur"]:
			"fener":
				l.append([m, Veri.FENER_R + 2.0, Color(0.92, 0.68, 0.38)])
			"kule":
				l.append([m, 2.6, Color(0.22, 0.42, 0.5)])
			"matkap", "barut", "kapi", "yem":
				l.append([m, 1.9, Color(0.36, 0.3, 0.24)])
	var ates := clampf(dunya.ocak_can / dunya.ocak_max, 0.2, 1.0)
	l.append([dunya.ocak_merkez(), 4.0 + ates * 2.0, Color(0.95, 0.56, 0.26) * (1.0 if dunya.ocak_can > 0.0 else 0.35)])
	return l


# ---------------------------------------------------------------- çizim

## Bu düğüm: karanlık zemin ve gökyüzü.
func _draw() -> void:
	if dunya == null:
		return
	var ekran := get_viewport_rect().size
	var yari := ekran / kamera.zoom.x * 0.5
	var merkez := kamera.position + kamera.offset
	_k = Kayit.new(self)
	_k.draw_rect(Rect2(merkez - yari - Vector2(40, 40), yari * 2.0 + Vector2(80, 80)), Renk.KARA)
	_goruntu = Rect2(merkez - yari, yari * 2.0)
	var x0 := maxi(0, int(floor((merkez.x - yari.x) / H)))
	var x1 := mini(Veri.EN - 1, int(floor((merkez.x + yari.x) / H)))
	var y0 := int(floor((merkez.y - yari.y) / H))
	_gok(x0, x1, y0, gun_isigi())
	_k.bas(self)
	for l: Array in draw_list:
		draw_mesh(l[0], null, l[1], l[2])
	draw_list.clear()


## Işıktan etkilenen nesneler: yapılar, ocak gövdesi, çatlaklar, yaratık gövdeleri, oyuncular.
func _nesne_ciz() -> void:
	if dunya == null:
		return
	var c := Kayit.new(_nesne)
	if ek.is_valid():
		ek.call(c, false)
	if _goruntu.position.y < 4.0 * H:
		var hal := int(dunya.ocak_can / dunya.ocak_max < 0.7) + int(dunya.ocak_can / dunya.ocak_max < 0.4)
		var om := dunya.ocak_merkez() * H
		if not _ocak_agi.has(hal):
			var ok := Kayit.new()
			_ocak_ciz(ok, false)
			_ocak_agi[hal] = ok.ag()
		_nesne.draw_mesh(_ocak_agi[hal], null)
		for k in 3:
			var u := Vector2.from_angle(zaman * 0.7 + k * PI / 3.0) * 9.0
			c.draw_line(om + Vector2(0, -H * 2.6) - u, om + Vector2(0, -H * 2.6) + u, Renk.KAZIK.darkened(0.4), 1.6)
	_yapilar_ciz(c, false)
	_kazi_catlak(c)
	for y: Dictionary in dunya.yaratiklar:
		var p: Vector2 = y["p"]
		var hc := Dunya.hucre(p)
		if dunya.harita.gordu(hc.x, hc.y):
			yaratik_ciz(c, p * H, y["tur"], 1.0, 1.0, float(y["vurulma_t"]) > 0.0, zaman, bool(y["yavas"]), "govde", _bak(y))
	for i in dunya.oyuncular.size():
		_oyuncu(c, i)
	c.bas(_nesne)


## Karanlıkta da görünenler: gözler, ateş, fener ışıması, gece yolu, efektler ve yazılar.
func _parlak_ciz() -> void:
	if dunya == null:
		return
	var c := Kayit.new(_parlak)
	if ek.is_valid():
		ek.call(c, true)
	_yuvalar_ciz(c)
	if yol_goster or (cekim == null and (dunya.gece or dunya.kalan_sure() < 25.0)):
		_yollar(c)
	if _goruntu.position.y < 4.0 * H:
		_ocak_ciz(c, true)
	_yapilar_ciz(c, true)
	for y: Dictionary in dunya.yaratiklar:
		var p: Vector2 = y["p"]
		var hc := Dunya.hucre(p)
		if dunya.harita.gordu(hc.x, hc.y):
			yaratik_ciz(c, p * H, y["tur"], 1.0, 1.0, false, zaman, false, "goz", float(y.get("bak", 1.0)))
	for ci: Dictionary in _cizgiler:
		c.draw_line(ci["a"], ci["b"], Color(ci["renk"], 0.4), 7.0)
		c.draw_line(ci["a"], ci["b"], ci["renk"], 2.5)
	for ha: Dictionary in _halkalar:
		var t: float = 1.0 - float(ha["omur"]) / float(ha["ilk"])
		c.draw_arc(ha["p"], float(ha["r"]) * (0.3 + t), 0.0, TAU, 32, Color(ha["renk"], 1.0 - t), 3.0)
	for p: Dictionary in _parca:
		var a := clampf(float(p["omur"]) / float(p["ilk"]), 0.0, 1.0)
		var b: float = p["boy"]
		if p["yer"]:
			c.draw_set_transform(p["p"], float(p["ilk"]) * 40.0 + float(p["omur"]) * 6.0)
			c.draw_rect(Rect2(-b * 0.5, -b * 0.5, b, b), Color(p["renk"], a))
			c.draw_set_transform(Vector2.ZERO)
	for y: Dictionary in _yazilar:
		var metin := tr(y["metin"])
		var a := clampf(float(y["omur"]) * 2.0, 0.0, 1.0)
		var fb := int(15 * yazi_olcek)
		var gen := _font.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, fb).x
		var p: Vector2 = (y["p"] as Vector2) - Vector2(gen * 0.5, 0)
		c.draw_string_outline(_font, p, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, fb, 5, Color(Renk.MUREKKEP, a))
		c.draw_string(_font, p, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, fb, Color(y["renk"], a))
	# İki kişide ad etiketleri, baygınlıkta "z".
	for i in dunya.oyuncular.size():
		var o: Dictionary = dunya.oyuncular[i]
		var px := (o["p"] as Vector2) * H
		if o["baygin_t"] > 0.0:
			for k in 3:
				var t := fmod(zaman * 0.8 + k / 3.0, 1.0)
				c.draw_string(_font, px + Vector2(6 + k * 4, -14 - t * 18), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 12 + k * 2, Color(Renk.YAZI, 1.0 - t))
		elif dunya.oyuncular.size() == 2 and yazilar_acik:
			var ad: String = tr(Renk.OYUNCU_AD[i])
			var fb := int(12 * yazi_olcek)
			var gen := _font.get_string_size(ad, HORIZONTAL_ALIGNMENT_LEFT, -1, fb).x
			c.draw_string_outline(_font, px + Vector2(-gen * 0.5, -24), ad, HORIZONTAL_ALIGNMENT_LEFT, -1, fb, 4, Renk.MUREKKEP)
			c.draw_string(_font, px + Vector2(-gen * 0.5, -24), ad, HORIZONTAL_ALIGNMENT_LEFT, -1, fb, Renk.OYUNCU[i])
	c.bas(_parlak)


func _gok(x0: int, x1: int, y0: int, gun: float) -> void:
	if y0 > 3:
		return
	var sol := (x0 - 1) * H
	var sag := (x1 + 2) * H
	var ust := -GOK * H - 40.0
	var alt := 3.0 * H
	var aksam := 0.0
	if not dunya.gece:
		aksam = clampf(1.0 - dunya.kalan_sure() / 20.0, 0.0, 1.0)
	elif dunya.saat > dunya.gece_sure - 6.0:
		aksam = clampf((dunya.saat - (dunya.gece_sure - 6.0)) / 6.0, 0.0, 1.0) * 0.7
	var g_ust := Renk.GECE_UST.lerp(Renk.GUN_UST, gun).lerp(Renk.AKSAM_UST, aksam * 0.6)
	var g_alt := Renk.GECE_ALT.lerp(Renk.GUN_ALT, gun).lerp(Renk.AKSAM_ALT, aksam * 0.8)
	_k.draw_polygon(PackedVector2Array([Vector2(sol, ust), Vector2(sag, ust), Vector2(sag, alt), Vector2(sol, alt)]),
		PackedColorArray([g_ust, g_ust, g_alt, g_alt]))
	if _goruntu.position.y < ust:      # dik ekrandaki ara sahne: gökyüzü yukarı sürer
		_k.draw_rect(Rect2(sol, _goruntu.position.y - 40.0, sag - sol, ust - _goruntu.position.y + 41.0), g_ust)
	if gun < 0.6:
		var a := 1.0 - gun / 0.6
		for k in 60:
			var sx := float((k * 7919) % (Veri.EN * 32)) / 32.0 * H
			var sy := -GOK * H + float((k * 104729) % 180)
			var kirp := 0.6 + 0.4 * sin(zaman * 2.0 + k)
			_k.draw_rect(Rect2(sx, sy, 2, 2), Color(1, 1, 1, a * kirp * 0.8))
		_k.parilti(Vector2(30.0 * H, -5.0 * H), 90.0, Color(0.6, 0.7, 1.0, 0.22 * a))
		_k.draw_circle(Vector2(30.0 * H, -5.0 * H), 18.0, Color(0.92, 0.94, 1.0, a))
		_k.draw_circle(Vector2(30.0 * H + 7, -5.0 * H - 4), 15.0, Color(g_ust, a))
	else:
		var gy := lerpf(-1.5, -5.5, clampf(gun, 0.0, 1.0)) * H
		_k.parilti(Vector2(9.0 * H, gy), 210.0, Color(1.0, 0.8, 0.5, 0.5))
		_k.draw_circle(Vector2(9.0 * H, gy), 22.0, Color(1.0, 0.85, 0.55, 0.9))
	if _sirtlar.is_empty():
		_sirt_kur()
	var en: float = Veri.EN * H
	for i in 6:
		var bx := fposmod(i * 311.0 + zaman * (3.0 + i % 3), en + 400.0) - 200.0
		var by := -GOK * H + 34.0 + (i * 47) % 96
		var br := g_alt.lerp(Color.WHITE, 0.35 * gun + 0.06)
		draw_list.append([_bulut, Transform2D(0.0, Vector2(1.0 + (i % 3) * 0.3, 0.8 + (i % 2) * 0.25), 0.0, Vector2(bx, by)), Color(br, 0.42 * (0.35 + 0.65 * gun))])
	for i in 3:
		draw_list.append([_sirtlar[i], Transform2D.IDENTITY, Renk.DAG.lerp(g_alt, [0.62, 0.36, 0.08][i] * (0.45 + 0.55 * gun)).darkened([0.0, 0.05, 0.3][i])])


var draw_list: Array = []
static var _sirtlar: Array = []
static var _bulut: ArrayMesh
## Üç dağ sırtı (en öndeki çamlı) ve bulut: bir kez kurulur, rengi saate göre verilir.
func _sirt_kur() -> void:
	var sol := -200.0
	var sag: float = Veri.EN * H + 200.0
	var g := RandomNumberGenerator.new()
	g.seed = 11
	for i in 3:
		var k := Kayit.new()
		var x := sol
		var once := 0.0
		while x < sag:
			var yy := 0.0
			match i:
				0: yy = -0.6 - absf(sin(x * 0.0052 + 0.4)) * 2.6 - absf(sin(x * 0.017)) * 0.7
				1: yy = 0.7 - absf(sin(x * 0.0083 + 1.9)) * 2.0 - absf(sin(x * 0.029 + 0.6)) * 0.45
				_: yy = 2.0 - (sin(x * 0.011) * 0.35 + sin(x * 0.027 + 1.3) * 0.22 + 0.6)
			yy *= H
			if x > sol:
				k.draw_primitive(PackedVector2Array([Vector2(x - 8, once), Vector2(x, yy), Vector2(x, 3.1 * H), Vector2(x - 8, once), Vector2(x, 3.1 * H), Vector2(x - 8, 3.1 * H)]),
					PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE]), PackedVector2Array())
			if i == 2 and g.randf() < 0.42 and absf(x - (Veri.OCAK.x + 0.5) * H) > 60.0:
				var boy := g.randf_range(16.0, 40.0)
				for n in 3:
					var t := yy + 4.0 - boy * n * 0.27
					var w := boy * (0.30 - n * 0.07)
					k.draw_colored_polygon(PackedVector2Array([Vector2(x - w, t), Vector2(x, t - boy * 0.48), Vector2(x + w, t)]), Color(0.82, 0.86, 0.84))
			once = yy
			x += 8.0
		_sirtlar.append(k.ag())
	var b := Kayit.new()
	for n in 9:
		b.parilti(Vector2(g.randf_range(-60, 60), g.randf_range(-6, 6)), g.randf_range(20, 42), Color(1, 1, 1, 0.55))
	_bulut = b.ag()


## Yaratığın baktığı yön: son hareketinden (yalnız görüntü).
func _bak(y: Dictionary) -> float:
	var x: float = (y["p"] as Vector2).x
	var fark := x - float(y.get("gx", x))
	if absf(fark) > 0.004:
		y["bak"] = signf(fark)
	y["gx"] = x
	return y.get("bak", 1.0)


## Toplamalı katman: alev, fener, göz ve kıvılcım parıltıları; ışık konisinde uçuşan toz.
func _isima_ciz() -> void:
	if dunya == null:
		return
	var c := Kayit.new(_isima)
	if _goruntu.position.y < 7.0 * H:
		var m := dunya.ocak_merkez() * H
		var oran := clampf(dunya.ocak_can / dunya.ocak_max, 0.0, 1.0)
		var parla := 0.85 + 0.1 * sin(zaman * 9.0) * sin(zaman * 5.3) + 0.05 * sin(zaman * 23.0)
		var yanik: bool = dunya.ocak_can > 0.0
		parla *= 1.0 if yanik else 0.2
		c.parilti(m + Vector2(0, 6), 120.0 * (0.6 + 0.4 * oran), Color(1.0, 0.5, 0.16, 0.34 * parla))
		c.parilti(m + Vector2(0, 8), 30.0, Color(1.0, 0.7, 0.3, 0.6 * parla))
		for k in 7 if yanik else 0:             # bacadan çıkan korlar
			var t := fmod(zaman * (0.35 + 0.06 * k) + k * 0.37, 1.0)
			c.draw_rect(Rect2(m + Vector2(10 + sin(t * 5.0 + k * 2.1) * (4.0 + t * 12.0), -34 - t * (46.0 + k * 7.0)), Vector2(2, 2)), Color(1.0, 0.6, 0.2, (1.0 - t) * 0.9 * oran))
	for h: Vector2i in dunya.yapilar:
		if not dunya.harita.gordu(h.x, h.y) and h.y > 3:
			continue
		var y: Dictionary = dunya.yapilar[h]
		var q := Dunya.merkez(h) * H
		match y["tur"]:
			"fener":
				var f := 0.88 + 0.12 * sin(zaman * 7.0 + h.x) * sin(zaman * 3.1 + h.y)
				c.parilti(q + Vector2(0, -5), 62.0, Color(1.0, 0.68, 0.3, 0.30 * f))
				c.parilti(q + Vector2(0, -5), 13.0, Color(1.0, 0.85, 0.5, 0.8 * f))
			"kule":
				if float(y["t"]) <= 0.0:
					c.parilti(q + Vector2(0, -12), 24.0 + 3.0 * sin(zaman * 12.0), Color(0.35, 0.8, 1.0, 0.55))
			"barut":
				if y.has("fitil"):
					c.parilti(q + Vector2(6, -14), 34.0, Color(1.0, 0.6, 0.2, 0.9))
	for q: Vector2 in _kristaller:
		if _goruntu.has_point(q):
			c.parilti(q, 26.0, Color(0.6, 0.25, 0.9, 0.24 + 0.08 * sin(zaman * 2.0 + q.x)))
	for y: Dictionary in dunya.yaratiklar:
		var p: Vector2 = y["p"]
		if dunya.harita.gordu(int(p.x), int(p.y)):
			var asit: bool = y["tur"] == "kabarcik"
			c.parilti(p * H + Vector2(float(y.get("bak", 1.0)) * 5.0, -3), 26.0 if y["tur"] == "dev" else 17.0, Color(Renk.ASIT if asit else Renk.GOZ, 0.42))
	for i in dunya.oyuncular.size():
		var o: Dictionary = dunya.oyuncular[i]
		if o["baygin_t"] > 0.0:
			continue
		var px := (o["p"] as Vector2) * H
		var f: Vector2 = _bakis[mini(i, 1)]
		var s := Vector2(-f.y, f.x)
		var bas := px + Vector2((-1.0 if f.x < -0.1 else 1.0) * 5.5, -13)
		c.draw_primitive(PackedVector2Array([bas, bas + f * 120.0 + s * 46.0, bas + f * 128.0, bas, bas + f * 128.0, bas + f * 120.0 - s * 46.0]),
			PackedColorArray([Color(1, 0.78, 0.45, 0.14), Color(1, 0.7, 0.35, 0.0), Color(1, 0.7, 0.35, 0.0), Color(1, 0.78, 0.45, 0.14), Color(1, 0.7, 0.35, 0.0), Color(1, 0.7, 0.35, 0.0)]), PackedVector2Array())
		c.parilti(bas, 9.0, Color(1.0, 0.85, 0.55, 0.6))
		for k in 9:
			var t := fmod(zaman * 0.11 + k * 0.617, 1.0)
			var u := 18.0 + fmod(k * 37.0 + zaman * 3.0, 84.0)
			var q := bas + f * u + s * (sin(zaman * 0.7 + k * 2.3) * u * 0.3) + Vector2(0, t * 10.0 - 5.0)
			c.draw_rect(Rect2(q, Vector2(1.4, 1.4)), Color(1, 0.85, 0.6, 0.55 * sin(t * PI)))
	for ci: Dictionary in _cizgiler:
		c.parilti(ci["b"], 30.0, Color(0.4, 0.85, 1.0, 0.9))
	for p: Dictionary in _parca:
		if not p["yer"]:
			var a := clampf(float(p["omur"]) / float(p["ilk"]), 0.0, 1.0)
			c.parilti(p["p"], float(p["boy"]) * 2.2, Color(p["renk"], a))
	c.bas(_isima)


func _yuvalar_ciz(c) -> void:
	if dunya.gece:
		return
	for m: Vector2i in dunya.harita.yuvalar:
		if not dunya.harita.gordu(m.x, m.y):
			continue
		var p := Dunya.merkez(m) * H
		# Gündüz uyuyan yaratıkların göz kırpışı.
		for k in 3:
			if fmod(zaman * 0.7 + k * 1.7 + m.x, 4.0) > 0.25:
				var q := p + Vector2(-26 + k * 24, 6 + (k % 2) * 10)
				c.draw_rect(Rect2(q, Vector2(3, 2)), Color(Renk.GOZ, 0.55))
				c.draw_rect(Rect2(q + Vector2(6, 0), Vector2(3, 2)), Color(Renk.GOZ, 0.55))


## Bir yuvadan alanı izleyerek ocağa giden hücre listesi.
func yol_izle(alan: PackedFloat32Array, bas: Vector2i) -> Array:
	var yol: Array = [bas]
	var c := bas
	for adim in 400:
		var en := alan[Harita._i(c.x, c.y)]
		if en <= 0.0:
			break
		var sonraki := c
		for k: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := c + k
			if Harita.icinde(n.x, n.y) and alan[Harita._i(n.x, n.y)] < en - 0.001:
				en = alan[Harita._i(n.x, n.y)]
				sonraki = n
		if sonraki == c:
			break
		c = sonraki
		yol.append(c)
	return yol


func _yollar(c) -> void:
	if _yol_surum != dunya.alan_surum:
		_yol_surum = dunya.alan_surum
		_yol_onbellek = []
		for m: Vector2i in dunya.harita.yuvalar:
			var acik: bool = dunya.acik_alan[Harita._i(m.x, m.y)] < Dunya.SONSUZ
			_yol_onbellek.append([yol_izle(dunya.acik_alan if acik else dunya.kemir_alan, m), acik])
	var nabiz := 0.6 + 0.4 * sin(zaman * 5.0)
	for yk: Array in _yol_onbellek:
		var yol: Array = yk[0]
		if yk[1]:
			_kesik_yol(c, yol, Color(Renk.YOL, Renk.YOL.a * nabiz), 4.0)
		elif cekim == null:
			_kesik_yol(c, yol, Color(Renk.KEMIR_YOL, 0.5), 2.5)
			for h: Vector2i in yol:
				if dunya.harita.kati(h.x, h.y) and dunya.harita.gordu(h.x, h.y):
					c.draw_rect(Rect2(Vector2(h) * H, Vector2(H, H)).grow(-6), Color(Renk.KEMIR_YOL, 0.35 * nabiz), false, 2.0)


func _kesik_yol(c, yol: Array, renk: Color, kal: float) -> void:
	if yol.size() < 2:
		return
	var kayma := fmod(zaman * 40.0, 16.0)
	for i in yol.size() - 1:
		var a := Dunya.merkez(yol[i]) * H
		var b := Dunya.merkez(yol[i + 1]) * H
		var f := (b - a).normalized()
		var t := kayma
		while t < H:
			c.draw_line(a + f * t, a + f * minf(t + 8.0, H), renk, kal)
			t += 16.0
	for i in range(3, yol.size() - 1, 6):
		var a := Dunya.merkez(yol[i]) * H
		var f := (Dunya.merkez(yol[i + 1]) * H - a).normalized()
		var s := Vector2(-f.y, f.x)
		c.draw_colored_polygon(PackedVector2Array([a + f * 9.0, a - f * 5.0 + s * 7.0, a - f * 5.0 - s * 7.0]), renk)


## parlak: false ise gövde (ışıkla kararır), true ise ateş ve ışıma.
func _ocak_ciz(c, parlak: bool) -> void:
	var m := dunya.ocak_merkez() * H
	var oran := clampf(dunya.ocak_can / dunya.ocak_max, 0.0, 1.0)
	if parlak:
		for k in 5 if dunya.ocak_can > 0.0 else 0:           # beş dilli alev; ocak düşünce söner
			var x := -8.0 + k * 4.0
			var ah := (16.0 - absf(x) * 0.8) * (0.4 + 0.6 * oran) * (0.75 + 0.35 * sin(zaman * (11.0 + k * 1.7) + k * 2.0))
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(x - 4, 16), m + Vector2(x + sin(zaman * 8.0 + k) * 1.5, 16 - ah), m + Vector2(x + 4, 16)]), Renk.ALEV[alev][0])
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(x - 2, 16), m + Vector2(x, 16 - ah * 0.55), m + Vector2(x + 2, 16)]), Renk.ALEV[alev][1])
		for k in 6:
			var t := fmod(zaman * 0.28 + k / 6.0, 1.0)
			c.parilti(m + Vector2(11 + sin(t * 5.0 + k) * 5.0 + t * t * 26.0, -34 - t * 74.0), 8.0 + t * 22.0, Color(0.42, 0.4, 0.42, 0.42 * (1.0 - t) * minf(1.0, t * 6.0)))
		return
	var tb := m + Vector2(0, H * 0.5)
	var tepe := m + Vector2(0, -H * 2.6)
	# Kuyu kulesi: çapraz destekli ahşap ayaklar, çark ve halat.
	for s: float in [-1.0, 1.0]:
		for q: Array in [[Renk.AHSAP_KOYU, 7.0, 0.0], [Renk.AHSAP, 4.0, -1.0], [Renk.AHSAP.lightened(0.22), 1.2, -2.2]]:
			c.draw_line(tb + Vector2(s * 31 + q[2], 0), tepe + Vector2(s * 7 + q[2], 0), q[0], q[1])
		c.draw_line(tb + Vector2(s * 26, -18), tb + Vector2(-s * 17, -52), Renk.AHSAP_KOYU, 3.0)
		c.draw_rect(Rect2(tb + Vector2(s * 31 - 6, -4), Vector2(12, 5)), Renk.OCAK_TAS.darkened(0.35))
	c.draw_line(m + Vector2(-20, -H * 1.1), m + Vector2(20, -H * 1.1), Renk.AHSAP_KOYU, 6.0)
	c.draw_line(m + Vector2(-20, -H * 1.1 - 1), m + Vector2(20, -H * 1.1 - 1), Renk.AHSAP, 3.0)
	c.draw_line(tepe + Vector2(-9, 0), tepe + Vector2(-9, 66), Color(0.12, 0.1, 0.09), 1.5)
	c.draw_colored_polygon(PackedVector2Array([tepe + Vector2(-22, -9), tepe + Vector2(0, -21), tepe + Vector2(22, -9)]), Renk.AHSAP_KOYU)
	c.draw_line(tepe + Vector2(-22, -9), tepe + Vector2(0, -21), Renk.AHSAP.lightened(0.15), 2.0)
	c.draw_arc(tepe, 10.0, 0.0, TAU, 24, Color(0.2, 0.18, 0.2), 4.0)
	c.draw_arc(tepe, 10.5, 0.0, TAU, 24, Renk.KAZIK.darkened(0.35), 1.5)
	c.draw_circle(tepe, 3.0, Renk.KAZIK)
	# Ocak: örme taş, kemerli ağız, baca.
	c.draw_rect(Rect2(m + Vector2(5, -34), Vector2(13, 22)), Color(0.15, 0.12, 0.12))
	for k in 4:
		c.draw_rect(Rect2(m + Vector2(6 + (k % 2) * 5, -33 + k * 5), Vector2(6, 4)), Renk.OCAK_TAS.darkened(0.12 * (k % 3)))
	c.draw_rect(Rect2(m + Vector2(3, -36), Vector2(17, 4)), Renk.OCAK_TAS.lightened(0.15))
	c.draw_rect(Rect2(m + Vector2(-23, -15), Vector2(46, 31)), Color(0.15, 0.12, 0.12))
	for j in 4:
		for i in range(-1, 5):
			var x0 := -22.0 + i * 11.0 + (j % 2) * 5.5
			var r := Rect2(m + Vector2(maxf(x0, -22.0), -14 + j * 7.5), Vector2.ZERO)
			r.size = Vector2(minf(x0 + 10.0, 22.0) - maxf(x0, -22.0), 6.5)
			if r.size.x < 1.5:
				continue
			var ton := fmod((i * 5 + j * 3 + 20) * 0.37, 1.0)
			c.draw_rect(r, Renk.OCAK_TAS.lightened(ton * 0.16).lerp(Color(0.5, 0.3, 0.22), ton * 0.35))
			c.draw_rect(Rect2(r.position, Vector2(r.size.x, 1.3)), Renk.OCAK_TAS.lightened(0.35))
	c.draw_circle(m + Vector2(0, 3), 12.5, Renk.OCAK_TAS.lightened(0.22))
	c.draw_rect(Rect2(m + Vector2(-12.5, 3), Vector2(25, 13)), Renk.OCAK_TAS.lightened(0.22))
	c.draw_circle(m + Vector2(0, 3), 10.0, Color(0.13, 0.04, 0.02))
	c.draw_rect(Rect2(m + Vector2(-10, 3), Vector2(20, 13)), Color(0.13, 0.04, 0.02))
	c.draw_rect(Rect2(m + Vector2(-26, -18), Vector2(52, 5)), Renk.OCAK_TAS.lightened(0.1))
	c.draw_rect(Rect2(m + Vector2(-26, -18), Vector2(52, 1.5)), Renk.OCAK_TAS.lightened(0.4))
	if oran < 0.7:
		c.draw_polyline(PackedVector2Array([m + Vector2(-18, -13), m + Vector2(-12, -4), m + Vector2(-15, 4), m + Vector2(-10, 12)]), Renk.MUREKKEP, 2.0)
	if oran < 0.4:
		c.draw_polyline(PackedVector2Array([m + Vector2(18, -13), m + Vector2(12, -5), m + Vector2(17, 3), m + Vector2(13, 14)]), Renk.MUREKKEP, 2.0)


func _yapilar_ciz(c, parlak: bool) -> void:
	var hedef := dunya.hedef_fici() if parlak else Vector2i(-1, -1)
	for h: Vector2i in dunya.yapilar:
		if not dunya.harita.gordu(h.x, h.y) and h.y > 3:
			continue
		var y: Dictionary = dunya.yapilar[h]
		var m := Dunya.merkez(h) * H
		var alt := m + Vector2(0, H * 0.5)
		match y["tur"]:
			"kazik":
				if parlak:
					continue
				var oran := clampf(float(y["omur"]) / Veri.KAZIK_OMUR, 0.3, 1.0)
				c.draw_rect(Rect2(alt + Vector2(-14, -4), Vector2(28, 4)), Renk.AHSAP_KOYU)
				for k in 4:
					var x := -11.0 + k * 7.3
					var boy := 15.0 * oran
					c.draw_colored_polygon(PackedVector2Array([alt + Vector2(x - 3, -4), alt + Vector2(x, -4 - boy), alt + Vector2(x + 3, -4)]), Renk.KAZIK)
					c.draw_line(alt + Vector2(x, -4 - boy), alt + Vector2(x - 1, -4 - boy * 0.4), Color(1, 1, 1, 0.6), 1.0)
			"fener":
				var parla := 0.85 + 0.15 * sin(zaman * 7.0 + h.x)
				if parlak:
					c.draw_rect(Rect2(m + Vector2(-4, -10), Vector2(8, 10)), Color(1.0, 0.7, 0.3) * Color(parla, parla, parla))
					c.draw_colored_polygon(PackedVector2Array([m + Vector2(-2.5, -1), m + Vector2(0, -9), m + Vector2(2.5, -1)]), Color(1, 0.95, 0.75))
					c.draw_line(m + Vector2(0, -10), m + Vector2(0, 0), Color(0.12, 0.08, 0.06, 0.7), 1.0)
				else:
					c.draw_line(alt, m + Vector2(0, 0), Renk.AHSAP_KOYU, 4.0)
					c.draw_line(alt + Vector2(-1, 0), m + Vector2(-1, 0), Renk.AHSAP, 1.6)
					c.draw_line(alt + Vector2(-6, 0), alt + Vector2(0, -8), Renk.AHSAP_KOYU, 2.5)
					c.draw_line(alt + Vector2(6, 0), alt + Vector2(0, -8), Renk.AHSAP_KOYU, 2.5)
					c.draw_rect(Rect2(m + Vector2(-6, -12), Vector2(12, 14)), Renk.KAZIK.darkened(0.6))
					c.draw_colored_polygon(PackedVector2Array([m + Vector2(-8, -12), m + Vector2(-3, -17), m + Vector2(3, -17), m + Vector2(8, -12)]), Renk.KAZIK.darkened(0.45))
					c.draw_line(m + Vector2(-8, -12), m + Vector2(8, -12), Renk.KAZIK.darkened(0.15), 1.2)
					c.draw_arc(m + Vector2(0, -18), 3.0, 0.0, TAU, 10, Renk.KAZIK.darkened(0.3), 1.2)
			"barut":
				if parlak:
					var yanik: bool = y.has("fitil")
					c.draw_circle(m + Vector2(6, -14), 5.0 if yanik else 2.0, Renk.ATES_UC if yanik else Renk.ATES)
					if h == hedef or yanik:
						# Patlatılmaya hazır: etki alanı yanıp söner.
						var a := 0.45 + 0.35 * sin(zaman * 14.0)
						c.draw_circle(m, Veri.BARUT_R * H, Color(Renk.ATES, 0.10))
						c.draw_arc(m, Veri.BARUT_R * H, 0.0, TAU, 40, Color(Renk.ATES_UC, a), 2.5)
				else:
					c.draw_colored_polygon(PackedVector2Array([alt + Vector2(-9, 0), alt + Vector2(-12, -11), alt + Vector2(-9, -22), alt + Vector2(9, -22), alt + Vector2(12, -11), alt + Vector2(9, 0)]), Color(0.46, 0.2, 0.13))
					c.draw_rect(Rect2(alt + Vector2(-7, -21), Vector2(4, 20)), Color(0.66, 0.32, 0.2))
					c.draw_line(alt + Vector2(1, -21), alt + Vector2(1, -1), Color(0.3, 0.12, 0.08), 1.2)
					c.draw_line(alt + Vector2(6, -21), alt + Vector2(6, -1), Color(0.3, 0.12, 0.08), 1.2)
					c.draw_rect(Rect2(alt + Vector2(-12, -18), Vector2(24, 3)), Renk.MUREKKEP)
					c.draw_rect(Rect2(alt + Vector2(-12, -7), Vector2(24, 3)), Renk.MUREKKEP)
					c.draw_line(alt + Vector2(0, -22), m + Vector2(6, -14), Renk.SOLUK, 2.0)
			"kapi":
				if parlak:
					continue
				# Yanında oyuncu varsa kanat açık durur.
				var acik := dunya.oyuncular.any(func(oy: Dictionary) -> bool: return (oy["p"] as Vector2).distance_to(Dunya.merkez(h)) < 1.0)
				var ust := m - Vector2(0, H * 0.5)
				c.draw_rect(Rect2(ust + Vector2(-H * 0.5, 0), Vector2(4, H)), Renk.AHSAP_KOYU)
				c.draw_rect(Rect2(ust + Vector2(H * 0.5 - 4, 0), Vector2(4, H)), Renk.AHSAP_KOYU)
				var gen := 6.0 if acik else H - 8.0
				var kr := Rect2(ust + Vector2(-H * 0.5 + 4, 1), Vector2(gen, H - 2))
				c.draw_rect(kr, Renk.AHSAP)
				if not acik:
					for k in 3:
						c.draw_line(kr.position + Vector2(gen * (k + 1) / 4.0, 0), kr.position + Vector2(gen * (k + 1) / 4.0, kr.size.y), Renk.AHSAP_KOYU, 1.5)
				c.draw_rect(Rect2(kr.position + Vector2(0, 6), Vector2(gen, 3)), Renk.KAZIK)
				c.draw_rect(Rect2(kr.position + Vector2(0, kr.size.y - 9), Vector2(gen, 3)), Renk.KAZIK)
			"yem":
				if parlak:
					continue
				var dolu := clampf(float(y["omur"]) / Veri.YEM_OMUR, 0.15, 1.0)
				c.draw_rect(Rect2(alt + Vector2(-13, -7), Vector2(26, 7)), Renk.AHSAP_KOYU)
				c.draw_circle(alt + Vector2(0, -7 - 5.0 * dolu), 9.0 * dolu, Color(0.72, 0.3, 0.28))
				c.draw_line(alt + Vector2(-9 * dolu, -9 - 9 * dolu), alt + Vector2(9 * dolu, -6 - 3 * dolu), Color(0.95, 0.9, 0.82), 3.0)
			"matkap":
				var yn := Vector2(y["yon"] as Vector2i)
				var dn := yn.orthogonal()
				var don := sin(zaman * 30.0) * 2.0
				if parlak:
					c.draw_circle(m - yn * 6.0, 2.5, Renk.ATES if fmod(zaman, 0.5) < 0.25 else Renk.ATES_UC)
				else:
					c.draw_colored_polygon(PackedVector2Array([m - yn * 13 + dn * 9, m + yn * 2 + dn * 9, m + yn * 2 - dn * 9, m - yn * 13 - dn * 9]), Renk.KULE)
					c.draw_colored_polygon(PackedVector2Array([m + yn * 2 + dn * 7, m + yn * 15, m + yn * 2 - dn * 7]), Renk.KAZIK)
					for k in 2:
						var kx := 4.0 + k * 5.0
						c.draw_line(m + yn * kx + dn * (5.0 - k * 2.0 + don * 0.5), m + yn * (kx + 2.0) - dn * (5.0 - k * 2.0 - don * 0.5), Renk.MUREKKEP, 1.5)
			"kule":
				var top := alt + Vector2(0, -28)
				var hazir := float(y["t"]) <= 0.0
				if parlak:
					c.draw_circle(top, 4.0, Renk.KIVILCIM if hazir else Renk.KIVILCIM.darkened(0.6))
					if hazir:
						c.draw_circle(top, 10.0 + 2.0 * sin(zaman * 12.0), Color(Renk.KIVILCIM, 0.2))
				else:
					var poli := PackedVector2Array([alt + Vector2(-11, 0), alt + Vector2(-5, -24), alt + Vector2(5, -24), alt + Vector2(11, 0)])
					c.draw_colored_polygon(poli, Renk.KULE.darkened(0.2))
					c.draw_colored_polygon(PackedVector2Array([alt + Vector2(-10, 0), alt + Vector2(-4.5, -24), alt + Vector2(-1, -24), alt + Vector2(-3, 0)]), Renk.KULE.lightened(0.25))
					for k in 3:
						c.draw_rect(Rect2(alt + Vector2(-9.5 + k * 1.6, -6 - k * 7), Vector2(19 - k * 3.2, 2.5)), Renk.DEMIR.darkened(0.1))
					poli.append(poli[0])
					c.draw_polyline(poli, Renk.MUREKKEP, 2.0)
					c.draw_circle(top, 6.0, Renk.MUREKKEP)


func _kazi_catlak(c) -> void:
	for o: Dictionary in dunya.oyuncular:
		var h: Vector2i = o["kazi_hucre"]
		if h.x < 0 or float(o["kazi_t"]) <= 0.0:
			continue
		var k := dunya.harita.al(h.x, h.y)
		var sure: float = Veri.KAZI_SURE.get(k, 1.0)
		_catlak(c, h, float(o["kazi_t"]) / sure, Color(0, 0, 0, 0.75))
	for y: Dictionary in dunya.yaratiklar:
		var h: Vector2i = y["kemir_hucre"]
		if h.x < 0 or float(y["kemir_t"]) <= 0.0 or (not dunya.harita.kati(h.x, h.y) and not dunya._kapi_mi(h)):
			continue
		var k := dunya.harita.al(h.x, h.y)
		var sure: float = Veri.KAPI_KEMIR if dunya._kapi_mi(h) else float(Veri.KEMIR_SURE.get(k, 3.0))
		_catlak(c, h, float(y["kemir_t"]) / sure, Color(Renk.KOTU, 0.8))


func _catlak(c, h: Vector2i, oran: float, renk: Color) -> void:
	var m := Vector2(h) * H + Vector2(H, H) * 0.5
	var kollar := [Vector2(-12, -10), Vector2(11, -12), Vector2(13, 9), Vector2(-10, 12), Vector2(0, -14), Vector2(-14, 2)]
	var n := int(ceil(clampf(oran, 0.0, 1.0) * kollar.size()))
	for i in n:
		var u: Vector2 = kollar[i]
		c.draw_line(m, m + u * 0.55, renk, 2.0)
		c.draw_line(m + u * 0.55, m + u + Vector2(u.y, -u.x) * 0.15, renk, 1.5)


## Yaratık çizimi (ikonda ve menüde de kullanılır). l: aydınlık (0 = yalnız gözler).
## parca: "hepsi", "govde" ya da "goz" (oyunda gövde ışık katmanının altında, gözler üstünde çizilir).
static func yaratik_ciz(n, px: Vector2, tur: String, olcek: float, l: float, flas: bool, t: float, yavas := false, parca := "hepsi", bak := 1.0) -> void:
	var r: float = float(Veri.YARATIK[tur]["r"]) * H * olcek
	var isik := clampf(l, 0.0, 1.0)
	var renk: Array = {"surungen": [Color(0.16, 0.24, 0.25), Color(0.36, 0.52, 0.5)], "kemirgen": [Color(0.27, 0.19, 0.2), Color(0.5, 0.37, 0.36)], "yarasa": [Color(0.17, 0.14, 0.24), Color(0.38, 0.32, 0.5)],
		"kabarcik": [Color(0.2, 0.25, 0.14), Color(0.42, 0.5, 0.26)], "dev": [Color(0.17, 0.17, 0.23), Color(0.4, 0.4, 0.5)]}[tur]
	var govde: Color = Renk.YARATIK.lerp(renk[0], isik)
	var acik: Color = Renk.YARATIK.lerp(renk[1], isik)
	var koyu := govde.darkened(0.4)
	if flas:
		govde = Color(0.95, 0.95, 0.95)
		acik = govde
		koyu = govde
	var gorunur := (l > 0.12 or flas) and parca != "goz"
	var goz := parca != "govde"
	var ad := t * 14.0 + px.x * 0.1
	var o := olcek
	n.draw_set_transform(px, 0.0, Vector2(bak, 1.0))
	match tur:
		"surungen":
			if gorunur:
				var kv := sin(ad * 0.6) * 3.0 * o
				n.draw_colored_polygon(PackedVector2Array([Vector2(-8 * o, -3 * o), Vector2(-17 * o, 1 * o + kv * 0.4), Vector2(-25 * o, 2 * o + kv), Vector2(-16 * o, 4 * o + kv * 0.3), Vector2(-7 * o, 5 * o)]), govde)
				for k in 4:
					var x := (-8.0 + k * 5.2) * o
					var ac := sin(ad + k * 2.1) * 3.5 * o
					n.draw_line(Vector2(x, 3 * o), Vector2(x + ac, 9.5 * o), koyu if k % 2 else govde, 2.6 * o)
				n.draw_set_transform(px, 0.0, Vector2(1.55 * bak, 0.72))
				n.draw_circle(Vector2.ZERO, r, govde)
				n.draw_circle(Vector2(-r * 0.05, -r * 0.35), r * 0.62, acik)
				n.draw_set_transform(px, 0.0, Vector2(bak, 1.0))
				n.draw_colored_polygon(PackedVector2Array([Vector2(8 * o, -6 * o), Vector2(17 * o, -5 * o), Vector2(23 * o, 0), Vector2(17 * o, 4 * o), Vector2(8 * o, 5 * o)]), govde)
				n.draw_line(Vector2(13 * o, 1.6 * o), Vector2(22 * o, 0.8 * o), koyu, 1.2 * o)
				for k in 5:
					var x := (-10.0 + k * 4.6) * o
					n.draw_colored_polygon(PackedVector2Array([Vector2(x - 2 * o, -5.6 * o), Vector2(x - 1 * o, -10 * o), Vector2(x + 2 * o, -5.8 * o)]), acik)
			if goz:
				n.draw_rect(Rect2(Vector2(13 * o, -4.5 * o), Vector2(4.5, 2.6) * o), Renk.GOZ)
		"kemirgen":
			if gorunur:
				n.draw_polyline(PackedVector2Array([Vector2(-8 * o, 4 * o), Vector2(-15 * o, 6 * o), Vector2(-20 * o, 2 * o + sin(ad * 0.5) * 3.0 * o)]), Color(0.6, 0.42, 0.42) if not flas else govde, 1.8 * o)
				for k in 2:
					n.draw_line(Vector2((-5 + k * 9) * o, 6 * o), Vector2((-5 + k * 9) * o + sin(ad + k * PI) * 3.0 * o, 11 * o), koyu, 3.2 * o)
				n.draw_circle(Vector2(-2 * o, 0), r * 1.05, govde)
				n.draw_circle(Vector2(-4 * o, -3 * o), r * 0.68, acik)
				n.draw_circle(Vector2(7 * o, -1 * o), r * 0.72, govde)
				n.draw_colored_polygon(PackedVector2Array([Vector2(9 * o, -6 * o), Vector2(17 * o, 0), Vector2(16 * o, 3 * o), Vector2(9 * o, 5 * o)]), govde)
				n.draw_circle(Vector2(16.5 * o, 0.6 * o), 1.9 * o, Color(0.8, 0.5, 0.5))
				n.draw_circle(Vector2(1 * o, -9 * o), 3.6 * o, koyu)
				n.draw_circle(Vector2(1.4 * o, -8.6 * o), 2.0 * o, Color(0.62, 0.4, 0.4))
				n.draw_rect(Rect2(Vector2(12.5, 3) * o, Vector2(2.0, 5.5 + sin(ad) * 1.2) * o), Color(0.96, 0.92, 0.78))
				n.draw_rect(Rect2(Vector2(14.8, 2.6) * o, Vector2(1.6, 4.5) * o), Color(0.82, 0.76, 0.6))
				for k in 3:
					n.draw_line(Vector2((8 + k * 2) * o, 7 * o), Vector2((10 + k * 2.4) * o, 11.5 * o), Color(0.85, 0.8, 0.7), 1.2 * o)
			if goz:
				n.draw_rect(Rect2(Vector2(7.5 * o, -4.5 * o), Vector2(4, 3.6) * o), Renk.GOZ)
		"yarasa":
			var y := sin(t * 6.0 + px.x * 0.05) * 3.0 * o
			var kanat := sin(t * 26.0 + px.y * 0.1) * 0.6
			if gorunur:
				for s: float in [-1.0, 1.0]:
					var k0 := Vector2(s * r * 0.4, y - r * 0.3)
					var uc := Vector2(s * r * 2.9, y - r * (0.4 + kanat * 1.5))
					var dirsek := Vector2(s * r * 1.5, y - r * (0.75 + kanat * 0.9))
					n.draw_colored_polygon(PackedVector2Array([k0, dirsek, uc, Vector2(s * r * 2.1, y + r * 0.35), Vector2(s * r * 1.6, y + r * 0.05), Vector2(s * r * 1.1, y + r * 0.5), Vector2(s * r * 0.4, y + r * 0.4)]), govde)
					n.draw_line(k0, dirsek, acik, 1.6 * o)
					n.draw_line(dirsek, uc, acik, 1.4 * o)
					n.draw_line(dirsek, Vector2(s * r * 2.1, y + r * 0.35), acik, 1.0 * o)
					n.draw_line(dirsek, Vector2(s * r * 1.1, y + r * 0.5), acik, 1.0 * o)
					n.draw_colored_polygon(PackedVector2Array([Vector2(s * r * 0.65, y - r * 0.5), Vector2(s * r * 0.5, y - r * 1.4), Vector2(s * r * 0.1, y - r * 0.6)]), govde)
				n.draw_circle(Vector2(0, y), r * 0.82, govde)
				n.draw_circle(Vector2(0, y + r * 0.15), r * 0.5, acik)
				n.draw_rect(Rect2(Vector2(-2.2 * o, y + r * 0.2), Vector2(1.3, 3) * o), Color(0.95, 0.92, 0.85))
				n.draw_rect(Rect2(Vector2(1.0 * o, y + r * 0.2), Vector2(1.3, 3) * o), Color(0.95, 0.92, 0.85))
			if goz:
				n.draw_rect(Rect2(Vector2(-r * 0.55, y - r * 0.3), Vector2(3, 3) * o), Renk.GOZ)
				n.draw_rect(Rect2(Vector2(r * 0.55 - 3.0 * o, y - r * 0.3), Vector2(3, 3) * o), Renk.GOZ)
		"kabarcik":
			var sis := 1.0 + 0.08 * sin(t * 5.0 + px.x * 0.05)
			if gorunur:
				for k in 4:
					var x := (-8.0 + k * 5.0) * o
					n.draw_line(Vector2(x, r * 0.7), Vector2(x + sin(ad + k * 1.8) * 2.5 * o, r * 1.3), koyu, 3.0 * o)
				n.draw_circle(Vector2.ZERO, r * 1.12 * sis, govde)
				n.draw_circle(Vector2(-r * 0.15, -r * 0.2), r * 0.85 * sis, acik)
				n.draw_circle(Vector2(r * 0.85, r * 0.15), r * 0.5, govde)
			if goz:
				for k in 4:
					var q := Vector2(-r * 0.6 + k * r * 0.4, -r * (0.45 + 0.28 * (k % 2))) * sis
					n.draw_circle(q, r * (0.32 - 0.04 * k), Renk.ASIT.darkened(0.25))
					n.draw_circle(q + Vector2(-1, -1) * o, r * (0.17 - 0.02 * k), Color(0.95, 1.0, 0.65))
				n.draw_rect(Rect2(Vector2(r * 0.85, -r * 0.05), Vector2(3.4, 3) * o), Renk.GOZ)
		"dev":
			if gorunur:
				for k in 2:
					n.draw_line(Vector2((-5 + k * 11) * o, r * 0.9), Vector2((-5 + k * 11) * o + sin(ad * 0.4 + k * PI) * 3.0 * o, r * 1.55), koyu, 6.0 * o)
				n.draw_circle(Vector2(-r * 0.1, r * 0.2), r * 1.12, govde)
				n.draw_circle(Vector2(-r * 0.3, -r * 0.1), r * 0.78, acik)
				n.draw_circle(Vector2(r * 0.35, -r * 0.6), r * 0.62, govde)
				n.draw_polyline(PackedVector2Array([Vector2(r * 0.3, 0), Vector2(r * 1.25, r * 0.35 + sin(ad * 0.4) * 2.0 * o), Vector2(r * 1.15, r * 1.25)]), govde, 6.0 * o)
				for k in 3:
					n.draw_line(Vector2(r * 1.15 + (k - 1) * 3.0 * o, r * 1.2), Vector2(r * 1.25 + (k - 1) * 4.0 * o, r * 1.6), Color(0.85, 0.8, 0.7), 1.8 * o)
				for s: float in [-1.0, 1.0]:
					n.draw_colored_polygon(PackedVector2Array([Vector2(r * 0.35 + s * r * 0.3, -r * 1.0), Vector2(r * 0.35 + s * r * 0.85, -r * 1.75), Vector2(r * 0.35 + s * r * 0.6, -r * 0.85)]), Color(0.78, 0.72, 0.6))
				for k in 4:
					n.draw_colored_polygon(PackedVector2Array([Vector2(-r * (0.2 + k * 0.28), -r * (0.9 - k * 0.22)), Vector2(-r * (0.55 + k * 0.28), -r * (1.25 - k * 0.27)), Vector2(-r * (0.45 + k * 0.25), -r * (0.65 - k * 0.22))]), acik)
				n.draw_line(Vector2(r * 0.2, -r * 0.3), Vector2(r * 0.85, -r * 0.35), koyu, 2.0 * o)
				for k in 3:
					n.draw_rect(Rect2(Vector2(r * (0.28 + k * 0.2), -r * 0.33), Vector2(1.8, 3) * o), Color(0.95, 0.92, 0.85))
			if goz:
				for s: float in [0.0, 1.0]:
					n.draw_circle(Vector2(r * (0.22 + s * 0.42), -r * 0.65), 2.8 * o, Renk.GOZ)
	n.draw_set_transform(Vector2.ZERO)
	if yavas and gorunur:
		n.draw_arc(px, r + 4.0, 0.0, TAU, 16, Color(Renk.FENER, 0.5), 1.5)


func _oyuncu(c, i: int) -> void:
	var o: Dictionary = dunya.oyuncular[i]
	var px := (o["p"] as Vector2) * H
	var baygin: bool = o["baygin_t"] > 0.0
	var kazma := 0.0
	if o["kaziyor"]:
		kazma = sin(zaman * 22.0) * 0.9
	elif float(o["vurus_t"]) > Veri.VURUS_ARA - 0.18:
		kazma = -1.3 + (Veri.VURUS_ARA - float(o["vurus_t"])) * 12.0
	var yara := float(o["hasar_t"]) > Veri.OYUNCU_HASAR_ARA - 0.2
	oyuncu_ciz(c, px, i, 1.0, o["yon"], kazma, baygin, yara, zaman)
	if not baygin and int(o["can"]) < Veri.CAN:
		for k in Veri.CAN:
			c.draw_rect(Rect2(px + Vector2(-12 + k * 5, 16), Vector2(4, 3)), Renk.KOTU if k < int(o["can"]) else Color(Renk.MUREKKEP, 0.7))


## Madenci çizimi. kazma: kazmanın açısı (radyan, 0 = önde yatay).
static func oyuncu_ciz(n, px: Vector2, i: int, olcek: float, yon: Vector2, kazma: float, baygin: bool, yara: bool, t: float) -> void:
	var s := olcek
	var baret_r: Color = Renk.BARET[baret] if i == 0 and baret != "" else Renk.OYUNCU[i]
	var tulum := Renk.TULUM if not yara else Renk.KOTU
	if baygin:
		n.draw_rect(Rect2(px + Vector2(-12, 4) * s, Vector2(22, 8) * s), tulum.darkened(0.3))
		n.draw_circle(px + Vector2(13, 7) * s, 5.0 * s, Renk.TEN.darkened(0.3))
		n.draw_circle(px + Vector2(16, 4) * s, 5.0 * s, baret_r.darkened(0.3))
		return
	var bak := -1.0 if yon.x < -0.1 else 1.0
	var acik := tulum.lightened(0.22)
	var koyu := tulum.darkened(0.35)
	var adim := sin(px.x * 0.28) * 4.0
	n.draw_set_transform(px, 0.0, Vector2(bak * s, s))
	# Sırt çantası, bacaklar, çizmeler.
	n.draw_rect(Rect2(-11, -5, 6, 10), Color(0.42, 0.29, 0.18))
	n.draw_rect(Rect2(-11, -5, 6, 3), Color(0.56, 0.4, 0.25))
	for k: float in [-1.0, 1.0]:
		var x := -3.0 if k < 0.0 else 3.0
		n.draw_line(Vector2(x, 5), Vector2(x + adim * k, 12), koyu, 4.6)
		n.draw_rect(Rect2(x + adim * k - 2.6, 11, 6.4, 3.4), Color(0.2, 0.13, 0.1))
	# Gövde: tulum, askı, kemer, toka.
	n.draw_rect(Rect2(-7, -6, 14, 14), Color(0.62, 0.3, 0.2) if i == 0 else Color(0.55, 0.52, 0.46))
	n.draw_rect(Rect2(-7, -1, 14, 9), tulum)
	n.draw_rect(Rect2(3, -1, 4, 9), acik)
	n.draw_line(Vector2(-4, -6), Vector2(-4, 0), tulum, 2.4)
	n.draw_line(Vector2(3.5, -6), Vector2(3.5, 0), tulum, 2.4)
	n.draw_rect(Rect2(-7, 4.5, 14, 2.4), Color(0.25, 0.17, 0.12))
	n.draw_rect(Rect2(-0.5, 4.2, 3.2, 3), Color(0.95, 0.78, 0.35))
	# Baş, sakal, baret.
	n.draw_circle(Vector2(0.6, -10), 5.6, Renk.TEN)
	n.draw_circle(Vector2(5.8, -9.4), 1.6, Renk.TEN.darkened(0.12))
	if i == 0:
		n.draw_colored_polygon(PackedVector2Array([Vector2(-3, -9), Vector2(5.6, -7.6), Vector2(4.5, -4), Vector2(0, -3.4)]), Color(0.42, 0.26, 0.15))
	n.draw_rect(Rect2(2.6, -11.2, 1.8, 2.2), Renk.MUREKKEP)
	n.draw_colored_polygon(PackedVector2Array([Vector2(-7, -12), Vector2(-6.2, -16), Vector2(-2.5, -18.6), Vector2(2.5, -18.6), Vector2(6.2, -16), Vector2(7, -12)]), baret_r)
	n.draw_line(Vector2(-3.6, -17), Vector2(1.6, -17.6), baret_r.lightened(0.45), 1.6)
	if i == 0 and baret == "baret_kristal":
		for k: Array in [[-4.5, -17.0, -7.5, -23.0], [-0.5, -18.4, -1.0, -27.0], [3.0, -18.0, 5.0, -23.5]]:
			n.draw_colored_polygon(PackedVector2Array([Vector2(k[0] - 1.9, k[1] + 1.0), Vector2(k[2], k[3]), Vector2(k[0] + 1.9, k[1] + 1.0)]), Renk.KRISTAL)
			n.draw_line(Vector2(k[0], k[1]), Vector2(k[2], k[3] + 1.5), Color(1.0, 0.88, 1.0), 0.9)
	n.draw_rect(Rect2(-7.6, -13, 17, 2.2), baret_r.darkened(0.28))
	n.draw_rect(Rect2(3.6, -16.6, 4.2, 4.2), Color(0.3, 0.28, 0.3))
	n.draw_circle(Vector2(7, -14.4), 2.2, Renk.ATES_UC)
	n.draw_set_transform(Vector2.ZERO)
	# Kazma: bakış yönünde, açısı salınır.
	var omuz := px + Vector2(bak * 2, -2) * s
	var a := yon.angle() - kazma * bak
	var u := Vector2.from_angle(a)
	var dik := Vector2.from_angle(a + PI * 0.5)
	var uc := omuz + u * 17.0 * s
	n.draw_line(omuz - u * 2.0 * s, uc, Renk.AHSAP_KOYU, 3.6 * s)
	n.draw_line(omuz - u * 2.0 * s, uc, Renk.AHSAP.lightened(0.15), 1.8 * s)
	n.draw_colored_polygon(PackedVector2Array([uc - dik * 10.0 * s - u * 4.0 * s, uc - dik * 4.0 * s + u * 1.8 * s, uc + dik * 4.0 * s + u * 1.8 * s, uc + dik * 10.0 * s - u * 4.0 * s, uc + dik * 3.0 * s - u * 2.0 * s, uc - dik * 3.0 * s - u * 2.0 * s]), Renk.KAZIK)
	n.draw_line(uc - dik * 9.0 * s - u * 3.2 * s, uc - dik * 3.6 * s + u * 1.6 * s, Color(0.95, 0.96, 1.0), 1.0 * s)
	n.draw_line(px + Vector2(-bak * 1, -3) * s, omuz + u * 7.0 * s, Color(0.62, 0.3, 0.2).lightened(0.08) if i == 0 else Color(0.62, 0.59, 0.52), 4.0 * s)
	n.draw_circle(omuz + u * 7.5 * s, 2.5 * s, Color(0.35, 0.24, 0.16))
