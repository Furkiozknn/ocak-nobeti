extends Node
## Kazı, dövüş ve mağara sesleri gerçek kayıt, arayüz tınıları kodla üretilir; hepsi havuzdan çalınır.
## Gündüz damlayan su, gece mağara uğultusu, ocağın yanında ateş; yaratık ocağa yaklaştıkça kalp atışı.
## Müzik: gündüz ve gece parçası, Abstraction (CC0), bkz. muzik/KAYNAK.txt.

const ORAN := 22050
var acik := true
var _sesler: Dictionary = {}
var _havuz: Array = []
var _sira := 0
const ORTAM := {"magara": preload("res://ses/magara.ogg"), "damla": preload("res://ses/damla.ogg"), "ates": preload("res://ses/ocak_atesi.ogg")}
var _ortam: Dictionary = {} # ad -> {"c": AudioStreamPlayer, "g": 0..1}
var _kalp_t := 0.0
var muzik_acik := true
const MUZIK := {"gun": preload("res://muzik/gunduz.ogg"), "gece": preload("res://muzik/gece.ogg")}
const MUZIK_DB := {"gun": -15.0, "gece": -14.0}
var _muzik: Dictionary = {} # "gun" / "gece" -> AudioStreamPlayer
var _muzik_hedef := "gun"


func _ready() -> void:
	for i in 14:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_havuz.append(p)
	_sesler["tik"] = _uret(0.04, func(t: float) -> float: return sin(t * TAU * 900.0) * 0.25 * _zarf(t, 0.04))
	# Kazma, dövüş ve çevre sesleri gerçek kayıt (bkz. ses/KAYNAK.txt); her vuruşta biri seçilir.
	_sesler["kazi"] = [preload("res://ses/kazi1.ogg"), preload("res://ses/kazi2.ogg"), preload("res://ses/kazma1.ogg"), preload("res://ses/kazma2.ogg"), preload("res://ses/kazma3.ogg")]
	_sesler["ors"] = preload("res://ses/ors.ogg")
	_sesler["kapi_kirildi"] = preload("res://ses/kapi_kirildi.ogg")
	_sesler["kirildi"] = [preload("res://ses/kirildi1.ogg"), preload("res://ses/kirildi2.ogg")]
	_sesler["kurdu"] = [preload("res://ses/tahta.ogg"), preload("res://ses/dolgu.ogg")]
	_sesler["cevher"] = _uret(0.3, func(t: float) -> float:
		var f := 1180.0 if t < 0.08 else 1580.0
		return (sin(t * TAU * f) * 0.3 + sin(t * TAU * f * 2.01) * 0.1) * _zarf(t, 0.3))
	_sesler["kristal"] = _uret(0.5, func(t: float) -> float:
		return (sin(t * TAU * 1760.0) * 0.2 + sin(t * TAU * 2217.0) * 0.15 + sin(t * TAU * 2637.0) * 0.1) * _zarf(t, 0.5))
	_sesler["vurdu"] = [preload("res://ses/vurdu1.ogg"), preload("res://ses/vurdu2.ogg")]
	_sesler["savurdu"] = preload("res://ses/savurdu.ogg")
	_sesler["yetmez"] = _uret(0.2, func(t: float) -> float: return _kare(t, 120.0) * 0.14 * _zarf(t, 0.2))
	_sesler["gece"] = _uret(1.8, func(t: float) -> float:
		var f := 98.0 * (1.0 - t * 0.08)
		return (sin(t * TAU * f) * 0.4 + sin(t * TAU * f * 1.5) * 0.15 + _kare(t, f * 0.5) * 0.05) * _zarf(t, 1.8))
	_sesler["sabah"] = _uret(1.2, func(t: float) -> float:
		var notalar := [392.0, 494.0, 587.0, 784.0]
		var f: float = notalar[mini(3, int(t / 0.18))]
		return (sin(t * TAU * f) * 0.26 + sin(t * TAU * f * 2.0) * 0.06) * _zarf(t, 1.2))
	_sesler["yaratik"] = [preload("res://ses/yaratik1.ogg"), preload("res://ses/yaratik2.ogg"), preload("res://ses/yaratik3.ogg")]
	_sesler["kemirdi"] = [preload("res://ses/kemirdi1.ogg"), preload("res://ses/kemirdi2.ogg")]
	_sesler["ocak"] = preload("res://ses/ocak_vuruldu.ogg")
	_sesler["yara"] = [preload("res://ses/yara1.ogg"), preload("res://ses/yara2.ogg")]
	_sesler["bayildi"] = _uret(0.6, func(t: float) -> float: return sin(t * TAU * (500.0 - t * 600.0)) * 0.3 * _zarf(t, 0.6))
	_sesler["kazik"] = preload("res://ses/kazik.ogg")
	_sesler["kule"] = [preload("res://ses/kule1.ogg"), preload("res://ses/kule2.ogg")]
	_sesler["fitil"] = preload("res://ses/fitil.ogg")
	_sesler["patladi"] = preload("res://ses/patladi.ogg")
	_sesler["oldu"] = [preload("res://ses/yaratik_oldu1.ogg"), preload("res://ses/yaratik_oldu2.ogg")]
	_sesler["yol"] = preload("res://ses/yol.ogg")
	_sesler["yukseldi"] = _uret(0.5, func(t: float) -> float:
		var f := 523.0 if t < 0.12 else (659.0 if t < 0.24 else 784.0)
		return (sin(t * TAU * f) * 0.28 + _kare(t, f) * 0.05) * _zarf(t, 0.5))
	_sesler["kazandi"] = _uret(1.6, func(t: float) -> float:
		var notalar := [523.0, 659.0, 784.0, 1046.0, 1046.0]
		var f: float = notalar[mini(4, int(t / 0.2))]
		return (sin(t * TAU * f) * 0.28 + _kare(t, f * 0.5) * 0.05) * _zarf(t, 1.6))
	_sesler["kaybetti"] = _uret(1.4, func(t: float) -> float:
		var f := 220.0 * pow(0.5, t / 1.4)
		return (sin(t * TAU * f) * 0.35 + _kare(t, f * 0.5) * 0.06) * _zarf(t, 1.4))
	_sesler["kalp"] = preload("res://ses/kalp.ogg")
	for ad: String in ORTAM:
		var kayit: AudioStreamOggVorbis = ORTAM[ad]
		kayit.loop = true
		var o := AudioStreamPlayer.new()
		o.stream = kayit
		add_child(o)
		_ortam[ad] = {"c": o, "g": 0.0}
	for ad: String in MUZIK:
		var ogg: AudioStreamOggVorbis = MUZIK[ad]
		ogg.loop = true
		var p := AudioStreamPlayer.new()
		p.stream = ogg
		p.volume_db = -60.0
		add_child(p)
		_muzik[ad] = p


# ---------------------------------------------------------------- müzik

## Her kare: hangi parça çalsın (gündüz/gece), yumuşak geçiş.
func muzik(gece: bool, dt: float) -> void:
	_muzik_hedef = "gece" if gece else "gun"
	for ad: String in _muzik:
		var p: AudioStreamPlayer = _muzik[ad]
		var cal := acik and muzik_acik and ad == _muzik_hedef
		var hedef: float = MUZIK_DB[ad] if cal else -60.0
		p.volume_db = lerpf(p.volume_db, hedef, 1.0 - exp(-(1.2 if cal else 2.0) * dt))
		if cal and not p.playing:
			p.volume_db = -40.0
			p.play()
		elif not cal and p.playing and p.volume_db < -50.0:
			p.stop()


func _kare(t: float, f: float) -> float:
	return 1.0 if fmod(t * f, 1.0) < 0.5 else -1.0


func _gurultu() -> float:
	return randf_range(-1.0, 1.0)


func _zarf(t: float, sure: float) -> float:
	return clampf(minf(t / 0.01, 1.0) * (1.0 - t / sure), 0.0, 1.0)


func _uret(sure: float, f: Callable) -> AudioStreamWAV:
	var n := int(sure * ORAN)
	var veri := PackedByteArray()
	veri.resize(n * 2)
	for i in n:
		veri.encode_s16(i * 2, int(clampf(f.call(float(i) / ORAN), -1.0, 1.0) * 30000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = ORAN
	s.data = veri
	return s


func cal(ad: String, perde: float = 1.0, db: float = 0.0) -> void:
	if not acik or not _sesler.has(ad):
		return
	var p: AudioStreamPlayer = _havuz[_sira]
	_sira = (_sira + 1) % _havuz.size()
	var ses_: Variant = _sesler[ad]
	p.stream = (ses_ as Array).pick_random() if ses_ is Array else ses_
	p.pitch_scale = perde * randf_range(0.94, 1.06)
	p.volume_db = db
	p.play()


## Her kare: mağara, damla ve ocak ateşinin düzeyi; ocağa yaklaşan yaratık için kalp atışı.
func surekli(d: Dunya, dt: float, calsin: bool) -> void:
	var acik_mi := acik and calsin and d != null
	var hedef := {"magara": 0.0, "damla": 0.0, "ates": 0.0}
	if acik_mi:
		hedef["magara"] = 0.4 if d.gece else 0.0
		hedef["damla"] = 0.15 if d.gece else 0.6
		for o: Dictionary in d.oyuncular:
			hedef["ates"] = maxf(hedef["ates"], 1.0 - (o["p"] as Vector2).distance_to(d.ocak_merkez()) / 9.0)
	for ad: String in _ortam:
		var k: Dictionary = _ortam[ad]
		var c: AudioStreamPlayer = k["c"]
		k["g"] = move_toward(float(k["g"]), hedef[ad], dt / 1.5)
		if float(k["g"]) <= 0.01:
			if c.playing:
				c.stop()
			continue
		if not c.playing:
			c.play()
		c.volume_db = linear_to_db(float(k["g"]))
	if not acik_mi:
		return
	var en := INF
	for y: Dictionary in d.yaratiklar:
		en = minf(en, (y["p"] as Vector2).distance_to(d.ocak_merkez()))
	_kalp_t -= dt
	if en < 10.0 and _kalp_t <= 0.0:
		_kalp_t = lerpf(0.45, 1.1, en / 10.0)
		cal("kalp", 1.0, lerpf(0.0, -10.0, en / 10.0))
