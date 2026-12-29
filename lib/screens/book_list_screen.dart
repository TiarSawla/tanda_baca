import 'package:material_ui/material_ui.dart';

import '../db/database_helper.dart';
import '../models/book_log.dart';
import 'book_detail_screen.dart';

class BookListScreen extends StatefulWidget {
  const BookListScreen({super.key, this.onEdit});
  final BookEditor? onEdit;
  @override
  State<BookListScreen> createState() => _BookListScreenState();
}

class _BookListScreenState extends State<BookListScreen> {
  late Future<List<BookLog>> books = DatabaseHelper.instance.getBooks();
  Future<void> reload() async {
    setState(() => books = DatabaseHelper.instance.getBooks());
    try {
      await books;
    } catch (_) {
      /* FutureBuilder menampilkan tombol coba lagi. */
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Daftar Bacaan')),
    body: SafeArea(
      child: FutureBuilder(
        future: books,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: TextButton(
                onPressed: reload,
                child: const Text('Gagal memuat buku. Coba lagi'),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snapshot.requireData;
          return RefreshIndicator(
            onRefresh: reload,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(12),
              itemCount: data.isEmpty ? 1 : data.length,
              itemBuilder: (context, i) {
                if (data.isEmpty) {
                  return const Center(child: Text('Belum ada buku'));
                }
                final book = data[i];
                return Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => BookDetailScreen(
                            book: book,
                            onEdit: widget.onEdit,
                          ),
                        ),
                      );
                      if (mounted) reload();
                    },
                    child: BookSummary(book: book),
                  ),
                );
              },
            ),
          );
        },
      ),
    ),
  );
}
