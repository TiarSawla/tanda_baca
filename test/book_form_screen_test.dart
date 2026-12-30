import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tanda_baca/models/book_log.dart';
import 'package:tanda_baca/screens/book_form_screen.dart';

void main() {
  testWidgets('Validasi judul kosong dan sinkron status Selesai', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: BookFormScreen()));

    await tester.scrollUntilVisible(
      find.text('Simpan'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Simpan'));
    await tester.pump();
    expect(find.text('Judul buku wajib diisi'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Total Halaman'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Total Halaman'),
      '100',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Halaman Dibaca'),
      '100',
    );
    await tester.pump();
    expect(find.text('Selesai'), findsOneWidget);
  });

  testWidgets('Mode Edit menampilkan data buku awal', (tester) async {
    const buku = BookLog(
      id: 1,
      judul: 'Bumi Manusia',
      penulis: 'Pramoedya Ananta Toer',
      kategori: 'Fiksi',
      status: 'Sedang Dibaca',
      halamanDibaca: 50,
      totalHalaman: 535,
      tanggalMulai: '2026-01-04',
    );

    await tester.pumpWidget(const MaterialApp(home: BookFormScreen(book: buku)));

    expect(find.text('Edit Bacaan'), findsOneWidget);
    expect(find.text('Bumi Manusia'), findsOneWidget);
    expect(find.text('Pramoedya Ananta Toer'), findsOneWidget);
    expect(find.text('2026-01-04'), findsOneWidget);
  });
}
