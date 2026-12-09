import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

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

  static void init(AppState app) {
    _app = app;
    for (final s in Sfx.values) {
      final count = s.rapid ? 3 : 1;
      final list = <AudioPlayer>[];
      for (var i = 0; i < count; i++) {
        try {
          final p = AudioPlayer();
          // Kısa sesler gecikmesiz moda (Android'de SoundPool).
          final ready = s.rapid || s == Sfx.toggleOn || s == Sfx.toggleOff
              ? p.setPlayerMode(PlayerMode.lowLatency)
              : Future<void>.value();
          ready
              .then((_) => p.setReleaseMode(ReleaseMode.stop))
              .then((_) => p.setVolume(s.volume))
              .then((_) => p.setSource(AssetSource('sounds/${s.file}.wav')))
              .catchError((_) {});
          list.add(p);
        } catch (_) {
          // ses yüklenemezse oyun sessiz devam eder
        }
      }
      _players[s] = list;
      _next[s] = 0;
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

  static bool get _h => _app?.settings.haptics ?? false;

  static void tick() => _h ? HapticFeedback.selectionClick() : null;
  static void light() => _h ? HapticFeedback.lightImpact() : null;
  static void heavy() => _h ? HapticFeedback.heavyImpact() : null;
  static void success() => _h ? HapticFeedback.mediumImpact() : null;
  static void warning() => _h ? HapticFeedback.vibrate() : null;
}
