# Ocak Nöbeti

Gündüz kaz, gece ocağı koru. Ama dikkat: kazdığın tünel gece yaratıkların yolu olur.
Tek kişi ya da aynı klavyede iki kişi (biri kazıcı, biri bekçi).

A side-view dig-and-defend game for the browser: mine stone, coal, iron and crystal by day, then hold
the hearth through the night. The twist: every tunnel you dig becomes a road for the creatures, and the
game draws that road on screen before nightfall. Fill tunnels, plant spikes and towers on the path, and
survive six nights. Solo or two players on one keyboard. Made with Godot 4.7; the game text is in Turkish.

**Oyna / Play:** https://furkiozknn.github.io/ocak-nobeti/ · [itch.io](https://furkiozknn.itch.io/ocak-nobeti)

![Ocak Nöbeti](yayin-gorsel/afis.png)

## Nasıl oynanır

- **Gündüz** (100 sn): yandan kesit madende kaz; taş, kömür, demir ve kristal topla. Ocakta kazmayı ve küreği yükselt ya da ocağı onar.
- **Gece** (55 sn): yaratıklar derindeki üç mağaradan çıkıp ocağa yürür.
- Tünelin bir mağaraya değerse sürüngenler o tünelden doğrudan ocağa koşar; yol turkuaz kesik çizgiyle görünür.
- Kemirgenler ve dev kayayı kemirerek yol açar; bu yol akşamüstü kızıl çizgiyle önceden gösterilir.
- Düz aşağı inen tünel otoyol olur. Dolgu yolu keser ya da uzatır; kazık ve kule yolun üstüne kurulur.
- 6 geceyi atlatırsan kazanırsın. Ocağın canı biterse kaybedersin.

| Yapı | Bedel | Etki |
|---|---|---|
| Dolgu | 2 taş | Tüneli kapatır |
| Kazık | 2 taş, 1 demir | Üstünden geçeni yaralar |
| Fener | 2 kömür | Aydınlatır, yaratık yavaşlar |
| Kıvılcım kulesi | 3 demir, 2 kömür | Yakındakine ateş eder |

Zorluk: Normal ya da Kolay. Kolayda her üç yaratıktan biri gelmez ve ocak daha az hasar alır.

## Kontroller

| Eylem | Kazıcı | Bekçi |
|---|---|---|
| Yürü ve kaz | W A S D | Yön tuşları |
| Vur | Boşluk ya da F | Enter |
| Yapı seç | Q | Sağ Shift |
| Yapı kur | E | Sağ Ctrl |
| Ocak yükseltmesi (kazma, kürek, onarım) | 1 / 2 / 3 ya da panele tıkla | |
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
- `DURUM.md`: durum, `DEGERLENDIRME.md`: oyuncu profilleriyle değerlendirme, `REKABET.md`: rakip incelemesi

Görseller ve sesler kodla üretilir; hazır görsel ya da ses dosyası yoktur.

## Bilinen eksikler

Prototip. Müzik yok, tuş atama yok, dokunmatik denetim ve oyun kolu desteği yok. İçerik az: 3 yaratık, 4 yapı.
Normal zorlukta hiç yapı kurmayan oyuncu kaybeder; Kolay bunun için var.
İlk açılışta yaklaşık 40 MB indirilir. Gerçek oyuncuyla, sesle ve telefonda denenmedi.

## Sürüm

- `v0.1.0`: ilk oynanabilir prototip ve tarayıcı (web) sürümü.

## Lisans

MIT. Bkz. [LICENSE](LICENSE).
