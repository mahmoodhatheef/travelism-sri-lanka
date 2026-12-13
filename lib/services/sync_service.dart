import '../core/errors/app_exception.dart';
import '../data/local/local_database.dart';
import '../data/local/sync_queue_dao.dart';
import '../data/remote/firestore_rest_client.dart';
import '../data/repositories/sync_adapter.dart';

/// Totals from one sync run (shown in the Offline Guide).
class SyncResult {
  int pushed = 0;
  int pulled = 0;
  int removed = 0;
  int conflicts = 0;
  int failed = 0;
}

/// OFFLINE SYNCHRONISATION ENGINE.
///
/// PUSH (phone -> Firestore): sends every queued change in order.
///   create -> POST  (if the server says 409 "already exists" because an
///                    earlier upload succeeded but the phone never heard
///                    back, it falls back to PATCH, so no duplicates)
///   update -> GET the server copy first; if the server copy is NEWER
///             (updatedAt is larger) the server wins and the phone copy is
///             replaced; otherwise PATCH.
///   delete -> DELETE (404 "already gone" counts as success), then the
///             soft-deleted row is removed from the phone.
///
/// PULL (Firestore -> phone): lists each collection and merges it:
///   - new on server              -> saved on the phone
///   - changed on server          -> phone copy replaced (if no local edit)
///   - both changed (conflict)    -> the newer updatedAt wins
///   - removed on server          -> removed from the phone (if synced)
///   - waiting to be deleted here -> ignored (the delete will be pushed)
///
/// Conflict rule: LAST WRITE WINS, based on `updatedAt`.
class SyncService {
  SyncService({
    required LocalDatabase database,
    required FirestoreRestClient api,
    required List<SyncAdapter> adapters,
    SyncQueueDao queue = const SyncQueueDao(),
  })  : _database = database,
        _api = api,
        _queue = queue,
        _adapters = {for (final adapter in adapters) adapter.entity: adapter};

  final LocalDatabase _database;
  final FirestoreRestClient _api;
  final SyncQueueDao _queue;
  final Map<String, SyncAdapter> _adapters;

  /// The conflict rule, kept separate so it can be unit-tested.
  static bool serverWins(
          {required int localUpdatedAt, required int serverUpdatedAt}) =>
      serverUpdatedAt > localUpdatedAt;

  Future<int> pendingCount(String userId) async =>
      _queue.countPending(await _database.database, userId);

  Future<int> failedCount(String userId) async =>
      _queue.countFailed(await _database.database, userId);

  Future<void> retryFailed(String userId) async =>
      _queue.resetFailures(await _database.database, userId);

  /// Full sync: push local changes first, then pull server changes.
  /// Throws [NetworkException] or [ApiException] (permission problems)
  /// so the UI can explain what happened.
  Future<SyncResult> sync(String userId) async {
    final result = SyncResult();
    await push(userId, result);
    await pull(userId, result);
    return result;
  }

  Future<void> push(String userId, SyncResult result) async {
    final db = await _database.database;
    final operations = await _queue.pending(db, userId);

    for (final op in operations) {
      final adapter = _adapters[op.entity];
      if (adapter == null) {
        await _queue.complete(db, op);
        continue;
      }
      final docPath = adapter.documentPath(userId, op.recordId);

      try {
        switch (op.operation) {
          case SyncOps.create:
            final createData = await adapter.localJson(userId, op.recordId);
            if (createData != null) {
              try {
                await _api.createDocument(
                    adapter.collectionPath(userId), op.recordId, createData);
              } on ApiException catch (e) {
                if (!e.isConflict) rethrow;
                await _api.updateDocument(
                    docPath, createData); // duplicate upload
              }
              await adapter.markSynced(
                  userId, op.recordId, updatedAtOf(createData));
              result.pushed++;
            }

          case SyncOps.update:
            final updateData = await adapter.localJson(userId, op.recordId);
            if (updateData != null) {
              final server = await _api.getDocument(docPath);
              if (server != null &&
                  serverWins(
                    localUpdatedAt: updatedAtOf(updateData),
                    serverUpdatedAt: updatedAtOf(server),
                  )) {
                await adapter.saveFromServer(userId, server);
                result.conflicts++;
              } else {
                await _api.updateDocument(docPath, updateData);
                await adapter.markSynced(
                    userId, op.recordId, updatedAtOf(updateData));
                result.pushed++;
              }
            }

          case SyncOps.delete:
            await _api.deleteDocument(docPath);
            await adapter.purge(userId, op.recordId);
            result.pushed++;
        }
        await _queue.complete(db, op);
      } on NetworkException {
        rethrow; // stop now; everything stays queued for next time
      } on ApiException catch (e) {
        if (e.isPermissionProblem) rethrow;
        await _queue.recordFailure(db, op, e.message);
        result.failed++;
      }
    }
  }

  Future<void> pull(String userId, SyncResult result) async {
    final db = await _database.database;

    for (final adapter in _adapters.values) {
      final List<Map<String, dynamic>> serverDocs;
      if (adapter.isSingleDocument) {
        final doc =
            await _api.getDocument(adapter.documentPath(userId, userId));
        serverDocs = doc == null ? const [] : [doc];
      } else {
        serverDocs = await _api.listDocuments(adapter.collectionPath(userId));
      }

      final local = {
        for (final record in await adapter.localRecords(userId))
          record.id: record,
      };
      final serverIds = <String>{};

      for (final doc in serverDocs) {
        final id = adapter.recordIdOf(doc);
        serverIds.add(id);
        final pendingOp =
            await _queue.operationFor(db, userId, adapter.entity, id);
        final localRecord = local[id];

        if (pendingOp == SyncOps.delete) continue; // our delete goes first

        if (localRecord == null) {
          await adapter.saveFromServer(userId, doc);
          result.pulled++;
        } else if (pendingOp != null) {
          // Changed on both sides: newer one wins.
          if (serverWins(
            localUpdatedAt: localRecord.updatedAt,
            serverUpdatedAt: updatedAtOf(doc),
          )) {
            await adapter.saveFromServer(userId, doc);
            await _queue.removeFor(db, userId, adapter.entity, id);
            result.conflicts++;
          }
        } else if (updatedAtOf(doc) != localRecord.updatedAt ||
            !localRecord.isSynced) {
          await adapter.saveFromServer(userId, doc);
          result.pulled++;
        }
      }

      if (adapter.isSingleDocument) continue;

      // Removed on the server (e.g. deleted on another phone).
      for (final record in local.values) {
        if (serverIds.contains(record.id) || !record.isSynced) continue;
        final pendingOp =
            await _queue.operationFor(db, userId, adapter.entity, record.id);
        if (pendingOp == null) {
          await adapter.purge(userId, record.id);
          result.removed++;
        }
      }
    }
  }
}
