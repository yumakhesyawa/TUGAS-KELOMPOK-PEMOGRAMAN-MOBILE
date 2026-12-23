class JenisSampah {
  final int? id;
  final String namaSampah;
  final double hargaPerKg;

  const JenisSampah({
    this.id,
    required this.namaSampah,
    required this.hargaPerKg,
  });

  factory JenisSampah.fromMap(Map<String, dynamic> map) {
    return JenisSampah(
      id: map['id'] as int?,
      namaSampah: map['nama_sampah'] as String,
      hargaPerKg: (map['harga_per_kg'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'nama_sampah': namaSampah,
      'harga_per_kg': hargaPerKg,
    };
  }

  JenisSampah copyWith({
    int? id,
    String? namaSampah,
    double? hargaPerKg,
  }) {
    return JenisSampah(
      id: id ?? this.id,
      namaSampah: namaSampah ?? this.namaSampah,
      hargaPerKg: hargaPerKg ?? this.hargaPerKg,
    );
  }
}
