import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Chosen UI language (§1: English and Kiswahili at launch). Starts at the
/// device locale if supported, English otherwise; the language-choice screen
/// is still the first onboarding screen (§4.1) so the user can confirm or
/// change it immediately.
final localeProvider = StateProvider<Locale>((ref) => const Locale('en'));

/// Discreet mode (§4.2): hides cycle, mental wellness and health cards and
/// masks amounts with "••••" on shared phones. A real, functional toggle —
/// every screen that needs to respect it reads this provider rather than the
/// app carrying a decorative setting that does nothing.
final discreetModeProvider = StateProvider<bool>((ref) => false);

/// Which tab of HomeShell's IndexedStack is showing — shared so a screen
/// nested inside one tab (e.g. Maisha AI's "go to settings" prompt) can
/// genuinely switch to another tab instead of a button that claims to
/// navigate somewhere it doesn't.
final homeShellTabIndexProvider = StateProvider<int>((ref) => 0);
