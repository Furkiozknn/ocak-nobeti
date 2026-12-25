# Ocak Nöbeti

*English:* free browser game, [play it here](https://furkiozknn.github.io/ocak-nobeti/). The menu has a Türkçe/English button.

Gündüz kaz, gece ocağı koru. Ama dikkat: kazdığın tünel gece yaratıkların yolu olur.
Tek kişi ya da aynı klavyede iki kişi (biri kazıcı, biri bekçi).

A side-view dig-and-defend game for the browser: mine stone, coal, iron and crystal by day, then hold
the hearth through the night. The twist: every tunnel you dig becomes a road for the creatures, and the
game draws that road on screen before nightfall. Fill tunnels, plant spikes and towers on the path, and
survive six nights. Solo or two players on one keyboard. Made with Godot 4.7; Turkish and English.

**Oyna / Play:** https://furkiozknn.github.io/ocak-nobeti/ · [itch.io](https://furkiozknn.itch.io/ocak-nobeti)

![Ocak Nöbeti](yayin-gorsel/afis.png)

## Nasıl oynanır

- **Gündüz** (ilk gün 55, sonra 109 sn): yandan kesit madende kaz; taş, kömür, demir ve kristal topla. Ocakta kazmayı, küreği ve ocak zırhını yükselt ya da ocağı onar.
- **Gece** (55 sn): yaratıklar derindeki üç mağaradan çıkıp ocağa yürür.
- Tünelin bir mağaraya değerse sürüngenler o tünelden doğrudan ocağa koşar; yol turkuaz kesik çizgiyle görünür.
- Kemirgenler ve dev kayayı kemirerek yol açar; bu yol akşamüstü kızıl çizgiyle önceden gösterilir.
- 3. geceden sonra yarasalar gelir: kazığın üstünden uçar, fener ışığında çok yavaşlar.
- Düz aşağı inen tünel otoyol olur. Dolgu yolu keser ya da uzatır; kazık ve kule yolun üstüne kurulur.
- 6 geceyi atlatırsan kazanırsın. Ocağın canı biterse kaybedersin.

| Yapı | Bedel | Etki |
|---|---|---|
| Dolgu | 2 taş | Tüneli kapatır |
| Duvar | 3 taş, 1 demir | Kemirgen dolguyu 1,4 sn'de, duvarı 8 sn'de deler |
| Kazık | 2 taş, 1 demir | Üstünden geçeni yaralar |
| Fener | 2 kömür | Aydınlatır, yaratık yavaşlar |
| Kıvılcım kulesi | 3 demir, 2 kömür | Yakındakine ateş eder |
| Barut fıçısı | 3 kömür, 1 taş | Yaratıklar yanından geçerken patlatırsın: yakındakileri vurur, tüneli çökertir, yakındaki fıçıları da tutuşturur |
| Kapı (közle açılır) | 2 taş, 2 demir | Sen geçersin, yaratık geçemez; kemirgen kemirir |
| Yem (közle açılır) | 1 taş, 2 kömür | Yaratıklar durup yer |
| Matkap (közle açılır) | 3 demir, 2 kömür | Baktığın yöne kendi kazar |

**Market:** her nöbet köz bırakır (atlatılan gece, yenilen yaratık, zafer). Köz menüdeki ya da oyun sonundaki markette harcanır.
Standart ürünler (taş, kömür, demir, kristal, kiler, uzun fitil, ateş tuğlası, sıcak çorba) ve oyuna özel ürünler (kapı, yem ve matkap planı,
sıkı barut, bakır bobin, köyün horozu, son kor, baretler, yeşil alev) var. Her ürünün seviye kilidi ve alım sınırı bulunur; gerçek para yoktur. Dört kademe var: Standart, Nadir, Altın ve yalnız başarıyla açılan Efsane.

Patlama sana da zarar verir. Çöken tünel sabah yeniden kazılır.

Zorluk: Normal ya da Kolay. Kolayda her üç yaratıktan biri gelmez ve ocak daha az hasar alır.

## Kontroller

| Eylem | Kazıcı | Bekçi |
|---|---|---|
| Yürü ve kaz | W A S D | Yön tuşları |
| Vur | Boşluk ya da F | Enter |
| Yapı seç | Q | Sağ Shift |
| Yapı kur | E | Sağ Ctrl |
| Fıçıyı patlat (gece) | R ya da ekrandaki düğme | Sağ Alt |
| Ocak yükseltmesi (kazma, kürek, zırh, onarım) | 1 / 2 / 3 / 4 ya da panele tıkla | |
| Duraklat | Esc | |

Tek kişilik oyunda iki tuş takımı da aynı karakteri oynatır.

## Yerelde çalıştırma

Godot 4.7 ile:

```
godot --path .
```

Testler: `godot --headless --path . -s res://testler/calistir.gd`

## Yapı

- `mantik/`: oyun kuralları (girdiden ve görüntüden bağımsız, testlenebilir)
- `gorunum/`: sahne çizimi, arayüz, ses, renk paleti
- `testler/`: mantık testleri ve oyuncu profili benzetimi
- `DURUM.md`: durum

Görseller kodla üretilir, seslerin çoğu gerçek kayıttır. Müzik: Abstraction (Tallbeard Studios), [FREE Music Loop Bundle](https://tallbeard.itch.io/music-loop-bundle), CC0; bkz. `muzik/KAYNAK.txt`.

## Bilinen eksikler

Prototip. Tuş atama ve oyun kolu desteği yok. İçerik az: 5 yaratık, 9 yapı.
Normal zorlukta hiç yapı kurmayan oyuncu kaybeder; Kolay bunun için var.
İlk açılışta yaklaşık 40 MB indirilir. Gerçek oyuncuyla, sesle denenmedi. Telefonda ekran tuşları var; yalnız telefon benzetiminde denendi.

## Sürüm

- `v0.13.3`: ilk gece yaratıklar ocağa daha çabuk gelir ama yarım vurur, gece artık boş beklemeyle geçmez. Kırılmayan kayaya bastırınca çevresinden kazman gerektiği yazar. İlk gece ocaktan uzaktaysan geri dönmen ve nasıl vuracağın söylenir.
- `v0.13.2`: nöbet biter bitmez duraklatıp yeniden başlatınca ya da menüye dönünce ödül artık iki kez yazılmaz. Bayılma uyarısı ne olacağını tam söyler, İngilizcede Türkçe kalan köz uyarıları çevrildi.
- `v0.13.0`: ilk gün 55 saniyeye indi, ilk gece ilk dakikada gelir; sonraki günler biraz uzadı, toplam kazı süresi aynı.
- `v0.13.1`: telefonda geri tuşuyla durdurunca menüye ilk dokunuş kaybolmaz.
- `v0.12.1`: nöbeti yarıda bırakınca da köz ve puan yazılır; duraklatma ekranı kaç köz alacağını söyler. Hiç kazmadan ve savunmadan bekleyen nöbet köz vermez. Android uygulaması hazırlandı.
- `v0.12.0`: marketteki ürünler dört kademeye ayrıldı: Standart, Nadir, Altın ve Efsane. İki yeni Efsane ürün közle alınmaz, başarıyla açılır: ilk zaferde kristal baret, üçüncü zaferde ocağı mor alevle yakan yıldız tozu. Aldıkların ve közün durur.
- `v0.11.0`: market açıldı: 18 ürün, seviye kilidi ve alım sınırı var, közle alınır. Yeni: son kor, köyün horozu, bakır bobin, sıkı barut, sıcak çorba, baretler ve yeşil alev. Nöbetçi odasında aldıkların ve közün durur.
- `v0.10.0`: gerçek ses kayıtları: kayaya vuran kazma, damlayan su ve gece mağara uğultusu, ocağın ateşi, ok atan kule, yaratık sesleri, barut patlaması ve yükseltmede örs.
- `v0.9.0`: kısa ara sahneler: köyün son ateşi, mağaraya açılan ilk yol, altıncı gece ve nöbetin iki sonu. Dokunuş ya da tuş hemen geçer; girişi menüdeki Hikâye düğmesi yeniden oynatır.
- `v0.8.0`: yeni görünüm: dokulu toprak ve kaya, yuvarlak tünel kenarları, kayada kesilen fener ışığı, yeniden çizilmiş madenciler, yaratıklar, ocak ve gökyüzü. Telefon ve tablette belirgin biçimde daha akıcı.
- `v0.7.0`: kazma, kırılan taş, tahta ve dolgu sesleri hazır ses kaydı. Menüdeki sürüm yazısına dokununca hazır varlıkların kaynakları açılır.
- `v0.6.4`: tablette akıcılık: yapılar, yaratıklar, gökyüzü ve toprak toplu çiziliyor. Yavaş aygıtta çözünürlük kendiliğinden iner (Görüntü: Otomatik / Net / Hafif). Dik tutunca uyarı oyunu durdurur ve oyuna girmeyi engellemez, Android geri tuşu duraklatır, menüde sürüm yazar.
- `v0.6.3`: İngilizce kazanma başlığı panele sığıyor.
- `v0.6.2`: telefonda bütün yapılar dokunarak seçiliyor; telefonda dokunmatik anlatım ve yerleşim, İngilizce arayüzde kalan Türkçeler, ses düzeyi dengesi.
- `v0.6.1`: itch.io tam ekran düğmesi sağ alttaki ses ve paylaş düğmelerini örtmüyor.
- `v0.6.0`: Nöbetçi odası: geceler ve yenilen yaratıklar köz bırakır, közle kalıcı kolaylıklar ve üç yeni yapı (kapı, yem, matkap) açılır. Yeni yaratık kabarcık ölünce yakındaki yapıları eritir. Yapı çubuğuna tıklanabilir.
- `v0.5.0`: İngilizce arayüz (menüdeki düğme), genel ses seviyesi ve oyun sonunda skor paylaşma.
- `v0.4.0`: telefon ve tablette ekran tuşları (yön çubuğu, düğmeler, duraklatma).
- `v0.1.0`: ilk oynanabilir prototip ve tarayıcı (web) sürümü.
- `v0.2.0`: yarasa (kazığı aşar, fenerde yavaşlar), taş duvar, ocak zırhı (3 düzey, düzey başına ocağa gelen hasar %15 az) ve kodla üretilmiş gündüz/gece müziği; ses düğmesi Açık / Müziksiz / Kapalı.
- `v0.3.1`: iki kişilik ekranda yapı kutularındaki bedel rakamı artık kesilmiyor.
- `v0.3.0`: barut fıçısı (uzaktan patlatılır, tüneli çökertir, zincirleme tutuşur) ve yeni gündüz/gece müziği.

## Lisans

MIT. Bkz. [LICENSE](LICENSE).

Kazı sesleri: Polar_34, [Material Sound Effects](https://polar-34.itch.io/material-sound-effects), CC0. Ayrıntı: `ses/KAYNAK.txt`.

Öteki sesler (ayrıntı `ses/KAYNAK.txt`): yaralanma Dillon Becker, [Super Dialogue Audio Pack](https://dillonbecker.itch.io/sdap), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/); ok The Soundrack, [Archery Sound Pack](https://thesoundrack.itch.io/archery-sound-pack), CC BY 4.0; mağara ve ateş Nox Sound, [Essentials Series](https://nox-sound-design.itch.io/essentials-series-sfx-nox-sound), CC0; yaratık ve patlama rubberduck, [80 CC0 creature SFX](https://opengameart.org/content/80-cc0-creature-sfx) ve [25 CC0 bang](https://opengameart.org/content/25-cc0-bang-firework-sfx), CC0; taş, metal, savurma Ci, [400 Sounds Pack](https://ci.itch.io/400-sounds-pack), CC0; kazma ve kalp Freesound kayıtları, CC0. Kayıtlar kesildi ve seviyeleri eşitlendi.
