import '../logging/logger.dart';

/// Central error reporting facade.
class AppErrorHandler {
  AppErrorHandler._({Logger? logger}) : _logger = logger ?? ConsoleLogger();

  static final AppErrorHandler instance = AppErrorHandler._();

  final Logger _logger;

  /// Reports [error] with an optional machine readable [code].
  void handle(
    Object error, {
    String code = 'UNKNOWN_ERROR',
    StackTrace? stackTrace,
  }) {
    _logger.log(
      LogEntry(
        level: LogLevel.error,
        message: 'Error reported: $error',
        error: error,
        code: code,
        stackTrace: stackTrace,
      ),
    );
  }
}
