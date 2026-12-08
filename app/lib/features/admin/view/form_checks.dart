/// Small input checks shared by the admin forms. Each returns the message to
/// show under the field, or null when the value is fine.
class FormChecks {
  static String? required(String? v, [String message = 'Required']) =>
      (v == null || v.trim().isEmpty) ? message : null;

  /// A whole number from 1 up to [max] (a typo like an extra zero is caught).
  static String? wholeNumber(String? v, {int max = 100000}) {
    final n = int.tryParse((v ?? '').trim());
    if (n == null || n <= 0) return 'Enter a whole number above 0';
    if (n > max) return 'Too large: the most allowed is $max';
    return null;
  }

  /// Text no longer than [max] characters, and not empty.
  static String? name(String? v, {int max = 60}) {
    final missing = required(v);
    if (missing != null) return missing;
    return v!.trim().length > max ? 'Keep it under $max characters' : null;
  }
}
