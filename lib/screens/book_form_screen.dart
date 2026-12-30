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
        title: Text(modeEdit ? 'Edit Bacaan' : 'Tambah Bacaan'), titleTextStyle: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: Color(0xFF141312), letterSpacing: -0.5)
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              ElevatedButton(
                onPressed: sedangMenyimpan ? null : pilihGambar,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF7F5F2),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: const BorderSide(
                      color: Color(0xFFD8795D),
                      width: 1.2,
                    ),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      adaGambar ? Icons.edit : Icons.add_photo_alternate,
                      color: const Color(0xFFD8795D),
                      size: 30,
                    ),
                    const SizedBox(width: 14),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          adaGambar ? 'Ganti Sampul Buku' : 'Pilih Sampul Buku',
                          style: const TextStyle(
                            color: Color(0xFF141312),
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Unggah dari galeri atau kamera • Opsional',
                          style: TextStyle(
                            color: Color(0xFF73706C),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children:[
              Text('Judul Buku', style: TextStyle(color: Color(0xFF141312), fontSize: 14, fontWeight: FontWeight.w500)),
              SizedBox(height: 8),
              TextField(
                controller: judul,
                decoration: const InputDecoration(
                  filled: true,
                  fillColor: Color(0xFFF7F5F2),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(16)),
                    borderSide: BorderSide.none
                  ),
                  hintText: 'Masukkan judul buku',
                  hintStyle: TextStyle(color: Color(0xFF9E9A95), fontSize: 15,),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(16)),
                    borderSide: BorderSide(color: Color(0xFFD8795D), width: 1.4),
                  ),
                ),
              ),
            ]
          ),
          const SizedBox(height: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children:[
              Text('Penulis', style: TextStyle(color: Color(0xFF141312), fontSize: 14, fontWeight: FontWeight.w500)),
              SizedBox(height: 8),
              TextField(
                controller: penulis,
                decoration: const InputDecoration(
                  filled: true,
                  fillColor: Color(0xFFF7F5F2),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(16)),
                    borderSide: BorderSide.none
                  ),
                  hintText: 'Contoh: J.K. Rowling',
                  hintStyle: TextStyle(color: Color(0xFF9E9A95), fontSize: 15,),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(16)),
                    borderSide: BorderSide(color: Color(0xFFD8795D), width: 1.4),
                  ),
                ),
              ),
            ]
          ),
          SizedBox(height: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children:[
              Text('Kategori', style: TextStyle(color: Color(0xFF141312), fontSize: 14, fontWeight: FontWeight.w500)),
              SizedBox(height: 8),
              DropdownButtonFormField<String>(
                key: ValueKey(kategori),
                initialValue: kategori,
                isExpanded: true,
                dropdownColor: const Color(0xFFFFFFFF),
                borderRadius: BorderRadius.circular(16),
                decoration: const InputDecoration(
                  filled: true,
                  fillColor: Color(0xFFF7F5F2),
                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(16)),
                    borderSide: BorderSide.none
                  ),
                ),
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
            ]
          ),
          const SizedBox(height: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children:[
              Text('Status', style: TextStyle(color: Color(0xFF141312), fontSize: 14, fontWeight: FontWeight.w500)),
              SizedBox(height: 8),
              DropdownButtonFormField<String>(
                key: ValueKey(status),
                initialValue: status,
                isExpanded: true,
                dropdownColor: const Color(0xFFFFFFFF),
                borderRadius: BorderRadius.circular(16),
                decoration: const InputDecoration(
                  filled: true,
                  fillColor: Color(0xFFF7F5F2),
                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(16)),
                    borderSide: BorderSide.none
                  ),
                ),
                items: daftarStatus
                    .map((item) => DropdownMenuItem(value: item, child: Text(item)))
                    .toList(),
                onChanged: ubahStatus,
              ),
            ]
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children:[
                    Text('Halaman Dibaca', style: TextStyle(color: Color(0xFF141312), fontSize: 14, fontWeight: FontWeight.w500)),
                    SizedBox(height: 8),
                    TextField(
                      controller: halamanDibaca,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        filled: true,
                        fillColor: Color(0xFFF7F5F2),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(16)),
                          borderSide: BorderSide.none
                        ),
                        hintText: 'Contoh: 150',
                        hintStyle: TextStyle(color: Color(0xFF9E9A95), fontSize: 15,),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(16)),
                          borderSide: BorderSide(color: Color(0xFFD8795D), width: 1.4),
                        ),
                      ),
                      onChanged: (_) => cekSinkronHalaman(),
                    ),
                  ]
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children:[
                    Text('Total Halaman', style: TextStyle(color: Color(0xFF141312), fontSize: 14, fontWeight: FontWeight.w500)),
                    SizedBox(height: 8),
                    TextField(
                      controller: totalHalaman,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        filled: true,
                        fillColor: Color(0xFFF7F5F2),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(16)),
                          borderSide: BorderSide.none
                        ),
                        hintText: 'Contoh: 300',
                        hintStyle: TextStyle(color: Color(0xFF9E9A95), fontSize: 15,),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(16)),
                          borderSide: BorderSide(color: Color(0xFFD8795D), width: 1.4),
                        ),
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
                  ]
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Tanggal Mulai
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Tanggal Mulai *',
                      style: TextStyle(
                        color: Color(0xFF141312),
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Material(
                      color: const Color(0xFFF7F5F2),
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: sedangMenyimpan ? null : pilihTanggalMulai,
                        child: Container(
                          height: 52,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.calendar_today_outlined,
                                size: 18,
                                color: Color(0xFFD8795D),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  tanggalMulai == null
                                      ? 'Pilih tanggal'
                                      : formatTanggal(tanggalMulai),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: tanggalMulai == null
                                        ? const Color(0xFF9E9A95)
                                        : const Color(0xFF141312),
                                    fontSize: 14.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),

              // Tanggal Selesai
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Tanggal Selesai',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Color(0xFF141312),
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Text(
                          'Opsional',
                          style: TextStyle(
                            color: Color(0xFF73706C),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Material(
                      color: const Color(0xFFF7F5F2),
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: sedangMenyimpan ? null : pilihTanggalSelesai,
                        child: Container(
                          height: 52,
                          padding: const EdgeInsets.only(left: 14, right: 10),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.calendar_today_outlined,
                                size: 18,
                                color: Color(0xFFD8795D),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  tanggalSelesai == null
                                      ? 'Pilih tanggal'
                                      : formatTanggal(tanggalSelesai),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: tanggalSelesai == null
                                        ? const Color(0xFF9E9A95)
                                        : const Color(0xFF141312),
                                    fontSize: 14.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children:[
              Text('Resensi', style: TextStyle(color: Color(0xFF141312), fontSize: 14, fontWeight: FontWeight.w500)),
              SizedBox(height: 8),
              TextField(
                controller: resensi,
                maxLines: 5,
                decoration: const InputDecoration(
                  filled: true,
                  fillColor: Color(0xFFF7F5F2),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(16)),
                    borderSide: BorderSide.none
                  ),
                  hintText: 'Tulis resensi singkat tentang buku ini',
                  hintStyle: TextStyle(color: Color(0xFF9E9A95), fontSize: 15,),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(16)),
                    borderSide: BorderSide(color: Color(0xFFD8795D), width: 1.4),
                  ),
                ),
              ),
            ]
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: sedangMenyimpan ? null : simpan,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF141312),
              foregroundColor: const Color(0xFFFFFFFF),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(25),
              ),
            ),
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
