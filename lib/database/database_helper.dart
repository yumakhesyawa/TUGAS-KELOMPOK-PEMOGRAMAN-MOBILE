import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();

  static const String _databaseName = 'bank_sampah.db';
  static const int _databaseVersion = 2;

  static const String tableNasabah = 'nasabah';
  static const String tableJenisSampah = 'jenis_sampah';
  static const String tableSetoran = 'setoran';
  static const String tablePenarikan = 'penarikan';

  Database? _database;

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, _databaseName);

    return openDatabase(
      path,
      version: _databaseVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _rebuildTransactionTablesWithRestrict(db);
    }
  }

  Future<void> _rebuildTransactionTablesWithRestrict(Database db) async {
    await db.transaction((txn) async {
      await txn.execute('''
        CREATE TABLE ${tableSetoran}_new (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          nasabah_id INTEGER NOT NULL,
          jenis_sampah_id INTEGER NOT NULL,
          berat REAL NOT NULL,
          tanggal TEXT NOT NULL,
          total_harga REAL NOT NULL,
          FOREIGN KEY (nasabah_id) REFERENCES $tableNasabah (id) ON DELETE RESTRICT,
          FOREIGN KEY (jenis_sampah_id) REFERENCES $tableJenisSampah (id) ON DELETE RESTRICT
        )
      ''');
      await txn.execute('''
        INSERT INTO ${tableSetoran}_new (
          id, nasabah_id, jenis_sampah_id, berat, tanggal, total_harga
        )
        SELECT id, nasabah_id, jenis_sampah_id, berat, tanggal, total_harga
        FROM $tableSetoran
      ''');
      await txn.execute('DROP TABLE $tableSetoran');
      await txn.execute('ALTER TABLE ${tableSetoran}_new RENAME TO $tableSetoran');

      await txn.execute('''
        CREATE TABLE ${tablePenarikan}_new (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          nasabah_id INTEGER NOT NULL,
          jumlah REAL NOT NULL,
          tanggal TEXT NOT NULL,
          FOREIGN KEY (nasabah_id) REFERENCES $tableNasabah (id) ON DELETE RESTRICT
        )
      ''');
      await txn.execute('''
        INSERT INTO ${tablePenarikan}_new (id, nasabah_id, jumlah, tanggal)
        SELECT id, nasabah_id, jumlah, tanggal
        FROM $tablePenarikan
      ''');
      await txn.execute('DROP TABLE $tablePenarikan');
      await txn.execute(
        'ALTER TABLE ${tablePenarikan}_new RENAME TO $tablePenarikan',
      );
    });
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableNasabah (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL,
        alamat TEXT NOT NULL,
        nomor_hp TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableJenisSampah (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_sampah TEXT NOT NULL,
        harga_per_kg REAL NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableSetoran (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nasabah_id INTEGER NOT NULL,
        jenis_sampah_id INTEGER NOT NULL,
        berat REAL NOT NULL,
        tanggal TEXT NOT NULL,
        total_harga REAL NOT NULL,
        FOREIGN KEY (nasabah_id) REFERENCES $tableNasabah (id) ON DELETE RESTRICT,
        FOREIGN KEY (jenis_sampah_id) REFERENCES $tableJenisSampah (id) ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE TABLE $tablePenarikan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nasabah_id INTEGER NOT NULL,
        jumlah REAL NOT NULL,
        tanggal TEXT NOT NULL,
        FOREIGN KEY (nasabah_id) REFERENCES $tableNasabah (id) ON DELETE RESTRICT
      )
    ''');
  }

  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}
