import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:tanda_baca/db/database_helper.dart';
import 'package:tanda_baca/models/book_log.dart';

void main() {
  test('CRUD, batas halaman, persistensi dan seed sekali', () async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final dir = await Directory.systemTemp.createTemp('tanda_baca_');
    await databaseFactory.setDatabasesPath(dir.path);
    final db = DatabaseHelper.instance;
    addTearDown(() async {
      await db.close();
      await dir.delete(recursive: true);
    });
    final books = await db.getBooks();
    expect(books, hasLength(5));
    final row = books.last.toMap()
      ..addAll({
        'judul': 'Tes',
        'gambar_path': '/covers/tes.png',
        'tanggal_selesai': null,
        'status': 'Sedang Dibaca',
        'halaman_dibaca': 10,
      });
    final id = await db.insertBook(BookLog.fromMap(row));
    row['id'] = id;
    row['halaman_dibaca'] = 999;
    await expectLater(
      db.updateBook(BookLog.fromMap(row)),
      throwsA(isA<DatabaseException>()),
    );
    row['halaman_dibaca'] = 33;
    expect(await db.updateBook(BookLog.fromMap(row)), 1);
    await db.close();
    expect((await db.getBook(id))!.toMap(), row);
    for (final book in await db.getBooks()) {
      expect(await db.deleteBook(book.id!), 1);
    }
    await db.close();
    expect(await db.getBooks(), isEmpty);
  });
}
