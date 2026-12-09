import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../audio/feedback.dart';
import '../i18n/strings.dart';
import '../logic/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/game_parts.dart';
import '../widgets/glyphs.dart';
import '../widgets/ui.dart';

class GameOverScreen extends StatefulWidget {
  const GameOverScreen({super.key});

  @override
  State<GameOverScreen> createState() => _GameOverScreenState();
}

class _GameOverScreenState extends State<GameOverScreen> with SingleTickerProviderStateMixin {
  late final GameState _game = context.appRead.game!;
  late final AnimationController _wobble =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    Fx.play(Sfx.win);
    Fx.success();
  }

  @override
  void dispose() {
    _wobble.dispose();
    super.dispose();
  }

  void _toMenu() => Navigator.of(context).popUntil((r) => r.isFirst);

  @override
  Widget build(BuildContext context) {
    final th = context.yt;
    final game = _game;
    final winnerId = game.winner!;
    final winner = game.teams[winnerId]!;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _toMenu();
      },
      child: Stack(children: [
        Screen(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SizedBox(height: 24),
            Text(upper(context.app.settings.language, context.t('end.title')),
                textAlign: TextAlign.center,
                style: TextStyle(color: th.textMuted, fontWeight: FontWeight.w800, letterSpacing: 1.5)),
            const SizedBox(height: 12),
            AnimatedBuilder(
              animation: _wobble,
              builder: (_, child) {
                final v = Curves.easeInOutSine.transform(_wobble.value) * 2 - 1;
                return Transform.rotate(
                  angle: v * 8 * math.pi / 180,
                  child: Transform.scale(scale: 1 + v.abs() * 0.05, child: child),
                );
              },
              child: Center(
                child: GlyphIcon(Glyph.trophy, size: 116, fill: th.secondary, outline: th.border, detail: Colors.white),
              ),
            ),
            const SizedBox(height: 8),
            Appear(
              delay: const Duration(milliseconds: 150),
              duration: const Duration(milliseconds: 900),
              zoom: true,
              curve: Curves.elasticOut,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(context.t('end.winner', {'team': winner.name}),
                    textAlign: TextAlign.center, style: display(42, th.teamColor(winnerId == TeamId.a))),
              ),
            ),
            const SizedBox(height: 4),
            Text(context.t('end.rounds', {'n': game.history.length}),
                textAlign: TextAlign.center,
                style: TextStyle(color: th.textMuted, fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 24),
            Appear(
              delay: const Duration(milliseconds: 500),
              child: Row(children: [
                for (final id in TeamId.values) ...[
                  if (id == TeamId.b) const SizedBox(width: 12),
                  Expanded(
                    child: Panel(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          if (winnerId == id) ...[
                            GlyphIcon(Glyph.crown, size: 20, fill: th.secondary, outline: th.border, detail: Palette.tomato),
                            const SizedBox(width: 6),
                          ],
                          Expanded(
                            child: Text(game.teams[id]!.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    color: th.teamColor(id == TeamId.a), fontWeight: FontWeight.w900, fontSize: 15)),
                          ),
                        ]),
                        Text('${game.teams[id]!.score}', style: display(40, th.text)),
                      ]),
                    ),
                  ),
                ],
              ]),
            ),
            const Spacer(),
            Appear(
              delay: const Duration(milliseconds: 800),
              child: Column(children: [
                PopButton(
                  label: context.t('end.again'),
                  onPressed: () {
                    context.appRead.restart();
                    Navigator.of(context).pop();
                  },
                ),
                const SizedBox(height: 12),
                PopButton(label: context.t('end.menu'), variant: ButtonVariant.surface, onPressed: _toMenu),
              ]),
            ),
            const SizedBox(height: 8),
          ]),
        ),
        const Positioned.fill(child: Confetti()),
      ]),
    );
  }
}
