class_name Veri
## Bütün sayılar tek yerde. Mantık birimi: hücre (1 hücre = 32 px).

const HUCRE := 32.0
const EN := 40
const BOY := 46
const YUZEY := 3 # bu satır ve altı yer altı; 2. satır yüzey yolu, 0-1 gökyüzü (geçilmez)
const OCAK := Vector2i(20, 2) # savunulan ocak (yüzeyde)

# Karolar
enum { BOS, TOPRAK, TAS, KOMUR, DEMIR, KRISTAL, KAYA, DOLGU, DUVAR }
const KAZI_SURE := {TOPRAK: 0.3, TAS: 0.8, KOMUR: 0.55, DEMIR: 0.95, KRISTAL: 1.5, DOLGU: 0.4, DUVAR: 1.0}
const KAZI_VERIR := {TAS: "tas", KOMUR: "komur", DEMIR: "demir", KRISTAL: "kristal", DOLGU: "tas", DUVAR: "tas"}
const KEMIR_SURE := {TOPRAK: 1.4, DOLGU: 1.4, TAS: 3.5, KOMUR: 3.0, DEMIR: 4.0, KRISTAL: 5.0, DUVAR: 8.0}

# Zaman
const GUNDUZ := 109.0
const ILK_GUNDUZ := 55.0 # ilk gün kısa: oyuncu geceyi ilk dakikada görür (altı günün toplamı yine 600 sn)
const GECE := 55.0
const GECE_SAYISI := 6 # 6. geceyi atlatınca kazanılır
const ILK_GECE_ACELE := 2.6 # ilk gece yaratıklar ocağa yaklaşana kadar bu kat hızlı gelir ve kemirir: oyuncu geceyi beklemesin
const ILK_GECE_HASAR := 0.5 # erken geldikleri için ilk gece ocağa yarım vururlar; altı gecenin zorluğu aynı kalır
const ACELE_BITIS := 8.0 # ocağa bu kadar hücre kalınca olağan hıza iner
const KAYA_UYARI := 0.35 # kırılmayan kayaya bu kadar bastırınca söylenir
const DOGUS_SPAWN := 25.0 # gecenin ilk bu kadar saniyesinde yaratık çıkar

# Oyuncu
const HIZ := 4.6 # hücre/s
const GOVDE := 0.34 # yarı genişlik (hücre)
const CAN := 5
const BAYGIN_SURE := 5.0
const VURUS_ARA := 0.4
const VURUS_MENZIL := 1.3
const UZAK_SINIR := 12.0 # iki oyuncu en çok bu kadar hücre uzaklaşabilir (ortak kamera)

# Ocak
const OCAK_CAN := 100.0

# Yapılar (tünel hücresine kurulur)
const YAPILAR := [
	{"id": "dolgu", "ad": "Dolgu", "gerek": {"tas": 2}, "not": "Tüneli kapatır, yol değişir"},
	{"id": "duvar", "ad": "Duvar", "gerek": {"tas": 3, "demir": 1}, "not": "Kemirgen zor deler, yolunu çevirir"},
	{"id": "kazik", "ad": "Kazık", "gerek": {"tas": 2, "demir": 1}, "not": "Üstünden geçen yaralanır"},
	{"id": "fener", "ad": "Fener", "gerek": {"komur": 2}, "not": "Aydınlatır, yaratık yavaşlar"},
	{"id": "kule", "ad": "Kıvılcım kulesi", "gerek": {"demir": 3, "komur": 2}, "not": "Yakındakine ateş eder"},
	{"id": "barut", "ad": "Barut fıçısı", "gerek": {"komur": 3, "tas": 1}, "not": "Yaratık yanındayken patlat: tünel çöker"},
	{"id": "kapi", "ad": "Kapı", "gerek": {"tas": 2, "demir": 2}, "not": "Sen geçersin, yaratık geçemez; kemirgen kemirir", "kilit": true},
	{"id": "yem", "ad": "Yem", "gerek": {"tas": 1, "komur": 2}, "not": "Üstünden geçen yaratık durup yer", "kilit": true},
	{"id": "matkap", "ad": "Matkap", "gerek": {"demir": 3, "komur": 2}, "not": "Baktığın yöne kendi kazar, cevheri toplar", "kilit": true},
]
const KAPI_KEMIR := 5.0 # kapının kemirilme süresi (dev daha hızlı)
const YEM_OMUR := 16.0 # yemin yaratık-saniyesi: 4 yaratığı 4 sn oyalar
const YEM_R := 0.75
const MATKAP_ARA := 1.6
const MATKAP_UZUN := 9 # en çok bu kadar hücre kazar

# Market: köz her nöbetin sonunda kazanılır. "tek" olanlar bir sonraki nöbette harcanır, ötekiler kalıcıdır.
const MARKET := [
	{"id": "heybe", "ad": "Taş heybesi", "acik": "Nöbete 6 taş fazla ile başlarsın.", "fiyat": 1, "sev": 1, "sinir": 2, "tek": true},
	{"id": "cuval", "ad": "Kömür çuvalı", "acik": "Nöbete 5 kömür fazla ile başlarsın.", "fiyat": 1, "sev": 1, "sinir": 2, "tek": true},
	{"id": "kiler", "ad": "Kiler", "acik": "Kalıcı: her nöbete 5 taş, 3 kömür, 1 demirle başlarsın.", "fiyat": 3, "sev": 1, "sinir": 1},
	{"id": "kulce", "ad": "Demir külçe", "acik": "Nöbete 4 demir fazla ile başlarsın.", "fiyat": 2, "sev": 2, "sinir": 2, "tek": true},
	{"id": "lamba", "ad": "Uzun fitil", "acik": "Kalıcı: baret fenerin daha uzağı aydınlatır.", "fiyat": 4, "sev": 2, "sinir": 1},
	{"id": "tugla", "ad": "Ateş tuğlası", "acik": "Kalıcı: her kademe ocağın canını 25 artırır.", "fiyat": [6, 10], "sev": [2, 5], "sinir": 2},
	{"id": "kese", "ad": "Kristal kesesi", "acik": "Nöbete 1 kristal ile başlarsın.", "fiyat": 3, "sev": 3, "sinir": 2, "tek": true},
	{"id": "corba", "ad": "Sıcak çorba", "acik": "Kalıcı: bayılınca 5 yerine 3 saniyede ayağa kalkarsın.", "fiyat": 6, "sev": 3, "sinir": 1},
	{"id": "kapi", "ad": "Kapı planı", "acik": "Yeni yapı: sen geçersin, yaratık geçemez.", "fiyat": 4, "sev": 1, "sinir": 1, "ozel": true, "kd": "n"},
	{"id": "yem", "ad": "Yem tarifi", "acik": "Yeni yapı: yaratıklar durup yer, vurmaya vakit kalır.", "fiyat": 5, "sev": 2, "sinir": 1, "ozel": true, "kd": "n"},
	{"id": "baret_mavi", "ad": "Mavi baret", "acik": "Görünüş: kazıcı mavi baret takar.", "fiyat": 8, "sev": 2, "sinir": 1, "ozel": true, "kd": "n", "grup": "baret"},
	{"id": "matkap", "ad": "Matkap planı", "acik": "Yeni yapı: baktığın yöne kendi kazar. 2. kademede 9 yerine 14 hücre.", "fiyat": [7, 9], "sev": [3, 5], "sinir": 2, "ozel": true, "kd": "n"},
	{"id": "alev_yesil", "ad": "Bakır tozu", "acik": "Görünüş: ocak yeşil alevle yanar.", "fiyat": 10, "sev": 3, "sinir": 1, "ozel": true, "kd": "n", "grup": "alev"},
	{"id": "sikibarut", "ad": "Sıkı barut", "acik": "Kalıcı: barut fıçısı yarı yarıya daha güçlü patlar.", "fiyat": 9, "sev": 4, "sinir": 1, "ozel": true, "kd": "n"},
	{"id": "baret_yosun", "ad": "Yosun baret", "acik": "Görünüş: kazıcı yeşil baret takar.", "fiyat": 8, "sev": 4, "sinir": 1, "ozel": true, "kd": "n", "grup": "baret"},
	{"id": "bobin", "ad": "Bakır bobin", "acik": "Kalıcı: kıvılcım kulesi dörtte bir daha uzağa yetişir.", "fiyat": 9, "sev": 5, "sinir": 1, "ozel": true, "kd": "n"},
	{"id": "horoz", "ad": "Köyün horozu", "acik": "Kalıcı: erken öter, her gece 5 saniye kısalır.", "fiyat": 12, "sev": 6, "sinir": 1, "ozel": true, "kd": "a"},
	{"id": "kor", "ad": "Son kor", "acik": "Kalıcı: sönen ocak nöbette bir kez 30 canla yeniden tutuşur.", "fiyat": 16, "sev": 7, "sinir": 1, "ozel": true, "kd": "a"},
	{"id": "baret_kristal", "ad": "Kristal baret", "acik": "Görünüş: kazıcının baretinden mor kristaller çıkar.", "fiyat": 0, "sev": 1, "sinir": 1, "ozel": true, "grup": "baret", "kd": "e", "kosul": "Bir nöbeti zaferle bitir"},
	{"id": "alev_yildiz", "ad": "Yıldız tozu", "acik": "Görünüş: ocak mor alevle yanar.", "fiyat": 0, "sev": 1, "sinir": 1, "ozel": true, "grup": "alev", "kd": "e", "kosul": "3 kez zafer kazan"},
]
const EFSANE_ZAFER := {"baret_kristal": 1, "alev_yildiz": 3} # efsane ürün -> gereken zafer
const MARKET_ESIK := [25, 80, 180, 320, 500, 750, 1050] # 2-8. seviye için gereken puan
const PUAN_GECE := 10 # atlatılan gece; yenilen her yaratık 1 puan
const PUAN_ZAFER := 30
const TUGLA_CAN := 25.0
const CORBA_SURE := 3.0
const MATKAP_UZUN_2 := 14
const SIKI_BARUT := 1.5
const BOBIN_MENZIL := 1.25
const HOROZ_SN := 5.0
const KOR_CAN := 30.0


## v0.10 ve öncesinin kaydı: "oda" listesi markete taşınır, seviye puanı o güne kadar kazanılan közden çıkarılır.
static func kayit_tasi(k: Dictionary) -> void:
	if not k.has("koz"): # köz yokken oynayanlar geçmiş başarıları için alır
		k["koz"] = int(k.get("en_iyi_gece", 0)) + 3 * int(k.get("zafer", 0))
	var harcanan := 0
	if k.get("oda") is Array:
		var al: Dictionary = k["al"] if k.get("al") is Dictionary else {}
		for u: Dictionary in MARKET:
			if u["id"] in k["oda"]:
				al[u["id"]] = maxi(1, int(al.get(u["id"], 0)))
				harcanan += int(u["fiyat"][0] if u["fiyat"] is Array else u["fiyat"])
		k["al"] = al
		k.erase("oda")
	if not k.has("puan"):
		k["puan"] = PUAN_GECE * (int(k["koz"]) + harcanan)


const KAZIK_HASAR := 1.0
const KAZIK_ARA := 0.5
const KAZIK_OMUR := 14
const FENER_R := 3.5
const FENER_YAVAS := 0.5
const KULE_MENZIL := 4.5
const KULE_ARA := 0.9
# Barut fıçısı: uzaktan patlatılır, yakındaki yaratıkları yaralar ve tüneli çökertir (açık yol kapanır).
const BARUT_R := 2.6 # hasar yarıçapı (hücre)
const BARUT_COKME := 1.6 # bu yarıçaptaki tünel hücreleri toprakla dolar
const BARUT_HASAR := 7.0
const BARUT_FITIL := 0.45

# Yükseltmeler (ocakta)
const YUKSELTMELER := [
	{"id": "kazma", "ad": "Kazma", "seviye": [{"demir": 2}, {"demir": 4, "komur": 2}, {"demir": 5, "kristal": 1}], "not": "Kazı hızı"},
	{"id": "silah", "ad": "Kürek", "seviye": [{"demir": 2, "komur": 1}, {"kristal": 2}, {"kristal": 3, "demir": 2}], "not": "Vuruş gücü"},
	{"id": "zirh", "ad": "Ocak zırhı", "seviye": [{"tas": 4, "komur": 2}, {"demir": 3, "kristal": 1}, {"demir": 3, "kristal": 2}], "not": "Ocağa gelen hasar düzey başına %15 azalır"},
	{"id": "onar", "ad": "Ocağı onar", "seviye": [{"komur": 3, "tas": 3}], "not": "+25 ocak canı; her onarım pahalanır, gece yapılmaz"},
]

# Yaratıklar
const YARATIK := {
	"surungen": {"can": 3.0, "hiz": 1.9, "hasar": 12.0, "kemirir": false, "r": 0.3},
	"kemirgen": {"can": 5.0, "hiz": 1.2, "hasar": 15.0, "kemirir": true, "r": 0.32},
	"dev": {"can": 40.0, "hiz": 0.75, "hasar": 40.0, "kemirir": true, "r": 0.45},
	# Yarasa: açık tünelden uçar, kazığın üstünden geçer; fener ışığında çok yavaşlar.
	# Kabarcık: ağır yürür, ölünce patlar ve yakınındaki yapıları eritir. Uzakta indir.
	"kabarcik": {"can": 6.0, "hiz": 1.0, "hasar": 18.0, "kemirir": false, "r": 0.36},
	"yarasa": {"can": 2.0, "hiz": 3.0, "hasar": 8.0, "kemirir": false, "r": 0.25, "ucar": true, "fener": 0.3},
}
const KABARCIK_R := 1.7
const OYUNCU_HASAR_ARA := 0.8
const SILAH_ARTIS := 0.6 # kürek düzeyi başına vuruş gücü artışı
const ZIRH_AZALT := 0.15 # ocak zırhı düzeyi başına hasar azalması
