import 'dart:async';

import 'package:flutter/material.dart';

import '../audio/feedback.dart';
import '../i18n/strings.dart';
import '../logic/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/glyphs.dart';
import '../widgets/ui.dart';
import 'game_over_screen.dart';

/// Sayıyı önceki değerden yenisine sayarak gösterir.
class _CountUp extends StatefulWidget {
  final int from, to;
  final TextStyle style;
  final Duration delay;
  const _CountUp({required this.from, required this.to, required this.style, required this.delay});

  @override
  State<_CountUp> createState() => _CountUpState();
}

class _CountUpState extends State<_CountUp> {
  late int _v = widget.from;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.from == widget.to) return;
    Future.delayed(widget.delay, () {
      if (!mounted) return;
      _timer = Timer.periodic(const Duration(milliseconds: 160), (t) {
        setState(() => _v++);
        Fx.count();
        Fx.play(Sfx.count);
        if (_v >= widget.to) t.cancel();
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Text('$_v', style: widget.style);
}

class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  // Anlık görüntü: "Sonraki tur" durumu güncellediğinde bu ekran değişmesin.
  late final GameState _game = context.appRead.game!;

  @override
  Widget build(BuildContext context) {
    final th = context.yt;
    final game = _game;
    final result = game.round.result!;
    final team = game.teams[result.team]!;
    final oppId = result.team.other;
    final opp = game.teams[oppId]!;

    final headline = switch (result.points) {
      4 => context.t('result.bullseye'),
      3 => context.t('result.close'),
      2 => context.t('result.near'),
      _ => context.t('result.miss'),
    };
    final gained = {result.team: result.points, oppId: result.opponentPoints};
    // Skorlar sırayla sayılır (önce turu oynayan takım), sesler üst üste binmesin.
    const firstCount = 750;
    int countDelay(TeamId id) =>
        id == result.team ? firstCount : firstCount + (result.points > 0 ? result.points * 160 + 300 : 0);

    Widget scoreBox(TeamId id, int delayMs) {
      final tm = game.teams[id]!;
      final color = th.teamColor(id == TeamId.a);
      return Expanded(
        child: Appear(
          delay: Duration(milliseconds: delayMs),
          curve: Curves.easeOutBack,
          child: Panel(
            child: Stack(clipBehavior: Clip.none, children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tm.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.w900)),
                _CountUp(
                  from: tm.score - gained[id]!,
                  to: tm.score,
                  delay: Duration(milliseconds: countDelay(id)),
                  style: display(44, th.text),
                ),
              ]),
              if (gained[id]! > 0)
                Positioned(
                  top: -6,
                  right: -6,
                  child: Appear(
                    delay: Duration(milliseconds: countDelay(id)),
                    zoom: true,
                    curve: Curves.elasticOut,
                    duration: const Duration(milliseconds: 700),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: th.border, width: 2),
                      ),
                      child: Text('+${gained[id]}',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      );
    }

    return PopScope(
      canPop: false,
      child: Screen(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const SizedBox(height: 16),
          Text(upper(context.app.settings.language, context.t('result.title')),
              textAlign: TextAlign.center,
              style: TextStyle(color: th.textMuted, fontWeight: FontWeight.w800, letterSpacing: 1.5)),
          const SizedBox(height: 14),
          Appear(
            zoom: true,
            curve: Curves.elasticOut,
            duration: const Duration(milliseconds: 900),
            child: Text(headline,
                textAlign: TextAlign.center, style: display(40, result.points > 0 ? th.primary : th.textMuted)),
          ),
          const SizedBox(height: 14),
          Center(
            child: Appear(
              delay: const Duration(milliseconds: 200),
              zoom: true,
              curve: Curves.elasticOut,
              duration: const Duration(milliseconds: 900),
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  color: result.points > 0 ? th.secondary : th.raised,
                  shape: BoxShape.circle,
                  border: Border.all(color: th.border, width: 4),
                ),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('${result.points}', style: display(64, result.points > 0 ? th.onSecondary : th.text)),
                  SizedBox(
                    width: 110,
                    child: Text(team.name,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: result.points > 0 ? th.onSecondary : th.text,
                            fontSize: 13,
                            fontWeight: FontWeight.w800)),
                  ),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Appear(
            delay: const Duration(milliseconds: 450),
            child: Text(
              result.opponentCorrect
                  ? context.t('result.opponentRight', {'team': opp.name})
                  : context.t('result.opponentWrong', {'team': opp.name}),
              textAlign: TextAlign.center,
              style: TextStyle(color: th.text, fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 14),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            scoreBox(TeamId.a, 550),
            const SizedBox(width: 12),
            scoreBox(TeamId.b, 650),
          ]),
          if (result.bonusTurnEarned && game.winner == null) ...[
            const SizedBox(height: 14),
            Appear(
              delay: const Duration(milliseconds: 900),
              zoom: true,
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                GlyphIcon(Glyph.star, size: 22, fill: th.secondary, outline: th.border),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(context.t('result.bonusTurn', {'team': team.name}),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: th.accent, fontSize: 18, fontWeight: FontWeight.w900)),
                ),
              ]),
            ),
          ],
          const Spacer(),
          Appear(
            delay: const Duration(milliseconds: 800),
            child: game.winner != null
                ? PopButton(
                    label: context.t('result.toEnd'),
                    variant: ButtonVariant.secondary,
                    onPressed: () => Navigator.of(context)
                        .pushReplacement(MaterialPageRoute(builder: (_) => const GameOverScreen())),
                  )
                : PopButton(
                    label: context.t('result.next'),
                    onPressed: () {
                      context.appRead.nextRound();
                      Navigator.of(context).pop();
                    },
                  ),
          ),
          const SizedBox(height: 8),
        ]),
      ),
    );
  }
}
