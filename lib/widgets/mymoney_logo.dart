import 'package:material_ui/material_ui.dart';

/// Crisp vector MyMoney brand mark: solid deep emerald (`#064635`) rounded
/// square with a bold centered geometric white capital `M`.
class MyMoneyLogo extends StatelessWidget {
  const MyMoneyLogo({
    super.key,
    this.size = 32,
    this.borderRadiusRatio = 0.22,
    this.backgroundColor = const Color(0xFF064635),
    this.foregroundColor = Colors.white,
  });

  final double size;
  final double borderRadiusRatio;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _MyMoneyLogoPainter(
          borderRadiusRatio: borderRadiusRatio,
          backgroundColor: backgroundColor,
          foregroundColor: foregroundColor,
        ),
      ),
    );
  }
}

class _MyMoneyLogoPainter extends CustomPainter {
  const _MyMoneyLogoPainter({
    required this.borderRadiusRatio,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final double borderRadiusRatio;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final radius = Radius.circular(size.shortestSide * borderRadiusRatio);
    final bgPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawRRect(RRect.fromRectAndRadius(rect, radius), bgPaint);

    // Exact normalized geometric M path matching assets/branding/mymoney_logo.svg
    final sx = size.width / 48.0;
    final sy = size.height / 48.0;
    final path = Path()
      ..moveTo(8.0 * sx, 35.0 * sy)
      ..lineTo(8.0 * sx, 13.0 * sy)
      ..lineTo(14.5 * sx, 13.0 * sy)
      ..lineTo(24.0 * sx, 25.4 * sy)
      ..lineTo(33.5 * sx, 13.0 * sy)
      ..lineTo(40.0 * sx, 13.0 * sy)
      ..lineTo(40.0 * sx, 35.0 * sy)
      ..lineTo(33.2 * sx, 35.0 * sy)
      ..lineTo(33.2 * sx, 23.1 * sy)
      ..lineTo(24.0 * sx, 34.0 * sy)
      ..lineTo(14.8 * sx, 23.1 * sy)
      ..lineTo(14.8 * sx, 35.0 * sy)
      ..close();

    final fgPaint = Paint()
      ..color = foregroundColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawPath(path, fgPaint);
  }

  @override
  bool shouldRepaint(covariant _MyMoneyLogoPainter oldDelegate) =>
      oldDelegate.backgroundColor != backgroundColor ||
      oldDelegate.foregroundColor != foregroundColor ||
      oldDelegate.borderRadiusRatio != borderRadiusRatio;
}
