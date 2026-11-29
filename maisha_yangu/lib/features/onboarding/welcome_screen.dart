import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/state/app_preferences.dart';

/// §4.1 landing screen — the very first thing a signed-out user sees. Leads
/// into the same phone-OTP flow for both "Sign In" and "Create Account"
/// (there is only one account-creation mechanism: a new phone number
/// automatically becomes a new account on first OTP verify) — the two
/// buttons only change the copy shown on the next screen, not the mechanism.
///
/// Layout matches the approved reference exactly: the hero photo has no
/// card border and fades into the page background at its top/left edges
/// (assets/images/hero_wellness_fade.png) rather than sitting in a clipped
/// rounded rectangle, and the page ends in a two-tone decorative wave.
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  // Images are bundled, not network-fetched, but decoding a full-resolution
  // JPEG still costs a frame or two — enough to show a blank gap before it
  // pops in. Precaching once, up front, means the page only ever appears
  // fully ready, with a brief branded spinner standing in for that gap
  // instead of a half-drawn layout.
  bool _imagesReady = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_imagesReady) _precacheImages();
  }

  Future<void> _precacheImages() async {
    await Future.wait([
      precacheImage(const AssetImage('assets/images/logo_mark.png'), context),
      precacheImage(const AssetImage('assets/images/hero_wellness_fade.png'), context),
      // Also used by the home dashboard header, reached a few screens later
      // in the sign-in flow — warming it here means it's already decoded by
      // the time the user lands there, not just on this screen.
      precacheImage(const AssetImage('assets/images/hero_wellness.jpg'), context),
    ]);
    if (mounted) setState(() => _imagesReady = true);
  }

  void _goToPhoneEntry(BuildContext context, {required bool isSignUp}) {
    context.push('/onboarding/phone', extra: {'isSignUp': isSignUp});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final locale = ref.watch(localeProvider);

    if (!_imagesReady) {
      return Scaffold(
        body: Center(child: CircularProgressIndicator(color: colorScheme.primary)),
      );
    }

    return Scaffold(
      body: SafeArea(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: Alignment.topRight,
                          child: IconButton(
                            tooltip: l10n.onboardingChooseLanguage,
                            icon: const Icon(Icons.language_outlined),
                            onPressed: () {
                              final next = locale.languageCode == 'sw' ? const Locale('en') : const Locale('sw');
                              ref.read(localeProvider.notifier).state = next;
                            },
                          ),
                        ),
                        Image.asset('assets/images/logo_mark.png', height: 72),
                        const SizedBox(height: AppSpacing.sm),
                        RichText(
                          textAlign: TextAlign.center,
                          text: TextSpan(
                            style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
                            children: [
                              TextSpan(text: 'Maisha ', style: TextStyle(color: colorScheme.primary)),
                              TextSpan(text: 'Yangu', style: TextStyle(color: colorScheme.secondary)),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          l10n.onboardingTagline,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                fontStyle: FontStyle.italic,
                                color: colorScheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          l10n.onboardingHeroTitle,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(fontStyle: FontStyle.italic),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  // Full-bleed, edge-to-edge — no horizontal padding, no card
                  // clip — so the fade in the asset itself blends into the
                  // page rather than ending at a visible rectangle.
                  SizedBox(
                    height: 420,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned.fill(
                          child: Image.asset('assets/images/hero_wellness_fade.png', fit: BoxFit.cover, alignment: Alignment.topCenter),
                        ),
                        Positioned(
                          right: AppSpacing.md,
                          top: 16,
                          child: Column(
                            children: [
                              _ModuleBubble(icon: Icons.account_balance_wallet_outlined, color: colorScheme.primary),
                              const SizedBox(height: AppSpacing.sm),
                              _ModuleBubble(icon: Icons.favorite, color: colorScheme.secondary),
                              const SizedBox(height: AppSpacing.sm),
                              _ModuleBubble(icon: Icons.calendar_month_outlined, color: colorScheme.primary),
                              const SizedBox(height: AppSpacing.sm),
                              _ModuleBubble(icon: Icons.directions_run, color: colorScheme.secondary),
                              const SizedBox(height: AppSpacing.sm),
                              _ModuleBubble(icon: Icons.self_improvement, color: colorScheme.primary),
                              const SizedBox(height: AppSpacing.sm),
                              _ModuleBubble(icon: Icons.track_changes_outlined, color: colorScheme.secondary),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        FilledButton.icon(
                          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(AppTouchTarget.minimum)),
                          onPressed: () => _goToPhoneEntry(context, isSignUp: false),
                          icon: const Icon(Icons.person_outline),
                          label: Text(l10n.onboardingSignIn, style: const TextStyle(fontWeight: FontWeight.bold)),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(AppTouchTarget.minimum)),
                          onPressed: () => _goToPhoneEntry(context, isSignUp: true),
                          icon: const Icon(Icons.person_add_alt_outlined),
                          label: Text(l10n.onboardingCreateAccount, style: const TextStyle(fontWeight: FontWeight.bold)),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          l10n.onboardingFooterTagline,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                fontStyle: FontStyle.italic,
                                color: colorScheme.primary,
                              ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                      ],
                    ),
                  ),
                  SizedBox(
                    height: 90,
                    width: double.infinity,
                    child: CustomPaint(painter: _BottomWavePainter(colorScheme: colorScheme)),
                  ),
                ],
              ),
            ),
          ),
    );
  }
}

class _ModuleBubble extends StatelessWidget {
  const _ModuleBubble({required this.icon, required this.color});
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: Icon(icon, color: color, size: 22),
    );
  }
}

/// The two-tone purple/teal wave anchored to the bottom of the screen in the
/// reference design — purely decorative, drawn once behind the scrollable
/// content rather than as an image asset.
class _BottomWavePainter extends CustomPainter {
  _BottomWavePainter({required this.colorScheme});
  final ColorScheme colorScheme;

  @override
  void paint(Canvas canvas, Size size) {
    final waveHeight = size.height * 0.6;
    final baseY = size.height;

    final purplePath = Path()
      ..moveTo(0, baseY - waveHeight * 0.6)
      ..quadraticBezierTo(size.width * 0.28, baseY - waveHeight * 1.6, size.width * 0.55, baseY - waveHeight * 0.5)
      ..quadraticBezierTo(size.width * 0.72, baseY + waveHeight * 0.2, size.width, baseY - waveHeight * 0.4)
      ..lineTo(size.width, baseY)
      ..lineTo(0, baseY)
      ..close();
    canvas.drawPath(purplePath, Paint()..color = colorScheme.primary.withValues(alpha: 0.9));

    final tealPath = Path()
      ..moveTo(size.width * 0.35, baseY - waveHeight * 0.2)
      ..quadraticBezierTo(size.width * 0.62, baseY - waveHeight * 1.3, size.width, baseY - waveHeight * 0.3)
      ..lineTo(size.width, baseY)
      ..lineTo(size.width * 0.35, baseY)
      ..close();
    canvas.drawPath(tealPath, Paint()..color = colorScheme.secondary.withValues(alpha: 0.85));
  }

  @override
  bool shouldRepaint(covariant _BottomWavePainter oldDelegate) => oldDelegate.colorScheme != colorScheme;
}
