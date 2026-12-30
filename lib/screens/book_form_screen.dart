import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../db/database_helper.dart';
import '../models/book_log.dart';

Future<void> bukaFormEdit(BuildContext context, BookLog book) async {
  await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => BookFormScreen(book: book),
    ),
  );
}

class BookFormScreen extends StatefulWidget {
  const BookFormScreen({super.key, this.book});

  final BookLog? book;

  @override
  State<BookFormScreen> createState() => _BookFormScreenState();
}

class _BookFormScreenState extends State<BookFormScreen> {
  final judul = TextEditingController();
  final penulis = TextEditingController();
  final halamanDibaca = TextEditingController(text: '0');
  final totalHalaman = TextEditingController();
  final resensi = TextEditingController();

  final daftarKategori = [
    'Fiksi',
    'Non-Fiksi',
    'Teknologi',
    'Pengembangan Diri',
    'Sejarah',
  ];

  final daftarStatus = [
    'Rencana',
    'Sedang Dibaca',
    'Selesai',
  ];

  String kategori = 'Fiksi';
  String status = 'Rencana';
  DateTime? tanggalMulai;
  DateTime? tanggalSelesai;
  String? gambarPath;
  bool gambarBaru = false;
  bool sedangMenyimpan = false;

  bool get modeEdit => widget.book != null;

  @override
  void initState() {
    super.initState();

    final data = widget.book;
    if (data != null) {
      judul.text = data.judul;
      penulis.text = data.penulis;
      halamanDibaca.text = data.halamanDibaca.toString();
      totalHalaman.text = data.totalHalaman.toString();
      resensi.text = data.resensi ?? '';
      kategori = data.kategori;
      status = data.status;
      tanggalMulai = DateTime.tryParse(data.tanggalMulai);
      tanggalSelesai = data.tanggalSelesai == null
          ? null
          : DateTime.tryParse(data.tanggalSelesai!);
      gambarPath = data.gambarPath;
    }
  }

  @override
  void dispose() {
    judul.dispose();
    penulis.dispose();
    halamanDibaca.dispose();
    totalHalaman.dispose();
    resensi.dispose();
    super.dispose();
  }

  void tampilPesan(String pesan) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(pesan)),
    );
  }

  String formatTanggal(DateTime? tanggal) {
    if (tanggal == null) return '';
    return DateFormat('yyyy-MM-dd').format(tanggal);
  }

  Future<void> pilihGambar() async {
    try {
      final picker = ImagePicker();
      final hasil = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );

      if (!mounted || hasil == null) return;

      setState(() {
        gambarPath = hasil.path;
        gambarBaru = true;
      });
    } catch (_) {
      if (!mounted) return;
      tampilPesan('Gagal memilih gambar dari galeri');
    }
  }

  void hapusGambar() {
    setState(() {
      gambarPath = null;
      gambarBaru = false;
    });
  }

  Future<void> pilihTanggalMulai() async {
    final hasil = await showDatePicker(
      context: context,
      initialDate: tanggalMulai ?? DateTime.now(),
      firstDate: DateTime(1990),
      lastDate: DateTime(2100),
    );

    if (!mounted || hasil == null) return;

    setState(() {
      tanggalMulai = DateTime(hasil.year, hasil.month, hasil.day);
    });
  }

  Future<void> pilihTanggalSelesai() async {
    final batasAwal = tanggalMulai ?? DateTime(1990);
    DateTime tanggalAwal = tanggalSelesai ?? DateTime.now();
    if (tanggalAwal.isBefore(batasAwal)) {
      tanggalAwal = batasAwal;
    }

    final hasil = await showDatePicker(
      context: context,
      initialDate: tanggalAwal,
      firstDate: batasAwal,
      lastDate: DateTime(2100),
    );

    if (!mounted || hasil == null) return;

    setState(() {
      tanggalSelesai = DateTime(hasil.year, hasil.month, hasil.day);
    });
  }

  void ubahStatus(String? nilai) {
    if (nilai == null) return;

    setState(() {
      status = nilai;
      final total = int.tryParse(totalHalaman.text.trim());
      if (status == 'Selesai' && total != null && total >= 1) {
        halamanDibaca.text = total.toString();
      }
    });
  }

  void cekSinkronHalaman() {
    final dibaca = int.tryParse(halamanDibaca.text.trim());
    final total = int.tryParse(totalHalaman.text.trim());
    if (total == null || total < 1 || dibaca == null) return;

    setState(() {
      if (dibaca == total) {
        status = 'Selesai';
      } else if (dibaca < total && status == 'Selesai') {
        status = dibaca == 0 ? 'Rencana' : 'Sedang Dibaca';
      }
    });
  }

  Future<void> simpan() async {
    if (judul.text.trim().isEmpty) {
      tampilPesan('Judul buku wajib diisi');
      return;
    }
    if (penulis.text.trim().isEmpty) {
      tampilPesan('Nama penulis wajib diisi');
      return;
    }

    final total = int.tryParse(totalHalaman.text.trim());
    final dibaca = int.tryParse(halamanDibaca.text.trim());
    if (total == null || total < 1) {
      tampilPesan('Total halaman wajib angka minimal 1');
      return;
    }
    if (dibaca == null || dibaca < 0) {
      tampilPesan('Halaman dibaca wajib angka 0 atau lebih');
      return;
    }
    if (dibaca > total) {
      tampilPesan('Halaman dibaca tidak boleh melebihi total halaman');
      return;
    }

    if (tanggalMulai == null) {
      tampilPesan('Tanggal mulai baca wajib dipilih');
      return;
    }
    if (tanggalSelesai != null && tanggalSelesai!.isBefore(tanggalMulai!)) {
      tampilPesan('Tanggal selesai tidak boleh sebelum tanggal mulai');
      return;
    }

    setState(() {
      sedangMenyimpan = true;
    });

    try {
      String? pathSimpan = gambarPath;
      if (gambarBaru && pathSimpan != null && !kIsWeb) {
        pathSimpan = await DatabaseHelper.instance.saveCover(pathSimpan);
      }

      final buku = BookLog(
        id: widget.book?.id,
        judul: judul.text.trim(),
        penulis: penulis.text.trim(),
        kategori: kategori,
        status: status,
        halamanDibaca: dibaca,
        totalHalaman: total,
        tanggalMulai: formatTanggal(tanggalMulai),
        tanggalSelesai: tanggalSelesai == null
            ? null
            : formatTanggal(tanggalSelesai),
        gambarPath: pathSimpan,
        resensi: resensi.text.trim().isEmpty ? null : resensi.text.trim(),
      );

      if (modeEdit) {
        await DatabaseHelper.instance.updateBook(buku);
      } else {
        await DatabaseHelper.instance.insertBook(buku);
      }

      if (!mounted) return;

      tampilPesan(
        modeEdit ? 'Perubahan berhasil disimpan' : 'Bacaan berhasil ditambahkan',
      );
      Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      tampilPesan('Gagal menyimpan data. Silakan coba lagi.');
    } finally {
      if (mounted) {
        setState(() {
          sedangMenyimpan = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final adaGambar = gambarPath != null && gambarPath!.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(modeEdit ? 'Edit Bacaan' : 'Tambah Bacaan'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Container(
                width: 80,
                height: 115,
                color: Colors.grey.shade200,
                child: !adaGambar || kIsWeb
                    ? const Icon(Icons.menu_book, size: 40)
                    : Image.file(
                        File(gambarPath!),
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            const Icon(Icons.menu_book, size: 40),
                      ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Sampul Buku (Opsional)',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: sedangMenyimpan ? null : pilihGambar,
                      child: Text(adaGambar ? 'Ganti Gambar' : 'Pilih Gambar'),
                    ),
                    if (adaGambar)
                      TextButton(
                        onPressed: sedangMenyimpan ? null : hapusGambar,
                        child: const Text('Hapus Gambar'),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: judul,
            decoration: const InputDecoration(
              labelText: 'Judul Buku',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: penulis,
            decoration: const InputDecoration(
              labelText: 'Penulis',
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: kategori,
            decoration: const InputDecoration(labelText: 'Kategori'),
            items: daftarKategori
                .map((item) => DropdownMenuItem(value: item, child: Text(item)))
                .toList(),
            onChanged: (nilai) {
              if (nilai == null) return;
              setState(() {
                kategori = nilai;
              });
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: ValueKey(status),
            initialValue: status,
            decoration: const InputDecoration(labelText: 'Status Baca'),
            items: daftarStatus
                .map((item) => DropdownMenuItem(value: item, child: Text(item)))
                .toList(),
            onChanged: ubahStatus,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: halamanDibaca,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Halaman Dibaca',
                  ),
                  onChanged: (_) => cekSinkronHalaman(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: totalHalaman,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Total Halaman',
                  ),
                  onChanged: (nilai) {
                    final total = int.tryParse(nilai.trim());
                    if (status == 'Selesai' && total != null && total >= 1) {
                      halamanDibaca.text = total.toString();
                    } else {
                      cekSinkronHalaman();
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Tanggal Mulai Baca (Wajib)'),
            subtitle: Text(
              tanggalMulai == null
                  ? 'Belum dipilih'
                  : formatTanggal(tanggalMulai),
            ),
            trailing: const Icon(Icons.calendar_today),
            onTap: sedangMenyimpan ? null : pilihTanggalMulai,
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Tanggal Selesai Baca (Opsional)'),
            subtitle: Text(
              tanggalSelesai == null
                  ? 'Belum dipilih'
                  : formatTanggal(tanggalSelesai),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (tanggalSelesai != null)
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: sedangMenyimpan
                        ? null
                        : () {
                            setState(() {
                              tanggalSelesai = null;
                            });
                          },
                  ),
                const Icon(Icons.calendar_today),
              ],
            ),
            onTap: sedangMenyimpan ? null : pilihTanggalSelesai,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: resensi,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Resensi / Catatan (Opsional)',
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: sedangMenyimpan ? null : simpan,
            child: Text(
              sedangMenyimpan
                  ? 'Menyimpan...'
                  : (modeEdit ? 'Simpan Perubahan' : 'Simpan'),
            ),
          ),
        ],
      ),
    );
  }
}
