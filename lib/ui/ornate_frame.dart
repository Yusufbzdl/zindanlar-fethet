import 'package:flutter/material.dart';

class OrnateTheme {
  static const Color obsidianDark = Color(0xFF0B0812);
  static const Color obsidianMid = Color(0xFF161022);
  static const Color goldLight = Color(0xFFFDE68A);
  static const Color goldMid = Color(0xFFD4AF37);
  static const Color goldDark = Color(0xFF785814);
  static const Color arcanePurple = Color(0xFFA855F7);

  static TextStyle titleStyle({
    double size = 16,
    Color color = goldLight,
    double letterSpacing = 1.4,
  }) {
    return TextStyle(
      fontFamily: 'Cinzel',
      fontFamilyFallback: const ['Georgia', 'serif'],
      fontSize: size,
      fontWeight: FontWeight.w900,
      color: color,
      letterSpacing: letterSpacing,
      shadows: [
        Shadow(color: Colors.black.withValues(alpha: 0.9), blurRadius: 6, offset: const Offset(0, 2)),
      ],
    );
  }
}

class OrnatePanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? glowColor;
  final double borderRadius;

  const OrnatePanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(12),
    this.glowColor,
    this.borderRadius = 10,
  });

  @override
  Widget build(BuildContext context) {
    final glow = glowColor ?? OrnateTheme.arcanePurple;
    return CustomPaint(
      painter: _OrnateCornerPainter(borderRadius: borderRadius),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(borderRadius),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xEB150F21),
              Color(0xF00B0812),
            ],
          ),
          border: Border.all(
            color: OrnateTheme.goldMid,
            width: 1.8,
          ),
          boxShadow: [
            BoxShadow(
              color: glow.withValues(alpha: 0.22),
              blurRadius: 14,
              spreadRadius: 1,
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.75),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: child,
      ),
    );
  }
}

class _OrnateCornerPainter extends CustomPainter {
  final double borderRadius;
  _OrnateCornerPainter({required this.borderRadius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = OrnateTheme.goldLight
      ..style = PaintingStyle.fill;

    // 4 Corner diamond rivets
    const offset = 6.0;
    final corners = [
      const Offset(offset, offset),
      Offset(size.width - offset, offset),
      Offset(offset, size.height - offset),
      Offset(size.width - offset, size.height - offset),
    ];
    for (final c in corners) {
      final path = Path()
        ..moveTo(c.dx, c.dy - 3.5)
        ..lineTo(c.dx + 3.5, c.dy)
        ..lineTo(c.dx, c.dy + 3.5)
        ..lineTo(c.dx - 3.5, c.dy)
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _OrnateCornerPainter oldDelegate) => false;
}
