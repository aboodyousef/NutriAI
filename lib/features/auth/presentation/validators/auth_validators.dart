/// Client-side validation shared by the authentication forms.
abstract final class AuthValidators {
  static final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  static const int minimumPasswordLength = 6;
  static const int maximumDisplayNameLength = 60;

  /// Validates an email address used for sign-in, registration, or reset.
  static String? email(String? value) {
    final email = value?.trim() ?? '';

    if (email.isEmpty) {
      return 'Enter your email address.';
    }
    if (!_emailPattern.hasMatch(email)) {
      return 'Enter a valid email address.';
    }

    return null;
  }

  /// Validates the password field when signing in.
  static String? signInPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Enter your password.';
    }

    return null;
  }

  /// Validates a new password. Firebase requires at least six characters.
  static String? signUpPassword(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Create a password.';
    }
    if (value.length < minimumPasswordLength) {
      return 'Use at least $minimumPasswordLength characters.';
    }

    return null;
  }

  /// Confirms that the repeated password matches [password].
  static String? confirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'Confirm your password.';
    }
    if (value != password) {
      return 'Passwords do not match.';
    }

    return null;
  }

  /// Validates the display name captured during registration.
  static String? displayName(String? value) {
    final name = value?.trim() ?? '';

    if (name.isEmpty) {
      return 'Enter your name.';
    }
    if (name.length > maximumDisplayNameLength) {
      return 'Use $maximumDisplayNameLength characters or fewer.';
    }

    return null;
  }
}
