import '../database/database_helper.dart';

/// Exception ketika validasi bisnis transaksi setoran gagal.
class SetoranValidationException implements Exception {
  final String message;

  const SetoranValidationException(this.message);

  @override
  String toString() => message;
}

/// Representasi transaksi setoran lengkap dengan nama nasabah dan jenis sampah.
/// Tanpa mengubah schema tabel, harga per kg historis dihitung dari `total_harga / berat`.
class SetoranWithDetails {
  final int id;
  final int nasabahId;
  final String namaNasabah;
  final int jenisSampahId;
  final String namaSampah;
  final double hargaPerKgMaster;
  final double berat;
  final String tanggal;
  final double totalHarga;

  const SetoranWithDetails({
    required this.id,
    required this.nasabahId,
    required this.namaNasabah,
    required this.jenisSampahId,
    required this.namaSampah,
    required this.hargaPerKgMaster,
    required this.berat,
    required this.tanggal,
    required this.totalHarga,
  });

  /// Harga per kg historis pada saat transaksi dicatat.
  double get hargaPerKgHistoris => berat > 0 ? totalHarga / berat : 0.0;

  /// Apakah harga master saat ini berbeda dari harga historis transaksi.
  bool get hasPriceChangedFromMaster =>
      (hargaPerKgHistoris - hargaPerKgMaster).abs() > 0.01;

  factory SetoranWithDetails.fromMap(Map<String, dynamic> map) {
    return SetoranWithDetails(
      id: map['id'] as int,
      nasabahId: map['nasabah_id'] as int,
      namaNasabah: map['nama_nasabah'] as String,
      jenisSampahId: map['jenis_sampah_id'] as int,
      namaSampah: map['nama_sampah'] as String,
      hargaPerKgMaster: (map['harga_per_kg_master'] as num?)?.toDouble() ?? 0.0,
      berat: (map['berat'] as num).toDouble(),
      tanggal: map['tanggal'] as String,
      totalHarga: (map['total_harga'] as num).toDouble(),
    );
  }
}

class SetoranService {
  final DatabaseHelper _dbHelper;

  SetoranService({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  /// Rumus murni perhitungan total harga setoran.
  static double hitungTotalHarga({
    required double berat,
    required double hargaPerKg,
  }) {
    return berat * hargaPerKg;
  }

  /// Validasi aturan bisnis transaksi setoran secara murni (dapat diuji via unit test).
  static void validateSetoranInput({
    required int? nasabahId,
    required int? jenisSampahId,
    required double? berat,
    required double? hargaPerKg,
    required String tanggal,
  }) {
    if (nasabahId == null) {
      throw const SetoranValidationException('Nasabah wajib dipilih.');
    }

    if (jenisSampahId == null) {
      throw const SetoranValidationException('Jenis sampah wajib dipilih.');
    }

    if (berat == null || berat.isNaN || berat.isInfinite) {
      throw const SetoranValidationException(
        'Berat sampah harus berupa angka yang valid.',
      );
    }

    if (berat <= 0) {
      throw const SetoranValidationException(
        'Berat sampah harus lebih besar dari nol.',
      );
    }

    if (hargaPerKg == null ||
        hargaPerKg.isNaN ||
        hargaPerKg.isInfinite ||
        hargaPerKg <= 0) {
      throw const SetoranValidationException(
        'Harga per kilogram jenis sampah tidak valid.',
      );
    }

    if (tanggal.trim().isEmpty) {
      throw const SetoranValidationException('Tanggal setoran wajib diisi.');
    }
  }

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

  /// Mengambil daftar transaksi setoran lengkap, diurutkan dari tanggal terbaru.
  Future<List<SetoranWithDetails>> getAllSetoranWithDetails({
    String keyword = '',
  }) async {
    final db = await _dbHelper.database;
    final trimmed = keyword.trim().toLowerCase();

    final hasFilter = trimmed.isNotEmpty;
    final whereClause = hasFilter
        ? 'WHERE LOWER(n.nama) LIKE ? OR LOWER(j.nama_sampah) LIKE ?'
        : '';
    final args = hasFilter ? ['%$trimmed%', '%$trimmed%'] : <Object?>[];

    final maps = await db.rawQuery('''
      SELECT
        s.id,
        s.nasabah_id,
        n.nama AS nama_nasabah,
        s.jenis_sampah_id,
        j.nama_sampah,
        j.harga_per_kg AS harga_per_kg_master,
        s.berat,
        s.tanggal,
        s.total_harga
      FROM ${DatabaseHelper.tableSetoran} s
      INNER JOIN ${DatabaseHelper.tableNasabah} n
        ON n.id = s.nasabah_id
      INNER JOIN ${DatabaseHelper.tableJenisSampah} j
        ON j.id = s.jenis_sampah_id
      $whereClause
      ORDER BY s.tanggal DESC, s.id DESC
    ''', args);

    return maps.map(SetoranWithDetails.fromMap).toList();
  }

  /// Menyimpan transaksi setoran secara atomik menggunakan harga master terkini
  /// dari tabel `jenis_sampah`.
  Future<int> insertSetoran({
    required int? nasabahId,
    required int? jenisSampahId,
    required double? berat,
    required String tanggal,
  }) async {
    final db = await _dbHelper.database;
    return db.transaction<int>((txn) async {
      if (nasabahId == null) {
        throw const SetoranValidationException('Nasabah wajib dipilih.');
      }
      if (jenisSampahId == null) {
        throw const SetoranValidationException('Jenis sampah wajib dipilih.');
      }

      final nasabahCheck = await txn.query(
        DatabaseHelper.tableNasabah,
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [nasabahId],
        limit: 1,
      );
      if (nasabahCheck.isEmpty) {
        throw const SetoranValidationException('Nasabah tidak ditemukan.');
      }

      final jenisRows = await txn.query(
        DatabaseHelper.tableJenisSampah,
        columns: ['id', 'harga_per_kg'],
        where: 'id = ?',
        whereArgs: [jenisSampahId],
        limit: 1,
      );
      if (jenisRows.isEmpty) {
        throw const SetoranValidationException('Jenis sampah tidak ditemukan.');
      }

      final hargaPerKg = (jenisRows.first['harga_per_kg'] as num).toDouble();
      final trimmedTanggal = tanggal.trim();

      validateSetoranInput(
        nasabahId: nasabahId,
        jenisSampahId: jenisSampahId,
        berat: berat,
        hargaPerKg: hargaPerKg,
        tanggal: trimmedTanggal,
      );

      final totalHarga = hitungTotalHarga(
        berat: berat!,
        hargaPerKg: hargaPerKg,
      );

      return txn.insert(DatabaseHelper.tableSetoran, {
        'nasabah_id': nasabahId,
        'jenis_sampah_id': jenisSampahId,
        'berat': berat,
        'tanggal': trimmedTanggal,
        'total_harga': totalHarga,
      });
    });
  }

  /// Memperbarui transaksi setoran secara atomik.
  /// Jika jenis sampah tidak berubah dan [useMasterPrice] bernilai `false`,
  /// harga per kg historis transaksi lama (`total_harga / berat`) dipertahankan.
  Future<int> updateSetoran({
    required int id,
    required int? nasabahId,
    required int? jenisSampahId,
    required double? berat,
    required String tanggal,
    bool useMasterPrice = false,
  }) async {
    final db = await _dbHelper.database;
    return db.transaction<int>((txn) async {
      final existingRows = await txn.query(
        DatabaseHelper.tableSetoran,
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (existingRows.isEmpty) {
        throw const SetoranValidationException(
          'Transaksi setoran tidak ditemukan.',
        );
      }
      final existing = existingRows.first;
      final oldJenisId = existing['jenis_sampah_id'] as int;
      final oldBerat = (existing['berat'] as num).toDouble();
      final oldTotal = (existing['total_harga'] as num).toDouble();

      if (nasabahId == null) {
        throw const SetoranValidationException('Nasabah wajib dipilih.');
      }
      if (jenisSampahId == null) {
        throw const SetoranValidationException('Jenis sampah wajib dipilih.');
      }

      final nasabahCheck = await txn.query(
        DatabaseHelper.tableNasabah,
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [nasabahId],
        limit: 1,
      );
      if (nasabahCheck.isEmpty) {
        throw const SetoranValidationException('Nasabah tidak ditemukan.');
      }

      final jenisRows = await txn.query(
        DatabaseHelper.tableJenisSampah,
        columns: ['id', 'harga_per_kg'],
        where: 'id = ?',
        whereArgs: [jenisSampahId],
        limit: 1,
      );
      if (jenisRows.isEmpty) {
        throw const SetoranValidationException('Jenis sampah tidak ditemukan.');
      }

      final masterHarga = (jenisRows.first['harga_per_kg'] as num).toDouble();
      final double hargaDipakai;
      if (!useMasterPrice && jenisSampahId == oldJenisId && oldBerat > 0) {
        hargaDipakai = oldTotal / oldBerat;
      } else {
        hargaDipakai = masterHarga;
      }

      final trimmedTanggal = tanggal.trim();
      validateSetoranInput(
        nasabahId: nasabahId,
        jenisSampahId: jenisSampahId,
        berat: berat,
        hargaPerKg: hargaDipakai,
        tanggal: trimmedTanggal,
      );

      final totalHarga = hitungTotalHarga(
        berat: berat!,
        hargaPerKg: hargaDipakai,
      );

      return txn.update(
        DatabaseHelper.tableSetoran,
        {
          'nasabah_id': nasabahId,
          'jenis_sampah_id': jenisSampahId,
          'berat': berat,
          'tanggal': trimmedTanggal,
          'total_harga': totalHarga,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
    });
  }

  /// Menghapus hanya transaksi setoran yang dipilih tanpa menghapus data master.
  Future<int> deleteSetoran(int id) async {
    final db = await _dbHelper.database;
    return db.delete(
      DatabaseHelper.tableSetoran,
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
