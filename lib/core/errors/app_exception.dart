/// One error type for the whole app.
///
/// Services catch low-level errors (Firebase, network, JSON) and convert them
/// into an [AppException] with a friendly [message]. Screens can then show
/// that message directly without knowing where the error came from.
class AppException implements Exception {
  const AppException(this.message, {this.code});

  /// Text that is safe to show to the user.
  final String message;

  /// Optional technical code (e.g. a Firebase error code) for debugging.
  final String? code;

  @override
  String toString() => message;
}

/// The phone could not reach the server (offline, timeout, DNS failure).
/// Sync keeps the change queued and retries later.
class NetworkException extends AppException {
  const NetworkException([
    super.message = 'No internet connection. Changes will sync later.',
  ]) : super(code: 'network');
}

/// The server answered with an HTTP error status (e.g. 403, 404, 409).
class ApiException extends AppException {
  const ApiException(this.statusCode, String message)
      : super(message, code: 'http_$statusCode');

  final int statusCode;

  bool get isNotFound => statusCode == 404;
  bool get isConflict => statusCode == 409;
  bool get isPermissionProblem => statusCode == 401 || statusCode == 403;
}
