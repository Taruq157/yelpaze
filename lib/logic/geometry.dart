import 'dart:math' as math;
import 'dart:ui';

import 'scoring.dart';

/// Kadran açısı: 0 = sol uç, 90 = tepe, 180 = sağ uç.
/// Ekran koordinatlarında (y aşağı doğru artar) noktayı verir.
Offset polarPoint(Offset c, double r, double angle) {
  final rad = angle * math.pi / 180;
  return Offset(c.dx - r * math.cos(rad), c.dy - r * math.sin(rad));
}

/// Dokunma noktasını kadran açısına çevirir. Merkezin altına dokunulursa
/// en yakın uca (0 veya 180) sabitlenir.
double touchToAngle(Offset p, Offset c) {
  final dx = p.dx - c.dx;
  final dy = c.dy - p.dy;
  if (dy <= 0) return dx < 0 ? 0 : dialMax;
  final deg = math.atan2(dy, dx) * 180 / math.pi; // 0 = sağ, 180 = sol
  return (dialMax - deg).clamp(0, dialMax).toDouble();
}

/// Kadran açısını Canvas açısına (radyan, saat yönü +, 0 = sağ) çevirir.
double dialToCanvasRad(double angle) => (180 + angle) * math.pi / 180;
