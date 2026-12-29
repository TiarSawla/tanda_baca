import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tanda_baca/screens/book_detail_screen.dart';
import 'package:tanda_baca/models/book_log.dart';

void main() {
  testWidgets('Detail, validasi edit dan batal hapus', (tester) async {
    const book = BookLog(
      id: 1,
      judul: 'Tes',
      penulis: 'Nama',
      kategori: 'Fiksi',
      status: 'Sedang Dibaca',
      halamanDibaca: 20,
      totalHalaman: 100,
      tanggalMulai: '2026-01-01',
    );
    await tester.pumpWidget(
      const MaterialApp(home: BookDetailScreen(book: book)),
    );
    expect(
      tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value,
      0.2,
    );
    expect(find.byIcon(Icons.menu_book_rounded), findsOneWidget);
    Future<void> tap(String label) async {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle(
        const Duration(milliseconds: 100),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 6),
      );
    }

    await tap('Edit');
    await tester.enterText(find.byType(TextFormField).first, '101');
    await tap('Simpan');
    expect(find.text('Masukkan 0–100'), findsOneWidget);
    await tap('Batal');
    await tap('Hapus');
    expect(find.byType(AlertDialog), findsOneWidget);
    await tap('Batal');
    expect(find.text('Tes'), findsOneWidget);
  });
}
