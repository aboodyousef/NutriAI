/// High-level failure categories returned by the authentication service.
enum AuthFailureType {
  emailAlreadyInUse,
  invalidEmail,
  weakPassword,
  invalidCredentials,
  userNotFound,
  userDisabled,
  tooManyRequests,
  networkRequestFailed,
  operationNotAllowed,
  requiresRecentLogin,
  sessionExpired,
  configuration,
  unknown,
}

/// A recoverable authentication failure with a user-safe message.
///
/// The original Firebase error [code] is retained for diagnostics and logging,
/// but callers should display [message] rather than exposing technical details.
class AuthException implements Exception {
  const AuthException({required this.type, required this.message, this.code});

  /// Creates an exception from a Firebase Authentication error code.
  factory AuthException.fromCode(String code) {
    final type = _typeForCode(code);

    return AuthException(
      type: type,
      message: _messageForType(type),
      code: code,
    );
  }

  /// The high-level failure category.
  final AuthFailureType type;

  /// A message that is safe to show to the user.
  final String message;

  /// The original Firebase error code, when one is available.
  final String? code;

  @override
  String toString() => 'AuthException(${type.name}, code: $code): $message';
}

AuthFailureType _typeForCode(String code) {
  switch (code) {
    case 'email-already-in-use':
      return AuthFailureType.emailAlreadyInUse;
    case 'invalid-email':
    case 'missing-email':
      return AuthFailureType.invalidEmail;
    case 'weak-password':
    case 'missing-password':
      return AuthFailureType.weakPassword;
    case 'wrong-password':
    case 'invalid-credential':
      return AuthFailureType.invalidCredentials;
    case 'user-not-found':
      return AuthFailureType.userNotFound;
    case 'user-disabled':
      return AuthFailureType.userDisabled;
    case 'too-many-requests':
      return AuthFailureType.tooManyRequests;
    case 'network-request-failed':
      return AuthFailureType.networkRequestFailed;
    case 'operation-not-allowed':
      return AuthFailureType.operationNotAllowed;
    case 'requires-recent-login':
      return AuthFailureType.requiresRecentLogin;
    case 'user-token-expired':
    case 'invalid-user-token':
      return AuthFailureType.sessionExpired;
    case 'invalid-api-key':
    case 'app-not-authorized':
    case 'no-app':
    case 'unauthorized-continue-uri':
    case 'missing-continue-uri':
    case 'invalid-continue-uri':
      return AuthFailureType.configuration;
    default:
      return AuthFailureType.unknown;
  }
}

String _messageForType(AuthFailureType type) {
  switch (type) {
    case AuthFailureType.emailAlreadyInUse:
      return 'An account with this email address already exists.';
    case AuthFailureType.invalidEmail:
      return 'Enter a valid email address.';
    case AuthFailureType.weakPassword:
      return 'Choose a password with at least 6 characters.';
    case AuthFailureType.invalidCredentials:
      return 'The email or password is incorrect.';
    case AuthFailureType.userNotFound:
      return 'No account was found for this email address.';
    case AuthFailureType.userDisabled:
      return 'This account has been disabled. Contact support for help.';
    case AuthFailureType.tooManyRequests:
      return 'Too many attempts. Wait a moment and try again.';
    case AuthFailureType.networkRequestFailed:
      return 'Check your internet connection and try again.';
    case AuthFailureType.operationNotAllowed:
      return 'Email and password sign-in is not enabled for this app.';
    case AuthFailureType.requiresRecentLogin:
      return 'Sign in again to continue.';
    case AuthFailureType.sessionExpired:
      return 'Your session has expired. Sign in again.';
    case AuthFailureType.configuration:
      return 'Authentication is not configured correctly. '
          'Please try again later.';
    case AuthFailureType.unknown:
      return 'Something went wrong while authenticating. Please try again.';
  }
}
