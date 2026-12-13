import 'package:sqflite/sqflite.dart';

import '../../core/errors/app_exception.dart';
import '../../core/utils/dates.dart';
import '../local/local_database.dart';
import '../local/sync_queue_dao.dart';
import '../models/expense.dart';
import '../models/trip.dart';
import 'sync_adapter.dart';

/// Expenses: local-first CRUD, synced to `users/{uid}/expenses/{id}`.
class ExpenseRepository implements SyncAdapter {
  ExpenseRepository(this._db, {SyncQueueDao queue = const SyncQueueDao()})
      : _queue = queue;

  final LocalDatabase _db;
  final SyncQueueDao _queue;

  static const String table = 'expenses';

  @override
  String get entity => 'expense';

  @override
  bool get isSingleDocument => false;

  @override
  String collectionPath(String userId) => 'users/$userId/expenses';

  @override
  String documentPath(String userId, String recordId) =>
      'users/$userId/expenses/$recordId';

  @override
  String recordIdOf(Map<String, dynamic> json) => json['id'] as String;

  /// All expenses of the user (every trip), newest date first.
  Future<List<Expense>> getExpenses(String userId) async {
    try {
      final db = await _db.database;
      final rows = await db.query(
        table,
        where: 'userId = ? AND isDeleted = 0',
        whereArgs: [userId],
        orderBy: 'date DESC, createdAt DESC',
      );
      return rows.map(_fromRow).toList();
    } on DatabaseException {
      throw const AppException('Could not read your expenses.');
    }
  }

  Future<void> save(Expense expense, {required bool isNew}) async {
    try {
      final db = await _db.database;
      await db.transaction((txn) async {
        await txn.insert(
          table,
          _toRow(expense.copyWith(syncStatus: SyncStatus.pending)),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        await _queue.enqueue(
          txn,
          userId: expense.userId,
          entity: entity,
          recordId: expense.id,
          operation: isNew ? SyncOps.create : SyncOps.update,
        );
      });
    } on DatabaseException {
      throw const AppException('Could not save the expense on this phone.');
    }
  }

  Future<void> delete(String userId, String expenseId) async {
    try {
      final db = await _db.database;
      await db.transaction((txn) async {
        final result = await _queue.enqueue(
          txn,
          userId: userId,
          entity: entity,
          recordId: expenseId,
          operation: SyncOps.delete,
        );
        if (result == null) {
          await txn.delete(table,
              where: 'userId = ? AND id = ?', whereArgs: [userId, expenseId]);
        } else {
          await txn.update(
            table,
            {
              'isDeleted': 1,
              'syncStatus': SyncStatus.pending,
              'updatedAt': DateTime.now().millisecondsSinceEpoch,
            },
            where: 'userId = ? AND id = ?',
            whereArgs: [userId, expenseId],
          );
        }
      });
    } on DatabaseException {
      throw const AppException('Could not delete the expense.');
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
    return rows.isEmpty ? null : _fromRow(rows.first).toJson();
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
    final expense = Expense.fromJson(json, syncStatus: SyncStatus.synced);
    final db = await _db.database;
    await db.insert(table, _toRow(expense),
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

  Map<String, Object?> _toRow(Expense expense) => {
        'id': expense.id,
        'userId': expense.userId,
        'tripId': expense.tripId,
        'category': expense.category,
        'amount': expense.amount,
        'description': expense.description,
        'date': Dates.toIso(expense.date),
        'createdAt': expense.createdAt,
        'updatedAt': expense.updatedAt,
        'syncStatus': expense.syncStatus,
        'isDeleted': 0,
      };

  Expense _fromRow(Map<String, Object?> row) => Expense(
        id: row['id'] as String,
        userId: row['userId'] as String,
        tripId: row['tripId'] as String,
        category: row['category'] as String,
        amount: (row['amount'] as num).toDouble(),
        description: row['description'] as String,
        date: Dates.parseIso(row['date'] as String),
        createdAt: row['createdAt'] as int,
        updatedAt: row['updatedAt'] as int,
        syncStatus: row['syncStatus'] as String,
      );
}
