import '../database/database_helper.dart';

class SetoranService {
  final DatabaseHelper _dbHelper;

  SetoranService({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<double> getTotalBeratBulanIni({DateTime? bulan}) async {
    final db = await _dbHelper.database;
    final target = bulan ?? DateTime.now();
    final yearMonth =
        '${target.year.toString().padLeft(4, '0')}-${target.month.toString().padLeft(2, '0')}';

    final result = await db.rawQuery(
      'SELECT COALESCE(SUM(berat), 0) AS total '
      'FROM ${DatabaseHelper.tableSetoran} '
      'WHERE tanggal LIKE ?',
      ['$yearMonth%'],
    );
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  Future<double> getTotalNilaiSetoran() async {
    final db = await _dbHelper.database;
    final result = await db.rawQuery(
      'SELECT COALESCE(SUM(total_harga), 0) AS total '
      'FROM ${DatabaseHelper.tableSetoran}',
    );
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  Future<double> getTotalNilaiSetoranByNasabah(int nasabahId) async {
    final db = await _dbHelper.database;
    final result = await db.rawQuery(
      'SELECT COALESCE(SUM(total_harga), 0) AS total '
      'FROM ${DatabaseHelper.tableSetoran} '
      'WHERE nasabah_id = ?',
      [nasabahId],
    );
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  // TODO: Tambahkan fitur CRUD Setoran pada tahap berikutnya.
}
