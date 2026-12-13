import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../core/errors/app_exception.dart';
import '../local/local_database.dart';
import '../local/sync_queue_dao.dart';
import '../models/trip.dart';
import 'sync_adapter.dart';

/// Trips: saved in SQLite first (works offline), then queued for Firestore.
///
/// Local-first flow for every change:
///   1. write the row to SQLite with syncStatus = 'pending'
///   2. add/merge a row in sync_queue (same transaction)
///   3. the SyncService uploads it when the phone is online
class TripRepository implements SyncAdapter {
  TripRepository(this._db, {SyncQueueDao queue = const SyncQueueDao()})
      : _queue = queue;

  final LocalDatabase _db;
  final SyncQueueDao _queue;

  static const String table = 'trips';
  static const String expenseEntity = 'expense';

  @override
  String get entity => 'trip';

  @override
  bool get isSingleDocument => false;

  @override
  String collectionPath(String userId) => 'users/$userId/trips';

  @override
  String documentPath(String userId, String recordId) =>
      'users/$userId/trips/$recordId';

  @override
  String recordIdOf(Map<String, dynamic> json) => json['id'] as String;

  // ---------------------------------------------------------------- READ

  Future<List<Trip>> getTrips(String userId) async {
    try {
      final db = await _db.database;
      final rows = await db.query(
        table,
        where: 'userId = ? AND isDeleted = 0',
        whereArgs: [userId],
        orderBy: 'startDate DESC',
      );
      return rows.map(_fromRow).toList();
    } on DatabaseException {
      throw const AppException('Could not read your saved trips.');
    }
  }

  // ------------------------------------------------------ CREATE/UPDATE

  /// Saves a new or edited trip locally and queues it for upload.
  Future<void> save(Trip trip, {required bool isNew}) async {
    try {
      final db = await _db.database;
      await db.transaction((txn) async {
        await txn.insert(
          table,
          _toRow(trip.copyWith(syncStatus: SyncStatus.pending)),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        await _queue.enqueue(
          txn,
          userId: trip.userId,
          entity: entity,
          recordId: trip.id,
          operation: isNew ? SyncOps.create : SyncOps.update,
        );
      });
    } on DatabaseException {
      throw const AppException('Could not save the trip on this phone.');
    }
  }

  // -------------------------------------------------------------- DELETE

  /// Deletes a trip AND its expenses (hidden immediately, removed from
  /// the server on the next sync).
  Future<void> delete(String userId, String tripId) async {
    try {
      final db = await _db.database;
      final now = DateTime.now().millisecondsSinceEpoch;
      await db.transaction((txn) async {
        final expenseRows = await txn.query(
          'expenses',
          columns: ['id'],
          where: 'userId = ? AND tripId = ? AND isDeleted = 0',
          whereArgs: [userId, tripId],
        );
        for (final row in expenseRows) {
          await _softDelete(
              txn, 'expenses', expenseEntity, userId, row['id'] as String, now);
        }
        await _softDelete(txn, table, entity, userId, tripId, now);
      });
    } on DatabaseException {
      throw const AppException('Could not delete the trip.');
    }
  }

  Future<void> _softDelete(
    Transaction txn,
    String tableName,
    String entityName,
    String userId,
    String id,
    int now,
  ) async {
    final result = await _queue.enqueue(
      txn,
      userId: userId,
      entity: entityName,
      recordId: id,
      operation: SyncOps.delete,
    );
    if (result == null) {
      // Never uploaded, so nothing to delete on the server.
      await txn.delete(tableName,
          where: 'userId = ? AND id = ?', whereArgs: [userId, id]);
    } else {
      await txn.update(
        tableName,
        {
          'isDeleted': 1,
          'syncStatus': SyncStatus.pending,
          'updatedAt': now,
        },
        where: 'userId = ? AND id = ?',
        whereArgs: [userId, id],
      );
    }
  }

  // --------------------------------------------------- SyncAdapter (sync)

  @override
  Future<Map<String, dynamic>?> localJson(
      String userId, String recordId) async {
    final db = await _db.database;
    final rows = await db.query(table,
        where: 'userId = ? AND id = ?',
        whereArgs: [userId, recordId],
        limit: 1);
    if (rows.isEmpty) return null;
    return jsonDecode(rows.first['data'] as String) as Map<String, dynamic>;
  }

  @override
  Future<List<LocalRecordInfo>> localRecords(String userId) async {
    final db = await _db.database;
    final rows = await db.query(table,
        columns: ['id', 'updatedAt', 'syncStatus'],
        where: 'userId = ?',
        whereArgs: [userId]);
    return rows
        .map((row) => LocalRecordInfo(
              id: row['id'] as String,
              updatedAt: row['updatedAt'] as int,
              isSynced: row['syncStatus'] == SyncStatus.synced,
            ))
        .toList();
  }

  @override
  Future<void> saveFromServer(String userId, Map<String, dynamic> json) async {
    final trip = Trip.fromJson(json, syncStatus: SyncStatus.synced);
    final db = await _db.database;
    await db.insert(table, _toRow(trip),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> markSynced(String userId, String recordId, int updatedAt) async {
    final db = await _db.database;
    await db.update(
      table,
      {'syncStatus': SyncStatus.synced},
      where: 'userId = ? AND id = ? AND updatedAt = ?',
      whereArgs: [userId, recordId, updatedAt],
    );
  }

  @override
  Future<void> purge(String userId, String recordId) async {
    final db = await _db.database;
    await db.delete(table,
        where: 'userId = ? AND id = ?', whereArgs: [userId, recordId]);
  }

  // ------------------------------------------------------------- mapping

  Map<String, Object?> _toRow(Trip trip) {
    final json = trip.toJson();
    return {
      'id': trip.id,
      'userId': trip.userId,
      'title': trip.title,
      'destinationId': trip.destinationId,
      'startDate': json['startDate'],
      'endDate': json['endDate'],
      'status': trip.status,
      'budget': trip.budget,
      'data': jsonEncode(json),
      'updatedAt': trip.updatedAt,
      'syncStatus': trip.syncStatus,
      'isDeleted': 0,
    };
  }

  Trip _fromRow(Map<String, Object?> row) => Trip.fromJson(
        jsonDecode(row['data'] as String) as Map<String, dynamic>,
        syncStatus: row['syncStatus'] as String,
      );
}
