import 'package:material_ui/material_ui.dart';
import 'package:mymoney/services/amount_visibility_service.dart';

/// One-tap Eye Icon Toggle that masks/unmasks monetary amounts globally across
/// Normal View, Launcher View, headers, balances, and transaction lists.
class HideAmountToggleButton extends StatelessWidget {
  final Color? color;
  final double iconSize;
  final BoxConstraints? constraints;
  final EdgeInsetsGeometry? padding;

  const HideAmountToggleButton({
    super.key,
    this.color,
    this.iconSize = 20,
    this.constraints,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final service = AmountVisibilityService.instance;
    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        final hidden = service.isHidden;
        return Tooltip(
          message: hidden ? 'Show amounts' : 'Hide amounts',
          child: IconButton(
            key: const ValueKey('global_hide_amount_toggle'),
            constraints: constraints,
            style: padding != null
                ? IconButton.styleFrom(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: padding,
                  )
                : null,
            onPressed: () => service.toggle(),
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, anim) => ScaleTransition(
                scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
                child: FadeTransition(opacity: anim, child: child),
              ),
              child: Icon(
                hidden
                    ? Icons.visibility_off_rounded
                    : Icons.visibility_rounded,
                key: ValueKey(hidden),
                size: iconSize,
                color: color,
              ),
            ),
          ),
        );
      },
    );
  }
}
