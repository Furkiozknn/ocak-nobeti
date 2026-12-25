# Ocak Nöbeti: durum

**Çalışma adı:** Gece Kazısı (21). **Son ad:** Ocak Nöbeti. **Sürüm:** 0.12.1 (23.12.2026: kazanç düzeltmesi ve Android).
**Ad kontrolü (19.12.2026, web araması):** "Ocak Nöbeti" adında yayımlanmış bir oyun yok. Benzer adlı olanlar ilgisiz:
- "Ocak": Steam'de sıra tabanlı zindan oyunu.
- "Gece Nöbeti": Cinevva'da tarayıcı oyunu.

## Oyun

- **Gündüz** (ilk gün 55, sonra 109 sn): yandan kesit madende kaz.
  - Taş, kömür, demir ve kristal topla.
  - Ocakta kazmayı, küreği yükselt ya da ocağı onar.
- **Gece** (55 sn): yaratıklar derindeki üç mağaradan çıkıp ocağa yürür.
  - Sürüngen açık tünelden koşar; kemirgen ve dev kayayı kemirir.
  - **Yarasa** (0.2, 3. geceden): açık tünelden hızla uçar, kazığın üstünden geçer, fener ışığında çok yavaşlar.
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
| Duvar (0.2) | 3 taş, 1 demir | Tüneli kapatır; kemirgen dolguyu 1,4 sn'de, duvarı 8 sn'de deler, bu yüzden kızıl yol duvarın çevresinden dolaşır |
| Kazık | 2 taş, 1 demir | Üstünden geçeni yaralar |
| Fener | 2 kömür | Aydınlatır, yaratık yavaşlar |
| Kıvılcım kulesi | 3 demir, 2 kömür | Yakındakine ateş eder |
| Barut fıçısı (0.3) | 3 kömür, 1 taş | R (bekçi: Sağ Alt) ya da düğmeyle patlar; 2,6 hücrede 7 hasar, oyuncuya 2; 1,6 hücredeki tünel toprakla dolar, yakın fıçı zincirleme tutuşur. Yanında yaratık yoksa patlamaz. Mağara içi ve kuyu ağzı çökmez |

### İki kişi (aynı klavye)

- **Kazıcı:** WASD ile yürür ve kazar, Boşluk vurur, Q seçer, E kurar, R fıçı patlatır.
- **Bekçi:** yön tuşları, Enter vurur, Sağ Shift seçer, Sağ Ctrl kurar, Sağ Alt fıçı patlatır. Bekçi daha yavaş kazar.
- Çanta ortaktır. Ocak yükseltmesi 1-4 tuşlarıyla ya da panele tıklayarak alınır: kazma, kürek, ocak zırhı (0.2; düzey başına ocağa gelen hasar %15 azalır), onarım.
- **Müzik** (0.3): gündüz ve gece için birer döngü, Abstraction, CC0 (`muzik/KAYNAK.txt`); kodla üretilen müziğin yerini aldı. Menüdeki ses düğmesi Açık / Müziksiz / Kapalı arasında döner.

**Tek kişi:** iki takımın tuşları da çalışır. Gece daha az yaratık gelir (×0,7).

**Zorluk:** Normal ya da Kolay. Kolayda her üç yaratıktan biri gelmez ve ocağa hasar ×0,7.

**Ara sahneler (0.9):** köy ve ocak (giriş; ilk tek kişilik nöbette bir kez, sonra menüde Hikâye), mağaraya açılan ilk yol, altıncı gece ve ilk yenilgi (birer kez), zafer (her seferinde). Kod `gorunum/ara_sahneler.gd`, bant ve yazı `gorunum/ara_sahne.gd`; kamera `sahne.cekim`, ek çizim `sahne.ek`, ışık `sahne.ek_isik`. Dokunma ya da tuş geçer; bayraklı otomatik koşularda oynamaz.

**Görsel yön:** kömür karası yer altı, kehribar fener ışığı. Görülmemiş yer simsiyahtır. Yaratıklar karanlıkta yalnız turkuaz gözleriyle görünür. Palet tek yerde: `gorunum/renk.gd`.

## Dosyalar

- `mantik/`: durum ve kurallar, girdiden ayrı.
  - `veri.gd`: bütün sayılar.
  - `harita.gd`: tohumla üretim, sis.
  - `dunya.gd`: `adim(dt, girdiler)`, yol alanları, yaratıklar.
  - `bot.gd`: kazıcı, bekçi ve tek kişilik bot; profil ayarları.
- `gorunum/`:
  - `sahne.gd`: katmanlı çizim. Karo parçaları önbellekli, ışık 40x46 dokuda çarpma karışımıyla, parlayanlar üstte.
  - `arayuz.gd`, `ses.gd` (çoğu gerçek kayıt, müzik), `renk.gd`.
- `ana.gd`:
  - Girdi, olay → ses ve görüntü, kayıt (`user://ocak_nobeti_kayit.json`).
  - Otomasyon bayrakları: `--ekran`, `--mod`, `--sn`, `--kisi`, `--tohum`, `--temiz`, `--zoom`, `--olc`, `--boyut`, `--gizle`, `--tikla`, `--ikon`, `--ocak_kamera`, `--elle` (bot `--sn` saniyeye kadar oynar, sonrası klavyeyle).
- `testler/`: `calistir.gd` (mantık + iki tam bot oyunu), `sim.gd` (tek oyun), `profiller.gd` (8 profil).

## Çalıştırma

- Testler: `godot --headless --path . -s res://testler/calistir.gd`
- Tıklama testi (pencere açar): `godot --path . -- --tikla`
- Profiller: `godot --headless --path . -s res://testler/profiller.gd` (ayrıntı `AYRINTI=1`, Kolay `KOLAY=1`, süzgeç `PROFIL=acemi,yayıncı`)

## Ölçümler ve testler (19.12.2026)

- **Mantık testleri:** 113/113 (22.12; `HIZLI=1` bot oyunlarını atlar). İçinde tek ve iki kişilik birer tam bot oyunu var.
- **Tıklama testi:** 20/20 (22.12, 1280x720); 0.2'de 18/18, hem 1280x720 hem 640x360.
- **Profiller (0.2, Normal, tek kişi, 3 harita):**
  - Yapı kuran 5 profil 3/3; acemi 0/3, idareli 0/3, yayıncı 3/3.
  - Kolayda acemi, idareli ve yayıncı 3/3.
  - İki kişilik ikililer: 3/3, 3/3, 2/3.
- **Fıçı dengesi (0.3, `BARUT=1`):** sıradan 3/3, idareli 0/3 (ort. 3,3 gece; fıçısız 3,7). Fıçı kolay zafer getirmiyor, botlar az kullanıyor.
- **fps (960x540, `--olc` dikey eşitlemeyi kapatır):** 0.2, 3. gece: tek kişi ort. 225, iki kişi ort. 150 (en kötü %1 130 / 97).
- **Ekran denetimi:** menü, oyun ve son paneli 960x540 ve 640x360'ta, tek ve iki kişide sığıyor. Pencere 460 px'ten alçaksa küçük yazılar büyür, düğme yazısı düğmeye sığdırılır.

## Çevrim içi nasıl eklenir (iki satır)

1. Durum zaten girdiden ayrı ve her oyuncunun girdisi küçük bir sözlük; sunucu-istemci ya da kilit adımlı (lockstep) yapıda yalnız bu girdiler gönderilir. Dünya tohumla üretildiği için harita gönderilmez.
2. Godot'nun WebSocketMultiplayerPeer'i ile tarayıcıda çalışır: bir oyuncu ev sahibi olur, `adim()` yalnız onda koşar, istemcilere 10-15 Hz ile oyuncu/yaratık konumları ve değişen karolar yayınlanır.

## Bilinen eksikler

- Müzik ve efektler kulakla dinlenmedi; yalnız tarayıcıda çaldığı ölçüldü.
- Tuş atama yok.
- Tarayıcı dışa aktarımı ana oturumun işi (`export_presets.cfg` ana oturumda).
- Tarayıcıdaki rakipler yalnız ilk dakikası kadar oynanabildi. Araç tuşu basılı tutamıyor.
- Normal zorlukta yapı kurmayan acemi kaybediyor; Kolay bunun için var.
- Yayın görselleri `yayin-gorsel/` içinde (kapak, ikon, afiş, ekran-1..4).

## Dokunmatik (v0.4.0, 22.12.2026)
- `dokunmatik.gd` dokunuşu klavye tuşuna çevirir; düğmeler `ana.gd`/`main.gd` içindeki `_dokun_duzen` ile seçilir. Üretilen tuşlar `ekran_tusu` meta işareti taşır (cihaz no değiştirilirse InputMap eşleşmez).
- 844x390 ve dik ekran benzetiminde denendi; gerçek telefonda denenmedi.

## Dil, ses, paylaşma (v0.5.0, 22.12.2026)
- dokunmatik.gd ile aynı klasördeki `ortak.gd`, `dil.gd`, `ceviri.gd`. Kodda Türkçe metin anahtardır; yeni metin ekleyince `ceviri` tablosuna İngilizcesi de eklenir (`#` sayı, `{}` herhangi metin, sıra aynı kalmalı).
- Çevrilmemiş metinler: `godot --path . -- --dil=en` kapanırken `EKSIK` satırı yazar.

## Kalıcı ilerleme ve yeni yapılar (v0.6.0, 22.12.2026)
- Köz: atlatılan gece + yenilen/15 + zaferde 3. `Veri.ODA` 6 alım: kapı 4, yem 5, matkap 7, kiler 3, ateş tuğlası 6, uzun fitil 4. Kayıt `koz`, `oda`.
- Kapı: oyuncu geçer, yaratık kemirir. Yem: yaratık durup yer. Matkap: baktığın yöne 9 hücreye kadar kazar. Kabarcık 4. geceden sonra gelir.
- Denge botla: yapı kuran 5 profil ve yayıncı 3/3, acemi ve idareli 0/3 (öncekiyle aynı). `--oda` bütün planları açar.

## v0.6.2 (22.12.2026)
- Telefonda bütün yapılar dokunarak seçiliyor; telefonda dokunmatik anlatım ve yerleşim, İngilizce arayüzde kalan Türkçeler, ses düzeyi dengesi.
- Dokunmatikte ayrı metin: çeviri tablosunda `DOKUNMA`. Paylaşma düğmesi tıklanarak denendi.

## v0.6.3 (22.12.2026)
- İngilizce kazanma başlığı panele sığıyor.

## v0.6.4 (22.12.2026)
- Tablette akıcılık: yapılar, yaratıklar, gökyüzü ve toprak toplu çiziliyor. Yavaş aygıtta çözünürlük kendiliğinden iner (Görüntü: Otomatik / Net / Hafif). Dik tutunca uyarı oyunu durdurur ve oyuna girmeyi engellemez, Android geri tuşu duraklatır, menüde sürüm yazar.

## v0.7.0 (23.12.2026)
- Kazma, kırılan taş, tahta ve dolgu sesleri hazır ses kaydı. Menüdeki sürüm yazısına dokununca hazır varlıkların kaynakları açılır.

## Görünüm mimarisi (v0.8.0)
- Maden tek dörtgen: `gorunum/maden.gdshader`. Hücre türü ve doluluk 40x46'lık veri dokularından okunur, kazınca yalnız ilgili pikseller değişir (`sahne._maden_yenile`). Dokular `doku/` içinde, kodla üretildi.
- Işık: `gorunum/isik.gdshader`. Baret feneri kayada kesilir; ocak, fener ve gün ışığı küçük dokuda, yalnız değişince hesaplanır (`_isik_guncelle`).
- Gösterge yalnız içeriği değişince çizilir (`arayuz._hud_imza`). Eskiden çubuk sürüklenirken her karede 15-20 ms alıyordu. Tablet (Galaxy Tab A7), kazarken: 22'den 49 kare/sn'ye.

## v0.8.0 (23.12.2026)
- Yeni görünüm: dokulu toprak ve kaya, yuvarlak tünel kenarları, kayada kesilen fener ışığı, yeniden çizilmiş madenciler, yaratıklar, ocak ve gökyüzü. Telefon ve tablette belirgin biçimde daha akıcı.

## v0.9.0 (23.12.2026)
- Kısa ara sahneler: köyün son ateşi, mağaraya açılan ilk yol, altıncı gece ve nöbetin iki sonu. Dokunuş ya da tuş hemen geçer; girişi menüdeki Hikâye düğmesi yeniden oynatır.

## v0.10.0 (23.12.2026): gerçek sesler

- `ses/` 28 yeni OGG (~410 KB), kaynak `ses/KAYNAK.txt`. `surekli()` üç ortam döngüsünü yönetir (gece mağara, gündüz damla, ocağa yakınken ateş). Kodla kalanlar: cevher, kristal, yetmez, gece, sabah, bayılma, yükselme, bitiş tınıları.
- `cal()` dizi verilen sesten her seferinde birini seçer. Sesli kayıtla düzeylere bakıldı; kulakla dinlenmedi.

## v0.11.0 (23.12.2026): market
- "Nöbetçi odası" kalktı, yerine ortak `gorunum/market.gd` geldi (bütün Godot oyunlarında aynı dosya). Ürünler `Veri.MARKET`, eşikler `Veri.MARKET_ESIK`.
- Para köz (`kayit["koz"]`, yeri değişmedi). Seviye puanı `kayit["puan"]`: gece 10, yaratık 1, zafer 30. Alınanlar `kayit["al"]`, takılanlar `kayit["sec"]`.
- Eski kayıt `Veri.kayit_tasi` ile taşınır: `oda` listesi `al` olur, puan o güne kadar kazanılan közden hesaplanır.
- Tek seferlikler (`"tek"`) nöbet başlarken çantadan düşer; kalıcılar `Dunya.kalici` ile gelir, etkisi `guc(id)` ile okunur. İki kişide ikisine de işler (aynı takım).
- Deneme: `--mod=market [--sekme=1]` ekran görüntüsü, `--dolu` bütün ürünlerle oyun.
- Bot (beceri 0,45; 8 harita): ürünsüz 7, bütün ürünlerle 8 kurtuluş; nöbet başına yaklaşık 12 köz ve 145 puan.

## v0.12.0 (23.12.2026): market kademeleri
- Ürün alanları `kd` ("n", "a", "e"; yoksa Standart) ve `kosul`. Efsane: `ana._basari(id)`, gereken zafer sayısı `Veri.EFSANE_ZAFER`. Yeni açılan efsane nöbet sonunda "Markette yeni" satırına da yazılır.
- Eski ürün kimlikleri, fiyatlar ve kilitler değişmedi; eski zaferler sayılır, eski kayıt aynen açılır.
- Kristal baret ve mor alev yalnız görünüştür.

## v0.12.1 (23.12.2026): kazanç düzeltmesi ve Android
- Karakter testinin iki bulgusu düzeltildi: duraklatmadan "Menü" ya da "Yeniden başla" kazancı siliyordu (`_kazanci_yaz` artık her yolda çağrılır); Kolay'da hiçbir şey yapmadan 3 köz geliyordu (`_bos_nobet`).
- Android: `ortak.gd` geri tuşu (ana menüde çıkar, başka yerde Esc), arkaya atılınca duraklatma, paylaşma menüsü, "Görüntü" ayarı, gizlilik metni. Paket betiği `D:\Claude Code\android\godot-yap.py` (`--dene` hızlı deneme APK'sı); izin yok, satış kodu yok. Kullanılmayan dosya bulunmadı.
- Paket adı `io.github.furkiozknn.ocaknobeti`. Uygulamada iki kişi (klavye ister) ve Çıkış yok.
- Telefon düzeltmeleri (altı oyunda ortak): geri ve ses tuşları klavye sayılmaz (`klavye()`; yoksa ekran düğmeleri kalkıyordu), kaynaklar penceresini açan dokunuş onu kapatmaz.
- Galaxy Tab A7: gündüz ve gece tam çözünürlükte 60 kare/sn; dokunmatik, geri tuşu, arkaya atma ve çıkış denendi.

## v0.13.0 (23.12.2026)
- İlk gün 55 saniyeye indi, ilk gece ilk dakikada gelir; sonraki günler biraz uzadı, toplam kazı süresi aynı.
- Android paketi v0.13.0 (sürüm kodu 1, 24.12.2026) tablette eski paketin üstüne kuruldu, kayıt korundu; koşu, geri tuşu, ana ekrandan dönüş, ekran kapanması, zorla kapatma ve uçak kipinde açılış denendi, hata yok. APK 75,2 MB, AAB 54,1 MB. Mağaza metni ve görüntüleri `D:\Claude Code\android\ocak-nobeti\magaza` içinde, betik `magaza.mjs`.

## v0.13.1 (24.12.2026): kaybolan ilk dokunuş
- Hata (tablette görüldü): oyunu parmakla başlatıp geri tuşuyla durdurunca "Devam"a ilk dokunuş kayboluyordu. Menü parmak basınca çalışıyor, oyun başlayınca `dokunmatik.gd` fare taklidini parmak kalkmadan kapatıyordu; motor o parmağı hep basılı sanıyordu.
- Düzeltme: ortak `gorunum/dokunmatik.gd`'nin Kıyıya Vuranlar 0.12.4 ve Kopmasın 0.10.5'teki hâli kopyalandı. Taklit, basılan parmak kalkana kadar açık kalır.
- Test: `--tikla` "geri tuşundan sonra Devam ilk dokunuşta sürdürdü" (21/21; eski dosyayla kalıyor).

## v0.13.2 (25.12.2026)
- Nöbet biter bitmez duraklatıp yeniden başlatınca ya da menüye dönünce ödül artık iki kez yazılmaz. Bayılma uyarısı ne olacağını tam söyler, İngilizcede Türkçe kalan köz uyarıları çevrildi.

## İlk dakika (25.12.2026, v0.13.3 ile yayında)
- İlk gece yaratıklar ocağa 8 hücre kalana kadar 2,6 kat hızlı gelir ve kemirir (`acele`, `Veri.ILK_GECE_ACELE`). Sebep: gece 55. saniyede başlıyordu ama ilk yaratık ortalama gecenin 37. saniyesinde görünüyor, 40 haritanın 8'inde hiç görünmüyordu. Şimdi ortalama 20, en geç 30.
- Erken geldikleri için ilk gece ocağa yarım vururlar (`ILK_GECE_HASAR`). Profiller (Normal ve Kolay) eskiyle aynı düzeyde.
- Kırılmayan kayaya bastırınca "Bu kaya kırılmaz, çevresinden kaz." (`kaya` olayı); acemi 40 haritanın 34'ünde böyle bir kayaya takılıyordu.
- İlk gece ocaktan uzaktaysan ipucu satırı geri dönmeni ve nasıl vuracağını söyler.

## v0.13.3 (25.12.2026)
- İlk gece yaratıklar ocağa daha çabuk gelir ama yarım vurur, gece artık boş beklemeyle geçmez. Kırılmayan kayaya bastırınca çevresinden kazman gerektiği yazar. İlk gece ocaktan uzaktaysan geri dönmen ve nasıl vuracağın söylenir.

## Sonraki güncelleme (liste, 24.12.2026)

23.12.2026 karakter testi ve telefon boyu denemesinden kalanlar. Hiçbiri oyunu bozmuyor; işe başlarken önce hâlâ geçerli mi bak.

- Ortak `market.gd` eski sürüm: sahip olunan ürünün sonraki kademesi kilitliyse ürün sönük ve "Kilitli" görünüyor. Yenisi `issiz-ada/gorunum/market.gd`.
- Web menüsünde 960x540'ta "v0.13.0 · kaynaklar" satırı başlığın sonuna değiyor.
- Seçili kurulabilir şeyin (Dolgu, Fener, Kıvılcım, Barut) altında tek cümlelik açıklama.
- Uyarı bandı açık panelin ve ocak kutusunun üstüne geliyor: altına taşınsın.
- Bütün yaratıklar ölünce "sabahı çağır"; nöbet sonunda sıradaki market hedefi.
- Kapı planı "3 gece atlat" gibi bir başarıyla da gelsin; Market düğmesi hep aynı renkte kalsın.
- Telefonda yazılar küçük (13-21 birim, yaklaşık 7-10 dp).
