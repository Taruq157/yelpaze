import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Oyunun retro-pop tarzında elle çizilmiş simgeler (emoji yerine).
/// Düz renk dolgu + isteğe bağlı kalın mürekkep çerçeve.
enum Glyph { eye, lock, star, check, arrowLeft, arrowRight, swap, trophy, crown, dot }

class GlyphIcon extends StatelessWidget {
  final Glyph glyph;
  final double size;
  final Color fill;

  /// Kalın dış çizgi rengi; null ise çerçevesiz (buton içi tek renk kullanım).
  final Color? outline;

  /// İkincil renk (gözbebeği, parlama, mücevher...).
  final Color? detail;

  const GlyphIcon(this.glyph, {super.key, this.size = 24, required this.fill, this.outline, this.detail});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: CustomPaint(size: Size.square(size), painter: _GlyphPainter(glyph, fill, outline, detail)),
      );
}

class _GlyphPainter extends CustomPainter {
  final Glyph glyph;
  final Color fill;
  final Color? outline;
  final Color? detail;
  _GlyphPainter(this.glyph, this.fill, this.outline, this.detail);

  late double _s;
  Offset _p(double x, double y) => Offset(x * _s, y * _s);

  double get _ow => _s * 0.085; // çerçeve kalınlığı

  void _shape(Canvas c, Path path, {Color? color}) {
    c.drawPath(path, Paint()..color = color ?? fill);
    if (outline != null) {
      c.drawPath(
        path,
        Paint()
          ..color = outline!
          ..style = PaintingStyle.stroke
          ..strokeWidth = _ow
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  /// Kalın çizgi şekli (tik, kulp): önce çerçeve, sonra dolgu.
  void _stroke(Canvas c, Path path, double width, {Color? color}) {
    Paint p(Color col, double w) => Paint()
      ..color = col
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (outline != null) c.drawPath(path, p(outline!, width + _ow * 2));
    c.drawPath(path, p(color ?? fill, width));
  }

  Path _poly(List<Offset> pts) => Path()..addPolygon(pts, true);

  @override
  void paint(Canvas canvas, Size size) {
    _s = size.width;
    switch (glyph) {
      case Glyph.star:
        _star(canvas, const Offset(0.5, 0.53), 0.47, 0.21);
      case Glyph.check:
        _stroke(canvas, Path()
          ..moveTo(_p(0.16, 0.52).dx, _p(0.16, 0.52).dy)
          ..lineTo(_p(0.41, 0.77).dx, _p(0.41, 0.77).dy)
          ..lineTo(_p(0.86, 0.26).dx, _p(0.86, 0.26).dy), _s * 0.17);
      case Glyph.arrowLeft:
        _shape(canvas, _arrow(false));
      case Glyph.arrowRight:
        _shape(canvas, _arrow(true));
      case Glyph.swap:
        _shape(canvas, _poly([
          _p(0.03, 0.5), _p(0.32, 0.2), _p(0.32, 0.38), _p(0.68, 0.38), _p(0.68, 0.2), _p(0.97, 0.5), //
          _p(0.68, 0.8), _p(0.68, 0.62), _p(0.32, 0.62), _p(0.32, 0.8),
        ]));
      case Glyph.dot:
        _shape(canvas, Path()..addOval(Rect.fromCircle(center: _p(0.5, 0.5), radius: _s * 0.38)));
      case Glyph.lock:
        _lock(canvas);
      case Glyph.eye:
        _eye(canvas);
      case Glyph.trophy:
        _trophy(canvas);
      case Glyph.crown:
        _crown(canvas);
    }
  }

  void _star(Canvas c, Offset center, double outer, double inner) {
    final pts = <Offset>[];
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? outer : inner;
      final a = -math.pi / 2 + i * math.pi / 5;
      pts.add(_p(center.dx + r * math.cos(a), center.dy + r * math.sin(a)));
    }
    _shape(c, _poly(pts));
  }

  Path _arrow(bool right) {
    final pts = [
      const Offset(0.06, 0.5), const Offset(0.5, 0.1), const Offset(0.5, 0.32), const Offset(0.93, 0.32), //
      const Offset(0.93, 0.68), const Offset(0.5, 0.68), const Offset(0.5, 0.9),
    ];
    return _poly([for (final o in pts) _p(right ? 1 - o.dx : o.dx, o.dy)]);
  }

  void _lock(Canvas c) {
    final shackle = Path()
      ..moveTo(_p(0.3, 0.5).dx, _p(0.3, 0.5).dy)
      ..lineTo(_p(0.3, 0.33).dx, _p(0.3, 0.33).dy)
      ..arcToPoint(_p(0.7, 0.33), radius: Radius.circular(_s * 0.2))
      ..lineTo(_p(0.7, 0.5).dx, _p(0.7, 0.5).dy);
    _stroke(c, shackle, _s * 0.11, color: detail ?? fill);
    _shape(c, Path()
      ..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(_s * 0.14, _s * 0.44, _s * 0.72, _s * 0.5), Radius.circular(_s * 0.12))));
    final hole = outline ?? const Color(0x55000000);
    c.drawCircle(_p(0.5, 0.63), _s * 0.07, Paint()..color = hole);
    c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(_s * 0.465, _s * 0.64, _s * 0.07, _s * 0.16), Radius.circular(_s * 0.03)),
        Paint()..color = hole);
  }

  void _eye(Canvas c) {
    final almond = Path()
      ..moveTo(_p(0.04, 0.5).dx, _p(0.04, 0.5).dy)
      ..quadraticBezierTo(_p(0.5, 0.02).dx, _p(0.5, 0.02).dy, _p(0.96, 0.5).dx, _p(0.96, 0.5).dy)
      ..quadraticBezierTo(_p(0.5, 0.98).dx, _p(0.5, 0.98).dy, _p(0.04, 0.5).dx, _p(0.04, 0.5).dy)
      ..close();
    _shape(c, almond);
    c.save();
    c.clipPath(almond);
    c.drawCircle(_p(0.5, 0.5), _s * 0.21, Paint()..color = detail ?? const Color(0xFF1FB5A8));
    c.drawCircle(_p(0.5, 0.5), _s * 0.1, Paint()..color = outline ?? const Color(0xFF1E1B3A));
    c.drawCircle(_p(0.56, 0.43), _s * 0.045, Paint()..color = Colors.white);
    c.restore();
    if (outline != null) {
      c.drawPath(
          almond,
          Paint()
            ..color = outline!
            ..style = PaintingStyle.stroke
            ..strokeWidth = _ow
            ..strokeJoin = StrokeJoin.round);
    }
  }

  void _trophy(Canvas c) {
    // kulplar
    final handle = _s * 0.07;
    _stroke(c, Path()..addArc(Rect.fromCircle(center: _p(0.24, 0.3), radius: _s * 0.13), math.pi * 0.45, math.pi * 1.25),
        handle);
    _stroke(c, Path()..addArc(Rect.fromCircle(center: _p(0.76, 0.3), radius: _s * 0.13), -math.pi * 0.7, math.pi * 1.25),
        handle);
    // gövde, ayak, kaide
    _shape(c, Path()..addRect(Rect.fromLTWH(_s * 0.44, _s * 0.58, _s * 0.12, _s * 0.16)));
    _shape(c, Path()
      ..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(_s * 0.27, _s * 0.74, _s * 0.46, _s * 0.17), Radius.circular(_s * 0.04))));
    final cup = Path()
      ..moveTo(_p(0.2, 0.1).dx, _p(0.2, 0.1).dy)
      ..lineTo(_p(0.8, 0.1).dx, _p(0.8, 0.1).dy)
      ..cubicTo(_p(0.8, 0.45).dx, _p(0.8, 0.45).dy, _p(0.68, 0.62).dx, _p(0.68, 0.62).dy, _p(0.5, 0.62).dx, _p(0.5, 0.62).dy)
      ..cubicTo(_p(0.32, 0.62).dx, _p(0.32, 0.62).dy, _p(0.2, 0.45).dx, _p(0.2, 0.45).dy, _p(0.2, 0.1).dx, _p(0.2, 0.1).dy)
      ..close();
    _shape(c, cup);
    // parlama + yıldız
    c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(_s * 0.28, _s * 0.17, _s * 0.06, _s * 0.24), Radius.circular(_s * 0.03)),
        Paint()..color = Colors.white.withValues(alpha: 0.75));
    final starColor = detail ?? Colors.white;
    final pts = <Offset>[];
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? 0.12 : 0.05;
      final a = -math.pi / 2 + i * math.pi / 5;
      pts.add(_p(0.5 + r * math.cos(a), 0.33 + r * math.sin(a)));
    }
    c.drawPath(_poly(pts), Paint()..color = starColor);
  }

  void _crown(Canvas c) {
    _shape(c, _poly([
      _p(0.1, 0.82), _p(0.08, 0.3), _p(0.3, 0.52), _p(0.5, 0.14), _p(0.7, 0.52), _p(0.92, 0.3), _p(0.9, 0.82), //
    ]));
    final jewel = Paint()..color = detail ?? Colors.white;
    for (final o in [_p(0.08, 0.3), _p(0.5, 0.14), _p(0.92, 0.3)]) {
      c.drawCircle(o, _s * 0.075, jewel);
      if (outline != null) {
        c.drawCircle(
            o,
            _s * 0.075,
            Paint()
              ..color = outline!
              ..style = PaintingStyle.stroke
              ..strokeWidth = _ow * 0.7);
      }
    }
    if (outline != null) {
      c.drawLine(_p(0.12, 0.68), _p(0.88, 0.68), Paint()
        ..color = outline!
        ..strokeWidth = _ow * 0.7);
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.glyph != glyph || old.fill != fill || old.outline != outline || old.detail != detail;
}
