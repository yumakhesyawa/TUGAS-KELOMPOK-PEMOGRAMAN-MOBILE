class Setoran {
  final int? id;
  final int nasabahId;
  final int jenisSampahId;
  final double berat;
  final String tanggal;
  final double totalHarga;

  const Setoran({
    this.id,
    required this.nasabahId,
    required this.jenisSampahId,
    required this.berat,
    required this.tanggal,
    required this.totalHarga,
  });

  factory Setoran.fromMap(Map<String, dynamic> map) {
    return Setoran(
      id: map['id'] as int?,
      nasabahId: map['nasabah_id'] as int,
      jenisSampahId: map['jenis_sampah_id'] as int,
      berat: (map['berat'] as num).toDouble(),
      tanggal: map['tanggal'] as String,
      totalHarga: (map['total_harga'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'nasabah_id': nasabahId,
      'jenis_sampah_id': jenisSampahId,
      'berat': berat,
      'tanggal': tanggal,
      'total_harga': totalHarga,
    };
  }

  Setoran copyWith({
    int? id,
    int? nasabahId,
    int? jenisSampahId,
    double? berat,
    String? tanggal,
    double? totalHarga,
  }) {
    return Setoran(
      id: id ?? this.id,
      nasabahId: nasabahId ?? this.nasabahId,
      jenisSampahId: jenisSampahId ?? this.jenisSampahId,
      berat: berat ?? this.berat,
      tanggal: tanggal ?? this.tanggal,
      totalHarga: totalHarga ?? this.totalHarga,
    );
  }
}
