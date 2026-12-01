import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_town/game/systems/game_time_system.dart';

void main() {
  group('GameTime', () {
    test('defaults to day 1 at 06:00', () {
      const GameTime time = GameTime();

      expect(time.day, 1);
      expect(time.secondsOfDay, 6 * 60 * 60);
      expect(time.hour, 6);
    });

    test('copyWith overrides fields', () {
      const GameTime time = GameTime();

      final GameTime updated = time.copyWith(
        day: 2,
        secondsOfDay: 21 * 60 * 60,
      );

      expect(updated.day, 2);
      expect(updated.secondsOfDay, 21 * 60 * 60);
      expect(updated, isNot(same(time)));
    });

    test('isNight reports night hours', () {
      expect(GameTime.isNightTime(0), isTrue);
      expect(GameTime.isNightTime(21 * 60 * 60), isTrue);
      expect(GameTime.isNightTime(12 * 60 * 60), isFalse);
    });
  });

  group('GameClock', () {
    test('starts with the provided time', () {
      const GameTime start = GameTime(day: 3, secondsOfDay: 8 * 60 * 60);
      final GameClock clock = GameClock(time: start);

      expect(clock.current, start);
    });

    test('advances the clock by the elapsed duration', () {
      final GameClock clock = GameClock(
        time: const GameTime(secondsOfDay: 6 * 60 * 60),
      );

      final GameTime advanced = clock.advance(const Duration(hours: 3));

      expect(advanced.secondsOfDay, 9 * 60 * 60);
      expect(advanced.day, 1);
    });

    test('wraps into the next day after a full day of play', () {
      final GameClock clock = GameClock(
        time: const GameTime(secondsOfDay: 6 * 60 * 60),
      );

      final GameTime nextDay = clock.advance(const Duration(hours: 24));

      expect(nextDay.day, 2);
      expect(nextDay.secondsOfDay, 6 * 60 * 60);
    });
  });
}
