class_name Harita
extends RefCounted
## Yer altı ızgarası: karolar, mağara yuvaları, görülen hücreler. Tohumla üretilir.

var karo := PackedByteArray()
var gorulen := PackedByteArray()
var yuvalar: Array = [] # Vector2i: yaratıkların çıktığı mağara merkezleri
var tohum := 0


func uret(t: int) -> void:
	tohum = t
	var rng := RandomNumberGenerator.new()
	rng.seed = t
	var gur := FastNoiseLite.new()
	gur.seed = t
	gur.frequency = 0.09
	var gur2 := FastNoiseLite.new()
	gur2.seed = t + 7
	gur2.frequency = 0.16
	karo.resize(Veri.EN * Veri.BOY)
	gorulen.resize(Veri.EN * Veri.BOY)
	gorulen.fill(0)
	for y in Veri.BOY:
		for x in Veri.EN:
			var k := Veri.BOS
			if y >= Veri.YUZEY:
				var d := y - Veri.YUZEY
				var n := gur.get_noise_2d(x, y)
				var tas_olasilik := clampf(0.05 + d * 0.025, 0.05, 0.75)
				k = Veri.TAS if (n * 0.5 + 0.5) < tas_olasilik else Veri.TOPRAK
				var r := rng.randf()
				if d >= 2 and d <= 26 and r < 0.075:
					k = Veri.KOMUR
				elif d >= 9 and r > 0.93:
					k = Veri.DEMIR
				elif d >= 24 and r > 0.905 and r < 0.93:
					k = Veri.KRISTAL
				if d >= 6 and gur2.get_noise_2d(x, y) > 0.48 - d * 0.004:
					k = Veri.KAYA
			if x == 0 or x == Veri.EN - 1 or y == Veri.BOY - 1:
				k = Veri.KAYA
			karo[_i(x, y)] = k
	# Ocağın altında kısa kuyu.
	for y in range(Veri.YUZEY, Veri.YUZEY + 3):
		karo[_i(Veri.OCAK.x, y)] = Veri.BOS
	# Mağara yuvaları: derinde, birbirinden uzak.
	yuvalar = []
	var adaylar := [Vector2i(rng.randi_range(5, 11), rng.randi_range(22, 27)), Vector2i(rng.randi_range(28, 34), rng.randi_range(28, 33)), Vector2i(rng.randi_range(15, 25), rng.randi_range(37, 41))]
	for m: Vector2i in adaylar:
		yuvalar.append(m)
		var rx := rng.randi_range(2, 3)
		var ry := 2
		for yy in range(m.y - ry - 1, m.y + ry + 2):
			for xx in range(m.x - rx - 1, m.x + rx + 2):
				if not icinde(xx, yy) or xx <= 0 or xx >= Veri.EN - 1 or yy >= Veri.BOY - 1:
					continue
				var dx := float(xx - m.x) / (rx + 0.5)
				var dy := float(yy - m.y) / (ry + 0.5)
				var e := dx * dx + dy * dy
				if e <= 1.0:
					karo[_i(xx, yy)] = Veri.BOS
				elif e <= 2.2 and karo[_i(xx, yy)] == Veri.KAYA:
					karo[_i(xx, yy)] = Veri.TAS # yuva kayayla tamamen kapanmasın
	# Kemirerek ocağa ulaşılabilsin: yuvadan ocağa düz hatta kaya kalmasın.
	for m: Vector2i in yuvalar:
		var a := Vector2(m) + Vector2(0.5, 0.5)
		var b := Vector2(Veri.OCAK.x + 0.5, Veri.YUZEY + 0.5)
		for s in 80:
			var q := a.lerp(b, s / 79.0)
			var c := Vector2i(int(q.x), int(q.y))
			if al(c.x, c.y) == Veri.KAYA and c.x > 0 and c.x < Veri.EN - 1:
				karo[_i(c.x, c.y)] = Veri.TAS


static func _i(x: int, y: int) -> int:
	return y * Veri.EN + x


static func icinde(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < Veri.EN and y < Veri.BOY


func al(x: int, y: int) -> int:
	if not icinde(x, y):
		return Veri.KAYA
	return karo[_i(x, y)]


func koy(x: int, y: int, k: int) -> void:
	if icinde(x, y):
		karo[_i(x, y)] = k


## Oyuncu ve yaratık için katı mı (gökyüzü satırları da geçilmez).
func kati(x: int, y: int) -> bool:
	if y < 2 or not icinde(x, y):
		return true
	return karo[_i(x, y)] != Veri.BOS


func kazilabilir(x: int, y: int) -> bool:
	return y >= Veri.YUZEY and Veri.KAZI_SURE.has(al(x, y))


func gor(merkez: Vector2, r: float) -> void:
	var ri := int(ceil(r))
	var cx := int(merkez.x)
	var cy := int(merkez.y)
	for y in range(cy - ri, cy + ri + 1):
		for x in range(cx - ri, cx + ri + 1):
			if icinde(x, y) and Vector2(x + 0.5, y + 0.5).distance_to(merkez) <= r:
				gorulen[_i(x, y)] = 1


func gordu(x: int, y: int) -> bool:
	return icinde(x, y) and (y < Veri.YUZEY or gorulen[_i(x, y)] == 1)
