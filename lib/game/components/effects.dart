import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

class SlashArcEffect extends PositionComponent {
  final double facing; // 1 or -1
  final double radius;
  final double startAngle;
  final double sweepAngle;
  final Color color;
  final double duration;
  double _elapsed = 0;

  SlashArcEffect({
    required Vector2 position,
    required this.facing,
    this.radius = 78,
    this.startAngle = -0.9,
    this.sweepAngle = 1.8,
    this.color = const Color(0xFFFF2E55),
    this.duration = 0.20,
  }) : super(position: position, anchor: Anchor.center, priority: 15);

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt;
    if (_elapsed >= duration) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final t = (_elapsed / duration).clamp(0.0, 1.0);
    final alpha = (1.0 - t);
    canvas.save();
    if (facing < 0) {
      canvas.scale(-1, 1);
    }

    final rect = Rect.fromCircle(center: Offset.zero, radius: radius * (0.9 + 0.2 * t));

    // Outer glow
    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18 * (1.0 - t * 0.5)
      ..strokeCap = StrokeCap.round
      ..color = color.withValues(alpha: alpha * 0.45)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawArc(rect, startAngle, sweepAngle, false, glowPaint);

    // Core blade arc
    final corePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7 * (1.0 - t * 0.4)
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: alpha * 0.95);
    canvas.drawArc(rect, startAngle, sweepAngle, false, corePaint);

    canvas.restore();
  }
}

class ShadowAfterimage extends PositionComponent {
  final double facing;
  final double bodyHeight;
  final Color tint;
  double _elapsed = 0;
  final double duration = 0.26;

  ShadowAfterimage({
    required Vector2 position,
    required this.facing,
    this.bodyHeight = 76,
    this.tint = const Color(0xFF7C3AED),
  }) : super(position: position, anchor: Anchor.bottomCenter, priority: 4);

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt;
    if (_elapsed >= duration) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final alpha = (1.0 - _elapsed / duration).clamp(0.0, 1.0) * 0.55;
    final paint = Paint()..color = tint.withValues(alpha: alpha);

    canvas.save();
    if (facing < 0) canvas.scale(-1, 1);

    // Silhouette body
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-14, -bodyHeight * 0.78, 28, bodyHeight * 0.55),
        const Radius.circular(8),
      ),
      paint,
    );
    // Head
    canvas.drawCircle(Offset(0, -bodyHeight * 0.88), 11, paint);
    // Flowing cape trail
    final capePath = Path()
      ..moveTo(-4, -bodyHeight * 0.72)
      ..lineTo(-34, -bodyHeight * 0.35)
      ..lineTo(-18, -bodyHeight * 0.2)
      ..lineTo(4, -bodyHeight * 0.55)
      ..close();
    canvas.drawPath(capePath, paint);
    canvas.restore();
  }
}

class _Spark {
  Vector2 pos;
  Vector2 vel;
  double size;
  Color color;
  _Spark(this.pos, this.vel, this.size, this.color);
}

class ImpactSparks extends PositionComponent {
  final List<_Spark> _sparks = [];
  double _elapsed = 0;
  final double duration;

  ImpactSparks({
    required Vector2 position,
    Color color = const Color(0xFFFF3B5C),
    int count = 12,
    double speed = 260,
    this.duration = 0.35,
  }) : super(position: position, priority: 20) {
    final rng = Random();
    for (int i = 0; i < count; i++) {
      final angle = rng.nextDouble() * pi * 2;
      final mag = speed * (0.35 + rng.nextDouble() * 0.85);
      _sparks.add(
        _Spark(
          Vector2.zero(),
          Vector2(cos(angle) * mag, sin(angle) * mag - 60),
          2.5 + rng.nextDouble() * 4.5,
          i % 3 == 0 ? Colors.white : color,
        ),
      );
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt;
    for (final s in _sparks) {
      s.vel.y += 650 * dt;
      s.pos += s.vel * dt;
    }
    if (_elapsed >= duration) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final alpha = (1.0 - _elapsed / duration).clamp(0.0, 1.0);
    for (final s in _sparks) {
      final paint = Paint()..color = s.color.withValues(alpha: alpha);
      canvas.drawCircle(Offset(s.pos.x, s.pos.y), s.size * alpha, paint);
    }
  }
}

class ShockwaveRing extends PositionComponent {
  final Color color;
  final double maxRadius;
  final double duration;
  double _elapsed = 0;

  ShockwaveRing({
    required Vector2 position,
    this.color = const Color(0xFF9333EA),
    this.maxRadius = 150,
    this.duration = 0.32,
  }) : super(position: position, priority: 14);

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt;
    if (_elapsed >= duration) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final t = (_elapsed / duration).clamp(0.0, 1.0);
    final alpha = 1.0 - t;
    final r = maxRadius * Curves.easeOut.transform(t);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6 * (1.0 - t * 0.6)
      ..color = color.withValues(alpha: alpha);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: r * 2, height: r * 0.55),
      paint,
    );
  }
}

class ShadowSpikeEffect extends PositionComponent {
  final double spikeHeight;
  final Color color;
  double _elapsed = 0;
  final double duration = 0.45;

  ShadowSpikeEffect({
    required Vector2 position,
    double height = 115,
    this.color = const Color(0xFFA855F7),
  })  : spikeHeight = height,
        super(position: position, priority: 14);

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt;
    if (_elapsed >= duration) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final t = (_elapsed / duration).clamp(0.0, 1.0);
    final grow = t < 0.25 ? (t / 0.25) : 1.0;
    final alpha = t > 0.55 ? (1.0 - (t - 0.55) / 0.45) : 1.0;
    final h = spikeHeight * grow;

    final path = Path()
      ..moveTo(-14, 0)
      ..lineTo(0, -h)
      ..lineTo(14, 0)
      ..close();

    canvas.drawPath(
      path,
      Paint()..color = const Color(0xFF0E0818).withValues(alpha: alpha),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = color.withValues(alpha: alpha),
    );
  }
}

class FloatingDamageText extends PositionComponent {
  final String text;
  final bool isCrit;
  final Color color;
  double _elapsed = 0;
  final double duration = 0.72;
  double _vy = -95;

  FloatingDamageText({
    required Vector2 position,
    required this.text,
    this.isCrit = false,
    this.color = Colors.white,
  }) : super(position: position, anchor: Anchor.center, priority: 30);

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt;
    position.y += _vy * dt;
    _vy += 120 * dt;
    if (_elapsed >= duration) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final alpha = (1.0 - (_elapsed / duration).clamp(0.0, 1.0));
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: (isCrit ? const Color(0xFFFFD166) : color).withValues(alpha: alpha),
          fontSize: isCrit ? 24 : 18,
          fontWeight: FontWeight.w900,
          shadows: [
            Shadow(
              color: Colors.black.withValues(alpha: alpha),
              blurRadius: 4,
              offset: const Offset(1, 1),
            ),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
  }
}
