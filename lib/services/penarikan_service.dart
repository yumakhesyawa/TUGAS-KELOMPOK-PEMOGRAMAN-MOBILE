import '../database/database_helper.dart';

/// Exception ketika validasi bisnis transaksi penarikan gagal.
class PenarikanValidationException implements Exception {
  final String message;

  const PenarikanValidationException(this.message);

  @override
  String toString() => message;
}

/// Representasi transaksi penarikan beserta nama nasabah untuk ditampilkan di UI.
class PenarikanWithNasabah {
  final int id;
  final int nasabahId;
  final String namaNasabah;
  final double jumlah;
  final String tanggal;

  const PenarikanWithNasabah({
    required this.id,
    required this.nasabahId,
    required this.namaNasabah,
    required this.jumlah,
    required this.tanggal,
  });

  factory PenarikanWithNasabah.fromMap(Map<String, dynamic> map) {
    return PenarikanWithNasabah(
      id: map['id'] as int,
      nasabahId: map['nasabah_id'] as int,
      namaNasabah: map['nama_nasabah'] as String,
      jumlah: (map['jumlah'] as num).toDouble(),
      tanggal: map['tanggal'] as String,
    );
  }
}

class PenarikanService {
  final DatabaseHelper _dbHelper;

  PenarikanService({DatabaseHelper? dbHelper})
    : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  /// Validasi aturan bisnis penarikan secara murni (dapat diuji via unit test).
  static void validatePenarikanInput({
    required int? nasabahId,
    required double? jumlah,
    required double saldoTersedia,
  }) {
    if (nasabahId == null) {
      throw const PenarikanValidationException('Nasabah wajib dipilih.');
    }

    if (jumlah == null || jumlah.isNaN || jumlah.isInfinite) {
      throw const PenarikanValidationException(
        'Nominal penarikan harus berupa angka yang valid.',
      );
    }

    if (jumlah <= 0) {
      throw const PenarikanValidationException(
        'Nominal penarikan harus lebih besar dari nol.',
      );
    }

    if (saldoTersedia <= 0) {
      throw const PenarikanValidationException(
        'Nasabah belum memiliki saldo yang dapat ditarik.',
      );
    }

    if (jumlah > saldoTersedia) {
      throw const PenarikanValidationException('Saldo tidak mencukupi.');
    }
  }

  Future<double> getTotalPenarikan() async {
    final db = await _dbHelper.database;
    final result = await db.rawQuery(
      'SELECT COALESCE(SUM(jumlah), 0) AS total '
      'FROM ${DatabaseHelper.tablePenarikan}',
    );
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  Future<double> getTotalPenarikanByNasabah(int nasabahId) async {
    final db = await _dbHelper.database;
    final result = await db.rawQuery(
      'SELECT COALESCE(SUM(jumlah), 0) AS total '
      'FROM ${DatabaseHelper.tablePenarikan} '
      'WHERE nasabah_id = ?',
      [nasabahId],
    );
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  /// Mengambil daftar seluruh transaksi penarikan terbaru terlebih dahulu.
  Future<List<PenarikanWithNasabah>> getAllPenarikanWithNasabah({
    String keyword = '',
  }) async {
    final db = await _dbHelper.database;
    final trimmed = keyword.trim().toLowerCase();

    final hasFilter = trimmed.isNotEmpty;
    final whereClause = hasFilter ? 'WHERE LOWER(n.nama) LIKE ?' : '';
    final args = hasFilter ? ['%$trimmed%'] : <Object?>[];

    final maps = await db.rawQuery('''
      SELECT
        p.id,
        p.nasabah_id,
        n.nama AS nama_nasabah,
        p.jumlah,
        p.tanggal
      FROM ${DatabaseHelper.tablePenarikan} p
      INNER JOIN ${DatabaseHelper.tableNasabah} n
        ON n.id = p.nasabah_id
      $whereClause
      ORDER BY p.tanggal DESC, p.id DESC
    ''', args);

    return maps.map(PenarikanWithNasabah.fromMap).toList();
  }

  /// Menyimpan transaksi penarikan secara atomik di dalam transaksi SQLite:
  /// memeriksa keberadaan nasabah, menghitung saldo terkini, memvalidasi nominal,
  /// lalu menyimpan record penarikan.
  Future<int> insertPenarikanWithValidation({
    required int? nasabahId,
    required double? jumlah,
    required String tanggal,
  }) async {
    if (nasabahId == null) {
      throw const PenarikanValidationException('Nasabah wajib dipilih.');
    }

    final db = await _dbHelper.database;
    return db.transaction<int>((txn) async {
      final nasabahCheck = await txn.query(
        DatabaseHelper.tableNasabah,
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [nasabahId],
        limit: 1,
      );
      if (nasabahCheck.isEmpty) {
        throw const PenarikanValidationException('Nasabah tidak ditemukan.');
      }

      final setoranResult = await txn.rawQuery(
        'SELECT COALESCE(SUM(total_harga), 0) AS total '
        'FROM ${DatabaseHelper.tableSetoran} '
        'WHERE nasabah_id = ?',
        [nasabahId],
      );
      final totalSetoran =
          (setoranResult.first['total'] as num?)?.toDouble() ?? 0.0;

      final penarikanResult = await txn.rawQuery(
        'SELECT COALESCE(SUM(jumlah), 0) AS total '
        'FROM ${DatabaseHelper.tablePenarikan} '
        'WHERE nasabah_id = ?',
        [nasabahId],
      );
      final totalPenarikan =
          (penarikanResult.first['total'] as num?)?.toDouble() ?? 0.0;

      final saldoTersedia = totalSetoran - totalPenarikan;

      validatePenarikanInput(
        nasabahId: nasabahId,
        jumlah: jumlah,
        saldoTersedia: saldoTersedia,
      );

      final trimmedTanggal = tanggal.trim();
      if (trimmedTanggal.isEmpty) {
        throw const PenarikanValidationException(
          'Tanggal penarikan wajib diisi.',
        );
      }

      return txn.insert(DatabaseHelper.tablePenarikan, {
        'nasabah_id': nasabahId,
        'jumlah': jumlah!,
        'tanggal': trimmedTanggal,
      });
    });
  }

  /// Menghapus hanya transaksi penarikan tanpa mengubah atau menghapus data nasabah.
  Future<int> deletePenarikan(int id) async {
    final db = await _dbHelper.database;
    return db.delete(
      DatabaseHelper.tablePenarikan,
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
