import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static const _databaseName = 'personal_reels.db';
  static const _databaseVersion = 1;

  static const tableMedia = 'media_items';

  DatabaseHelper._privateConstructor();
  static final DatabaseHelper instance = DatabaseHelper._privateConstructor();

  static Database? _database;
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _databaseName);
    return await openDatabase(
      path,
      version: _databaseVersion,
      onCreate: _onCreate,
    );
  }

  Future _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableMedia (
        id TEXT PRIMARY KEY,
        path TEXT NOT NULL,
        type INTEGER NOT NULL,
        timestamp INTEGER NOT NULL,
        duration INTEGER,
        thumbnail_path TEXT,
        tags TEXT NOT NULL
      )
    ''');
    
    // Add index for fast querying by timestamp
    await db.execute('CREATE INDEX idx_timestamp ON $tableMedia (timestamp DESC)');
  }

  Future<void> clearAll() async {
    final db = await database;
    await db.delete(tableMedia);
  }
}
