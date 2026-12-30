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
  List<BookLog> books = [];
  bool loading = true;
  bool failed = false;

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    try {
      final data = await DatabaseHelper.instance.getBooks();
      if (!mounted) return;
      setState(() {
        books = data;
        failed = false;
        loading = false;
      });
    } catch (e, stackTrace) {
      debugPrint('Error getBooks: $e');
      debugPrint('$stackTrace');
      if (!mounted) return;
      setState(() {
        failed = true;
        loading = false;
      });
    }
  }

  Future<void> openDetail(BookLog book) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BookDetailScreen(book: book, onEdit: widget.onEdit),
      ),
    );
    if (mounted) await reload();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Daftar Bacaan')),
    body: SafeArea(
      child: RefreshIndicator(
        onRefresh: reload,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (loading)
                const Center(child: CircularProgressIndicator())
              else if (failed)
                TextButton(
                  onPressed: reload,
                  child: const Text('Gagal memuat buku. Coba lagi'),
                )
              else if (books.isEmpty)
                const Text('Belum ada buku', textAlign: TextAlign.center)
              else
                for (final book in books)
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => openDetail(book),
                      child: BookSummary(book: book),
                    ),
                  ),
            ],
          ),
        ),
      ),
    ),
  );
}
