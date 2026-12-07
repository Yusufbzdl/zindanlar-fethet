import 'package:flame/components.dart';

class IsoMath {
  static const double tileW = 92.0;
  static const double tileH = 46.0;

  static Vector2 gridToScreen(Vector2 grid) {
    final sx = (grid.x - grid.y) * (tileW * 0.5);
    final sy = (grid.x + grid.y) * (tileH * 0.5);
    return Vector2(sx, sy);
  }

  static int depthPriority(Vector2 grid, {int bias = 0}) {
    return ((grid.x + grid.y) * 100).round() + bias;
  }
}
