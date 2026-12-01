/// Base exception for all expected, recoverable application errors.
class AppException implements Exception {
  const AppException({required this.code, required this.message, this.cause});

  /// Machine readable error code, e.g. `SAVE_DATA_ERROR`.
  final String code;

  /// Human readable description of the error.
  final String message;

  /// Optional underlying cause.
  final Object? cause;

  @override
  String toString() => 'AppException($code: $message)';

  @override
  bool operator ==(Object other) =>
      other is AppException && other.code == code && other.message == message;

  @override
  int get hashCode => Object.hash(code, message);
}

/// Thrown when the player save (local or cloud) cannot be read or written.
class SaveDataException extends AppException {
  SaveDataException({required super.message, super.cause})
    : super(code: 'SAVE_DATA_ERROR');

  @override
  String toString() => 'SaveDataException($message)';
}

/// Thrown when the save schema version is newer than the implemented version.
class SaveSchemaMigrationException extends AppException {
  SaveSchemaMigrationException({required super.message, super.cause})
    : super(code: 'SAVE_SCHEMA_MIGRATION_ERROR');

  @override
  String toString() => 'SaveSchemaMigrationException($message)';
}

/// Thrown when a cloud save operation fails.
class CloudSaveException extends AppException {
  CloudSaveException({required super.message, super.cause})
    : super(code: 'CLOUD_SAVE_ERROR');

  @override
  String toString() => 'CloudSaveException($message)';
}

/// Thrown when Firebase has not been configured or initialized yet.
class FirebaseNotConfiguredException extends AppException {
  FirebaseNotConfiguredException({required super.message, super.cause})
    : super(code: 'FIREBASE_NOT_CONFIGURED');

  @override
  String toString() => 'FirebaseNotConfiguredException($message)';
}
