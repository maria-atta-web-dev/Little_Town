library;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:my_little_town/core/errors/exceptions.dart';

/// Result of Firebase initialization.
class FirebaseInitResult {
  const FirebaseInitResult({required this.success, this.error});

  final bool success;
  final Object? error;
}

/// Manages Firebase initialization and authentication for cloud saves.
///
/// Firebase is optional — the game remains fully playable offline when
/// Firebase is not configured or initialization fails. All Firebase
/// operations are guarded so that a missing configuration never crashes
/// the game.
class FirebaseService {
  FirebaseService._internal();

  static final FirebaseService instance = FirebaseService._internal();

  bool _initialized = false;
  Object? _initError;

  /// Whether Firebase has been successfully initialized.
  bool get isInitialized => _initialized;

  /// Whether Firebase initialization failed.
  bool get isInitializationFailed => _initError != null;

  /// The initialization error, if any.
  Object? get initError => _initError;

  /// The currently authenticated Firebase user, or null when uninitialized.
  User? get currentUser {
    if (!_initialized || Firebase.apps.isEmpty) {
      return null;
    }
    try {
      return FirebaseAuth.instance.currentUser;
    } on Exception {
      return null;
    }
  }

  /// Whether a user is currently signed in.
  bool get isSignedIn => currentUser != null;

  /// The current user's UID, or null if not signed in.
  String? get uid => currentUser?.uid;

  /// Initializes Firebase Core.
  ///
  /// Returns a [FirebaseInitResult] indicating success or failure.
  /// Failure does not throw — the game continues to work offline.
  Future<FirebaseInitResult> initialize() async {
    if (_initialized) {
      return const FirebaseInitResult(success: true);
    }

    try {
      await Firebase.initializeApp();
      _initialized = true;
      return const FirebaseInitResult(success: true);
    } catch (error) {
      _initError = error;
      _initialized = false;
      return FirebaseInitResult(success: false, error: error);
    }
  }

  /// Signs in anonymously using Firebase Authentication.
  ///
  /// Returns the user's UID on success, or an [AppException] on failure.
  /// If Firebase is not initialized, returns a
  /// [FirebaseNotConfiguredException].
  Future<String> signInAnonymously() async {
    if (!_initialized) {
      throw FirebaseNotConfiguredException(
        message:
            'Firebase has not been initialized. Cloud save is unavailable.',
      );
    }

    try {
      final credential = await FirebaseAuth.instance.signInAnonymously();
      final user = credential.user;
      if (user == null) {
        throw CloudSaveException(
          message: 'Anonymous sign-in returned no user.',
        );
      }
      return user.uid;
    } on FirebaseAuthException catch (error) {
      throw CloudSaveException(
        message: 'Anonymous sign-in failed: ${error.message}',
        cause: error,
      );
    } on Exception catch (error) {
      throw CloudSaveException(
        message: 'Anonymous sign-in failed: $error',
        cause: error,
      );
    }
  }

  /// Signs out the current user.
  Future<void> signOut() async {
    if (!_initialized) {
      return;
    }
    try {
      await FirebaseAuth.instance.signOut();
    } on Exception {
      // Sign-out failures are non-fatal.
    }
  }

  /// Checks whether Firebase is configured on this device.
  ///
  /// Returns true if `firebase_options.dart` is available and Firebase
  /// can be initialized. Returns false if configuration is missing.
  Future<bool> isConfigured() async {
    try {
      await Firebase.initializeApp();
      return true;
    } on Exception {
      return false;
    }
  }
}
