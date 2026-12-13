import 'package:sqflite/sqflite.dart';

import '../../core/errors/app_exception.dart';
import '../local/local_database.dart';
import '../local/sync_queue_dao.dart';
import '../models/trip.dart';
import '../models/user_profile.dart';
import 'sync_adapter.dart';

/// The user's profile: one document at `users/{uid}` in Firestore and one
/// row in the SQLite `profiles` table.
class ProfileRepository implements SyncAdapter {
  ProfileRepository(this._db, {SyncQueueDao queue = const SyncQueueDao()})
      : _queue = queue;

  final LocalDatabase _db;
  final SyncQueueDao _queue;

  static const String table = 'profiles';

  @override
  String get entity => 'profile';

  @override
  bool get isSingleDocument => true;

  @override
  String collectionPath(String userId) => 'users';

  @override
  String documentPath(String userId, String recordId) => 'users/$userId';

  @override
  String recordIdOf(Map<String, dynamic> json) => json['userId'] as String;

  Future<UserProfile?> getProfile(String userId) async {
    try {
      final db = await _db.database;
      final rows = await db.query(table,
          where: 'userId = ?', whereArgs: [userId], limit: 1);
      if (rows.isEmpty) return null;
      return _fromRow(rows.first);
    } on DatabaseException {
      throw const AppException('Could not read your profile.');
    }
  }

  /// Saves the profile locally and queues an upload.
  ///
  /// Profiles always use "update" (PATCH) instead of "create" (POST): the
  /// update path first checks the server copy, so a default profile made on
  /// a new phone can never overwrite a newer profile on the server.
  Future<void> save(UserProfile profile) async {
    try {
      final db = await _db.database;
      await db.transaction((txn) async {
        await txn.insert(
          table,
          _toRow(profile.copyWith(syncStatus: SyncStatus.pending)),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        await _queue.enqueue(
          txn,
          userId: profile.userId,
          entity: entity,
          recordId: profile.userId,
          operation: SyncOps.update,
        );
      });
    } on DatabaseException {
      throw const AppException('Could not save your profile.');
    }
  }

  // --------------------------------------------------- SyncAdapter (sync)

  @override
  Future<Map<String, dynamic>?> localJson(
      String userId, String recordId) async {
    final profile = await getProfile(userId);
    return profile?.toJson();
  }

  @override
  Future<List<LocalRecordInfo>> localRecords(String userId) async {
    final profile = await getProfile(userId);
    if (profile == null) return const [];
    return [
      LocalRecordInfo(
        id: userId,
        updatedAt: profile.updatedAt,
        isSynced: profile.syncStatus == SyncStatus.synced,
      ),
    ];
  }

  @override
  Future<void> saveFromServer(String userId, Map<String, dynamic> json) async {
    final profile = UserProfile.fromJson(json, syncStatus: SyncStatus.synced);
    final db = await _db.database;
    await db.insert(table, _toRow(profile),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> markSynced(String userId, String recordId, int updatedAt) async {
    final db = await _db.database;
    await db.update(
      table,
      {'syncStatus': SyncStatus.synced},
      where: 'userId = ? AND updatedAt = ?',
      whereArgs: [userId, updatedAt],
    );
  }

  @override
  Future<void> purge(String userId, String recordId) async {
    final db = await _db.database;
    await db.delete(table, where: 'userId = ?', whereArgs: [userId]);
  }

  Map<String, Object?> _toRow(UserProfile profile) => {
        'userId': profile.userId,
        'displayName': profile.displayName,
        'email': profile.email,
        'homeCity': profile.homeCity,
        'travelStyle': profile.travelStyle,
        'updatedAt': profile.updatedAt,
        'syncStatus': profile.syncStatus,
      };

  UserProfile _fromRow(Map<String, Object?> row) => UserProfile(
        userId: row['userId'] as String,
        displayName: row['displayName'] as String,
        email: row['email'] as String,
        homeCity: row['homeCity'] as String,
        travelStyle: row['travelStyle'] as String,
        updatedAt: row['updatedAt'] as int,
        syncStatus: row['syncStatus'] as String,
      );
}
