import 'package:flutter/material.dart';

/// Minimal SignalFoundry-aligned SignalDesk logo mark:
/// 3 staggered vertical rounded bars in Coral (#E85D2A) on Matte Charcoal (#111214).
class SignalDeskLogo extends StatelessWidget {
  final double size;
  final Color backgroundColor;
  final Color markColor;

  const SignalDeskLogo({
    super.key,
    this.size = 48,
    this.backgroundColor = const Color(0xFF111214),
    this.markColor = const Color(0xFFE85D2A),
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _SignalDeskLogoPainter(
          backgroundColor: backgroundColor,
          markColor: markColor,
        ),
      ),
    );
  }
}

class _SignalDeskLogoPainter extends CustomPainter {
  final Color backgroundColor;
  final Color markColor;

  const _SignalDeskLogoPainter({
    required this.backgroundColor,
    required this.markColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = backgroundColor;
    final radius = Radius.circular(size.width * 0.22);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, radius),
      bgPaint,
    );

    final barPaint = Paint()..color = markColor;
    final barWidth = size.width * 0.14;
    final barRadius = Radius.circular(barWidth / 2);

    // Left bar (medium)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.24,
          size.height * 0.42,
          barWidth,
          size.height * 0.34,
        ),
        barRadius,
      ),
      barPaint,
    );

    // Center bar (tallest)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.43,
          size.height * 0.24,
          barWidth,
          size.height * 0.52,
        ),
        barRadius,
      ),
      barPaint,
    );

    // Right bar (short)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.62,
          size.height * 0.52,
          barWidth,
          size.height * 0.24,
        ),
        barRadius,
      ),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _SignalDeskLogoPainter oldDelegate) {
    return oldDelegate.backgroundColor != backgroundColor ||
        oldDelegate.markColor != markColor;
  }
}
