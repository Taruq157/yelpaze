import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../logic/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'ui.dart';

/// Kartın iki zıt ucu: solda "soğuk", sağda "sıcak" renklerle.
class SpectrumCardView extends StatelessWidget {
  final SpectrumCard card;
  final bool compact;
  const SpectrumCardView({super.key, required this.card, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final th = context.yt;
    final style = TextStyle(
      color: Colors.white,
      fontSize: compact ? 15 : 18,
      fontWeight: FontWeight.w900,
      shadows: const [Shadow(color: Color(0x40000000), offset: Offset(1, 2))],
    );
    Widget half(String text, Color color, bool left) => Expanded(
          child: Container(
            color: color,
            constraints: const BoxConstraints(minHeight: 64),
            alignment: left ? Alignment.centerLeft : Alignment.centerRight,
            padding: EdgeInsets.fromLTRB(left ? 12 : 22, 10, left ? 22 : 12, 10),
            child: Text(text, maxLines: 3, textAlign: left ? TextAlign.left : TextAlign.right, style: style),
          ),
        );
    return Appear(
      key: ValueKey(card.id),
      slide: const Offset(0, -0.3),
      curve: Curves.easeOutBack,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: th.shadow,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: th.border, width: 3),
        ),
        child: Stack(alignment: Alignment.center, children: [
          IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              half(card.left, Palette.sky, true),
              half(card.right, Palette.pink, false),
            ]),
          ),
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: th.secondary,
              shape: BoxShape.circle,
              border: Border.all(color: th.border, width: 3),
            ),
            child: Icon(Icons.swap_horiz_rounded, size: 18, color: th.onSecondary),
          ),
        ]),
      ),
    );
  }
}

/// İki takımın puanı ve hedefe ilerleme çubuğu.
class Scoreboard extends StatelessWidget {
  final GameState game;
  final TeamId? active;

  /// Henüz gösterilmemiş (açılış animasyonu süren) puanlar; tablodan düşülür.
  final Map<TeamId, int> hold;
  const Scoreboard({super.key, required this.game, required this.active, this.hold = const {}});

  @override
  Widget build(BuildContext context) {
    final th = context.yt;
    Widget chip(TeamId id) {
      final team = game.teams[id]!;
      final color = th.teamColor(id == TeamId.a);
      final on = active == id;
      final score = team.score - (hold[id] ?? 0);
      return Expanded(
        child: AnimatedScale(
          scale: on ? 1 : 0.94,
          duration: const Duration(milliseconds: 200),
          child: Semantics(
            label: '${team.name}: $score',
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
              decoration: BoxDecoration(
                color: on ? color : th.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: th.border, width: 3),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(team.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: on ? Colors.white : th.text, fontSize: 13, fontWeight: FontWeight.w800)),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  transitionBuilder: (child, a) =>
                      ScaleTransition(scale: CurvedAnimation(parent: a, curve: Curves.elasticOut), child: child),
                  child: Text('$score',
                      key: ValueKey(score),
                      style: TextStyle(
                          color: on ? Colors.white : color, fontSize: 26, fontWeight: FontWeight.w900, height: 1.15)),
                ),
                const SizedBox(height: 2),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: math.min(1, score / game.targetScore),
                    minHeight: 6,
                    backgroundColor: on ? Colors.white.withValues(alpha: 0.3) : th.raised,
                    valueColor: AlwaysStoppedAnimation(on ? Colors.white : color),
                  ),
                ),
              ]),
            ),
          ),
        ),
      );
    }

    return Row(children: [
      chip(TeamId.a),
      SizedBox(
        width: 40,
        child: Column(children: [
          Icon(Icons.flag_rounded, size: 16, color: th.textMuted),
          Text('${game.targetScore}', style: TextStyle(color: th.text, fontSize: 16, fontWeight: FontWeight.w900)),
        ]),
      ),
      chip(TeamId.b),
    ]);
  }
}

/// Kazanan ekranında yağan konfeti.
class Confetti extends StatefulWidget {
  final int count;
  const Confetti({super.key, this.count = 70});

  @override
  State<Confetti> createState() => _ConfettiState();
}

class _Piece {
  final double x, drift, delay, duration, spin, size;
  final Color color;
  final bool round;
  _Piece(math.Random r, int i)
      : x = r.nextDouble(),
        drift = 10 + r.nextDouble() * 30,
        delay = r.nextDouble() * 1.8,
        duration = 2.6 + r.nextDouble() * 2.2,
        spin = (r.nextBool() ? 1 : -1) * (2 + r.nextDouble() * 4) * math.pi,
        size = 8 + r.nextDouble() * 8,
        color = _colors[i % _colors.length],
        round = r.nextDouble() > 0.7;

  static const _colors = [Palette.tomato, Palette.mustard, Palette.teal, Palette.pink, Palette.violet, Palette.sky];
}

class _ConfettiState extends State<Confetti> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(days: 1))..forward();
  late final List<_Piece> _pieces = List.generate(widget.count, (i) => _Piece(math.Random(), i));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, _) => CustomPaint(
            size: Size.infinite,
            painter: _ConfettiPainter(_pieces, (_c.lastElapsedDuration?.inMicroseconds ?? 0) / 1e6),
          ),
        ),
      );
}

class _ConfettiPainter extends CustomPainter {
  final List<_Piece> pieces;
  final double seconds;
  _ConfettiPainter(this.pieces, this.seconds);

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in pieces) {
      final t0 = seconds - p.delay;
      if (t0 < 0) continue;
      final t = (t0 % p.duration) / p.duration;
      final x = p.x * size.width + math.sin(t * math.pi * 4) * p.drift;
      final y = -40 + t * (size.height + 80);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(t * p.spin);
      canvas.scale(1, math.cos(t * p.spin * 1.5).abs() * 0.8 + 0.2);
      final paint = Paint()..color = p.color;
      if (p.round) {
        canvas.drawCircle(Offset.zero, p.size / 2, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.45),
              const Radius.circular(2)),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.seconds != seconds;
}
