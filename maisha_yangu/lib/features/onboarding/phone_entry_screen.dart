import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../core/auth/auth_providers.dart';
import '../../core/utilities/phone.dart';

/// §4.1: phone sign-up/sign-in, plus the date-of-birth capture the 18+ age
/// gate needs (§16.3 #1) — collected once, up front, rather than after a
/// failed attempt, so the flow never feels like a bait-and-switch.
class PhoneEntryScreen extends ConsumerStatefulWidget {
  const PhoneEntryScreen({super.key, this.isSignUp = false});

  // Cosmetic only (which headline shows) — "Sign In" and "Create Account" on
  // the landing screen both go through the same phone-OTP mechanism, since a
  // new phone number becomes a new account automatically on first verify.
  final bool isSignUp;

  @override
  ConsumerState<PhoneEntryScreen> createState() => _PhoneEntryScreenState();
}

class _PhoneEntryScreenState extends ConsumerState<PhoneEntryScreen> {
  final _phoneController = TextEditingController();
  DateTime? _dateOfBirth;
  String? _errorMessage;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  bool get _isAdult {
    if (_dateOfBirth == null) return false;
    final eighteenYearsAgo = DateTime.now().subtract(const Duration(days: 365 * 18 + 5));
    return _dateOfBirth!.isBefore(eighteenYearsAgo);
  }

  Future<void> _pickDateOfBirth() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().subtract(const Duration(days: 365 * 25)),
      firstDate: DateTime(1920),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _dateOfBirth = picked);
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final normalizedPhone = normalizeKenyanPhone(_phoneController.text);

    if (normalizedPhone == null) {
      setState(() => _errorMessage = 'Please enter a valid Kenyan phone number.');
      return;
    }
    if (_dateOfBirth == null) {
      setState(() => _errorMessage = l10n.dateOfBirthPrompt);
      return;
    }
    if (!_isAdult) {
      setState(() => _errorMessage = l10n.ageGateMessage);
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final devOtp = await ref.read(authRepositoryProvider).requestOtp(normalizedPhone);
      if (!mounted) return;
      context.push('/onboarding/otp', extra: {'phone': normalizedPhone, 'dateOfBirth': _dateOfBirth, 'devOtp': devOtp});
    } catch (e) {
      setState(() => _errorMessage = e.toString());
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                widget.isSignUp ? l10n.onboardingCreateAccount : l10n.authEnterPhone,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(hintText: '07xx xxx xxx', prefixIcon: Icon(Icons.phone_outlined)),
              ),
              const SizedBox(height: AppSpacing.md),
              OutlinedButton.icon(
                onPressed: _pickDateOfBirth,
                icon: const Icon(Icons.cake_outlined),
                label: Text(
                  _dateOfBirth == null
                      ? l10n.dateOfBirthPrompt
                      : '${_dateOfBirth!.day}/${_dateOfBirth!.month}/${_dateOfBirth!.year}',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                l10n.authAntiFraudNotice,
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(_errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error), textAlign: TextAlign.center),
              ],
              const SizedBox(height: AppSpacing.lg),
              ElevatedButton(
                onPressed: _isSubmitting ? null : _submit,
                child: _isSubmitting
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(l10n.authSendCode),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
