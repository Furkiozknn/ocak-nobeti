# Gece Kazısı: rekabet incelemesi (18.12.2026)

## Kaynaklar

- Alt ajan 10 rakibe baktı. Steam puanlarını ve yorum özetlerini okudu (Vaporlens ağırlıkları, 0-1 arası "ne sık geçiyor"; ham sayı değil). Basını da okudu: Shacknews, PC Gamer, Gideon's.
- Steam yorum metinleri ve itch sayfaları botlara kapalıydı, tek tek okunamadı.
- **Tarayıcıda oynama:** ben iki CrazyGames oyununu açtım. Ancak tarayıcı aracı tuşu ya da fareyi basılı tutamadığı için ikisi de yalnız ilk dakikası kadar oynanabildi:
  - **Miner, Dig It All:** ~10 sn yükleme. Tek ekran öğretim: "çekirdeği yok et, basılı tut". Basılı tutma gerektiği için ilerlenemedi.
  - **Cavern: From the Fog:**
    - ~20 sn yükleme, "dokun ve başla".
    - Hemen tek hedef çıkıyor: "Sisi temizlemek için fener yak". Yeşil ok hedefi gösteriyor; üstte "Dalga 1/30" ve para sayacı var.
    - Hareket basılı tuş ya da sürükleme istiyor. İlk fenere varılamadı.
    - Not alınan: ilk 5 saniyede tek, görünür hedef ve okla yön gösterme.
- Hesap açma, indirme, yorum yazma yapılmadı.

## Rakipler

| Oyun | Biçim | Döngü | Ritim | Savunma | Ortak oyun | Puan |
|---|---|---|---|---|---|---|
| Dome Keeper | Steam 9 $ | kaz, kubbeye taşı, yükselt | kazı fazı / dalga zamanlayıcısı | kubbe silahı | yerel co-op | %92-93, ~20 bin |
| Keep Digging | Steam 5 $ | 5000 m in, eşya yap | yok | yok | 8 kişi çevrimiçi | %76 |
| SteamWorld Dig | Steam | kaz, sat, yükselt | yok | yok | yok | %93 |
| Terraria | Steam | kaz, yap, savaş | gün/gece, gece düşman artar | elle duvar ve tuzak | çevrimiçi | %97 |
| Dungeon Warfare | Steam | tuzak kur, yolu uzat | dalga | tuzak + yol düzenleme | yok | %95 |
| Deep Rock Galactic | Steam | kazılabilir mağara, görev | dalgalar | dar nokta kapatma, kule | 1-4 | %97 |
| Super Motherload | Steam | kaz, sat, yakıt | yok | yok | yok | "Çoğunlukla olumlu" |
| Cavern: From the Fog | tarayıcı, ücretsiz | kaz, taret kur | 30 dalga | taret | doğrulanmadı | 8,1 / 5.355 oy |
| Miner's Fury | tarayıcı, ücretsiz | taret, sikke | dalga | taret | doğrulanmadı | 7,0-7,5 |
| Diggerman | Steam | doğrulanmadı | - | - | - | az yorum |

**Boşluk:** yer altı kazmasını, tünel ağının düşman yolu olduğu labirent savunmasıyla birleştiren bir oyun bulunamadı. Dungeon Warfare yol düzenliyor ama kazmıyor. Dome Keeper kazıyor ama tünel savunmayı etkilemiyor.

## Oyuncular ne diyor

**Dome Keeper**

- **Övülen:**

  | Ne | Ağırlık |
  |---|---|
  | Temel döngü | 0,46 |
  | Piksel sanat | 0,28 |
  | Yerel co-op | 0,19 |
  | Kazma-savunma dengesi | 0,13 |

  Co-op en çok konuşulan özellik (0,75).
- **Şikâyetler:**

  | Ne | Ağırlık |
  |---|---|
  | Tekrar ("en verimli yöntem anlaşılınca her koşu aynı") | 0,34 |
  | Az içerik | 0,21 |
  | Çökme | 0,16 |
  | Sığ yükseltmeler (15+ ağacın 3-4'ü işe yarıyor) | - |
  | Yetersiz öğretim (oyuncular wiki'ye bakıyor) | - |

- **Ses:** matkap ve cam kırılması övülüyor, müzik zayıf.

**Keep Digging**

- **Övülen:** arkadaşla oynamak (0,48), tatmin edici kazı (0,43).
- **Şikâyetler:**

  | Ne | Ağırlık |
  |---|---|
  | Performans | 0,74 |
  | 2 saatten kısa | 0,64 |
  | "Düz aşağı kaz dışında her yöntem anlamsız" | 0,34 |

- **İstenen:** rastgele harita (0,40), zorluk (0,37).

## Tasarıma yansıyanlar

1. **Düz aşağı kazmak cezalandırılır.** Kuyunun altına inen düz tünel, mağaraya açılınca yaratıklara otoyol olur. Tünelin şekli stratejik seçimdir. Bu, rakiplerin en büyük şikâyetine (tek optimal yol) doğrudan cevap.
2. **Gecenin yolu önceden görünür.** Akşamüstü, mağaradan ocağa açık yol varsa tünellerde yaratık yolu çizilir. Kemirgenlerin kazacağı yön de gösterilir. Görünmez haksızlık yok.
3. **Rastgele harita:** her oyunda tohumla yeni cevher damarları, kayalar ve mağara yerleri.
4. **Az ama yön değiştiren yapılar:** dolgu (yolu keser ya da uzatır), kazık, fener, kule. Yükseltme yalnız üç tane: kazma, kürek, onarım.
5. **Ortak çanta:** kaynak rekabeti yok. Bekçi, tuzak için kazıcının cevherine bağlı.
6. **Öğretim oyunun içinde:** her an tek satırlık "Sıradaki" ipucu var; ilk cevher ilk 10 saniyede kazılır, ilk gece 100. saniyede gelir.
7. **Kazı geri bildirimi:** çatlama animasyonu, toz, cevher sesi ve küçük sarsıntı.
8. **Hafif teknik:** ızgara, kodla çizim, sınırlı parçacık.
9. **Zorluk seçimi:** Kolay ya da Normal.
10. **Kısa ama tam oyun:** 6 gece, ~15-20 dk. Harita her seferinde değişir.
