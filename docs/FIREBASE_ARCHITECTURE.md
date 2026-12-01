# Firebase Architecture — My Little Town: Pixel Days

## 1. Status

**Prepared, not connected.** No real Firebase project has been configured yet.

## 2. Planned integration

- Firebase Core + Authentication + Cloud Firestore.
- Anonymous sign-in for Phase 1 players.
- Account linking later.

## 3. Save document structure

```
users/{uid}/gameSaves/main
```

Fields: playerId, schemaVersion, lastSavedAt, lastSyncedAt, coins,
experience, inventory.

## 4. Offline-first saving

- Local Hive save is source of truth while offline.
- Pending uploads are queued by the synchronization layer.
- Cloud uploads use last-write-winner protection metadata.

## 5. Security rules (draft)

```
match /users/{uid}/{document=**} {
  allow read, write: if request.auth != null && request.auth.uid == uid;
}
```

## 6. Setup steps required from the owner

1. Create Firebase project.
2. Register Android app with package name `dev.mylittletown.my_little_town`.
3. Add debug/release SHA-1 fingerprints.
4. Enable Anonymous Auth and Cloud Firestore.
5. Run `flutterfire configure`.

## 7. Phase 1 readiness

- Services prepared, exceptions and repository contract in place.
- No credentials, keys or config files added to the repository.
