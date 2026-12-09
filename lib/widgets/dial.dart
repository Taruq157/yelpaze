import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../audio/feedback.dart';
import '../logic/geometry.dart';
import '../logic/scoring.dart';
import '../state/app_state.dart';
import '../theme.dart';

const double _pad = 10;
const double _tickStep = 3; // her 3 derecede bir titreşim

double dialHeight(double width) {
  final r = width / 2 - _pad;
  return r + _pad + r * 0.16 + 8;
}

/// Yarım daire kadran: hedef dilimleri, dönen perde, ölçek, ibre ve göbek.
class Dial extends StatefulWidget {
  final double width;

  /// Gizli hedefin merkezi; null ise hedef çizilmez.
  final double? target;

  /// Perde açıklığı: 0 = kapalı, 1 = tamamen açık.
  final double curtain;

  /// İbre açısı (0-180).
  final double needle;
  final bool showNeedle;
  final bool interactive;
  final ValueChanged<double>? onNeedleChange;

  const Dial({
    super.key,
    required this.width,
    required this.target,
    required this.curtain,
    required this.needle,
    this.showNeedle = true,
    this.interactive = false,
    this.onNeedleChange,
  });

  @override
  State<Dial> createState() => _DialState();
}

class _DialState extends State<Dial> {
  int? _lastBucket;

  void _update(Offset p) {
    final r = widget.width / 2 - _pad;
    final angle = touchToAngle(p, Offset(widget.width / 2, r + _pad));
    final bucket = (angle / _tickStep).round();
    if (_lastBucket != bucket) {
      _lastBucket = bucket;
      Fx.tick();
      Fx.play(Sfx.dial);
    }
    widget.onNeedleChange?.call(angle);
  }

  @override
  Widget build(BuildContext context) {
    final size = Size(widget.width, dialHeight(widget.width));
    final paint = CustomPaint(
      size: size,
      painter: _DialPainter(
        theme: context.yt,
        target: widget.target,
        curtain: widget.curtain,
        needle: widget.needle,
        showNeedle: widget.showNeedle,
      ),
    );
    final semantics = Semantics(
      label: 'Kadran',
      value: widget.showNeedle ? '${widget.needle.round()}°' : null,
      child: paint,
    );
    if (!widget.interactive) return semantics;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanDown: (d) => _update(d.localPosition),
      onPanUpdate: (d) => _update(d.localPosition),
      child: semantics,
    );
  }
}

class _DialPainter extends CustomPainter {
  final YTheme theme;
  final double? target;
  final double curtain;
  final double needle;
  final bool showNeedle;

  _DialPainter({
    required this.theme,
    required this.target,
    required this.curtain,
    required this.needle,
    required this.showNeedle,
  });

  Path _semicircle(Offset c, double r) => Path()
    ..moveTo(c.dx - r, c.dy)
    ..arcTo(Rect.fromCircle(center: c, radius: r), math.pi, math.pi, false)
    ..close();

  Path _wedge(Offset c, double r, double start, double end) => Path()
    ..moveTo(c.dx, c.dy)
    ..arcTo(Rect.fromCircle(center: c, radius: r), dialToCanvasRad(start), (end - start) * math.pi / 180, false)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2 - _pad;
    final c = Offset(size.width / 2, r + _pad);
    final hubR = r * 0.16;
    final rim = theme.dialRim;

    // 1) Kadran yüzü + hedef
    canvas.drawPath(_semicircle(c, r), Paint()..color = theme.dialFace);
    if (target != null) {
      for (final s in targetSlices(target!)) {
        final path = _wedge(c, r, s.start, s.end);
        final fill = s.points == 4 ? theme.slice4 : (s.points == 3 ? theme.slice3 : theme.slice2);
        canvas.drawPath(path, Paint()..color = fill);
        canvas.drawPath(
          path,
          Paint()
            ..color = rim
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
        final mid = polarPoint(c, r * 0.8, (s.start + s.end) / 2);
        final tp = TextPainter(
          text: TextSpan(
            text: '${s.points}',
            style: TextStyle(
              fontSize: r * 0.1,
              fontWeight: FontWeight.w900,
              color: s.points == 2 ? rim : theme.sliceText,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, mid - Offset(tp.width / 2, tp.height / 2));
      }
    }

    // 2) Perde — merkez çizgisinde kırpılır, saat yönünde 180° dönerek açılır
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width, c.dy));
    canvas.translate(c.dx, c.dy);
    canvas.rotate(curtain * math.pi);
    canvas.translate(-c.dx, -c.dy);
    canvas.drawPath(_semicircle(c, r + 1), Paint()..color = theme.curtain);
    final stripe = Paint()..color = theme.curtainStripe;
    for (var a = 0.0; a < 180; a += 20) {
      canvas.drawPath(_wedge(c, r + 1, a, a + 10), stripe);
    }
    canvas.drawLine(
      Offset(c.dx - r - 1, c.dy),
      Offset(c.dx + r + 1, c.dy),
      Paint()
        ..color = rim
        ..strokeWidth = 3,
    );
    canvas.restore();

    // 3) Ölçek çizgileri ve çerçeve
    for (var a = 0; a <= 180; a += 10) {
      final major = a % 30 == 0;
      final p1 = polarPoint(c, r - (major ? r * 0.09 : r * 0.05), a.toDouble());
      final p2 = polarPoint(c, r - 3, a.toDouble());
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = rim.withValues(alpha: 0.5)
          ..strokeWidth = major ? 3 : 1.5
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.drawPath(
      _semicircle(c, r),
      Paint()
        ..color = rim
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeJoin = StrokeJoin.round,
    );

    // 4) İbre
    if (showNeedle) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate((needle - 90) * math.pi / 180);
      final len = r * 0.94;
      final rr = RRect.fromRectAndRadius(Rect.fromLTWH(-5, -len, 10, len), const Radius.circular(5));
      canvas.drawRRect(rr, Paint()..color = theme.needle);
      canvas.drawRRect(
        rr,
        Paint()
          ..color = rim
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      canvas.restore();
    }

    // 5) Göbek
    canvas.drawCircle(c, hubR, Paint()..color = theme.secondary);
    canvas.drawCircle(
      c,
      hubR,
      Paint()
        ..color = rim
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    canvas.drawCircle(c, hubR * 0.3, Paint()..color = rim);
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.theme != theme ||
      old.target != target ||
      old.curtain != curtain ||
      old.needle != needle ||
      old.showNeedle != showNeedle;
}

/// Kadran genişliğini ekrana göre hesaplar; diğer öğelere [reserved] px yer bırakır.
double dialWidthFor(BuildContext context, [double reserved = 400]) {
  final s = MediaQuery.sizeOf(context);
  final pad = MediaQuery.paddingOf(context);
  final byWidth = s.width - 32;
  final byHeight = (s.height - pad.vertical - reserved) / 0.58;
  return math.max(220, math.min(math.min(byWidth, byHeight), 560));
}
