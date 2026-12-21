/// High-level failure categories returned by the Firestore service.
enum FirestoreFailureType {
  permissionDenied,
  unauthenticated,
  notFound,
  invalidArgument,
  unavailable,
  deadlineExceeded,
  resourceExhausted,
  failedPrecondition,
  alreadyExists,
  aborted,
  cancelled,
  configuration,
  unknown,
}

/// A recoverable Firestore failure with a user-safe message.
///
/// The original Firestore error [code] is retained for diagnostics and logging,
/// but callers should display [message] rather than exposing technical details.
class FirestoreException implements Exception {
  const FirestoreException({
    required this.type,
    required this.message,
    this.code,
  });

  /// Creates an exception from a Cloud Firestore error code.
  factory FirestoreException.fromCode(String code) {
    final type = _typeForCode(code);

    return FirestoreException(
      type: type,
      message: _messageForType(type),
      code: code,
    );
  }

  /// The high-level failure category.
  final FirestoreFailureType type;

  /// A message that is safe to show to the user.
  final String message;

  /// The original Firestore error code, when one is available.
  final String? code;

  @override
  String toString() =>
      'FirestoreException(${type.name}, code: $code): $message';
}

FirestoreFailureType _typeForCode(String code) {
  switch (code) {
    case 'permission-denied':
      return FirestoreFailureType.permissionDenied;
    case 'unauthenticated':
      return FirestoreFailureType.unauthenticated;
    case 'not-found':
      return FirestoreFailureType.notFound;
    case 'invalid-argument':
      return FirestoreFailureType.invalidArgument;
    case 'unavailable':
      return FirestoreFailureType.unavailable;
    case 'deadline-exceeded':
      return FirestoreFailureType.deadlineExceeded;
    case 'resource-exhausted':
      return FirestoreFailureType.resourceExhausted;
    case 'failed-precondition':
      return FirestoreFailureType.failedPrecondition;
    case 'already-exists':
      return FirestoreFailureType.alreadyExists;
    case 'aborted':
      return FirestoreFailureType.aborted;
    case 'cancelled':
      return FirestoreFailureType.cancelled;
    case 'no-app':
    case 'invalid-api-key':
    case 'app-not-authorized':
      return FirestoreFailureType.configuration;
    default:
      return FirestoreFailureType.unknown;
  }
}

String _messageForType(FirestoreFailureType type) {
  switch (type) {
    case FirestoreFailureType.permissionDenied:
      return 'You do not have permission to access this data.';
    case FirestoreFailureType.unauthenticated:
      return 'Sign in to continue.';
    case FirestoreFailureType.notFound:
      return 'The requested document was not found.';
    case FirestoreFailureType.invalidArgument:
      return 'The request contains invalid data.';
    case FirestoreFailureType.unavailable:
      return 'The service is temporarily unavailable. '
          'Check your connection and try again.';
    case FirestoreFailureType.deadlineExceeded:
      return 'The request took too long. Try again.';
    case FirestoreFailureType.resourceExhausted:
      return 'Too many requests right now. Wait a moment and try again.';
    case FirestoreFailureType.failedPrecondition:
      return 'The request could not be completed in its current state.';
    case FirestoreFailureType.alreadyExists:
      return 'A document with this identifier already exists.';
    case FirestoreFailureType.aborted:
      return 'The operation was interrupted. Try again.';
    case FirestoreFailureType.cancelled:
      return 'The operation was cancelled.';
    case FirestoreFailureType.configuration:
      return 'The database is not configured correctly. '
          'Please try again later.';
    case FirestoreFailureType.unknown:
      return 'Something went wrong while accessing your data. '
          'Please try again.';
  }
}
