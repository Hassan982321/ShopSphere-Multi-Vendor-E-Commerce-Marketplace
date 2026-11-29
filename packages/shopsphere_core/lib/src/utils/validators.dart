/// Form validators returning a readable message or null.
abstract final class Validators {
  static String? required(String? v, [String field = 'This field']) => (v == null || v.trim().isEmpty) ? '$field is required' : null;

  static String? email(String? v) {
    if (v == null || v.trim().isEmpty) return 'Email is required';
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim()) ? null : 'Enter a full email address, for example name@gmail.com';
  }

  static String? password(String? v) {
    if (v == null || v.isEmpty) return 'Password is required';
    if (v.length < 8) return 'Use at least 8 characters';
    if (!RegExp(r'[A-Za-z]').hasMatch(v) || !RegExp(r'\d').hasMatch(v)) return 'Use letters and at least one number';
    return null;
  }

  /// Pakistani mobile numbers: 03XXXXXXXXX or +923XXXXXXXXX.
  static String? pkPhone(String? v, {bool optional = false}) {
    if (v == null || v.trim().isEmpty) return optional ? null : 'Phone number is required';
    return normalisePkPhone(v) == null ? 'Enter a mobile number like 0300 1234567' : null;
  }

  static String? normalisePkPhone(String v) {
    final digits = v.replaceAll(RegExp(r'[^\d+]'), '');
    if (RegExp(r'^03\d{9}$').hasMatch(digits)) return '+92${digits.substring(1)}';
    if (RegExp(r'^\+923\d{9}$').hasMatch(digits)) return digits;
    if (RegExp(r'^923\d{9}$').hasMatch(digits)) return '+$digits';
    return null;
  }

  static String? positiveInt(String? v, [String field = 'Amount']) {
    final n = int.tryParse((v ?? '').replaceAll(',', '').trim());
    if (n == null) return '$field must be a number';
    if (n <= 0) return '$field must be more than 0';
    return null;
  }

  static String? nonNegativeInt(String? v, [String field = 'Value']) {
    final n = int.tryParse((v ?? '').replaceAll(',', '').trim());
    if (n == null) return '$field must be a number';
    if (n < 0) return '$field cannot be negative';
    return null;
  }

  static String? otp(String? v) => RegExp(r'^\d{6}$').hasMatch((v ?? '').trim()) ? null : 'Enter the 6-digit code';

  static int parseInt(String v) => int.parse(v.replaceAll(',', '').trim());

  /// Rupees with up to 2 decimals (paisa), e.g. "13,090.25".
  static double? parseMoney(String? v) {
    final s = (v ?? '').replaceAll(',', '').trim();
    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(s)) return null;
    return double.parse(s);
  }

  static String? money(String? v, String label, {num? max}) {
    final n = parseMoney(v);
    if (n == null) return 'Enter $label in rupees (up to 2 decimals)';
    if (n <= 0) return '$label must be more than zero';
    if (max != null && n > max + 0.0001) return 'Maximum Rs. ${max.toStringAsFixed(2)}';
    return null;
  }
}
