// VERSI 67: widget test halaman Progres Sample & pratinjau lampiran, dengan provider tiruan (tanpa server).
// Data tiruan = jawaban asli API GET sample/3/progres dari database lokal (attamana_last.sql), lalu langkah
// Rendering dibuat Progress (sub Design Progress = 17,5 / 35%) dan Pricing diberi 1 lampiran PDF.
// Jalankan: flutter test test/sample_progres_test.dart

import 'dart:convert';

import 'package:attamana_salles_app/app/modules/sample_and_pricing/models/sample.dart';
import 'package:attamana_salles_app/app/modules/sample_and_pricing/providers/sample_provider.dart';
import 'package:attamana_salles_app/app/modules/sample_and_pricing/views/lampiran_preview_view.dart';
import 'package:attamana_salles_app/app/modules/sample_and_pricing/views/sample_progres_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

const _json = r'''{"success": true, "message": "berhasil", "data": {"sample_id": 3, "kode_sample": "SR26000001", "nama_hotel": "88 BEKASI", "tipe_barang": "SLIPPERS EVA", "due_date": "2026-12-03", "status": "READY TO DELIVERED", "status_approval": "DISETUJUI", "status_kode": "READY_TO_DELIVERED", "status_label": "Siap dikirim ke pelanggan", "progres": 96, "jumlah_langkah": 4, "langkah_selesai": 3, "jumlah_lampiran": 8, "langkah": [{"task_id": 14, "nomor": 1, "kode": "RENDERING", "nama": "Rendering / desain", "status": "PROGRESS", "status_label": "Progress", "progres": 82.5, "hasil": "", "pelaksana": "ACHMAD MUSTOFA", "pengawas": "DWITYA DIRHAMSYAH", "target_mulai": "2026-12-03", "target_selesai": "2026-12-03", "mulai": "2026-12-03", "selesai": null, "terlambat": false, "catatan": "tess", "diperbarui": "2026-12-04 10:05:30", "jumlah_sub": 3, "sub_selesai": 2, "sub": [{"nama": "Design", "urutan": 1, "bobot": 35, "status": "PROGRESS", "status_label": "Progress", "nilai": 17.5, "waktu": "2026-12-04 07:59:45", "oleh": "Risky Andika Pratama"}, {"nama": "Rendering", "urutan": 2, "bobot": 20, "status": "DONE", "status_label": "Done", "nilai": 20, "waktu": "2026-12-04 10:05:30", "oleh": "Risky Andika Pratama"}, {"nama": "Printing", "urutan": 3, "bobot": 45, "status": "DONE", "status_label": "Done", "nilai": 45, "waktu": "2026-12-04 10:05:30", "oleh": "Risky Andika Pratama"}], "jumlah_lampiran": 3, "lampiran": [{"id": 3, "nama": "Screenshot 2025-11-28 062113.png", "url": "http://127.0.0.1:8099/img/sample/3/T14_1796353530_1.png", "jenis": "GAMBAR", "ekstensi": "png", "catatan": "tess", "waktu": "2026-12-04 10:05:30", "oleh": "Risky Andika Pratama", "terbaru": true}, {"id": 2, "nama": "new-1.png", "url": "http://127.0.0.1:8099/img/sample/3/T14_1796346043_1.png", "jenis": "GAMBAR", "ekstensi": "png", "catatan": "rendering on progress", "waktu": "2026-12-04 08:00:43", "oleh": "Risky Andika Pratama", "terbaru": false}, {"id": 1, "nama": "WhatsApp Image 2026-11-24 at 22.51.38.jpeg", "url": "http://127.0.0.1:8099/img/sample/3/T14_1796345985_1.jpeg", "jenis": "GAMBAR", "ekstensi": "jpeg", "catatan": "tes tahap 1 design done", "waktu": "2026-12-04 07:59:45", "oleh": "Risky Andika Pratama", "terbaru": false}], "riwayat": [{"waktu": "2026-12-04 10:05:30", "status": "DONE", "progres": 100, "catatan": "Sub \"Rendering\", \"Printing\" → Done: tess [1 lampiran]", "oleh": "Risky Andika Pratama"}, {"waktu": "2026-12-04 08:00:43", "status": "PROGRESS", "progres": 45, "catatan": "Sub \"Rendering\" → Progress: rendering on progress [1 lampiran]", "oleh": "Risky Andika Pratama"}, {"waktu": "2026-12-04 07:59:45", "status": "PROGRESS", "progres": 35, "catatan": "Sub \"Design\" → Done: tes tahap 1 design done [1 lampiran]", "oleh": "Risky Andika Pratama"}, {"waktu": "2026-12-03 20:07:28", "status": "PROGRESS", "progres": 0, "catatan": "Sub \"Design\" → Belum", "oleh": "Risky Andika Pratama"}, {"waktu": "2026-12-03 20:07:09", "status": "PROGRESS", "progres": 18, "catatan": "Sub \"Design\" → Progress", "oleh": "Risky Andika Pratama"}, {"waktu": "2026-12-03 19:15:58", "status": "PROGRESS", "progres": 0, "catatan": "", "oleh": "Risky Andika Pratama"}, {"waktu": "2026-12-03 19:15:49", "status": "BELUM MULAI", "progres": 0, "catatan": "Penugasan diubah", "oleh": "Risky Andika Pratama"}], "pricing": null, "produk": null}, {"task_id": 15, "nomor": 2, "kode": "PRICING", "nama": "Pricing", "status": "DONE", "status_label": "Done", "progres": 100, "hasil": "", "pelaksana": "RISNA APRILIA", "pengawas": "FAUSTINA MAUREEN WIDJOJO", "target_mulai": "2026-12-03", "target_selesai": "2026-12-03", "mulai": "2026-12-04", "selesai": "2026-12-04", "terlambat": false, "catatan": "", "diperbarui": "2026-12-04 10:33:52", "jumlah_sub": 0, "sub_selesai": 0, "sub": [], "jumlah_lampiran": 3, "lampiran": [{"id": 99, "nama": "penawaran harga.pdf", "url": "http://127.0.0.1:8099/img/sample/3/T15_x.pdf", "jenis": "PDF", "ekstensi": "pdf", "catatan": "hitungan hpp", "waktu": "2026-12-04 11:00:00", "oleh": "RISNA", "terbaru": true}, {"id": 5, "nama": "Screenshot_20221116_094130.png", "url": "http://127.0.0.1:8099/img/sample/3/T15_1796355207_1.png", "jenis": "GAMBAR", "ekstensi": "png", "catatan": "", "waktu": "2026-12-04 10:33:27", "oleh": "RISNA APRILIA", "terbaru": false}, {"id": 4, "nama": "Screenshot 2025-11-22 095205.png", "url": "http://127.0.0.1:8099/img/sample/3/T15_1796353669_1.png", "jenis": "GAMBAR", "ekstensi": "png", "catatan": "", "waktu": "2026-12-04 10:07:49", "oleh": "Risky Andika Pratama", "terbaru": false}], "riwayat": [{"waktu": "2026-12-04 10:33:52", "status": "DONE", "progres": 100, "catatan": "", "oleh": "RISNA APRILIA"}, {"waktu": "2026-12-04 10:33:44", "status": "DONE", "progres": 100, "catatan": "", "oleh": "RISNA APRILIA"}, {"waktu": "2026-12-04 10:33:33", "status": "PROGRESS", "progres": 10, "catatan": "", "oleh": "RISNA APRILIA"}, {"waktu": "2026-12-04 10:33:27", "status": "BELUM MULAI", "progres": 0, "catatan": "[1 lampiran]", "oleh": "RISNA APRILIA"}, {"waktu": "2026-12-04 10:07:49", "status": "BELUM MULAI", "progres": 0, "catatan": "[1 lampiran]", "oleh": "Risky Andika Pratama"}, {"waktu": "2026-12-04 10:07:26", "status": "BELUM MULAI", "progres": 0, "catatan": "Penugasan diubah", "oleh": "Risky Andika Pratama"}], "pricing": {"hpp": 1000, "prosentase": 90, "harga_jual": 1900}, "produk": null}, {"task_id": 16, "nomor": 3, "kode": "PEMBUATAN", "nama": "Pembuatan sample", "status": "DONE", "status_label": "Done", "progres": 100, "hasil": "", "pelaksana": "RISNA APRILIA", "pengawas": "STEFANI NOVANDA SETIAWAN", "target_mulai": "2026-12-03", "target_selesai": "2026-12-03", "mulai": "2026-12-04", "selesai": "2026-12-04", "terlambat": false, "catatan": "sample jadi", "diperbarui": "2026-12-04 10:55:17", "jumlah_sub": 0, "sub_selesai": 0, "sub": [], "jumlah_lampiran": 1, "lampiran": [{"id": 6, "nama": "Screenshot_20221124_155812.png", "url": "http://127.0.0.1:8099/img/sample/3/T16_1796356482_1.png", "jenis": "GAMBAR", "ekstensi": "png", "catatan": "sample jadi", "waktu": "2026-12-04 10:54:42", "oleh": "RISNA APRILIA", "terbaru": true}], "riwayat": [{"waktu": "2026-12-04 10:55:17", "status": "DONE", "progres": 100, "catatan": "", "oleh": "RISNA APRILIA"}, {"waktu": "2026-12-04 10:54:46", "status": "PROGRESS", "progres": 10, "catatan": "", "oleh": "RISNA APRILIA"}, {"waktu": "2026-12-04 10:54:42", "status": "BELUM MULAI", "progres": 0, "catatan": "sample jadi [1 lampiran]", "oleh": "RISNA APRILIA"}, {"waktu": "2026-12-04 10:32:22", "status": "BELUM MULAI", "progres": 0, "catatan": "Penugasan diubah", "oleh": "Risky Andika Pratama"}], "pricing": null, "produk": {"status": "DRAFT", "kode_produk": "", "nama_produk": "SLIPPERS ROUND NEW 88", "kode_bom": "", "waktu": null}}, {"task_id": 17, "nomor": 4, "kode": "QC", "nama": "QC", "status": "DONE", "status_label": "Done", "progres": 100, "hasil": "LULUS", "pelaksana": "", "pengawas": "", "target_mulai": "2026-12-04", "target_selesai": "2026-12-03", "mulai": "2026-12-04", "selesai": "2026-12-04", "terlambat": false, "catatan": "tes akhir", "diperbarui": "2026-12-04 10:57:02", "jumlah_sub": 0, "sub_selesai": 0, "sub": [], "jumlah_lampiran": 1, "lampiran": [{"id": 7, "nama": "Screenshot 2025-11-28 113748.png", "url": "http://127.0.0.1:8099/img/sample/3/T17_1796356607_1.png", "jenis": "GAMBAR", "ekstensi": "png", "catatan": "tes akhir", "waktu": "2026-12-04 10:56:47", "oleh": "Risky Andika Pratama", "terbaru": true}], "riwayat": [{"waktu": "2026-12-04 10:57:02", "status": "DONE / LULUS", "progres": 100, "catatan": "", "oleh": "Risky Andika Pratama"}, {"waktu": "2026-12-04 10:56:47", "status": "PROGRESS", "progres": 50, "catatan": "tes akhir [1 lampiran]", "oleh": "Risky Andika Pratama"}, {"waktu": "2026-12-04 10:56:11", "status": "PROGRESS", "progres": 50, "catatan": "", "oleh": "Risky Andika Pratama"}, {"waktu": "2026-12-04 10:56:02", "status": "PROGRESS", "progres": 10, "catatan": "tes q", "oleh": "Risky Andika Pratama"}, {"waktu": "2026-12-04 09:58:21", "status": "BELUM MULAI", "progres": 0, "catatan": "Tahapan ditambahkan dari master", "oleh": "Risky Andika Pratama"}], "pricing": null, "produk": null}]}}''';

class _ProviderTiruan extends SampleProvider {
  _ProviderTiruan(this.jawaban, {this.kode = 200});

  final Map<String, dynamic> jawaban;
  final int kode;
  int dipanggil = 0;

  @override
  Future<Response> getProgres(int id) async {
    dipanggil++;
    return Response(statusCode: kode, body: jawaban);
  }
}

Future<void> _pasang(WidgetTester tester, SampleProvider p, {int? fokus}) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(GetMaterialApp(home: SampleProgresView(sampleId: 3, kode: 'SR26000001', fokusTaskId: fokus, provider: p)));
  await tester.pumpAndSettle();
}

void main() {
  final data = Map<String, dynamic>.from(jsonDecode(_json) as Map);

  testWidgets('ringkasan, stepper, langkah pertama yang belum Done langsung terbuka', (tester) async {
    await _pasang(tester, _ProviderTiruan(data));
    expect(find.text('88 BEKASI'), findsOneWidget);
    expect(find.text('96%'), findsOneWidget); // progres keseluruhan
    expect(find.text('3/4'), findsOneWidget); // langkah selesai
    expect(find.text('8'), findsOneWidget); // jumlah lampiran
    expect(find.text('82,5%'), findsWidgets); // stepper + cincin Rendering (desimal dari bobot sub)
    // Rendering (Progress) terbuka otomatis: sub-tahapan & statusnya
    expect(find.text('Design'), findsOneWidget);
    expect(find.text('17,5 / 35%'), findsOneWidget);
    expect(find.text('20 / 20%'), findsOneWidget);
    expect(find.text('Sub 2/3 done'), findsOneWidget);
    expect(find.text('LAMPIRAN (3)'), findsOneWidget);
    expect(find.text('RIWAYAT'), findsOneWidget);
    expect(find.text('Lihat semua riwayat (7)'), findsOneWidget);
    // Pricing masih tertutup
    expect(find.text('HASIL PRICING'), findsNothing);
  });

  testWidgets('buka semua: hasil pricing, product & BOM, lampiran PDF', (tester) async {
    await _pasang(tester, _ProviderTiruan(data));
    await tester.tap(find.text('Buka semua'));
    await tester.pumpAndSettle();
    expect(find.text('Tutup semua'), findsOneWidget);
    final daftar = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.text('HASIL PRICING'), 300, scrollable: daftar);
    expect(find.text('Rp 1.900'), findsOneWidget);
    expect(find.text('HPP'), findsNothing); // HPP tidak ditampilkan ke sales
    await tester.scrollUntilVisible(find.text('PDF'), 300, scrollable: daftar); // kotak lampiran PDF
    expect(find.text('penawaran harga.pdf'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('PRODUCT & BOM'), 300, scrollable: daftar);
    expect(find.text('Draft'), findsOneWidget);
    expect(find.text('SLIPPERS ROUND NEW 88'), findsOneWidget);
  });

  testWidgets('fokus langkah dari detail: QC terbuka', (tester) async {
    await _pasang(tester, _ProviderTiruan(data), fokus: 17);
    expect(find.text('QC LULUS'), findsOneWidget);
    expect(find.text('Design'), findsNothing); // Rendering tertutup
    await tester.scrollUntilVisible(find.text('RIWAYAT'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('tes akhir'), findsWidgets); // catatan QC tampil karena langkah QC terbuka
  });

  testWidgets('ketuk lampiran gambar membuka pratinjau, geser ke lampiran berikutnya', (tester) async {
    await _pasang(tester, _ProviderTiruan(data));
    await tester.ensureVisible(find.text('Screenshot 2025-11-28 062113.png'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Screenshot 2025-11-28 062113.png'));
    await tester.pumpAndSettle();
    expect(find.byType(LampiranPreviewView), findsOneWidget);
    expect(find.text('1 dari 3  •  Rendering / desain'), findsOneWidget);
    expect(find.text('tess'), findsOneWidget); // catatan lampiran
    // geser seperti jari (langkah kecil), bukan lompatan besar
    final g = await tester.startGesture(tester.getCenter(find.byType(PageView)));
    for (var i = 0; i < 30; i++) {
      await g.moveBy(const Offset(-12, 0));
      await tester.pump(const Duration(milliseconds: 8));
    }
    await g.up();
    await tester.pumpAndSettle();
    expect(find.text('2 dari 3  •  Rendering / desain'), findsOneWidget);
    expect(find.text('rendering on progress'), findsOneWidget);
    // ketuk 2x = zoom; selama di-zoom, geser tidak pindah lampiran (supaya gambar bisa digeser)
    await tester.tap(find.byType(InteractiveViewer).last);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(find.byType(InteractiveViewer).last);
    await tester.pumpAndSettle();
    final pv = tester.widget<PageView>(find.byType(PageView));
    expect(pv.physics, isA<NeverScrollableScrollPhysics>());
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(LampiranPreviewView), findsNothing);
  });

  testWidgets('bukan milik sales: pesan dari server', (tester) async {
    await _pasang(tester, _ProviderTiruan({'success': false, 'message': 'Sample tidak ditemukan atau bukan milik Anda.'}, kode: 404));
    expect(find.text('Progres tidak dapat dimuat'), findsOneWidget);
    expect(find.text('Sample tidak ditemukan atau bukan milik Anda.'), findsOneWidget);
  });

  test('model list: langkah_ringkas & format persen', () {
    final s = SampleItem.fromJson({
      'sample_id': 3, 'kode_sample': 'SR26000001', 'progres': 96,
      'langkah_ringkas': [
        {'kode': 'RENDERING', 'nama': 'Rendering / desain', 'status': 'PROGRESS', 'progres': 83},
        {'kode': 'QC', 'nama': 'QC', 'status': 'DONE', 'progres': 100},
      ],
    });
    expect(s.langkahRingkas.length, 2);
    expect(s.langkahRingkas.first.progres, 83);
    expect(SampleItem.fromJson({'sample_id': 1}).langkahRingkas, isEmpty); // server lama tanpa langkah_ringkas
    expect(fmtPersen(17.5), '17,5');
    expect(fmtPersen(100), '100');
    expect(LampiranFile.fromJson({'jenis': 'PDF', 'nama': 'a.pdf'}).pdf, isTrue);
  });
}
