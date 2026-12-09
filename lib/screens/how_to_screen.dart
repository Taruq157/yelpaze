import 'package:flutter/material.dart';

import '../i18n/strings.dart';
import '../logic/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/dial.dart';
import '../widgets/game_parts.dart';
import '../widgets/ui.dart';

class HowToScreen extends StatefulWidget {
  const HowToScreen({super.key});

  @override
  State<HowToScreen> createState() => _HowToScreenState();
}

class _HowToScreenState extends State<HowToScreen> with SingleTickerProviderStateMixin {
  // Örnek kadran: perde açık, ibre hedefin etrafında gezinir.
  late final AnimationController _needle =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..repeat(reverse: true);

  @override
  void dispose() {
    _needle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final th = context.yt;
    final lang = context.app.settings.language;
    final sections = howToSections[lang]!;
    return Screen(
      scroll: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Header(title: context.t('howTo.title')),
        SpectrumCardView(
          card: lang == Language.en
              ? const SpectrumCard(id: 'demo', left: 'Cold', right: 'Hot')
              : const SpectrumCard(id: 'demo', left: 'Soğuk', right: 'Sıcak'),
          compact: true,
        ),
        const SizedBox(height: 8),
        Center(
          child: AnimatedBuilder(
            animation: _needle,
            builder: (_, _) => Dial(
              width: 280,
              target: 135,
              curtain: 1,
              needle: 120 + 30 * Curves.easeInOutQuad.transform(_needle.value),
            ),
          ),
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < sections.length; i++) ...[
          Appear(
            delay: Duration(milliseconds: 80 * i),
            child: Panel(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(sections[i].h, style: display(20, i == 0 ? th.primary : th.text)),
                const SizedBox(height: 4),
                Body(sections[i].p),
              ]),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ]),
    );
  }
}
