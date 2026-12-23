extends SceneTree
## 8 oyuncu profili, her biri 3 haritada (tek kişi), ayrıca iki kişilik ikililer.
## godot --headless --path . -s res://testler/profiller.gd   (AYRINTI=1 ile her oyun yazılır)

const PROFILLER := [
	{"ad": "sıradan", "cesaret": 0.5, "beceri": 0.75, "muhendis": true},
	{"ad": "acemi", "cesaret": 0.95, "beceri": 0.45, "muhendis": false, "tembel": 0.08},
	{"ad": "hırslı", "cesaret": 1.0, "beceri": 0.95, "muhendis": true},
	{"ad": "hikâye", "cesaret": 0.3, "beceri": 0.6, "muhendis": true, "tembel": 0.04},
	{"ad": "keşifçi", "cesaret": 0.9, "beceri": 0.7, "muhendis": true, "kesif": 1.0},
	{"ad": "harcayan", "cesaret": 0.7, "beceri": 0.8, "muhendis": true, "harca": "hemen"},
	{"ad": "idareli", "cesaret": 0.5, "beceri": 0.75, "muhendis": true, "harca": "cimri"},
	{"ad": "yayıncı", "cesaret": 1.0, "beceri": 0.85, "muhendis": false, "duz": 1.0},
]
const YENILIK := ["kazdi_komur", "kazdi_demir", "kazdi_kristal", "kurdu", "yukseldi", "gece", "sabah", "yaratik_surungen",
	"yaratik_kemirgen", "yaratik_dev", "yaratik_yarasa", "oldu", "yol_acildi", "kemirdi", "ocak_vuruldu", "bayildi", "kule", "kazik"]


static func bot_kur(pr: Dictionary, rol: String, tohum: int) -> Bot:
	var b := Bot.new(rol, pr["cesaret"], pr["beceri"], tohum)
	b.muhendis = pr.get("muhendis", true)
	b.kesif = pr.get("kesif", 0.0)
	b.harca = pr.get("harca", "yedek")
	b.duz = pr.get("duz", 0.0)
	b.tembel = pr.get("tembel", 0.0)
	b.barutcu = OS.get_environment("BARUT") == "1" and b.muhendis # BARUT=1: fıçı kullanan botlar
	return b


static func oyna(profiller: Array, tohum: int, kolay := false) -> Dictionary:
	var d := Dunya.new()
	d.kolay = kolay
	d.kur(tohum, profiller.size())
	var botlar: Array = []
	for i in profiller.size():
		var rol := "hepsi" if profiller.size() == 1 else ("kazici" if i == 0 else "bekci")
		botlar.append(bot_kur(profiller[i], rol, tohum * 31 + i))
	var dt := 1.0 / 30.0
	var ilk: Dictionary = {}
	var yol_acti := 0
	while not d.bitti and d.t < 1500.0:
		var g: Array = []
		for i in botlar.size():
			g.append(botlar[i].girdi(d, i, dt))
		d.adim(dt, g)
		for o: Dictionary in d.olaylar:
			var tur: String = o["tur"]
			if tur == "kazdi" and o["verir"] != "":
				tur = "kazdi_" + str(o["verir"])
			elif tur == "yaratik":
				tur = "yaratik_" + str(o["yaratik"])
			elif tur == "kurdu":
				tur = "kurdu_" + str(o["id"])
			if tur == "yol_acildi":
				yol_acti += 1
			if not ilk.has(tur):
				ilk[tur] = d.t
	# En uzun "yeni bir şey olmayan" aralık (ilk karşılaşmalar ve her gece/sabah).
	var anlar: Array = ilk.values()
	for k in range(1, Veri.GECE_SAYISI + 1):
		anlar.append(Veri.ILK_GUNDUZ + Veri.GUNDUZ * (k - 1) + Veri.GECE * (k - 1))
		anlar.append(Veri.ILK_GUNDUZ + Veri.GUNDUZ * (k - 1) + Veri.GECE * k)
	anlar = anlar.filter(func(x: float) -> bool: return x <= d.t)
	anlar.append(0.0)
	anlar.append(d.t)
	anlar.sort()
	var bosluk := 0.0
	for k in range(1, anlar.size()):
		bosluk = maxf(bosluk, float(anlar[k]) - float(anlar[k - 1]))
	var atlatilan := d.gun if d.kazandi else d.gun - 1
	return {"kazandi": d.kazandi, "gece": atlatilan, "ocak": int(d.ocak_can), "kazilan": d.sayac["kazilan"], "yapi": d.sayac["yapi"],
		"oldurulen": d.sayac["oldurulen"], "bayilma": d.sayac["bayilma"], "patlama": d.sayac["patlama"], "yol_acti": yol_acti, "ilk_cevher": snappedf(float(ilk.get("kazdi_komur", ilk.get("kazdi_demir", -1.0))), 0.1),
		"ilk_yapi": snappedf(_ilk_yapi(ilk), 0.1), "bosluk": int(bosluk), "yukselt": int(d.yukselt["kazma"]) + int(d.yukselt["silah"]), "t": int(d.t)}


static func _ilk_yapi(ilk: Dictionary) -> float:
	var en := -1.0
	for k: String in ilk:
		if k.begins_with("kurdu_") and (en < 0.0 or float(ilk[k]) < en):
			en = ilk[k]
	return en


func _init() -> void:
	var ayrinti := OS.get_environment("AYRINTI") == "1"
	var tohumlar := [3, 8, 14]
	var kolay := OS.get_environment("KOLAY") == "1"
	print("Profil         | zafer | ort. gece | ocak | ilk cevher sn | ilk yapı sn | yol açtı | en uzun boşluk sn | yükseltme")
	var suzgec := OS.get_environment("PROFIL").split(",", false)
	if OS.get_environment("IKILI") == "1":
		suzgec = PackedStringArray(["-"]) # yalnız ikililer
	for pr: Dictionary in PROFILLER:
		if not suzgec.is_empty() and not (pr["ad"] in suzgec):
			continue
		var zafer := 0
		var gece := 0.0
		var ocak := 0.0
		var cevher := 0.0
		var yapi := 0.0
		var yol := 0.0
		var bosluk := 0
		var yuk := 0.0
		for t: int in tohumlar:
			var r := oyna([pr], t, kolay)
			if ayrinti:
				print("  ", pr["ad"], " tohum ", t, " ", r)
			zafer += int(r["kazandi"])
			gece += r["gece"]
			ocak += r["ocak"]
			cevher += r["ilk_cevher"]
			yapi += r["ilk_yapi"]
			yol += r["yol_acti"]
			bosluk = maxi(bosluk, r["bosluk"])
			yuk += r["yukselt"]
		var n := float(tohumlar.size())
		print("%-14s | %d/%d   | %.1f       | %3d  | %.1f          | %.0f        | %.1f      | %d               | %.1f" % [pr["ad"], zafer, tohumlar.size(), gece / n, int(ocak / n), cevher / n, yapi / n, yol / n, bosluk, yuk / n])
	# İki kişi: sıradan+sıradan, acemi+hırslı.
	for ikili: Array in ([] if not suzgec.is_empty() and OS.get_environment("IKILI") != "1" else [[0, 0], [1, 2], [7, 3]]):
		var zafer := 0
		var gece := 0.0
		for t: int in tohumlar:
			var r := oyna([PROFILLER[ikili[0]], PROFILLER[ikili[1]]], t, kolay)
			if ayrinti:
				print("  ikili ", PROFILLER[ikili[0]]["ad"], "+", PROFILLER[ikili[1]]["ad"], " ", r)
			zafer += int(r["kazandi"])
			gece += r["gece"]
		print("İki kişi %s + %s: zafer %d/3, ort. gece %.1f" % [PROFILLER[ikili[0]]["ad"], PROFILLER[ikili[1]]["ad"], zafer, gece / 3.0])
	quit()
