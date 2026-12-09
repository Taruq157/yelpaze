import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/dial.dart';
import '../widgets/ui.dart';
import 'decks_screen.dart';
import 'game_screen.dart';
import 'how_to_screen.dart';
import 'settings_screen.dart';
import 'setup_screen.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> with TickerProviderStateMixin {
  // Logodaki kadran: perde aralanıp kapanır, ibre sallanır.
  late final AnimationController _curtain =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 4200))..repeat();
  late final AnimationController _needle =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat(reverse: true);

  static final _curtainSeq = TweenSequence<double>([
    TweenSequenceItem(tween: ConstantTween(0), weight: 400),
    TweenSequenceItem(tween: Tween(begin: 0.0, end: 0.55).chain(CurveTween(curve: const ElasticOutCurve(1.2))), weight: 900),
    TweenSequenceItem(tween: ConstantTween(0.55), weight: 1400),
    TweenSequenceItem(tween: Tween(begin: 0.55, end: 0.0).chain(CurveTween(curve: Curves.easeInQuad)), weight: 700),
    TweenSequenceItem(tween: ConstantTween(0), weight: 800),
  ]);

  @override
  void dispose() {
    _curtain.dispose();
    _needle.dispose();
    super.dispose();
  }

  void _go(Widget page) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final th = context.yt;
    final app = context.app;
    final hasGame = app.game != null && app.game!.winner == null;
    final width = math.min(dialWidthFor(context, 470), 340.0);

    return Screen(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          AnimatedBuilder(
            animation: Listenable.merge([_curtain, _needle]),
            builder: (context, _) {
              final c = _curtainSeq.transform(_curtain.value);
              final n = 60 + 65 * Curves.easeInOutSine.transform(_needle.value);
              return Column(children: [
                Dial(width: width, target: 115, curtain: c, needle: n),
                Transform.rotate(
                  angle: (-3 + c * 4) * math.pi / 180,
                  child: Stack(children: [
                    Transform.translate(
                      offset: const Offset(4, 4),
                      child: Text(context.t('app.name'), style: display(58, th.shadow)),
                    ),
                    Text(context.t('app.name'), style: display(58, th.primary)),
                  ]),
                ),
              ]);
            },
          ),
          Text(context.t('app.tagline'),
              textAlign: TextAlign.center,
              style: TextStyle(color: th.textMuted, fontSize: 15, fontWeight: FontWeight.w700)),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(children: [
              if (hasGame)
                Appear(
                  delay: const Duration(milliseconds: 50),
                  child: PopButton(
                    label: context.t('menu.resume'),
                    variant: ButtonVariant.teamB,
                    onPressed: () => _go(const GameScreen()),
                  ),
                ),
              if (hasGame) const SizedBox(height: 12),
              Appear(
                delay: const Duration(milliseconds: 100),
                child: PopButton(label: context.t('menu.newGame'), onPressed: () => _go(const SetupScreen())),
              ),
              const SizedBox(height: 12),
              Appear(
                delay: const Duration(milliseconds: 180),
                child: PopButton(
                  label: context.t('menu.howTo'),
                  variant: ButtonVariant.secondary,
                  onPressed: () => _go(const HowToScreen()),
                ),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: Appear(
                    delay: const Duration(milliseconds: 260),
                    child: PopButton(
                      label: context.t('menu.decks'),
                      variant: ButtonVariant.surface,
                      large: false,
                      onPressed: () => _go(const DecksScreen()),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Appear(
                    delay: const Duration(milliseconds: 320),
                    child: PopButton(
                      label: context.t('menu.settings'),
                      variant: ButtonVariant.surface,
                      large: false,
                      onPressed: () => _go(const SettingsScreen()),
                    ),
                  ),
                ),
              ]),
            ]),
          ),
        ],
      ),
    );
  }
}
