class BookLog {
  const BookLog({
    this.id,
    required this.judul,
    required this.penulis,
    required this.kategori,
    required this.status,
    required this.halamanDibaca,
    required this.totalHalaman,
    required this.tanggalMulai,
    this.tanggalSelesai,
    this.gambarPath,
    this.resensi,
  });
  final int? id;
  final String judul;
  final String penulis;
  final String kategori;
  final String status;
  final int halamanDibaca;
  final int totalHalaman;
  final String tanggalMulai;
  final String? tanggalSelesai;
  final String? gambarPath;
  final String? resensi;
  double get progress => totalHalaman == 0 ? 0 : halamanDibaca / totalHalaman;
  Map<String, Object?> toMap() => {
    'id': id,
    'judul': judul,
    'penulis': penulis,
    'kategori': kategori,
    'status': status,
    'halaman_dibaca': halamanDibaca,
    'total_halaman': totalHalaman,
    'tanggal_mulai': tanggalMulai,
    'tanggal_selesai': tanggalSelesai,
    'gambar_path': gambarPath,
    'resensi': resensi,
  };
  factory BookLog.fromMap(Map<String, Object?> row) => BookLog(
    id: row['id'] as int?,
    judul: row['judul'] as String,
    penulis: row['penulis'] as String,
    kategori: row['kategori'] as String,
    status: row['status'] as String,
    halamanDibaca: row['halaman_dibaca'] as int,
    totalHalaman: row['total_halaman'] as int,
    tanggalMulai: row['tanggal_mulai'] as String,
    tanggalSelesai: row['tanggal_selesai'] as String?,
    gambarPath: row['gambar_path'] as String?,
    resensi: row['resensi'] as String?,
  );
}
