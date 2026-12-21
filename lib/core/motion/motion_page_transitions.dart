import 'package:material_ui/material_ui.dart';
import 'package:mymoney/core/motion/motion_tokens.dart';

class FintechPageTransitionsBuilder extends PageTransitionsBuilder {
  const FintechPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MotionTokens.reducedMotion(context)) return child;

    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.018, 0.008),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}
