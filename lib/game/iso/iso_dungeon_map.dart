import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../models/rpg_models.dart';
import 'iso_dungeon_game.dart';
import 'iso_math.dart';

enum InteractableKind {
  crackedWall, // Berserker
  runeBridge, // Mage
  trapMechanism, // Archer
  lockedVault, // Assassin
  manaPillar, // Boss Phase 1 Pillar
}

class _TorchPos {
  final Vector2 grid;
  final Color color;
  const _TorchPos(this.grid, this.color);
}

class IsoDungeonFloor extends PositionComponent {
  final int cols;
  final int rows;
  final BiomeInfo biome;
  double _time = 0;

  static final List<_TorchPos> _torches = [
    _TorchPos(Vector2(2.0, 0.4), const Color(0xFFFF7A2F)),
    _TorchPos(Vector2(6.5, 0.4), const Color(0xFFFF7A2F)),
    _TorchPos(Vector2(11.0, 0.4), const Color(0xFFFF2E55)),
    _TorchPos(Vector2(15.5, 0.4), const Color(0xFFFF2E55)),
    _TorchPos(Vector2(0.4, 4.0), const Color(0xFFFF7A2F)),
    _TorchPos(Vector2(0.4, 9.0), const Color(0xFF9333EA)),
    _TorchPos(Vector2(11.5, 4.2), const Color(0xFF22D3EE)),
    _TorchPos(Vector2(16.5, 11.2), const Color(0xFFFF2E55)),
  ];

  IsoDungeonFloor({
    required this.cols,
    required this.rows,
    required this.biome,
  }) : super(priority: -1000);

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
  }

  @override
  void render(Canvas canvas) {
    final w = IsoMath.tileW;
    final h = IsoMath.tileH;
    const slabDepth = 16.0;

    // 1. Atmospheric Cavern Backdrop (no flat black void)
    final mapCenter = IsoMath.gridToScreen(Vector2(cols / 2, rows / 2));
    canvas.drawRect(
      Rect.fromCenter(center: Offset(mapCenter.x, mapCenter.y), width: 3200, height: 2200),
      Paint()
        ..shader = RadialGradient(
          colors: const [
            Color(0xFF1D102B),
            Color(0xFF0D0716),
            Color(0xFF050308),
          ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(
          Rect.fromCenter(center: Offset(mapCenter.x, mapCenter.y), width: 2200, height: 1400),
        ),
    );

    // 2. Back Isometric Stone Walls (gx == 0 and gy == 0)
    _renderBackWalls(canvas, w, h);

    // 3. 3D Extruded Isometric Floor Tiles
    for (int gx = 0; gx < cols; gx++) {
      for (int gy = 0; gy < rows; gy++) {
        final c = IsoMath.gridToScreen(Vector2(gx.toDouble(), gy.toDouble()));
        final isBossArena = gx >= 11 && gy >= 4 && gy <= 11;
        final isSecretWing = (gy <= 2 && gx >= 4 && gx <= 9) ||
            (gy >= 11 && gx >= 4 && gx <= 9);

        final top = Path()
          ..moveTo(c.x, c.y - h / 2)
          ..lineTo(c.x + w / 2, c.y)
          ..lineTo(c.x, c.y + h / 2)
          ..lineTo(c.x - w / 2, c.y)
          ..close();

        Color fill;
        if (isBossArena) {
          fill = (gx + gy).isEven
              ? const Color(0xFF28132E)
              : const Color(0xFF200E26);
        } else if (isSecretWing) {
          fill = (gx + gy).isEven
              ? const Color(0xFF132634)
              : const Color(0xFF0E1D28);
        } else {
          fill = (gx + gy).isEven ? biome.tileEven : biome.tileOdd;
        }

        canvas.drawPath(top, Paint()..color = fill);

        // Subtle stone bevel highlight
        canvas.drawLine(
          Offset(c.x - w / 2, c.y),
          Offset(c.x, c.y - h / 2),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.06)
            ..strokeWidth = 1.0,
        );
        canvas.drawPath(
          top,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0
            ..color = isBossArena
                ? const Color(0xFFFF2E55).withValues(alpha: 0.22)
                : const Color(0xFF8B5CF6).withValues(alpha: 0.14),
        );

        // Boss Arena carved rune circle on center tile
        if (gx == 14 && gy == 7) {
          canvas.drawOval(
            Rect.fromCenter(center: Offset(c.x, c.y), width: 230, height: 115),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.5
              ..color = const Color(0xFFFF2E55).withValues(alpha: 0.38),
          );
          canvas.drawOval(
            Rect.fromCenter(center: Offset(c.x, c.y), width: 150, height: 75),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5
              ..color = const Color(0xFF22D3EE).withValues(alpha: 0.35),
          );
        }

        // 3D Stone Slab Thickness on outer front edges
        if (gx == cols - 1) {
          final rightEdge = Path()
            ..moveTo(c.x + w / 2, c.y)
            ..lineTo(c.x, c.y + h / 2)
            ..lineTo(c.x, c.y + h / 2 + slabDepth)
            ..lineTo(c.x + w / 2, c.y + slabDepth)
            ..close();
          canvas.drawPath(rightEdge, Paint()..color = const Color(0xFF0A0812));
        }
        if (gy == rows - 1) {
          final leftEdge = Path()
            ..moveTo(c.x - w / 2, c.y)
            ..lineTo(c.x, c.y + h / 2)
            ..lineTo(c.x, c.y + h / 2 + slabDepth)
            ..lineTo(c.x - w / 2, c.y + slabDepth)
            ..close();
          canvas.drawPath(leftEdge, Paint()..color = const Color(0xFF0E0B18));
        }
      }
    }

    // 4. Flickering Torch Light Pools & Wall Braziers
    for (int i = 0; i < _torches.length; i++) {
      final t = _torches[i];
      final pos = IsoMath.gridToScreen(t.grid);
      final flicker = 0.85 + sin(_time * 9.0 + i * 1.7) * 0.15;

      // Light pool on floor
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(pos.x, pos.y + 12),
          width: 190 * flicker,
          height: 95 * flicker,
        ),
        Paint()
          ..shader = RadialGradient(
            colors: [
              t.color.withValues(alpha: 0.24),
              t.color.withValues(alpha: 0.0),
            ],
          ).createShader(
            Rect.fromCenter(center: Offset(pos.x, pos.y + 12), width: 190, height: 95),
          ),
      );

      // Brazier stand & flame
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(pos.x - 5, pos.y - 34, 10, 34),
          const Radius.circular(3),
        ),
        Paint()..color = const Color(0xFF1F1A2E),
      );
      canvas.drawCircle(
        Offset(pos.x, pos.y - 38),
        8 * flicker,
        Paint()
          ..color = t.color.withValues(alpha: 0.85)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      canvas.drawCircle(
        Offset(pos.x, pos.y - 38),
        3.5 * flicker,
        Paint()..color = Colors.white,
      );
    }

    // 5. Glowing Cavern Crystal Clusters along perimeter (Image 2 vibe)
    const crystalSpots = [
      (2.0, 1.2, Color(0xFF9333EA)),
      (9.5, 1.2, Color(0xFF22D3EE)),
      (16.5, 2.5, Color(0xFFA855F7)),
      (1.5, 11.5, Color(0xFF38BDF8)),
      (16.2, 12.2, Color(0xFF9333EA)),
    ];
    for (final cs in crystalSpots) {
      final p = IsoMath.gridToScreen(Vector2(cs.$1, cs.$2));
      final col = cs.$3;
      canvas.drawCircle(
        Offset(p.x, p.y - 16),
        22,
        Paint()
          ..color = col.withValues(alpha: 0.22)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
      for (final dx in [-9.0, 0.0, 9.0]) {
        final hSpike = dx == 0 ? 32.0 : 20.0;
        canvas.drawPath(
          Path()
            ..moveTo(p.x + dx - 5, p.y)
            ..lineTo(p.x + dx, p.y - hSpike)
            ..lineTo(p.x + dx + 5, p.y)
            ..close(),
          Paint()..color = col.withValues(alpha: 0.85),
        );
      }
    }
  }

  void _renderBackWalls(Canvas canvas, double w, double h) {
    const wallH = 68.0;
    // Top-left wall (gx == 0)
    for (int gy = 0; gy < rows; gy++) {
      final c = IsoMath.gridToScreen(Vector2(0, gy.toDouble()));
      final wall = Path()
        ..moveTo(c.x - w / 2, c.y)
        ..lineTo(c.x, c.y - h / 2)
        ..lineTo(c.x, c.y - h / 2 - wallH)
        ..lineTo(c.x - w / 2, c.y - wallH)
        ..close();
      canvas.drawPath(
        wall,
        Paint()..color = gy.isEven ? const Color(0xFF191326) : const Color(0xFF151021),
      );
      canvas.drawPath(
        wall,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = Colors.white.withValues(alpha: 0.05),
      );
    }
    // Top-right wall (gy == 0)
    for (int gx = 0; gx < cols; gx++) {
      final c = IsoMath.gridToScreen(Vector2(gx.toDouble(), 0));
      final wall = Path()
        ..moveTo(c.x, c.y - h / 2)
        ..lineTo(c.x + w / 2, c.y)
        ..lineTo(c.x + w / 2, c.y - wallH)
        ..lineTo(c.x, c.y - h / 2 - wallH)
        ..close();
      canvas.drawPath(
        wall,
        Paint()..color = gx.isEven ? const Color(0xFF140F20) : const Color(0xFF100C1A),
      );
      canvas.drawPath(
        wall,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = Colors.white.withValues(alpha: 0.05),
      );
    }
  }
}

class IsoInteractable extends PositionComponent
    with HasGameReference<IsoDungeonGame> {
  final InteractableKind kind;
  final Vector2 gridPos;
  bool resolved = false;
  double hp = 60;
  double _time = 0;

  IsoInteractable({
    required this.kind,
    required this.gridPos,
  }) : super(priority: IsoMath.depthPriority(gridPos, bias: 15)) {
    position = IsoMath.gridToScreen(gridPos);
  }

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
  }

  BaseClass? get requiredClass => switch (kind) {
        InteractableKind.crackedWall => BaseClass.berserker,
        InteractableKind.runeBridge => BaseClass.mage,
        InteractableKind.trapMechanism => BaseClass.archer,
        InteractableKind.lockedVault => BaseClass.assassin,
        InteractableKind.manaPillar => null,
      };

  String get label => switch (kind) {
        InteractableKind.crackedWall => 'Çatlak Duvar (Berserker)',
        InteractableKind.runeBridge => 'Rün Köprüsü (Büyücü)',
        InteractableKind.trapMechanism => 'Tuzak Mekanizması (Okçu)',
        InteractableKind.lockedVault => 'Kilitli Mahzen (Suikastçı)',
        InteractableKind.manaPillar => 'Mana Sütunu (Saldır/Boz)',
      };

  Color get color => switch (kind) {
        InteractableKind.crackedWall => const Color(0xFFFF2E55),
        InteractableKind.runeBridge => const Color(0xFF38BDF8),
        InteractableKind.trapMechanism => const Color(0xFF10B981),
        InteractableKind.lockedVault => const Color(0xFFA855F7),
        InteractableKind.manaPillar => const Color(0xFF22D3EE),
      };

  @override
  void render(Canvas canvas) {
    if (resolved) return;

    final pulse = 0.85 + sin(_time * 4) * 0.15;

    // Ground aura
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 58 * pulse, height: 29 * pulse),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = color.withValues(alpha: 0.7),
    );

    switch (kind) {
      case InteractableKind.manaPillar:
        final floatY = sin(_time * 3.5) * 3;
        // Lightning energy tether toward Boss Arena center
        if (game.boss != null && !game.boss!.isDead) {
          final delta = game.boss!.position - position;
          canvas.drawLine(
            Offset(0, -48 + floatY),
            Offset(delta.x, delta.y - 45),
            Paint()
              ..color = const Color(0xFF22D3EE).withValues(alpha: 0.45)
              ..strokeWidth = 2.5
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
          );
          canvas.drawLine(
            Offset(0, -48 + floatY),
            Offset(delta.x, delta.y - 45),
            Paint()
              ..color = Colors.white.withValues(alpha: 0.65)
              ..strokeWidth = 1.0,
          );
        }
        final ps = game.pillarSprite;
        if (ps != null) {
          ps.render(
            canvas,
            position: Vector2(-46, -90 + floatY),
            size: Vector2(92, 92),
          );
        }
        break;

      case InteractableKind.lockedVault:
        final cs = game.chestSprite;
        if (cs != null) {
          cs.render(
            canvas,
            position: Vector2(-34, -56),
            size: Vector2(68, 68),
          );
        }
        break;

      case InteractableKind.crackedWall:
        // Jagged Cracked Stone Monolith
        final rock = Path()
          ..moveTo(-22, 0)
          ..lineTo(-20, -44)
          ..lineTo(-4, -56)
          ..lineTo(18, -46)
          ..lineTo(22, 0)
          ..close();
        canvas.drawPath(rock, Paint()..color = const Color(0xFF272235));
        // Glowing magma cracks
        canvas.drawPath(
          Path()
            ..moveTo(-6, -46)
            ..lineTo(2, -30)
            ..lineTo(-8, -16)
            ..lineTo(4, -4),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.8
            ..color = color,
        );
        break;

      case InteractableKind.runeBridge:
        // Translucent Glowing Blue Arcane Energy Bridge
        final bridge = Path()
          ..moveTo(-42, 6)
          ..lineTo(0, -16)
          ..lineTo(42, 6)
          ..lineTo(0, 28)
          ..close();
        canvas.drawPath(
          bridge,
          Paint()
            ..color = const Color(0xFF38BDF8).withValues(alpha: 0.28)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
        );
        canvas.drawPath(
          bridge,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4
            ..color = const Color(0xFF38BDF8),
        );
        canvas.drawPath(
          Path()
            ..moveTo(0, -42)
            ..lineTo(12, -24)
            ..lineTo(0, -8)
            ..lineTo(-12, -24)
            ..close(),
          Paint()..color = const Color(0xFF7DD3FC),
        );
        break;

      case InteractableKind.trapMechanism:
        // Metallic Spike Trap Plate
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 42, height: 21),
          Paint()..color = const Color(0xFF1E293B),
        );
        for (final sx in [-10.0, 0.0, 10.0]) {
          canvas.drawPath(
            Path()
              ..moveTo(sx - 4, -2)
              ..lineTo(sx, -22)
              ..lineTo(sx + 4, -2)
              ..close(),
            Paint()..color = color,
          );
        }
        break;
    }
  }
}
