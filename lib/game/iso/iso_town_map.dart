import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'iso_math.dart';

enum TownLandmarkKind { altar, forge, market, portal }

class IsoTownFloor extends PositionComponent {
  final int cols;
  final int rows;
  double _time = 0;

  IsoTownFloor({this.cols = 14, this.rows = 14}) : super(priority: -1000);

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
  }

  @override
  void render(Canvas canvas) {
    final w = IsoMath.tileW;
    final h = IsoMath.tileH;

    final mapCenter = IsoMath.gridToScreen(Vector2(cols / 2, rows / 2));
    canvas.drawRect(
      Rect.fromCenter(center: Offset(mapCenter.x, mapCenter.y), width: 3200, height: 2200),
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFF1F162A), Color(0xFF0E0916), Color(0xFF050308)],
          stops: [0.0, 0.55, 1.0],
        ).createShader(
          Rect.fromCenter(center: Offset(mapCenter.x, mapCenter.y), width: 2000, height: 1300),
        ),
    );

    for (int gx = 0; gx < cols; gx++) {
      for (int gy = 0; gy < rows; gy++) {
        final c = IsoMath.gridToScreen(Vector2(gx.toDouble(), gy.toDouble()));
        final isCenterPlaza = (gx - 7).abs() <= 2 && (gy - 7).abs() <= 2;

        final top = Path()
          ..moveTo(c.x, c.y - h / 2)
          ..lineTo(c.x + w / 2, c.y)
          ..lineTo(c.x, c.y + h / 2)
          ..lineTo(c.x - w / 2, c.y)
          ..close();

        final fill = isCenterPlaza
            ? ((gx + gy).isEven ? const Color(0xFF281F36) : const Color(0xFF21182E))
            : ((gx + gy).isEven ? const Color(0xFF1D1926) : const Color(0xFF17131F));

        canvas.drawPath(top, Paint()..color = fill);
        canvas.drawPath(
          top,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0
            ..color = isCenterPlaza
                ? const Color(0xFFD4AF37).withValues(alpha: 0.28)
                : Colors.white.withValues(alpha: 0.08),
        );
      }
    }

    // Center Plaza Golden Rune Circle
    final center = IsoMath.gridToScreen(Vector2(7, 7));
    final pulse = 0.85 + sin(_time * 2.5) * 0.15;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(center.x, center.y), width: 210 * pulse, height: 105 * pulse),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = const Color(0xFFD4AF37).withValues(alpha: 0.45),
    );
  }
}

class IsoTownLandmark extends PositionComponent {
  final TownLandmarkKind kind;
  final Vector2 gridPos;
  double _time = 0;

  IsoTownLandmark({
    required this.kind,
    required this.gridPos,
  }) : super(priority: IsoMath.depthPriority(gridPos, bias: 20)) {
    position = IsoMath.gridToScreen(gridPos);
  }

  String get title => switch (kind) {
        TownLandmarkKind.altar => 'Kader Sunağı (E)',
        TownLandmarkKind.forge => 'Füzyon Örsü (E)',
        TownLandmarkKind.market => 'Gölge Pazarı (E)',
        TownLandmarkKind.portal => 'Zindan Portalı (E)',
      };

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
  }

  @override
  void render(Canvas canvas) {
    final pulse = 0.85 + sin(_time * 3.5) * 0.15;
    switch (kind) {
      case TownLandmarkKind.altar:
        // Mystical Obelisk with rotating purple/gold rings
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 84 * pulse, height: 42 * pulse),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5
            ..color = const Color(0xFFA855F7).withValues(alpha: 0.7),
        );
        final obelisk = Path()
          ..moveTo(0, -108)
          ..lineTo(18, -32)
          ..lineTo(14, 0)
          ..lineTo(-14, 0)
          ..lineTo(-18, -32)
          ..close();
        canvas.drawPath(obelisk, Paint()..color = const Color(0xFF1A1128));
        canvas.drawPath(
          obelisk,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = const Color(0xFFD4AF37),
        );
        canvas.drawCircle(
          Offset(0, -68 + sin(_time * 3) * 4),
          10,
          Paint()
            ..color = const Color(0xFFC084FC)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
        );
        break;

      case TownLandmarkKind.forge:
        // Glowing Lava Anvil
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 76 * pulse, height: 38 * pulse),
          Paint()
            ..color = const Color(0xFFFF5722).withValues(alpha: 0.25)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(-22, -26, 44, 24), const Radius.circular(4)),
          Paint()..color = const Color(0xFF27272A),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(-28, -36, 56, 12), const Radius.circular(3)),
          Paint()..color = const Color(0xFF52525B),
        );
        canvas.drawCircle(const Offset(0, -38), 6 * pulse, Paint()..color = const Color(0xFFF97316));
        break;

      case TownLandmarkKind.market:
        // Merchant Stall with Purple & Gold Awning
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(-28, -28, 56, 28), const Radius.circular(4)),
          Paint()..color = const Color(0xFF3E2723),
        );
        final awning = Path()
          ..moveTo(-34, -28)
          ..lineTo(0, -54)
          ..lineTo(34, -28)
          ..close();
        canvas.drawPath(awning, Paint()..color = const Color(0xFF6B21A8));
        canvas.drawPath(
          awning,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = const Color(0xFFD4AF37),
        );
        break;

      case TownLandmarkKind.portal:
        // Swirling Purple Dungeon Vortex between Stone Pillars
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(-38, -88, 14, 88), const Radius.circular(3)),
          Paint()..color = const Color(0xFF1F1A2E),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(24, -88, 14, 88), const Radius.circular(3)),
          Paint()..color = const Color(0xFF1F1A2E),
        );
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(0, -46), width: 46 * pulse, height: 74 * pulse),
          Paint()
            ..color = const Color(0xFF9333EA).withValues(alpha: 0.7)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
        );
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(0, -46), width: 26, height: 48),
          Paint()..color = const Color(0xFFE879F9).withValues(alpha: 0.85),
        );
        break;
    }
  }
}
