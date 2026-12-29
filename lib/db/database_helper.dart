import 'package:flutter/foundation.dart' show kIsWeb;

import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../models/book_log.dart';

class DatabaseHelper {
  DatabaseHelper._();
  static final instance = DatabaseHelper._();
  Future<Database>? _opening;
  Future<Database> get database => _opening ??= _open();
  Future<Database> _open() async {
    try {
      return await openDatabase(
        kIsWeb
            ? 'tanda_baca.db'
            : p.join(await getDatabasesPath(), 'tanda_baca.db'),
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
CREATE TABLE reading_logs(
id INTEGER PRIMARY KEY AUTOINCREMENT,
judul TEXT NOT NULL CHECK(trim(judul)<>''),
penulis TEXT NOT NULL CHECK(trim(penulis)<>''),
kategori TEXT NOT NULL CHECK(kategori IN ('Fiksi','Non-Fiksi','Teknologi','Pengembangan Diri','Sejarah')),
status TEXT NOT NULL CHECK(status IN ('Rencana','Sedang Dibaca','Selesai')),
halaman_dibaca INTEGER NOT NULL DEFAULT 0 CHECK(halaman_dibaca BETWEEN 0 AND total_halaman),
total_halaman INTEGER NOT NULL DEFAULT 0 CHECK(total_halaman>=0),
tanggal_mulai TEXT NOT NULL CHECK(date(tanggal_mulai) IS tanggal_mulai),
tanggal_selesai TEXT CHECK(tanggal_selesai IS NULL OR (date(tanggal_selesai) IS tanggal_selesai AND tanggal_selesai>=tanggal_mulai)),
gambar_path TEXT,
resensi TEXT)
''');
          for (final row in [
            [
              'Bumi Manusia',
              'Pramoedya Ananta Toer',
              'Fiksi',
              'Selesai',
              535,
              535,
              '2026-01-04',
              '2026-02-15',
              'Kisah Minke memperlihatkan ketimpangan dalam pendidikan kolonial.',
            ],
            [
              'Atomic Habits',
              'James Clear',
              'Pengembangan Diri',
              'Sedang Dibaca',
              84,
              320,
              '2026-03-01',
              null,
              null,
            ],
            [
              'Laut Bercerita',
              'Leila S. Chudori',
              'Fiksi',
              'Rencana',
              0,
              379,
              '2026-05-10',
              null,
              null,
            ],
            [
              'Clean Code',
              'Robert C. Martin',
              'Teknologi',
              'Sedang Dibaca',
              145,
              464,
              '2026-04-15',
              null,
              'Nama fungsi yang jelas memudahkan pembacaan kode.',
            ],
            [
              'Filosofi Teras',
              'Henry Manampiring',
              'Pengembangan Diri',
              'Selesai',
              346,
              346,
              '2026-04-01',
              '2026-04-22',
              null,
            ],
          ]) {
            await db.rawInsert(
              'INSERT INTO reading_logs(judul,penulis,kategori,status,halaman_dibaca,total_halaman,tanggal_mulai,tanggal_selesai,resensi) VALUES(?,?,?,?,?,?,?,?,?)',
              row,
            );
          }
        },
      );
    } catch (_) {
      _opening = null;
      rethrow;
    }
  }

  Future<void> close() async {
    final db = await _opening;
    await db?.close();
    _opening = null;
  }

  Future<List<BookLog>> getBooks() async => (await (await database).query(
    'reading_logs',
    orderBy: 'id DESC',
  )).map(BookLog.fromMap).toList();
  Future<BookLog?> getBook(int id) async {
    final rows = await (await database).query(
      'reading_logs',
      where: 'id=?',
      whereArgs: [id],
    );
    return rows.isEmpty ? null : BookLog.fromMap(rows.single);
  }

  Future<int> insertBook(BookLog book) async =>
      (await database).insert('reading_logs', book.toMap()..remove('id'));
  Future<int> updateBook(BookLog book) async {
    if (book.id == null) throw ArgumentError('ID buku wajib untuk edit');
    return (await database).update(
      'reading_logs',
      book.toMap()..remove('id'),
      where: 'id=?',
      whereArgs: [book.id],
    );
  }

  Future<int> deleteBook(int id) async =>
      (await database).delete('reading_logs', where: 'id=?', whereArgs: [id]);

  // Salin hasil picker dari cache sebelum menyimpan gambarPath.
  Future<String> saveCover(String source) async {
    final dir = await Directory(
      p.join((await getApplicationDocumentsDirectory()).path, 'covers'),
    ).create(recursive: true);
    return (await File(source).copy(
      p.join(
        dir.path,
        '${DateTime.now().microsecondsSinceEpoch}${p.extension(source)}',
      ),
    )).path;
  }
}
