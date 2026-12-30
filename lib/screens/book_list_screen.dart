import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import '../db/database_helper.dart';
import '../models/book_log.dart';
import 'book_detail_screen.dart';
import 'book_form_screen.dart';

class BookListScreen extends StatefulWidget {
  const BookListScreen({super.key, this.onEdit});
  final BookEditor? onEdit;

  @override
  State<BookListScreen> createState() => _BookListScreenState();
}

class _BookListScreenState extends State<BookListScreen> {
  final Color warnaPutih = const Color(0xFFFFFFFF);
  final Color warnaCard = const Color(0xFFF5F4F0);
  final Color warnaSampul = const Color(0xFFEBEAE6);
  final Color warnaOranye = const Color(0xFFD8795D);
  final Color warnaOranyeMuda = const Color(0xFFFAF0EC);
  final Color warnaHitam = const Color(0xFF141312);
  final Color warnaAbu = const Color(0xFF6E6A66);
  final Color warnaAbuMuda = const Color(0xFFE3E1DC);
  final Color warnaHijau = const Color(0xFF3E8E63);

  final List<String> namaBulan = const [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  List<BookLog> books = [];
  bool loading = true;
  bool failed = false;
  String filterStatus = 'Semua';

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

  int hitungStatus(String status) {
    if (status == 'Semua') return books.length;
    return books.where((buku) => buku.status == status).length;
  }

  List<BookLog> ambilBukuSesuaiFilter() {
    if (filterStatus == 'Semua') return books;
    return books.where((buku) => buku.status == filterStatus).toList();
  }

  String formatTanggalPendek(String tanggal) {
    final dt = DateTime.tryParse(tanggal);
    if (dt == null) return tanggal;
    final hari = dt.day.toString().padLeft(2, '0');
    return '$hari ${namaBulan[dt.month - 1]}';
  }

  Color ambilWarnaTeksProgress(BookLog buku) {
    if (buku.status == 'Selesai' ||
        (buku.totalHalaman > 0 && buku.halamanDibaca >= buku.totalHalaman)) {
      return warnaHijau;
    }
    if (buku.halamanDibaca == 0) {
      return warnaAbu;
    }
    return warnaOranye;
  }

  Color ambilWarnaBarProgress(BookLog buku) {
    if (buku.status == 'Selesai' ||
        (buku.totalHalaman > 0 && buku.halamanDibaca >= buku.totalHalaman)) {
      return warnaHijau;
    }
    return warnaOranye;
  }

  Color ambilWarnaStatus(String status) {
    if (status == 'Selesai') return warnaHijau;
    if (status == 'Sedang Dibaca') return warnaOranye;
    return warnaAbu;
  }

  IconData ambilIkonStatus(String status) {
    if (status == 'Selesai') return Icons.check_circle_outline;
    if (status == 'Sedang Dibaca') return Icons.menu_book_outlined;
    return Icons.bookmark_border;
  }

  Future<void> openDetail(BookLog book) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BookDetailScreen(
          book: book,
          onEdit: widget.onEdit ?? bukaFormEdit,
        ),
      ),
    );
    if (mounted) await reload();
  }

  Future<void> editBuku(BookLog book) async {
    await (widget.onEdit ?? bukaFormEdit)(context, book);
    if (mounted) await reload();
  }

  Future<void> hapusBuku(BookLog book) async {
    final konfirmasi = await showDialog<bool>(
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

    if (konfirmasi != true || book.id == null) return;

    try {
      await DatabaseHelper.instance.deleteBook(book.id!);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Buku berhasil dihapus')),
      );
      await reload();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal menghapus buku. Silakan coba lagi.')),
      );
    }
  }

  Widget buatChipFilter(String nilaiStatus, String label) {
    final aktif = filterStatus == nilaiStatus;
    return ElevatedButton(
      onPressed: () {
        setState(() {
          filterStatus = nilaiStatus;
        });
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: aktif ? warnaOranye : warnaCard,
        foregroundColor: aktif ? warnaPutih : warnaAbu,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(100),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: aktif ? FontWeight.w600 : FontWeight.w500,
        ),
      ),
    );
  }

  Widget buatSampul(BookLog buku) {
    final adaGambar =
        !kIsWeb && buku.gambarPath != null && buku.gambarPath!.isNotEmpty;

    return Container(
      width: 82,
      height: 124,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: warnaSampul,
        borderRadius: BorderRadius.circular(14),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: adaGambar
            ? Image.file(
                File(buku.gambarPath!),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  color: warnaPutih,
                  child: Icon(Icons.menu_book, color: warnaOranye, size: 26),
                ),
              )
            : Container(
                color: warnaPutih,
                child: Icon(Icons.menu_book, color: warnaOranye, size: 26),
              ),
      ),
    );
  }

  Widget buatCardBuku(BookLog buku) {
    final persen = (buku.progress.clamp(0.0, 1.0) * 100).round();
    final resensiTeks = (buku.resensi ?? '').trim().isEmpty
        ? 'Belum ada resensi'
        : buku.resensi!.trim();
    final warnaStatus = ambilWarnaStatus(buku.status);

    return Card(
      color: warnaCard,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openDetail(buku),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              buatSampul(buku),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            buku.judul,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: warnaHitam,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Mulai ${formatTanggalPendek(buku.tanggalMulai)}',
                          style: TextStyle(
                            color: warnaAbu,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${buku.penulis} • ${buku.kategori}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: warnaAbu,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      resensiTeks,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: warnaAbu,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(100),
                      child: LinearProgressIndicator(
                        value: buku.progress.clamp(0.0, 1.0),
                        minHeight: 5,
                        backgroundColor: warnaAbuMuda,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          ambilWarnaBarProgress(buku),
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${buku.halamanDibaca} / ${buku.totalHalaman} hal ($persen%)',
                      style: TextStyle(
                        color: ambilWarnaTeksProgress(buku),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        TextButton.icon(
                          onPressed: () => editBuku(buku),
                          style: TextButton.styleFrom(
                            foregroundColor: warnaOranye,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 2,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          icon: const Icon(Icons.edit_outlined, size: 15),
                          label: const Text(
                            'Edit',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton.icon(
                          onPressed: () => hapusBuku(buku),
                          style: TextButton.styleFrom(
                            foregroundColor: warnaHitam,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 2,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          icon: const Icon(Icons.delete_outline, size: 15),
                          label: const Text(
                            'Hapus',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Icon(
                                ambilIkonStatus(buku.status),
                                size: 14,
                                color: warnaStatus,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  buku.status,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: warnaStatus,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bukuTampil = ambilBukuSesuaiFilter();

    return Scaffold(
      backgroundColor: warnaPutih,
      appBar: AppBar(
        backgroundColor: warnaPutih,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 72,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Daftar Buku',
              style: TextStyle(
                color: warnaHitam,
                fontSize: 24,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Koleksi buku bacaanmu',
              style: TextStyle(
                color: warnaAbu,
                fontSize: 14,
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: warnaOranyeMuda,
                borderRadius: BorderRadius.circular(100),
              ),
              child: Text(
                '${books.length} Buku',
                style: TextStyle(
                  color: warnaOranye,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.all(20),
        child: ListView(
          children: [
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  buatChipFilter('Semua', 'Semua (${hitungStatus('Semua')})'),
                  const SizedBox(width: 10),
                  buatChipFilter(
                    'Sedang Dibaca',
                    'Dibaca (${hitungStatus('Sedang Dibaca')})',
                  ),
                  const SizedBox(width: 10),
                  buatChipFilter(
                    'Rencana',
                    'Rencana (${hitungStatus('Rencana')})',
                  ),
                  const SizedBox(width: 10),
                  buatChipFilter(
                    'Selesai',
                    'Selesai (${hitungStatus('Selesai')})',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (failed)
              Center(
                child: TextButton(
                  onPressed: reload,
                  child: const Text('Gagal memuat buku. Coba lagi'),
                ),
              )
            else if (bukuTampil.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: warnaCard,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Belum ada buku.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: warnaAbu, fontSize: 14),
                ),
              )
            else
              for (final book in bukuTampil) buatCardBuku(book),
          ],
        ),
      ),
    );
  }
}
