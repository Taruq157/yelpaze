import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'audio/feedback.dart';
import 'screens/menu_screen.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final app = await AppState.load();
  Fx.init(app);
  runApp(YelpazeApp(state: app));
}

class YelpazeApp extends StatelessWidget {
  final AppState state;
  const YelpazeApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: Builder(builder: (context) {
        final app = context.app;
        final th = app.themeFor(MediaQuery.platformBrightnessOf(context));
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: th.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
          child: MaterialApp(
            title: 'Yelpaze',
            debugShowCheckedModeBanner: false,
            theme: th.toMaterial(),
            home: const MenuScreen(),
          ),
        );
      }),
    );
  }
}
