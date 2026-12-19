# Ocak Nöbeti: durum

**Çalışma adı:** Gece Kazısı (21). **Son ad:** Ocak Nöbeti.
**Ad kontrolü (19.12.2026, web araması):** "Ocak Nöbeti" adında yayımlanmış bir oyun yok. Benzer adlı olanlar ilgisiz:
- "Ocak": Steam'de sıra tabanlı zindan oyunu.
- "Gece Nöbeti": Cinevva'da tarayıcı oyunu.

## Oyun

- **Gündüz** (100 sn): yandan kesit madende kaz.
  - Taş, kömür, demir ve kristal topla.
  - Ocakta kazmayı, küreği yükselt ya da ocağı onar.
- **Gece** (55 sn): yaratıklar derindeki üç mağaradan çıkıp ocağa yürür.
- **Kazan / kaybet:** 6 geceyi atlatırsan kazanırsın. Ocağın canı biterse kaybedersin.

### Özgün kural

**Kazdığın tüneller gece yaratıkların yoludur.**
- Bir tünel bir mağaraya değerse, sürüngenler o tünelden doğrudan ocağa koşar.
  - Ekranda turkuaz kesik çizgi çıkar ve "Bir mağaraya yol açtın!" uyarısı gelir.
- Kemirgenler ve dev, kayayı kemirerek en ucuz yolu açar.
  - Bu yol akşamüstü kızıl çizgiyle önceden gösterilir.
- Nereyi kazdığın savunmanı belirler:
  - Düz aşağı inen tünel otoyol olur.
  - Dolgu, yolu keser ya da uzatır.
  - Kazık ve kule yolun üstüne kurulur.

### Yapılar

| Yapı | Bedel | Etki |
|---|---|---|
| Dolgu | 2 taş | Tüneli kapatır |
| Kazık | 2 taş, 1 demir | Üstünden geçeni yaralar |
| Fener | 2 kömür | Aydınlatır, yaratık yavaşlar |
| Kıvılcım kulesi | 3 demir, 2 kömür | Yakındakine ateş eder |

### İki kişi (aynı klavye)

- **Kazıcı:** WASD ile yürür ve kazar, Boşluk vurur, Q seçer, E kurar.
- **Bekçi:** yön tuşları, Enter vurur, Sağ Shift seçer, Sağ Ctrl kurar. Bekçi daha yavaş kazar.
- Çanta ortaktır. Ocak yükseltmesi 1, 2, 3 tuşlarıyla ya da panele tıklayarak alınır.

**Tek kişi:** iki takımın tuşları da çalışır. Gece daha az yaratık gelir (×0,7).

**Zorluk:** Normal ya da Kolay. Kolayda her üç yaratıktan biri gelmez ve ocağa hasar ×0,7.

**Görsel yön:** kömür karası yer altı, kehribar fener ışığı. Görülmemiş yer simsiyahtır. Yaratıklar karanlıkta yalnız turkuaz gözleriyle görünür. Palet tek yerde: `gorunum/renk.gd`.

## Dosyalar

- `mantik/`: durum ve kurallar, girdiden ayrı.
  - `veri.gd`: bütün sayılar.
  - `harita.gd`: tohumla üretim, sis.
  - `dunya.gd`: `adim(dt, girdiler)`, yol alanları, yaratıklar.
  - `bot.gd`: kazıcı, bekçi ve tek kişilik bot; profil ayarları.
- `gorunum/`:
  - `sahne.gd`: katmanlı çizim. Karo parçaları önbellekli, ışık 40x46 dokuda çarpma karışımıyla, parlayanlar üstte.
  - `arayuz.gd`, `ses.gd` (kodla üretilmiş sesler), `renk.gd`.
- `ana.gd`:
  - Girdi, olay → ses ve görüntü, kayıt (`user://ocak_nobeti_kayit.json`).
  - Otomasyon bayrakları: `--ekran`, `--mod`, `--sn`, `--kisi`, `--tohum`, `--temiz`, `--zoom`, `--olc`, `--boyut`, `--gizle`, `--tikla`, `--ikon`, `--ocak_kamera`.
- `testler/`: `calistir.gd` (mantık + iki tam bot oyunu), `sim.gd` (tek oyun), `profiller.gd` (8 profil).

## Çalıştırma

- Testler: `godot --headless --path . -s res://testler/calistir.gd`
- Tıklama testi (pencere açar): `godot --path . -- --tikla`
- Profiller: `godot --headless --path . -s res://testler/profiller.gd` (ayrıntı `AYRINTI=1`, Kolay `KOLAY=1`, süzgeç `PROFIL=acemi,yayıncı`)

## Ölçümler ve testler (19.12.2026)

- **Mantık testleri:** 93/93. İçinde tek ve iki kişilik birer tam bot oyunu var.
- **Tıklama testi:** 18/18, hem 1280x720 hem 640x360.
- **Profiller** (Normal, tek kişi, 3 harita):
  - Yapı kuran 5 profil 3/3 kazanıyor.
  - Acemi 0/3, idareli 0/3, yayıncı 1/3.
  - Kolayda acemi 2/3, idareli 3/3, yayıncı 3/3.
  - İki kişilik üç ikilinin hepsi 3/3.
- **fps (960x540):** tek kişi ~70 (en kötü %1 ~40-50); iki kişide geç oyun ~52 (en kötü %1 ~38).
- **Ekran denetimi:** menü, oyun ve son paneli 960x540 ve 640x360'ta, tek ve iki kişide sığıyor. Pencere 460 px'ten alçaksa küçük yazılar büyür, düğme yazısı düğmeye sığdırılır.
- Ayrıntı ve ilk/son karşılaştırma: DEGERLENDIRME.md.

## Çevrim içi nasıl eklenir (iki satır)

1. Durum zaten girdiden ayrı ve her oyuncunun girdisi küçük bir sözlük; sunucu-istemci ya da kilit adımlı (lockstep) yapıda yalnız bu girdiler gönderilir. Dünya tohumla üretildiği için harita gönderilmez.
2. Godot'nun WebSocketMultiplayerPeer'i ile tarayıcıda çalışır: bir oyuncu ev sahibi olur, `adim()` yalnız onda koşar, istemcilere 10-15 Hz ile oyuncu/yaratık konumları ve değişen karolar yayınlanır.

## Bilinen eksikler

- Müzik yok; yalnız efekt, gece uğultusu ve kalp atışı.
- Tuş atama yok.
- Dokunmatik denetim yok.
- Tarayıcı dışa aktarımı ana oturumun işi (`export_presets.cfg` ana oturumda).
- Tarayıcıdaki rakipler yalnız ilk dakikası kadar oynanabildi. Araç tuşu basılı tutamıyor; ayrıntı REKABET.md'de.
- Normal zorlukta yapı kurmayan acemi kaybediyor; Kolay bunun için var.
- Yayın görselleri `yayin-gorsel/` içinde (kapak, ikon, afiş, ekran-1..4).
