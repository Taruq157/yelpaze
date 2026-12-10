import 'package:flutter/material.dart';

import '../audio/feedback.dart';
import '../i18n/strings.dart';
import '../logic/scoring.dart';
import '../state/app_state.dart';
import '../widgets/ui.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final s = app.settings;
    return Screen(
      scroll: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Header(title: context.t('settings.title')),
        Panel(
          child: Column(children: [
            ToggleRow(
              label: context.t('settings.sound'),
              value: s.sound,
              onChanged: (v) {
                app.updateSettings((s) => s.sound = v);
                if (v) Fx.play(Sfx.toggleOn);
              },
            ),
            ToggleRow(
              label: context.t('settings.haptics'),
              value: s.haptics,
              onChanged: (v) {
                app.updateSettings((s) => s.haptics = v);
                if (v) Fx.tap(); // açınca hissettir
              },
            ),
            ToggleRow(
              label: context.t('settings.catchUp'),
              value: s.catchUp,
              onChanged: (v) => app.updateSettings((s) => s.catchUp = v),
            ),
          ]),
        ),
        const SizedBox(height: 14),
        Panel(
          child: Row(children: [
            Expanded(child: Label(context.t('settings.defaultTarget'), padding: EdgeInsets.zero)),
            NumberStepper(
              value: s.defaultTargetScore,
              min: minTargetScore,
              max: maxTargetScore,
              onChanged: (v) => app.updateSettings((s) => s.defaultTargetScore = v),
            ),
          ]),
        ),
        const SizedBox(height: 14),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Label(context.t('settings.theme')),
            Segmented<ThemeMode>(
              value: s.theme,
              onChanged: (v) => app.updateSettings((s) => s.theme = v),
              options: [
                (ThemeMode.system, context.t('settings.themeSystem')),
                (ThemeMode.light, context.t('settings.themeLight')),
                (ThemeMode.dark, context.t('settings.themeDark')),
              ],
            ),
            const SizedBox(height: 16),
            Label(context.t('settings.language')),
            Segmented<Language>(
              value: s.language,
              onChanged: (v) => app.updateSettings((s) => s.language = v),
              options: const [(Language.tr, 'Türkçe'), (Language.en, 'English')],
            ),
          ]),
        ),
      ]),
    );
  }
}
