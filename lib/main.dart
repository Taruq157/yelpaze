import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'audio/feedback.dart';
import 'screens/menu_screen.dart';
import 'services/app_update_service.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final app = await AppState.load();
  Fx.init(app);
  runApp(YelpazeApp(state: app));
}

class YelpazeApp extends StatefulWidget {
  final AppState state;
  const YelpazeApp({super.key, required this.state});

  @override
  State<YelpazeApp> createState() => _YelpazeAppState();
}

class _YelpazeAppState extends State<YelpazeApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Play'de yeni sürüm varsa "Güncelle / Daha sonra" penceresi; inince yeniden başlatma sorusu
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(AppUpdateService.check()));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) AppUpdateService.onPaused();
    if (state == AppLifecycleState.resumed) AppUpdateService.onResumed();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: widget.state,
      child: Builder(builder: (context) {
        final app = context.app;
        final th = app.themeFor(MediaQuery.platformBrightnessOf(context));
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: th.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
          child: MaterialApp(
            title: 'Yelpaze',
            navigatorKey: AppUpdateService.navigatorKey,
            debugShowCheckedModeBanner: false,
            theme: th.toMaterial(),
            home: const MenuScreen(),
          ),
        );
      }),
    );
  }
}
