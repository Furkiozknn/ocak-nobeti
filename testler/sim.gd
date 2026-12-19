extends SceneTree
## Botlarla tam oyun: godot --headless --path . -s res://testler/sim.gd -- [tohum] [kişi]


static func oyna(tohum: int, kisi: int, cesaret: float, beceri: float, bot_tohum: int, ayrinti := false) -> Dictionary:
	var d := Dunya.new()
	d.kur(tohum, kisi)
	var botlar: Array = []
	for i in kisi:
		var rol := "hepsi" if kisi == 1 else ("kazici" if i == 0 else "bekci")
		botlar.append(Bot.new(rol, cesaret, beceri, bot_tohum * 10 + i))
	var dt := 1.0 / 30.0
	var son_gun := 0
	var ilk_cevher := -1.0
	var sn0 := Time.get_ticks_msec()
	while not d.bitti and d.t < 1500.0:
		if ayrinti and int(d.t * 30.0) % 900 == 0:
			print("  t=%.0f gece=%s yaratık=%d ms=%d" % [d.t, d.gece, d.yaratiklar.size(), Time.get_ticks_msec() - sn0])
		var g: Array = []
		for i in kisi:
			g.append(botlar[i].girdi(d, i, dt))
		d.adim(dt, g)
		for o: Dictionary in d.olaylar:
			if o["tur"] == "kazdi" and o["verir"] in ["komur", "demir", "kristal"] and ilk_cevher < 0.0:
				ilk_cevher = d.t
			if ayrinti and o["tur"] in ["gece", "sabah", "kurdu", "yukseldi", "bayildi", "kaybetti", "kazandi"]:
				print("  %.0f %s %s ocak=%.0f canta=%s" % [d.t, o["tur"], str(o.get("id", o.get("gun", ""))), d.ocak_can, str(d.canta)])
	return {"kazandi": d.kazandi, "gun": d.gun, "t": snappedf(d.t, 1.0), "ocak": snappedf(d.ocak_can, 1.0), "kazilan": d.sayac["kazilan"],
		"oldurulen": d.sayac["oldurulen"], "bayilma": d.sayac["bayilma"], "yapi": d.sayac["yapi"], "ilk_cevher": snappedf(ilk_cevher, 0.1), "yukselt": d.yukselt.duplicate()}


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var tohum := int(a[0]) if a.size() > 0 else 5
	var kisi := int(a[1]) if a.size() > 1 else 1
	var t0 := Time.get_ticks_msec()
	print(oyna(tohum, kisi, 0.8, 0.9, 1, true))
	print("süre ms ", Time.get_ticks_msec() - t0)
	quit()
