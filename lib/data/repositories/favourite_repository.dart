import 'package:sqflite/sqflite.dart';

import '../../core/errors/app_exception.dart';
import '../local/local_database.dart';
import '../local/sync_queue_dao.dart';
import '../models/trip.dart';
import 'sync_adapter.dart';

/// Favourite destinations, stored per user.
///
/// The destination ID is also the Firestore document ID
/// (`users/{uid}/favourites/{destinationId}`), so the same place can never
/// be saved twice.
class FavouriteRepository implements SyncAdapter {
  FavouriteRepository(this._db, {SyncQueueDao queue = const SyncQueueDao()})
      : _queue = queue;

  final LocalDatabase _db;
  final SyncQueueDao _queue;

  static const String table = 'favourites';

  @override
  String get entity => 'favourite';

  @override
  bool get isSingleDocument => false;

  @override
  String collectionPath(String userId) => 'users/$userId/favourites';

  @override
  String documentPath(String userId, String recordId) =>
      'users/$userId/favourites/$recordId';

  @override
  String recordIdOf(Map<String, dynamic> json) =>
      json['destinationId'] as String;

  Future<Set<String>> getFavouriteIds(String userId) async {
    try {
      final db = await _db.database;
      final rows = await db.query(
        table,
        columns: ['destinationId'],
        where: 'userId = ? AND isDeleted = 0',
        whereArgs: [userId],
        orderBy: 'createdAt DESC',
      );
      return rows.map((row) => row['destinationId'] as String).toSet();
    } on DatabaseException {
      throw const AppException('Could not read your favourites.');
    }
  }

  Future<void> add(String userId, String destinationId) async {
    try {
      final db = await _db.database;
      final now = DateTime.now().millisecondsSinceEpoch;
      await db.transaction((txn) async {
        await txn.insert(
          table,
          {
            'userId': userId,
            'destinationId': destinationId,
            'createdAt': now,
            'updatedAt': now,
            'syncStatus': SyncStatus.pending,
            'isDeleted': 0,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        await _queue.enqueue(
          txn,
          userId: userId,
          entity: entity,
          recordId: destinationId,
          operation: SyncOps.create,
        );
      });
    } on DatabaseException {
      throw const AppException('Could not save the favourite.');
    }
  }

  Future<void> remove(String userId, String destinationId) async {
    try {
      final db = await _db.database;
      await db.transaction((txn) async {
        final result = await _queue.enqueue(
          txn,
          userId: userId,
          entity: entity,
          recordId: destinationId,
          operation: SyncOps.delete,
        );
        if (result == null) {
          await txn.delete(table,
              where: 'userId = ? AND destinationId = ?',
              whereArgs: [userId, destinationId]);
        } else {
          await txn.update(
            table,
            {
              'isDeleted': 1,
              'syncStatus': SyncStatus.pending,
              'updatedAt': DateTime.now().millisecondsSinceEpoch,
            },
            where: 'userId = ? AND destinationId = ?',
            whereArgs: [userId, destinationId],
          );
        }
      });
    } on DatabaseException {
      throw const AppException('Could not remove the favourite.');
    }
  }

  // --------------------------------------------------- SyncAdapter (sync)

  @override
  Future<Map<String, dynamic>?> localJson(
      String userId, String recordId) async {
    final db = await _db.database;
    final rows = await db.query(table,
        where: 'userId = ? AND destinationId = ?',
        whereArgs: [userId, recordId],
        limit: 1);
    if (rows.isEmpty) return null;
    final row = rows.first;
    return {
      'userId': userId,
      'destinationId': recordId,
      'createdAt': row['createdAt'] as int,
      'updatedAt': row['updatedAt'] as int,
    };
  }

  @override
  Future<List<LocalRecordInfo>> localRecords(String userId) async {
    final db = await _db.database;
    final rows = await db.query(table,
        columns: ['destinationId', 'updatedAt', 'syncStatus'],
        where: 'userId = ?',
        whereArgs: [userId]);
    return rows
        .map((row) => LocalRecordInfo(
              id: row['destinationId'] as String,
              updatedAt: row['updatedAt'] as int,
              isSynced: row['syncStatus'] == SyncStatus.synced,
            ))
        .toList();
  }

  @override
  Future<void> saveFromServer(String userId, Map<String, dynamic> json) async {
    final db = await _db.database;
    await db.insert(
      table,
      {
        'userId': userId,
        'destinationId': json['destinationId'] as String,
        'createdAt': (json['createdAt'] as num?)?.toInt() ?? 0,
        'updatedAt': updatedAtOf(json),
        'syncStatus': SyncStatus.synced,
        'isDeleted': 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> markSynced(String userId, String recordId, int updatedAt) async {
    final db = await _db.database;
    await db.update(
      table,
      {'syncStatus': SyncStatus.synced},
      where: 'userId = ? AND destinationId = ? AND updatedAt = ?',
      whereArgs: [userId, recordId, updatedAt],
    );
  }

  @override
  Future<void> purge(String userId, String recordId) async {
    final db = await _db.database;
    await db.delete(table,
        where: 'userId = ? AND destinationId = ?',
        whereArgs: [userId, recordId]);
  }
}
