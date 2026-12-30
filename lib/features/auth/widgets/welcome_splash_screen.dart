import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/widgets/mymoney_logo.dart';
import 'package:mymoney/features/auth/services/auth_service.dart';
import 'package:mymoney/features/auth/widgets/welcome_auth_screen.dart';
import 'package:mymoney/widgets/app_animations.dart';

class WelcomeSplashScreen extends StatefulWidget {
  const WelcomeSplashScreen({
    super.key,
    required this.authService,
    this.isReady = true,
  });

  final AuthService authService;
  final bool isReady;

  @override
  State<WelcomeSplashScreen> createState() => _WelcomeSplashScreenState();
}

class _WelcomeSplashScreenState extends State<WelcomeSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController = AnimationController(
    vsync: this,
    duration: MotionTokens.resolveDuration(context, MotionTokens.normal),
  )..forward();

  void _openAuth(AuthInitialMode mode) {
    Navigator.of(context).push(
      AnimatedScreenRoute<void>(
        builder: (_) => WelcomeAuthScreen(
          authService: widget.authService,
          initialMode: mode,
          onAuthCompleted: () {
            Navigator.of(context).popUntil((route) => route.isFirst);
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final foreground = theme.colorScheme.onSurface;
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: FadeTransition(
                opacity: CurvedAnimation(
                  parent: _entranceController,
                  curve: Curves.easeOutCubic,
                ),
                child: SlideTransition(
                  position:
                      Tween<Offset>(
                        begin: const Offset(0, 0.035),
                        end: Offset.zero,
                      ).animate(
                        CurvedAnimation(
                          parent: _entranceController,
                          curve: Curves.easeOutCubic,
                        ),
                      ),
                  child: Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: accent.withValues(alpha: 0.28)),
                      boxShadow: [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.1),
                          blurRadius: 30,
                          offset: const Offset(0, 16),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const MyMoneyLogo(
                              size: 48,
                              borderRadiusRatio: 0.3,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'MyMoney',
                              style: TextStyle(
                                color: MyMoneyLogo.titleColorFor(context),
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.5,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 32),
                        Text(
                          AppLocalizations.of(context).splashTagline,
                          style: TextStyle(
                            color: accent,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.4,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          AppLocalizations.of(context).splashHeadline,
                          style: TextStyle(
                            color: foreground,
                            fontFamily: 'Georgia',
                            fontSize: 38,
                            fontWeight: FontWeight.w700,
                            height: 1.08,
                            letterSpacing: -0.8,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          AppLocalizations.of(context).splashBody,
                          style: TextStyle(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontSize: 15,
                            height: 1.55,
                          ),
                        ),
                        const SizedBox(height: 26),
                        _SplashFeature(
                          icon: Icons.receipt_long_rounded,
                          label: AppLocalizations.of(context).splashFeature1,
                        ),
                        const SizedBox(height: 12),
                        _SplashFeature(
                          icon: Icons.savings_outlined,
                          label: AppLocalizations.of(context).splashFeature2,
                        ),
                        const SizedBox(height: 30),
                        SizedBox(
                          width: double.infinity,
                          child: PressScaleButton(
                            onPressed: null,
                            child: FilledButton.icon(
                              key: const ValueKey('splash_get_started_btn'),
                              onPressed: widget.isReady
                                  ? () => _openAuth(AuthInitialMode.welcome)
                                  : null,
                              style: FilledButton.styleFrom(
                                backgroundColor: accent,
                                foregroundColor: theme.colorScheme.onPrimary,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                                shape: const StadiumBorder(),
                              ),
                              icon: widget.isReady
                                  ? const Icon(Icons.arrow_forward_rounded)
                                  : const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    ),
                              label: Text(
                                widget.isReady
                                    ? AppLocalizations.of(context).splashGetStarted
                                    : AppLocalizations.of(context).splashPreparing,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Center(
                          child: Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                AppLocalizations.of(
                                  context,
                                ).authAlreadyHaveAccount,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              TextButton(
                                key: const ValueKey('splash_sign_in_btn'),
                                onPressed: widget.isReady
                                    ? () => _openAuth(AuthInitialMode.login)
                                    : null,
                                style: TextButton.styleFrom(
                                  foregroundColor: accent,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 4,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: Text(
                                  AppLocalizations.of(context).authSignIn,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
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
      ),
    );
  }
}

class _SplashFeature extends StatelessWidget {
  const _SplashFeature({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 19, color: Theme.of(context).colorScheme.primary),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          label,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ],
  );
}
