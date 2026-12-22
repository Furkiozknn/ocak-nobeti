extends Node
## Kodla üretilen sesler (iş parçacığı yok): kısa efektler bir kez örneklenir, havuzdan çalınır.
## Gece boyunca alçak bir uğultu, yaratık ocağa yaklaştıkça yükselen kalp atışı.
## Müzik: gündüz ve gece parçası, Abstraction (CC0), bkz. muzik/KAYNAK.txt.

const ORAN := 22050
var acik := true
var _sesler: Dictionary = {}
var _havuz: Array = []
var _sira := 0
var _ugultu: AudioStreamPlayer
var _kalp_t := 0.0
var muzik_acik := true
const MUZIK := {"gun": preload("res://muzik/gunduz.ogg"), "gece": preload("res://muzik/gece.ogg")}
const MUZIK_DB := {"gun": -15.0, "gece": -14.0}
var _muzik: Dictionary = {} # "gun" / "gece" -> AudioStreamPlayer
var _muzik_hedef := "gun"


func _ready() -> void:
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_havuz.append(p)
	_sesler["tik"] = _uret(0.04, func(t: float) -> float: return sin(t * TAU * 900.0) * 0.25 * _zarf(t, 0.04))
	_sesler["kazi"] = _uret(0.09, func(t: float) -> float: return (_gurultu() * 0.5 + sin(t * TAU * 180.0) * 0.3) * exp(-t * 40.0))
	_sesler["kirildi"] = _uret(0.22, func(t: float) -> float: return (_gurultu() * 0.55 + sin(t * TAU * (140.0 - t * 200.0)) * 0.4) * exp(-t * 16.0))
	_sesler["cevher"] = _uret(0.3, func(t: float) -> float:
		var f := 1180.0 if t < 0.08 else 1580.0
		return (sin(t * TAU * f) * 0.3 + sin(t * TAU * f * 2.01) * 0.1) * _zarf(t, 0.3))
	_sesler["kristal"] = _uret(0.5, func(t: float) -> float:
		return (sin(t * TAU * 1760.0) * 0.2 + sin(t * TAU * 2217.0) * 0.15 + sin(t * TAU * 2637.0) * 0.1) * _zarf(t, 0.5))
	_sesler["vurdu"] = _uret(0.14, func(t: float) -> float: return (sin(t * TAU * 110.0) * 0.6 + _gurultu() * 0.35) * exp(-t * 26.0))
	_sesler["savurdu"] = _uret(0.12, func(t: float) -> float: return _gurultu() * 0.22 * sin(t / 0.12 * PI))
	_sesler["kurdu"] = _uret(0.28, func(t: float) -> float: return (sin(t * TAU * 70.0) * 0.5 + _gurultu() * 0.3) * exp(-t * 12.0) + (sin(t * TAU * 660.0) * 0.12 * _zarf(t - 0.12, 0.16) if t > 0.12 else 0.0))
	_sesler["yetmez"] = _uret(0.2, func(t: float) -> float: return _kare(t, 120.0) * 0.14 * _zarf(t, 0.2))
	_sesler["gece"] = _uret(1.8, func(t: float) -> float:
		var f := 98.0 * (1.0 - t * 0.08)
		return (sin(t * TAU * f) * 0.4 + sin(t * TAU * f * 1.5) * 0.15 + _kare(t, f * 0.5) * 0.05) * _zarf(t, 1.8))
	_sesler["sabah"] = _uret(1.2, func(t: float) -> float:
		var notalar := [392.0, 494.0, 587.0, 784.0]
		var f: float = notalar[mini(3, int(t / 0.18))]
		return (sin(t * TAU * f) * 0.26 + sin(t * TAU * f * 2.0) * 0.06) * _zarf(t, 1.2))
	_sesler["yaratik"] = _uret(0.35, func(t: float) -> float: return _gurultu() * 0.18 * _zarf(t, 0.35) * (0.6 + 0.4 * sin(t * 90.0)))
	_sesler["kemirdi"] = _uret(0.25, func(t: float) -> float: return _gurultu() * 0.3 * exp(-t * 10.0) * (0.5 + 0.5 * _kare(t, 30.0)))
	_sesler["ocak"] = _uret(0.5, func(t: float) -> float: return (sin(t * TAU * (60.0 - t * 40.0)) * 0.7 + _gurultu() * 0.4 * exp(-t * 10.0)) * exp(-t * 6.0))
	_sesler["yara"] = _uret(0.18, func(t: float) -> float: return sin(t * TAU * (420.0 - t * 900.0)) * 0.35 * exp(-t * 14.0))
	_sesler["bayildi"] = _uret(0.6, func(t: float) -> float: return sin(t * TAU * (500.0 - t * 600.0)) * 0.3 * _zarf(t, 0.6))
	_sesler["kazik"] = _uret(0.1, func(t: float) -> float: return (_kare(t, 700.0) * 0.12 + _gurultu() * 0.2) * exp(-t * 30.0))
	_sesler["kule"] = _uret(0.16, func(t: float) -> float: return (_gurultu() * 0.3 + sin(t * TAU * (2400.0 - t * 9000.0)) * 0.25) * exp(-t * 18.0))
	_sesler["fitil"] = _uret(0.45, func(t: float) -> float: return _gurultu() * 0.22 * (0.6 + 0.4 * sin(t * 160.0)))
	_sesler["patladi"] = _uret(0.9, func(t: float) -> float: return (sin(t * TAU * (70.0 - t * 40.0)) * 0.8 + _gurultu() * 0.6 * exp(-t * 6.0)) * exp(-t * 4.0))
	_sesler["oldu"] = _uret(0.3, func(t: float) -> float: return (sin(t * TAU * (300.0 - t * 700.0)) * 0.35 + _gurultu() * 0.2) * exp(-t * 9.0))
	_sesler["yol"] = _uret(0.9, func(t: float) -> float: return (sin(t * TAU * 233.0) * 0.25 + sin(t * TAU * 247.0) * 0.25) * _zarf(t, 0.9))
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
	_sesler["kalp"] = _uret(0.3, func(t: float) -> float:
		var v := sin(t * TAU * 55.0) * exp(-t * 30.0)
		if t > 0.14:
			v += sin((t - 0.14) * TAU * 50.0) * exp(-(t - 0.14) * 30.0) * 0.7
		return v * 0.6)
	# Gece uğultusu: döngülü alçak ses.
	var n := ORAN * 2
	var veri := PackedByteArray()
	veri.resize(n * 2)
	for i in n:
		var t := float(i) / ORAN
		var v := sin(t * TAU * 55.0) * 0.4 + sin(t * TAU * 82.5) * 0.25 * (0.5 + 0.5 * sin(t * PI)) + sin(t * TAU * 110.5) * 0.1
		veri.encode_s16(i * 2, int(v * 7000.0))
	var akis := AudioStreamWAV.new()
	akis.format = AudioStreamWAV.FORMAT_16_BITS
	akis.mix_rate = ORAN
	akis.data = veri
	akis.loop_mode = AudioStreamWAV.LOOP_FORWARD
	akis.loop_end = n
	_ugultu = AudioStreamPlayer.new()
	_ugultu.stream = akis
	_ugultu.volume_db = -60.0
	add_child(_ugultu)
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
	p.stream = _sesler[ad]
	p.pitch_scale = perde * randf_range(0.94, 1.06)
	p.volume_db = db
	p.play()


## Her kare: gece uğultusu ve ocağa yaklaşan yaratık için kalp atışı.
func surekli(d: Dunya, dt: float, calsin: bool) -> void:
	if not acik or not calsin or d == null:
		if _ugultu.playing:
			_ugultu.stop()
		return
	if not _ugultu.playing:
		_ugultu.play()
	var hedef := -20.0 if d.gece else -60.0
	_ugultu.volume_db = lerpf(_ugultu.volume_db, hedef, 1.0 - exp(-1.5 * dt))
	var en := INF
	for y: Dictionary in d.yaratiklar:
		en = minf(en, (y["p"] as Vector2).distance_to(d.ocak_merkez()))
	_kalp_t -= dt
	if en < 10.0 and _kalp_t <= 0.0:
		_kalp_t = lerpf(0.45, 1.1, en / 10.0)
		cal("kalp", 1.0, lerpf(0.0, -10.0, en / 10.0))
