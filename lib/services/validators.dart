/// Form validators shared by the sign-up, login and profile screens.
/// Kept free of Flutter imports so they can be unit-tested directly.
class Validators {
  Validators._();

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final _phonePattern = RegExp(r'^\+?[0-9]{6,15}$');

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Email is required';
    if (!_emailPattern.hasMatch(v)) return 'Enter a valid email';
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  static String? fullName(String? value) {
    if (value == null || value.trim().isEmpty) return 'Full name is required';
    return null;
  }

  static String? phone(String? value) {
    final v = normalizePhone(value ?? '');
    if (v.isEmpty) return 'Phone is required';
    if (!_phonePattern.hasMatch(v)) {
      return 'Use digits only, optionally starting with +';
    }
    return null;
  }

  /// Rate per km in euros, 0.00–1.00 with at most two decimals (the column
  /// is numeric(5,2)). A comma is accepted because Slovenian keyboards
  /// use it as the decimal separator.
  static String? ratePerKm(String? value) {
    final v = (value ?? '').trim().replaceAll(',', '.');
    if (v.isEmpty) return 'Rate is required';
    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(v)) {
      return 'Use a number like 0.10';
    }
    final rate = double.parse(v);
    if (rate > 1) return 'Rate must be between 0.00 and 1.00';
    return null;
  }

  /// Parses a rate that already passed [ratePerKm].
  static double parseRate(String value) =>
      double.parse(value.trim().replaceAll(',', '.'));

  /// Departure must be strictly in the future relative to [now].
  static String? departure(DateTime? value, DateTime now) {
    if (value == null) return 'Choose a departure date and time';
    if (!value.isAfter(now)) return 'Departure must be in the future';
    return null;
  }

  /// Users often type spaces in numbers ("+386 40 123 456"); the tel:/wa.me
  /// links used later need them removed, so we store the compact form.
  static String normalizePhone(String value) =>
      value.replaceAll(' ', '').trim();
}
