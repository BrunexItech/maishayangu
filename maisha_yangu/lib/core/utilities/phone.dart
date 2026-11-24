/// §1 product-wide convention: "Phone numbers | E.164 format; Kenya +254,
/// accept 07xx and 01xx input." Returns null (never throws) when the input
/// isn't a recognisable Kenyan number, so the UI can show its own plain
/// validation message.
String? normalizeKenyanPhone(String rawInput) {
  final digitsOnly = rawInput.trim().replaceAll(RegExp(r'[^\d+]'), '');

  if (RegExp(r'^\+254[17]\d{8}$').hasMatch(digitsOnly)) return digitsOnly;
  if (RegExp(r'^254[17]\d{8}$').hasMatch(digitsOnly)) return '+$digitsOnly';
  if (RegExp(r'^0[17]\d{8}$').hasMatch(digitsOnly)) return '+254${digitsOnly.substring(1)}';

  return null;
}
