// lib/data/kunjungan_model.dart
// Satu catatan kunjungan rumah oleh kader Posyandu.
// judul = inisial warga, isi = hasil pemeriksaan/tensi.
class KunjunganItem {
  final String userId;
  final String id;
  final String judul;
  final String isi;
  final String kategori; // Ibu Hamil, Balita, atau Lansia
  final String waktu; // format YYYY-MM-DD HH:mm (waktu lokal)
  final bool deleted;
  final bool dirty;
  final int revision;

  const KunjunganItem({
    required this.userId,
    required this.id,
    required this.judul,
    required this.isi,
    required this.kategori,
    required this.waktu,
    this.deleted = false,
    this.dirty = false,
    this.revision = 1,
  });

  /// Bagian tanggal (YYYY-MM-DD) dari [waktu].
  String get tanggal => waktu.substring(0, 10);

  factory KunjunganItem.fromSqlite(Map<String, Object?> map) => KunjunganItem(
    userId: map['user_id'] as String,
    id: map['id'] as String,
    judul: map['judul'] as String,
    isi: map['isi'] as String,
    kategori: map['kategori'] as String,
    waktu: map['waktu'] as String,
    deleted: (map['deleted'] as int) == 1,
    dirty: (map['dirty'] as int) == 1,
    revision: map['revision'] as int,
  );

  Map<String, Object?> toSqlite() => {
    'user_id': userId,
    'id': id,
    'judul': judul,
    'isi': isi,
    'kategori': kategori,
    'waktu': waktu,
    'deleted': deleted ? 1 : 0,
    'dirty': dirty ? 1 : 0,
    'revision': revision,
  };

  Map<String, dynamic> toSupabase() => {
    'user_id': userId,
    'id': id,
    'judul': judul,
    'isi': isi,
    'kategori': kategori,
    'waktu': waktu,
    'deleted': deleted,
  };
}

const List<String> kategoriSasaran = ['Ibu Hamil', 'Balita', 'Lansia'];

/// Format waktu lokal menjadi YYYY-MM-DD HH:mm.
String formatWaktu(DateTime dt) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${dt.year}-${two(dt.month)}-${two(dt.day)} '
      '${two(dt.hour)}:${two(dt.minute)}';
}

/// Tanggal hari ini dalam format YYYY-MM-DD.
String tanggalHariIni() => formatWaktu(DateTime.now()).substring(0, 10);
