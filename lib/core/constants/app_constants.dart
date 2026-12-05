/// Central application-wide constants for My Little Town: Pixel Days.
library;

/// Marketing / UI name of the game.
const String kAppName = 'My Little Town: Pixel Days';

/// Short tagline shown in menus and loading screens.
const String kAppTagline = 'A cozy pixel farm life';

/// Name of the Hive (local) database used by the local save repository.
const String kHiveDatabaseName = 'my_little_town';

/// Hive box that stores the serialized [PlayerSave] JSON.
const String kPlayerSaveBoxName = 'player_save';

/// Key used to store the JSON encoded player save inside the Hive box.
const String kPlayerSaveBoxKey = 'playerSave';

/// Identifier used for the local player until anonymous account linking exists.
const String kDefaultPlayerId = 'local_player';

/// Firestore path segment: users/{uid}/gameSaves/main
const String kCloudUsersCollection = 'users';
const String kCloudGameSavesCollection = 'gameSaves';
const String kCloudSaveDocumentId = 'main';

/// Current player save schema version implemented by this release.
const int kPlayerSaveSchemaVersion = 3;
