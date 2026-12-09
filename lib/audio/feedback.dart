import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

import '../state/app_state.dart';

enum Sfx { reveal, score, win, tap }

/// Ses efektleri ve titreşim. Ayarlara göre açılır/kapanır.
class Fx {
  Fx._();

  static AppState? _app;
  static final Map<Sfx, AudioPlayer> _players = {};

  static void init(AppState app) {
    _app = app;
    for (final s in Sfx.values) {
      try {
        final p = AudioPlayer()..setReleaseMode(ReleaseMode.stop);
        p.setSource(AssetSource('sounds/${s.name}.wav')).catchError((_) {});
        _players[s] = p;
      } catch (_) {
        // ses yüklenemezse oyun sessiz devam eder
      }
    }
  }

  static void play(Sfx s) {
    if (!(_app?.settings.sound ?? false)) return;
    final p = _players[s];
    if (p == null) return;
    p.stop().then((_) => p.resume()).catchError((_) {});
  }

  static bool get _h => _app?.settings.haptics ?? false;

  static void tick() => _h ? HapticFeedback.selectionClick() : null;
  static void light() => _h ? HapticFeedback.lightImpact() : null;
  static void heavy() => _h ? HapticFeedback.heavyImpact() : null;
  static void success() => _h ? HapticFeedback.mediumImpact() : null;
  static void warning() => _h ? HapticFeedback.vibrate() : null;
}
