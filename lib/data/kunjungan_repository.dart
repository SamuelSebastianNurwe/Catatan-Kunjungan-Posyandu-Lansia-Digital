// lib/data/kunjungan_repository.dart
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'kunjungan_model.dart';

class KunjunganRepository {
  static const _tabelLokal = 'kunjungan_lokal';
  static const _tabelCloud = 'kunjungan_posyandu';

  final SupabaseClient _supabase;
  final _uuid = const Uuid();
  Database? _db;

  KunjunganRepository(this._supabase);

  Future<void> initDatabase() async {
    final dbPath = p.join(await getDatabasesPath(), 'posyandu_offline.db');
    _db = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE $_tabelLokal (
            user_id TEXT NOT NULL,
            id TEXT NOT NULL,
            judul TEXT NOT NULL,
            isi TEXT NOT NULL,
            kategori TEXT NOT NULL,
            waktu TEXT NOT NULL,
            deleted INTEGER NOT NULL DEFAULT 0,
            dirty INTEGER NOT NULL DEFAULT 1,
            revision INTEGER NOT NULL DEFAULT 1,
            PRIMARY KEY (user_id, id)
          )
        ''');
      },
    );
  }

  Database get _database => _db!;

  /// Semua kunjungan aktif milik kader, terbaru di atas.
  Future<List<KunjunganItem>> getLocal(String userId) async {
    final rows = await _database.query(
      _tabelLokal,
      where: 'user_id = ? AND deleted = 0',
      whereArgs: [userId],
      orderBy: 'waktu DESC',
    );
    return rows.map(KunjunganItem.fromSqlite).toList();
  }

  /// Jumlah perubahan yang belum terunggah (termasuk hapus).
  Future<int> countPending(String userId) async {
    final res = await _database.rawQuery(
      'SELECT COUNT(*) AS cnt FROM $_tabelLokal '
      'WHERE user_id = ? AND dirty = 1',
      [userId],
    );
    return Sqflite.firstIntValue(res) ?? 0;
  }

  Future<KunjunganItem> create({
    required String userId,
    required String judul,
    required String isi,
    required String kategori,
  }) async {
    final item = KunjunganItem(
      userId: userId,
      id: _uuid.v4(),
      judul: judul.trim().toUpperCase(),
      isi: isi.trim(),
      kategori: kategori,
      waktu: formatWaktu(DateTime.now()),
      dirty: true,
    );
    await _database.insert(_tabelLokal, item.toSqlite());
    return item;
  }

  Future<void> update(
    KunjunganItem existing, {
    required String judul,
    required String isi,
    required String kategori,
  }) async {
    await _database.update(
      _tabelLokal,
      {
        'judul': judul.trim().toUpperCase(),
        'isi': isi.trim(),
        'kategori': kategori,
        'dirty': 1,
        'revision': existing.revision + 1,
      },
      where: 'user_id = ? AND id = ?',
      whereArgs: [existing.userId, existing.id],
    );
  }

  Future<void> softDelete(KunjunganItem item) async {
    await _database.update(
      _tabelLokal,
      {'deleted': 1, 'dirty': 1, 'revision': item.revision + 1},
      where: 'user_id = ? AND id = ?',
      whereArgs: [item.userId, item.id],
    );
  }

  Future<void> restore(KunjunganItem item) async {
    await _database.update(
      _tabelLokal,
      {'deleted': 0, 'dirty': 1, 'revision': item.revision + 2},
      where: 'user_id = ? AND id = ?',
      whereArgs: [item.userId, item.id],
    );
  }

  /// Unggah perubahan lokal lalu unduh data cloud milik kader yang sama.
  Future<void> sync(String userId) async {
    // 1. Unggah baris dirty milik akun aktif
    final dirtyRows = await _database.query(
      _tabelLokal,
      where: 'user_id = ? AND dirty = 1',
      whereArgs: [userId],
    );
    for (final row in dirtyRows) {
      final item = KunjunganItem.fromSqlite(row);
      await _supabase
          .from(_tabelCloud)
          .upsert(item.toSupabase(), onConflict: 'user_id,id');
      // Bersihkan dirty hanya jika revision belum berubah saat upload
      await _database.update(
        _tabelLokal,
        {'dirty': 0},
        where: 'user_id = ? AND id = ? AND revision = ?',
        whereArgs: [userId, item.id, item.revision],
      );
    }

    // 2. Unduh data cloud dan pertahankan baris lokal yang masih dirty
    final remote = await _supabase
        .from(_tabelCloud)
        .select('user_id, id, judul, isi, kategori, waktu, deleted')
        .eq('user_id', userId);

    await _database.transaction((txn) async {
      for (final r in remote) {
        final existing = await txn.query(
          _tabelLokal,
          columns: ['dirty'],
          where: 'user_id = ? AND id = ?',
          whereArgs: [userId, r['id']],
        );
        if (existing.isNotEmpty && (existing.first['dirty'] as int) == 1) {
          continue; // Jangan timpa perubahan lokal yang belum terkirim
        }
        await txn.insert(_tabelLokal, {
          'user_id': r['user_id'],
          'id': r['id'],
          'judul': r['judul'],
          'isi': r['isi'],
          'kategori': r['kategori'],
          'waktu': r['waktu'],
          'deleted': (r['deleted'] as bool) ? 1 : 0,
          'dirty': 0,
          'revision': 1,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }
}
