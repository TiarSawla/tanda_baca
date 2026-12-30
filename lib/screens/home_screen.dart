import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import '../db/database_helper.dart';
import '../models/book_log.dart';
import 'book_detail_screen.dart';
import 'book_form_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final Color warnaPutih = const Color(0xFFFFFFFF);
  final Color warnaCard = const Color(0xFFF5F4F0);
  final Color warnaSampul = const Color(0xFFEBEAE6);
  final Color warnaOranye = const Color(0xFFD8795D);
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

  List<BookLog> daftarBuku = [];
  bool sedangMemuat = true;
  bool gagalMemuat = false;
  String filterStatus = 'Semua';

  @override
  void initState() {
    super.initState();
    ambilDataBuku();
  }

  Future<void> ambilDataBuku() async {
    try {
      final data = await DatabaseHelper.instance.getBooks();
      if (!mounted) return;
      setState(() {
        daftarBuku = data;
        sedangMemuat = false;
        gagalMemuat = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        sedangMemuat = false;
        gagalMemuat = true;
      });
    }
  }

  int hitungStatus(String status) {
    if (status == 'Semua') return daftarBuku.length;
    return daftarBuku.where((buku) => buku.status == status).length;
  }

  List<BookLog> ambilBukuSesuaiFilter() {
    if (filterStatus == 'Semua') return daftarBuku;
    return daftarBuku.where((buku) => buku.status == filterStatus).toList();
  }

  BookLog? ambilBukuUtama(List<BookLog> bukuTampil) {
    if (bukuTampil.isEmpty) return null;
    if (filterStatus == 'Semua') {
      for (final buku in bukuTampil) {
        if (buku.status == 'Sedang Dibaca') {
          return buku;
        }
      }
    }
    return bukuTampil.first;
  }

  List<BookLog> ambilBukuTerbaru(List<BookLog> bukuTampil, BookLog? utama) {
    if (bukuTampil.isEmpty) return [];
    if (utama == null) return bukuTampil;
    final sisa = bukuTampil.where((buku) => buku.id != utama.id).toList();
    if (sisa.isEmpty) return bukuTampil;
    return sisa;
  }

  String formatTanggalLengkap(String tanggal) {
    final dt = DateTime.tryParse(tanggal);
    if (dt == null) return tanggal;
    final hari = dt.day.toString().padLeft(2, '0');
    return '$hari ${namaBulan[dt.month - 1]} ${dt.year}';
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

  Future<void> bukaDetail(BookLog buku) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BookDetailScreen(
          book: buku,
          onEdit: bukaFormEdit,
        ),
      ),
    );
    if (mounted) {
      await ambilDataBuku();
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

  Widget buatSampul(BookLog buku, double lebar, double tinggi) {
    final adaGambar =
        !kIsWeb && buku.gambarPath != null && buku.gambarPath!.isNotEmpty;

    return Container(
      width: lebar,
      height: tinggi,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: warnaSampul,
        borderRadius: BorderRadius.circular(16),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: adaGambar
            ? Image.file(
                File(buku.gambarPath!),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  color: warnaPutih,
                  child: Icon(Icons.menu_book, color: warnaOranye, size: 28),
                ),
              )
            : Container(
                color: warnaPutih,
                child: Icon(Icons.menu_book, color: warnaOranye, size: 28),
              ),
      ),
    );
  }

  Widget buatCardUtama(BookLog buku) {
    final persen = (buku.progress.clamp(0.0, 1.0) * 100).round();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: warnaCard,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              buatSampul(buku, 96, 134),
              const SizedBox(width: 16),
              Expanded(
                child: SizedBox(
                  height: 134,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        buku.judul,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: warnaHitam,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        buku.penulis,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: warnaAbu,
                          fontSize: 13.5,
                        ),
                      ),
                      const Spacer(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${buku.halamanDibaca} / ${buku.totalHalaman} hal',
                            style: TextStyle(
                              color: ambilWarnaTeksProgress(buku),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '$persen%',
                            style: TextStyle(
                              color: warnaHitam,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(100),
                        child: LinearProgressIndicator(
                          value: buku.progress.clamp(0.0, 1.0),
                          minHeight: 6,
                          backgroundColor: warnaAbuMuda,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            ambilWarnaBarProgress(buku),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Mulai ${formatTanggalLengkap(buku.tanggalMulai)}',
                        style: TextStyle(
                          color: warnaAbu,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => bukaDetail(buku),
              style: ElevatedButton.styleFrom(
                backgroundColor: warnaHitam,
                foregroundColor: warnaPutih,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(100),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Lanjut Baca Resensi',
                    style: TextStyle(
                      color: warnaPutih,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    color: warnaPutih,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buatCardTerbaru(BookLog buku) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => bukaDetail(buku),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buatSampul(buku, double.infinity, 132),
          const SizedBox(height: 6),
          Text(
            buku.judul,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: warnaHitam,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            buku.penulis,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: warnaOranye,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Spacer(),
          Text(
            'Mulai ${formatTanggalPendek(buku.tanggalMulai)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: warnaAbu,
              fontSize: 10.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            buku.tanggalSelesai == null || buku.tanggalSelesai!.isEmpty
                ? 'Selesai -'
                : 'Selesai ${formatTanggalPendek(buku.tanggalSelesai!)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: warnaAbu,
              fontSize: 10.5,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bukuTampil = ambilBukuSesuaiFilter();
    final bukuUtama = ambilBukuUtama(bukuTampil);
    final bukuTerbaru = ambilBukuTerbaru(bukuTampil, bukuUtama);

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
              'TandaBaca',
              style: TextStyle(
                color: warnaHitam,
                fontSize: 24,
                fontWeight: FontWeight.bold,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Lanjutkan bacaan terakhirmu',
              style: TextStyle(
                color: warnaAbu,
                fontSize: 14,
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.only(top: 12),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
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
            const SizedBox(height: 20),
            if (sedangMemuat)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (gagalMemuat)
              Center(
                child: TextButton(
                  onPressed: ambilDataBuku,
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
                  'Belum ada bacaan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: warnaAbu, fontSize: 14),
                ),
              )
            else ...[
              if (bukuUtama != null) buatCardUtama(bukuUtama),
              const SizedBox(height: 24),
              Text(
                'Terbaru',
                style: TextStyle(
                  color: warnaHitam,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 14),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: bukuTerbaru.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 16,
                  mainAxisExtent: 218,
                ),
                itemBuilder: (context, index) {
                  return buatCardTerbaru(bukuTerbaru[index]);
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
