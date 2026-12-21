import 'package:material_ui/material_ui.dart';
import 'package:mymoney/core/motion/motion_tokens.dart';

class AuthMotionHeader extends StatelessWidget {
  const AuthMotionHeader({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    this.height = 124,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final double height;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: MotionTokens.resolveDuration(
          context,
          const Duration(milliseconds: 320),
        ),
        curve: Curves.easeOutCubic,
        child: Container(
          width: double.infinity,
          height: height,
          padding: const EdgeInsets.fromLTRB(18, 15, 36, 15),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color.lerp(scheme.primary, Colors.black, 0.22)!,
                scheme.primary,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                eyebrow.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: scheme.onPrimary.withValues(alpha: 0.86),
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: scheme.onPrimary,
                  fontFamily: 'Georgia',
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: scheme.onPrimary.withValues(alpha: 0.82),
                  fontSize: 11.5,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
        builder: (context, progress, child) => ClipRRect(
          borderRadius: BorderRadius.circular(17),
          child: Opacity(
            opacity: progress,
            child: Transform.translate(
              offset: Offset(12 * (1 - progress), 0),
              child: ClipPath(
                clipper: _AuthDiagonalSweepClipper(progress),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AuthDiagonalSweepClipper extends CustomClipper<Path> {
  const _AuthDiagonalSweepClipper(this.progress);

  final double progress;

  @override
  Path getClip(Size size) {
    final edge = size.width * progress;
    final diagonal = size.height * 0.78;
    return Path()
      ..moveTo(0, 0)
      ..lineTo((edge + diagonal).clamp(0.0, size.width), 0)
      ..lineTo(edge.clamp(0.0, size.width), size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(covariant _AuthDiagonalSweepClipper oldClipper) =>
      oldClipper.progress != progress;
}
