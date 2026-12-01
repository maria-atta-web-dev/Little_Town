import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:my_little_town/core/constants/app_constants.dart';
import 'package:my_little_town/core/errors/exceptions.dart';
import 'package:my_little_town/data/models/player_save.dart';
import 'package:my_little_town/data/repositories/cloud_player_save_repository.dart';

/// Firebase backed implementation of [CloudPlayerSaveRepository].
///
/// Phase 1 state:
/// - The Firebase services are referenced through the standard Firebase SDK
///   singletons so that wiring can be completed once a real Firebase project
///   is configured via `flutterfire configure`.
/// - The player id used for the cloud document is resolved from the anonymous
///   Firebase Auth user, falling back to a local player identifier.
///
/// This implementation is integration ready and must only be activated after
/// Firebase initialization succeeded; otherwise it throws a
/// [FirebaseNotConfiguredException].
class FirebaseCloudPlayerSaveRepository implements CloudPlayerSaveRepository {
  FirebaseCloudPlayerSaveRepository({this._firestore, this._auth});

  final FirebaseFirestore? _firestore;
  final FirebaseAuth? _auth;

  FirebaseFirestore get _firestoreInstance =>
      _firestore ?? FirebaseFirestore.instance;

  FirebaseAuth get _authInstance => _auth ?? FirebaseAuth.instance;

  String get _playerId {
    final String? uid = _authInstance.currentUser?.uid;
    if (uid != null && uid.isNotEmpty) {
      return uid;
    }
    return kDefaultPlayerId;
  }

  @override
  Future<void> upload(PlayerSave save) async {
    if (Firebase.apps.isEmpty) {
      throw FirebaseNotConfiguredException(
        message: 'Firebase has not been initialized yet.',
      );
    }

    try {
      final DocumentReference documentRef = _firestoreInstance
          .collection(kCloudUsersCollection)
          .doc(_playerId)
          .collection(kCloudGameSavesCollection)
          .doc(kCloudSaveDocumentId);

      await documentRef.set(<String, dynamic>{
        'playerId': save.playerId,
        'schemaVersion': save.schemaVersion,
        'lastSavedAt': save.lastSavedAt?.toIso8601String(),
        'lastSyncedAt': DateTime.now().toIso8601String(),
        'coins': save.coins,
        'experience': save.experience,
        'inventory': save.inventory,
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
      final DocumentSnapshot documentSnapshot = await _firestoreInstance
          .collection(kCloudUsersCollection)
          .doc(_playerId)
          .collection(kCloudGameSavesCollection)
          .doc(kCloudSaveDocumentId)
          .get();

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
      await _firestoreInstance
          .collection(kCloudUsersCollection)
          .doc(_playerId)
          .collection(kCloudGameSavesCollection)
          .doc(kCloudSaveDocumentId)
          .delete();
    } catch (error) {
      throw CloudSaveException(
        message: 'Failed to delete player save from cloud: $error',
        cause: error,
      );
    }
  }
}
