/// Summary of one locally stored record, used when merging server data.
class LocalRecordInfo {
  const LocalRecordInfo({
    required this.id,
    required this.updatedAt,
    required this.isSynced,
  });

  final String id;
  final int updatedAt;
  final bool isSynced;
}

/// What the sync service needs to know about each kind of user data.
///
/// Each repository (trips, expenses, favourites, profile) implements this,
/// so ONE generic sync service can push and pull all of them.
abstract class SyncAdapter {
  /// Name stored in the sync queue, e.g. 'trip'.
  String get entity;

  /// True for data stored as one document (the profile at users/{uid}).
  bool get isSingleDocument => false;

  /// Firestore collection used for listing and POST-creating documents.
  String collectionPath(String userId);

  /// Firestore document path of one record.
  String documentPath(String userId, String recordId);

  /// The record's ID inside a decoded Firestore document.
  String recordIdOf(Map<String, dynamic> json);

  /// Latest local version as JSON, or null if it no longer exists.
  Future<Map<String, dynamic>?> localJson(String userId, String recordId);

  /// All local records of this user (including soft-deleted ones).
  Future<List<LocalRecordInfo>> localRecords(String userId);

  /// Saves a server copy locally and marks it as synced.
  Future<void> saveFromServer(String userId, Map<String, dynamic> json);

  /// Marks a record as synced if it still has [updatedAt]
  /// (i.e. it was not edited again while it was being uploaded).
  Future<void> markSynced(String userId, String recordId, int updatedAt);

  /// Permanently removes a record from the phone.
  Future<void> purge(String userId, String recordId);
}

int updatedAtOf(Map<String, dynamic> json) =>
    (json['updatedAt'] as num?)?.toInt() ?? 0;
