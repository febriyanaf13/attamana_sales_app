// VERSI 67: pratinjau lampiran progres sample (gambar & PDF) di aplikasi Sales, hanya baca.
//
// - Gambar: bisa di-zoom (cubit / ketuk 2x), geser kiri-kanan untuk lampiran berikutnya.
// - PDF: diunduh lalu ditampilkan per halaman memakai paket `printing` (sudah ada di pubspec), termasuk tombol bagikan.
// - Semua jenis file bisa dibuka dengan aplikasi lain di HP (unduh ke folder sementara lalu open_file).
// Halaman ditutup dengan Navigator.pop (bukan Get.back) supaya tidak hanya menutup snackbar (lihat VERSI 59).

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';

import '../../sales_module/shared/sales_ui.dart';

/// Satu file lampiran langkah sample (API GET sample/{id}/progres -> langkah[].lampiran[]).
class LampiranFile {
  final int id;
  final String nama;
  final String url;
  final String jenis; // GAMBAR / PDF / LAIN
  final String ekstensi;
  final String catatan;
  final String waktu;
  final String oleh;
  final bool terbaru;
  final String langkah; // nama langkah (diisi aplikasi)

  const LampiranFile({
    required this.id,
    required this.nama,
    required this.url,
    required this.jenis,
    required this.ekstensi,
    this.catatan = '',
    this.waktu = '',
    this.oleh = '',
    this.terbaru = false,
    this.langkah = '',
  });

  bool get gambar => jenis == 'GAMBAR';
  bool get pdf => jenis == 'PDF';

  factory LampiranFile.fromJson(Map<String, dynamic> j, {String langkah = ''}) => LampiranFile(
        id: intDari(j['id']),
        nama: teksDari(j['nama']),
        url: teksDari(j['url']),
        jenis: teksDari(j['jenis']),
        ekstensi: teksDari(j['ekstensi']),
        catatan: teksDari(j['catatan']),
        waktu: teksDari(j['waktu']),
        oleh: teksDari(j['oleh']),
        terbaru: boolDari(j['terbaru']),
        langkah: langkah,
      );
}

IconData ikonLampiran(LampiranFile f) =>
    f.gambar ? Icons.image_rounded : (f.pdf ? Icons.picture_as_pdf_rounded : Icons.insert_drive_file_rounded);

Color warnaLampiran(LampiranFile f) => f.gambar ? kBiru : (f.pdf ? kMerah : kSlate500);

/// Buka pratinjau mulai dari [indeks].
Future<void> bukaLampiran(BuildContext context, List<LampiranFile> daftar, int indeks) {
  if (daftar.isEmpty) return Future.value();
  return Navigator.of(context).push(MaterialPageRoute(
    builder: (_) => LampiranPreviewView(daftar: daftar, indeksAwal: indeks.clamp(0, daftar.length - 1).toInt()),
  ));
}

/// Unduhan file disimpan di memori selama aplikasi terbuka, supaya geser bolak-balik tidak mengunduh ulang.
final Map<String, Uint8List> _cacheFile = {};

Future<Uint8List> unduhLampiran(String url) async {
  final ada = _cacheFile[url];
  if (ada != null) return ada;
  final r = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 60));
  if (r.statusCode != 200) {
    throw Exception(r.statusCode == 404 ? 'File tidak ditemukan di server.' : 'Server menjawab ${r.statusCode}.');
  }
  if (_cacheFile.length > 15) _cacheFile.remove(_cacheFile.keys.first);
  _cacheFile[url] = r.bodyBytes;
  return r.bodyBytes;
}

String pesanUnduhGagal(Object e) {
  if (e is TimeoutException) return 'Waktu unduh habis. Periksa koneksi internet lalu coba lagi.';
  if (e is SocketException || e is http.ClientException) return 'Tidak ada koneksi internet.';
  final t = e.toString().replaceFirst('Exception: ', '');
  return t.isEmpty ? 'File gagal dimuat.' : t;
}

class LampiranPreviewView extends StatefulWidget {
  const LampiranPreviewView({super.key, required this.daftar, this.indeksAwal = 0});

  final List<LampiranFile> daftar;
  final int indeksAwal;

  @override
  State<LampiranPreviewView> createState() => _LampiranPreviewViewState();
}

class _LampiranPreviewViewState extends State<LampiranPreviewView> {
  late final PageController _page = PageController(initialPage: widget.indeksAwal);
  late int _indeks = widget.indeksAwal;
  bool _membuka = false;
  bool _infoTampil = true;
  bool _diperbesar = false; // gambar sedang di-zoom: geser halaman dimatikan supaya gambar bisa digeser

  LampiranFile get _f => widget.daftar[_indeks];

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  /// unduh ke folder sementara lalu buka dengan aplikasi lain (galeri, pembaca PDF, dll.)
  Future<void> _bukaAplikasiLain() async {
    if (_membuka) return;
    setState(() => _membuka = true);
    final f = _f;
    try {
      final data = await unduhLampiran(f.url);
      final dir = await getTemporaryDirectory();
      final aman = f.nama.replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '_');
      final namaFile = aman.toLowerCase().endsWith('.${f.ekstensi}') || f.ekstensi.isEmpty ? aman : '$aman.${f.ekstensi}';
      final file = File('${dir.path}/lampiran_${f.id}_$namaFile');
      await file.writeAsBytes(data, flush: true);
      final hasil = await OpenFile.open(file.path);
      if (hasil.type != ResultType.done && mounted) {
        _pesan(hasil.type == ResultType.noAppToOpen
            ? 'Tidak ada aplikasi di HP yang bisa membuka file ini.'
            : 'File tidak bisa dibuka: ${hasil.message}');
      }
    } catch (e) {
      if (mounted) _pesan(pesanUnduhGagal(e));
    } finally {
      if (mounted) setState(() => _membuka = false);
    }
  }

  void _pesan(String t) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(t), behavior: SnackBarBehavior.floating));
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.daftar.length;
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.of(context).pop()),
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_f.nama, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            Text(
              [if (n > 1) '${_indeks + 1} dari $n', if (_f.langkah.isNotEmpty) _f.langkah].join('  •  '),
              style: TextStyle(fontSize: 11.5, color: Colors.white.withOpacity(0.7), fontWeight: FontWeight.w600),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: _infoTampil ? 'Sembunyikan keterangan' : 'Tampilkan keterangan',
            onPressed: () => setState(() => _infoTampil = !_infoTampil),
            icon: Icon(_infoTampil ? Icons.info_rounded : Icons.info_outline_rounded),
          ),
          IconButton(
            tooltip: 'Buka dengan aplikasi lain',
            onPressed: _membuka ? null : _bukaAplikasiLain,
            icon: _membuka
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.open_in_new_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _page,
              itemCount: n,
              physics: _diperbesar ? const NeverScrollableScrollPhysics() : const PageScrollPhysics(),
              onPageChanged: (i) => setState(() {
                _indeks = i;
                _diperbesar = false;
              }),
              itemBuilder: (_, i) {
                final f = widget.daftar[i];
                if (f.gambar) {
                  return _HalamanGambar(f: f, onZoom: (z) {
                    if (z != _diperbesar && mounted) setState(() => _diperbesar = z);
                  });
                }
                if (f.pdf) return _HalamanPdf(f: f);
                return _HalamanLain(f: f, onBuka: _bukaAplikasiLain);
              },
            ),
          ),
          if (_infoTampil) _infoBawah(n),
        ],
      ),
    );
  }

  Widget _infoBawah(int n) {
    final f = _f;
    final baris = [
      if (f.waktu.isNotEmpty) fmtTanggal(f.waktu, denganJam: true),
      if (f.oleh.isNotEmpty) f.oleh,
    ].join('  •  ');
    return Container(
      width: double.infinity,
      color: Colors.black.withOpacity(0.35),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(ikonLampiran(f), size: 16, color: Colors.white70),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(baris.isEmpty ? f.ekstensi.toUpperCase() : baris,
                      style: const TextStyle(fontSize: 12, color: Colors.white70, fontWeight: FontWeight.w600)),
                ),
                if (f.terbaru)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: kBiru, borderRadius: BorderRadius.circular(8)),
                    child: const Text('terbaru', style: TextStyle(fontSize: 10.5, color: Colors.white, fontWeight: FontWeight.w800)),
                  ),
              ],
            ),
            if (f.catatan.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(f.catatan, maxLines: 4, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: Colors.white)),
            ],
            if (n > 1) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  n > 12 ? 0 : n,
                  (i) => AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _indeks ? 16 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: i == _indeks ? Colors.white : Colors.white38,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HalamanGambar extends StatefulWidget {
  const _HalamanGambar({required this.f, required this.onZoom});

  final LampiranFile f;
  final ValueChanged<bool> onZoom;

  @override
  State<_HalamanGambar> createState() => _HalamanGambarState();
}

class _HalamanGambarState extends State<_HalamanGambar> {
  final _zoom = TransformationController();
  TapDownDetails? _ketuk;
  int _ulang = 0;
  bool _diperbesar = false;

  @override
  void initState() {
    super.initState();
    _zoom.addListener(_cekZoom);
  }

  void _cekZoom() {
    final z = _zoom.value.getMaxScaleOnAxis() > 1.01;
    if (z == _diperbesar) return;
    setState(() => _diperbesar = z);
    widget.onZoom(z);
  }

  @override
  void dispose() {
    _zoom.removeListener(_cekZoom);
    _zoom.dispose();
    super.dispose();
  }

  void _ketukDua() {
    if (_zoom.value != Matrix4.identity()) {
      _zoom.value = Matrix4.identity();
      return;
    }
    final p = _ketuk?.localPosition ?? Offset.zero;
    // perbesar 2,5x dengan titik yang diketuk tetap di tempatnya (setEntry dipakai supaya aman di versi Flutter lama & baru)
    _zoom.value = Matrix4.identity()
      ..setEntry(0, 0, 2.5)
      ..setEntry(1, 1, 2.5)
      ..setEntry(0, 3, -p.dx * 1.5)
      ..setEntry(1, 3, -p.dy * 1.5);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTapDown: (d) => _ketuk = d,
      onDoubleTap: _ketukDua,
      child: InteractiveViewer(
        transformationController: _zoom,
        panEnabled: _diperbesar, // belum di-zoom: geser kiri-kanan untuk pindah lampiran
        minScale: 1,
        maxScale: 6,
        child: Center(
          child: Image.network(
            widget.f.url,
            key: ValueKey('${widget.f.url}#$_ulang'),
            fit: BoxFit.contain,
            loadingBuilder: (_, child, p) {
              if (p == null) return child;
              final total = p.expectedTotalBytes;
              return Center(
                child: CircularProgressIndicator(
                  color: Colors.white,
                  value: total == null || total == 0 ? null : p.cumulativeBytesLoaded / total,
                ),
              );
            },
            errorBuilder: (_, __, ___) => _Gagal(
              pesan: 'Gambar gagal dimuat. Periksa koneksi internet.',
              onUlang: () => setState(() => _ulang++),
            ),
          ),
        ),
      ),
    );
  }
}

class _HalamanPdf extends StatefulWidget {
  const _HalamanPdf({required this.f});

  final LampiranFile f;

  @override
  State<_HalamanPdf> createState() => _HalamanPdfState();
}

class _HalamanPdfState extends State<_HalamanPdf> with AutomaticKeepAliveClientMixin {
  Uint8List? _data;
  String _galat = '';

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() {
      _galat = '';
      _data = null;
    });
    try {
      final b = await unduhLampiran(widget.f.url);
      if (mounted) setState(() => _data = b);
    } catch (e) {
      if (mounted) setState(() => _galat = pesanUnduhGagal(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_galat.isNotEmpty) return _Gagal(pesan: _galat, onUlang: _muat);
    final data = _data;
    if (data == null) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: Colors.white),
            SizedBox(height: 12),
            Text('Mengunduh PDF...', style: TextStyle(color: Colors.white70, fontSize: 12.5)),
          ],
        ),
      );
    }
    return PdfPreview(
      build: (_) async => data,
      pdfFileName: widget.f.nama.toLowerCase().endsWith('.pdf') ? widget.f.nama : '${widget.f.nama}.pdf',
      allowPrinting: false,
      allowSharing: true,
      canChangePageFormat: false,
      canChangeOrientation: false,
      canDebug: false,
      scrollViewDecoration: const BoxDecoration(color: Color(0xFF0F172A)),
      pdfPreviewPageDecoration: const BoxDecoration(color: Colors.white),
      loadingWidget: const Center(child: CircularProgressIndicator(color: Colors.white)),
      onError: (_, __) => _Gagal(pesan: 'PDF tidak bisa ditampilkan. Coba buka dengan aplikasi lain.', onUlang: _muat),
    );
  }
}

class _HalamanLain extends StatelessWidget {
  const _HalamanLain({required this.f, required this.onBuka});

  final LampiranFile f;
  final VoidCallback onBuka;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.insert_drive_file_rounded, size: 72, color: Colors.white38),
            const SizedBox(height: 12),
            Text(f.nama, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            const Text('Pratinjau tidak tersedia untuk jenis file ini.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 12.5)),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white38)),
              onPressed: onBuka,
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: const Text('Buka dengan aplikasi lain'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Gagal extends StatelessWidget {
  const _Gagal({required this.pesan, required this.onUlang});

  final String pesan;
  final VoidCallback onUlang;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.broken_image_outlined, size: 64, color: Colors.white38),
            const SizedBox(height: 12),
            Text(pesan, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 13)),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white38)),
              onPressed: onUlang,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
