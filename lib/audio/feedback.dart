import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/animation.dart';
import 'package:vibration/vibration.dart';

import '../state/app_state.dart';

/// Ses efektleri. Dosyalar `assets/sounds/<file>.wav`; `tool/make_sounds.py` ile üretilir.
enum Sfx {
  // eSports Arena Tycoon'daki tıklama sesi (ses/tik.wav); orada -4 dB çalınıyor.
  tap('tap', volume: 0.63, rapid: true),
  tick('tick', rapid: true),
  toggleOn('toggle_on'),
  toggleOff('toggle_off'),
  fanOpen('fan_open'),
  fanClose('fan_close'),
  dial('dial', rapid: true),
  lock('lock'),
  turn('turn'),
  bonus('bonus'),
  reveal('reveal', exclusive: true),
  score2('score2', exclusive: true, ms: 650),
  score3('score3', exclusive: true, ms: 850),
  score4('score4', exclusive: true, ms: 1250),
  miss('miss', exclusive: true, ms: 650),
  // Puan sesinin ardından sıralı çalınır; kuyruğunu kesmesin diye exclusive değil.
  coin('coin', ms: 450),
  count('count', rapid: true),
  win('win', exclusive: true);

  final String file;

  /// Art arda hızlı çalınan kısa sesler: birden çok oynatıcıyla üst üste binebilir.
  final bool rapid;

  /// 0–1 arası çalma seviyesi.
  final double volume;

  /// Puan/açılış sesleri: biri başlarken diğerleri susar, üst üste binmez.
  final bool exclusive;

  /// Sesin duyulan kısmının süresi (ms); ardından gelen sesi zamanlamak için.
  final int ms;
  const Sfx(this.file, {this.rapid = false, this.volume = 1, this.exclusive = false, this.ms = 0});

  Duration get length => Duration(milliseconds: ms);

  /// Tura göre puan sesi (0 → ıska).
  static Sfx forPoints(int points) => switch (points) {
        >= 4 => score4,
        3 => score3,
        2 => score2,
        _ => miss,
      };
}

/// Ses efektleri ve titreşim. Ayarlara göre açılır/kapanır.
class Fx {
  Fx._();

  static AppState? _app;
  static final Map<Sfx, List<AudioPlayer>> _players = {};
  static final Map<Sfx, int> _next = {};
  static final Map<Sfx, DateTime> _lastPlayed = {};

  /// Kısa seslerin en az bu aralıkla çalınması (kadranı hızlı çevirince cızırtı olmasın).
  static const _rapidGap = Duration(milliseconds: 35);

  /// Efektler ses odağı istemez, birbirinin (ve telefondaki müziğin) üstüne karışır.
  /// Varsayılan "gain" odağında her yeni ses öncekini susturuyordu: art arda basınca sessizlik.
  static final _context = AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build();

  static void init(AppState app) {
    _app = app;
    for (final s in Sfx.values) {
      final list = [for (var i = 0; i < (s.rapid ? 3 : 1); i++) AudioPlayer()];
      _players[s] = list;
      _next[s] = 0;
      _load(s, list);
    }
  }

  /// Oynatıcıları SIRAYLA hazırlar. Android'in gecikmesiz modunda (SoundPool) aynı dosyayı
  /// kullanan oynatıcılar dosya kimliğini ilk oynatıcıdan kopyalar; ilki yüklenmeden
  /// hazırlananlar kimliksiz kalıp hiç ses çıkarmıyordu (art arda basınca 3 tıktan 2'si sessiz).
  static Future<void> _load(Sfx s, List<AudioPlayer> list) async {
    // Kısa sesler gecikmesiz moda (Android'de SoundPool).
    final lowLatency = s.rapid || s == Sfx.toggleOn || s == Sfx.toggleOff;
    for (final p in list) {
      try {
        await p.setAudioContext(_context);
        if (lowLatency) await p.setPlayerMode(PlayerMode.lowLatency);
        await p.setReleaseMode(ReleaseMode.stop);
        await p.setVolume(s.volume);
        await p.setSource(AssetSource('sounds/${s.file}.wav')); // hazır olana kadar bekler
      } catch (_) {
        // ses yüklenemezse oyun sessiz devam eder
      }
    }
  }

  static void play(Sfx s) {
    if (!(_app?.settings.sound ?? false)) return;
    final list = _players[s];
    if (list == null || list.isEmpty) return;
    if (s.rapid) {
      final now = DateTime.now();
      final last = _lastPlayed[s];
      if (last != null && now.difference(last) < _rapidGap) return;
      _lastPlayed[s] = now;
    }
    if (s.exclusive) {
      for (final o in Sfx.values) {
        if (o.exclusive && o != s) stop(o);
      }
    }
    final i = _next[s]!;
    _next[s] = (i + 1) % list.length;
    final p = list[i];
    p.stop().then((_) => p.resume()).catchError((_) {});
  }

  static void stop(Sfx s) {
    for (final p in _players[s] ?? const <AudioPlayer>[]) {
      p.stop().catchError((_) {});
    }
  }

  /// Tüm puan/açılış seslerini susturur (ekrandan çıkarken).
  static void stopExclusive() {
    for (final s in Sfx.values) {
      if (s.exclusive || s == Sfx.coin) stop(s);
    }
  }

  // --- Titreşim ---
  // Flutter'ın HapticFeedback'i telefonun "dokunma titreşimi" ayarına bağlı; o ayar kapalıysa
  // (çoğu Samsung'da varsayılan) hiç titremiyordu. Motoru doğrudan, süre ve güçle sürüyoruz;
  // yalnızca uygulamanın kendi Titreşim ayarına uyar.

  static bool get _h => _app?.settings.haptics ?? false;

  /// Tek titreşim: [ms] süre, [amp] güç (1–255).
  static void buzz(int ms, int amp) {
    if (!_h) return;
    Vibration.vibrate(duration: ms, amplitude: amp).catchError((_) {});
  }

  /// Zamanlanmış darbeler: (başlangıç ms, süre ms, güç). Sesin notalarıyla eşzamanlı çalınır.
  static void pulses(List<(int, int, int)> list) {
    if (!_h || list.isEmpty) return;
    final pattern = <int>[], intensities = <int>[];
    var cursor = 0;
    for (final (at, ms, amp) in list) {
      final wait = at > cursor ? at - cursor : 0;
      pattern..add(wait)..add(ms);
      intensities..add(0)..add(amp);
      cursor += wait + ms;
    }
    Vibration.vibrate(pattern: pattern, intensities: intensities).catchError((_) {});
  }

  /// Butonlar: tek kısa tık.
  static void tap() => buzz(12, 110);

  /// Kadran çentiği, seçim, aç/kapa: çok hafif mikro tık.
  static void tick() => buzz(8, 70);

  /// Kilitle, perde açılışı: tok güçlü vuruş.
  static void heavy() => buzz(40, 255);

  /// Puan sayacının her artışı.
  static void count() => buzz(10, 120);

  /// Sıra geçişi (turn sesinin iki notası).
  static void turn() => pulses(const [(0, 15, 140), (110, 15, 140)]);

  /// Bonus tur: 8 notalık hızlı arpej.
  static void bonus() => pulses([for (var i = 0; i < 8; i++) (i * 45, 14, 220 - i * 15)]);

  /// Rakibe +1 (coin sesinin iki notası).
  static void coin() => pulses(const [(0, 14, 150), (70, 22, 200)]);

  /// Tura göre puan titreşimi; puan sesinin notalarına denk gelir.
  static void points(int points) => pulses(switch (points) {
        >= 4 => [
            for (var i = 0; i < 6; i++) (i * 60, 15, 140 + i * 15),
            (360, 70, 255), // akor
          ],
        3 => const [(0, 18, 160), (80, 18, 190), (160, 22, 220)],
        2 => const [(0, 18, 170), (90, 18, 200)],
        // ıska: iki düşen ton, boğuk ve sönerek
        _ => const [(0, 150, 110), (170, 130, 100), (300, 130, 70), (430, 120, 45)],
      });

  /// Oyun sonu fanfarı: 4 nota, ardından sönen akor.
  static void win() => pulses(const [
        (0, 16, 150), (110, 16, 180), (220, 16, 210), (330, 18, 240),
        (500, 250, 230), (750, 250, 140), (1000, 300, 70),
      ]);

  /// Yelpaze dilimleri: 180°'de 9 kaburga (her 20°).
  static const _ribs = 9;

  /// [curve] eğrisiyle [ms] sürede ilerleyen yelpazenin her kaburgayı geçtiği an (ms).
  static List<int> _ribTimes(int ms, Curve curve) {
    final out = <int>[];
    var next = 1;
    for (var t = 0; t <= ms && next <= _ribs; t++) {
      if (curve.transform(t / ms) * _ribs >= next) {
        out.add(t);
        next++;
      }
    }
    return out;
  }

  /// Yelpaze açılırken kaburga kaburga tıkırtı: hızlı başlar, yavaşlar; sonda biraz daha belirgin.
  static void fanOpen(int ms, Curve curve) {
    final times = _ribTimes(ms, curve);
    pulses([
      for (var i = 0; i < times.length; i++)
        i == times.length - 1 ? (times[i], 12, 190) : (times[i], 8, 150),
    ]);
  }

  /// Yelpaze kapanırken aynı tıkırtı (yavaştan hızlıya), kapanınca tok vuruş.
  static void fanClose(int ms, Curve curve) {
    final times = _ribTimes(ms, curve);
    pulses([
      for (final t in times.take(times.length - 1)) (t, 8, 150),
      (ms, 35, 255),
    ]);
  }
}
