/// Form validation rules used by every form in the app.
///
/// Each method follows Flutter's validator pattern:
/// return `null` when the value is valid, or an error message to show
/// underneath the text field when it is not.
class Validators {
  Validators._();

  static final RegExp _emailPattern = RegExp(
    r'^[\w.+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}$',
  );

  static String? name(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Please enter your name';
    }
    if (text.length < 2) {
      return 'Name must be at least 2 characters';
    }
    if (text.length > 50) {
      return 'Name must be 50 characters or fewer';
    }
    return null;
  }

  static String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Please enter your email address';
    }
    if (!_emailPattern.hasMatch(text)) {
      return 'Please enter a valid email address';
    }
    return null;
  }

  /// Strong password rule used when CREATING an account.
  static String? newPassword(String? value) {
    final text = value ?? '';
    if (text.isEmpty) {
      return 'Please enter a password';
    }
    if (text.length < 8) {
      return 'Password must be at least 8 characters';
    }
    if (!RegExp(r'[A-Za-z]').hasMatch(text)) {
      return 'Password must contain at least one letter';
    }
    if (!RegExp(r'[0-9]').hasMatch(text)) {
      return 'Password must contain at least one number';
    }
    return null;
  }

  /// Simple rule used when SIGNING IN (Firebase checks the real password).
  static String? loginPassword(String? value) {
    if ((value ?? '').isEmpty) {
      return 'Please enter your password';
    }
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    if ((value ?? '').isEmpty) {
      return 'Please confirm your password';
    }
    if (value != original) {
      return 'Passwords do not match';
    }
    return null;
  }

  /// Required text with a minimum and maximum length (titles, descriptions).
  static String? requiredText(
    String? value, {
    required String fieldName,
    int min = 1,
    int max = 100,
  }) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Please enter $fieldName';
    }
    if (text.length < min) {
      return '${_capitalise(fieldName)} must be at least $min characters';
    }
    if (text.length > max) {
      return '${_capitalise(fieldName)} must be $max characters or fewer';
    }
    return null;
  }

  /// Optional text that must not be longer than [max].
  static String? optionalText(String? value, {int max = 300}) {
    if ((value?.trim() ?? '').length > max) {
      return 'Please keep this under $max characters';
    }
    return null;
  }

  /// Money amount in LKR between [min] and [max], up to 2 decimal places.
  static String? amount(
    String? value, {
    String fieldName = 'an amount',
    double min = 1,
    double max = 10000000,
  }) {
    final text = (value ?? '').trim().replaceAll(',', '');
    if (text.isEmpty) {
      return 'Please enter $fieldName';
    }
    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(text)) {
      return 'Enter a number (up to 2 decimal places)';
    }
    final number = double.parse(text);
    if (number < min) {
      return 'Must be at least ${min.toStringAsFixed(0)}';
    }
    if (number > max) {
      return 'Must be ${max.toStringAsFixed(0)} or less';
    }
    return null;
  }

  /// Whole number between [min] and [max] (e.g. number of travellers).
  static String? wholeNumber(
    String? value, {
    required int min,
    required int max,
  }) {
    final text = (value ?? '').trim();
    final number = int.tryParse(text);
    if (number == null) {
      return 'Please enter a whole number';
    }
    if (number < min || number > max) {
      return 'Must be between $min and $max';
    }
    return null;
  }

  /// Converts validated amount text to a number ("12,500" -> 12500.0).
  static double parseAmount(String value) =>
      double.parse(value.trim().replaceAll(',', ''));

  static String _capitalise(String text) =>
      text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
}
