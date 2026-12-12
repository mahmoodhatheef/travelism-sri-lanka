import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// The app's SQLite database (offline storage).
///
/// Tables:
///   trips        - the user's trips (key fields + full JSON in `data`)
///   expenses     - expenses linked to trips by `tripId`
///   favourites   - saved destination IDs per user
///   profiles     - profile/preferences per user
///   sync_queue   - changes waiting to be sent to Firestore
///
/// Every user-owned row has:
///   userId     - so several accounts on one phone never mix data
///   updatedAt  - last change time (ms) used for conflict handling
///   syncStatus - 'pending' until the server has the latest version
///   isDeleted  - "soft delete": hidden at once, removed after the server
///                confirms the delete
class LocalDatabase {
  LocalDatabase({this.fileName = 'travelism.db'});

  static const int version = 1;

  final String fileName;
  Future<Database>? _opening;

  /// Opens the database once and reuses it.
  Future<Database> get database => _opening ??= _open();

  Future<Database> _open() async {
    final directory = await getDatabasesPath();
    return openDatabase(
      p.join(directory, fileName),
      version: version,
      onCreate: _createTables,
    );
  }

  static Future<void> _createTables(Database db, int version) async {
    final batch = db.batch();
    batch.execute('''
      CREATE TABLE trips (
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        title TEXT NOT NULL,
        destinationId TEXT NOT NULL,
        startDate TEXT NOT NULL,
        endDate TEXT NOT NULL,
        status TEXT NOT NULL,
        budget REAL NOT NULL,
        data TEXT NOT NULL,
        updatedAt INTEGER NOT NULL,
        syncStatus TEXT NOT NULL,
        isDeleted INTEGER NOT NULL DEFAULT 0
      )
    ''');
    batch.execute('CREATE INDEX idx_trips_user ON trips (userId)');
    batch.execute('''
      CREATE TABLE expenses (
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        tripId TEXT NOT NULL,
        category TEXT NOT NULL,
        amount REAL NOT NULL,
        description TEXT NOT NULL,
        date TEXT NOT NULL,
        createdAt INTEGER NOT NULL,
        updatedAt INTEGER NOT NULL,
        syncStatus TEXT NOT NULL,
        isDeleted INTEGER NOT NULL DEFAULT 0
      )
    ''');
    batch.execute(
      'CREATE INDEX idx_expenses_user_trip ON expenses (userId, tripId)',
    );
    batch.execute('''
      CREATE TABLE favourites (
        userId TEXT NOT NULL,
        destinationId TEXT NOT NULL,
        createdAt INTEGER NOT NULL,
        updatedAt INTEGER NOT NULL,
        syncStatus TEXT NOT NULL,
        isDeleted INTEGER NOT NULL DEFAULT 0,
        PRIMARY KEY (userId, destinationId)
      )
    ''');
    batch.execute('''
      CREATE TABLE profiles (
        userId TEXT PRIMARY KEY,
        displayName TEXT NOT NULL,
        email TEXT NOT NULL,
        homeCity TEXT NOT NULL,
        travelStyle TEXT NOT NULL,
        updatedAt INTEGER NOT NULL,
        syncStatus TEXT NOT NULL
      )
    ''');
    batch.execute('''
      CREATE TABLE sync_queue (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        userId TEXT NOT NULL,
        entity TEXT NOT NULL,
        recordId TEXT NOT NULL,
        operation TEXT NOT NULL,
        version INTEGER NOT NULL DEFAULT 1,
        createdAt INTEGER NOT NULL,
        attempts INTEGER NOT NULL DEFAULT 0,
        lastError TEXT,
        UNIQUE (userId, entity, recordId)
      )
    ''');
    await batch.commit(noResult: true);
  }
}
