import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../models/nasabah.dart';

class NasabahHasTransactionsException implements Exception {
  final String message;

  const NasabahHasTransactionsException([
    this.message =
        'Nasabah tidak dapat dihapus karena sudah memiliki riwayat transaksi.',
  ]);

  @override
  String toString() => message;
}

class NasabahService {
  final DatabaseHelper _dbHelper;

  NasabahService({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<int> getTotalNasabah() async {
    final db = await _dbHelper.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM ${DatabaseHelper.tableNasabah}',
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<List<Nasabah>> getAllNasabah() async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      DatabaseHelper.tableNasabah,
      orderBy: 'nama COLLATE NOCASE ASC',
    );
    return maps.map(Nasabah.fromMap).toList();
  }

  Future<List<Nasabah>> searchNasabah(String keyword) async {
    final trimmed = keyword.trim();
    if (trimmed.isEmpty) {
      return getAllNasabah();
    }

    final db = await _dbHelper.database;
    final maps = await db.query(
      DatabaseHelper.tableNasabah,
      where: 'LOWER(nama) LIKE ?',
      whereArgs: ['%${trimmed.toLowerCase()}%'],
      orderBy: 'nama COLLATE NOCASE ASC',
    );
    return maps.map(Nasabah.fromMap).toList();
  }

  Future<int> insertNasabah(Nasabah nasabah) async {
    final db = await _dbHelper.database;
    final data = nasabah.toMap()..remove('id');
    return db.insert(DatabaseHelper.tableNasabah, data);
  }

  Future<int> updateNasabah(Nasabah nasabah) async {
    final id = nasabah.id;
    if (id == null) {
      throw ArgumentError('ID nasabah tidak boleh null saat memperbarui data.');
    }

    final db = await _dbHelper.database;
    final data = nasabah.toMap()..remove('id');
    return db.update(
      DatabaseHelper.tableNasabah,
      data,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<bool> hasTransaksi(int nasabahId) async {
    final db = await _dbHelper.database;

    final setoranResult = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM ${DatabaseHelper.tableSetoran} '
      'WHERE nasabah_id = ?',
      [nasabahId],
    );
    final totalSetoran = Sqflite.firstIntValue(setoranResult) ?? 0;
    if (totalSetoran > 0) {
      return true;
    }

    final penarikanResult = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM ${DatabaseHelper.tablePenarikan} '
      'WHERE nasabah_id = ?',
      [nasabahId],
    );
    final totalPenarikan = Sqflite.firstIntValue(penarikanResult) ?? 0;
    return totalPenarikan > 0;
  }

  Future<int> deleteNasabah(int nasabahId) async {
    final sudahAdaTransaksi = await hasTransaksi(nasabahId);
    if (sudahAdaTransaksi) {
      throw const NasabahHasTransactionsException();
    }

    final db = await _dbHelper.database;
    try {
      return await db.delete(
        DatabaseHelper.tableNasabah,
        where: 'id = ?',
        whereArgs: [nasabahId],
      );
    } on DatabaseException catch (e) {
      final message = e.toString().toUpperCase();
      if (message.contains('FOREIGN KEY') || message.contains('CONSTRAINT')) {
        throw const NasabahHasTransactionsException();
      }
      rethrow;
    }
  }
}
