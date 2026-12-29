import 'package:material_ui/material_ui.dart';

/// Crisp vector MyMoney brand mark: solid deep emerald (`#064635`) rounded
/// square with a bold centered geometric white capital `M`.
///
/// The brand color is intentionally locked to Deep Emerald regardless of light,
/// dark, custom, or per-account theme presets so the logo and app title always
/// stay unmistakably MyMoney.
class MyMoneyLogo extends StatelessWidget {
  /// Canonical Deep Emerald brand color (`#064635`).
  static const Color brandEmerald = Color(0xFF064635);

  /// Darker companion emerald for subtle brand gradients.
  static const Color brandEmeraldDark = Color(0xFF042F24);

  /// High-contrast emerald tint for brand title text on dark surfaces where
  /// `#064635` would lack sufficient contrast.
  static const Color brandEmeraldOnDark = Color(0xFF34D399);

  /// Returns a theme-independent high-contrast emerald color for the
  /// `MyMoney` app title text against the active surface brightness.
  static Color titleColorFor(
    BuildContext context, {
    Color? background,
  }) {
    if (background != null) {
      return background.computeLuminance() < 0.35
          ? brandEmeraldOnDark
          : brandEmerald;
    }
    return Theme.of(context).brightness == Brightness.dark
        ? brandEmeraldOnDark
        : brandEmerald;
  }

  const MyMoneyLogo({
    super.key,
    this.size = 32,
    this.borderRadiusRatio = 0.22,
    this.backgroundColor = brandEmerald,
    this.foregroundColor = Colors.white,
    this.showBorderOnDark = true,
  });

  final double size;
  final double borderRadiusRatio;
  final Color backgroundColor;
  final Color foregroundColor;
  final bool showBorderOnDark;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = showBorderOnDark &&
            isDark &&
            backgroundColor != Colors.transparent
        ? brandEmeraldOnDark.withValues(alpha: 0.42)
        : null;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _MyMoneyLogoPainter(
          borderRadiusRatio: borderRadiusRatio,
          backgroundColor: backgroundColor,
          foregroundColor: foregroundColor,
          borderColor: borderColor,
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
    this.borderColor,
  });

  final double borderRadiusRatio;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color? borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final radius = Radius.circular(size.shortestSide * borderRadiusRatio);
    final rrect = RRect.fromRectAndRadius(rect, radius);
    final bgPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawRRect(rrect, bgPaint);

    if (borderColor != null) {
      final strokePaint = Paint()
        ..color = borderColor!
        ..style = PaintingStyle.stroke
        ..strokeWidth = (size.shortestSide * 0.045).clamp(1.0, 2.2)
        ..isAntiAlias = true;
      canvas.drawRRect(rrect.deflate(strokePaint.strokeWidth / 2), strokePaint);
    }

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
      oldDelegate.borderRadiusRatio != borderRadiusRatio ||
      oldDelegate.borderColor != borderColor;
}
