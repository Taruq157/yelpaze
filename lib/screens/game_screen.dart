import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../audio/feedback.dart';
import '../logic/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/dial.dart';
import '../widgets/game_parts.dart';
import '../widgets/ui.dart';
import 'result_screen.dart';

const _peekDuration = Duration(seconds: 3);
const _holdThreshold = Duration(milliseconds: 280);

class GameScreen extends StatelessWidget {
  const GameScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final game = app.game;
    if (game == null) return const Screen(child: SizedBox.shrink());
    // Her tur için sıfırdan kurulur (perde kapalı, ibre ortada).
    return _RoundView(key: ValueKey('${app.gameId}-${game.round.number}'));
  }
}

class _RoundView extends StatefulWidget {
  const _RoundView({super.key});

  @override
  State<_RoundView> createState() => _RoundViewState();
}

class _RoundViewState extends State<_RoundView> with TickerProviderStateMixin {
  late final AnimationController _curtain;
  late double _needle;

  bool _peeking = false;
  bool _hasPeeked = false;
  DateTime _pressStart = DateTime.now();
  Timer? _closeTimer;
  Timer? _revealTimer;
  late bool _showPoints;

  @override
  void initState() {
    super.initState();
    final app = context.appRead;
    final revealed = app.phase == Phase.reveal;
    _curtain = AnimationController(vsync: this, lowerBound: -1, upperBound: 2, value: revealed ? 1 : 0);
    _needle = app.game!.round.needle ?? 90;
    _showPoints = revealed;
    if (app.phase == Phase.handoff) {
      Fx.playAfter(Sfx.turn, const Duration(milliseconds: 150));
      if (app.game!.round.isBonus) Fx.playAfter(Sfx.bonus, const Duration(milliseconds: 450));
    }
  }

  @override
  void dispose() {
    _closeTimer?.cancel();
    _revealTimer?.cancel();
    _curtain.dispose();
    super.dispose();
  }

  // --- Gizli hedefe bakma (yalnızca İpucu Veren) ---
  void _openCurtain() {
    _closeTimer?.cancel();
    if (!_peeking) Fx.play(Sfx.fanOpen);
    _curtain.animateTo(1, duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic);
    setState(() {
      _peeking = true;
      _hasPeeked = true;
    });
    Fx.light();
  }

  void _closeCurtain() {
    _closeTimer?.cancel();
    _closeTimer = null;
    if (_peeking) Fx.play(Sfx.fanClose);
    _curtain.animateTo(0, duration: const Duration(milliseconds: 380), curve: Curves.easeInCubic);
    if (mounted) setState(() => _peeking = false);
  }

  void _onPeekDown() {
    _pressStart = DateTime.now();
    _openCurtain();
  }

  void _onPeekUp() {
    final held = DateTime.now().difference(_pressStart);
    if (held < _holdThreshold) {
      _closeTimer = Timer(_peekDuration, _closeCurtain); // dokunma: 3 sn açık
    } else {
      _closeCurtain(); // basılı tutma: bırakınca kapanır
    }
  }

  // --- Perde açılışı ---
  Future<void> _reveal() async {
    Fx.play(Sfx.reveal);
    Fx.heavy();
    _revealTimer = Timer(const Duration(milliseconds: 1350), () {
      if (!mounted) return;
      setState(() => _showPoints = true);
      final result = context.appRead.game?.round.result;
      final pts = result?.points ?? 0;
      Fx.play(Sfx.forPoints(pts));
      if (pts > 0) {
        Fx.success();
      } else {
        Fx.warning();
      }
      // Rakip sol/sağı bildiyse kendi puan sesinden sonra kısa "ding".
      if ((result?.opponentPoints ?? 0) > 0) {
        Fx.playAfter(Sfx.coin, Duration(milliseconds: pts >= 3 ? 750 : 550));
      }
    });
    await _curtain.animateTo(-0.04, duration: const Duration(milliseconds: 220), curve: Curves.easeOutQuad);
    if (!mounted) return;
    await _curtain.animateTo(1, duration: const Duration(milliseconds: 1300), curve: Curves.easeOutBack);
  }

  Future<void> _confirmQuit() async {
    final ok = await confirmDialog(
      context,
      title: context.t('game.quit'),
      message: context.t('game.quitConfirm'),
      confirm: context.t('game.quit'),
    );
    if (!ok || !mounted) return;
    final app = context.appRead;
    Navigator.of(context).popUntil((r) => r.isFirst);
    app.quit();
  }

  @override
  Widget build(BuildContext context) {
    final th = context.yt;
    final app = context.app;
    final game = app.game!;
    final phase = app.phase;
    final round = game.round;
    final team = game.teams[round.team]!;
    final opponent = game.teams[round.team.other]!;
    final isA = round.team == TeamId.a;
    final teamColor = th.teamColor(isA);
    final oppColor = th.teamColor(!isA);
    final result = round.result;

    final (String title, String hint, Color color) = switch (phase) {
      Phase.handoff => (
          _hasPeeked ? context.t('game.clueTitle') : context.t('game.handoffTitle'),
          _hasPeeked
              ? context.t('game.clueHint')
              : '${round.clueGiver != null ? context.t('game.handoffGiver', {'name': round.clueGiver!}) : context.t('game.handoffAny', {'team': team.name})} · ${context.t('game.handoffHint')}',
          teamColor,
        ),
      Phase.guess => (context.t('game.guessTitle', {'team': team.name}), context.t('game.guessHint'), teamColor),
      Phase.opponent => (
          context.t('game.opponentTitle', {'team': opponent.name}),
          context.t('game.opponentHint'),
          oppColor,
        ),
      Phase.reveal => (context.t('game.revealTitle'), '', th.primary),
    };

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmQuit();
      },
      child: Screen(
        child: Column(children: [
          const SizedBox(height: 4),
          // Üst çubuk: tur göstergesi + çıkış
          Row(children: [
            _Pill(text: context.t('game.round', {'n': round.number}), color: teamColor, textColor: Colors.white),
            if (round.isBonus) ...[
              const SizedBox(width: 8),
              Appear(
                zoom: true,
                curve: Curves.elasticOut,
                duration: const Duration(milliseconds: 700),
                child: _Pill(text: '★ ${context.t('game.bonus')}', color: th.secondary, textColor: th.onSecondary),
              ),
            ],
            const Spacer(),
            RoundIconButton(icon: Icons.close_rounded, tooltip: context.t('game.quit'), onTap: _confirmQuit, size: 36),
          ]),
          const SizedBox(height: 8),
          Scoreboard(game: game, active: phase == Phase.opponent ? round.team.other : round.team),
          const SizedBox(height: 10),
          SpectrumCardView(card: round.card),
          // Kadran
          Expanded(
            child: LayoutBuilder(builder: (context, box) {
              final w = math.min(dialWidthFor(context, 420), math.min(box.maxWidth, (box.maxHeight - 8) / 0.58));
              return Stack(alignment: Alignment.center, children: [
                AnimatedBuilder(
                  animation: _curtain,
                  builder: (_, _) => Dial(
                    width: math.max(160, w),
                    target: round.target,
                    curtain: _curtain.value,
                    needle: _needle,
                    showNeedle: phase != Phase.handoff,
                    interactive: phase == Phase.guess,
                    onNeedleChange: (a) => setState(() => _needle = a),
                  ),
                ),
                if (phase == Phase.reveal && _showPoints && result != null)
                  Positioned(
                    top: 8,
                    right: 4,
                    child: Appear(
                      zoom: true,
                      curve: Curves.elasticOut,
                      duration: const Duration(milliseconds: 800),
                      child: Transform.rotate(
                        angle: -8 * math.pi / 180,
                        child: Container(
                          constraints: const BoxConstraints(minWidth: 76),
                          height: 76,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: result.points > 0 ? th.secondary : th.surface,
                            borderRadius: BorderRadius.circular(38),
                            border: Border.all(color: th.border, width: 3),
                          ),
                          child: Text(result.points > 0 ? '+${result.points}' : '0',
                              style: display(34, result.points > 0 ? th.onSecondary : th.text)),
                        ),
                      ),
                    ),
                  ),
              ]);
            }),
          ),
          // Talimat
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Appear(
              key: ValueKey('$phase-$_hasPeeked'),
              duration: const Duration(milliseconds: 250),
              child: Column(children: [
                Text(title, textAlign: TextAlign.center, maxLines: 2, style: display(22, color)),
                if (hint.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(hint,
                        textAlign: TextAlign.center,
                        maxLines: 3,
                        style: TextStyle(color: th.textMuted, fontSize: 14, fontWeight: FontWeight.w600)),
                  ),
              ]),
            ),
          ),
          const SizedBox(height: 10),
          // Eylemler
          ..._actions(context, phase, isA),
          const SizedBox(height: 6),
        ]),
      ),
    );
  }

  List<Widget> _actions(BuildContext context, Phase phase, bool isA) {
    final th = context.yt;
    final app = context.appRead;
    switch (phase) {
      case Phase.handoff:
        return [
          Semantics(
            button: true,
            label: context.t('game.peekButton'),
            child: Listener(
              onPointerDown: (_) => _onPeekDown(),
              onPointerUp: (_) => _onPeekUp(),
              onPointerCancel: (_) => _onPeekUp(),
              child: AnimatedScale(
                scale: _peeking ? 0.98 : 1,
                duration: const Duration(milliseconds: 120),
                child: CustomPaint(
                  foregroundPainter: _DashedBorder(color: th.border),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                    decoration: BoxDecoration(
                      color: _peeking ? th.accent : th.surface,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(children: [
                      Text(
                        '👁 ${_hasPeeked ? context.t('game.peekAgain') : context.t('game.peekButton')}',
                        style: TextStyle(
                            color: _peeking ? Colors.white : th.text, fontSize: 19, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 2),
                      Text(context.t('game.peekHint'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: _peeking ? Colors.white : th.textMuted, fontSize: 12, fontWeight: FontWeight.w600)),
                    ]),
                  ),
                ),
              ),
            ),
          ),
          if (_hasPeeked) ...[
            const SizedBox(height: 10),
            Appear(
              child: PopButton(
                label: context.t('game.clueReady'),
                variant: isA ? ButtonVariant.teamA : ButtonVariant.teamB,
                onPressed: () {
                  _closeCurtain();
                  app.setPhase(Phase.guess);
                },
              ),
            ),
          ],
        ];
      case Phase.guess:
        return [
          PopButton(
            label: '🔒 ${context.t('game.lock')}',
            sound: null,
            onPressed: () {
              Fx.heavy();
              Fx.play(Sfx.lock);
              app.lock(_needle);
            },
          ),
        ];
      case Phase.opponent:
        final v = isA ? ButtonVariant.teamB : ButtonVariant.teamA;
        return [
          Row(children: [
            Expanded(
              child: PopButton(
                label: context.t('game.left'),
                variant: v,
                sound: null,
                onPressed: () {
                  app.guessSide(Direction.left);
                  _reveal();
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: PopButton(
                label: context.t('game.right'),
                variant: v,
                sound: null,
                onPressed: () {
                  app.guessSide(Direction.right);
                  _reveal();
                },
              ),
            ),
          ]),
        ];
      case Phase.reveal:
        return [
          PopButton(
            label: context.t('game.seeScore'),
            variant: ButtonVariant.secondary,
            onPressed: _showPoints
                ? () => Navigator.of(context).push(PageRouteBuilder(
                      pageBuilder: (_, _, _) => const ResultScreen(),
                      transitionsBuilder: (_, a, _, child) => FadeTransition(
                        opacity: a,
                        child: SlideTransition(
                          position: Tween(begin: const Offset(0, 0.08), end: Offset.zero)
                              .animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
                          child: child,
                        ),
                      ),
                    ))
                : null,
          ),
        ];
    }
  }
}

class _Pill extends StatelessWidget {
  final String text;
  final Color color, textColor;
  const _Pill({required this.text, required this.color, required this.textColor});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: context.yt.border, width: 2.5),
        ),
        child: Text(text, style: TextStyle(color: textColor, fontWeight: FontWeight.w900, fontSize: 14)),
      );
}

/// "Hedefi göster" düğmesinin kesikli çerçevesi.
class _DashedBorder extends CustomPainter {
  final Color color;
  _DashedBorder({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(18)).deflate(1.5);
    final path = Path()..addRRect(rrect);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 14) {
        canvas.drawPath(m.extractPath(d, math.min(d + 8, m.length)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorder old) => old.color != color;
}
