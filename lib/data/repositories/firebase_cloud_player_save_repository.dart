import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:my_little_town/core/constants/app_constants.dart';
import 'package:my_little_town/core/errors/exceptions.dart';
import 'package:my_little_town/data/models/player_save.dart';
import 'package:my_little_town/data/repositories/cloud_player_save_repository.dart';

/// Firebase backed implementation of [CloudPlayerSaveRepository].
///
/// All player data is stored under the authenticated user's UID at:
/// `users/{uid}/gameSaves/main`
///
/// The save document contains the full serialized [PlayerSave], including
/// quest progress, crafting state, fishing progress, cooking progress,
/// weather, season, and player position.
///
/// This implementation throws [FirebaseNotConfiguredException] when
/// Firebase has not been initialized.
class FirebaseCloudPlayerSaveRepository implements CloudPlayerSaveRepository {
  FirebaseCloudPlayerSaveRepository({this._firestore, this._auth});

  final FirebaseFirestore? _firestore;
  final FirebaseAuth? _auth;

  FirebaseFirestore get _firestoreInstance =>
      _firestore ?? FirebaseFirestore.instance;

  FirebaseAuth get _authInstance => _auth ?? FirebaseAuth.instance;

  /// Returns the authenticated user's UID, or throws if unauthenticated.
  String get _playerId {
    final String? uid = _authInstance.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      throw FirebaseNotConfiguredException(
        message: 'User is not authenticated for cloud save access.',
      );
    }
    return uid;
  }

  /// Returns the Firestore document reference for the player's save.
  DocumentReference _documentRef() {
    return _firestoreInstance
        .collection(kCloudUsersCollection)
        .doc(_playerId)
        .collection(kCloudGameSavesCollection)
        .doc(kCloudSaveDocumentId);
  }

  @override
  Future<void> upload(PlayerSave save) async {
    if (Firebase.apps.isEmpty) {
      throw FirebaseNotConfiguredException(
        message: 'Firebase has not been initialized yet.',
      );
    }

    try {
      await _documentRef().set(<String, dynamic>{
        'playerId': save.playerId,
        'schemaVersion': save.schemaVersion,
        'lastSavedAt': save.lastSavedAt?.toIso8601String(),
        'lastSyncedAt': DateTime.now().toIso8601String(),
        'coins': save.coins,
        'experience': save.experience,
        'energy': save.energy,
        'gameTimeDay': save.gameTimeDay,
        'gameTimeSeconds': save.gameTimeSeconds,
        'inventory': save.inventory,
        'farmPlots': save.farmPlots,
        'npcFriendships': save.npcFriendships,
        'animalStates': save.animalStates,
        'questStates': save.questStates,
        'recipeStates': save.recipeStates,
        'cookingRecipeStates': save.cookingRecipeStates,
        'fishingProgress': save.fishingProgress,
        'weatherState': save.weatherState,
        'seasonState': save.seasonState,
        'playerPosition': save.playerPosition,
        if (save.characterAppearance != null)
          'characterAppearance': save.characterAppearance!.toJson(),
      }, SetOptions(merge: true));
    } catch (error) {
      throw CloudSaveException(
        message: 'Failed to upload player save to cloud: $error',
        cause: error,
      );
    }
  }

  @override
  Future<PlayerSave?> download() async {
    if (Firebase.apps.isEmpty) {
      throw FirebaseNotConfiguredException(
        message: 'Firebase has not been initialized yet.',
      );
    }

    try {
      final DocumentSnapshot documentSnapshot = await _documentRef().get();

      if (!documentSnapshot.exists) {
        return null;
      }

      final dynamic data = documentSnapshot.data();
      if (data is Map) {
        return PlayerSave.fromJson(Map<String, dynamic>.from(data));
      }

      return null;
    } catch (error) {
      throw CloudSaveException(
        message: 'Failed to download player save from cloud: $error',
        cause: error,
      );
    }
  }

  @override
  Future<void> delete() async {
    if (Firebase.apps.isEmpty) {
      throw FirebaseNotConfiguredException(
        message: 'Firebase has not been initialized yet.',
      );
    }

    try {
      await _documentRef().delete();
    } catch (error) {
      throw CloudSaveException(
        message: 'Failed to delete player save from cloud: $error',
        cause: error,
      );
    }
  }
}
