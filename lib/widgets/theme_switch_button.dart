import 'package:material_ui/material_ui.dart';

/// Animated Day / Night Theme Switch inspired by the reference video toggle:
/// morphs smoothly between glowing nocturnal crescent moon and warm sunlit sun.
class AnimatedThemeSwitchButton extends StatelessWidget {
  final bool isDark;
  final bool compact;
  final ValueChanged<bool> onToggle;

  const AnimatedThemeSwitchButton({
    super.key,
    required this.isDark,
    this.compact = false,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Tooltip(
        message: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
        child: InkWell(
          onTap: () => onToggle(!isDark),
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 360),
            curve: Curves.easeOutCubic,
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: LinearGradient(
                colors: isDark
                    ? const [Color(0xFF131B2E), Color(0xFF1E293B)]
                    : const [Color(0xFFFEF3C7), Color(0xFFFDE68A)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: (isDark
                          ? const Color(0xFF60A5FA)
                          : const Color(0xFFF59E0B))
                      .withValues(alpha: 0.32),
                  blurRadius: 12,
                  spreadRadius: 1,
                ),
              ],
              border: Border.all(
                color: (isDark
                        ? const Color(0xFF60A5FA)
                        : const Color(0xFFF59E0B))
                    .withValues(alpha: 0.45),
              ),
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              transitionBuilder: (child, anim) =>
                  RotationTransition(turns: anim, child: child),
              child: Icon(
                isDark ? Icons.nights_stay_rounded : Icons.wb_sunny_rounded,
                key: ValueKey(isDark),
                size: 20,
                color: isDark
                    ? const Color(0xFF93C5FD)
                    : const Color(0xFFD97706),
              ),
            ),
          ),
        ),
      );
    }

    return Semantics(
      button: true,
      toggled: isDark,
      label: isDark ? 'Dark mode enabled. Tap for Light mode' : 'Light mode enabled. Tap for Dark mode',
      child: InkWell(
        onTap: () => onToggle(!isDark),
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 380),
          curve: Curves.easeOutCubic,
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: LinearGradient(
              colors: isDark
                  ? const [Color(0xFF0F172A), Color(0xFF1E293B)]
                  : const [Color(0xFFFFFBEB), Color(0xFFFEF3C7)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(
              color: (isDark
                      ? const Color(0xFF60A5FA)
                      : const Color(0xFFF59E0B))
                  .withValues(alpha: 0.4),
            ),
            boxShadow: [
              BoxShadow(
                color: (isDark
                        ? const Color(0xFF3B82F6)
                        : const Color(0xFFF59E0B))
                    .withValues(alpha: 0.22),
                blurRadius: 14,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Center(
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 220),
                        opacity: isDark ? 0.55 : 0.0,
                        child: const Text(
                          'Light',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFCBD5E1),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 220),
                        opacity: isDark ? 0.0 : 0.72,
                        child: const Text(
                          'Dark',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF92400E),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              AnimatedAlign(
                duration: const Duration(milliseconds: 360),
                curve: Curves.easeOutBack,
                alignment: isDark ? Alignment.centerRight : Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: 0.5,
                  child: Container(
                    height: 36,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: LinearGradient(
                        colors: isDark
                            ? const [Color(0xFF2563EB), Color(0xFF1D4ED8)]
                            : const [Color(0xFFF59E0B), Color(0xFFEA580C)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: (isDark
                                  ? const Color(0xFF60A5FA)
                                  : const Color(0xFFF59E0B))
                              .withValues(alpha: 0.45),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isDark
                                    ? Icons.nights_stay_rounded
                                    : Icons.wb_sunny_rounded,
                                size: 15,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                isDark ? 'Dark' : 'Light',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
