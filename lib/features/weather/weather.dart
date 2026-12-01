/// Weather feature module.
///
/// Phase 1 establishes the module boundary. Weather systems are implemented
/// in Phase 2.
library;

/// Contract of the weather feature module.
abstract class WeatherFeature {
  /// Identifier of the weather currently active.
  String get currentWeatherId;
}
