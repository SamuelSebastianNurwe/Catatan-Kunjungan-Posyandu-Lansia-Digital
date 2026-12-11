import 'package:flutter_test/flutter_test.dart';
import 'package:ta_modul13/data/kunjungan_model.dart';

void main() {
  test('formatWaktu menghasilkan YYYY-MM-DD HH:mm', () {
    expect(formatWaktu(DateTime(2026, 3, 7, 9, 5)), '2026-03-07 09:05');
  });

  test('KunjunganItem bolak-balik ke SQLite tanpa kehilangan data', () {
    const item = KunjunganItem(
      userId: 'u1',
      id: 'a',
      judul: 'SN',
      isi: 'Tensi 130/85',
      kategori: 'Lansia',
      waktu: '2026-12-11 08:30',
      dirty: true,
      revision: 2,
    );
    final back = KunjunganItem.fromSqlite(item.toSqlite());
    expect(back.judul, 'SN');
    expect(back.tanggal, '2026-12-11');
    expect(back.dirty, isTrue);
    expect(back.revision, 2);
    expect(item.toSupabase().containsKey('dirty'), isFalse);
  });
}
