extends Control
## Arayüz: menü, oyun içi gösterge (gün/gece, ocak canı, çanta, yapı çubuğu, sıradaki ipucu),
## ocak yükseltme paneli, duraklatma, oyun sonu. Fare tıklaması event.position ile çözülür.

const Kayit = preload("res://gorunum/kayit.gd")      # tek çizimde toplama
signal istek(eylem: String, veri: Variant)

var koz_kazanc := 0 # biten nöbetten kazanılan
var mod := "menu" # menu, oda, oyun, duraklat, son
var dunya: Dunya
var ses_acik := true
var muzik_acik := true
var web := false
var kolay := false
var oyuncu_sayisi := 1
var kayit: Dictionary = {}
var zaman := 0.0
var _dugmeler: Array = [] # [Rect2, eylem, veri]
var _fare := Vector2(-1, -1)
var _bildirim: Array = [] # {metin, omur, renk}
var _son_t := 0.0
var _font: Font
var _perde := 0.0
var _gece_yazi_t := 0.0
var _gece_yazi := ""
var _cizim_t := 0.0
var _imza: Array = []
static var _kutular := {}
var dokunmatik := false # ekran tuşları açık: orta alttaki yazılar onların arasına sığar
var kucuk := false # pencere çok küçükse (640x360 gibi) küçük yazılar büyür


func _ready() -> void:
	_font = ThemeDB.fallback_font
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _process(dt: float) -> void:
	zaman += dt
	var k := get_window().size.y < 460
	if k != kucuk:
		kucuk = k
		queue_redraw()
	_son_t += dt
	_perde = maxf(0.0, _perde - dt)
	_gece_yazi_t = maxf(0.0, _gece_yazi_t - dt)
	for b: Dictionary in _bildirim:
		b["omur"] -= dt
	_bildirim = _bildirim.filter(func(b: Dictionary) -> bool: return b["omur"] > 0.0)
	# Oyunda gösterge yalnız içeriği değişince çizilir (yazılar web'de pahalı); menü ve paneller her kare.
	if mod != "oyun" or _perde > 0.0 or dunya == null:
		_imza = []
		queue_redraw()
		return
	_cizim_t -= dt
	if _cizim_t <= 0.0:
		_cizim_t = 0.07
		var im := _hud_imza()
		if im != _imza:
			_imza = im
			queue_redraw()


func _ustunde() -> int:
	for i in _dugmeler.size():
		if (_dugmeler[i][0] as Rect2).has_point(_fare):
			return i
	return -1


## Göstergede görünen her şey; aynıysa yeniden çizmeye gerek yok.
func _hud_imza() -> Array:
	var kalan := dunya.kalan_sure()
	var im := [size, kucuk, dokunmatik, _ustunde(), dunya.gun, dunya.gece, int(ceil(kalan)), int(dunya.saat * 1.5), kalan < 20.0 and fmod(zaman, 0.6) < 0.3, int(ceil(dunya.ocak_can)),
		dunya.canta.values(), dunya.yukselt.values(), dunya.onarim, siradaki(), _gece_yazi, int(clampf(_gece_yazi_t, 0.0, 1.0) * 10.0), TranslationServer.get_locale(), dunya.acik_yapilar.size()]
	for o: Dictionary in dunya.oyuncular:
		im.append_array([o["secili"], o["baygin_t"] <= 0.0 and dunya.ocakta(o["p"])])
	for b: Dictionary in _bildirim:
		im.append_array([b["metin"], int(minf(float(b["omur"]), 0.5) * 20.0)])
	var f := dunya.hedef_fici()
	im.append(dunya.ficida(f) if f.x >= 0 else -1)
	return im


func bildir(metin: String, renk: Color = Renk.YAZI, omur: float = 2.6) -> void:
	for b: Dictionary in _bildirim:
		if b["metin"] == metin:
			b["omur"] = omur
			return
	_bildirim.append({"metin": metin, "omur": omur, "renk": renk})
	if _bildirim.size() > 3:
		_bildirim.pop_front()


func buyuk_yazi(metin: String) -> void:
	_gece_yazi = metin
	_gece_yazi_t = 2.6


func perde() -> void:
	_perde = 0.7


func oyun_sonu() -> void:
	_son_t = 0.0
	mod = "son"


# ---------------------------------------------------------------- girdi

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		_fare = e.position          # çubuk sürüklenirken de gelir: gösterge bu yüzden yeniden çizilmez
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		_fare = e.position
		for d: Array in _dugmeler:
			if (d[0] as Rect2).has_point(e.position):
				istek.emit(d[1], d[2])
				accept_event()
				return


func _dugme(r: Rect2, metin: String, eylem: String, veri: Variant = null, boy: int = 24, vurgu: bool = false, etkin := true) -> void:
	metin = tr(metin)
	if etkin:
		_dugmeler.append([r, eylem, veri])
	var ust := r.has_point(_fare) and etkin
	var taban := Renk.PANEL_KENAR if vurgu else Color(0.32, 0.28, 0.26)
	if not etkin:
		taban = Color(0.2, 0.18, 0.18)
	var rr := Rect2(r.position + Vector2(0, -2 if ust else 0), r.size)
	_kutu(rr, taban.darkened(0.4), Color(0, 0, 0, 0), 0, 10, 8)
	_kutu(Rect2(rr.position, rr.size - Vector2(0, 5)), taban.lightened(0.12) if ust else taban, taban.lightened(0.28), 1, 9)
	var yazi_renk := Renk.MUREKKEP if vurgu and etkin else (Renk.YAZI if etkin else Renk.SOLUK)
	# Yazı düğmeye sığsın: küçük pencerede büyütülür, taşarsa küçültülür.
	var b := int(boy * 1.35) if kucuk and boy < 22 else boy
	while b > 12 and _font.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, b).x > rr.size.x - 14.0:
		b -= 1
	draw_string(_font, rr.position + Vector2(0, rr.size.y * 0.5 + b * 0.36), metin, HORIZONTAL_ALIGNMENT_CENTER, rr.size.x, b, yazi_renk)


func _yazi(p: Vector2, metin: String, boy: int, renk: Color, gen: float = -1.0, hiza := HORIZONTAL_ALIGNMENT_LEFT, kenar := 0) -> void:
	metin = tr(metin)
	if kucuk and boy < 22:
		boy = int(boy * 1.35)
	if kenar > 0:
		draw_string_outline(_font, p, metin, hiza, gen, boy, kenar, Color(Renk.MUREKKEP, renk.a))
	draw_string(_font, p, metin, hiza, gen, boy, renk)


## Yuvarlak köşeli kutu; aynı biçim bir kez kurulur.
func _kutu(r: Rect2, renk: Color, kenar := Color(0, 0, 0, 0), kal := 0, yc := 8, golge := 0) -> void:
	var ad := [renk, kenar, kal, yc, golge]
	if not _kutular.has(ad):
		var k := StyleBoxFlat.new()
		k.bg_color = renk
		k.border_color = kenar
		k.set_border_width_all(kal)
		k.set_corner_radius_all(yc)
		k.corner_detail = 5
		if golge > 0:
			k.shadow_color = Color(0, 0, 0, 0.4)
			k.shadow_size = golge
			k.shadow_offset = Vector2(0, golge * 0.5)
		_kutular[ad] = k
	draw_style_box(_kutular[ad], r)


func _panel(r: Rect2) -> void:
	_kutu(r, Renk.PANEL, Color(Renk.PANEL_KENAR, 0.65), 2, 12, 12)


static func sure_yazi(t: float) -> String:
	var s := int(ceil(t))
	return "%d:%02d" % [s / 60, s % 60]


## Küçük kaynak simgesi.
func _kaynak_simge(m: Vector2, tur: String, r: float) -> void:
	var _k := Kayit.new(self)
	var c: Color = Renk.CANTA[tur]
	match tur:
		"tas":
			_k.draw_colored_polygon(PackedVector2Array([m + Vector2(-r, r * 0.6), m + Vector2(-r * 0.6, -r * 0.6), m + Vector2(r * 0.5, -r * 0.8), m + Vector2(r, r * 0.5)]), c)
		"komur":
			_k.draw_colored_polygon(PackedVector2Array([m + Vector2(-r, r * 0.3), m + Vector2(-r * 0.3, -r), m + Vector2(r, -r * 0.2), m + Vector2(r * 0.4, r)]), c)
			_k.draw_line(m + Vector2(-r * 0.3, -r * 0.5), m + Vector2(r * 0.4, -r * 0.2), Renk.KOMUR_PARLAK, 2.0)
		"demir":
			_k.draw_rect(Rect2(m - Vector2(r, r * 0.55), Vector2(r * 2.0, r * 1.1)), c)
			_k.draw_rect(Rect2(m - Vector2(r * 0.6, r * 0.55), Vector2(r * 1.2, r * 0.3)), c.lightened(0.35))
		"kristal":
			_k.draw_colored_polygon(PackedVector2Array([m + Vector2(0, -r * 1.2), m + Vector2(r * 0.7, 0), m + Vector2(0, r * 1.1), m + Vector2(-r * 0.7, 0)]), c)
	_k.draw_arc(m, r * 1.25, 0.0, TAU, 16, Color(Renk.MUREKKEP, 0.0), 1.0)
	_k.bas(self)


func _bedel_yaz(p: Vector2, bedel: Dictionary, boy: int, ara := 44.0) -> void:
	var x := p.x
	for k: String in bedel:
		var yeter := dunya != null and int(dunya.canta[k]) >= int(bedel[k])
		_kaynak_simge(Vector2(x + 8, p.y - boy * 0.35), k, boy * 0.38)
		_yazi(Vector2(x + 18, p.y), str(bedel[k]), boy, Renk.YAZI if yeter else Renk.KOTU, -1, HORIZONTAL_ALIGNMENT_LEFT, 4)
		x += ara


# ---------------------------------------------------------------- çizim

func _draw() -> void:
	_dugmeler = []
	var ekran := size
	match mod:
		"menu":
			_menu(ekran)
		"oda":
			_oda(ekran)
		"oyun":
			_hud(ekran)
		"duraklat":
			_hud(ekran)
			_duraklat(ekran)
		"son":
			_hud(ekran)
			_son_panel(ekran)
	if _perde > 0.0:
		var a := clampf(_perde / 0.35, 0.0, 1.0) if _perde < 0.35 else clampf((0.7 - _perde) / 0.12, 0.0, 1.0)
		draw_rect(Rect2(Vector2.ZERO, ekran), Color(Renk.KARA, a))


func _baslik(m: Vector2, boy: int) -> void:
	var metin := tr("Ocak Nöbeti")
	var gen := _font.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
	var p := m - Vector2(gen * 0.5, 0)
	var gk := Kayit.new(self)
	gk.parilti(m + Vector2(0, -boy * 0.3), boy * 5.0, Color(Renk.ISIK, 0.16))
	gk.bas(self)
	draw_string_outline(_font, p + Vector2(5, 7), metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, 16, Color(0, 0, 0, 0.5))
	draw_string_outline(_font, p, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, 16, Renk.MUREKKEP)
	draw_string(_font, p, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, Renk.ISIK)


func _menu(e: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, e), Color(Renk.KARA, 0.55))
	var m := Vector2(e.x * 0.5, e.y * 0.22)
	_baslik(m, 96)
	_yazi(Vector2(0, m.y + 52), "Gündüz kaz, gece ocağı koru. Kazdığın her tünel, gece onların yolu.", 23, Renk.YAZI, e.x, HORIZONTAL_ALIGNMENT_CENTER, 6)
	# Başlığın altında madenci ve turkuaz gözler.
	var sahne_s: GDScript = preload("res://gorunum/sahne.gd")
	var kc := Kayit.new()
	sahne_s.oyuncu_ciz(kc, m + Vector2(-60, 108), 0, 2.2, Vector2.RIGHT, sin(zaman * 6.0) * 0.6, false, false, zaman)
	sahne_s.yaratik_ciz(kc, m + Vector2(80, 116), "kemirgen", 2.0, 0.0, false, zaman)
	sahne_s.yaratik_ciz(kc, m + Vector2(140, 104), "surungen", 1.6, 0.0, false, zaman)
	sahne_s.yaratik_ciz(kc, m + Vector2(215, 96), "yarasa", 2.2, 1.0, false, zaman)
	kc.bas(self)
	var g := 360.0
	var y := m.y + 168
	_dugme(Rect2(e.x * 0.5 - g * 0.5, y, g, 54), "Tek kişi", "kisi", 1, 28, true)
	_dugme(Rect2(e.x * 0.5 - g * 0.5, y + 66, g, 54), "İki kişi (kazıcı ve bekçi)", "kisi", 2, 24, true)
	_dugme(Rect2(e.x * 0.5 - g * 0.5, y + 132, g * 0.49, 46), "Zorluk: " + ("Kolay" if kolay else "Normal"), "zorluk", null, 20)
	_dugme(Rect2(e.x * 0.5 + g * 0.01, y + 132, g * 0.49, 46), "Ses: " + (("Açık" if muzik_acik else "Müziksiz") if ses_acik else "Kapalı"), "ses", null, 20)
	if not web:
		_dugme(Rect2(e.x * 0.5 + g * 0.01, y + 246, g * 0.49, 38), "Çıkış", "cikis", null, 18)
	_dugme(Rect2(e.x * 0.5 - g * (0.25 if web else 0.5), y + 246, g * 0.49, 38), "Hikâye", "hikaye", null, 18)
	_dugme(Rect2(e.x * 0.5 - g * 0.5, y + 188, g, 48), "Nöbetçi odası  (köz: %d)" % int(kayit.get("koz", 0)), "oda", null, 22)
	var en_iyi := int(kayit.get("en_iyi_gece", 0))
	if en_iyi > 0:
		var zafer := int(kayit.get("zafer", 0))
		_yazi(Vector2(0, y + 310), "En iyi: %d gece atlatıldı%s" % [en_iyi, ("   Zafer: %d" % zafer) if zafer > 0 else ""], 20, Renk.SOLUK, e.x, HORIZONTAL_ALIGNMENT_CENTER, 5)
	if kucuk:
		_yazi(Vector2(0, e.y - 50), "Kazıcı: WASD  Boşluk  Q  E  R", 18, Renk.YAZI, e.x, HORIZONTAL_ALIGNMENT_CENTER, 5)
		_yazi(Vector2(0, e.y - 18), "Bekçi: oklar  Enter  Sağ Shift / Ctrl / Alt", 17, Renk.SOLUK, e.x, HORIZONTAL_ALIGNMENT_CENTER, 5)
	else:
		_yazi(Vector2(0, e.y - 50), "Kazıcı: W A S D, Boşluk vur, Q seç, E kur, R patlat      Bekçi: oklar, Enter vur, Sağ Shift seç, Sağ Ctrl kur, Sağ Alt patlat", 18, Renk.YAZI, e.x, HORIZONTAL_ALIGNMENT_CENTER, 5)
		_yazi(Vector2(0, e.y - 22), "Tek kişide iki takım da çalışır. Ocaktayken 1-4 ile yükselt. Esc duraklatır.", 17, Renk.SOLUK, e.x, HORIZONTAL_ALIGNMENT_CENTER, 5)


## Kalıcı ilerleme: közle yeni yapılar ve başlangıç kolaylıkları açılır.
func _oda(e: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, e), Color(Renk.KARA, 0.72))
	var r := Rect2(e.x * 0.5 - 470, e.y * 0.5 - 290, 940, 580)
	_panel(r)
	_yazi(Vector2(r.position.x, r.position.y + 52), "Nöbetçi odası", 36, Renk.ISIK, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 8)
	var koz := int(kayit.get("koz", 0))
	_yazi(Vector2(r.position.x, r.position.y + 86), "Közün: %d  ·  atlattığın her gece ve yendiğin yaratıklar köz bırakır, alınanlar hep kalır" % koz, 17, Renk.YAZI, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 4)
	var alinan: Array = kayit.get("oda", [])
	for k in Veri.ODA.size():
		var o: Dictionary = Veri.ODA[k]
		var q := Rect2(r.position.x + 30 + (k % 2) * 445, r.position.y + 112 + (k / 2) * 126, 435, 112)
		var var_mi: bool = o["id"] in alinan
		_kutu(q, Color(0.2, 0.17, 0.16), Renk.PANEL_KENAR if var_mi else Color(1, 1, 1, 0.08), 2 if var_mi else 1, 9)
		if k < 3:
			_yapi_simge(q.position + Vector2(28, 32), o["id"])
		else:
			draw_circle(q.position + Vector2(28, 32), 10.0, Color(Renk.ATES, 0.35))
			draw_circle(q.position + Vector2(28, 32), 6.0, Renk.ATES_UC if var_mi else Renk.ATES)
		_yazi(q.position + Vector2(52, 34), o["ad"], 21, Renk.YAZI)
		_yazi(q.position + Vector2(14, 90), o["not"], 15, Renk.SOLUK, 410)
		if var_mi:
			_yazi(q.position + Vector2(290, 34), "Alındı", 19, Renk.ISIK, 130, HORIZONTAL_ALIGNMENT_CENTER)
		else:
			_dugme(Rect2(q.position + Vector2(290, 12), Vector2(130, 42)), "%d köz" % int(o["koz"]), "oda_al", o["id"], 19, koz >= int(o["koz"]), koz >= int(o["koz"]))
	_dugme(Rect2(e.x * 0.5 - 110, r.end.y - 72, 220, 48), "Geri", "menu", null, 22)


func _hud(e: Vector2) -> void:
	if dunya == null:
		return
	# Sol üst: gün ve kalan süre.
	var r := Rect2(16, 14, 300 if kucuk else 250, 70)
	_kutu(r, Color(Renk.PANEL, 0.78), Color(Renk.PANEL_KENAR, 0.28), 1, 10, 6)
	var baslik := ("Gece %d / %d" if dunya.gece else "Gün %d / %d") % [dunya.gun, Veri.GECE_SAYISI]
	_yazi(r.position + Vector2(14, 30), baslik, 24, Renk.GOZ if dunya.gece else Renk.ISIK, -1, HORIZONTAL_ALIGNMENT_LEFT, 5)
	var kalan := dunya.kalan_sure()
	var etiket := ("Sabaha " if dunya.gece else "Geceye ") + sure_yazi(kalan)
	var acil := not dunya.gece and kalan < 20.0
	_yazi(r.position + Vector2(14, 58), etiket, 19, Renk.KOTU if acil and fmod(zaman, 0.6) < 0.3 else Renk.YAZI, -1, HORIZONTAL_ALIGNMENT_LEFT, 4)
	var bar := Rect2(r.position + Vector2(200 if kucuk else 150, 44), Vector2(88, 10))
	_kutu(bar, Renk.MUREKKEP, Color(0, 0, 0, 0), 0, 5)
	var top := Veri.GECE if dunya.gece else Veri.GUNDUZ
	_kutu(Rect2(bar.position, Vector2(maxf(10.0, bar.size.x * clampf(dunya.saat / top, 0.0, 1.0)), bar.size.y)), Renk.GOZ if dunya.gece else Renk.ISIK, Color(0, 0, 0, 0), 0, 5)
	# Orta üst: ocak canı.
	var oran := clampf(dunya.ocak_can / dunya.ocak_max, 0.0, 1.0)
	var ob := Rect2(e.x * 0.5 - 170, 18, 340, 24)
	_kutu(ob, Color(0.07, 0.06, 0.07, 0.92), Color(Renk.PANEL_KENAR, 0.35), 1, 12, 6)
	var renk := Renk.KOTU.lerp(Renk.ATES, clampf(oran * 1.6, 0.0, 1.0))
	if oran > 0.0:
		var dolu := Rect2(ob.position + Vector2(3, 3), Vector2(maxf(18.0, (ob.size.x - 6) * oran), ob.size.y - 6))
		_kutu(dolu, renk, Color(0, 0, 0, 0), 0, 9)
		_kutu(Rect2(dolu.position + Vector2(6, 3), Vector2(maxf(6.0, dolu.size.x - 12), 4)), Color(1, 1, 1, 0.28), Color(0, 0, 0, 0), 0, 2)
	_yazi(Vector2(ob.position.x, ob.end.y + 20), "OCAK  %d" % int(ceil(dunya.ocak_can)), 17, Renk.YAZI, ob.size.x, HORIZONTAL_ALIGNMENT_CENTER, 4)
	# Sağ üst: çanta.
	var cx := e.x - 280.0
	var cr := Rect2(cx - 10, 14, 274, 44)
	_kutu(cr, Color(Renk.PANEL, 0.78), Color(Renk.PANEL_KENAR, 0.28), 1, 10, 6)
	var x := cx + 4
	for k: String in ["tas", "komur", "demir", "kristal"]:
		_kaynak_simge(Vector2(x + 12, 36), k, 9.0)
		_yazi(Vector2(x + 26, 44), str(dunya.canta[k]), 22, Renk.YAZI, -1, HORIZONTAL_ALIGNMENT_LEFT, 4)
		x += 66
	# Yükseltme düzeyleri.
	_yazi(Vector2(e.x - 516, 82), "Kazma %d   Kürek %d   Zırh %d" % [int(dunya.yukselt["kazma"]), int(dunya.yukselt["silah"]), int(dunya.yukselt["zirh"])], 17, Renk.YAZI, 500, HORIZONTAL_ALIGNMENT_RIGHT, 5)
	# Bildirimler ve büyük yazı.
	var y := 130.0
	for n: Dictionary in _bildirim:
		var al := clampf(float(n["omur"]) * 2.0, 0.0, 1.0)
		_yazi(Vector2(0, y), n["metin"], 24, Color(n["renk"], al), e.x, HORIZONTAL_ALIGNMENT_CENTER, 6)
		y += 32.0
	if _gece_yazi_t > 0.0:
		var a := clampf(_gece_yazi_t, 0.0, 1.0)
		_yazi(Vector2(0, e.y * 0.42), _gece_yazi, 58, Color(Renk.GOZ if dunya.gece else Renk.ISIK, a), e.x, HORIZONTAL_ALIGNMENT_CENTER, 12)
	# Ocak paneli: biri ocaktaysa yükseltmeler.
	var ocakta := false
	for o: Dictionary in dunya.oyuncular:
		if o["baygin_t"] <= 0.0 and dunya.ocakta(o["p"]):
			ocakta = true
	if ocakta and mod == "oyun":
		_ocak_panel(e)
	# Fıçının yanında yaratık varsa patlatma düğmesi.
	if mod == "oyun" and dunya.hedef_fici().x >= 0:
		var pr := Rect2(e.x * 0.5 - 150, e.y - 186, 300, 46)
		_dugme(pr, "%s: PATLAT (%d yaratık)" % ["R" if oyuncu_sayisi == 1 else "R / Sağ Alt", dunya.ficida(dunya.hedef_fici())], "patlat", null, 21, true)
	# Alt: yapı çubukları.
	for i in dunya.oyuncular.size():
		_yapi_cubugu(e, i)
	# Sıradaki ipucu.
	if mod == "oyun":
		var ip := tr(siradaki())
		if ip != "":
			var iy := e.y - 104.0
			var ib := 25 if kucuk else 19
			var boy := 19
			var sinir := e.x - (700.0 if dokunmatik else 40.0)
			while boy > 12 and _font.get_string_size(ip, HORIZONTAL_ALIGNMENT_LEFT, -1, ib).x + 40.0 > sinir:
				boy -= 1
				ib = int(boy * 1.35) if kucuk else boy
			var gen := minf(_font.get_string_size(ip, HORIZONTAL_ALIGNMENT_LEFT, -1, ib).x + 40.0, sinir)
			var rr := Rect2(e.x * 0.5 - gen * 0.5, iy - 24 - (6 if kucuk else 0), gen, 40 if kucuk else 34)
			_kutu(rr, Color(Renk.PANEL, 0.85), Color(Renk.PANEL_KENAR, 0.6), 1, 12, 6)
			_yazi(Vector2(rr.position.x, iy), ip, boy, Renk.YAZI, rr.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _ocak_panel(e: Vector2) -> void:
	var gen := 14.0 + Veri.YUKSELTMELER.size() * 194.0
	var r := Rect2(e.x * 0.5 - gen * 0.5, 96, gen, 92)
	_panel(r)
	_yazi(Vector2(r.position.x, r.position.y + 26), "Ocak: yükselt", 19, Renk.ISIK, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 4)
	for k in Veri.YUKSELTMELER.size():
		var y: Dictionary = Veri.YUKSELTMELER[k]
		var id: String = y["id"]
		var bedel := dunya.yukseltme_bedeli(id)
		var dr := Rect2(r.position.x + 14 + k * 194, r.position.y + 36, 184, 46)
		var dolu := bedel.is_empty()
		var yeter := not dolu and dunya.karsilar(bedel)
		var ad := "%d  %s" % [k + 1, y["ad"]]
		if id != "onar":
			ad += " %d" % (int(dunya.yukselt[id]) + 1) if not dolu else " (tam)"
		_dugmeler.append([dr, "yukselt", id])
		var ust := dr.has_point(_fare)
		_kutu(dr, Color(0.3, 0.26, 0.22) if not ust else Color(0.4, 0.34, 0.28), Renk.PANEL_KENAR if yeter else Renk.MUREKKEP, 2, 7)
		_yazi(dr.position + Vector2(8, 19), ad, 16, Renk.YAZI if yeter else Renk.SOLUK)
		if not dolu:
			_bedel_yaz(dr.position + Vector2(6, 40), bedel, 15)


func _yapi_cubugu(e: Vector2, i: int) -> void:
	var o: Dictionary = dunya.oyuncular[i]
	var n := dunya.acik_yapilar.size()
	var kg := minf(132.0, (e.x - (700.0 if dokunmatik else 32.0)) / n - 6.0)
	if dunya.oyuncular.size() == 2:
		kg = minf(kg, (e.x * 0.5 - 32.0) / n - 6.0)
	var gen := n * (kg + 6.0)
	var x0 := e.x * 0.5 - gen * 0.5
	if dunya.oyuncular.size() == 2:
		x0 = 16.0 if i == 0 else e.x - gen - 16.0
	var y0 := e.y - 64.0
	if dunya.oyuncular.size() == 2:
		_yazi(Vector2(x0, y0 - 6), Renk.OYUNCU_AD[i], 16, Renk.OYUNCU[i], -1, HORIZONTAL_ALIGNMENT_LEFT, 4)
	for k in n:
		var y: Dictionary = dunya.acik_yapilar[k]
		var r := Rect2(x0 + k * (kg + 6.0), y0, kg, 56)
		var secili := int(o["secili"]) == k
		var yeter := dunya.karsilar(y["gerek"])
		_kutu(r, Color(0.19, 0.15, 0.12, 0.94) if secili else Color(Renk.PANEL, 0.72), Renk.OYUNCU[i] if secili else Color(1, 1, 1, 0.10), 3 if secili else 1, 9, 5)
		_dugmeler.append([r, "sec_yapi", [i, k]])
		if kg < 90.0: # dar yer: ad yok, simge üstte, bedel altta
			_yapi_simge(r.position + Vector2(kg * 0.5, 18), y["id"])
			_bedel_yaz(r.position + Vector2(1, 50), y["gerek"], 12, kg * 0.5)
			continue
		_yapi_simge(r.position + Vector2(18, 26), y["id"])
		var ad: String = tr(y["ad"].split(" ")[0])
		var fb := 21 if kucuk else 16
		while fb > 12 and _font.get_string_size(ad, HORIZONTAL_ALIGNMENT_LEFT, -1, fb).x > kg - 40.0:
			fb -= 1
		draw_string(_font, r.position + Vector2(36, 22), ad, HORIZONTAL_ALIGNMENT_LEFT, -1, fb, Renk.YAZI if yeter else Renk.SOLUK)
		_bedel_yaz(r.position + Vector2(32, 46), y["gerek"], 15, 44.0 if kg > 110.0 else 30.0)


func _yapi_simge(m: Vector2, id: String) -> void:
	var _k := Kayit.new(self)
	match id:
		"dolgu":
			_k.draw_rect(Rect2(m - Vector2(11, 11), Vector2(22, 22)), Renk.DOLGU)
			_k.draw_line(m + Vector2(-11, -3), m + Vector2(11, -3), Renk.DOLGU_DERZ, 2.0)
			_k.draw_line(m + Vector2(-11, 5), m + Vector2(11, 5), Renk.DOLGU_DERZ, 2.0)
			_k.draw_line(m + Vector2(0, -11), m + Vector2(0, -3), Renk.DOLGU_DERZ, 2.0)
		"duvar":
			_k.draw_rect(Rect2(m - Vector2(11, 11), Vector2(22, 22)), Renk.DUVAR)
			_k.draw_line(m + Vector2(-11, -1), m + Vector2(11, -1), Renk.DUVAR_DERZ, 2.0)
			_k.draw_line(m + Vector2(0, -11), m + Vector2(0, -1), Renk.DUVAR_DERZ, 2.0)
			_k.draw_rect(Rect2(m + Vector2(-11, -8), Vector2(22, 2)), Renk.DEMIR)
			_k.draw_rect(Rect2(m + Vector2(-11, 5), Vector2(22, 2)), Renk.DEMIR)
		"kazik":
			for k in 3:
				var x := -8.0 + k * 8.0
				_k.draw_colored_polygon(PackedVector2Array([m + Vector2(x - 3, 10), m + Vector2(x, -10), m + Vector2(x + 3, 10)]), Renk.KAZIK)
		"fener":
			_k.draw_circle(m, 12.0, Color(Renk.FENER, 0.25))
			_k.draw_rect(Rect2(m - Vector2(5, 7), Vector2(10, 13)), Renk.FENER)
			_k.draw_rect(Rect2(m - Vector2(6, 9), Vector2(12, 3)), Renk.MUREKKEP)
		"barut":
			_k.draw_rect(Rect2(m + Vector2(-9, -8), Vector2(18, 19)), Renk.AHSAP)
			_k.draw_rect(Rect2(m + Vector2(-10, -4), Vector2(20, 3)), Renk.MUREKKEP)
			_k.draw_rect(Rect2(m + Vector2(-10, 5), Vector2(20, 3)), Renk.MUREKKEP)
			_k.draw_line(m + Vector2(0, -8), m + Vector2(6, -13), Renk.SOLUK, 2.0)
			_k.draw_circle(m + Vector2(6, -13), 2.5, Renk.ATES)
		"kapi":
			_k.draw_rect(Rect2(m - Vector2(9, 12), Vector2(18, 24)), Renk.AHSAP)
			_k.draw_rect(Rect2(m - Vector2(9, 12), Vector2(18, 24)), Renk.AHSAP_KOYU, false, 2.0)
			_k.draw_rect(Rect2(m + Vector2(-9, -7), Vector2(18, 3)), Renk.KAZIK)
			_k.draw_rect(Rect2(m + Vector2(-9, 5), Vector2(18, 3)), Renk.KAZIK)
		"yem":
			_k.draw_rect(Rect2(m + Vector2(-12, 5), Vector2(24, 5)), Renk.AHSAP)
			_k.draw_circle(m + Vector2(0, -1), 8.0, Color(0.72, 0.3, 0.28))
			_k.draw_line(m + Vector2(-9, -6), m + Vector2(9, 1), Color(0.95, 0.9, 0.82), 3.0)
		"matkap":
			_k.draw_rect(Rect2(m + Vector2(-12, -8), Vector2(12, 16)), Renk.KULE)
			_k.draw_colored_polygon(PackedVector2Array([m + Vector2(0, -7), m + Vector2(12, 0), m + Vector2(0, 7)]), Renk.KAZIK)
		"kule":
			_k.draw_colored_polygon(PackedVector2Array([m + Vector2(-8, 11), m + Vector2(-4, -6), m + Vector2(4, -6), m + Vector2(8, 11)]), Renk.KULE)
			_k.draw_circle(m + Vector2(0, -9), 4.0, Renk.KIVILCIM)
	_k.bas(self)


## Oyuncuya her an tek satırlık yön: durumdan çıkarılır.
func siradaki() -> String:
	if dunya == null:
		return ""
	var tek := dunya.oyuncular.size() == 1
	var vur := "Boşluk" if tek else "Boşluk / Enter"
	var kaynak := int(dunya.canta["komur"]) + int(dunya.canta["demir"])
	if dunya.gece:
		var fici := false
		for h: Vector2i in dunya.yapilar:
			fici = fici or dunya.yapilar[h]["tur"] == "barut"
		if fici and dunya.saat < 14.0:
			return "Fıçının yanından geçerlerken R ile patlat. Tünel çöker, uzak dur."
		var yakin := false
		for y: Dictionary in dunya.yaratiklar:
			if (y["p"] as Vector2).distance_to(dunya.ocak_merkez()) < 8.0:
				yakin = true
		if yakin:
			return "Ocağa yaklaşıyorlar! Kuyunun başında dur, %s ile vur." % vur
		if dunya.gun == 3 and dunya.saat < 12.0:
			return "Yarasalar kazığın üstünden uçar. Fener ışığında yavaşlarlar."
		if dunya.gun == 4 and dunya.saat < 12.0:
			return "Yeşil parlayan kabarcık ölünce yapıları eritir: yapılardan uzakta vur."
		return "Turkuaz çizgi açık tünelden, kızıl çizgi kemirerek gelecekleri yol."
	if dunya.gun == 1 and dunya.saat < 8.0:
		return "Yön tuşuna basılı tutarak kaz. Kömür siyah, demir pas rengi damarlarda."
	if dunya.kalan_sure() < 25.0:
		for b: bool in dunya.bagli:
			if b:
				return "Bir mağaraya açık yol var! Tünele dolgu koy (Q ile seç, E ile kur)."
		if dunya.gun == 3:
			return "Bu gece yarasalar da gelir: kazık işlemez, fener ve kule kur."
		if dunya.gun >= 2 and dunya.sayac["patlama"] == 0 and dunya.karsilar({"komur": 3, "tas": 1}) and dunya.saat < Veri.GUNDUZ - 12.0:
			return "Yolun üstüne barut fıçısı koy (Q ile seç, E ile kur). Gece R ile patlatırsın."
		if dunya.gun >= 2 and int(dunya.yukselt["zirh"]) == 0 and dunya.karsilar({"tas": 4, "komur": 2}):
			return "Ocağa dön: 3 ile ocak zırhı al, gelen hasar azalır."
		return "Gece geliyor. Kuyuya kazık ya da kule kur, ocağın başına dön."
	if dunya.gun == 1 and kaynak < 4:
		return "Kaz ve topla. Görülmemiş karanlıkta mağaralar var; onlara tünel açma."
	if dunya.gun <= 2 and dunya.yapilar.is_empty() and dunya.karsilar({"tas": 2, "demir": 1}):
		return "Kazık kurabilirsin: Q ile seç, E ile bulunduğun tünele kur."
	if int(dunya.yukselt["kazma"]) == 0 and dunya.karsilar({"demir": 2}):
		return "Ocağa dön: 1 ile kazmayı yükselt, daha hızlı kazarsın."
	if dunya.gun >= 2 and dunya.saat < 10.0:
		return "Düz aşağı kazma: mağaraya ulaşan tünel ocağa otoyol olur."
	return ""


func _duraklat(e: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, e), Color(Renk.KARA, 0.55))
	var r := Rect2(e.x * 0.5 - 200, e.y * 0.5 - 150, 400, 300)
	_panel(r)
	_yazi(Vector2(r.position.x, r.position.y + 54), "Duraklatıldı", 34, Renk.ISIK, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 8)
	var x := r.position.x + 60
	var g := r.size.x - 120
	_dugme(Rect2(x, r.position.y + 84, g, 48), "Devam", "surdur", null, 24, true)
	_dugme(Rect2(x, r.position.y + 144, g, 48), "Yeniden başla", "tekrar", null, 22)
	_dugme(Rect2(x, r.position.y + 204, g * 0.48, 44), "Menü", "menu", null, 20)
	_dugme(Rect2(x + g * 0.52, r.position.y + 204, g * 0.48, 44), "Ses: " + (("Açık" if muzik_acik else "Müziksiz") if ses_acik else "Kapalı"), "ses", null, 18)


func _son_panel(e: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, e), Color(Renk.KARA, clampf(_son_t, 0.0, 0.6)))
	var r := Rect2(e.x * 0.5 - 280, e.y * 0.5 - 222, 560, 444)
	_panel(r)
	var kazandi := dunya.kazandi
	_yazi(Vector2(r.position.x, r.position.y + 62), "Sabah oldu, ocak yanıyor!" if kazandi else "Ocak söndü", 40, Renk.ISIK if kazandi else Renk.KOTU, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 9)
	var atlatilan := dunya.gun if kazandi else dunya.gun - 1
	_yazi(Vector2(r.position.x, r.position.y + 96), "%d gecenin %d tanesi atlatıldı" % [Veri.GECE_SAYISI, atlatilan], 22, Renk.YAZI, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 5)
	var s := dunya.sayac
	var y := r.position.y + 162
	_satir(r, y, "Kazılan karo", str(s["kazilan"]))
	_satir(r, y + 34, "Kurulan yapı", str(s["yapi"]))
	_satir(r, y + 68, "Yenilen yaratık", str(s["oldurulen"]))
	_satir(r, y + 102, "Ocağa hasar", str(int(s["ocak_hasar"])))
	_satir(r, y + 136, "Patlatılan fıçı", str(s["patlama"]))
	_satir(r, y + 170, "Bayılma", str(s["bayilma"]))
	_yazi(Vector2(r.position.x, r.position.y + 124), "+%d köz: menüdeki Nöbetçi odasında harca" % koz_kazanc, 18, Renk.ATES_UC, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 4)
	if not kazandi:
		_yazi(Vector2(r.position.x, y + 200), "İpucu: mağaraya giden tüneli dolguyla kes, yola barut koy.", 18, Renk.SOLUK, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 4)
	var by := r.end.y - 66
	_dugme(Rect2(r.position.x + 40, by, 230, 50), "Yeni harita (Enter)", "tekrar", null, 21, true)
	_dugme(Rect2(r.position.x + 290, by, 230, 50), "Menü", "menu", null, 21)


func _satir(r: Rect2, y: float, ad: String, deger: String) -> void:
	_yazi(Vector2(r.position.x + 110, y), ad, 21, Renk.SOLUK)
	_yazi(Vector2(r.position.x + 330, y), deger, 21, Renk.YAZI)
