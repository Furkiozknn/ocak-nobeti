extends Node2D
## Dünya çizimi: yandan kesit. Görülmemiş yer simsiyah; görülen yer ışık kaynaklarına göre aydınlanır.
## Akşamüstü ve gece, yaratıkların ocağa gideceği yol turkuaz (açık tünel) ve kızıl (kemirilecek) çizilir.

const Kayit = preload("res://gorunum/kayit.gd")      # tek çizimde toplama
const H := Veri.HUCRE
const GOK := 7 # haritanın üstünde çizilen gökyüzü satırı

var _k: Kayit
var _parca_ag := {}              # parça no -> hazır ağ
var dunya: Dunya
var kamera: Camera2D
var sabit_zoom := 0.0
var ocak_kamera := false # görsel çekimi: kamera ocağa sabit
var yazilar_acik := true
var yazi_olcek := 1.0 # küçük pencerede dünya yazıları büyür
var zaman := 0.0
var _parca: Array = [] # {p, v, omur, ilk, renk, boy, yer}
var _yazilar: Array = [] # {p, metin, renk, omur}
var _cizgiler: Array = [] # {a, b, omur, renk}
var _halkalar: Array = [] # {p, omur, ilk, renk, r}
var _sarsinti := 0.0
var _font: Font
var _isiklar: Array = [] # [merkez (hücre), yarıçap, güç]
# Katmanlar: gökyüzü (bu düğüm) < karo parçaları (önbellekli) < nesneler < ışık (çarpma) < parlayanlar
const PARCA_SATIR := 4
var _parcalar: Array = []
var _nesne: Node2D
var _isik_dugum: Node2D
var _parlak: Node2D
var _eski_karo := PackedByteArray()
var _eski_gor := PackedByteArray()
var _kontrol_t := 0.0
var _isik_l := PackedFloat32Array()
var _isik_veri := PackedByteArray()
var _isik_img: Image
var _isik_tex: ImageTexture
var _yol_surum := -1
var _yol_onbellek: Array = [] # [hücre listesi, açık mı]


func _ready() -> void:
	_font = ThemeDB.fallback_font
	kamera = Camera2D.new()
	add_child(kamera)
	kamera.make_current()
	for k in int(ceil(float(Veri.BOY) / PARCA_SATIR)):
		var n := Node2D.new()
		add_child(n)
		n.draw.connect(_parca_ciz.bind(n, k))
		_parcalar.append(n)
	_nesne = Node2D.new()
	add_child(_nesne)
	_nesne.draw.connect(_nesne_ciz)
	_isik_dugum = Node2D.new()
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	_isik_dugum.material = mat
	_isik_dugum.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_isik_dugum)
	_isik_dugum.draw.connect(_isik_ciz)
	_parlak = Node2D.new()
	add_child(_parlak)
	_parlak.draw.connect(_parlak_ciz)
	var n2 := Veri.EN * Veri.BOY
	_isik_l.resize(n2)
	_isik_veri.resize(n2 * 3)
	_isik_img = Image.create_from_data(Veri.EN, Veri.BOY, false, Image.FORMAT_RGB8, _isik_veri)
	_isik_tex = ImageTexture.create_from_image(_isik_img)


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
		_parca_kontrol()
	_isik_guncelle()
	queue_redraw()
	_nesne.queue_redraw()
	_isik_dugum.queue_redraw()
	_parlak.queue_redraw()


## Karo ya da görülen hücre değişen satırları bul; o satırın ve bir üst/alt satırın parçasını yeniden çizdir.
func _parca_kontrol() -> void:
	var h := dunya.harita
	var kirli: Dictionary = {}
	if _eski_karo.size() != h.karo.size():
		for k in _parcalar.size():
			kirli[k] = true
	else:
		var en := Veri.EN
		for k in _parcalar.size():
			var a := k * PARCA_SATIR * en
			var b := mini(a + PARCA_SATIR * en, h.karo.size())
			if h.karo.slice(a, b) == _eski_karo.slice(a, b) and h.gorulen.slice(a, b) == _eski_gor.slice(a, b):
				continue
			for y in range(k * PARCA_SATIR, mini(Veri.BOY, (k + 1) * PARCA_SATIR)):
				var ra := y * en
				if h.karo.slice(ra, ra + en) != _eski_karo.slice(ra, ra + en) or h.gorulen.slice(ra, ra + en) != _eski_gor.slice(ra, ra + en):
					kirli[(y - 1) / PARCA_SATIR] = true
					kirli[y / PARCA_SATIR] = true
					kirli[(y + 1) / PARCA_SATIR] = true
	for k: int in kirli:
		if k >= 0 and k < _parcalar.size():
			(_parcalar[k] as Node2D).queue_redraw()
	if not kirli.is_empty():
		_eski_karo = h.karo.duplicate()
		_eski_gor = h.gorulen.duplicate()


func _isik_guncelle() -> void:
	var gun := gun_isigi()
	_isiklari_kur()
	var h := dunya.harita
	var en := Veri.EN
	var n := en * Veri.BOY
	var hafiza := 0.22
	var yuzey_alti := 3 * en
	var ekran := get_viewport_rect().size
	var yari := ekran / kamera.zoom.x * 0.5
	var ya := clampi(int((kamera.position.y - yari.y) / H) - 2, 0, Veri.BOY)
	var yb := clampi(int((kamera.position.y + yari.y) / H) + 3, 0, Veri.BOY)
	for i in range(ya * en, yb * en):
		if i < yuzey_alti:
			_isik_l[i] = 1.0
			continue
		if h.gorulen[i] == 0 and i >= (Veri.YUZEY + 1) * en:
			_isik_l[i] = 0.0
			continue
		var y := i / en
		var v := maxf(hafiza, maxf(0.0, 1.0 - (y - 2.6) * 0.45) * gun * 0.8)
		if h.karo[i] == Veri.KRISTAL:
			v = maxf(v, 0.6)
		_isik_l[i] = v
	for isik: Array in _isiklar:
		var m: Vector2 = isik[0]
		var r: float = isik[1]
		var g: float = isik[2]
		for y in range(maxi(maxi(3, ya), int(m.y - r)), mini(yb, int(m.y + r) + 1)):
			for x in range(maxi(0, int(m.x - r)), mini(en, int(m.x + r) + 1)):
				var i := y * en + x
				if h.gorulen[i] == 0 and y > Veri.YUZEY:
					continue
				var d := Vector2(x + 0.5, y + 0.5).distance_to(m)
				if d < r:
					var v := minf(1.0, (1.0 - d / r) * g * 1.6)
					if v > _isik_l[i]:
						_isik_l[i] = v
	for i in range(ya * en, yb * en):
		var v := _isik_l[i]
		var j := i * 3
		if i < yuzey_alti:
			_isik_veri[j] = 255
			_isik_veri[j + 1] = 255
			_isik_veri[j + 2] = 255
		else:
			_isik_veri[j] = int(v * 255.0)
			_isik_veri[j + 1] = int(v * 230.0)
			_isik_veri[j + 2] = int(v * 200.0)
	_isik_img.set_data(en, Veri.BOY, false, Image.FORMAT_RGB8, _isik_veri)
	_isik_tex.update(_isik_img)


func _isik_ciz() -> void:
	if dunya == null:
		return
	_isik_dugum.draw_texture_rect(_isik_tex, Rect2(0, 0, Veri.EN * H, Veri.BOY * H), false)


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
		return clampf(1.0 - dunya.saat / 4.0, 0.0, 1.0) * 0.3 + clampf((dunya.saat - (Veri.GECE - 5.0)) / 5.0, 0.0, 1.0) * 0.5
	return clampf(dunya.kalan_sure() / 20.0, 0.0, 1.0) * 0.7 + 0.3 * clampf(dunya.saat / 3.0, 0.0, 1.0)


func _isiklari_kur() -> void:
	_isiklar = []
	for o: Dictionary in dunya.oyuncular:
		_isiklar.append([o["p"], 1.6 if o["baygin_t"] > 0.0 else 5.0, 0.5 if o["baygin_t"] > 0.0 else 1.0])
	for c: Vector2i in dunya.yapilar:
		var tur: String = dunya.yapilar[c]["tur"]
		if tur == "fener":
			_isiklar.append([Dunya.merkez(c), Veri.FENER_R + 1.8, 1.0])
		elif tur == "kule":
			_isiklar.append([Dunya.merkez(c), 2.2, 0.6])
		elif tur == "matkap":
			_isiklar.append([Dunya.merkez(c), 2.0, 0.6])
		elif tur in ["barut", "kapi", "yem"]:
			_isiklar.append([Dunya.merkez(c), 1.8, 0.7])
	var ates := clampf(dunya.ocak_can / dunya.ocak_max, 0.2, 1.0)
	_isiklar.append([dunya.ocak_merkez(), 3.5 + ates * 2.0, 1.0])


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
	var x0 := maxi(0, int(floor((merkez.x - yari.x) / H)))
	var x1 := mini(Veri.EN - 1, int(floor((merkez.x + yari.x) / H)))
	var y0 := int(floor((merkez.y - yari.y) / H))
	_gok(x0, x1, y0, gun_isigi())
	_k.bas(self)


## Karo parçası: tam aydınlıkta çizilir, ışığı üstteki çarpma katmanı verir. Yalnız değişince yeniden çizilir.
func _parca_ciz(dugum: Node2D, k: int) -> void:
	if dunya == null:
		return
	var c := Kayit.new()
	var h := dunya.harita
	for y in range(k * PARCA_SATIR, mini(Veri.BOY, (k + 1) * PARCA_SATIR)):
		for x in Veri.EN:
			if not (h.gordu(x, y) or y <= 3):
				continue
			var kr := h.al(x, y)
			if y <= 2:
				continue # gökyüzü ve yüzey yolu (kenar kayası burada çizilmez)
			var r := Rect2(x * H, y * H, H, H)
			var ton: int = ((x * 73856093) ^ (y * 19349663)) & 0xffff
			if kr == Veri.BOS:
				c.draw_rect(r, Renk.TUNEL)
				if ton % 3 == 0:
					c.draw_rect(Rect2(r.position + Vector2(ton % 20 + 4, (ton >> 4) % 20 + 4), Vector2(6, 3)), Renk.TUNEL_DESEN)
				continue
			_karo(c, r, kr, ton)
			# Açık komşulara bakan kenar: üst açık kenar aydınlık, alt ve yanlar koyu.
			if not h.kati(x, y - 1) and y > 2:
				c.draw_rect(Rect2(r.position, Vector2(H, 3)), Color(1, 0.85, 0.6, 0.35))
			if not h.kati(x, y + 1):
				c.draw_rect(Rect2(r.position + Vector2(0, H - 3), Vector2(H, 3)), Color(0, 0, 0, 0.45))
			if not h.kati(x - 1, y):
				c.draw_rect(Rect2(r.position, Vector2(2, H)), Color(0, 0, 0, 0.3))
			if not h.kati(x + 1, y):
				c.draw_rect(Rect2(r.position + Vector2(H - 2, 0), Vector2(2, H)), Color(0, 0, 0, 0.3))
			if y == 3 and not h.kati(x, 2):
				c.draw_rect(Rect2(r.position + Vector2(0, -2), Vector2(H, 6)), Renk.CIMEN)
	_parca_ag[k] = c.ag()
	dugum.draw_mesh(_parca_ag[k], null)


func _karo(c, r: Rect2, k: int, ton: int) -> void:
	var p := r.position
	match k:
		Veri.TOPRAK:
			c.draw_rect(r, Renk.TOPRAK)
			c.draw_rect(Rect2(p + Vector2(ton % 22 + 3, (ton >> 5) % 22 + 3), Vector2(5, 4)), Renk.TOPRAK_DESEN)
			c.draw_rect(Rect2(p + Vector2((ton >> 3) % 22 + 3, (ton >> 7) % 24 + 3), Vector2(3, 3)), Renk.TOPRAK_DESEN)
		Veri.TAS, Veri.KOMUR, Veri.DEMIR, Veri.KRISTAL:
			c.draw_rect(r, Renk.TAS)
			var a := p + Vector2(4 + ton % 10, 4 + (ton >> 4) % 8)
			c.draw_line(a, a + Vector2(8, 6), Renk.TAS_DESEN, 2.0)
			c.draw_line(a + Vector2(8, 6), a + Vector2(14, 4), Renk.TAS_DESEN, 2.0)
			if k == Veri.KOMUR:
				for n in 3:
					var q := p + Vector2(5 + (ton >> (n * 3)) % 18, 5 + (ton >> (n * 2 + 5)) % 18)
					c.draw_colored_polygon(PackedVector2Array([q, q + Vector2(7, -2), q + Vector2(9, 5), q + Vector2(2, 7)]), Renk.KOMUR)
					c.draw_line(q + Vector2(2, 1), q + Vector2(6, 0), Renk.KOMUR_PARLAK, 1.5)
			elif k == Veri.DEMIR:
				for n in 3:
					var q := p + Vector2(5 + (ton >> (n * 3)) % 19, 5 + (ton >> (n * 2 + 5)) % 19)
					c.draw_rect(Rect2(q, Vector2(6, 5)), Renk.DEMIR)
					c.draw_rect(Rect2(q + Vector2(1, 1), Vector2(2, 2)), Renk.DEMIR.lightened(0.4))
			elif k == Veri.KRISTAL:
				for n in 2:
					var q := p + Vector2(8 + (ton >> (n * 4)) % 14, 9 + (ton >> (n * 3 + 2)) % 12)
					c.draw_colored_polygon(PackedVector2Array([q + Vector2(0, -8), q + Vector2(4, 0), q + Vector2(0, 7), q + Vector2(-4, 0)]), Renk.KRISTAL)
					c.draw_line(q + Vector2(0, -6), q + Vector2(2, 0), Color(1, 1, 1, 0.7), 1.5)
		Veri.KAYA:
			c.draw_rect(r, Renk.KAYA)
			c.draw_rect(r.grow(-3), Renk.KAYA_KENAR, false, 2.0)
			c.draw_line(p + Vector2(6, 10 + ton % 8), p + Vector2(24, 8 + (ton >> 3) % 12), Renk.KAYA_KENAR, 2.0)
		Veri.DOLGU:
			c.draw_rect(r, Renk.DOLGU)
			var d := Renk.DOLGU_DERZ
			c.draw_line(p + Vector2(0, 11), p + Vector2(H, 11), d, 2.0)
			c.draw_line(p + Vector2(0, 22), p + Vector2(H, 22), d, 2.0)
			c.draw_line(p + Vector2(12, 0), p + Vector2(12, 11), d, 2.0)
			c.draw_line(p + Vector2(22, 11), p + Vector2(22, 22), d, 2.0)
			c.draw_line(p + Vector2(8, 22), p + Vector2(8, H), d, 2.0)
		Veri.DUVAR:
			# Demir kuşaklı iri taş bloklar.
			c.draw_rect(r, Renk.DUVAR)
			var d := Renk.DUVAR_DERZ
			c.draw_line(p + Vector2(0, 16), p + Vector2(H, 16), d, 3.0)
			c.draw_line(p + Vector2(16, 0), p + Vector2(16, 16), d, 3.0)
			c.draw_line(p + Vector2(8, 16), p + Vector2(8, H), d, 3.0)
			c.draw_line(p + Vector2(24, 16), p + Vector2(24, H), d, 3.0)
			c.draw_rect(Rect2(p + Vector2(0, 4), Vector2(H, 3)), Renk.DEMIR.darkened(0.2))
			c.draw_rect(Rect2(p + Vector2(0, 24), Vector2(H, 3)), Renk.DEMIR.darkened(0.2))
			for x: float in [4.0, 28.0]:
				c.draw_rect(Rect2(p + Vector2(x - 1, 4), Vector2(2, 3)), Renk.DEMIR.lightened(0.3))
				c.draw_rect(Rect2(p + Vector2(x - 1, 24), Vector2(2, 3)), Renk.DEMIR.lightened(0.3))


## Işıktan etkilenen nesneler: yapılar, ocak gövdesi, çatlaklar, yaratık gövdeleri, oyuncular.
func _nesne_ciz() -> void:
	if dunya == null:
		return
	var c := Kayit.new(_nesne)
	_ocak_ciz(c, false)
	_yapilar_ciz(c, false)
	_kazi_catlak(c)
	for y: Dictionary in dunya.yaratiklar:
		var p: Vector2 = y["p"]
		var hc := Dunya.hucre(p)
		if dunya.harita.gordu(hc.x, hc.y):
			yaratik_ciz(c, p * H, y["tur"], 1.0, 1.0, float(y["vurulma_t"]) > 0.0, zaman, bool(y["yavas"]), "govde")
	for i in dunya.oyuncular.size():
		_oyuncu(c, i)
	c.bas(_nesne)


## Karanlıkta da görünenler: gözler, ateş, fener ışıması, gece yolu, efektler ve yazılar.
func _parlak_ciz() -> void:
	if dunya == null:
		return
	var c := Kayit.new(_parlak)
	_yuvalar_ciz(c)
	if dunya.gece or dunya.kalan_sure() < 25.0:
		_yollar(c)
	_ocak_ciz(c, true)
	_yapilar_ciz(c, true)
	for y: Dictionary in dunya.yaratiklar:
		var p: Vector2 = y["p"]
		var hc := Dunya.hucre(p)
		if dunya.harita.gordu(hc.x, hc.y):
			yaratik_ciz(c, p * H, y["tur"], 1.0, 1.0, false, zaman, false, "goz")
	for o: Dictionary in dunya.oyuncular:
		if o["baygin_t"] <= 0.0:
			var px := (o["p"] as Vector2) * H
			var f: Vector2 = o["yon"]
			var s := Vector2(-f.y, f.x)
			var bas := px + Vector2(0, -9)
			c.draw_colored_polygon(PackedVector2Array([bas, bas + f * 90.0 + s * 40.0, bas + f * 90.0 - s * 40.0]), Color(Renk.ISIK, 0.06))
			var bak := -1.0 if f.x < -0.1 else 1.0
			c.draw_circle(px + Vector2(bak * 5.5, -14), 2.5, Renk.ATES_UC)
	for ci: Dictionary in _cizgiler:
		c.draw_line(ci["a"], ci["b"], Color(ci["renk"], 0.4), 7.0)
		c.draw_line(ci["a"], ci["b"], ci["renk"], 2.5)
	for ha: Dictionary in _halkalar:
		var t: float = 1.0 - float(ha["omur"]) / float(ha["ilk"])
		c.draw_arc(ha["p"], float(ha["r"]) * (0.3 + t), 0.0, TAU, 32, Color(ha["renk"], 1.0 - t), 3.0)
	for p: Dictionary in _parca:
		var a := clampf(float(p["omur"]) / float(p["ilk"]), 0.0, 1.0)
		var b: float = p["boy"]
		c.draw_rect(Rect2((p["p"] as Vector2) - Vector2(b, b) * 0.5, Vector2(b, b)), Color(p["renk"], a))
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
	elif dunya.saat > Veri.GECE - 6.0:
		aksam = clampf((dunya.saat - (Veri.GECE - 6.0)) / 6.0, 0.0, 1.0) * 0.7
	var g_ust := Renk.GECE_UST.lerp(Renk.GUN_UST, gun).lerp(Renk.AKSAM_UST, aksam * 0.6)
	var g_alt := Renk.GECE_ALT.lerp(Renk.GUN_ALT, gun).lerp(Renk.AKSAM_ALT, aksam * 0.8)
	_k.draw_polygon(PackedVector2Array([Vector2(sol, ust), Vector2(sag, ust), Vector2(sag, alt), Vector2(sol, alt)]),
		PackedColorArray([g_ust, g_ust, g_alt, g_alt]))
	if gun < 0.6:
		var a := 1.0 - gun / 0.6
		for k in 60:
			var sx := float((k * 7919) % (Veri.EN * 32)) / 32.0 * H
			var sy := -GOK * H + float((k * 104729) % 180)
			var kirp := 0.6 + 0.4 * sin(zaman * 2.0 + k)
			_k.draw_rect(Rect2(sx, sy, 2, 2), Color(1, 1, 1, a * kirp * 0.8))
		_k.draw_circle(Vector2(30.0 * H, -5.0 * H), 18.0, Color(0.92, 0.94, 1.0, a))
		_k.draw_circle(Vector2(30.0 * H + 7, -5.0 * H - 4), 15.0, Color(g_ust, a))
	else:
		var gy := lerpf(-1.5, -5.5, clampf(gun, 0.0, 1.0)) * H
		_k.draw_circle(Vector2(9.0 * H, gy), 26.0, Color(1.0, 0.85, 0.55, 0.9))
	var dag := PackedVector2Array()
	var renk := Renk.DAG.lerp(g_alt, 0.25 * gun)
	dag.append(Vector2(sol, alt))
	var x := sol
	while x <= sag + 8.0:
		var yy := 1.6 * H - (sin(x * 0.011) * 0.9 + sin(x * 0.027 + 1.3) * 0.5 + 1.2) * H
		dag.append(Vector2(x, yy))
		x += 16.0
	dag.append(Vector2(sag + 8.0, alt))
	_k.draw_colored_polygon(dag, renk)
	_k.draw_rect(Rect2(sol, 2.0 * H + H * 0.82, sag - sol, H * 0.18), Renk.YUZEY.darkened(1.0 - lerpf(0.45, 1.0, gun)))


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
		else:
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
	var parla := 0.85 + 0.15 * sin(zaman * 9.0) * sin(zaman * 5.3)
	var agiz := Rect2(m + Vector2(-10, -2), Vector2(20, 18))
	if parlak:
		for k in 4:
			c.draw_circle(m, (40.0 + k * 22.0) * (0.6 + 0.4 * oran), Color(Renk.ATES, 0.06 * parla))
		var ah := 14.0 * (0.4 + 0.6 * oran) * parla
		c.draw_colored_polygon(PackedVector2Array([agiz.position + Vector2(2, 18), agiz.position + Vector2(10, 18 - ah), agiz.position + Vector2(18, 18)]), Renk.ATES)
		c.draw_colored_polygon(PackedVector2Array([agiz.position + Vector2(6, 18), agiz.position + Vector2(10, 18 - ah * 0.6), agiz.position + Vector2(14, 18)]), Renk.ATES_UC)
		for k in 3:
			var t := fmod(zaman * 0.5 + k / 3.0, 1.0)
			c.draw_circle(m + Vector2(10 + sin(t * 6.0 + k) * 5.0, -30 - t * 40.0), 4.0 + t * 6.0, Color(0.5, 0.48, 0.5, 0.3 * (1.0 - t)))
		return
	var taban := m + Vector2(0, H * 0.5)
	for s in [-1.0, 1.0]:
		c.draw_line(taban + Vector2(s * 30, 0), m + Vector2(s * 6, -H * 2.6), Renk.AHSAP_KOYU, 6.0)
		c.draw_line(taban + Vector2(s * 30, 0), m + Vector2(s * 6, -H * 2.6), Renk.AHSAP, 3.0)
	c.draw_line(m + Vector2(-22, -H * 1.0), m + Vector2(22, -H * 1.0), Renk.AHSAP, 4.0)
	c.draw_circle(m + Vector2(0, -H * 2.6), 9.0, Renk.AHSAP_KOYU)
	c.draw_circle(m + Vector2(0, -H * 2.6), 5.0, Renk.AHSAP)
	var g := Rect2(m + Vector2(-20, -14), Vector2(40, 30))
	c.draw_rect(g, Renk.OCAK_TAS)
	c.draw_rect(g, Renk.MUREKKEP, false, 2.0)
	c.draw_line(g.position + Vector2(0, 10), g.position + Vector2(40, 10), Renk.MUREKKEP, 1.0)
	c.draw_line(g.position + Vector2(14, 0), g.position + Vector2(14, 10), Renk.MUREKKEP, 1.0)
	c.draw_line(g.position + Vector2(28, 10), g.position + Vector2(28, 30), Renk.MUREKKEP, 1.0)
	c.draw_rect(agiz, Color(0.1, 0.04, 0.02))
	c.draw_rect(Rect2(m + Vector2(6, -26), Vector2(9, 12)), Renk.OCAK_TAS.darkened(0.2))
	if oran < 0.7:
		c.draw_line(g.position + Vector2(4, 2), g.position + Vector2(12, 14), Renk.MUREKKEP, 2.0)
	if oran < 0.4:
		c.draw_line(g.position + Vector2(36, 4), g.position + Vector2(26, 20), Renk.MUREKKEP, 2.0)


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
					for k in 3:
						c.draw_circle(m, (30.0 + k * 22.0), Color(Renk.FENER, 0.05 * parla))
					c.draw_rect(Rect2(m + Vector2(-4, -10), Vector2(8, 10)), Renk.FENER * Color(parla, parla, parla))
				else:
					c.draw_line(alt, m + Vector2(0, -6), Renk.AHSAP_KOYU, 3.0)
					c.draw_rect(Rect2(m + Vector2(-6, -12), Vector2(12, 14)), Renk.MUREKKEP)
					c.draw_rect(Rect2(m + Vector2(-7, -14), Vector2(14, 3)), Renk.MUREKKEP)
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
					c.draw_rect(Rect2(alt + Vector2(-10, -22), Vector2(20, 22)), Renk.AHSAP)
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
					c.draw_colored_polygon(poli, Renk.KULE)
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
static func yaratik_ciz(n, px: Vector2, tur: String, olcek: float, l: float, flas: bool, t: float, yavas := false, parca := "hepsi") -> void:
	var r: float = float(Veri.YARATIK[tur]["r"]) * H * olcek
	var govde := Renk.YARATIK.lerp(Renk.YARATIK_KENAR, clampf(l, 0.0, 1.0) * 0.6)
	if flas:
		govde = Color(0.95, 0.95, 0.95)
	var gorunur := (l > 0.12 or flas) and parca != "goz"
	var goz := parca != "govde"
	var kipir := sin(t * 14.0 + px.x * 0.1) * 1.5 * olcek
	match tur:
		"surungen":
			if gorunur:
				n.draw_set_transform(px, 0.0, Vector2(1.6, 0.8))
				n.draw_circle(Vector2.ZERO, r, govde)
				n.draw_set_transform(Vector2.ZERO)
				for k in 3:
					var x := (-10.0 + k * 10.0) * olcek
					n.draw_line(px + Vector2(x, r * 0.5), px + Vector2(x + kipir, r * 0.95), govde, 2.0 * olcek)
			if goz:
				n.draw_rect(Rect2(px + Vector2(r * 0.7, -r * 0.35), Vector2(4, 3) * olcek), Renk.GOZ)
				n.draw_rect(Rect2(px + Vector2(r * 1.05, -r * 0.35), Vector2(4, 3) * olcek), Renk.GOZ)
		"kemirgen":
			if gorunur:
				n.draw_circle(px, r, govde)
				n.draw_circle(px + Vector2(-r * 0.6, -r * 0.8), r * 0.35, govde)
				n.draw_circle(px + Vector2(r * 0.6, -r * 0.8), r * 0.35, govde)
				n.draw_rect(Rect2(px + Vector2(-3, r * 0.35), Vector2(2.5, 5) * olcek), Color(0.95, 0.92, 0.85))
				n.draw_rect(Rect2(px + Vector2(1, r * 0.35), Vector2(2.5, 5) * olcek), Color(0.95, 0.92, 0.85))
			if goz:
				n.draw_rect(Rect2(px + Vector2(-r * 0.55, -r * 0.2), Vector2(4, 4) * olcek), Renk.GOZ)
				n.draw_rect(Rect2(px + Vector2(r * 0.25, -r * 0.2), Vector2(4, 4) * olcek), Renk.GOZ)
		"yarasa":
			# Kanat çırpar, havada hafifçe salınır.
			var c := px + Vector2(0, sin(t * 6.0 + px.x * 0.05) * 3.0 * olcek)
			var kanat := sin(t * 26.0 + px.y * 0.1) * 0.6
			if gorunur:
				for s: float in [-1.0, 1.0]:
					var uc := c + Vector2(s * r * 2.6, -r * (0.4 + kanat * 1.4))
					n.draw_colored_polygon(PackedVector2Array([c + Vector2(s * r * 0.4, -r * 0.3), uc,
						c + Vector2(s * r * 1.9, r * 0.5), c + Vector2(s * r * 1.1, r * 0.2), c + Vector2(s * r * 0.4, r * 0.4)]), govde)
				n.draw_circle(c, r * 0.8, govde)
				n.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.6, -r * 0.5), c + Vector2(-r * 0.4, -r * 1.2), c + Vector2(-r * 0.1, -r * 0.6)]), govde)
				n.draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.6, -r * 0.5), c + Vector2(r * 0.4, -r * 1.2), c + Vector2(r * 0.1, -r * 0.6)]), govde)
			if goz:
				n.draw_rect(Rect2(c + Vector2(-r * 0.5, -r * 0.25), Vector2(3, 3) * olcek), Renk.GOZ)
				n.draw_rect(Rect2(c + Vector2(r * 0.5 - 3.0 * olcek, -r * 0.25), Vector2(3, 3) * olcek), Renk.GOZ)
		"kabarcik":
			# Şişkin, içi asit dolu: karanlıkta da sırtı parlar.
			var sis := 1.0 + 0.08 * sin(t * 5.0 + px.x * 0.05)
			if gorunur:
				n.draw_circle(px, r * 1.1 * sis, govde)
				for k in 4:
					n.draw_line(px + Vector2(-r + k * r * 0.65, r * 0.8), px + Vector2(-r + k * r * 0.65 + kipir, r * 1.25), govde, 3.0 * olcek)
			if goz:
				for k in 3:
					n.draw_circle(px + Vector2(-r * 0.5 + k * r * 0.45, -r * (0.45 + 0.2 * (k % 2))) * sis, r * (0.3 - 0.04 * k), Color(Renk.ASIT, 0.85))
				n.draw_rect(Rect2(px + Vector2(r * 0.55, -r * 0.05), Vector2(3, 3) * olcek), Renk.GOZ)
				n.draw_rect(Rect2(px + Vector2(r * 0.85, -r * 0.05), Vector2(3, 3) * olcek), Renk.GOZ)
		"dev":
			if gorunur:
				n.draw_circle(px + Vector2(0, r * 0.2), r * 1.05, govde)
				n.draw_circle(px + Vector2(0, -r * 0.55), r * 0.6, govde)
				n.draw_colored_polygon(PackedVector2Array([px + Vector2(-r * 0.5, -r * 0.9), px + Vector2(-r * 0.9, -r * 1.6), px + Vector2(-r * 0.2, -r * 1.0)]), govde)
				n.draw_colored_polygon(PackedVector2Array([px + Vector2(r * 0.5, -r * 0.9), px + Vector2(r * 0.9, -r * 1.6), px + Vector2(r * 0.2, -r * 1.0)]), govde)
			if goz:
				for s in [-1.0, 1.0]:
					n.draw_circle(px + Vector2(s * r * 0.25, -r * 0.55), 3.5 * olcek, Renk.GOZ)
					n.draw_circle(px + Vector2(s * r * 0.25, -r * 0.55), 7.0 * olcek, Color(Renk.GOZ, 0.25))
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
	var baret: Color = Renk.OYUNCU[i]
	var tulum := Renk.TULUM if not yara else Renk.KOTU
	if baygin:
		n.draw_rect(Rect2(px + Vector2(-12, 4) * s, Vector2(22, 8) * s), tulum.darkened(0.3))
		n.draw_circle(px + Vector2(13, 7) * s, 5.0 * s, Renk.TEN.darkened(0.3))
		n.draw_circle(px + Vector2(16, 4) * s, 5.0 * s, baret.darkened(0.3))
		return
	var bak := -1.0 if yon.x < -0.1 else 1.0
	# Bacaklar ve gövde.
	n.draw_rect(Rect2(px + Vector2(-6, 6) * s, Vector2(5, 8) * s), Renk.MUREKKEP)
	n.draw_rect(Rect2(px + Vector2(1, 6) * s, Vector2(5, 8) * s), Renk.MUREKKEP)
	n.draw_rect(Rect2(px + Vector2(-7, -5) * s, Vector2(14, 13) * s), tulum)
	n.draw_rect(Rect2(px + Vector2(-7, -5) * s, Vector2(14, 13) * s), Renk.MUREKKEP, false, 1.5 * s)
	# Baş ve baret.
	n.draw_circle(px + Vector2(0, -10) * s, 5.5 * s, Renk.TEN)
	n.draw_colored_polygon(PackedVector2Array([px + Vector2(-7, -11) * s, px + Vector2(-6, -16) * s, px + Vector2(0, -18) * s,
		px + Vector2(6, -16) * s, px + Vector2(7, -11) * s]), baret)
	n.draw_rect(Rect2(px + Vector2(-8, -12) * s, Vector2(16, 2) * s), baret.darkened(0.3))
	var lamba := px + Vector2(bak * 5.5, -14) * s
	n.draw_circle(lamba, 2.5 * s, Renk.ATES_UC)
	n.draw_circle(lamba, 6.0 * s, Color(Renk.ISIK, 0.25))
	n.draw_rect(Rect2(px + Vector2(bak * 1.5 - 1, -11) * s, Vector2(2, 2) * s), Renk.MUREKKEP)
	# Kazma: bakış yönünde, açısı salınır.
	var temel := yon.angle()
	var omuz := px + Vector2(bak * 4, -2) * s
	var a := temel - kazma * bak
	var uc := omuz + Vector2.from_angle(a) * 15.0 * s
	n.draw_line(omuz, uc, Renk.AHSAP, 3.0 * s)
	var dik := Vector2.from_angle(a + PI * 0.5)
	n.draw_line(uc - dik * 7.0 * s, uc + dik * 7.0 * s, Renk.KAZIK, 3.0 * s)
	n.draw_line(uc + dik * 7.0 * s, uc + dik * 5.0 * s + Vector2.from_angle(a) * -3.0 * s, Renk.KAZIK, 2.0 * s)
