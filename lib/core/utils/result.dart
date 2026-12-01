/// Result types used to avoid throwing exceptions for expected failures.
library;

sealed class Result<T> {
  const Result();
}

/// Successful execution result.
final class Success<T> extends Result<T> {
  Success(this.value);

  final T value;
}

/// Failed execution result.
final class Failure<T> extends Result<T> {
  Failure(this.error);

  final Object error;
}

/// Creates a successful result carrying [value].
Result<T> resultSuccess<T>(T value) => Success<T>(value);

/// Creates a failed result carrying [error].
Result<T> resultFailure<T>(Object error) => Failure<T>(error);
