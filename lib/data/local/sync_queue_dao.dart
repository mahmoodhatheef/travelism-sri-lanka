import 'package:sqflite/sqflite.dart';

/// Operation names stored in the sync queue.
class SyncOps {
  SyncOps._();

  static const String create = 'create';
  static const String update = 'update';
  static const String delete = 'delete';

  /// Combines a waiting operation with a new one for the SAME record, so
  /// the queue never holds duplicates (one row per record).
  ///
  ///   existing  + incoming  -> result
  ///   (none)    + X         -> X
  ///   create    + update    -> create   (server has never seen it)
  ///   create    + delete    -> null     (nothing to send at all)
  ///   update    + update    -> update
  ///   update    + delete    -> delete
  ///   delete    + create    -> update   (record was re-added, e.g. favourite)
  ///
  /// Returns null when the queued row should be removed.
  static String? merge(String? existing, String incoming) {
    if (existing == null) return incoming;
    switch (existing) {
      case create:
        return incoming == delete ? null : create;
      case update:
        return incoming == delete ? delete : update;
      case delete:
        return incoming == delete ? delete : update;
      default:
        return incoming;
    }
  }
}

/// One row of the `sync_queue` table.
class SyncOperation {
  const SyncOperation({
    required this.id,
    required this.userId,
    required this.entity,
    required this.recordId,
    required this.operation,
    required this.version,
    required this.attempts,
    this.lastError,
  });

  final int id;
  final String userId;
  final String entity;
  final String recordId;
  final String operation;

  /// Increases every time the row is merged with a newer change. The sync
  /// service only removes the row if the version is unchanged, so an edit
  /// made DURING a sync is never lost.
  final int version;
  final int attempts;
  final String? lastError;

  factory SyncOperation.fromRow(Map<String, Object?> row) => SyncOperation(
        id: row['id'] as int,
        userId: row['userId'] as String,
        entity: row['entity'] as String,
        recordId: row['recordId'] as String,
        operation: row['operation'] as String,
        version: row['version'] as int,
        attempts: row['attempts'] as int,
        lastError: row['lastError'] as String?,
      );
}

/// Data-access object for the `sync_queue` table.
class SyncQueueDao {
  const SyncQueueDao();

  static const String table = 'sync_queue';

  /// After this many failed attempts an operation is shown as "failed"
  /// and skipped until the user taps "Retry".
  static const int maxAttempts = 3;

  /// Adds (or merges) an operation. Must be called inside the same
  /// transaction as the local data change.
  /// Returns the resulting operation, or null if it cancelled out.
  Future<String?> enqueue(
    DatabaseExecutor db, {
    required String userId,
    required String entity,
    required String recordId,
    required String operation,
  }) async {
    final rows = await db.query(
      table,
      where: 'userId = ? AND entity = ? AND recordId = ?',
      whereArgs: [userId, entity, recordId],
      limit: 1,
    );
    final existing = rows.isEmpty ? null : rows.first;
    final merged = SyncOps.merge(existing?['operation'] as String?, operation);

    if (existing == null) {
      await db.insert(table, {
        'userId': userId,
        'entity': entity,
        'recordId': recordId,
        'operation': merged,
        'version': 1,
        'createdAt': DateTime.now().millisecondsSinceEpoch,
        'attempts': 0,
      });
    } else if (merged == null) {
      await db.delete(table, where: 'id = ?', whereArgs: [existing['id']]);
    } else {
      await db.update(
        table,
        {
          'operation': merged,
          'version': (existing['version'] as int) + 1,
          'attempts': 0,
          'lastError': null,
        },
        where: 'id = ?',
        whereArgs: [existing['id']],
      );
    }
    return merged;
  }

  /// Operations still to send (oldest first), excluding failed ones.
  Future<List<SyncOperation>> pending(
      DatabaseExecutor db, String userId) async {
    final rows = await db.query(
      table,
      where: 'userId = ? AND attempts < ?',
      whereArgs: [userId, maxAttempts],
      orderBy: 'id ASC',
    );
    return rows.map(SyncOperation.fromRow).toList();
  }

  Future<String?> operationFor(
    DatabaseExecutor db,
    String userId,
    String entity,
    String recordId,
  ) async {
    final rows = await db.query(
      table,
      columns: ['operation'],
      where: 'userId = ? AND entity = ? AND recordId = ?',
      whereArgs: [userId, entity, recordId],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['operation'] as String;
  }

  /// Removes an operation only if it was not changed meanwhile.
  Future<void> complete(DatabaseExecutor db, SyncOperation op) async {
    await db.delete(
      table,
      where: 'id = ? AND version = ?',
      whereArgs: [op.id, op.version],
    );
  }

  Future<void> removeFor(
    DatabaseExecutor db,
    String userId,
    String entity,
    String recordId,
  ) async {
    await db.delete(
      table,
      where: 'userId = ? AND entity = ? AND recordId = ?',
      whereArgs: [userId, entity, recordId],
    );
  }

  Future<void> recordFailure(
    DatabaseExecutor db,
    SyncOperation op,
    String error,
  ) async {
    await db.update(
      table,
      {'attempts': op.attempts + 1, 'lastError': error},
      where: 'id = ?',
      whereArgs: [op.id],
    );
  }

  /// "Retry failed": gives failed operations another chance.
  Future<void> resetFailures(DatabaseExecutor db, String userId) async {
    await db.update(
      table,
      {'attempts': 0, 'lastError': null},
      where: 'userId = ?',
      whereArgs: [userId],
    );
  }

  Future<int> countPending(DatabaseExecutor db, String userId) async {
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM $table WHERE userId = ? AND attempts < ?',
      [userId, maxAttempts],
    );
    return (result.first['c'] as int?) ?? 0;
  }

  Future<int> countFailed(DatabaseExecutor db, String userId) async {
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM $table WHERE userId = ? AND attempts >= ?',
      [userId, maxAttempts],
    );
    return (result.first['c'] as int?) ?? 0;
  }
}
