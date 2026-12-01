import 'package:my_little_town/core/constants/app_constants.dart';

/// Runtime application configuration.
class AppConfig {
  const AppConfig._();

  /// Full application name.
  static const String appName = kAppName;

  /// Short application tagline.
  static const String appTagline = kAppTagline;

  /// Name of the local Hive database.
  static final String hiveDatabaseName = kHiveDatabaseName;

  /// Hive box used for the local player save.
  static final String playerSaveBoxName = kPlayerSaveBoxName;

  /// Current player save schema version implemented by this build.
  static const int saveSchemaVersion = kPlayerSaveSchemaVersion;
}
