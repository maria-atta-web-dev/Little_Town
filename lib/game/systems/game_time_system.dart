/// In-game time and clock primitives for My Little Town: Pixel Days.
library;

/// Value object describing the in-game time.
///
/// Time is expressed as [day] (1 based) plus [secondsOfDay], where
/// [GameTime.secondsPerDay] is the length of an in-game day in seconds.
class GameTime {
  const GameTime({this.day = 1, this.secondsOfDay = 6 * 60 * 60});

  /// Number of seconds in an in-game day.
  static const int secondsPerDay = 24 * 60 * 60;

  /// Current in-game day. Days start at 1.
  final int day;

  /// Seconds of the current day, starting at 0.
  final int secondsOfDay;

  /// Creates a copy of this time with overridden fields.
  GameTime copyWith({int? day, int? secondsOfDay}) {
    return GameTime(
      day: day ?? this.day,
      secondsOfDay: secondsOfDay ?? this.secondsOfDay,
    );
  }

  /// Whether [secondsOfDay] falls inside the night window.
  static bool isNightTime(int secondsOfDay) {
    return secondsOfDay < 6 * 60 * 60 || secondsOfDay >= 20 * 60 * 60;
  }

  /// Whether it is currently night time in the game world.
  bool get isNight => isNightTime(secondsOfDay);

  /// Zero based hour of the game day.
  int get hour => (secondsOfDay ~/ (60 * 60)).clamp(0, 23).toInt();

  @override
  bool operator ==(Object other) =>
      other is GameTime &&
      other.day == day &&
      other.secondsOfDay == secondsOfDay;

  @override
  int get hashCode => Object.hash(day, secondsOfDay);
}

/// Drives the in-game clock for the day/night cycle.
class GameClock {
  GameClock({GameTime? time}) : _time = time ?? const GameTime();

  GameTime _time;

  GameTime get current => _time;

  /// Advances the clock by [elapsed].
  GameTime advance(Duration elapsed) {
    int seconds = _time.secondsOfDay + elapsed.inSeconds;
    int day = _time.day;

    if (seconds >= GameTime.secondsPerDay) {
      final int extraDays = seconds ~/ GameTime.secondsPerDay;
      day += extraDays;
      seconds %= GameTime.secondsPerDay;
    }

    _time = GameTime(day: day, secondsOfDay: seconds);
    return _time;
  }
}
