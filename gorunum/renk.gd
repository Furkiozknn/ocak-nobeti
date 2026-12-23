class_name Renk
## Bütün renkler tek yerde. Yön: kömür karası yer altı, kehribar fener ışığı;
## ışığın dışı simsiyah, yaratıklar karanlıkta yalnız turkuaz gözleriyle görünür.

const KARA := Color(0.035, 0.03, 0.04) # görülmemiş karanlık
const MUREKKEP := Color(0.07, 0.06, 0.07)
const ISIK := Color(1.0, 0.72, 0.36) # kehribar fener ışığı
const ISIK_SICAK := Color(1.0, 0.55, 0.2)

# Karolar (tam ışıkta)
const TUNEL := Color(0.17, 0.13, 0.12) # kazılmış tünelin arka duvarı
const TUNEL_DESEN := Color(0.13, 0.1, 0.09)
const TOPRAK := Color(0.42, 0.3, 0.22)
const TOPRAK_DESEN := Color(0.33, 0.23, 0.17)
const TAS := Color(0.43, 0.42, 0.45)
const TAS_DESEN := Color(0.32, 0.31, 0.35)
const KOMUR := Color(0.09, 0.08, 0.1)
const KOMUR_PARLAK := Color(0.42, 0.4, 0.48)
const DEMIR := Color(0.86, 0.45, 0.2)
const KRISTAL := Color(0.86, 0.45, 1.0)
const KAYA := Color(0.17, 0.15, 0.18)
const KAYA_KENAR := Color(0.26, 0.24, 0.28)
const DOLGU := Color(0.55, 0.47, 0.38)
const DOLGU_DERZ := Color(0.36, 0.3, 0.24)
const DUVAR := Color(0.42, 0.44, 0.5)
const DUVAR_DERZ := Color(0.22, 0.23, 0.28)

# Gökyüzü
const GUN_UST := Color(0.55, 0.62, 0.7)
const GUN_ALT := Color(0.85, 0.78, 0.62)
const AKSAM_UST := Color(0.3, 0.2, 0.32)
const AKSAM_ALT := Color(0.95, 0.5, 0.22)
const GECE_UST := Color(0.03, 0.04, 0.09)
const GECE_ALT := Color(0.09, 0.1, 0.18)
const DAG := Color(0.2, 0.17, 0.2)
const YUZEY := Color(0.3, 0.24, 0.2)
const CIMEN := Color(0.36, 0.4, 0.24)
const AHSAP := Color(0.5, 0.33, 0.2)
const AHSAP_KOYU := Color(0.32, 0.2, 0.12)

# Ocak
const OCAK_TAS := Color(0.38, 0.33, 0.32)
const ATES := Color(1.0, 0.6, 0.15)
const ATES_UC := Color(1.0, 0.9, 0.5)

# Oyuncular: kazıcı kehribar baretli, bekçi kızıl baretli
const OYUNCU: Array[Color] = [Color(0.98, 0.72, 0.2), Color(0.88, 0.25, 0.22)]
const OYUNCU_AD: Array[String] = ["Kazıcı", "Bekçi"]
const BARET: Dictionary = {"baret_mavi": Color(0.33, 0.55, 0.95), "baret_yosun": Color(0.45, 0.72, 0.36), "baret_kristal": Color(0.36, 0.26, 0.52)} # marketten: kazıcı
const ALEV: Dictionary = {"": [ATES, ATES_UC], "alev_yesil": [Color(0.2, 0.82, 0.36), Color(0.78, 1.0, 0.62)], "alev_yildiz": [Color(0.62, 0.28, 1.0), Color(0.97, 0.86, 1.0)]}
const TULUM := Color(0.28, 0.32, 0.42)
const TEN := Color(0.86, 0.66, 0.5)

# Yaratıklar
const GOZ := Color(0.25, 1.0, 0.88) # turkuaz göz
const YARATIK := Color(0.1, 0.09, 0.12)
const YARATIK_KENAR := Color(0.24, 0.28, 0.3)
const YOL := Color(0.25, 1.0, 0.88, 0.75) # gece yolu çizgisi
const KEMIR_YOL := Color(1.0, 0.35, 0.3, 0.8)

# Yapılar
const KAZIK := Color(0.72, 0.72, 0.76)
const FENER := Color(1.0, 0.8, 0.4)
const KULE := Color(0.5, 0.52, 0.58)
const ASIT := Color(0.72, 0.95, 0.25) # kabarcığın içi
const KIVILCIM := Color(0.6, 0.95, 1.0)

# Arayüz
const YAZI := Color(0.97, 0.93, 0.84)
const SOLUK := Color(0.7, 0.66, 0.6)
const PANEL := Color(0.09, 0.08, 0.09, 0.92)
const PANEL_KENAR := Color(1.0, 0.72, 0.36)
const IYI := Color(0.5, 0.88, 0.45)
const KOTU := Color(0.95, 0.33, 0.27)
const TOZ := Color(0.62, 0.52, 0.42)
const CANTA: Dictionary = {"tas": Color(0.62, 0.62, 0.66), "komur": Color(0.3, 0.28, 0.34), "demir": Color(0.92, 0.5, 0.24), "kristal": Color(0.86, 0.45, 1.0)}
const CANTA_AD: Dictionary = {"tas": "Taş", "komur": "Kömür", "demir": "Demir", "kristal": "Kristal"}
