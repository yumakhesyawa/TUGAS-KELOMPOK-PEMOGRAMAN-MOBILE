import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';

class JenisSampahService {
  final DatabaseHelper _dbHelper;

  JenisSampahService({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<int> getTotalJenisSampah() async {
    final db = await _dbHelper.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM ${DatabaseHelper.tableJenisSampah}',
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  // TODO: Tambahkan fitur CRUD Jenis Sampah (insert, getAll, update, delete) pada tahap berikutnya.
}
