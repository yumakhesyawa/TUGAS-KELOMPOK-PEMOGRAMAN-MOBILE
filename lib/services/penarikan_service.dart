import '../database/database_helper.dart';

class PenarikanService {
  final DatabaseHelper _dbHelper;

  PenarikanService({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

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

  // TODO: Tambahkan fitur CRUD Penarikan pada tahap berikutnya.
}
