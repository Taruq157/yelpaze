import 'dart:math' as math;

import 'models.dart';

/// Kadranın toplam açısı (yarım daire).
const double dialMax = 180;

/// Hedefteki tek bir puan diliminin genişliği (derece). Hedef = 5 dilim.
const double sliceWidth = 7;

/// Hedefin tamamı (2-3-4-3-2).
const double targetWidth = sliceWidth * 5;

/// Ortadan dışa doğru dilim puanları.
const List<int> slicePoints = [4, 3, 2];

const int defaultTargetScore = 10;
const int minTargetScore = 5;
const int maxTargetScore = 30;

final _random = math.Random();
double defaultRng() => _random.nextDouble();

double clampAngle(double a) => a.clamp(0, dialMax).toDouble();

/// Hedef merkezini üretir; hedefin tamamı kadranın içinde kalır.
double generateTarget([Rng rng = defaultRng]) {
  const half = targetWidth / 2;
  const span = dialMax - targetWidth;
  final value = half + rng() * span;
  return (value * 10).round() / 10;
}

/// İbre ile hedef merkezi arasındaki farka göre 4/3/2/0 puan.
int scoreGuess(double target, double needle) {
  final diff = (target - needle).abs();
  for (var i = 0; i < slicePoints.length; i++) {
    if (diff <= sliceWidth * (i + 0.5)) return slicePoints[i];
  }
  return 0;
}

/// Hedefin ibreye göre hangi tarafta olduğu. Tam üstündeyse null.
Direction? targetSide(double target, double needle) {
  if (target < needle) return Direction.left;
  if (target > needle) return Direction.right;
  return null;
}

/// Rakip takımın sol/sağ tahmini için puan (doğruysa 1).
int scoreOpponentGuess(double target, double needle, Direction? guess) {
  if (guess == null) return 0;
  return targetSide(target, needle) == guess ? 1 : 0;
}

class TargetSlice {
  final double start;
  final double end;
  final int points;
  const TargetSlice(this.start, this.end, this.points);
}

/// Hedef dilimleri soldan sağa (çizim için).
List<TargetSlice> targetSlices(double target) {
  const order = [2, 3, 4, 3, 2];
  final start0 = target - targetWidth / 2;
  return [
    for (var i = 0; i < order.length; i++)
      TargetSlice(start0 + i * sliceWidth, start0 + (i + 1) * sliceWidth, order[i]),
  ];
}
