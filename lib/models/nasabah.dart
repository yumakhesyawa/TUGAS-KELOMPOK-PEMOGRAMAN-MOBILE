class Nasabah {
  final int? id;
  final String nama;
  final String alamat;
  final String nomorHp;

  const Nasabah({
    this.id,
    required this.nama,
    required this.alamat,
    required this.nomorHp,
  });

  factory Nasabah.fromMap(Map<String, dynamic> map) {
    return Nasabah(
      id: map['id'] as int?,
      nama: map['nama'] as String,
      alamat: map['alamat'] as String,
      nomorHp: map['nomor_hp'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'nama': nama,
      'alamat': alamat,
      'nomor_hp': nomorHp,
    };
  }

  Nasabah copyWith({
    int? id,
    String? nama,
    String? alamat,
    String? nomorHp,
  }) {
    return Nasabah(
      id: id ?? this.id,
      nama: nama ?? this.nama,
      alamat: alamat ?? this.alamat,
      nomorHp: nomorHp ?? this.nomorHp,
    );
  }
}
