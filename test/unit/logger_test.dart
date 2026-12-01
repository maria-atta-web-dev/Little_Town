import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_town/core/logging/logger.dart';

void main() {
  group('ListLogger', () {
    test('stores entries at or above the minimum level', () {
      final ListLogger logger = ListLogger(minimumLevel: LogLevel.warning);

      logger.log(LogEntry(level: LogLevel.debug, message: 'debug message'));
      logger.log(LogEntry(level: LogLevel.warning, message: 'warning message'));

      expect(logger.entries.length, 1);
      expect(logger.entries.single.message, 'warning message');
    });

    test('stores all entries when minimum level is debug', () {
      final ListLogger logger = ListLogger();

      logger.log(LogEntry(level: LogLevel.error, message: 'error message'));

      expect(logger.entries.length, 1);
      expect(logger.entries.single.level, LogLevel.error);
    });
  });
}
