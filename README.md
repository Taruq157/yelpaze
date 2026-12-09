# Yelpaze 🎯 (Flutter)

Tek telefonla, cihazı elden ele geçirerek oynanan takım parti oyunu. İpucu Veren gizli hedefi görür ve sesli ipucu verir; takım arkadaşları kırmızı ibreyi yarım daire kadranda doğru yere getirmeye çalışır.

Bu klasör, `../yelpaze` (Expo / React Native) projesinin Flutter ile baştan yazılmış hâlidir. Oyun kuralları, kartlar, sesler, renkler ve ekranlar aynıdır.

## Özellikler

- İki takım, isteğe bağlı oyuncu listesi (İpucu Veren takım içinde sırayla döner)
- 2-3-4-3-2 puanlık gizli hedef, dönen perde animasyonu
- Hedefe bakma: dokun → 3 sn, basılı tut → bırakana kadar
- İbre sürüklerken titreşim; rakip sol/sağ tahmini (+1)
- Bonus tur kuralı (4 puan = tekrar oyna), ayarlanabilir hedef puan, konfeti
- 5 hazır deste (161 kart) + kendi özel desten (cihazda saklanır)
- Açık / koyu / sistem teması, Türkçe ve İngilizce arayüz, yalnızca dikey

## Proje yapısı

```
lib/
  main.dart                 Giriş noktası
  logic/                    Saf oyun mantığı (UI'dan bağımsız)
    models.dart             Veri modelleri
    scoring.dart            Hedef üretimi, 4/3/2/0 puanlama, sol/sağ tahmini
    game.dart               Oyun kurma, tur sonuçlandırma, tur geçişi, kazanan, kart çekme
    geometry.dart           Kadran geometrisi (açı ↔ nokta)
  state/app_state.dart      Ayarlar, özel kartlar ve oyun durumu (ChangeNotifier + shared_preferences)
  i18n/strings.dart         TR / EN metinler
  theme.dart                Retro-pop palet, açık/koyu tema
  audio/feedback.dart       Ses efektleri (audioplayers) + titreşim
  widgets/                  Dial (CustomPainter), PopButton, Panel, kart, skor tablosu, konfeti
  screens/                  Menü, kurulum, oyun, sonuç, oyun sonu, nasıl oynanır, desteler, ayarlar
assets/data/cards.json      Hazır kartlar
assets/sounds/              Ses efektleri (.wav)
test/                       Mantık ve ekran testleri
```

## Çalıştırma

```bash
flutter pub get
flutter run                 # bağlı telefon / emülatör
flutter run -d chrome       # tarayıcıda
```

## Test

```bash
flutter analyze
flutter test
```

## Build

```bash
flutter build apk --release        # Android APK
flutter build appbundle            # Google Play (AAB)
flutter build ios --release        # yalnızca macOS
flutter build web
```

Paket kimliği: `com.yelpaze.yelpaze`. Yayınlamadan önce `android/app/build.gradle.kts` ve iOS projesinde kendinize göre değiştirin.

## Kart ekleme

- Uygulama içinden: **Kart Desteleri → Özel destem**.
- Hazır destelere eklemek için `assets/data/cards.json` dosyasına `{ "id": "genel-036", "left": "…", "right": "…" }` biçiminde kart ekleyin. `id` benzersiz olmalı (testler kontrol eder).
