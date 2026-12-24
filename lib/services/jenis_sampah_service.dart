import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../models/jenis_sampah.dart';

/// Exception ketika validasi input data jenis sampah gagal.
class JenisSampahValidationException implements Exception {
  final String message;

  const JenisSampahValidationException(this.message);

  @override
  String toString() => message;
}

/// Exception ketika jenis sampah tidak dapat dihapus karena masih dipakai di tabel setoran.
class JenisSampahInUseException implements Exception {
  final String message;

  const JenisSampahInUseException([
    this.message =
        'Jenis sampah tidak dapat dihapus karena sudah digunakan pada transaksi setoran.',
  ]);

  @override
  String toString() => message;
}

class JenisSampahService {
  final DatabaseHelper _dbHelper;

  JenisSampahService({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  /// Validasi aturan bisnis jenis sampah secara murni (dapat diuji via unit test).
  static void validateJenisSampahInput({
    required String namaSampah,
    required double? hargaPerKg,
  }) {
    final trimmedNama = namaSampah.trim();
    if (trimmedNama.isEmpty) {
      throw const JenisSampahValidationException(
        'Nama jenis sampah wajib diisi.',
      );
    }

    if (hargaPerKg == null || hargaPerKg.isNaN || hargaPerKg.isInfinite) {
      throw const JenisSampahValidationException(
        'Harga per kilogram harus berupa angka yang valid.',
      );
    }

    if (hargaPerKg <= 0) {
      throw const JenisSampahValidationException(
        'Harga per kilogram harus lebih besar dari nol.',
      );
    }
  }

  Future<int> getTotalJenisSampah() async {
    final db = await _dbHelper.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM ${DatabaseHelper.tableJenisSampah}',
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<List<JenisSampah>> getAllJenisSampah() async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      DatabaseHelper.tableJenisSampah,
      orderBy: 'nama_sampah COLLATE NOCASE ASC',
    );
    return maps.map(JenisSampah.fromMap).toList();
  }

  Future<List<JenisSampah>> searchJenisSampah(String keyword) async {
    final trimmed = keyword.trim().toLowerCase();
    if (trimmed.isEmpty) {
      return getAllJenisSampah();
    }

    final db = await _dbHelper.database;
    final maps = await db.query(
      DatabaseHelper.tableJenisSampah,
      where: 'LOWER(nama_sampah) LIKE ?',
      whereArgs: ['%$trimmed%'],
      orderBy: 'nama_sampah COLLATE NOCASE ASC',
    );
    return maps.map(JenisSampah.fromMap).toList();
  }

  Future<bool> isNamaExists(String namaSampah, {int? excludeId}) async {
    final db = await _dbHelper.database;
    final normalized = namaSampah.trim().toLowerCase();

    final result = excludeId == null
        ? await db.rawQuery(
            'SELECT COUNT(*) AS total FROM ${DatabaseHelper.tableJenisSampah} '
            'WHERE LOWER(TRIM(nama_sampah)) = ?',
            [normalized],
          )
        : await db.rawQuery(
            'SELECT COUNT(*) AS total FROM ${DatabaseHelper.tableJenisSampah} '
            'WHERE LOWER(TRIM(nama_sampah)) = ? AND id != ?',
            [normalized, excludeId],
          );

    return (Sqflite.firstIntValue(result) ?? 0) > 0;
  }

  Future<bool> isUsedInSetoran(int jenisSampahId) async {
    final db = await _dbHelper.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM ${DatabaseHelper.tableSetoran} '
      'WHERE jenis_sampah_id = ?',
      [jenisSampahId],
    );
    return (Sqflite.firstIntValue(result) ?? 0) > 0;
  }

  Future<int> insertJenisSampah(JenisSampah jenisSampah) async {
    validateJenisSampahInput(
      namaSampah: jenisSampah.namaSampah,
      hargaPerKg: jenisSampah.hargaPerKg,
    );

    final trimmedNama = jenisSampah.namaSampah.trim();
    final duplicate = await isNamaExists(trimmedNama);
    if (duplicate) {
      throw JenisSampahValidationException(
        'Jenis sampah "$trimmedNama" sudah terdaftar.',
      );
    }

    final db = await _dbHelper.database;
    return db.insert(DatabaseHelper.tableJenisSampah, {
      'nama_sampah': trimmedNama,
      'harga_per_kg': jenisSampah.hargaPerKg,
    });
  }

  /// Memperbarui master jenis sampah tanpa mengubah `total_harga` transaksi setoran lama.
  Future<int> updateJenisSampah(JenisSampah jenisSampah) async {
    final id = jenisSampah.id;
    if (id == null) {
      throw ArgumentError(
        'ID jenis sampah tidak boleh null saat memperbarui data.',
      );
    }

    validateJenisSampahInput(
      namaSampah: jenisSampah.namaSampah,
      hargaPerKg: jenisSampah.hargaPerKg,
    );

    final trimmedNama = jenisSampah.namaSampah.trim();
    final duplicate = await isNamaExists(trimmedNama, excludeId: id);
    if (duplicate) {
      throw JenisSampahValidationException(
        'Jenis sampah "$trimmedNama" sudah terdaftar.',
      );
    }

    final db = await _dbHelper.database;
    return db.update(
      DatabaseHelper.tableJenisSampah,
      {
        'nama_sampah': trimmedNama,
        'harga_per_kg': jenisSampah.hargaPerKg,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteJenisSampah(int id) async {
    final sudahDigunakan = await isUsedInSetoran(id);
    if (sudahDigunakan) {
      throw const JenisSampahInUseException();
    }

    final db = await _dbHelper.database;
    try {
      return await db.delete(
        DatabaseHelper.tableJenisSampah,
        where: 'id = ?',
        whereArgs: [id],
      );
    } on DatabaseException catch (e) {
      final message = e.toString().toUpperCase();
      if (message.contains('FOREIGN KEY') || message.contains('CONSTRAINT')) {
        throw const JenisSampahInUseException();
      }
      rethrow;
    }
  }
}
