import 'package:material_ui/material_ui.dart';

/// Crisp, flat geometric SignalDesk founder-OS mark:
/// Two stacked obsidian/stone bars + one Signal Coral (#E85D2A) action notch.
class SignalDeskLogo extends StatelessWidget {
  final double size;
  final bool showWordmark;
  final bool compact;
  final bool? onDark;

  const SignalDeskLogo({
    super.key,
    this.size = 48,
    this.showWordmark = false,
    this.compact = false,
    this.onDark,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = onDark ?? (Theme.of(context).brightness == Brightness.dark);
    final markColor = isDark ? const Color(0xFFF7F5F0) : const Color(0xFF0D0E10);
    const coralColor = Color(0xFFE85D2A);

    final mark = SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _SignalDeskLogoPainter(
          markColor: markColor,
          coralColor: coralColor,
        ),
      ),
    );

    if (compact || !showWordmark) return mark;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        SizedBox(width: size * 0.28),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'SIGNALDESK',
              style: TextStyle(
                color: markColor,
                fontSize: size * 0.42,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.4,
                height: 1.0,
              ),
            ),
            Text(
              '2027 OS',
              style: TextStyle(
                color: isDark ? const Color(0xFF9CA0A8) : const Color(0xFF3F4249),
                fontSize: size * 0.22,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.2,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SignalDeskLogoPainter extends CustomPainter {
  final Color markColor;
  final Color coralColor;

  const _SignalDeskLogoPainter({
    required this.markColor,
    required this.coralColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final barPaint = Paint()..color = markColor;
    final coralPaint = Paint()..color = coralColor;

    // Top horizontal execution bar
    canvas.drawRect(
      Rect.fromLTWH(
        size.width * 0.12,
        size.height * 0.22,
        size.width * 0.76,
        size.height * 0.18,
      ),
      barPaint,
    );

    // Bottom left structural bar
    canvas.drawRect(
      Rect.fromLTWH(
        size.width * 0.12,
        size.height * 0.54,
        size.width * 0.48,
        size.height * 0.18,
      ),
      barPaint,
    );

    // Signal Coral action/leverage notch
    canvas.drawRect(
      Rect.fromLTWH(
        size.width * 0.68,
        size.height * 0.54,
        size.width * 0.20,
        size.height * 0.24,
      ),
      coralPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _SignalDeskLogoPainter oldDelegate) {
    return oldDelegate.markColor != markColor ||
        oldDelegate.coralColor != coralColor;
  }
}
