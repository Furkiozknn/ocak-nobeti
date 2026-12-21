# Ocak Nöbeti: değerlendirme (19.12.2026)

**Genel not: 7 / 10 (0.2; 0.1'de 6,5).** Özgün kural gerçekten oyunu belirliyor: tünel ve tuzak kuranlar kazanıyor, düz aşağı kazan kaybediyor. Görünüş ayırt edici. 0.2 en büyük iki eksiği kapattı: müzik ve içerik çeşidi (yarasa, duvar, ocak zırhı). Kalan eksik: gecelerin birbirine benzemesi.

## 0.2'de ne değişti (19.12.2026)

| Ekleme | Ne yapar | Neden bu |
|---|---|---|
| Yarasa (3. geceden) | Açık tünelden hızlı uçar, kazığın üstünden geçer, fener ışığında ×0,3 hıza düşer | 0.1'de kazık yığmak her geceyi çözüyordu; artık fener ve kule de gerekiyor |
| Duvar (3 taş, 1 demir) | Tüneli kapatır; kemirgen 8 sn'de deler (dolgu 1,4 sn) | Kızıl kemirme yolunu yönlendirmenin yolu; dolgu yalnız açık yolu kesiyordu |
| Ocak zırhı (3 düzey) | Ocağa gelen hasar düzey başına %15 azalır | Demir ve kristale ikinci bir harcama yeri; ilk düzey demirsiz, kule ile yarışmasın |
| Müzik | Kodla üretilmiş iki kısık döngü: gündüz la minör pentatonik (76 vuruş), gece re minör nabız (92 vuruş) | Kare başına 2,5 ms dilimlerle üretilir, açılışta takılma yok; ses düğmesi Açık / Müziksiz / Kapalı |

**Denge (0.2 son ölçüm, tek kişi, Normal):**

| | Ölçüm |
|---|---|
| Yapı kuran 5 profil | 3/3 |
| Acemi | 0/3 |
| İdareli | 0/3 |
| Yayıncı | 3/3 |
| Kolayda acemi, idareli, yayıncı | 3/3, 3/3, 3/3 |
| İki kişi sıradan+sıradan | 3/3 |
| İki kişi acemi+hırslı | 3/3 |
| İki kişi yayıncı+hikâye | 2/3 |

İlk 0.2 denemesinde iki kişilik ikililer 1/3'e düşmüştü. Nedeni: yarasa sayısı 2-5 arasındaydı ve zırh, kuleyle aynı demiri tüketiyordu. Düzeltme:
- Yarasa sayısı geceye göre 1, 2, 3, 4'e indi.
- Zırhın ilk düzeyi taş ve kömüre çevrildi.

**fps (960x540, dikey eşitleme kapalı, 3. gece):**
- Tek kişi: ort. 225, en kötü %1 130.
- İki kişi: ort. 150, en kötü %1 97.
- Dikey eşitleme açıkken bu makinede ekran tazeleme hızı ~24-26 Hz göründü, kare hızı o sınırda kaldı. Bu, oyunun değil ekran ayarının sınırı: her şey gizliyken de aynı.

**Testler:**
- Mantık 100/100 (0.2 için 7 yeni denetim).
- Tıklama testi 18/18; 1280x720 ve 640x360'ta.

## 1. Rakiplerle karşılaştırma

| | Ocak Nöbeti | Dome Keeper | Keep Digging | Dungeon Warfare | Cavern: From the Fog |
|---|---|---|---|---|---|
| Döngü | gündüz kaz, gece ocağı koru | kaz, kubbeye taşı, dalgayı karşıla | in, eşya yap | tuzak kur, yolu uzat | kaz, taret kur |
| Tünelin anlamı | **gecenin yolu**; savunmanın kendisi | yok (yalnız kaynağa erişim) | yok | yol var, kazı yok | yok |
| Gecenin önceden görünmesi | turkuaz/kızıl yol çizgisi | dalga sayacı | - | yol görünür | dalga sayacı |
| Ortak oyun | aynı klavyede kazıcı + bekçi | yerel co-op | 8 kişi çevrimiçi | yok | yok |
| Süre | 15-20 dk tek koşu, her seferinde yeni harita | 1-2 saat koşu | <2 saat toplam | bölümler | 30 dalga |
| Bedel | ücretsiz, tarayıcı | 9 $ | 5 $ | 10 $ | ücretsiz |

**Öne çıktığımız:** rakiplerin en büyük şikâyeti olan "tek doğru yol" (Dome Keeper'da tekrar 0,34, Keep Digging'de "düz aşağı kaz" 0,34) bizde cezalandırılıyor. Düz aşağı kazan yayıncı profili Normal'de 3 oyunun 1'ini kazandı.
**Geride kaldığımız:**
- Yükseltme derinliği (Dome Keeper'da 15+ ağaç, bizde 3 kalem).
- Müzik.
- Yaratık çeşidi.
- Dome Keeper'ın piksel sanat kalitesi.

## 2. Sekiz oyuncu profili

Bot ölçümü, tek kişi, 3 harita (tohum 3, 8, 14), Normal.

| Profil | Bot ayarı | Zafer | Ort. gece | Bitişte ocak |
|---|---|---|---|---|
| Sıradan | orta cesaret ve beceri, tuzak kurar | 3/3 | 6,0 | 100 |
| Acemi | yapı kurmaz, beceri 0,45, oyalanır | 0/3 | 4,3 | 0 |
| Hırslı | mağaranın dibine kadar kazar, beceri 0,95 | 3/3 | 6,0 | 100 |
| Hikâye | temkinli, mağaradan uzak durur, yavaş | 3/3 | 6,0 | 100 |
| Keşifçi | karanlığa merakla kazar | 3/3 | 6,0 | 100 |
| Harcayan | eline geçeni hemen harcar | 3/3 | 6,0 | 100 |
| İdareli | biriktirir, yalnız dolgu, kürek almaz | 0/3 | 4,7 | 0 |
| Yayıncı | gösteri için kuyudan düz aşağı iner, yapı kurmaz | 1/3 | 5,3 | 9 |

**İki kişi** (kazıcı + bekçi): sıradan+sıradan, acemi+hırslı ve yayıncı+hikâye ikililerinin hepsi 3/3. İş bölümü acemiyi taşıyor; Dome Keeper'da övülen co-op hissi bu.

**Kolay** zorlukta zayıf profiller:

| Profil | Zafer | Bitişte ocak |
|---|---|---|
| Acemi | 2/3 | 26 |
| İdareli | 3/3 | 50 |
| Yayıncı | 3/3 | 48 |

Bu yüzden menüde zorluk seçimi var ve kayıtta saklanıyor.

**Tüm profillerde ortak:**
- **İlk cevher:** ~1,8 sn. Kuyunun dibinde kömür var, ilk 10 sn hedefi tutuyor.
- **Yeni bir şey olmayan en uzun aralık:** 100 sn. Aralık 2. günün gündüzü. 2 dakika kuralı tutuyor.
- **İlk gece:** 100. saniyede.

**Profil yorumları:**
- **Sıradan:** "Sıradaki" ipucu satırı kazık ve dolguyu ilk gün öğretiyor; ilk yapı ~84. saniyede.
- **Acemi:** yapı kurmayan oyuncu 4.-5. gecede kaybediyor. İpucu satırı akşamüstü "kuyuya kazık kur" diyor; gerçek bir acemi bunu okursa kurtulur. Normal biraz sert, Kolay doğru yer.
- **Hırslı:** kristal için mağaraların dibine iniyor, 14 yol açıyor ama kazık ve kuleyle kapatıyor. En zengin oyun.
- **Hikâye:** anlatı yok. Gün/gece başlıkları, uyuyan yaratıkların göz kırpışı ve "mağaraya yol açtın" anları atmosferi taşıyor. Hikâye arayan için zayıf nokta.
- **Keşifçi:** her harita tohumla yeni. Karanlık sis gerçekten keşif hissi veriyor, mağaralar ilk kez görülünce gözler parlıyor.
- **Harcayan:** hemen harcamak burada cezalandırılmıyor, çünkü kaynak bol. Ek kalem olmadığından ikinci yarıda harcayacak bir şey kalmıyor.
- **İdareli / ücretsiz oynayan:** oyunda para yok, her şey ücretsiz. "Biriktiren" oyuncu tuzaksız kaybediyor; ders oyun içinde açık.
- **Yayıncı:** düz kuyu, mağaraya otoyol açıyor ve gecede ocak dakikalar içinde düşüyor. Bu, izlenebilir bir "aa!" anı. Turkuaz yol çizgisi ekranda net okunuyor.

## 2b. Varsayımsal harcama (oyunda satın alma yok)

Ücretli bir sürüm olsaydı kim neye öderdi:
- **Harcayan, hırslı:** kozmetik baret ve fener renkleri, ek yaratık setleri. Dome Keeper'da ek karakterlerin ücretli olması öfke yaratmış (0,13); karakter ve mod kilitli satılmamalı.
- **Keşifçi:** yeni maden katmanları (lav, buz) içeren ek paket, 2-3 $.
- **Sıradan, iki kişi oynayanlar:** tek seferlik 3-5 $ "tam sürüm": daha uzun 10 gecelik kip, günlük tohum.
- **İdareli, acemi:** ödemez. Reklam ya da enerji sistemi bu türde döngüyü bozar (zamanlayıcı baskısı zaten oyunun kendisi).

**Öneri:** ücretsiz tarayıcı sürümü. Para kazanılacaksa tek seferlik destek ya da kozmetik; oynanışı satma.

## 3. İlk ve son ölçüm

| Ölçüm | İlk | Son | Ne değişti |
|---|---|---|---|
| Profil zaferi (tek kişi, 24 oyun) | 24/24; acemi ve yayıncı da 3/3 | 16/24; acemi 0/3, idareli 0/3, yayıncı 1/3 | Bkz. aşağıdaki "Denge değişiklikleri" |
| Bot planı süresi | 857 ms | 0,5 ms | heap'li Dijkstra yerine kovalı (Dial) arama ve erken durma |
| Kemirme alanı hesabı | 100 ms | 4 ms | aynı yöntem, indeksli düz döngü |
| fps, 960x540, tek kişi | 23 | ~70 (en kötü %1 ~40-50) | katmanlı çizim: karo parçaları önbellekte, ışık 40x46 dokuda çarpma karışımıyla, arayüz 30 Hz |
| fps, 960x540, iki kişi geç oyun | 23 | ~52 (en kötü %1 ~38) | aynı |
| Bot takılması | 2. günden sonra dolgunun içine gömülüyordu | yok | dolgu yalnız gövde taşmayan hücreye; gömülen dışarı kayar |
| 640x360 okunurluk | düğme yazıları taşıyor, küçük yazılar ~8 px | düğme yazısı sığdırılıyor, 22 px altı yazılar ×1,35 | küçük pencere kipi |

**Denge değişiklikleri:**
- Yaratık sayısı ve hasarı arttı.
- Kürek gücü düzey başına ×0,6.
- Bot becerisi gerçek tepki gecikmesi ve ıska oldu.
- Onarım her seferinde pahalanıyor (+2 kömür, +2 taş), +25 can veriyor, gece yapılamıyor.

## 4. Testler

- `testler/calistir.gd`: 93/93. İçinde tek ve iki kişilik iki tam bot oyunu (6 gece) var.
- Tıklama testi: 18/18. Gerçek girdi olaylarıyla 1280x720 ve 640x360'ta denendi. Kapsadıkları:
  - Menü, zorluk
  - Kazma, seçme, kurma, yükseltme
  - Duraklatma
  - İki kişide tuşların ayrılığı (Sağ Shift dahil)
  - Oyun sonu, yeniden başlatma
- **Ekran denetimi:** menü, oyun ve son paneli 960x540 ve 640x360'ta tek ve iki kişi kipinde. Taşma yok.

## 5. Sıradaki iyileştirmeler

1. Müzik: gündüz sakin, gece gerilimli; kodla üretilebilir.
2. Gece çeşidi: bazı gecelerde tek mağaradan yığın saldırı, bazılarında yüzeyden gelen sürüngenler.
3. Yükseltmeye yön değiştiren kalemler: kazık onarma, fener menzili, kemirmeyi yavaşlatan "sert dolgu".
4. Acemi için ilk gece öncesi kısa, oynanan bir öğretici an: "turkuaz çizgiyi dolguyla kes".
