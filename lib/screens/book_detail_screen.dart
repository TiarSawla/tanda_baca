import 'package:flutter/foundation.dart' show kIsWeb;

import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../db/database_helper.dart';
import '../models/book_log.dart';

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
        await (widget.onEdit ?? quickEdit)(context, book);
        final current = await db.getBook(book.id!);
        if (mounted && current != null) setState(() => book = current);
      }
    } catch (_) {
      if (mounted) notify('Operasi gagal. Silakan coba lagi.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  // ponytail: edit ringkas sampai anggota 3 memasang onEdit.
  Future<void> quickEdit(BuildContext context, BookLog book) async {
    final key = GlobalKey<FormState>();
    var pages = book.halamanDibaca.toString();
    var review = book.resensi;
    var status = book.status;
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: const Text('Edit bacaan'),
        content: Form(
          key: key,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: status,
                isExpanded: true,
                items: [
                  for (final s in ['Rencana', 'Sedang Dibaca', 'Selesai'])
                    DropdownMenuItem(value: s, child: Text(s)),
                ],
                onChanged: (v) => status = v!,
              ),
              TextFormField(
                initialValue: pages,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Halaman dibaca'),
                onChanged: (v) => pages = v,
                validator: (v) {
                  final n = int.tryParse(v ?? '');
                  return n == null || n < 0 || n > book.totalHalaman
                      ? 'Masukkan 0–${book.totalHalaman}'
                      : null;
                },
              ),
              TextFormField(
                initialValue: review,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Resensi'),
                onChanged: (v) => review = v,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (key.currentState!.validate()) Navigator.pop(ctx, true);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (saved != true) return;
    final updated = BookLog.fromMap({
      ...book.toMap(),
      'halaman_dibaca': int.parse(pages),
      'resensi': review,
      'status': status,
      'tanggal_selesai': status == 'Selesai' ? book.tanggalSelesai : null,
    });
    if (await DatabaseHelper.instance.updateBook(updated) != 1) {
      throw StateError('Buku tidak ditemukan');
    }
    if (mounted) notify('Perubahan tersimpan');
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Scaffold(
      appBar: AppBar(title: const Text('Detail Buku')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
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
    ),
  );
}
