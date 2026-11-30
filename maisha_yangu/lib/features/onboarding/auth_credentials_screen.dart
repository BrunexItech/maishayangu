import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../core/auth/auth_providers.dart';

/// Standard email + password sign-up/sign-in, plus the date-of-birth capture
/// the 18+ age gate needs (§16.3 #1) on sign-up — collected up front, not
/// after a failed attempt, so the flow never feels like a bait-and-switch.
class AuthCredentialsScreen extends ConsumerStatefulWidget {
  const AuthCredentialsScreen({super.key, this.isSignUp = false});

  final bool isSignUp;

  @override
  ConsumerState<AuthCredentialsScreen> createState() => _AuthCredentialsScreenState();
}

class _AuthCredentialsScreenState extends ConsumerState<AuthCredentialsScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  DateTime? _dateOfBirth;
  String? _errorMessage;
  bool _isSubmitting = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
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

  bool get _isValidEmail => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(_emailController.text.trim());

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (!_isValidEmail) {
      setState(() => _errorMessage = l10n.authInvalidEmail);
      return;
    }
    if (password.length < 8) {
      setState(() => _errorMessage = l10n.authPasswordTooShort);
      return;
    }
    if (widget.isSignUp) {
      if (password != _confirmPasswordController.text) {
        setState(() => _errorMessage = l10n.authPasswordMismatch);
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
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final auth = ref.read(authRepositoryProvider);
      if (widget.isSignUp) {
        await auth.register(email: email, password: password, dateOfBirth: _dateOfBirth!, deviceName: 'Android device');
      } else {
        await auth.login(email: email, password: password, deviceName: 'Android device');
      }
      if (!mounted) return;
      context.go('/home');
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
      appBar: AppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.isSignUp ? l10n.onboardingCreateAccount : l10n.onboardingSignIn,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.lg),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration: InputDecoration(labelText: l10n.authEmailLabel, prefixIcon: const Icon(Icons.mail_outline)),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                autofillHints: [widget.isSignUp ? AutofillHints.newPassword : AutofillHints.password],
                decoration: InputDecoration(
                  labelText: l10n.authPasswordLabel,
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
              ),
              if (widget.isSignUp) ...[
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: _confirmPasswordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(labelText: l10n.authConfirmPasswordLabel, prefixIcon: const Icon(Icons.lock_outline)),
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
              ],
              const SizedBox(height: AppSpacing.md),
              Text(l10n.authAntiFraudNotice, style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center),
              if (_errorMessage != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(_errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error), textAlign: TextAlign.center),
              ],
              const SizedBox(height: AppSpacing.lg),
              ElevatedButton(
                onPressed: _isSubmitting ? null : _submit,
                child: _isSubmitting
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(widget.isSignUp ? l10n.authCreateAccountButton : l10n.authSignInButton),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
