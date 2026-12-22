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
const GUNDUZ := 100.0
const GECE := 55.0
const GECE_SAYISI := 6 # 6. geceyi atlatınca kazanılır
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

# Nöbetçi odası: köz her nöbetin sonunda kazanılır, alınanlar bütün nöbetlerde kalır.
const ODA := [
	{"id": "kapi", "ad": "Kapı planı", "koz": 4, "not": "Yeni yapı: sen geçersin, yaratık geçemez"},
	{"id": "yem", "ad": "Yem tarifi", "koz": 5, "not": "Yeni yapı: yaratıklar durup yer, vurmaya vakit kalır"},
	{"id": "matkap", "ad": "Matkap planı", "koz": 7, "not": "Yeni yapı: baktığın yöne kendi kazar"},
	{"id": "kiler", "ad": "Kiler", "koz": 3, "not": "Her nöbete 5 taş, 3 kömür, 1 demirle başlarsın"},
	{"id": "tugla", "ad": "Ateş tuğlası", "koz": 6, "not": "Ocağın canı 100 yerine 125"},
	{"id": "lamba", "ad": "Uzun fitil", "koz": 4, "not": "Baret fenerin daha uzağı aydınlatır"},
]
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
