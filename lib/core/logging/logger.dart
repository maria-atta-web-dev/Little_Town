import 'package:flutter/foundation.dart';

/// Severity levels supported by the application logger.
enum LogLevel { debug, info, warning, error }

/// A single structured log entry.
class LogEntry {
  LogEntry({
    required this.level,
    required this.message,
    DateTime? timestamp,
    this.error,
    this.code,
    this.stackTrace,
  }) : timestamp = timestamp ?? DateTime.now();

  /// Severity of the log entry.
  final LogLevel level;

  /// Human readable log message.
  final String message;

  /// When the entry was created.
  final DateTime timestamp;

  /// Optional underlying error.
  final Object? error;

  /// Optional machine readable error code.
  final String? code;

  /// Optional stack trace.
  final StackTrace? stackTrace;

  String get formatted => '[$timestamp.toIso8601String}] $level: $message';
}

/// Contract for logging sinks used across the application.
abstract interface class Logger {
  void log(LogEntry entry);
}

/// Console logger used by the application in debug and release builds.
class ConsoleLogger implements Logger {
  @override
  void log(LogEntry entry) {
    // ignore: avoid_print
    debugPrint(entry.formatted);
    if (entry.error != null) {
      // ignore: avoid_print
      debugPrint('Error details: ${entry.error}');
    }
  }
}

/// In-memory logger used by tests and diagnostics screens.
class ListLogger implements Logger {
  ListLogger({this.minimumLevel = LogLevel.debug});

  final List<LogEntry> entries = <LogEntry>[];

  final LogLevel minimumLevel;

  @override
  void log(LogEntry entry) {
    if (entry.level.index >= minimumLevel.index) {
      entries.add(entry);
    }
  }
}
