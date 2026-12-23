class Penarikan {
  final int? id;
  final int nasabahId;
  final double jumlah;
  final String tanggal;

  const Penarikan({
    this.id,
    required this.nasabahId,
    required this.jumlah,
    required this.tanggal,
  });

  factory Penarikan.fromMap(Map<String, dynamic> map) {
    return Penarikan(
      id: map['id'] as int?,
      nasabahId: map['nasabah_id'] as int,
      jumlah: (map['jumlah'] as num).toDouble(),
      tanggal: map['tanggal'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'nasabah_id': nasabahId,
      'jumlah': jumlah,
      'tanggal': tanggal,
    };
  }

  Penarikan copyWith({
    int? id,
    int? nasabahId,
    double? jumlah,
    String? tanggal,
  }) {
    return Penarikan(
      id: id ?? this.id,
      nasabahId: nasabahId ?? this.nasabahId,
      jumlah: jumlah ?? this.jumlah,
      tanggal: tanggal ?? this.tanggal,
    );
  }
}
