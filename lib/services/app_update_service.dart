import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:in_app_update/in_app_update.dart';

import '../audio/feedback.dart';
import '../state/app_state.dart';
import '../theme.dart';

/// Google Play uygulama içi güncelleme (esnek).
///
/// Play'e daha yüksek sürüm kodlu bir sürüm yüklendiyse açılışta (ve 5 dk+
/// arka plandan dönüşte) Google'ın "Güncelle / Daha sonra" penceresi çıkar.
/// İndirme arka planda sürer; bitince kullanıcıya yeniden başlatmak sorulur.
/// Sadece Play Store'dan kurulmuş uygulamada çalışır; diğerlerinde sessizce geçer.
class AppUpdateService {
  AppUpdateService._();

  /// Play penceresi de uygulamayı kısa süre arka plana attığı için
  /// yalnızca gerçekten uzun süre çıkıldıysa yeniden sorulur.
  static const _resumeRecheckAfter = Duration(minutes: 5);

  static final navigatorKey = GlobalKey<NavigatorState>();

  static bool _busy = false;
  static bool _prompted = false;
  static DateTime? _pausedAt;

  static void onPaused() => _pausedAt = DateTime.now();

  static void onResumed() {
    final pausedAt = _pausedAt;
    _pausedAt = null;
    if (pausedAt != null && DateTime.now().difference(pausedAt) >= _resumeRecheckAfter) {
      unawaited(check());
    }
  }

  static Future<void> check() async {
    if (kIsWeb || !Platform.isAndroid || kDebugMode || _busy) return;
    _busy = true;
    try {
      final info = await InAppUpdate.checkForUpdate();
      switch (info.installStatus) {
        case InstallStatus.downloaded:
          // Önceki oturumda inmiş ama kurulmamış
          await _askRestart();
          return;
        case InstallStatus.pending:
        case InstallStatus.downloading:
        case InstallStatus.installing:
          return;
        default:
      }
      if (info.updateAvailability != UpdateAvailability.updateAvailable || !info.flexibleUpdateAllowed) {
        return;
      }
      // İndirme bitince tamamlanır; "Daha sonra" denirse userDeniedUpdate döner
      final result = await InAppUpdate.startFlexibleUpdate();
      if (result == AppUpdateResult.success) await _askRestart();
    } catch (e) {
      debugPrint('AppUpdate: $e');
    } finally {
      _busy = false;
    }
  }

  static Future<void> _askRestart() async {
    // Bu oturumda bir kez sor; "Daha sonra" denirse bir sonraki açılışta yine sorulur
    if (_prompted) return;
    final context = navigatorKey.currentContext;
    if (context == null || !context.mounted) return;
    _prompted = true;
    final th = context.yt;
    final restart = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: th.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: th.border, width: 3),
        ),
        title: Text(ctx.t('update.title'), style: display(22, th.text)),
        content: Text(ctx.t('update.message'), style: TextStyle(color: th.text, fontSize: 16)),
        actions: [
          TextButton(
            onPressed: () {
              Fx.play(Sfx.tap);
              Navigator.pop(ctx, false);
            },
            child: Text(ctx.t('update.later'), style: TextStyle(color: th.textMuted, fontWeight: FontWeight.w800)),
          ),
          TextButton(
            onPressed: () {
              Fx.play(Sfx.tap);
              Navigator.pop(ctx, true);
            },
            child: Text(ctx.t('update.restart'), style: TextStyle(color: th.primary, fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
    if (restart == true) await InAppUpdate.completeFlexibleUpdate();
  }
}
