import 'package:flutter/foundation.dart' show kIsWeb;

import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../db/database_helper.dart';
import '../models/book_log.dart';
import 'book_form_screen.dart';

typedef BookEditor = Future<void> Function(BuildContext context, BookLog book);

class BookSummary extends StatelessWidget {
  const BookSummary({super.key, required this.book});
  final BookLog book;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final path = book.gambarPath;
    final fallback = ColoredBox(
      color: colors.primaryContainer,
      child: Icon(
        Icons.menu_book_rounded,
        size: 36,
        color: colors.onPrimaryContainer,
      ),
    );
    final (bg, fg) = switch (book.status) {
      'Selesai' => (colors.primaryContainer, colors.onPrimaryContainer),
      'Sedang Dibaca' => (colors.tertiaryContainer, colors.onTertiaryContainer),
      _ => (colors.surfaceContainerHighest, colors.onSurface),
    };
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: 76,
              height: 114,
              child: kIsWeb || path == null || path.isEmpty
                  ? fallback
                  : Image.file(
                      File(path),
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => fallback,
                    ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(book.judul, style: text.titleLarge),
                Text(book.penulis, style: text.bodyMedium),
                const SizedBox(height: 8),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    child: Text(
                      book.status,
                      style: text.labelMedium?.copyWith(color: fg),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: book.progress,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(6),
                ),
                const SizedBox(height: 4),
                Text(
                  '${book.halamanDibaca} / ${book.totalHalaman} halaman',
                  style: text.labelLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  'Mulai   ${book.tanggalMulai}\nSelesai   ${book.tanggalSelesai ?? "—"}',
                  style: text.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class BookDetailScreen extends StatefulWidget {
  const BookDetailScreen({super.key, required this.book, this.onEdit});
  final BookLog book;
  final BookEditor? onEdit;
  @override
  State<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends State<BookDetailScreen> {
  late BookLog book = widget.book;
  bool busy = false;
  void notify(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
  Future<void> change(bool deleting) async {
    setState(() => busy = true);
    final db = DatabaseHelper.instance;
    try {
      if (deleting) {
        final yes = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Hapus buku?'),
            content: Text(
              '“${book.judul}” dan resensinya akan dihapus permanen.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Ya, hapus'),
              ),
            ],
          ),
        );
        if (yes != true) return;
        if (await db.deleteBook(book.id!) != 1) {
          throw StateError('Buku tidak ditemukan');
        }
        if (!mounted) return;
        notify('Buku berhasil dihapus');
        Navigator.pop(context, true);
      } else {
        await (widget.onEdit ?? bukaFormEdit)(context, book);
        final current = await db.getBook(book.id!);
        if (mounted && current != null) setState(() => book = current);
      }
    } catch (_) {
      if (mounted) notify('Operasi gagal. Silakan coba lagi.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Scaffold(
      appBar: AppBar(title: const Text('Detail Buku')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(child: BookSummary(book: book)),
            const SizedBox(height: 16),
            Text(
              book.kategori,
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const Divider(height: 32),
            Text('Resensi', style: Theme.of(context).textTheme.titleMedium),
            Text(
              (book.resensi ?? '').trim().isEmpty
                  ? 'Belum ada resensi'
                  : book.resensi!,
            ),
            const SizedBox(height: 24),
            Row(
              spacing: 12,
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: busy ? null : () => change(false),
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Edit'),
                  ),
                ),
                Expanded(
                  child: TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.error,
                    ),
                    onPressed: busy ? null : () => change(true),
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Hapus'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
