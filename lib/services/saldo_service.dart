import '../database/database_helper.dart';
import '../models/penarikan.dart';
import 'penarikan_service.dart';
import 'setoran_service.dart';

/// Ringkasan saldo per nasabah hasil agregasi transaksi setoran & penarikan.
class SaldoNasabah {
  final int nasabahId;
  final String namaNasabah;
  final String alamat;
  final String nomorHp;
  final double totalSetoran;
  final double totalPenarikan;
  final int jumlahSetoran;
  final int jumlahPenarikan;

  const SaldoNasabah({
    required this.nasabahId,
    required this.namaNasabah,
    required this.alamat,
    required this.nomorHp,
    required this.totalSetoran,
    required this.totalPenarikan,
    required this.jumlahSetoran,
    required this.jumlahPenarikan,
  });

  double get saldo => SaldoService.hitungSaldo(
    totalSetoran: totalSetoran,
    totalPenarikan: totalPenarikan,
  );

  bool get hasTransaksi => jumlahSetoran > 0 || jumlahPenarikan > 0;

  factory SaldoNasabah.fromMap(Map<String, dynamic> map) {
    return SaldoNasabah(
      nasabahId: map['nasabah_id'] as int,
      namaNasabah: map['nama_nasabah'] as String,
      alamat: map['alamat'] as String,
      nomorHp: map['nomor_hp'] as String,
      totalSetoran: (map['total_setoran'] as num?)?.toDouble() ?? 0.0,
      totalPenarikan: (map['total_penarikan'] as num?)?.toDouble() ?? 0.0,
      jumlahSetoran: (map['jumlah_setoran'] as num?)?.toInt() ?? 0,
      jumlahPenarikan: (map['jumlah_penarikan'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Item rincian setoran untuk ditampilkan di detail perhitungan saldo nasabah.
class SetoranSaldoItem {
  final int id;
  final String namaSampah;
  final double berat;
  final double totalHarga;
  final String tanggal;

  const SetoranSaldoItem({
    required this.id,
    required this.namaSampah,
    required this.berat,
    required this.totalHarga,
    required this.tanggal,
  });

  factory SetoranSaldoItem.fromMap(Map<String, dynamic> map) {
    return SetoranSaldoItem(
      id: map['id'] as int,
      namaSampah: (map['nama_sampah'] as String?) ?? 'Sampah',
      berat: (map['berat'] as num?)?.toDouble() ?? 0.0,
      totalHarga: (map['total_harga'] as num?)?.toDouble() ?? 0.0,
      tanggal: map['tanggal'] as String,
    );
  }
}

/// Rincian lengkap transaksi pembentuk saldo seorang nasabah.
class DetailSaldoNasabah {
  final double totalSetoran;
  final double totalPenarikan;
  final List<SetoranSaldoItem> setoranList;
  final List<Penarikan> penarikanList;

  const DetailSaldoNasabah({
    required this.totalSetoran,
    required this.totalPenarikan,
    required this.setoranList,
    required this.penarikanList,
  });

  double get saldo => SaldoService.hitungSaldo(
    totalSetoran: totalSetoran,
    totalPenarikan: totalPenarikan,
  );
}

/// Menghitung saldo secara dinamis dari total setoran dikurangi total penarikan.
/// Tidak menggunakan tabel saldo terpisah.
class SaldoService {
  final DatabaseHelper _dbHelper;
  final SetoranService _setoranService;
  final PenarikanService _penarikanService;

  SaldoService({
    DatabaseHelper? dbHelper,
    SetoranService? setoranService,
    PenarikanService? penarikanService,
  }) : _dbHelper = dbHelper ?? DatabaseHelper.instance,
       _setoranService = setoranService ?? SetoranService(dbHelper: dbHelper),
       _penarikanService =
           penarikanService ?? PenarikanService(dbHelper: dbHelper);

  /// Rumus murni perhitungan saldo agar mudah diuji secara unit test.
  static double hitungSaldo({
    required double totalSetoran,
    required double totalPenarikan,
  }) {
    return totalSetoran - totalPenarikan;
  }

  Future<double> getTotalSaldo() async {
    final totalSetoran = await _setoranService.getTotalNilaiSetoran();
    final totalPenarikan = await _penarikanService.getTotalPenarikan();
    return hitungSaldo(
      totalSetoran: totalSetoran,
      totalPenarikan: totalPenarikan,
    );
  }

  Future<double> getSaldoByNasabah(int nasabahId) async {
    final totalSetoran = await _setoranService.getTotalNilaiSetoranByNasabah(
      nasabahId,
    );
    final totalPenarikan = await _penarikanService.getTotalPenarikanByNasabah(
      nasabahId,
    );
    return hitungSaldo(
      totalSetoran: totalSetoran,
      totalPenarikan: totalPenarikan,
    );
  }

  /// Mengambil daftar saldo seluruh nasabah menggunakan subquery agregasi
  /// agar penggabungan tabel `setoran` dan `penarikan` tidak menggandakan nilai.
  Future<List<SaldoNasabah>> getAllSaldoNasabah({String keyword = ''}) async {
    final db = await _dbHelper.database;
    final trimmed = keyword.trim().toLowerCase();

    final hasFilter = trimmed.isNotEmpty;
    final whereClause = hasFilter ? 'WHERE LOWER(n.nama) LIKE ?' : '';
    final args = hasFilter ? ['%$trimmed%'] : <Object?>[];

    final maps = await db.rawQuery('''
      SELECT
        n.id AS nasabah_id,
        n.nama AS nama_nasabah,
        n.alamat,
        n.nomor_hp,
        COALESCE(s.total_setoran, 0) AS total_setoran,
        COALESCE(s.jumlah_setoran, 0) AS jumlah_setoran,
        COALESCE(p.total_penarikan, 0) AS total_penarikan,
        COALESCE(p.jumlah_penarikan, 0) AS jumlah_penarikan
      FROM ${DatabaseHelper.tableNasabah} n
      LEFT JOIN (
        SELECT
          nasabah_id,
          SUM(total_harga) AS total_setoran,
          COUNT(*) AS jumlah_setoran
        FROM ${DatabaseHelper.tableSetoran}
        GROUP BY nasabah_id
      ) s ON s.nasabah_id = n.id
      LEFT JOIN (
        SELECT
          nasabah_id,
          SUM(jumlah) AS total_penarikan,
          COUNT(*) AS jumlah_penarikan
        FROM ${DatabaseHelper.tablePenarikan}
        GROUP BY nasabah_id
      ) p ON p.nasabah_id = n.id
      $whereClause
      ORDER BY n.nama COLLATE NOCASE ASC
    ''', args);

    return maps.map(SaldoNasabah.fromMap).toList();
  }

  /// Mengambil rincian transaksi setoran & penarikan seorang nasabah.
  Future<DetailSaldoNasabah> getDetailSaldoNasabah(int nasabahId) async {
    final db = await _dbHelper.database;

    final setoranMaps = await db.rawQuery(
      '''
      SELECT
        s.id,
        j.nama_sampah,
        s.berat,
        s.total_harga,
        s.tanggal
      FROM ${DatabaseHelper.tableSetoran} s
      LEFT JOIN ${DatabaseHelper.tableJenisSampah} j
        ON j.id = s.jenis_sampah_id
      WHERE s.nasabah_id = ?
      ORDER BY s.tanggal DESC, s.id DESC
    ''',
      [nasabahId],
    );

    final penarikanMaps = await db.query(
      DatabaseHelper.tablePenarikan,
      where: 'nasabah_id = ?',
      whereArgs: [nasabahId],
      orderBy: 'tanggal DESC, id DESC',
    );

    final setoranList = setoranMaps.map(SetoranSaldoItem.fromMap).toList();
    final penarikanList = penarikanMaps.map(Penarikan.fromMap).toList();

    final totalSetoran = setoranList.fold<double>(
      0.0,
      (sum, item) => sum + item.totalHarga,
    );
    final totalPenarikan = penarikanList.fold<double>(
      0.0,
      (sum, item) => sum + item.jumlah,
    );

    return DetailSaldoNasabah(
      totalSetoran: totalSetoran,
      totalPenarikan: totalPenarikan,
      setoranList: setoranList,
      penarikanList: penarikanList,
    );
  }
}
